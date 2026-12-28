extends GdUnitTestSuite
## Play-through tests (GdUnit4): the reporter walks through the compound with the same buttons a
## player presses. Each leg starts a couple of steps in front of a door, holds Forward until the
## door's prompt shows, presses Interact, and checks that the fade lands in the room the door names.
##
## Run every GdUnit4 suite:
##   addons/gdUnit4/runtest.sh --godot_binary "$(command -v godot)" -a res://tests/gdunit -c
## It needs a window (a real screen, or xvfb-run on Linux). GitHub Actions runs it on every push.

const MAIN_SCENE := "res://scenes/main.tscn"
const STEP_BACK := [2.2, 1.6] # where each leg starts: this far in front of the door, in its room
                              # (closer if furniture stands 2.2 m out, as a player would come at it)
const CLOSE_ENOUGH := 0.9   # stop walking this close to the door
const WALK_FRAMES := 240    # give up walking after this many physics frames
const ARRIVE_FRAMES := 600  # and on the fade after this many
const SPEED_UP := 3.0       # fades and door beats run at this speed (walking stays physical)

var runner: GdUnitSceneRunner
var main: Node
var gs: Node
var lines_dismissed := 0
var close_starts: Array = []  # doors that had to be walked at from closer in


func before_test() -> void:
	gs = get_tree().root.get_node("GameState")
	gs.reset_all()
	gs.pending = "night"
	gs.tutorial_seen = true
	# Every run walks a different night. PM_TEST_SEED=<seed> walks one night again (the seed of a
	# run is printed below, so a door that fails on one night in a few can be pinned)
	if OS.get_environment("PM_TEST_SEED") != "":
		gs.force_seed = int(OS.get_environment("PM_TEST_SEED"))
	# The scripted events take the stick (R01 at the door) and hold residents: this suite checks
	# the reporter can get around, and test_story_slice.gd covers the events
	load("res://scripts/story_events.gd").muted = true
	runner = scene_runner(MAIN_SCENE)
	main = runner.scene()
	await frames(40)
	print("night seed %d" % gs.night_seed)
	Engine.time_scale = SPEED_UP
	# Hold everyone still and out of the way: this suite checks the reporter can get around.
	# (test_buildup and test_enemies cover talking and fighting.)
	for r in main.residents:
		r.say_line = func(_t): pass
		r.set_physics_process(false)
		r.set_process(false)
		# Far off to the side as well as down: the game picks the nearest prompt on the flat, so
		# someone straight below a door could still take its button (seed 3137742956)
		r.global_position += Vector3(5000, -50, 0)
	if main.keeper:
		main.keeper.set_physics_process(false)
		main.keeper.set_process(false)
	if main.eggs:
		main.eggs.loop_night = false
	lines_dismissed = 0
	close_starts = []


func after_test() -> void:
	Engine.time_scale = 1.0
	for a in ["move_forward", "interact"]:
		Input.action_release(a)
	gs.reset_all()


# ---------------------------------------------------------------- tests

## The first reporter, first night: every room you can reach without a key, you can walk into.
func test_first_night_every_open_room_is_walkable(timeout := 900000) -> void:
	assert_str(main._room).is_equal("Foyer")
	var tree := _route_tree("Foyer")
	assert_bool(tree.size() >= 4).override_failure_message(
		"only %d rooms open on the first night: %s" % [tree.size(), tree.keys()]).is_true()
	for room in ["East Hallway", "Welcome Hall", "Chapel"]:
		assert_bool(tree.has(room)).override_failure_message(room + " can't be reached on the first night").is_true()
	var reached := ["Foyer"]
	for room in _order(tree, "Foyer"):
		var why: String = await _walk_through(tree[room])
		assert_str(why).override_failure_message("walking into %s: %s" % [room, why]).is_empty()
		if why == "":
			reached.append(room)
	print("walked into %d rooms on the first night (%d lines dismissed)" % [reached.size(), lines_dismissed])
	if not close_starts.is_empty():
		print("started closer than %.1f m (something stands in front): %s" % [STEP_BACK[0], close_starts])


## A locked door stays shut: walking up to it shows "Examine door" and pressing Interact leaves
## the reporter where they are.
func test_a_locked_door_stays_shut(timeout := 120000) -> void:
	var tree := _route_tree("Foyer")
	var locked = null
	for d in main.doors:
		if d.key != "" and not gs.world(d.flag) and (tree.has(_room_of(d)) or _room_of(d) == "Foyer") and not d.hidden:
			locked = d
			break
	assert_object(locked).override_failure_message("no locked door on the first night").is_not_null()
	if locked == null:
		return
	var room := _room_of(locked)
	_stand_before(locked)
	var why: String = await _walk_up_to(locked)
	assert_str(why).override_failure_message("walking to the locked door in %s: %s" % [room, why]).is_empty()
	assert_str(main.hud._prompt.text).contains("Examine door")
	await _press("interact")
	await frames(90)
	assert_str(main._room).is_equal(room)
	assert_bool(gs.world(locked.flag)).is_false()


## With every lock the story opens already open, the reporter can walk from the front door all the
## way down to Father Ashgrove's Sanctum.
func test_walk_from_the_front_door_to_the_sanctum(timeout := 900000) -> void:
	_open_everything()
	var tree := _route_tree("Foyer")
	assert_bool(tree.has("Ashgrove's Sanctum")).override_failure_message(
		"the Sanctum can't be reached with every door open (%d rooms reached)" % tree.size()).is_true()
	if not tree.has("Ashgrove's Sanctum"):
		return
	var path := []
	var at := "Ashgrove's Sanctum"
	while at != "Foyer":
		path.push_front(tree[at])
		at = _room_of(tree[at])
	var route := ["Foyer"]
	for d in path:
		var why: String = await _walk_through(d)
		assert_str(why).override_failure_message("on the way down, %s to %s: %s" % [route[-1], d.to_room, why]).is_empty()
		if why != "":
			return
		route.append(d.to_room)
	assert_str(main._room).is_equal("Ashgrove's Sanctum")
	print("route (%d doors): %s" % [path.size(), " > ".join(route)])


## With every door open, every room in the compound tonight can be walked into.
func test_every_room_is_walkable_with_every_door_open(timeout := 1800000) -> void:
	_open_everything()
	var tree := _route_tree("Foyer")
	var missing := []
	for room in main._bounds:
		if room != "Foyer" and not tree.has(room):
			missing.append(room)
	assert_array(missing).override_failure_message("rooms no door leads to: %s" % [missing]).is_empty()
	var failed := []
	for room in _order(tree, "Foyer"):
		var why: String = await _walk_through(tree[room])
		if why != "":
			failed.append("%s: %s" % [room, why])
	assert_array(failed).override_failure_message("%d rooms couldn't be walked into:\n%s" % [failed.size(), "\n".join(failed)]).is_empty()
	print("walked into %d rooms (%d lines dismissed)" % [tree.size() + 1, lines_dismissed])
	if not close_starts.is_empty():
		print("started closer than %.1f m (something stands in front): %s" % [STEP_BACK[0], close_starts])


# ---------------------------------------------------------------- the compound as a map

## Which room a door is in: the room whose floor is just inside it.
func _room_of(d: Dictionary) -> String:
	var p: Vector3 = d.pos + d.inward * 0.8
	var best := ""
	var best_d := INF
	for room in main._bounds:
		var box: AABB = main._bounds[room]
		var c := box.get_center()
		var inside: bool = absf(p.x - c.x) <= box.size.x / 2 + 0.3 and absf(p.z - c.z) <= box.size.z / 2 + 0.3
		var dist := Vector2(p.x - c.x, p.z - c.z).length()
		if inside and dist < best_d:
			best = room
			best_d = dist
	return best


## Can a door be walked through right now (no key, bar, puzzle or seal in the way)?
func _passable(d: Dictionary) -> bool:
	if d.hidden or d.to_room == "" or d.style == "sealed":
		return false
	if d.flag != "" and not gs.world(d.flag):
		return false
	return true


## Breadth-first from `start`: room -> the door you first reach it by.
func _route_tree(start: String) -> Dictionary:
	var by_room := {}
	for d in main.doors:
		if not _passable(d):
			continue
		var from := _room_of(d)
		if from == "":
			continue
		if not by_room.has(from):
			by_room[from] = []
		by_room[from].append(d)
	var tree := {}
	var queue := [start]
	var seen := {start: true}
	while not queue.is_empty():
		var room: String = queue.pop_front()
		for d in by_room.get(room, []):
			if not seen.has(d.to_room):
				seen[d.to_room] = true
				tree[d.to_room] = d
				queue.append(d.to_room)
	return tree


## The rooms of a route tree, nearest first, so each leg starts in a room already walked into.
func _order(tree: Dictionary, start: String) -> Array:
	var depth := {start: 0}
	var out: Array = tree.keys()
	var depth_of := func(room: String) -> int:
		var n := 0
		var at := room
		while at != start and tree.has(at) and n < 500:
			at = _room_of(tree[at])
			n += 1
		return n
	for r in out:
		depth[r] = depth_of.call(r)
	out.sort_custom(func(a, b) -> bool: return depth[a] < depth[b] or (depth[a] == depth[b] and a < b))
	return out


func _open_everything() -> void:
	for f in ["door_records_open", "door_infirmary_open", "door_monitor_open", "door_crypt_open", "gate_open", "sanctum_open", "lift_powered"]:
		gs.remember(f)
	for k in gs.HourKeys.KEYS:
		for d in gs.HourKeys.KEYS[k].opens:
			gs.remember(d.flag)
	gs.remember("stringer_beaten")   # nobody gets up in Bath No. 3: tests/test_stringer_fight.gd is that
	for d in main.doors:
		if d.flag != "" and d.flag != "never_open" and d.style != "sealed":
			gs.remember(d.flag)


# ---------------------------------------------------------------- walking

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _press(action: String) -> void:
	runner.simulate_action_press(action)
	await frames(3)
	runner.simulate_action_release(action)
	await frames(2)


## Puts the reporter a couple of steps in front of door `d`, in its room, facing it.
func _stand_before(d: Dictionary, back: float = 2.2) -> void:
	main._busy = false
	main.player.frozen = false
	main.player.velocity = Vector3.ZERO
	main.player.global_position = d.pos + d.inward * back + Vector3(0, 0.05, 0)
	main.player.face_point(d.pos)
	main._update_camera(true)


## Holds Forward until the reporter is at door `d` and its prompt is the one on screen.
## Returns "" or what went wrong.
func _walk_up_to(d: Dictionary) -> String:
	await frames(2)
	runner.simulate_action_press("move_forward")
	var dist := INF
	for i in WALK_FRAMES:
		await get_tree().physics_frame
		main.player.face_point(d.pos)   # steer, like a player nudging the stick
		dist = _flat(main.player.global_position, d.pos)
		if dist <= CLOSE_ENOUGH:
			break
	runner.simulate_action_release("move_forward")
	await frames(3)
	if dist > main.DOOR_REACH:
		return "stuck %.1f m from the door at %s" % [dist, main.player.global_position.snapped(Vector3.ONE * 0.1)]
	var it = _nearest_interactable()
	if it == null or _flat(it.pos.call(), d.pos) > 0.05:
		return "the prompt on screen is \"%s\", not the door's" % ("" if it == null else str(it.prompt.call()))
	return ""


## Walks through door `d` and waits for the fade to land. Returns "" or what went wrong.
func _walk_through(d: Dictionary) -> String:
	var why := ""
	for back in STEP_BACK:
		_stand_before(d, back)
		why = await _walk_up_to(d)
		if why == "":
			if back != STEP_BACK[0]:
				close_starts.append("%s door to %s" % [_room_of(d), d.to_room])
			break
	if why != "":
		return why
	await _press("interact")
	for i in ARRIVE_FRAMES:
		await get_tree().physics_frame
		if main.hud.talking or get_tree().paused:
			lines_dismissed += 1   # a line of dialogue or a story beat: press on, like a player would
			await _press("interact")
		if main._room == d.to_room and not main._busy and not main.player.frozen:
			return ""
	return "pressed Interact but ended up in %s, not %s" % [main._room, d.to_room]


func _nearest_interactable():
	var best = null
	var best_d := INF
	for it in main.interactables:
		if it.has("look"):
			continue   # a picture or a note comes after a door you're turned to (looks.gd)
		# The residents were sent 50 m below the floor in before_test; flat distance alone would
		# still let one standing under a door take its prompt
		if absf(it.pos.call().y - main.player.global_position.y) > 10.0:
			continue
		var dd := _flat(main.player.global_position, it.pos.call())
		if dd <= it.range and dd < best_d and str(it.prompt.call()) != "":
			best = it
			best_d = dd
	return best


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


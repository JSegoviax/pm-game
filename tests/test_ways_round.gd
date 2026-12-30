extends SceneTree
## Headless test: nobody who is after the reporter gets stuck on the furniture (a playtest, Dec 29:
## "Zombie never moves due to obtacles"). Every room there is, in every layout, with every kind of
## enemy started where that room starts them: the reporter stands still in the places that take the
## longest way round to get to, and has to be reached and struck in each of them.
## Run: godot --headless --path . -s tests/test_ways_round.gd
## With arguments after --: `kinds=member,keeper` only those, `room=dormitory` only rooms with that in
## their name, `points=6` how many places in each, `part=2/4` a share of the rooms, `list` prints every way that failed.
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const CELL := 0.2
const DT := 1.0 / 60.0
const SCRIPTS := {"member": "resident", "tireless": "tireless", "listener": "listener", "keeper": "keeper",
	"penitent": "penitent", "choir": "choir_pack", "mimic": "mimic"}
const SPEED := {"member": 1.05, "tireless": 2.85, "listener": 1.35, "keeper": 1.0, "penitent": 0.8, "choir": 1.05, "mimic": 1.05}
## Which kinds walk the story's rooms and each region's (everyone the game can put there).
const WHO := {"residence": ["member", "keeper", "tireless", "mimic"], "lab": ["member", "keeper", "tireless", "penitent", "mimic"],
	"crypt": ["member", "keeper", "listener", "penitent", "choir", "mimic"], "grounds": ["member", "keeper", "listener", "penitent", "mimic"]}
const STORY := {"Foyer": ["_build_foyer", 3, "residence"], "East Hallway": ["_build_hallway", 2, "residence"],
	"Records Room": ["_build_records_room", 2, "residence"], "Welcome Hall": ["_build_welcome_hall", 2, "residence"],
	"Chapel": ["_build_chapel", 3, "residence"], "Infirmary": ["_build_infirmary", 2, "residence"],
	"Dormitory": ["_build_dormitory", 2, "residence"], "Lab Corridor": ["_build_lab_corridor", 3, "lab"],
	"Trial Ward": ["_build_trial_ward", 3, "lab"], "Monitor Room": ["_build_monitor_room", 2, "lab"],
	"Staff Lounge": ["_build_staff_lounge", 2, "lab"], "Cold Storage": ["_build_cold_storage", 2, "lab"],
	"Ossuary": ["_build_ossuary", 2, "crypt"], "Choir Nave": ["_build_choir", 2, "crypt"]}

var gs
var main
var only_kinds := []
var only_room := ""
var points := 3
var list := false
var part := [1, 1]   # part=2/4: every fourth room from the second, so four can share them
var turn := 0
var seed_ := 1   # what the night's small things (bins, plants, mounds) are drawn from
var struck := false
var bad := {}       # room [layout] -> how many ways failed
var ways := 0
var rooms := 0
var cramped := []   # where someone is put down inside the furniture


## The floor someone of this size can stand on in `box`, as cells, and how far each is on foot from
## `from`: {Vector2i: metres}. Worked out here, by trying each spot, and not by asking the game.
func floor_from(box: AABB, from: Vector3, radius: float, height: float, skip: Array) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = height
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.exclude = skip
	var free := {}
	var y := from.y
	var test := func(c: Vector2i) -> bool:
		if not free.has(c):
			var p := Vector3(box.position.x + (c.x + 0.5) * CELL, y, box.position.z + (c.y + 0.5) * CELL)
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.32 + height / 2.0, 0))   # clear of what they walk over
			free[c] = box.has_point(p + Vector3(0, 0.5, 0)) and space.intersect_shape(q, 1).is_empty()
		return free[c]
	var start := Vector2i(int((from.x - box.position.x) / CELL), int((from.z - box.position.z) / CELL))
	var best := Vector2i(-1, -1)
	for r in 24:
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if best.x < 0 and maxi(absi(dx), absi(dz)) == r and test.call(start + Vector2i(dx, dz)):
					best = start + Vector2i(dx, dz)
	if best.x < 0:
		return {}
	var far := {best: 0.0}
	var open := [best]
	var i := 0
	while i < open.size():
		var c: Vector2i = open[i]
		i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not far.has(c + d) and test.call(c + d):
				far[c + d] = float(far[c]) + CELL
				open.append(c + d)
	return far


## The `n` places to stand: first the one with the longest way round to it, then ones far from it
## and from each other.
func places(box: AABB, from: Vector3, far: Dictionary, n: int) -> Array:
	var at := func(c: Vector2i) -> Vector3: return Vector3(box.position.x + (c.x + 0.5) * CELL, from.y, box.position.z + (c.y + 0.5) * CELL)
	var out := []
	for k in n:
		var best = null
		var score := -INF
		for c: Vector2i in far:
			var p: Vector3 = at.call(c)
			var s: float = float(far[c]) - p.distance_to(from) * 0.8
			for o: Array in out:
				s = minf(s, (o[0] as Vector3).distance_to(p) - 1.0) if k > 0 else s
			if s > score and p.distance_to(from) > 1.0:
				score = s
				best = c
		if best == null:
			break
		out.append([at.call(best), far[best]])
	return out


func make(kind: String, box: AABB) -> Node3D:
	var r: Node3D = load("res://scripts/%s.gd" % SCRIPTS[kind]).new()
	if kind == "keeper":
		r.main = main
	r.kind = "member" if kind in ["member", "mimic", "penitent"] else kind
	r.resident_id = "way_" + kind
	r.target = main.player
	r.bounds = box
	main.add_child(r)
	r.set_physics_process(false)
	r.set_process(false)
	r.hit_player.connect(func() -> void: struck = true)
	return r


## Sets `r` down at `from`, wide awake and after the reporter at `to`, and lets it come. True if it
## strikes within the time that way should take.
func comes(r: Node3D, kind: String, from: Vector3, to: Vector3, metres: float) -> bool:
	var p: Node3D = main.player
	p.global_position = to
	# The body itself too, now and not at the end of the frame: a whole walk is played in one
	PhysicsServer3D.body_set_state(p.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, p.global_transform)
	r.global_position = from
	PhysicsServer3D.body_set_state(r.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, r.global_transform)
	r.velocity = Vector3.ZERO
	r.provoked = true
	r.fury = 1.0
	r._timer = 0.0
	r.collision_layer = 1
	r.state = r.State.STALKING
	if r.has_method("lost_the_way"):
		r.lost_the_way()
	if kind == "mimic":
		r.feigning = false
	if kind == "keeper":
		r.where = r.Where.HERE
	struck = false
	var limit := int((metres / float(SPEED[kind]) * 1.8 + 9.0) / DT)
	for i in limit:
		gs.attack_hold = 0.0
		if kind == "listener":
			if p.global_position.distance_to(r.global_position) < r.TOUCH + 0.1:
				return true   # it stands where it heard you, a hand's width off
			if i % 30 == 0:
				r.hear(to)
		if "trace" in OS.get_cmdline_user_args() and i % 15 == 0:
			print("     ", i, " ", r.state_name(), " ", r.global_position - r.bounds.get_center(), " open ", r._open, " end ", r._at_end, " i ", r._path_i, "/", r._path.size(), " v ", r.velocity, " fl ", r.is_on_floor(), " y ", r.global_position.y, " hits ", range(r.get_slide_collision_count()).map(func(k: int) -> Array: return [r.get_slide_collision(k).get_normal(), r.get_slide_collision(k).get_position() - r.global_position, r.get_slide_collision(k).get_travel()]))
		if kind == "keeper":
			r._here(DT)
		else:
			r._physics_process(DT)
		if struck:
			return true
	return false


## What's solid within a step of `r`.
func near(r: Node3D, mid: Vector3) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	q.shape = ball
	q.transform.origin = r.global_position + Vector3(0, 0.5, 0)
	return main.get_world_3d().direct_space_state.intersect_shape(q).map(func(h: Dictionary) -> Array:
		var cs: Node3D = h.collider.shape_owner_get_owner(h.collider.shape_find_owner(h.shape))
		return [h.collider.name, cs.global_position - mid, cs.shape.get("size")])


func try_room(name_: String, box: AABB, spots: Array, region: String) -> void:
	if only_room != "" and not name_.to_lower().contains(only_room):
		return
	if spots.is_empty():
		spots = [[box.get_center() * Vector3(1, 0, 1) + Vector3(0, box.position.y + 1.05, 0), 0.0, "middle"]]
	turn += 1
	if (turn - 1) % part[1] + 1 != part[0]:
		return
	rooms += 1
	var skip := [main.player.get_rid()]
	for kind: String in WHO[region]:
		if not only_kinds.is_empty() and kind not in only_kinds:
			continue
		var r := make(kind, box)
		skip.append(r.get_rid())
		var size := [0.42, 2.0] if kind == "keeper" else [0.3, 1.5]
		for s in spots:
			var from: Vector3 = s[0]
			var far := floor_from(box, from, size[0], size[1], skip)
			if far.is_empty():
				continue
			var c0: Vector2i = far.keys()[0]
			var open_ := Vector3(box.position.x + (c0.x + 0.5) * CELL, from.y, box.position.z + (c0.y + 0.5) * CELL)
			if s.size() == 2 and kind == "member" and open_.distance_to(from) > 1.6 and not cramped.has(name_):
				cramped.append(name_)   # (a bed's own spot is its middle: they get up beside it)
			if s.size() > 2 or kind == "keeper":   # nobody starts here (the Keeper comes in by the doors): from the open floor nearest it
				from = open_
			for to: Array in places(box, from, far, points):
				ways += 1
				if not comes(r, kind, from, to[0], to[1]):
					bad[name_] = bad.get(name_, []) + [kind]
					if list:
						if "debug" in OS.get_cmdline_user_args():
							print("  >> open %s, end %s, path %s of %s, shake %.2f, vel %s, near %s" % [r._open, r._at_end, r._path_i, Array(r._path).map(func(x: Vector3) -> Vector3: return x - box.get_center()), r._shake, r.velocity, near(r, box.get_center())])
						print("  stuck: %s, %s from %s to %s (%.1f m round), ends %s %s" % [name_, kind, from - box.get_center(), (to[0] as Vector3) - box.get_center(), to[1], r.global_position - box.get_center(), r.state_name()])
				await physics_frame
		r.queue_free()
		await physics_frame


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kinds="): only_kinds = Array(a.trim_prefix("kinds=").split(","))
		if a.begins_with("room="): only_room = a.trim_prefix("room=").to_lower()
		if a.begins_with("points="): points = int(a.trim_prefix("points="))
		if a.begins_with("part="): part = Array(a.trim_prefix("part=").split("/")).map(func(x: String) -> int: return int(x))
		if a == "list": list = true
		if a.begins_with("seed="): seed_ = int(a.trim_prefix("seed="))
	load("res://scripts/story_events.gd").muted = true
	gs = root.get_node("GameState")
	gs.reset_all(); gs.force_seed = seed_; gs.pending = "night"; gs.tutorial_seen = true
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(5)
	main.set_physics_process(false)
	main.set_process(false)
	main.player.set_physics_process(false)
	main.player.set_process(false)
	PhysicsServer3D.body_set_mode(main.player.get_rid(), PhysicsServer3D.BODY_MODE_STATIC)   # it's put down and stays put
	for r in main.residents:
		r.queue_free()
	main.residents.clear()
	await frames(2)

	# --- the story's rooms, each of their layouts
	for name_: String in STORY:
		var how: Array = STORY[name_]
		if only_room != "" and not name_.to_lower().contains(only_room):
			continue
		for v in int(how[1]):
			var old: Node = main.get_node_or_null(name_.replace(" ", ""))
			if old: old.free()
			main._spots[name_] = []
			var rng := RandomNumberGenerator.new()
			for seed_ in 200:   # a stream whose first draw is this layout
				rng.seed = seed_
				if rng.randi_range(0, int(how[1]) - 1) == v:
					rng.seed = seed_
					break
			gs._streams["layout"] = rng
			main.callv(how[0], [[]] if how[0] == "_build_lab_corridor" else [])
			await frames(3)
			await try_room("%s [%s]" % [name_, main._layout[name_]], main._bounds[name_], main._spots.get(name_, []), how[2])

	# --- every random room, each of its layouts
	var at := Vector3(-600, 0, -600)   # one at a time, clear of the compound and near enough that a millimetre still counts
	for kit in main.ROOM_KITS:
		for t: Dictionary in kit.TEMPLATES:
			if only_room != "" and not ("%s []" % t.name).to_lower().contains(only_room):
				continue
			for v in t.variants:
				var size: Vector2 = t.size
				var name_ := "%s [%s]" % [t.name, v]
				var room: Node3D = main._room_shell("Way", at, size.x, size.y, t.floor, t.wall, t.get("ceil", "ceil_plaster"), t.get("fixture", "pendant"), t.get("edges", {}))
				main._spots[name_] = []
				main.random_rooms[name_] = {"region": t.region, "tags": t.tags, "id": t.id, "index": 0}
				var annexes: int = main._annexes.size()
				kit.call(t.build, main, room, v, {"id": t.id, "name": name_, "center": at, "needs": []})
				await frames(3)
				await try_room(name_, AABB(at + Vector3(-size.x / 2, -1, -size.y / 2), Vector3(size.x, 5, size.y)), main._spots[name_], t.region)
				main.random_rooms.erase(name_)
				main._annexes.resize(annexes)
				room.free()
				await frames(2)

	var n := 0
	for k in bad:
		n += bad[k].size()
		print("  %s: %d (%s)" % [k, bad[k].size(), ", ".join(bad[k])])
	check(rooms > 0 and ways > 0, "walked %d ways to the reporter in %d rooms and layouts" % [ways, rooms])
	check(bad.is_empty(), "everyone gets round the furniture and strikes (%d of %d ways don't, in %d rooms and layouts)" % [n, ways, bad.size()])
	check(cramped.is_empty(), "nobody starts the night inside the furniture (%s)" % ", ".join(cramped))
	gs.reset_all()
	print("RESULT: %s" % ("ALL PASSED" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)

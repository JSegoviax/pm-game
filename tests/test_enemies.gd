extends SceneTree
## Headless test: the Tireless (leaps, can be dodged, can be put to rest) and the Keeper (follows
## you through doors, waits outside safe rooms, can't take the lift, can't be finished).
## Run: godot --headless --path . -s tests/test_enemies.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func secs(t: float) -> void:
	await create_timer(t).timeout
	await process_frame

var gs
var main

func _night() -> void:
	if main:
		main.queue_free()
		await frames(3)
	# The scripted events would hold residents and move the alert; this test checks the
	# enemies, and test_story_slice.gd covers the events
	load("res://scripts/story_events.gd").muted = true
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(20)
	main._tut_step = -1
	paused = false


func _find(id: String):
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == id:
			return r
	return null


## Puts the reporter in a room the way a door would (so the Keeper notices the move).
func _go(pos: Vector3, from_door := Vector3.INF) -> void:
	var p = main.player
	if from_door != Vector3.INF:
		p.global_position = from_door
		await frames(2)
	await main._travel(pos, 0.0, "")
	await frames(2)


func _initialize() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.reset_all()
	gs.force_seed = 1   # a night whose racks brush the shoulder of anything that leaps here: it still has to
	await _night()
	var p = main.player

	# ------------------------------------------------------------ the Tireless
	var T = _find("tireless_a")
	check(T != null and T.kind == "tireless", "a Tireless is in Cold Storage tonight")
	check(_find("tireless_b") == null, "none upstairs while the gate is still shut")
	if T == null:
		quit(1)
		return
	for r in main.residents:   # keep Cold Storage to just the one
		if r != T and r.bounds == T.bounds and r.can_finish():
			r.start_dead("burned")
	check(not T.can_talk() and T.state == T.State.IDLE, "it waits, and doesn't talk")
	var tris: int = T._body.triangle_count()
	check(tris > 200 and tris < 2500, "its model is PS1-sized (%d triangles)" % tris)
	check(T._body.find_children("*", "MeshInstance3D", true, false).size() <= 6, "and costs a handful of draw calls")

	var C: Vector3 = main.COLD
	var home: Vector3 = T.global_position
	# Stand 4.5 m off it, in clear line, and keep still: it comes, shrieks, leaps
	var dir := (C - home)
	dir.y = 0.0
	dir = dir.normalized()
	p.health = 5
	p.global_position = _clear_spot(T, dir, 4.5)
	p.face(0.0)
	var saw_windup := false
	var leap_dir := Vector3.ZERO
	for i in 200:
		await secs(0.03)
		if T.state == T.State.WINDUP and not T._slash:
			saw_windup = true
			leap_dir = T._leap_dir
			break
	check(T.is_hostile(), "it hunts you on sight (%s)" % T.state_name())
	check(saw_windup, "a few metres out it drops and shrieks before it leaps")
	check(gs.chase >= 0.55, "the danger level says a Tireless is after you (%.2f)" % gs.chase)
	# Step out of its line before it springs
	var side := Vector3(-leap_dir.z, 0, leap_dir.x)
	p.global_position += side * 1.8
	await secs(0.9)
	check(p.health == 5, "stepping out of its line, the leap misses (health %d)" % p.health)
	check(T.state in [T.State.RECOVER, T.State.STALKING, T.State.WINDUP, T.State.LUNGE], "and it skids (%s)" % T.state_name())

	# Stand in the line and it lands: two pieces of health. Start its spring by hand, aimed
	# straight at you, so the check doesn't hang on where its weaving took it.
	await secs(1.5)
	var to_p: Vector3 = p.global_position - T.global_position
	to_p.y = 0.0
	p.global_position = _clear_spot(T, to_p.normalized(), 3.0)
	to_p = p.global_position - T.global_position
	to_p.y = 0.0
	p._stagger = 0.0
	T._slash = false
	T._leap_dir = to_p.normalized()
	T.state = T.State.WINDUP
	T._timer = 0.2
	var before: int = p.health
	var landed := false
	for i in 60:
		await secs(0.03)
		if p.health < before:
			landed = true
			break
	check(landed and before - p.health == 2, "a leap that lands takes two pieces of health (%d to %d; %s, %.2f m, target %s)" % [before, p.health, T.state_name(), T.global_position.distance_to(p.global_position), T.target != null])

	# Put it down, then it can be burned
	p.health = 5
	T.damage(99, p.global_position)
	await frames(2)
	check(T.is_down() and T.can_finish(), "it goes down, and can be finished")
	gs.inventory.append("lamp_oil")
	main._finish_body(T)
	check(T.is_dead(), "burned, it stays down")

	# ------------------------------------------------------------ the Keeper, before anyone has been below
	var K = main.keeper
	check(K != null and K.kind == "keeper", "the Keeper is in the building")
	check(K.where == K.Where.DORMANT and not K.visible, "but he's nowhere to be seen before anyone has been below")
	check(not main._threats().has(K), "he isn't counted among the Kept you can put to rest")

	# ------------------------------------------------------------ once someone has been below
	gs.remember("been_below")
	gs.remember("keeper_met")
	gs.remember(main.LOCK_GATE)
	await _night()
	p = main.player
	K = main.keeper
	check(_find("tireless_b") != null, "with the gate open, a Tireless waits in the East Hallway")
	var tb = _find("tireless_b")
	if tb:
		tb.start_dead("burned")
	for r in main.residents:   # quiet the Foyer and the hallway for the chase
		if r != K and r.can_finish() and r.bounds in [main._bounds["Foyer"], main._bounds["East Hallway"]]:
			r.start_dead("burned")
	check(K.where == K.Where.DORMANT, "calm compound: he waits")
	gs.flags["alert"] = 2
	await secs(0.3)
	check(K.where == K.Where.DORMANT, "roused, but nobody has been below tonight: the house isn't his yet")
	gs.flags["below_tonight"] = true   # as if the reporter had just come back up the lift
	await secs(0.3)
	check(K.where == K.Where.COMING and K.hunt == 0, "roused, above ground: his first stretch opens and he's on his way (%d)" % K.where)
	check(gs.chase > 0.1 and gs.chase < 0.5, "the danger level says he's coming (%.2f)" % gs.chase)
	K.eta = 0.2
	await secs(0.5)
	check(K.where == K.Where.HERE and K.visible and K.room == main._room, "he comes through the door into your room (%s)" % K.room)
	check(gs.chase >= 0.99, "the danger level says he's here (%.2f)" % gs.chase)
	var tk: int = K._body.triangle_count()
	check(tk > 200 and tk < 3000, "his model is PS1-sized (%d triangles)" % tk)
	check(K.global_position.distance_to(p.global_position) > 1.2, "he doesn't come in on top of you")

	# His swing: slow to come, two pieces of health
	p.health = 5
	p._stagger = 0.0
	p.global_position = K.global_position - K.global_transform.basis.z * 1.4
	K.state = K.State.STALKING
	var swung := false
	for i in 100:
		await secs(0.03)
		if K.state == K.State.WINDUP:
			swung = true
			break
	check(swung, "up close he lifts the keys over his head")
	await secs(1.5)
	check(p.health == 3, "and brings them down for two pieces of health (health %d)" % p.health)

	# He can't be killed for good
	p.health = 5
	K.state = K.State.STALKING
	K.damage(999, p.global_position)
	await frames(2)
	check(K.is_down(), "enough damage puts him on one knee")
	check(K._timer > 40.0 / K.fury, "and keeps him there about a minute (%.0f s)" % K._timer)
	check(int(gs.flags.get("keeper_drops", 0)) == 1 and _dropped("rounds#keeper1"), "something falls from his habit: rounds")
	check(main._resident_prompt(K) in ["", "Examine"], "there's no finishing him (%s)" % main._resident_prompt(K))
	gs.inventory.append("lamp_oil")
	main._finish_body(K)
	check(gs.has_item("lamp_oil") and not K.is_dead(), "and the oil isn't wasted on him")
	K._timer = 0.1
	await secs(RISE_WAIT)
	check(K.hunt == -1 and K.where == K.Where.DORMANT and not K.visible and gs.flags.get("keeper_beaten_house", false),
		"put down, he gets up and goes: done with you for this stretch, as in RE3 (%d, %d)" % [K.hunt, K.where])
	await secs(0.5)
	check(K.where == K.Where.DORMANT, "and the same stretch doesn't bring him back")
	K.release_now(0.1)   # the debug menu's send, for the rest of this test
	await secs(0.6)
	check(K.where == K.Where.HERE and K.is_hostile() and K.hp == K.max_hp(), "sent again, he comes back whole (%s, %d hp)" % [K.state_name(), K.hp])

	# Outside Hardcore (v0.9.33): leave by a door and he stays behind, then gives up
	var room_before: String = main._room
	var back_at: Vector3 = p.global_position
	var target_room := "East Hallway"
	var dest: Vector3 = main.HALL + Vector3(0, 0.05, 0)
	check(gs.mode == "story" and not K.follows(), "in the story, he doesn't follow through doors")
	await _go(dest, p.global_position)
	check(K.where == K.Where.WAITING and K.room == room_before and K.eta <= K.STAY_WAIT, "leave and he stays in the room you left (%s, %d)" % [K.room, K.where])
	await _go(back_at, dest)
	await secs(0.2)
	check(main._room == room_before and K.where == K.Where.HERE, "come straight back and he's right there (%d, %s, %s)" % [K.where, main._room, K.room])
	await _go(dest, p.global_position)
	K.eta = 0.05
	await secs(0.3)
	check(K.where == K.Where.AWAY and not K.visible, "a little later he gives up, until he comes looking again (%d)" % K.where)
	K.release_now(0.1)
	await secs(0.6)
	await _go(back_at, dest)
	K.release_now(0.1)
	await secs(0.6)
	check(K.where == K.Where.HERE and K.room == room_before, "he comes looking again (%s)" % K.room)

	# Hardcore: leave by a door and he follows through the same door, a while later
	gs.mode = "hardcore"
	await _go(dest, p.global_position)
	check(main._room == target_room, "you're in the hallway (%s)" % main._room)
	check(K.where == K.Where.COMING and not K.visible, "he's not in the room yet: he's coming")
	var delay: float = K.eta
	check(delay >= K.FOLLOW_MIN / K.fury - 0.5 and delay <= K.FOLLOW_DELAY, "he follows after a few seconds (%.1f s)" % delay)
	p.global_position = dest + Vector3(0, 0, -4.0)
	K.eta = 0.1
	await secs(0.4)
	check(K.where == K.Where.HERE and K.room == target_room, "and comes through after you (%s)" % K.room)
	check(K.chases >= 2 and K._follow_delay() <= delay + 0.5, "each time he catches up, he follows sooner")
	gs.mode = "story"

	# A safe room: he waits outside, then gives up
	await _go(main.RECORDS + Vector3(-2.2, 0.05, 1.0), K.global_position + Vector3(0, 0, 0.5))
	check(main._room == "Records Room", "you're in the Records Room")
	check(K.where == K.Where.WAITING and K.room == target_room, "he waits outside, in the hallway")
	check(gs.chase < 0.3, "nothing gets you in a safe room (%.2f)" % gs.chase)
	K.eta = 0.1
	await secs(0.3)
	check(K.where == K.Where.AWAY, "after a while, he gives up and goes")
	var rest: float = K.eta
	check(rest >= K.REST_MIN / K.fury - 0.5, "and stays away a while (%.0f s)" % rest)

	# The lift won't take his weight
	var lift := {}
	for d in main.doors:
		if d.get("style", "") == "lift":
			lift = d
	check(not lift.is_empty(), "there's a lift")
	K.where = K.Where.HERE
	K._player_moved("Infirmary", lift.pos + lift.inward * 0.8, "Lab Corridor", main.LAB_HALL, 0.0)
	check(K.where == K.Where.DORMANT and K.hunt == -1, "going down to the lab ends his stretch in the house: he's gone")
	check(gs.chase < 0.01, "and nothing is after you (%.2f)" % gs.chase)

	# The stretches of the night: the lab once you have the keycard
	await _go(main.LAB_HALL + Vector3(0, 0.05, 0))
	await secs(0.3)
	check(main._room == "Lab Corridor" and K.hunt == -1, "just down in the lab, he doesn't come (%s, %d)" % [main._room, K.hunt])
	gs.inventory.append("key_keycard")
	await secs(0.3)
	check(K.hunt == 1 and K.where == K.Where.COMING, "with the keycard, he comes down into the lab after you")
	# Down into the crypt: over
	await _go(main.OSSUARY + Vector3(0, 0.05, 0))
	await secs(0.3)
	check(K.hunt == -1 and K.where == K.Where.DORMANT, "going down into the crypt ends that stretch (%d, %d)" % [K.hunt, K.where])
	await _go(main.CHOIR + Vector3(0, 0.05, 0))
	await secs(0.3)
	check(K.hunt == 2 and K.where == K.Where.COMING, "in the Choir Nave, he comes down after you (%d)" % K.hunt)
	await _go(main.SANCTUM + Vector3(0, 0.05, 0))
	await secs(0.3)
	check(K.hunt == -1, "at the Sanctum, he stops (%d)" % K.hunt)
	await _go(main.CHOIR + Vector3(0, 0.05, 0))
	await secs(0.3)
	check(K.hunt == 3 and K.where == K.Where.COMING, "out of the Sanctum, he hunts you all the way out (%d)" % K.hunt)
	check(K.HUNTS[3].closes == "", "and that last stretch lasts the rest of the night")

	# Every knockdown in a night drops the next thing, better each time, then nothing
	for want in ["bandages", "hammer_spring", "rounds_box"]:
		K._appear(main._room, p.global_position + Vector3(0, 0, -2.0), 0.0)
		K.where = K.Where.HERE
		K.hp = K.max_hp()
		K.state = K.State.STALKING
		K.damage(999, p.global_position)
		await frames(2)
		check(K.is_down() and _dropped("%s#keeper%d" % [want, int(gs.flags.keeper_drops)]), "the next knockdown drops %s" % want)
	K._timer = 0.1
	await secs(RISE_WAIT)
	check(K.hunt == -1 and gs.flags.get("keeper_beaten_way_out", false), "put down on the way out, he's gone for the night")
	await secs(0.5)
	check(K.hunt == -1 and K.where == K.Where.DORMANT, "and doesn't come back")
	K._appear(main._room, p.global_position + Vector3(0, 0, -2.0), 0.0)
	K.where = K.Where.HERE
	K.hp = K.max_hp()
	K.state = K.State.STALKING
	K.damage(999, p.global_position)
	await frames(2)
	check(int(gs.flags.get("keeper_drops", 0)) == 4, "and after four, his habit is empty")
	gs.inventory.append("revolver")
	var shots: int = gs.gun_bonus()
	main._take("hammer_spring#keeper3", Node3D.new(), {})
	await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
	main.hud._picked.emit(0)   # the pick-up screen: Pick up
	await frames(2)
	check(gs.gun_bonus() == shots + 2 and not gs.inventory.has("hammer_spring"), "the hammer spring makes the revolver hit harder, and takes no slot")
	main._take("rounds_box#keeper4", Node3D.new(), {})
	await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
	main.hud._picked.emit(0)
	await frames(2)
	K.where = K.Where.AWAY

	# Gunfire brings him sooner
	K.where = K.Where.COMING
	K.eta = 30.0
	K.hear(p.global_position)
	check(K.eta <= 3.6, "a gunshot hurries him")

	# The hard mode after the story runs: he's tougher and quicker
	var hp1: int = K.max_hp()
	var d1: float = K._follow_delay()
	K.fury = main.AWAKE_FURY
	check(K.max_hp() > hp1 and K._follow_delay() < d1, "once the Kept are awake, so is he: more health, follows sooner")

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

const RISE_WAIT := 2.2


## Did he drop `slot` (the item and which knockdown it was, as "rounds#keeper1")?
func _dropped(slot: String) -> bool:
	return gs.flags.has("keeper_dropped_" + slot)


## A spot `d` metres from the Tireless, as near `dir` as can be, with nothing in between
## (Cold Storage has racks, and the night's layout moves them).
func _clear_spot(T, dir: Vector3, d: float) -> Vector3:
	var p = main.player
	var had = T.target
	T.target = p
	var keep: Vector3 = p.global_position
	var found := keep
	for k in 24:
		var a := (k + 1) / 2 * (PI / 12.0) * (1.0 if k % 2 == 0 else -1.0)
		var spot: Vector3 = T.global_position + dir.rotated(Vector3.UP, a) * d
		spot.y = keep.y
		if not T.bounds.grow(-0.4).has_point(spot + Vector3(0, 0.5, 0)):
			continue
		p.global_position = spot
		if T._clear_line(spot) and T._clear_line(spot + Vector3(0, 0.4, 0)):
			found = spot
			break
	T.target = had
	return found

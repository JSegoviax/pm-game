extends SceneTree
## Headless test: the Lab's, the Crypt's and the Grounds' events (story spec, package 7): L01_going_down,
## L02_on_the_screen, L03_red_lamp, L06_what_you_left_behind, L07_ten_is_up, C01_the_skull,
## C02_keep_singing, C03_the_door_takes_three, the barred door (X03), the way the strays went,
## and G01_the_river, G02_the_small_stone and G03_the_rope.
## Run: godot --headless --path . -s tests/test_below_and_grounds.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

var gs
var main

func night(seed_: int, keep := false, setup := Callable()) -> void:
	if main != null:
		main.free()
		await frames(2)
	if not keep:
		gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = seed_
	if setup.is_valid():
		setup.call()
	gs.pending = "night"
	paused = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await physics_frame
	main.eggs.stringer.skip()   # the first night's man in the raincoat has a test of his own (test_stringer.gd)
	await frames(4)


func who(id: String) -> Node:
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == id:
			return r
	return null


## Waits for a menu, checks it offers `option` and picks it.
func pick(option: String) -> bool:
	for i in 60:
		if main.hud._choice_active and main.hud._options.has(option):
			main.hud._picked.emit(main.hud._options.find(option))
			await process_frame
			await process_frame
			return true
		await process_frame
	print("  no \"%s\" in %s" % [option, main.hud._options])
	return false


func said(text: String) -> bool:
	return gs.events.any(func(e) -> bool: return str(e.get("text", "")).contains(text) or str(e.get("body", "")).contains(text))


## The night with nobody in it but who's asked for, and nothing waiting to play.
func quiet(keep: Array) -> void:
	for r in main.residents.duplicate():
		if is_instance_valid(r) and not str(r.kind) in keep:
			main.residents.erase(r)
			r.process_mode = Node.PROCESS_MODE_DISABLED
			r.position.y = -70.0
	for r in main.residents:
		r._talked = true   # nobody stops the test for a chat
	main.story._queue.clear()
	for i in 1200:
		if main.story._running == "" and not main._busy:
			break
		main.story._queue.clear()
		await physics_frame
	await frames(2)


func go(room: String, at: Vector3) -> void:
	main.player.global_position = at
	main.player.velocity = Vector3.ZERO
	main._update_camera(true)
	await frames(4)


## Lets anything else playing finish, then offers the event again if it hasn't had its turn.
func offer(id: String, kind: String, ctx: Dictionary) -> void:
	for i in 40:
		if fired(id):
			return
		await quiet_story()
		if not fired(id):
			main.story.trigger(kind, ctx)
		await frames(2)


func quiet_story() -> void:
	for i in 1800:
		if main.story._running == "" and not main._busy:
			break
		await physics_frame
	main.story._queue.clear()


## Waits for `what` to be true, for up to `seconds` of the game.
func until(what: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await physics_frame
	return false


func fired(id: String) -> bool:
	return main.story.fired_tonight(id)


func door(from: String, to: String) -> Dictionary:
	for d in main.door_dicts:
		if str(d.room) == to and main._room_at(d.pos + d._inward * 0.7) == from:
			return d
	return {}


func open_house() -> void:
	gs.remember("door_infirmary_open")
	gs.remember("lift_powered")
	gs.remember("door_monitor_open")


func below() -> void:
	# ---- L01: the first ride is long, and the voice stops half way
	await night(411, false, open_house)
	await quiet(["observer", "keeper"])
	await go("Infirmary", main.INFIRMARY + Vector3(-1.5, 0.05, 3.0))
	await quiet_story()
	var lift := door("Infirmary", "Lab Corridor")
	var t0: float = gs.night_time
	main._use_door(lift)
	await until(func() -> bool: return main._room == "Lab Corridor" and not main._busy, 14.0)
	check(fired("L01_going_down") and gs.night_time - t0 > 5.0, "the first ride down takes its time (%.1f s)" % (gs.night_time - t0))
	check(said("the doctors are only") and said("clicks off in the middle"), "the speakers give out in the middle of a word")
	check(main.hud.get_node_or_null("StoryRide") == null, "nothing of the ride is left on the screen")
	check(main.ride_hold == 0.0, "the next ride is as short as before")

	# ---- L02: the Keeper on the other screen
	await quiet(["observer", "keeper"])
	main.keeper._park()          # if the real one is in the corridor, the scene leaves it to him
	main.keeper.held = true
	await go("Monitor Room", main.MONITOR + Vector3(1.0, 0.05, 0.5))
	await offer("L02_on_the_screen", "room_entered", {"room": "Monitor Room"})
	var seen: bool = await until(func() -> bool: return main.get_node_or_null("OnTheScreen") != null, 9.0)
	check(seen and main._bounds["Lab Corridor"].has_point(main.get_node("OnTheScreen").global_position + Vector3(0, 0.5, 0)), "somebody walks down the corridor on the screen")
	var held: Array = main._feeds.filter(func(f) -> bool: return f.has("held"))
	check(held.size() == 1 and not held[0].you, "one screen shows it, and it isn't the reporter's own")
	check(held.size() == 1 and main._cam_sees(held[0].held, main.LAB_HALL + Vector3(0.1, 1.2, 0.5)), "from a camera that has him in it")
	for f in main._feeds:   # they faced the wall on half the nights until v0.9.55
		var g: Transform3D = f.glass
		check(g.basis.z.dot(main.MONITOR - g.origin) > 0.5, "a live screen faces the room")
	await until(func() -> bool: return main.get_node_or_null("OnTheScreen") == null, 10.0)
	check(said("somebody very big") and (said("That's the warden") or said("You've met, then")), "and the man at the monitors says who it is")
	check(main._feeds.all(func(f) -> bool: return not f.has("held")), "then the screen goes back to its rounds")

	# ---- L07: the forms, and a strap
	await night(412, false, open_house)
	await quiet(["subject"])
	gs.flags["alert"] = 1
	await go("Trial Ward", main.WARD + Vector3(0, 0.05, 2.6))
	main.story.trigger("moment", {"room": "Trial Ward", "name": "forms_taken"})
	await frames(20)
	check(not fired("L07_ten_is_up"), "nobody gets up while the compound is only uneasy")
	gs.flags["alert"] = 2
	await offer("L07_ten_is_up", "moment", {"room": "Trial Ward", "name": "forms_taken"})
	var up: bool = await until(func() -> bool: return main.residents.any(func(r) -> bool: return is_instance_valid(r) and r.kind == "subject" and r.is_hostile()), 8.0)
	check(up and said("Subject 10 is out of bed"), "taking the forms once it's roused gets Subject 10 out of bed")
	check(main.residents.all(func(r) -> bool: return not is_instance_valid(r) or r.kind != "subject" or not r.is_hostile() or absf(r._body.rotation.x) < 0.3),
		"and on their feet, not lying down")

	# ---- L03: a door locks, never the only one, and opens again
	await night(413, false, open_house)
	await quiet([])
	var shut_somewhere := 0
	for r in ["East Hallway", "Chapel", "Welcome Hall", "Ossuary", "Cold Storage", "Records Room"]:
		var b: AABB = main._bounds[r]
		main.player.global_position = b.get_center() * Vector3(1, 0, 1) + Vector3(0, b.position.y + 1.05, 0)
		main._update_camera(true)
		await frames(1)
		var d: Dictionary = main.story.beats._door_to_shut()
		if d.is_empty():
			continue
		shut_somewhere += 1
		var others: Array = main.door_dicts.filter(func(e) -> bool:
			return e != d and main._room_at(e.pos + e._inward * 0.7) == r and (not e.has("flag") or gs.world(e.flag)))
		check(not others.is_empty() and main._room_at(d.pos + d._inward * 0.7) == r, "%s: the door he locks isn't the only way out" % r)
	check(shut_somewhere >= 3, "there is a door to lock in most rooms (%d)" % shut_somewhere)
	await quiet([])
	await go("East Hallway", main.HALL + Vector3(0, 0.05, 4.0))
	await offer("L03_red_lamp", "moment", {"room": "East Hallway", "name": "keeper_hunts"})
	await until(func() -> bool: return not main.story.beats._shut.is_empty(), 6.0)
	var locked: Dictionary = main.story.beats._shut
	check(not locked.is_empty() and main._door_prompt(locked) == "Examine door", "the Keeper's first stretch locks a door")
	if not locked.is_empty():
		var room: String = main._room
		main._use_door(locked)
		await frames(3)
		check(main._room == room and said("Locked, from the other side"), "it doesn't open")
		check(locked._lamp.light.light_color.g < 0.4, "its lamp is red")
		gs.night_time += 41.0
		await frames(3)
		check(not locked.has("shut") and locked._lamp.light.light_color.g > 0.7, "and before a minute's out it's open again")


func crypt() -> void:
	# ---- C01: the skull
	await night(420, false, open_house)
	await quiet(["listener"])
	await go("Ossuary", main.OSSUARY + Vector3(0, 0.05, 4.0))
	await offer("C01_the_skull", "room_entered", {"room": "Ossuary"})
	for r in main.residents:
		r._home = Vector3.ZERO
	check(await until(func() -> bool: return gs.events.any(func(e) -> bool: return e.type == "skull_fell"), 14.0), "a skull falls in the Ossuary")
	await frames(3)
	var near: Array = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and r.kind == "listener" and main._room_at(r.global_position) == "Ossuary")
	check(near.size() > 0 and near.all(func(r) -> bool: return r._heard.distance_to(main.player.global_position) > 4.0), "every blind one goes to it, across the room from the reporter")

	# ---- C02, C03: a tone for each seal, and one second of nothing
	await quiet([])
	var music = root.get_node("Music")
	await go("Choir Nave", main.CHOIR + Vector3(0, 0.05, -5.0))
	await frames(20)
	check(music.choir_pitch == 1.0, "the hymn starts where it should")
	var last := 1.0
	for i in 3:
		await quiet([])
		var s: String = main.puzzles.SEALS[i]
		gs.add_item(s)
		main.puzzles.set_seal(s)
		await until(func() -> bool: return is_equal_approx(music.choir_pitch, music.tone_for(i + 1)), 8.0)
		check(music.choir_pitch < last - 0.05, "seal %d: the hymn drops a tone (%.2f)" % [i + 1, music.choir_pitch])
		last = music.choir_pitch
		if i == 0:
			check(await until(func() -> bool: return said("drops a tone"), 8.0), "and a line says so, once")
	check(await until(func() -> bool: return gs.events.any(func(e) -> bool: return e.type == "choir_stopped"), 6.0) and fired("C03_the_door_takes_three"), "at the third seal the singing stops")
	await frames(90)
	check(music._hush_choir == 0.0, "for a second, and goes on")


func barred() -> void:
	# ---- X03: only from reporter three, only with a door open to bar, and always with a way round
	await night(431, false, open_house)
	check(gs.flags.keeper_bar.at == "", "nobody bars anything against reporter 1")
	await night(432, false, func() -> void: gs.meta.reporter = 3)
	check(gs.flags.keeper_bar.at == "", "nor if the Infirmary was never opened")
	var sides := {}
	for k in 6:
		await night(440 + k, false, func() -> void:
			gs.meta.reporter = 3
			open_house())
		var at: String = gs.flags.keeper_bar.at
		var inside: Dictionary = main._link_doors[at]["b" if at == "chapel_infirmary" else "a"]
		var outside: Dictionary = main.far_side(inside)
		var other: Dictionary = main._link_doors["infirmary_dorm" if at == "chapel_infirmary" else "chapel_infirmary"]
		if sides.has(at):
			continue
		sides[at] = true
		check(main._door_prompt(outside) == "Examine door" and main._door_prompt(inside) == "Lift the bar", "%s: barred, and only from inside" % at)
		check(not other.a.has("shut") and not other.b.has("shut") and main._door_prompt(other.a) == "Open door", "the Infirmary's other door is open")
		await quiet([])
		main._use_door(outside)
		await frames(3)
		check(said("DORMITORY DOOR WILL DO" if at == "chapel_infirmary" else "CHAPEL DOOR WILL DO"), "the card says which way is left")
		main._use_door(inside)
		await frames(3)
		check(not inside.has("shut") and not outside.has("shut") and main._door_prompt(outside) == "Open door", "lifting it opens both sides")
		check(main.get_node_or_null("KeepersBar") == null and main.get_node_or_null("WardensCard") == null, "and the bar and the card are gone")
	check(sides.size() == 2, "it can be either door")

	# ---- L06: from reporter two, the typing, only if the last one waits there
	await night(451, false, func() -> void: gs.meta.reporter = 2)
	await quiet(["reporter"])
	var here: bool = not main.story.beats.residents_in("Cold Storage").is_empty()
	await go("Cold Storage", main.COLD + Vector3(1.7, 0.05, 3.0))
	await frames(120)
	check(fired("L06_what_you_left_behind") == here, "typing is heard in Cold Storage when the last reporter's there (%s)" % here)


func grounds() -> void:
	# A night with all of them, and the strays let out by someone earlier
	await night(60, false, func() -> void:
		gs.meta.reporter = 2
		gs.remember("egg_strays"))
	for n in ["Pier", "Graveyard", "Bell Tower Foot", "Kennel"]:
		check(main.random_rooms.has(n), "seed 60 has the %s" % n)
	await quiet([])
	await go("Pier", main.get_node("Pier").global_position + Vector3(0, 0.05, -1.5))
	await offer("G01_the_river", "room_entered", {"room": "Pier"})
	check(await until(func() -> bool: return said("two lamps come on"), 9.0), "the car's lamps come on under the river")
	check(await until(func() -> bool: return said("the river's black again"), 12.0), "and go out")
	await quiet([])
	await go("Graveyard", main.get_node("Graveyard").global_position + Vector3(0, 0.05, 3.4))
	await offer("G02_the_small_stone", "room_entered", {"room": "Graveyard"})
	check(await until(func() -> bool: return said("down on one knee at the smallest stone"), 9.0), "somebody kneels at the small stone")
	check(await until(func() -> bool: return said("the stone is wet"), 10.0) and not main.player.frozen, "and isn't there")
	await quiet([])
	var rope: Array = get_nodes_in_group("bell_rope")
	await go("Bell Tower Foot", main.get_node("BellTowerFoot").global_position + Vector3(0.4, 0.05, 1.8))
	if not rope.is_empty():
		await offer("G03_the_rope", "room_entered", {"room": "Bell Tower Foot"})
		check(await until(func() -> bool: return absf(rope[0].rotation.z) > 0.05, 9.0), "the bell rope swings")
	var way: Array = main.door_dicts.filter(func(d) -> bool: return str(d.get("prompt", "")) == "Crawl under the boards")
	check(way.size() == 1 and "safe" in main.random_rooms[way[0].room].tags, "the strays' way goes to the grounds' safe room (%s)" % (str(way[0].room) if not way.is_empty() else "none"))
	if not way.is_empty():
		await quiet([])
		await main._use_door(way[0])
		check(main._room == way[0].room, "and the reporter fits")
	await night(60)
	check(not main.door_dicts.any(func(d) -> bool: return str(d.get("prompt", "")) == "Crawl under the boards"), "no gap until somebody lets them out")


func _initialize() -> void:
	gs = root.get_node("GameState")
	load("res://scripts/story_events.gd").muted = false
	Engine.time_scale = 1.0
	var only := OS.get_environment("ONLY")   # one part alone: below, crypt, barred or grounds
	for part in ["below", "crypt", "barred", "grounds"]:
		if only == "" or only == part:
			await call(part)
	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)

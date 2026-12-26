extends SceneTree
## Headless test: the compound turned over (scripts/overturned.gd), the spectacles' ending after
## Symphony of the Night's inverted castle. The spectacles show the green light over Father
## Ashgrove; a night in the compound turned over opens upside down and comes upright, its Kept are tougher, every
## reporter has Dracula's Sword, which cuts any of them down in one blow, and the light is in five
## of them, then in him.
## Run: godot --headless --path . -s tests/test_overturned.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func secs(t: float) -> void:
	await create_timer(t).timeout
	await process_frame

func start_night(gs, watch := Callable()) -> Node:
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	if watch.is_valid():
		await watch.call(main)
	await frames(20)
	main._tut_step = -1
	paused = false
	for i in 60:
		await secs(0.1)
		if main.hud._choice_active:
			main.hud._picked.emit(0)
			await frames(5)
			break
	return main

func end(main) -> void:
	main.queue_free()
	paused = false
	await frames(5)

## Answers the next few choices on screen, in order.
func answer(main, picks: Array) -> void:
	for pick in picks:
		for i in 200:
			if main.hud._choice_active:
				break
			await process_frame
		await frames(3)
		main.hud._picked.emit(pick)
		await frames(3)

func hosts(main) -> Array:
	return main.residents.filter(func(r) -> bool: return is_instance_valid(r) and r.has_meta("zero_host"))

func _initialize() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	var OV = load("res://scripts/overturned.gd")
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()

	check(gs.ITEMS.has("dracula_sword") and gs.ITEMS.dracula_sword.get("one_blow", false), "Dracula's Sword is an item that kills in one blow")
	check(not OV.open(), "the compound turned over isn't open before anyone looks")

	# ------------------------------------------------ the story: the spectacles show the light
	var main = await start_night(gs)
	check(not main.overturned.can_look(), "without the spectacles there's nothing to look through")
	gs.add_item("observer_lenses")
	check(main.overturned.can_look(), "carrying the spectacles in the story, you can look at him through them")
	var said := []
	main.get_tree().paused = true
	var looking = func() -> void: said.append(await main.overturned.founder_reveal("Father Silas Ashgrove"))
	looking.call()
	await answer(main, [0, 0, 0, 0])
	check(said.size() == 1 and said[0] == false, "taking the spectacles off leaves things as they were")
	said.clear()
	looking.call()
	await answer(main, [0, 0, 1])
	check(said.size() == 1 and said[0] == true, "keeping on looking is the way into the compound turned over")
	main.get_tree().paused = false
	var cams_story: Array = main.zones.map(func(z) -> Camera3D: return z.camera)
	check(cams_story.all(func(c) -> bool: return c.global_basis.y.y > 0.0), "the story's cameras are the right way up")
	await end(main)

	# ------------------------------------------------ the compound turned over
	gs.meta.reporter = 3
	gs.save_meta()
	gs.begin_mode("overturned")
	check(gs.mode == "overturned" and gs.profile == "overturned", "it's a compound of its own")
	check(gs.world("story_printed"), "awake, with every door the story opened")
	var seen := {}
	main = await start_night(gs, func(m) -> void:
		var c: Camera3D = m.get_viewport().get_camera_3d()
		seen.up_first = c.global_basis.y.y
		seen.held = m.player.frozen
		await secs(OV.HANG_TIME + OV.TURN_TIME * 0.5)
		seen.label = m.hud.place_text()
		seen.safe = gs.attacks_held()
		for i in 200:
			if not m.overturned.turning: break
			await secs(0.05)
		seen.up_last = c.global_basis.y.y
		seen.freed = not m.player.frozen)
	check(seen.up_first < 0.0 and seen.held, "the night opens upside down, and the reporter holds still for it (up is %.2f)" % seen.up_first)
	check(seen.label == OV.NAME, "the place's name comes up as the view turns (%s)" % seen.label)
	check(seen.safe, "nobody can hit the reporter meanwhile")
	check(seen.up_last > 0.9 or seen.up_last > 0.0 and seen.freed, "then the view is upright, and the reporter can move (up is %.2f)" % seen.up_last)
	check(OV.open(), "the title offers it once a reporter has been in it")
	check(int(gs.meta.reporter) == 3, "the same reporter goes on, by the same number (%d)" % int(gs.meta.reporter))
	var cams: Array = main.zones.map(func(z) -> Camera3D: return z.camera)
	check(cams.all(func(c) -> bool: return c.global_basis.y.y > 0.0), "every camera in the compound is the right way up")
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	check(main._wait_card_text(false, false).contains(OV.NAME) and main.overturned.status_line().contains(OV.NAME), "the card over the build and the pause menu say where you are")
	check(gs.has_item("dracula_sword") and gs.equipped == "dracula_sword", "the reporter has Dracula's Sword in hand")
	var kept: Array = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and r.kind not in main.AWAKE_CALM and r.kind != "founder")
	check(not kept.is_empty() and kept.all(func(r) -> bool: return r.fury >= OV.FURY and r.blow >= OV.BLOW), "the Kept are quicker and every blow takes two")
	var f = null
	for r in main.residents:
		if is_instance_valid(r) and r.kind == "founder":
			f = r
	check(f != null and not f.takeable and f.threshold == 99, "Father Ashgrove is at his desk, quiet")
	var hs: Array = hosts(main)
	check(hs.size() == OV.HOSTS, "the green light is in five of the Kept (%d)" % hs.size())
	var rooms := {}
	for h in hs:
		rooms[h.home_room] = true
	check(rooms.size() >= 4, "spread over the compound (%s)" % [rooms.keys()])
	check(hs.all(func(h) -> bool: return h.has_node("ZeroLight")), "each has a green light over its head")
	check(main.overturned.status_line().contains("five"), "the pause menu says how many are left")

	# The stick moves the reporter as it does everywhere: up is away from the camera
	var p = main.player
	p.global_position = main.START_POS
	await frames(3)
	cam = main.get_viewport().get_camera_3d()
	for i in 40:
		p._direct(Vector2(0, -1), 0.05)
	var toward: Vector3 = cam.global_position - p.global_position
	toward.y = 0.0
	var v: Vector3 = p.velocity
	v.y = 0.0
	check(v.length() > 0.1 and v.normalized().dot(toward.normalized()) < -0.3, "pushing up walks away from the camera, as in the ordinary house")
	# A conversation's close shot and a scripted cut are upright too
	main.story.beats.cut(p.global_position + Vector3(0, 1.6, 2), p.global_position + Vector3(0, 1, 0), 0.3)
	check(main.get_viewport().get_camera_3d().global_basis.y.y > 0.0, "a scripted camera cut is upright")
	await secs(0.5)

	# One cut: down, and finished for good
	var h = hs[0]
	h.global_position = p.global_position + Vector3(0, 0, -1.2)
	h.state = h.State.STALKING
	h.provoked = true
	h.hp = 50
	main._sword_cut(h)
	await secs(h.FALL_TIME + 0.4)
	check(h.is_dead() and h.finished_by == "sword", "one cut from the sword finishes a body that had 50 to give (%s)" % h.state_name())
	check(OV.cut() == 1 and not h.has_meta("zero_host"), "the light leaves it, and the compound remembers one down")
	check(main.overturned.status_line().contains("four"), "four left")
	# It cuts down the tough ones too
	var t = null
	for r in main.residents:
		if is_instance_valid(r) and r.kind == "tireless" and not r.is_dead():
			t = r
	if t:
		t.state = t.State.STALKING
		t.hp = 99
		check(t.cut_down(p.global_position) and t.is_down(), "the Tireless go down in one blow")
	check(gs.finish_how() == "sword", "a body on the floor is finished with the sword")

	# The last of the five: the light has only him, and he gets up
	gs.meta.world["zero_cut"] = OV.HOSTS - 1
	h = hs[1]
	h.state = h.State.STALKING
	main._sword_cut(h)
	await secs(h.FALL_TIME + 3.6)
	check(OV.left() == 0, "all five cut down")
	check(f.takeable and f.threshold == 0 and f.is_target() and f.has_node("ZeroLight"), "Father Ashgrove gets up, the light over him, and can be struck")
	# Cut him down: the ending
	f.state = f.State.STALKING
	# He's the one it takes more than one cut for (tests/test_inverted_gifts.gd has the numbers)
	main._sword_cut(f)
	check(not f.is_down(), "one cut doesn't put him down: the light holds him up")
	for i in 3:
		main._sword_cut(f)
	await secs(f.FALL_TIME + 0.6)
	check(f.is_dead(), "the fourth does, for good")
	check(load("res://scripts/endings.gd").found().has("overturned"), "the ending is found: the right way up")
	check(gs.story_meta().get("overturned_won", false), "the story remembers it")
	await end(main)

	gs.erase_mode("overturned")
	gs.back_to_story()
	check(load("res://scripts/endings.gd").found().has("overturned"), "and still counts it once the compound is put right and its file is gone")
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

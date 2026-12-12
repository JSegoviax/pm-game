extends SceneTree
## The Deck speed work (fable review, fix 9): one shadowed light a room, cameras that stop at
## their own room, the play log written off the game's thread, and the speed test itself.
## Run with a screen for the draw-call budget; headless it checks everything else.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tests/test_speed.gd

const DRAW_BUDGET := 210   # the most draw calls any one room may cost (it was 261 before the fixes)

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	await process_frame
	var gs := root.get_node("GameState")
	var plog := root.get_node("PlayLog")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = 20261211
	gs.pending = "night"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		await process_frame
		if main._started:
			break
	check(main._started, "the night starts")
	await frames(10)

	# --- one shadowed light a room
	var worst := 0
	var worst_room := ""
	var lit := 0
	for room in main._bounds:
		var box: AABB = (main._bounds[room] as AABB).grow(0.5)
		var n := 0
		for l in main.find_children("*", "OmniLight3D", true, false):
			if (l as Light3D).shadow_enabled and box.has_point(l.global_position):
				n += 1
		lit += 1 if n > 0 else 0
		if n > worst:
			worst = n
			worst_room = room
	check(worst <= 2, "no room has a crowd of shadowed lights (most: %d, %s)" % [worst, worst_room])
	check(lit >= main._bounds.size() / 2, "rooms still have a light that casts shadows (%d of %d)" % [lit, main._bounds.size()])

	# --- cameras stop at their own room, and still see all of it
	var short := 0
	var cut := 0
	for z in main.zones:
		var cam: Camera3D = z.camera
		if not main._bounds.has(z.room):
			continue
		if cam.far < 200.0:
			short += 1
		for i in 8:
			if cam.global_position.distance_to((main._bounds[z.room] as AABB).get_endpoint(i)) > cam.far:
				cut += 1
	check(short == main.zones.size(), "every camera has a far limit (%d of %d)" % [short, main.zones.size()])
	check(cut == 0, "no camera's limit cuts off a corner of its own room")

	# --- the speed test runs, leaves the night alone, and stays inside the budget
	var was_cam := get_root().get_camera_3d()
	var was_pos: Vector3 = main.player.global_position
	var was_room: String = main._room
	var bench = load("res://scripts/benchmark.gd").new()
	bench.main = main
	main.add_child(bench)
	await bench.run()
	check(bench.rows.size() == main._bounds.size() or bench.rows.size() >= 40, "it measures every room (%d)" % bench.rows.size())
	check(bench.report().size() == bench.rows.size() + 1, "its report has a line a room and a summary")
	check(str(bench.page()).contains("Slowest rooms"), "its page names the slowest rooms")
	check(bench.summary().rooms == bench.rows.size(), "its summary counts the rooms")
	await frames(3)
	check(get_root().get_camera_3d() == was_cam, "the view is back under the reporter's camera")
	check(main.player.global_position.distance_to(was_pos) < 0.5 and main._room == was_room, "the reporter hasn't moved")
	var most := 0
	var where := ""
	for r in bench.rows:
		if r.draws > most:
			most = r.draws
			where = r.room
	if most > 0:
		check(most <= DRAW_BUDGET, "no room costs more than %d draw calls (most: %d, %s)" % [DRAW_BUDGET, most, where])
	else:
		print("SKIP the draw-call budget needs a screen")
	bench.queue_free()

	# --- the play log's regular rewrite happens off the game's thread, and nothing is lost
	if plog._enabled and plog.file_name != "":
		var before: int = plog.writes_behind
		plog.note("speed test marker one")
		plog._write_behind()
		check(plog.writes_behind == before + 1 or not OS.has_feature("threads"), "a regular rewrite goes behind")
		plog.note("speed test marker two")
		plog.write()
		var text := FileAccess.get_file_as_string(plog.path())
		check(text.contains("speed test marker one") and text.contains("speed test marker two"), "a write that must land waits for the one behind it and keeps every line")
		var big := []
		for i in 4000:
			big.append("    00:00  00:00  filler line %d for timing the rewrite" % i)
		var keep: Array = plog.lines.duplicate()
		plog.lines.append_array(big)
		var t0 := Time.get_ticks_usec()
		plog._write_behind()
		var hand_off := (Time.get_ticks_usec() - t0) / 1000.0
		plog._wait_for_write()
		print("NOTE handing a 4000-line log to the writer took %.2f ms on the game's thread" % hand_off)
		plog.lines = keep
		plog.write()
	else:
		print("SKIP the play log is off here")

	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

extends SceneTree
## Headless test: wherever you stand, the active camera keeps the reporter on screen.
## Run: godot --headless --path . -s tests/test_room_coverage.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

func _initialize() -> void:
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var t0 := Time.get_ticks_msec()
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	# The night builds over several frames behind its card. Ten physics frames used to be the wait,
	# and on a slow frame several of those pass at once: the rooms weren't drawn yet and every room
	# reported "0 of 0 spots". Wait for the night itself.
	for i in 600:
		if main._started: break
		await process_frame
	for i in 10: await physics_frame
	await process_frame
	for r in main.residents:
		r.set_physics_process(false)
		r.global_position += Vector3(0, -50, 0)
	var lost_total := []
	for room in main._bounds:
		var pts: Array = main._floor_points(room)
		var seen := 0
		var lost := []
		for p in pts:
			var cam: Camera3D = main._camera_for(p)
			if cam != null and main._cam_sees(cam, p + Vector3(0, 1.0, 0)):
				seen += 1
			else:
				lost.append(p.snapped(Vector3.ONE * 0.1))
		var share := float(seen) / maxf(1, pts.size())
		check(share >= 0.95, "%s: reporter on screen at %d of %d spots (%d%%)%s" % [room, seen, pts.size(), int(share * 100), "" if lost.is_empty() else "  lost at " + str(lost.slice(0, 4))])
	print("cameras: %d zones" % main.zones.size())
	# A night with the same seed draws the same layouts and gets the same camera plan back.
	# (Each room has several layouts; test_lab_and_crypt checks every one of them.)
	# A camera put back from the plan can differ from the planned one in the last bit of a float,
	# so cameras are matched with is_equal_approx, not by their printed numbers: on some nights a
	# printed 0.55316 came back as 0.553159 and the check failed for a camera that hadn't moved.
	var plan_of := func(m) -> Array:
		var out := []
		for z in m.zones:
			var t: Transform3D = (z.camera as Camera3D).global_transform
			out.append([z.room, z.box, t, str([z.room, z.box, t.origin.snapped(Vector3.ONE * 0.01), (-t.basis.z).snapped(Vector3.ONE * 0.01)])])
		out.sort_custom(func(a, b) -> bool: return a[3] < b[3])
		return out
	var same_plan := func(a: Array, b: Array) -> bool:
		if a.size() != b.size():
			return false
		for i in a.size():
			if a[i][0] != b[i][0] or a[i][1] != b[i][1] or not (a[i][2] as Transform3D).is_equal_approx(b[i][2]):
				print("  differs: %s" % a[i][3])
				return false
		return true
	var before: Array = plan_of.call(main)
	var seed: int = gs.night_seed
	main.queue_free(); await process_frame
	gs.pending = "night"
	gs.force_seed = seed
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	var after: Array = plan_of.call(main)
	check(same_plan.call(before, after), "the same layouts get the same camera plan back (%d zones)" % after.size())
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)

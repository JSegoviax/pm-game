extends SceneTree
## A Kept on the floor when you pause at a typewriter is still on the floor when you continue,
## with the time it had left (fable review, fix 12). And who gets the Debug menu.

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func night(mode: String) -> Node:
	var gs := root.get_node("GameState")
	gs.pending = mode
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		await process_frame
		if main._started:
			break
	return main


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	await process_frame
	var gs := root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = 20261211
	var main := await night("night")
	check(main._started, "the night starts")
	await frames(10)

	# Two Kept: one put on the floor, one only made hostile
	var floor_one: Node3D = null
	var up_one: Node3D = null
	for r in main.residents:
		if r.kind in ["sleeper", "subject", "reporter", "observer"] or not r.has_method("down_left"):
			continue
		if floor_one == null:
			floor_one = r
		elif up_one == null:
			up_one = r
	check(floor_one != null and up_one != null, "the night has Kept to test with")
	floor_one.start_hostile()
	gs.flags["met_" + floor_one.resident_id] = true
	floor_one.global_position += Vector3(0.6, 0, 0.4)
	floor_one._go_down()
	floor_one._timer = 23.0
	up_one.start_hostile()
	gs.flags["met_" + up_one.resident_id] = true
	await frames(30)
	var left: float = floor_one.down_left()
	var lay_at: Vector3 = floor_one.global_position
	check(left > 20.0 and left < 23.0, "a Kept on the floor knows how long it has left (%.1f s)" % left)
	check(up_one.down_left() == 0.0, "one on its feet has none")

	main.note_downed()
	var note: Variant = gs.flags.get("down_" + floor_one.resident_id)
	check(note is Dictionary and absf(float(note.t) - left) < 0.2, "the save notes who is on the floor and for how long")
	check(not gs.flags.has("down_" + up_one.resident_id), "and nobody else")
	check(gs.save_game(main.player.global_position, main.player.rotation.y, main.player.health), "the night is saved")
	var fid: String = floor_one.resident_id
	var uid: String = up_one.resident_id
	main.queue_free()
	await frames(5)

	# Continue
	main = await night("continue")
	check(main._started, "the saved night continues")
	var f2: Node3D = null
	var u2: Node3D = null
	for r in main.residents:
		if r.resident_id == fid:
			f2 = r
		elif r.resident_id == uid:
			u2 = r
	check(f2 != null and f2.is_down(), "the one on the floor is still on the floor")
	check(f2 != null and not f2.is_hostile(), "and not hostile yet")
	check(f2 != null and absf(f2.down_left() - left) < 2.5, "with the time it had left (%.1f s of %.1f)" % [f2.down_left() if f2 else -1.0, left])
	check(f2 != null and f2.global_position.distance_to(lay_at) < 0.3, "where it fell")
	check(u2 != null and u2.is_hostile() and not u2.is_down(), "the one on its feet is still up and hostile")
	# It gets up when its time is over, not before
	if f2:
		f2._timer = 0.3
		for i in 600:
			await physics_frame
			if not f2.is_down():
				break
		check(f2.is_hostile(), "when the time runs out it gets up, hostile")
		main.note_downed()
		check(not gs.flags.has("down_" + fid), "and the next save no longer has it on the floor")

	# Who gets the Debug menu
	check(gs.debug_tools(), "the Debug menu is there when run from the project folder")
	check(not gs.debug_tools_for(false, false, false), "a plain build has no Debug menu")
	check(gs.debug_tools_for(false, true, false), "a build with debug-tools.txt beside it has it")
	check(gs.debug_tools_for(false, false, true), "a build exported with the debug_tools tag has it")

	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

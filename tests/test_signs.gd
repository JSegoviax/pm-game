extends SceneTree
## Headless test: every word on a wall can be read on a Steam Deck.
## Run: godot --headless --path . -s tests/test_signs.gd [-- <seed> ...]
##
## For every sign lettering.gd hung tonight (its seen() does the measuring), from the fixed cameras of the room it's in: at least one
## camera shows the whole of it, with nothing standing in front of it, and its letters big enough
## (each pixel of a 5x7 letter near enough a whole pixel of the picture). Small plates you walk up to
## and read (lore.gd's files, which have a "Read" prompt) are listed, not failed.
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

func _initialize() -> void:
	var gs = root.get_node("GameState")
	var W = load("res://scripts/lettering.gd")
	var seeds := Array(OS.get_cmdline_user_args()).map(func(a) -> int: return int(a))
	if seeds.is_empty():
		seeds = [20261211, 777, 31]
	var words := {}
	for n in seeds:
		gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
		gs.force_seed = n
		var main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		for i in 900:
			if main._started: break
			await process_frame
		for r in main.residents:
			r.set_physics_process(false)
			r.global_position += Vector3(0, -50, 0)
		main.player.global_position += Vector3(0, -50, 0)
		for i in 3: await physics_frame
		for s: Dictionary in W.placed:
			if not is_instance_valid(s.node) or not main.is_ancestor_of(s.node):
				continue
			var at: Vector3 = s.node.global_position
			var front: Vector3 = s.node.global_transform.basis.z
			var room: String = main._room_at(at)
			var got := Vector2.ZERO
			var top := -1.0
			for cam in W.cameras(main, room):
				var one: float = W.best(main, [cam], at, front, s.size, s.letter)
				var how: Vector2 = W.seen(main, cam, at, front, s.size, s.letter)
				if OS.has_environment("SIGNS_ALL"):
					print("  ", s.words, " from ", cam.global_position.snapped(Vector3.ONE * 0.1), " fov ", cam.fov, ": ", how)
				if one > top:
					top = one
					got = how
			words["%s: %s" % [room, s.words]] = true
			var hung: String = str(s.node.get_parent().name)
			var line := "seed %d, %s: \"%s\" (%.0f%% in the clear, %.2f px a letter pixel)" % [n, room, s.words, got.x * 100.0, got.y]
			if hung.begins_with("File_") or hung.begins_with("Holder_"):
				print("read up close: " + line)
				continue
			check(got.x >= W.SHOWN and got.y >= W.ENOUGH, line)
			if W.behind_door(main, at, front, s.size - Vector2.ONE * s.letter * 2.0):
				check(false, line + " is clear of the doors")
		main.queue_free()
		await process_frame
		await process_frame
	check(words.size() >= 8, "there are signs to read (%d different ones)" % words.size())
	gs.reset_all()
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)

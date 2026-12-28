extends SceneTree
## Sound on and off in one press: the N key anywhere, and a row on the title, in the pause menu and
## in Settings.   godot --headless --path . -s tests/test_mute.gd

var fails := 0
var gs: Node
var main: Node


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func press_n() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_N
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


func quiet() -> bool:
	return AudioServer.is_bus_mute(0)


func row() -> int:
	for i in main.hud._options.size():
		if str(main.hud._options[i]).begins_with("Sound: "):
			return i
	return -1


func use() -> void:
	Input.action_press("interact"); await frames(2); Input.action_release("interact"); await frames(4)


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	await process_frame
	gs = root.get_node("GameState")
	gs.reset_all()
	gs.settings.sound = true
	gs.apply_settings()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	check(not quiet() and row() >= 0 and main.hud._options[row()] == "Sound: On", "the title has Sound: On")
	await press_n()
	check(quiet() and main.hud._options[row()] == "Sound: Off", "N silences it and the row says so")
	check(main.hud._sound_note.text.contains("N turns it back on"), "with a line saying how to undo it")
	check(int(gs.settings.master) == 8, "and the volume stays where it was")
	main.hud._sel = row()
	await use()
	check(not quiet() and main.hud._options[row()] == "Sound: On" and main.hud._sel == row(), "the row turns it on, and stays picked")
	main.queue_free()
	await frames(3)
	gs.pending = "night"
	gs.tutorial_seen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		await process_frame
		if main._started:
			break
	await frames(30)
	await press_n()
	check(quiet(), "N works in the middle of a night")
	main.menus.pause()
	await frames(5)
	check(row() >= 0 and main.hud._options[row()] == "Sound: Off", "the pause menu says it's off")
	main.hud._sel = row()
	await use()
	check(not quiet() and paused and main.hud._options[row()] == "Sound: On", "and turns it on without closing")
	await press_n()
	check(quiet(), "off again")
	main.menus._change(0, 1)
	check(not quiet(), "turning the volume up turns the sound on")
	gs.settings.master = 8
	gs.settings.sound = true
	gs.apply_settings()
	gs.save_settings()
	print("done, %d failed" % fails)
	quit(1 if fails > 0 else 0)

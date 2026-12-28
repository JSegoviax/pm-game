extends SceneTree
## Headless test: the pause menu, Settings and putting a night aside.
## Run: godot --headless --path . -s tests/test_menus.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(3)

func _initialize() -> void:
	var gs = root.get_node("GameState")
	var saved_settings: Dictionary = gs.settings.duplicate()
	gs.reset_all()
	gs.pending = "night"
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main = scene.instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(30)
	# Skip the opening tutorial and any intro so nothing else is on screen
	main._tut_step = -1
	main._busy = false
	paused = false
	await frames(5)

	check(not main.hud._debug_on or gs.settings.show_stats, "performance stats hidden unless switched on")

	# Menu / Esc opens the pause menu and stops the night
	var t0: float = gs.night_time
	await tap("pause")
	await frames(5)
	check(main.hud._choice_active and main.hud._menu_title.text == "Paused", "pause opens the pause menu")
	check(paused, "the night stops while paused")
	await frames(30)
	check(absf(gs.night_time - t0) < 0.2, "the clock doesn't run while paused")
	check(main.hud._options.has("Settings") and main.hud._options.has("Quit to title"), "pause menu offers Settings and Quit to title: %s" % [main.hud._options])

	# Into Settings: change the music volume with left/right
	var row: int = main.hud._options.find("Settings")
	for i in row: await tap("move_back")
	await tap("interact")
	await frames(5)
	check(main.hud._menu_title.text == "Settings", "Settings opens from the pause menu")
	gs.settings.music = 8
	for i in 2: await tap("move_back")   # row 0 is Controls, 1 Volume, 2 Music
	await tap("turn_left")
	check(int(gs.settings.music) == 7, "left turns the music down (%s)" % gs.settings.music)
	var bus := AudioServer.get_bus_index("Music")
	check(bus >= 0 and absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.7)) < 0.1, "music bus follows the setting (%.1f dB)" % AudioServer.get_bus_volume_db(bus))
	await tap("turn_right")
	await tap("turn_right")
	check(int(gs.settings.music) == 9, "right turns it up (%s)" % gs.settings.music)
	var on_disk = JSON.parse_string(FileAccess.get_file_as_string(gs.SETTINGS_PATH))
	check(typeof(on_disk) == TYPE_DICTIONARY and int(on_disk.music) == 9, "settings are saved")
	# Brightness changes the picture
	for i in 3: await tap("move_back")   # row 5: Brightness (Sound, on or off, is over it)
	await tap("turn_right")
	var env: Environment = null
	for we in root.find_children("*", "WorldEnvironment", true, false):
		env = we.environment
	check(env != null and env.adjustment_enabled and env.adjustment_brightness > 1.0, "brightness brightens the picture (%.2f)" % (env.adjustment_brightness if env else 0.0))
	await tap("turn_left")
	# Back out to the pause menu, then resume
	await tap("cancel")
	await frames(5)
	check(main.hud._menu_title.text == "Paused", "Back returns to the pause menu")
	await tap("cancel")
	await frames(10)
	check(not paused and not main._busy, "resume: the night goes on")

	# Quit to title saves nothing: only a typewriter saves
	gs.clear_save()
	main.menus.leave()
	await frames(80)
	check(not gs.has_save(), "quitting from the pause menu doesn't save the night")
	# A typewriter pause from earlier tonight survives a quit
	gs.save_game(main.player.global_position, 0.0, main.player.health)
	main.menus.leave()
	await frames(80)
	check(gs.has_save(), "a typewriter pause is still there after quitting")

	gs.settings = saved_settings
	gs.save_settings()
	gs.apply_settings()
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)

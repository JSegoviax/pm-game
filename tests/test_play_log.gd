extends SceneTree
## Test: the play log writes a readable session file with the device, sound, rooms, items,
## puzzles, errors, frame rate and deaths, and the setting turns it off.
## Run: godot --headless --path . -s tests/test_play_log.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	var gs = root.get_node("GameState")
	var log = root.get_node("PlayLog")
	await frames(2)   # the autoloads are ready
	var kept_settings: Dictionary = gs.settings.duplicate()
	var dir := ProjectSettings.globalize_path("user://test_play_logs")
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	log.folder_override = dir
	log.force = true
	log.perf_every = 1.0
	log.start()
	check(log.enabled(), "on by default")
	check(log.path().begins_with(dir) and log.file_name.begins_with("PM-play-"), "one file for the session: " + log.file_name)

	gs.reset_all()
	gs.pending = "night"
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main = scene.instantiate()
	root.add_child(main)
	await frames(90)
	Input.action_press("move_forward")
	await frames(60)
	Input.action_release("move_forward")
	gs.log_event("pickup", {"id": "bandages"})
	gs.log_event("puzzle_try", {"puzzle": "hymn board", "tried": [1, 2, 3]})
	gs.log_event("solved", {"puzzle": "hymn board"})
	gs.log_event("room", {"room": "Test Room"})
	await create_timer(1.2).timeout
	gs.log_event("room", {"room": "Foyer"})
	push_error("play log test error")
	push_warning("play log test warning")
	await frames(5)
	gs.settings.music = 3
	gs.apply_settings()
	gs.save_settings()
	log.mark("test mark")
	await frames(5)
	for i in 8:
		if main.player.health <= 0: break
		main.player.take_hit(main.player.global_position + Vector3(0, 0, -1))
		for j in 70: await physics_frame
	for j in 30: await physics_frame
	log.write()
	var t: String = FileAccess.get_file_as_string(log.path())
	print(t.left(3000))
	for want in ["P.M. play log", "Game v", "Audio: driver", "Volume settings: master", "Buses: Master",
			"SUMMARY", "Rooms by time:", "New night: reporter", "Picked up", "Puzzle try, not right: hymn board",
			"SOLVED puzzle: hymn board", "hymn board solved after 2 tries", "Left Test Room after",
			"play log test error", "play log test warning", "Errors: ", "music 8 -> 3", "MARK", "perf",
			"fps average", "HURT in", "DIED:", "Sound: ", "NO AUDIO OUTPUT"]:
		check(t.contains(want), "log has \"%s\"" % want)
	check(t.length() < 200000, "log stays small (%d bytes)" % t.length())

	# A repeating error is counted, not written every time
	for i in 10: push_error("same error again")
	await frames(3)
	log.write()
	t = FileAccess.get_file_as_string(log.path())
	check(t.count("same error again") <= 5, "a repeating error doesn't fill the log (%d lines)" % t.count("same error again"))

	# Switching it off
	gs.settings.play_log = false
	gs.save_settings()
	check(not log.enabled(), "Settings > Play log turns it off")
	var size_off := FileAccess.get_file_as_string(log.path()).length()
	gs.log_event("pickup", {"id": "bandages"})
	await frames(10)
	log.write()
	check(FileAccess.get_file_as_string(log.path()).length() == size_off, "nothing more is written once it's off")
	check(FileAccess.get_file_as_string(log.path()).contains("play log switched off"), "the log says it was switched off")

	main.queue_free()
	await frames(2)
	gs.settings = kept_settings
	gs.save_settings()
	gs.reset_all()
	var share := preload("res://scripts/web_share.gd")
	check(not share.available(), "the web share helper is off outside the web build")
	check(not share.send_log("x", "a.txt") and not log.send_to_claude(), "sending the log does nothing outside the web build")
	check(not log.download(), "downloading the log does nothing outside the web build")
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

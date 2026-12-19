extends SceneTree
## Screen test: Debug > Save a screenshot.
## Run: godot --path . --rendering-driver opengl3 -s tests/test_debug_shot.gd   (needs a screen)
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func screen() -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img
## Average difference per channel, 0 to 255.
func diff(a: Image, b: Image) -> float:
	var total := 0.0
	var n := 0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			total += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
			n += 3
	return total / n * 255.0

func _initialize() -> void:
	var Shot = load("res://scripts/debug_shot.gd")
	# The name says when and where
	var d := {"year": 2026, "month": 12, "day": 12, "hour": 21, "minute": 45, "second": 3}
	check(Shot.file_name("Welcome Hall", d) == "PM-shot-2026-12-12_214503_Welcome-Hall.png", "named for the time and room: " + Shot.file_name("Welcome Hall", d))
	check(Shot.file_name("Nurse's Station (B)", d).ends_with("_Nurses-Station-B.png"), "odd characters left out of the name")
	check(Shot.file_name("", d).ends_with("_no-room.png"), "no room still makes a name")

	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	var log = root.get_node("PlayLog")
	var dir := ProjectSettings.globalize_path("user://test_debug_shots")
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	log.folder_override = dir
	log.force = true
	log.start()
	check(Shot.folder() == dir, "pictures go in the play log folder")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(60)
	await create_timer(9.0).timeout   # the night's opening card fades out first
	# The game as it looks, frozen
	paused = true
	await frames(5)
	var plain := await screen()
	main._debug_menu()
	await frames(10)
	var with_menu := await screen()
	check(main.hud._choice_active and main.hud._options[0] == "Save a screenshot", "Save a screenshot is first in the Debug menu")
	main.hud._picked.emit(0)
	await frames(20)
	var shots: Array = Array(DirAccess.get_files_at(dir)).filter(func(f) -> bool: return f.begins_with("PM-shot-"))
	check(shots.size() == 1, "one picture saved: %s" % [shots])
	if shots.size() == 1:
		var name: String = shots[0]
		var room: String = str(main._room)
		check(room != "" and name.ends_with("_" + room.replace(" ", "-").replace("'", "") + ".png"), "its name has the room (%s): %s" % [room, name])
		var img := Image.load_from_file(dir.path_join(name))
		check(img != null and img.get_width() == plain.get_width() * Shot.SCALE, "scaled up %dx with sharp pixels (%dx%d)" % [Shot.SCALE, img.get_width(), img.get_height()])
		img.resize(plain.get_width(), plain.get_height(), Image.INTERPOLATE_NEAREST)
		var to_plain := diff(img, plain)
		var to_menu := diff(img, with_menu)
		check(to_plain < 3.0 and to_menu > to_plain * 3.0, "the picture is the game without the menu over it (%.1f from the game, %.1f from the menu)" % [to_plain, to_menu])
		check(main.hud._choice_active and main.hud._menu_sub.text.contains("PMLogs"), "the Debug menu comes back and says where it went (the PMLogs folder)")
		var text: String = FileAccess.get_file_as_string(log.path())
		check(text.contains("SHOT") and text.contains(name) and text.contains(" in " + room), "the play log has a SHOT line with the room")
	main.hud._picked.emit(main.hud._options.find("Close"))   # Close
	await frames(5)
	check(not main._busy and not paused, "Close goes back to the game")
	# Only the newest are kept
	for i in Shot.KEEP + 5:
		var f := FileAccess.open(dir.path_join("PM-shot-2000-01-01_0000%02d_x.png" % i), FileAccess.WRITE)
		f.close()
	Shot.prune(dir)
	var left: Array = Array(DirAccess.get_files_at(dir)).filter(func(f) -> bool: return f.begins_with("PM-shot-"))
	check(left.size() == Shot.KEEP and not left.has("PM-shot-2000-01-01_000000_x.png"), "keeps the newest %d (%d left)" % [Shot.KEEP, left.size()])
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)

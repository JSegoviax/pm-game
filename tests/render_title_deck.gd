extends SceneTree
## Pictures of the title screen at the Steam Deck's 1280x800, the first-run title and the one after
## an ending, each taken twice: opened at 1280x800, and opened on a 1920x1080 screen that then
## becomes 1280x800 (how the Deck can start a game). Then "Before you left" and the Debug menu
## (as opened, and after a switch and a screenshot). Saved at the Deck's own size.
## Needs a screen (or a virtual one big enough for 1920x1080):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 \
##     -s tests/render_title_deck.gd -- <output folder>
## Erases the save, like the tests.

var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func shot(name_: String) -> void:
	await ticks(12)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var k := maxi(1, int(floor(minf(root.size.x / float(img.get_width()), root.size.y / float(img.get_height())))))
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_, " ui ", img.get_size() / k, " win ", root.size)


func _title(name_: String, start: Vector2i) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 800)
	await ticks(6)
	var gs = root.get_node("GameState")
	gs._fit_screen()
	if start != Vector2i(1280, 800):
		# The picture GameState fits to a 1920x1080 screen (3x: 640x360), while the window itself
		# is already 1280x800 here; then the screen "changes size" and the fit brings it to the
		# Deck's 426x266, as when the Deck hands the game its own screen.
		root.size_changed.disconnect(gs._fit_screen)
		root.content_scale_size = start / 3
	await ticks(4)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await ticks(40)
	if start != Vector2i(1280, 800):
		root.size_changed.connect(gs._fit_screen)
		root.size_changed.emit()
		await ticks(6)
	await shot(name_)
	main.queue_free()
	await ticks(4)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.force_seed = 20261211

	# The first title a new player sees
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.pending = ""
	await _title("title_first_run", Vector2i(1280, 800))
	gs.pending = ""
	await _title("title_first_run_from_1080p", Vector2i(1920, 1080))

	# After the first ending: the next reporter, the endgame, the last edition and the credits
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.meta.reporter = 3
	gs.meta["endings"] = {"expose": true}
	gs.meta.world["story_printed"] = true
	gs.save_meta()
	gs.pending = ""
	await _title("title_after_ending", Vector2i(1280, 800))
	gs.pending = ""
	await _title("title_after_ending_from_1080p", Vector2i(1920, 1080))

	# "Before you left" for reporter 34, and the Debug menu before and after a screenshot
	root.size = Vector2i(1280, 800)
	await ticks(6)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await ticks(30)
	gs.meta.dispatches.append({"reporter": 30, "header": "", "lines": [
		"TONIC PLANNERS LIST OBEDIENCE AS KNOWN ISSUE STOP", "TONIC BOTTLED HERE IN TWO GRADES STOP",
		"PERENNIAL TONIC TRIAL MAKES VOLUNTEERS OBEDIENT STOP", "RECORDS ROOM CABINET PADLOCK CODE IS 401 STOP",
		"TWELVE CRATES OF TONIC SHIPPING ACROSS CITY THIS WEEK STOP", "TRIAL TAPES SHOW SUBJECTS ANSWER ONLY TO THE FOUNDER STOP",
		"FELLOWSHIP FOUNDED 1931 BY FATHER SILAS ASHGROVE STOP", "1931 PHOTOGRAPH SHOWS FOUNDER WITH SAME FACE AS TODAY STOP"]})
	gs.meta.reporter = 34
	var hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await ticks(2)
	hud.choose("Before you left", ["Go in"], false,
		main.briefing_text("The board at the office: Consent forms, in. Trial tapes, in. Who he is, in."))
	await shot("briefing")
	hud._picked.emit(0)
	await ticks(2)
	var opts := ["Save a screenshot", "Unlimited rounds and shells: OFF", "Send the Keeper now", "Fire a scripted event",
		"Play the demo's ending", "Run the speed test", "Hand me the shotgun", "Sound check", "Tonight's answers",
		"Keys on the map: OFF", "Close"]
	hud.choose("Debug", opts, true, "For playtesting. Every run report records which switches were on.")
	await shot("debug")
	hud._picked.emit(0)
	await ticks(2)
	opts[1] = "Unlimited rounds and shells: ON"
	hud.choose("Debug", opts, true, "Screenshot saved in PMLogs (Home > PMLogs on the Deck).")
	await shot("debug_after_screenshot")
	quit(0)

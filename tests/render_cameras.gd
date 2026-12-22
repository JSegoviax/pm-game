extends SceneTree
## Pictures through every fixed camera in tonight's compound, story rooms and random rooms alike,
## at the game's 320x240, saved as contact sheets (4 x 3 a sheet) with a list of which camera is where.
## Good for sweeping the whole game for anything that looks wrong. Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_cameras.gd -- <output folder> [seed] [rooms]
## `rooms` is a comma-separated list of room names, to look at just those, at the Deck's own shape
## Erases the save, like the other tests.

const COLS := 4
const ROWS := 3


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.tutorial_seen = true
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.force_seed = int(args[1]) if args.size() > 1 else 20261211
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	print("built in %.1f s" % (Time.get_ticks_msec() / 1000.0))
	main.hud.visible = false
	for r in main.residents:
		r.visible = false
	main.player.visible = false
	main.player.frozen = true
	var list := ""
	var crowd := 0.0
	var sheet: Image = null
	var sheet_n := 0
	var zones: Array = main.zones
	var only := args[2].split(",") if args.size() > 2 else PackedStringArray()
	if not only.is_empty():
		zones = zones.filter(func(z) -> bool: return z.room in only)
	for i in zones.size():
		var cam: Camera3D = zones[i].camera
		cam.make_current()
		main.AIR.grade(main._film, main.story.region_of(zones[i].room))
		for f in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_viewport().get_texture().get_image()
		img.resize(320, 240, Image.INTERPOLATE_NEAREST)
		var slot := i % (COLS * ROWS)
		if slot == 0:
			sheet = Image.create(320 * COLS, 240 * ROWS, false, img.get_format())
		sheet.blit_rect(img, Rect2i(0, 0, 320, 240), Vector2i((slot % COLS) * 320, (slot / COLS) * 240))
		list += "sheet %d slot %d: %s\n" % [sheet_n + 1, slot + 1, zones[i].room]
		crowd += main._crowding(cam, zones[i].room)
		if slot == COLS * ROWS - 1 or i == zones.size() - 1:
			sheet_n += 1
			sheet.convert(Image.FORMAT_RGB8)
			sheet.save_png("%s/cameras_%02d.png" % [out, sheet_n])
	var f := FileAccess.open(out.path_join("cameras.txt"), FileAccess.WRITE)
	f.store_string(list)
	f.close()
	print("cameras: %d, crowding %.3f" % [zones.size(), crowd / zones.size()])
	gs.reset_all()
	quit(0)

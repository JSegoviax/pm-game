extends SceneTree
## Pictures of every random room template, one per layout, at the game's 320x240, saved as
## contact sheets per region (4 x 3 rooms a sheet). Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_templates.gd -- <output folder> [layout index]
## Erases the save, like the other tests.

const COLS := 4
const ROWS := 3


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	var which := int(args[1]) if args.size() > 1 else 0
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	gs.meta.tutorial_done = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	main.hud.visible = false
	for r in main.residents:
		r.visible = false
	if main.get("player") != null:
		main.player.visible = false
	var by_region := {}
	for kit in main.ROOM_KITS:
		for t: Dictionary in kit.TEMPLATES:
			if not by_region.has(t.region):
				by_region[t.region] = []
			by_region[t.region].append([kit, t])
	var at := Vector3(6000, 0, 6000)
	for region in by_region:
		var list: Array = by_region[region]
		var sheet_n := 0
		var sheet: Image = null
		for i in list.size():
			var kit = list[i][0]
			var t: Dictionary = list[i][1]
			var vars: Array = t.variants
			var v: String = vars[mini(which, vars.size() - 1)]
			at += Vector3(60, 0, 0)
			var size: Vector2 = t.size
			var room: Node3D = main._room_shell("Shot" + str(t.id).to_pascal_case(), at, size.x, size.y, t.floor, t.wall, t.get("ceil", "ceil_plaster"), t.get("fixture", "pendant"))
			main._spots[t.name + "#shot"] = []
			kit.call(t.build, main, room, v, {"id": t.id, "name": t.name + "#shot", "center": at, "needs": []})
			var hx := size.x / 2.0
			var hz := size.y / 2.0
			var cam := Camera3D.new()
			cam.fov = 70.0
			cam.cull_mask = 0xFFFFF
			room.add_child(cam)
			cam.global_position = at + Vector3(hx - 0.3, 3.2, hz - 0.3)
			cam.look_at(at + Vector3(-hx * 0.35, 0.6, -hz * 0.35), Vector3.UP)
			cam.make_current()
			for f in 4:
				await process_frame
			var img := root.get_viewport().get_texture().get_image()
			img.resize(320, 240, Image.INTERPOLATE_NEAREST)
			var slot := i % (COLS * ROWS)
			if slot == 0:
				sheet = Image.create(320 * COLS, 240 * ROWS, false, img.get_format())
			sheet.blit_rect(img, Rect2i(0, 0, 320, 240), Vector2i((slot % COLS) * 320, (slot / COLS) * 240))
			print("shot ", region, " ", t.id, " [", v, "]")
			room.queue_free()
			if slot == COLS * ROWS - 1 or i == list.size() - 1:
				sheet_n += 1
				sheet.convert(Image.FORMAT_RGB8)
				sheet.save_png("%s/%s_%d.png" % [out, region, sheet_n])
	gs.reset_all()
	quit(0)

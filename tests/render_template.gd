extends SceneTree
## Pictures of one random room template through the two cameras the game gives it (opposite
## corners, 3.3 m up), at the game's 320x240 shown three times as big. Needs a screen:
##   godot --path . --rendering-driver opengl3 -s tests/render_template.gd -- <out folder> <template id> [variant] [tag]
## Saves <id>_<variant>_<tag>_a.png and _b.png. Erases the save, like the other tests.
## With no template id it draws the Loading Dock, so the run of every picture set gets pictures.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	var want := args[1] if args.size() > 1 else "loading_dock"
	var variant := args[2] if args.size() > 2 else ""
	var tag := args[3] if args.size() > 3 else "shot"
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
	var at := Vector3(6000, 0, 6000)
	for kit in main.ROOM_KITS:
		for t: Dictionary in kit.TEMPLATES:
			if str(t.id) != want:
				continue
			var vars: Array = t.variants
			var v: String = variant if vars.has(variant) else str(vars[0])
			var size: Vector2 = t.size
			var room: Node3D = main._room_shell("Shot" + str(t.id).to_pascal_case(), at, size.x, size.y, t.floor, t.wall, t.get("ceil", "ceil_plaster"), t.get("fixture", "pendant"))
			main._spots[t.name + "#shot"] = []
			kit.call(t.build, main, room, v, {"id": t.id, "name": t.name + "#shot", "center": at, "needs": []})
			for k in (t.sockets as Array).size():
				main._door(room, t.sockets[k], Vector3.ZERO, 0.0, "", {})
			var hx := size.x / 2.0
			var hz := size.y / 2.0
			var along_x := size.x > size.y
			var spots := [
				[Vector3(hx - 0.4, 3.3, hz - 0.4), Vector3(-hx * 0.5, 0.5, 0.0) if along_x else Vector3(-hx * 0.5, 0.5, -hz * 0.5)],
				[Vector3(-hx + 0.4, 3.3, -hz + 0.4), Vector3(hx * 0.5, 0.5, 0.0) if along_x else Vector3(hx * 0.5, 0.5, hz * 0.5)],
			]
			for n in spots.size():
				var cam := Camera3D.new()
				cam.fov = 62.0
				room.add_child(cam)
				cam.global_position = at + spots[n][0]
				cam.look_at(at + spots[n][1], Vector3.UP)
				cam.make_current()
				for f in 4:
					await process_frame
				await RenderingServer.frame_post_draw
				var img := root.get_viewport().get_texture().get_image()
				img.resize(320, 240, Image.INTERPOLATE_NEAREST)
				img.resize(960, 720, Image.INTERPOLATE_NEAREST)
				img.convert(Image.FORMAT_RGB8)
				img.save_png("%s/%s_%s_%s_%s.png" % [out, t.id, v, tag, "ab"[n]])
				print("shot ", t.id, " [", v, "] ", "ab"[n])
	gs.reset_all()
	quit(0)

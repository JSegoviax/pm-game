extends SceneTree
## One picture for each fixed camera, at the Steam Deck's size (the game's 320x240 shown 3x, 960x720),
## named by room. For looking closely at one room's props, and for before and after pictures.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_rooms.gd -- <output folder> [seed] [room name, or part of one]
## Erases the save, like the other tests.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	var only := (args[2] if args.size() > 2 else "").to_lower()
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
	main.hud.visible = false
	for r in main.residents:
		r.visible = false
	main.player.visible = false
	main.player.frozen = true
	var zones: Array = main.zones
	var seen := {}
	var count := 0
	for i in zones.size():
		var room := str(zones[i].room)
		if only != "" and room.to_lower().find(only) < 0:
			continue
		var cam: Camera3D = zones[i].camera
		if seen.has(cam):
			continue
		seen[cam] = true
		cam.make_current()
		for f in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_viewport().get_texture().get_image()
		img.resize(320, 240, Image.INTERPOLATE_NEAREST)
		img.resize(960, 720, Image.INTERPOLATE_NEAREST)
		img.convert(Image.FORMAT_RGB8)
		img.save_png("%s/%s_%02d.png" % [out, room.to_snake_case().replace("'", ""), i])
		count += 1
	print("room pictures: ", count)
	gs.reset_all()
	quit(0 if count > 0 else 1)

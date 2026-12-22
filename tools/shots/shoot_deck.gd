extends SceneTree
## Rooms as the Steam Deck shows them: 1280x800, the game's own picture (426x266) at 3x. For before
## and after pictures. Needs a screen that size (or a virtual one):
##   xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 \
##     -s tools/shots/shoot_deck.gd -- <out folder> [seed] [rooms,comma,separated | all]
## One picture for each fixed camera, named by room. Erases the save, like the tests.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://deck_shots"
	var only: Array = Array(args[2].split(",")) if args.size() > 2 and args[2] != "all" else []
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.force_seed = int(args[1]) if args.size() > 1 else 20261211
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	main.hud.visible = false
	for r in main.residents:
		r.visible = false
	main.player.visible = false
	main.player.frozen = true
	var seen := {}
	var count := 0
	for z in main.zones:
		var room := str(z.room)
		if (not only.is_empty() and room not in only) or seen.has(z.camera):
			continue
		seen[z.camera] = true
		z.camera.make_current()
		main.AIR.grade(main._film, main.story.region_of(room))
		for f in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		img.convert(Image.FORMAT_RGB8)
		count += 1
		img.save_png("%s/%s_%s.png" % [out, room.to_snake_case().replace("'", ""), "ab"[0 if not FileAccess.file_exists("%s/%s_a.png" % [out, room.to_snake_case().replace("'", "")]) else 1]])
	print("deck pictures: ", count)
	gs.reset_all()
	quit(0 if count > 0 else 1)

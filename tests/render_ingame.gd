extends SceneTree
## Takes screenshots in the game itself, through its own fixed cameras at 320x240: tonight's reporter
## standing next to residents in their rooms. Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_ingame.gd -- <output folder> [reporter number] [shots,comma,separated] [seed]
## Erases the save, like the other tests.

const SHOTS := ["hall", "chapel", "nurse", "observer", "former", "choir_a", "founder", "benefactor"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	var n := int(args[1]) if args.size() > 1 else 8
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.reporter = n - 1   # so tonight's reporter is number n, and the one before is in Cold Storage
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.force_seed = int(args[3]) if args.size() > 3 else 20261211
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
	main.hud.fade(0.0, 0.01)
	var shots: Array = Array(args[2].split(",")) if args.size() > 2 else SHOTS
	var taken := {}
	for id in shots:
		var r: Node3D = null
		for x in main.residents:
			if x.resident_id == id:
				r = x
		if r == null:
			print("not here tonight: ", id)
			continue
		r.target = null   # stand still for the picture
		# Stand the reporter a step in front of the resident, a little to the side, facing them
		var fwd: Vector3 = -r.global_transform.basis.z
		main.player.global_position = r.global_position + fwd * 1.5 + r.global_transform.basis.x * 0.7
		main.player.face_point(r.global_position)
		main.player.frozen = true
		for i in 4:
			await physics_frame
		main._update_camera(true)
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		taken[id] = int(taken.get(id, 0)) + 1
		img.save_png(out.path_join("ingame_%s%s.png" % [id, "" if taken[id] == 1 else str(taken[id])]))
		print("shot ", id, " in ", main._room)
	gs.reset_all()
	quit()

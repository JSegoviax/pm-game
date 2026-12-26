extends SceneTree
## Pictures of what Dracula's Sword does (main.gd _dismember): an arm, a leg, the head off, the head
## burst, each in the air and then on the floor. Needs a screen (or xvfb-run -a):
##   godot --path . --rendering-driver opengl3 -s tests/render_sword_cuts.gd -- <output folder>
## Erases the save, like the tests.

var main
var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()
	gs.meta.reporter = 3
	gs.meta.tutorial_done = true
	gs.begin_mode("overturned")
	gs.force_seed = 20261211
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started and not main.overturned.turning:
			break
		await process_frame
	main.hud.fade(0.0, 0.01)
	for r in main.residents:
		r.target = null
	var at: Vector3 = main.WELCOME + Vector3(0, 0.05, 0.6)
	var n := 0
	for look: Array in [["member", "a", "arm"], ["benefactor", "b", "leg"], ["nurse", "c", "head"], ["worshipper", "d", "burst"], ["tireless", "e", "arm"], ["listener", "f", "head"]]:
		n += 1
		for x in main.residents:
			if is_instance_valid(x) and x.global_position.distance_to(at) < 3.0:
				x.global_position += Vector3(0, -30, 0)
		main._spawn_resident({"id": "cut_%s" % look[1], "kind": look[0], "room": "Welcome Hall", "threshold": 0, "turn": ""}, at, PI)
		var r = main.residents[-1]
		r.target = null
		main.player.global_position = at + Vector3(0.0, 0, 1.3)
		main.player.face_point(at)
		main.player.frozen = true
		await ticks(12)
		main._update_camera(true)
		var cam: Camera3D = main.get_viewport().get_camera_3d()
		var c := Camera3D.new()
		root.add_child(c)
		c.cull_mask = 0xFFFFF
		c.fov = 50
		c.global_position = at + Vector3(2.6, 1.5, 1.2)
		c.look_at(at + Vector3(0, 0.6, 0))
		c.make_current()
		gs.debug.sword_cut = look[2]
		main._sword_cut(r)
		await create_timer(0.28).timeout
		await shot("%d_%s_%s_1" % [n, look[0], look[2]])
		await create_timer(1.6).timeout
		await shot("%d_%s_%s_2" % [n, look[0], look[2]])
		cam.make_current()
		c.queue_free()
	gs.debug.sword_cut = ""
	main.queue_free()
	await ticks(5)
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()
	quit()

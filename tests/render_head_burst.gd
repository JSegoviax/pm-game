extends SceneTree
## Renders the shotgun head burst on a downed body, a few moments apart, to see it without playing.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_head_burst.gd -- <output folder>
## Writes burst_0.png .. burst_4.png (and the same at the game's 320x240 as burst_N_ps1.png).

const MODEL := preload("res://scripts/character_model.gd")
const BURST := preload("res://scripts/head_burst.gd")
const TIMES := [0.0, 0.06, 0.16, 0.34, 3.2]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	for i in TIMES.size():
		await _shot(out, "burst_%d" % i, float(TIMES[i]))
	print("rendered to ", out)
	quit()


func _shot(out: String, shot_name: String, t: float) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.03, 0.03, 0.04)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.52, 0.5)
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 12)
	floor_mesh.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.34, 0.30, 0.25)
	floor_mesh.material_override = fm
	vp.add_child(floor_mesh)
	var key := OmniLight3D.new()
	key.position = Vector3(1.5, 3.0, 2.0)
	key.omni_range = 9.0
	key.light_energy = 1.5
	key.light_color = Color(1.0, 0.92, 0.8)
	vp.add_child(key)
	var m: Node3D = MODEL.new()
	m.build_kind("member", "render")
	vp.add_child(m)
	m.rotation.y = PI * 0.5   # lying across the picture, head to the left
	m.floor_pose(0.0, "push")
	m.sync()
	var head: Vector3 = m.head_point()
	if t > 0.0:
		m.lose_head()
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261218
		var g: Node3D = BURST.new()
		vp.add_child(g)
		g.setup(head, Vector3(-1, 0, 0.15), 0.0, AABB(), rng)
		g.set_process(false)
		g._t = t
		g._place(t)
		m.floor_pose(0.0, "push", sin((0.45 - t) * 42.0) * pow(maxf(0.0, 1.0 - t / 0.45), 2.0) * 1.5)
		m.sync()
	var cam := Camera3D.new()
	cam.fov = 34.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(-0.6, 2.6, 3.6), Vector3(-0.9, 0.1, 0.0))
	cam.current = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(out.path_join(shot_name + ".png"))
	var small: Image = img.get_region(Rect2i(160, 0, 960, 720))
	small.resize(320, 240, Image.INTERPOLATE_BILINEAR)
	small.resize(960, 720, Image.INTERPOLATE_NEAREST)
	small.save_png(out.path_join(shot_name + "_ps1.png"))
	vp.queue_free()

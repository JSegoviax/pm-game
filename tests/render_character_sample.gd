extends SceneTree
## Renders one character up close, and how it moves, to PNG files: a turnaround, the face, the
## texture it wears, the walk, the run, and each way of getting up off the floor, frame by frame.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_character_sample.gd -- <output folder> [reporter number]
## Every picture is also written as *_ps1.png at the game's own resolution.

const MODEL := preload("res://scripts/character_model.gd")

var _n := 8


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	if args.size() > 1:
		_n = int(args[1])
	DirAccess.make_dir_recursive_absolute(out)
	# The texture itself, eight times its size
	var m := _person()
	var img: Image = m.char_texture.get_image()
	img.resize(1024, 1024, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join("texture.png"))
	m.free()

	var turn := []
	for yaw in [0.0, 0.7, PI / 2, PI, -0.7]:
		turn.append({"yaw": yaw})
	await _shot(out, "turnaround", turn, Vector3(0, 1.0, 5.6), 0.95)
	await _shot(out, "face", [{"yaw": 0.0}, {"yaw": 0.7}, {"yaw": PI / 2}], Vector3(0, 1.62, 1.55), 1.6, 0.5)
	var walk := []
	var run := []
	for i in 8:
		walk.append({"yaw": 1.0, "phase": TAU * i / 8.0, "run": 0.0})
		run.append({"yaw": 1.0, "phase": TAU * i / 8.0, "run": 1.0})
	await _shot(out, "walk", walk, Vector3(0, 1.0, 7.4), 0.95, 0.85)
	await _shot(out, "run", run, Vector3(0, 1.0, 7.4), 0.95, 0.85)
	await _shot(out, "idle", [{"yaw": 0.4, "idle": 0.0}, {"yaw": 0.4, "idle": 1.9}, {"yaw": 0.4, "idle": 3.7}, {"yaw": 0.4, "idle": 5.6}], Vector3(0, 1.0, 5.0), 0.95)
	for style in MODEL.FLOOR_STYLES + ["fall"]:
		var frames := []
		for i in 9:
			frames.append({"yaw": PI / 2, "floor": i / 8.0, "style": style, "turned": true})
		await _shot(out, "getup_" + style, frames, Vector3(0, 1.6, 9.5), 0.6, 1.25, 1.0)
	print("rendered to ", out)
	quit()


func _person(turned := false) -> Node3D:
	var m: Node3D = MODEL.new()
	m.build_reporter(_n, turned)
	return m


func _shot(out: String, name: String, frames: Array, cam_pos: Vector3, look_y: float, spacing := 0.9, forward := 0.0) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.04, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.40, 0.40, 0.46)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.28, 0.24, 0.20)
	ground.material_override = fm
	vp.add_child(ground)
	var key := OmniLight3D.new()
	key.light_color = Color(1.0, 0.85, 0.65)
	key.light_energy = 2.4
	key.omni_range = 14.0
	key.position = Vector3(1.5, 3.2, 4.0)
	vp.add_child(key)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.6, 0.65, 0.9)
	fill.light_energy = 0.8
	fill.omni_range = 12.0
	fill.position = Vector3(-4, 2.0, 2.0)
	vp.add_child(fill)
	var x0 := -spacing * (frames.size() - 1) * 0.5
	for i in frames.size():
		var f: Dictionary = frames[i]
		var holder := Node3D.new()
		vp.add_child(holder)
		var m := _person(f.get("turned", false))
		holder.add_child(m)
		holder.position = Vector3(x0 + i * spacing, 0, 0)
		holder.rotation.y = PI + float(f.get("yaw", 0.0))   # 0 faces the camera
		if f.has("floor"):
			# Lying along the row would overlap: lie toward the camera's left instead
			holder.position.z = forward
			m.floor_pose(float(f["floor"]), str(f["style"]))
		elif f.has("phase"):
			for k in 30:
				m.animate(float(f["phase"]), true, false, 0.05, float(f["run"]))
			m.position.y = m.stride_bob(float(f["phase"]), float(f["run"]))
			m.rotation.x = MODEL.run_lean(float(f["run"]))
		elif f.has("idle"):
			m._clock = float(f["idle"]) * 3.0
			for k in 30:
				m.animate(0.0, false, false, 0.0001)
				m.animate(0.0, false, false, 0.05)
				m._clock -= 0.05
		m.sync()
	var cam := Camera3D.new()
	cam.fov = 34.0
	vp.add_child(cam)
	cam.position = cam_pos
	cam.look_at(Vector3(0, look_y, 0))
	cam.current = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	# The same view at the game's 320x240, blown back up with hard pixels
	var small: Image = img.get_region(Rect2i(160, 0, 960, 720))
	small.resize(320, 240, Image.INTERPOLATE_BILINEAR)
	small.resize(960, 720, Image.INTERPOLATE_NEAREST)
	small.save_png(out.path_join(name + "_ps1.png"))
	vp.queue_free()

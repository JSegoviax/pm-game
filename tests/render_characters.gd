extends SceneTree
## Renders the cast and a row of reporters to PNG files, to see the character models without playing.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_characters.gd -- <output folder>
## Writes cast.png, reporters.png and closeup.png, each also as a *_ps1.png at the game's 320x240.

const MODEL := preload("res://scripts/character_model.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	await _shot(out, "cast", _cast(), Vector3(0, 1.2, 8.3), 34.0)
	await _shot(out, "reporters", _reporters(), Vector3(0, 1.2, 8.3), 34.0)
	await _shot(out, "closeup", _closeup(), Vector3(0, 1.45, 3.2), 34.0)
	print("rendered to ", out)
	quit()


func _cast() -> Array:
	var people := []
	var who := [["reporter", "Reporter #8"], ["member", "Member"], ["benefactor", "Benefactor"],
		["worshipper", "Worshipper"], ["nurse", "Nurse"], ["sleeper", "Sleeper"], ["subject", "Trial subject"],
		["observer", "The Observer"], ["choir", "Choir"], ["founder", "Father Ashgrove"], ["former", "Reporter #7, turned"]]
	for w in who:
		var m: Node3D = MODEL.new()
		match w[0]:
			"reporter":
				m.build_reporter(8)
			"former":
				m.build_reporter(7, true)
			_:
				m.build_kind(w[0], w[0], w[0] in ["worshipper", "nurse"])
		people.append([m, w[1]])
	return people


func _reporters() -> Array:
	var people := []
	for n in range(1, 11):
		var m: Node3D = MODEL.new()
		m.build_reporter(n)
		people.append([m, "#%d %s" % [n, m.look.coat]])
	return people


func _closeup() -> Array:
	var people := []
	for w in [["reporter", 3], ["nurse", 0], ["observer", 0], ["founder", 0]]:
		var m: Node3D = MODEL.new()
		if w[0] == "reporter":
			m.build_reporter(w[1])
		else:
			m.build_kind(w[0], w[0], w[0] == "nurse")
		people.append([m, ""])
	return people


func _shot(out: String, name: String, people: Array, cam_pos: Vector3, fov: float) -> void:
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
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.28, 0.24, 0.20)
	floor.material_override = fm
	vp.add_child(floor)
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
	var spacing := 0.8 if people.size() > 5 else 0.75
	var x0 := -spacing * (people.size() - 1) * 0.5
	for i in people.size():
		var m: Node3D = people[i][0]
		m.position = Vector3(x0 + i * spacing, 0, 0)
		m.rotation.y = PI + (0.35 if i % 2 == 0 else -0.35) * (0.0 if name == "closeup" else 1.0)   # face the camera
		vp.add_child(m)
		if people[i][1] != "":
			var l := Label3D.new()
			l.text = people[i][1]
			l.font_size = 22
			l.pixel_size = 0.004
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.width = 180
			l.position = Vector3(x0 + i * spacing, 2.02, 0)
			l.modulate = Color(0.9, 0.9, 0.85)
			vp.add_child(l)
	var cam := Camera3D.new()
	cam.fov = fov
	vp.add_child(cam)
	cam.position = cam_pos
	cam.look_at(Vector3(0, 0.95 if name != "closeup" else 1.2, 0))
	cam.current = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	# The same view at the game's 320x240, blown back up with hard pixels
	var small := img.duplicate()
	small = small.get_region(Rect2i(160, 0, 960, 720))
	small.resize(320, 240, Image.INTERPOLATE_BILINEAR)
	small.resize(960, 720, Image.INTERPOLATE_NEAREST)
	small.save_png(out.path_join(name + "_ps1.png"))
	vp.queue_free()

extends SceneTree
## Renders the Tireless and the Keeper to PNG files: a line-up next to a reporter for scale, the
## poses they attack in, and both of them in the game through its own cameras at 320x240.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_enemies.gd -- <output folder>
## Erases the save, like the other tests.

const MODEL := preload("res://scripts/character_model.gd")
const CREATURE := preload("res://scripts/creature_model.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	await _studio(out, "lineup", _lineup(), Vector3(0, 1.3, 7.2), 34.0, Vector3(0, 1.0, 0))
	await _studio(out, "closeup", _closeup(), Vector3(0, 1.35, 3.9), 34.0, Vector3(0, 1.15, 0))
	await _ingame(out)
	print("rendered to ", out)
	quit()


func _lineup() -> Array:
	var rep: Node3D = MODEL.new()
	rep.build_reporter(8)
	var t1: Node3D = CREATURE.new()
	t1.build_tireless("a")
	var t2: Node3D = CREATURE.new()
	t2.build_tireless("b")
	var t3: Node3D = CREATURE.new()
	t3.build_tireless("c")
	var k1: Node3D = CREATURE.new()
	k1.build_keeper()
	var k2: Node3D = CREATURE.new()
	k2.build_keeper()
	return [[rep, "Reporter #8", "still"], [t1, "The Tireless, standing", "stand"],
		[t2, "The Tireless, running", "gallop"], [t3, "The Tireless, leaping", "leap"],
		[k1, "The Keeper", "walk"], [k2, "The Keeper, swinging", "swing"]]


func _closeup() -> Array:
	var t: Node3D = CREATURE.new()
	t.build_tireless("a")
	var k: Node3D = CREATURE.new()
	k.build_keeper()
	return [[t, "", "stand"], [k, "", "still"]]


func _pose(m: Node3D, how: String) -> void:
	match how:
		"stand":
			m.animate(0.0, false, false, 1.0)
		"gallop":
			m.animate(1.2, true, false, 1.0, 1.0)
			m.animate(1.2, true, false, 1.0, 1.0)
		"leap":
			m.spring()
			m.animate(0.0, false, false, 1.0)
			m.animate(0.0, false, false, 1.0)
			m.position.y += 0.45
		"walk":
			m.lumber(1.0, true, 1.0)
		"swing":
			m.bring_down(1.0)
			for i in 6:
				m.lumber(0.0, false, 0.1)


func _studio(out: String, name: String, people: Array, cam_pos: Vector3, fov: float, look: Vector3) -> void:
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
	for l in [[Color(1.0, 0.85, 0.65), 2.4, Vector3(1.5, 3.4, 4.0)], [Color(0.6, 0.65, 0.9), 0.8, Vector3(-4, 2.0, 2.0)]]:
		var o := OmniLight3D.new()
		o.light_color = l[0]
		o.light_energy = l[1]
		o.omni_range = 14.0
		o.position = l[2]
		vp.add_child(o)
	var spacing := 1.05 if name != "closeup" else 0.7
	var x0 := -spacing * (people.size() - 1) * 0.5
	for i in people.size():
		var m: Node3D = people[i][0]
		vp.add_child(m)
		m.position = Vector3(x0 + i * spacing, 0, 0)
		m.rotation.y = PI + (0.45 if i % 2 == 0 else -0.45) * (0.0 if name == "closeup" else 1.0)
		_pose(m, people[i][2])
		if people[i][1] != "":
			var lab := Label3D.new()
			lab.text = people[i][1]
			lab.font_size = 22
			lab.pixel_size = 0.004
			lab.autowrap_mode = TextServer.AUTOWRAP_WORD
			lab.width = 220
			lab.position = Vector3(x0 + i * spacing, 2.55, 0)
			lab.modulate = Color(0.9, 0.9, 0.85)
			vp.add_child(lab)
	var cam := Camera3D.new()
	cam.fov = fov
	vp.add_child(cam)
	cam.transform = Transform3D(Basis(), cam_pos).looking_at(look, Vector3.UP)
	cam.current = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	var small := img.duplicate()
	small = small.get_region(Rect2i(160, 0, 960, 720))
	small.resize(320, 240, Image.INTERPOLATE_BILINEAR)
	small.resize(960, 720, Image.INTERPOLATE_NEAREST)
	small.save_png(out.path_join(name + "_ps1.png"))
	vp.queue_free()


## Both of them in the game, through its own cameras.
func _ingame(out: String) -> void:
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.reporter = 7
	gs.meta.tutorial_done = true
	gs.remember("been_below")
	gs.remember("keeper_met")
	gs.remember("gate_open")
	gs.save_meta()
	gs.force_seed = 20261211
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
	main._tut_step = -1
	var p = main.player
	# Hold everyone else still, so only the two of them are in the pictures
	for r in main.residents:
		if not r.resident_id in ["tireless_a", "keeper"]:
			r.set_physics_process(false)
			r.set_process(false)
			r.visible = false
	# The Tireless in Cold Storage, coming for the reporter on all fours
	var t = null
	for r in main.residents:
		if r.resident_id == "tireless_a":
			t = r
	if t:
		p.global_position = t.global_position + (-t.global_transform.basis.z) * 2.6 + t.global_transform.basis.x * 0.6
		p.face_point(t.global_position)
		p.frozen = true
		t.target = null
		t.set_physics_process(false)
		t.set_process(false)
		t.look_at(Vector3(p.global_position.x, t.global_position.y, p.global_position.z), Vector3.UP)
		for i in 8:
			t._body.animate(1.2, true, false, 0.1, 1.0)
		await _frame(main, out, "ingame_tireless")
	# The Keeper, through the door of the East Hallway after the reporter
	var k = main.keeper
	p.global_position = main.HALL + Vector3(-0.2, 0.05, 3.6)
	p.frozen = true
	for i in 4:
		await physics_frame
	main._update_camera(true)
	k._pick_entry(main._room)
	k._appear(main._room, k._arrive_at, k._arrive_yaw)
	# Stand him past the reporter, as the camera sees it, a little to one side
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var away: Vector3 = p.global_position - cam.global_position
	away.y = 0.0
	away = away.normalized()
	var side := away.cross(Vector3.UP)
	k.global_position = p.global_position + away * 2.3 + side * 0.7
	k.global_position.y = p.global_position.y
	k.where = k.Where.HERE
	k.target = null
	k.set_physics_process(false)
	k.set_process(false)
	k.look_at(Vector3(p.global_position.x, k.global_position.y, p.global_position.z), Vector3.UP)
	k._body.bring_down(1.0)
	for i in 6:
		k._body.lumber(0.0, false, 0.1)
	p.face_point(k.global_position)
	await _frame(main, out, "ingame_keeper")
	gs.reset_all()


func _frame(main, out: String, name: String) -> void:
	for i in 4:
		await physics_frame
	main._update_camera(true)
	for i in 24:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name + ".png"))
	print("shot ", name, " in ", main._room)

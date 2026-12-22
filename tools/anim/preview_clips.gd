extends SceneTree
## Shows what baked clips look like on our own people: a strip of frames for each clip named.
##   godot --path . --rendering-driver opengl3 -s tools/anim/preview_clips.gd -- <folder> <clip> [clip ...]
## "all" for every clip. Needs a screen. One PNG per clip, 8 frames across its length.

const MODEL := preload("res://scripts/character_model.gd")
const CLIPS := preload("res://scripts/anim_clips.gd")
const CREATURE := preload("res://scripts/creature_model.gd")


var _yaw := 0.9
var _who := "member"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var names: Array = args.slice(1)
	if names.size() > 0 and str(names[0]).begins_with("yaw="):
		_yaw = float(str(names[0]).trim_prefix("yaw="))
		names = names.slice(1)
	if names.size() > 0 and str(names[0]).begins_with("who="):
		_who = str(names[0]).trim_prefix("who=")
		names = names.slice(1)
	if names.is_empty() or names[0] == "all":
		names = CLIPS.names()
		names.sort()
	for clip: String in names:
		await _strip(out, clip)
	quit()


func _strip(out: String, clip: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 300)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.10, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 12)
	ground.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.30, 0.27, 0.24)
	ground.material_override = fm
	vp.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	vp.add_child(sun)
	var n := 8
	var length := CLIPS.length(clip)
	for i in n:
		var holder := Node3D.new()
		vp.add_child(holder)
		holder.position = Vector3((i - (n - 1) * 0.5) * 1.9, 0, 0)
		holder.rotation.y = PI - _yaw   # 0.9: three quarters toward the camera
		var m: Node3D = (CREATURE if _who in ["tireless", "keeper"] else MODEL).new()
		holder.add_child(m)
		if _who == "tireless":
			m.build_tireless("preview")
		elif _who == "keeper":
			m.build_keeper()
		elif _who == "reporter":
			m.build_reporter(8)
		else:
			m.build_kind(_who, "preview")
		m.free_hands = true
		m.play(clip, {"hold": true, "fade": 0.0})
		m._act.t = length * i / float(n - 1) if not CLIPS._clips[clip].loop else length * i / float(n)
		m.animate(0.0, false, false, 0.0)
		m.sync()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.9
	vp.add_child(cam)
	cam.position = Vector3(0, 1.0, 12)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.current = true
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out.path_join(clip + ".png"))
	vp.queue_free()
	await process_frame

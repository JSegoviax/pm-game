extends SceneTree
## Films the reporter and one of the Kept going through everything they do, frame by frame, so a
## change to how people move can be watched and compared. It drives the game's own player.gd
## and resident.gd (held buttons, shots, swings, blows), not the model alone. Needs a screen:
##   godot --path . --rendering-driver opengl3 --fixed-fps 30 -s tests/render_animation.gd -- <folder> [reporter|kept|all]
## Writes <folder>/<set>/0001.png ... at the game's own 320x240. Turn a set into a film with
##   ffmpeg -framerate 30 -i <folder>/<set>/%04d.png -vf scale=960:720:flags=neighbor -pix_fmt yuv420p <set>.mp4

const FPS := 30

var _vp: SubViewport
var _out := ""
var _frame := 0
var _cam: Camera3D
var _follow: Node3D
var _cam_off := Vector3(2.6, 1.5, 3.6)
var gs: Node
var _key: OmniLight3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://animation"
	var what := args[1] if args.size() > 1 else "all"
	gs = root.get_node("GameState")
	gs.meta.reporter = 8
	if what in ["reporter", "all"]:
		await _film_reporter(out.path_join("reporter"))
	if what in ["kept", "all"]:
		await _film_kept(out.path_join("kept"))
	print("filmed to ", out)
	quit()


func _stage(out: String) -> void:
	_out = out
	_frame = 0
	DirAccess.make_dir_recursive_absolute(out)
	_vp = SubViewport.new()
	_vp.size = Vector2i(320, 240)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.own_world_3d = true
	root.add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.42, 0.48)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	# A floor to stand on, with boards so a sliding foot shows
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	cs.shape = box
	cs.position.y = -0.5
	floor_body.add_child(cs)
	_vp.add_child(floor_body)
	for i in 60:
		var board := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(60, 0.02, 0.48)
		board.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.30, 0.24, 0.18) if i % 2 == 0 else Color(0.25, 0.20, 0.15)
		board.material_override = mat
		board.position = Vector3(0, -0.01, -15.0 + i * 0.5)
		_vp.add_child(board)
	_key = OmniLight3D.new()
	_key.light_color = Color(1.0, 0.86, 0.68)
	_key.light_energy = 2.6
	_key.omni_range = 16.0
	_key.position = Vector3(2.0, 3.4, 3.0)
	_vp.add_child(_key)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	_vp.add_child(_cam)
	_cam.current = true


func _unstage() -> void:
	_vp.queue_free()
	await process_frame


func _shoot(seconds: float) -> void:
	for i in int(round(seconds * FPS)):
		await physics_frame
		await process_frame
		if _follow != null and is_instance_valid(_follow):
			var at := _follow.global_position
			_cam.position = _cam.position.lerp(at + _cam_off, 0.2)
			_cam.look_at_from_position(_cam.position, at + Vector3(0, 0.95, 0))
			_key.position = at + Vector3(2.0, 3.4, 3.0)
		await RenderingServer.frame_post_draw
		_frame += 1
		_vp.get_texture().get_image().save_png(_out.path_join("%04d.png" % _frame))


func _release() -> void:
	for a in ["move_forward", "move_back", "turn_left", "turn_right", "run", "aim"]:
		Input.action_release(a)


func _film_reporter(out: String) -> void:
	_stage(out)
	gs.equipped = ""
	var p: CharacterBody3D = load("res://scripts/player.gd").new()
	_vp.add_child(p)
	p.position = Vector3(0, 0, 0)
	p.rotation.y = -PI / 2   # walking to the right of the picture
	_follow = p
	_cam.position = p.position + _cam_off
	await _shoot(2.0)                       # standing
	Input.action_press("move_forward")
	await _shoot(3.0)                       # walking
	Input.action_press("run")
	await _shoot(3.0)                       # running
	_release()
	await _shoot(1.0)
	Input.action_press("turn_left")         # turning on the spot
	await _shoot(1.2)
	_release()
	Input.action_press("move_back")         # backing away
	await _shoot(2.0)
	_release()
	await _shoot(0.5)
	p.rotation.y = -PI / 2
	# The revolver: raise, fire twice, lower
	gs.equipped = "revolver"
	Input.action_press("aim")
	await _shoot(1.0)
	p.attack_motion(true)
	await _shoot(0.9)
	p.attack_motion(true)
	await _shoot(0.9)
	_release()
	await _shoot(0.7)
	# The pipe: raise, swing twice
	gs.equipped = "pipe"
	Input.action_press("aim")
	await _shoot(0.8)
	p.attack_motion(false)
	await _shoot(0.9)
	p.attack_motion(false)
	await _shoot(0.9)
	_release()
	await _shoot(0.6)
	# The shotgun
	gs.equipped = "shotgun"
	Input.action_press("aim")
	await _shoot(0.9)
	p.attack_motion(true)
	await _shoot(1.1)
	if p.has_method("load_motion"):
		p.load_motion(1.6)   # breaking it open and pushing the shells in
	await _shoot(1.8)
	_release()
	# Walking with it in hand, then putting it away
	Input.action_press("move_forward")
	await _shoot(2.0)
	_release()
	gs.equipped = ""
	await _shoot(0.8)
	# Shoving something off, then being hit, twice, and the last blow
	p.shove(p.global_position - p.global_basis.z)
	await _shoot(0.9)
	p.take_hit(p.global_position - p.global_basis.z * 1.0)
	await _shoot(1.6)
	p.health = 1
	p.take_hit(p.global_position - p.global_basis.z * 1.0)
	await _shoot(3.0)
	_release()
	_follow = null
	p.queue_free()
	await _unstage()


func _film_kept(out: String) -> void:
	_stage(out)
	var prey := Node3D.new()
	_vp.add_child(prey)
	prey.position = Vector3(40, 0, 0)       # far off: it only watches
	var r: CharacterBody3D = load("res://scripts/resident.gd").new()
	r.kind = "member"
	r.resident_id = "film"
	r.lines = PackedStringArray()
	r.talk_lines = PackedStringArray()
	r.threshold = 99
	_vp.add_child(r)
	r.position = Vector3(0, 0, 0)
	r.rotation.y = -PI / 2
	r.bounds = AABB(Vector3(-50, -2, -50), Vector3(100, 6, 100))
	r.target = prey
	_follow = r
	_cam.position = r.position + _cam_off
	await _shoot(2.5)                       # one of the congregation, standing
	prey.position = Vector3(9, 0, 0)
	r.start_hostile()                       # turned: it comes for you
	await _shoot(4.0)
	prey.position = r.position + Vector3(1.6, 0, 0)   # close enough: wind up, lunge, recover
	await _shoot(2.6)
	prey.position = r.position + Vector3(8, 0, 0)
	await _shoot(1.0)
	# Hit with the pipe, then the axe, then shot, then the shotgun
	for w in ["pipe", "fire_axe", "revolver", "shotgun"]:
		r.hp = 6
		r.damage(1, r.global_position + Vector3(1.0, 0, 0.6))
		r.hit_pose(w, r.global_position + Vector3(1.0, 0, 0.6))
		await _shoot(1.5)
	# Shoved: it reels
	r.stagger(r.global_position + Vector3(1, 0, 0))
	await _shoot(3.0)
	# Put down, lying there, and getting back up
	r.down_time = 2.5
	r.damage(99, r.global_position + Vector3(1, 0, 0))
	await _shoot(3.2)
	await _shoot(4.0)
	_follow = null
	r.queue_free()
	prey.queue_free()
	await _unstage()

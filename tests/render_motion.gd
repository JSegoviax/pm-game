extends SceneTree
## Films how everybody in P.M. moves, one set at a time, through the game's own scripts: every
## kind of the Kept from the moment they turn to the moment they're put down and get back up, the
## reporter doing everything a reporter does, and the same in the game's own rooms through its own
## fixed cameras at the Steam Deck's size. Needs a screen:
##   godot --path . --rendering-driver opengl3 --fixed-fps 30 -s tests/render_motion.gd -- <folder> <set> [<set> ...]
## Sets: reporter, hurt, a kind of the Kept (member, nurse, worshipper, choir, observer, sleeper,
## subject, listener, tireless, penitent, shepherd, reporter_kept), and in the game: hall, stairs,
## cold, keeper, small (a word, a blow for a body on the floor, something picked up). Writes <folder>/<set>/0001.jpg ...; turn one into a film with
##   ffmpeg -framerate 30 -i <folder>/<set>/%04d.jpg -pix_fmt yuv420p <set>.mp4
## With no set named it saves a still every half second of a few of them.
## It runs on older versions too (copy it into a worktree), so two versions can be compared.
## Erases the save, like the other tests.

const FPS := 30
const STAGE := ["reporter", "hurt", "member", "nurse", "worshipper", "choir", "observer", "sleeper", "subject",
	"listener", "tireless", "penitent", "shepherd", "reporter_kept"]

var gs: Node
var _vp: Viewport
var _out := ""
var _frame := 0
var _every := 0      # more than 0: a PNG every so many frames instead of a film
var _cam: Camera3D
var _follow: Node3D
var _off := Vector3(2.5, 1.35, 3.2)
var _key: OmniLight3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	gs = root.get_node("GameState")
	gs.reset_all()
	load("res://scripts/story_events.gd").muted = true
	gs.meta.reporter = 8
	await process_frame   # nothing is ready before the first frame
	var sets: Array = args.slice(1)
	if sets.is_empty():
		sets = ["hurt", "member", "tireless"]   # none named: stills of a few (tools/ci/render_screenshots.sh)
		_every = 15
	for what: String in sets:
		_out = out.path_join(what)
		_frame = 0
		DirAccess.make_dir_recursive_absolute(_out)
		if what in STAGE:
			_stage()
			if what in ["reporter", "hurt"]:
				await _reporter(what == "hurt")
			else:
				await _kept(what)
			_vp.queue_free()
			await process_frame
		else:
			await _ingame(what)
		print("filmed ", what, ": ", _frame, " frames")
	gs.reset_all()
	quit()


# ---------------------------------------------------------------- a bare stage, close up

func _stage() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 360)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	_vp = vp
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.11, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.70)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(240, 1, 240)
	cs.shape = box
	cs.position.y = -0.5
	floor_body.add_child(cs)
	vp.add_child(floor_body)
	# Tiles, so a foot that slides shows
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for x in 16:
		for y in 16:
			var c := Color(0.40, 0.36, 0.31) if (x / 8 + y / 8) % 2 == 0 else Color(0.33, 0.30, 0.26)
			img.set_pixel(x, y, c.darkened(0.25) if x % 8 == 0 or y % 8 == 0 else c)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(240, 240)
	ground.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = Vector3(240, 240, 240)
	ground.material_override = mat
	vp.add_child(ground)
	_key = OmniLight3D.new()
	_key.light_color = Color(1.0, 0.90, 0.75)
	_key.light_energy = 3.0
	_key.omni_range = 14.0
	_key.shadow_enabled = true
	vp.add_child(_key)
	_cam = Camera3D.new()
	_cam.fov = 36.0
	vp.add_child(_cam)
	_cam.current = true


func _shoot(seconds: float) -> void:
	for i in int(round(seconds * FPS)):
		await physics_frame
		await process_frame
		if _follow != null and is_instance_valid(_follow):
			var at := _follow.global_position
			if _frame == 0:
				_cam.position = at + _off
			_cam.position = _cam.position.lerp(at + _off, 0.25)
			_cam.look_at_from_position(_cam.position, _cam.position - _off + Vector3(0, 0.85, 0))
			_key.position = at + Vector3(1.6, 3.0, 2.2)
		await RenderingServer.frame_post_draw
		_frame += 1
		if _every == 0:
			_vp.get_texture().get_image().save_jpg(_out.path_join("%04d.jpg" % _frame), 0.92)
		elif _frame % _every == 1:
			_vp.get_texture().get_image().save_png(_out.path_join("%04d.png" % _frame))


func _release() -> void:
	for a in ["move_forward", "move_back", "turn_left", "turn_right", "run", "aim"]:
		Input.action_release(a)


func _reporter(hurt: bool) -> void:
	gs.equipped = ""
	gs.health = 5
	var p: CharacterBody3D = load("res://scripts/player.gd").new()
	_vp.add_child(p)
	p.rotation.y = -PI / 2
	_follow = p
	if hurt:
		for h in [3, 1]:
			p.health = h
			gs.health = h
			await _shoot(2.0)
			Input.action_press("move_forward")
			await _shoot(2.5)
			Input.action_press("run")
			await _shoot(2.5)
			_release()
			await _shoot(1.0)
			gs.equipped = "revolver"
			await _shoot(0.6)
			Input.action_press("move_forward")
			await _shoot(1.5)
			_release()
			gs.equipped = ""
			await _shoot(0.6)
		_follow = null
		p.queue_free()
		return
	await _shoot(2.0)                       # standing
	Input.action_press("move_forward")
	await _shoot(2.5)
	Input.action_press("run")
	await _shoot(2.5)
	_release()
	await _shoot(0.8)
	Input.action_press("turn_left")
	await _shoot(1.2)
	_release()
	await _shoot(0.4)
	Input.action_press("move_back")
	await _shoot(1.6)
	Input.action_press("run")               # the quick turn
	await _shoot(0.1)
	_release()
	await _shoot(0.9)
	p.rotation.y = -PI / 2
	for w in ["revolver", "shotgun", "pipe", "fire_axe", "letter_opener", "dracula_sword"]:
		gs.equipped = w
		await _shoot(0.8)
		Input.action_press("move_forward")
		await _shoot(1.2)
		Input.action_press("run")
		await _shoot(1.0)
		_release()
		await _shoot(0.4)
		Input.action_press("aim")
		await _shoot(0.8)
		var gun: bool = w in ["revolver", "shotgun"]
		for i in (2 if gun else 3):
			p.attack_motion(gun)
			await _shoot(0.75 if gun else 0.62)
		if gun:
			p.load_motion(1.4)
			await _shoot(1.7)
		_release()
		await _shoot(0.5)
		p.rotation.y = -PI / 2
	gs.equipped = ""
	await _shoot(0.6)
	p.gesture("pick_table", 1.3)
	await _shoot(1.0)
	p.shove(p.global_position - p.global_basis.z)
	await _shoot(0.9)
	for from in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)]:
		p.health = 4
		p._mercy = 0.0
		p.take_hit(p.global_position + from)
		await _shoot(1.3)
	p.heal(1)
	await _shoot(1.3)
	p.health = 1
	p._mercy = 0.0
	p.take_hit(p.global_position - p.global_basis.z)
	await _shoot(2.6)
	_release()
	_follow = null
	p.queue_free()


func _kept(kind: String) -> void:
	var prey := CharacterBody3D.new()
	_vp.add_child(prey)
	prey.position = Vector3(3.6, 0, 1.2)
	var script: String = {"listener": "listener", "tireless": "tireless", "penitent": "penitent", "shepherd": "shepherd"}.get(kind, "resident")
	var r: CharacterBody3D = load("res://scripts/%s.gd" % script).new()
	r.kind = "reporter" if kind == "reporter_kept" else ("member" if kind == "penitent" else kind)
	r.resident_id = "film_" + kind
	r.she = kind in ["worshipper", "nurse", "shepherd"]
	r.lines = PackedStringArray()
	r.talk_lines = PackedStringArray()
	r.threshold = 99
	_vp.add_child(r)
	r.rotation.y = -PI / 2
	r.bounds = AABB(Vector3(-50, -2, -50), Vector3(100, 6, 100))
	_follow = r
	if kind in ["sleeper", "subject"]:
		var top: float = r.BED[kind][0]
		var bed := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.0, top, r.BED[kind][1] * 2.0)
		bed.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.52, 0.55)
		bed.material_override = mat
		bed.position = Vector3(0, top * 0.5, 0)
		_vp.add_child(bed)
		r.start_asleep()
		await _shoot(2.0)
		r.target = prey
		prey.position = Vector3(0.4, 0, 1.05)
		await _shoot(3.4)
		prey.position = Vector3(2.0, 0, 3.4)
		await _shoot(2.6)
	else:
		if kind != "tireless":
			r.target = prey
		await _shoot(2.5)                   # standing, with you in the room
	r.target = prey
	prey.position = r.position + Vector3(6.0, 0, 0)
	r.start_hostile()
	if kind == "listener":
		r.hear(prey.position)
	await _shoot(3.0)
	for i in 3:
		prey.position = r.position + (prey.position - r.position).normalized() * 1.4
		if kind == "listener":
			r.hear(prey.position)
		await _shoot(2.4)
	prey.position = r.position + Vector3(9, 0, 0)
	await _shoot(1.0)
	var ahead := Vector3(1.0, 0, 0)
	for w in ["pipe", "fire_axe", "revolver", "shotgun"]:
		for from: Vector3 in ([ahead, -ahead] if w == "revolver" else [ahead]):
			r.hp = 50
			r.damage(1, r.global_position + from)
			if w == "shotgun":
				r.stagger(r.global_position + from, 1.4)
				r._knock = r._knock * 1.7
			if r.has_method("hit_pose"):
				r.hit_pose(w, r.global_position + from)
			await _shoot(1.3)
	r.stagger(r.global_position + ahead)    # shoved
	await _shoot(2.4)
	for w in ["revolver", "shotgun", "fire_axe", "pipe"]:
		var from := ahead if w != "pipe" else -ahead
		r.down_time = 12.0
		r.hp = 1
		if "struck_by" in r:
			r.struck_by = w
		if r.has_method("damage_with") and kind == "penitent":
			r.cracked = true
		r.damage(99, r.global_position + from)
		await _shoot(1.3)
		r._timer = 0.4                      # (a body starts to stir 8 s before it gets up)
		await _shoot(3.0)
		prey.position = r.position + Vector3(9, 0, 0)
	_follow = null
	r.queue_free()
	prey.queue_free()


# ---------------------------------------------------------------- the game itself

func _ingame(what: String) -> void:
	gs.reset_all()
	gs.meta.reporter = 7
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.tutorial_seen = true
	gs.force_seed = 20261211
	gs.pending = "night"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	main.hud.fade(0.0, 0.01)
	gs.settings.aim_assist = true
	_vp = root
	_follow = null
	var p: CharacterBody3D = main.player
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
	match what:
		"hall":
			var r: Node3D = _who(main, "hall")
			var mid: Vector3 = main._bounds[r.home_room].get_center()
			var way := (mid - r.global_position) * Vector3(1, 0, 1)
			_put(main, r.global_position + way.normalized() * minf(4.5, way.length() * 2.0 - 0.8), r.global_position)
			gs.add_item("revolver")
			gs.set_loaded("revolver", 6)
			gs.equipped = "revolver"
			await _shoot(1.0)
			Input.action_press("move_forward")
			await _shoot(1.2)
			_release()
			await _shoot(0.6)
			r.start_hostile()
			r.hp = 40
			await _shoot(1.2)
			Input.action_press("aim")
			await _shoot(0.8)
			for i in 2:
				main._attack()
				await _shoot(0.9)
			_release()
			await _shoot(2.2)               # it reaches you
			p.shove(r.global_position)
			r.stagger(p.global_position)
			await _shoot(0.7)
			Input.action_press("move_back")
			await _shoot(1.4)
			_release()
			Input.action_press("aim")
			await _shoot(0.6)
			r.hp = 1
			r.down_time = 3.5
			p.attack_cd = 0.0
			main._attack()
			await _shoot(2.4)
			_release()
			await _shoot(4.0)
		"stairs":
			_put(main, main.STAIRS + Vector3(0.3, 0.05, 3.2), main.STAIRS + Vector3(0.3, 0, -5))
			await _shoot(0.6)
			Input.action_press("move_forward")
			await _shoot(4.6)
			_release()
			await _shoot(0.6)
			p.face(PI)
			Input.action_press("move_forward")
			Input.action_press("run")
			await _shoot(2.6)
			_release()
			await _shoot(0.5)
		"cold":
			var t: Node3D = _who(main, "tireless_a")
			_put(main, t.global_position + Vector3(0, 0.05, 4.5), t.global_position)
			gs.add_item("pipe")
			gs.equipped = "pipe"
			await _shoot(5.0)
			Input.action_press("aim")
			for i in 4:
				p.health = 5
				p.attack_cd = 0.0
				p.face_point(t.global_position)
				main._attack()
				await _shoot(0.7)
			_release()
			t.hp = 1
			t.damage(9, p.global_position)
			await _shoot(2.5)
		"small":
			# A word with someone, something picked up, a body finished, a door
			var r: Node3D = _who(main, "hall")
			var mid: Vector3 = main._bounds["Foyer"].get_center() * Vector3(1, 0, 1)
			var way := Vector3(-1, 0, 0)
			r.home_room = "Foyer"
			r.bounds = main._bounds["Foyer"]
			r.global_position = mid + Vector3(0.6, 0.05, 1.0)
			r.look_at(r.global_position + way, Vector3.UP)
			_put(main, r.global_position + way * 1.6, r.global_position)
			await _shoot(1.0)
			r.state = r.State.TALKING
			root.get_tree().paused = true
			main._busy = true
			await _shoot(2.5)
			root.get_tree().paused = false
			main._busy = false
			r.state = r.State.IDLE
			gs.add_item("fire_axe")
			gs.equipped = "fire_axe"
			r.start_hostile()
			r.hp = 1
			main._strike(r, 9, "fire_axe")
			await _shoot(1.4)
			_put(main, r.global_position + way * 1.3, r.global_position)
			await _shoot(0.3)
			main._finish_body(r)
			await _shoot(1.4)
			gs.equipped = ""
			await _shoot(0.4)
			main._pickup("rounds", p.global_position - p.global_basis.z * 0.7 - Vector3(0, 0.03, 0), Vector3.ZERO)
			await _shoot(0.4)
			main.interactables[-1].action.call()
			await _shoot(1.4)
			await _press("interact")
			await _shoot(0.6)
		"keeper":
			_put(main, main._bounds["Foyer"].get_center() * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.0), main._bounds["Foyer"].get_center() * Vector3(1, 0, 1))
			gs.remember("been_below")
			main.keeper.release_now(0.2)
			await _shoot(4.0)
			for i in 90:
				if main.keeper.state == main.keeper.State.WINDUP:
					break
				await _shoot(0.1)
			await _shoot(3.4)
			p.health = 5
			main.keeper.hp = 1
			main.keeper.damage(5, p.global_position)
			await _shoot(2.5)
	_release()
	main.queue_free()
	await process_frame


func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await process_frame


func _who(main: Node, id: String) -> Node3D:
	for r in main.residents:
		if r.resident_id == id:
			return r
	return null


func _put(main: Node, at: Vector3, look: Vector3) -> void:
	main.player.global_position = at
	main.player.face_point(look)
	main._update_camera(true)

extends SceneTree
## People move with authored clips (v0.9.45): the clip file, the walk keeping pace with the
## floor, changes of clip that fade and never snap, the weapon in the reporter's hand, and the
## clips the game plays for a swing, a shot, a blow taken, a fall, and what the Kept do.
##   godot --headless --path . -s tests/test_animation.gd

const MODEL := preload("res://scripts/character_model.gd")
const CLIPS := preload("res://scripts/anim_clips.gd")

var fails := 0
var gs: Node


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


## How far the palm of the left hand is from `at`.
func palm_off(body: Node3D, at: Vector3) -> float:
	return (body.hand_l.global_transform * Vector3(0, -0.055, 0)).distance_to(at)


func _initialize() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.reset_all()
	var player_script: GDScript = load("res://scripts/player.gd")
	var resident_script: GDScript = load("res://scripts/resident.gd")

	# --- the clip file
	var names: Array = CLIPS.names()
	check(names.size() >= 30, "the clip file loads (%d clips)" % names.size())
	var want: Array = []
	for k in ["idle", "walk", "run", "back"]:
		want.append(MODEL.GAIT[k])
	var arms: Dictionary = player_script.get_script_constant_map()["ARMS"]
	for w in arms:
		for k in ["ready", "load"]:
			if arms[w].has(k):
				want.append(arms[w][k])
		for u in arms[w].uses + ([arms[w].finish] if arms[w].has("finish") else []):
			want.append(u.clip)
		for k in ["idle", "run"]:
			if arms[w].get("carry", {}).has(k):
				want.append(arms[w].carry[k])
	var rc: Dictionary = resident_script.get_script_constant_map()
	for pair in rc["CALM"] + rc["SHAMBLES"]:
		want.append_array(pair)
	want.append_array(rc["HIT_CLIPS"].values() + rc["REELS"].values())
	for k in rc["BLOWS"]:
		want.append_array(rc["BLOWS"][k].map(func(b) -> String: return b.clip))
	for k in rc["FALLS"]:
		if rc["FALLS"][k][0] != "":
			want.append(rc["FALLS"][k][0])
	for k in MODEL.RISES:
		want.append(MODEL.RISES[k][0])
	want.append_array(["dizzy", "zombie_scratch", "zombie_run", "slam_two", "swing_two", "pray", "kneel", "walk_large",
		"blast_two", "consume", "pick_table", "pick_floor", "interact", "pour", "shiver", "idle_shake", "idle_talk", "idle_hurt",
		"walk_female", "beast_idle", "beast_sneak", "beast_walk", "beast_run", "beast_bow", "beast_shake", "beast_death"])
	var missing: Array = want.filter(func(c) -> bool: return not CLIPS.has(c))
	check(missing.is_empty(), "every clip the game asks for is in the file (missing: %s)" % str(missing))
	var bad_unit := 0
	var bad_hip := 0
	var seam := 0.0
	var seam_at := ""
	var q: Array[Quaternion] = []
	q.resize(CLIPS.TRACKS)
	var q2: Array[Quaternion] = []
	q2.resize(CLIPS.TRACKS)
	for clip: String in names:
		var length := CLIPS.length(clip)
		for i in 24:
			var hip := CLIPS.sample(clip, length * i / 24.0, q)
			for b in CLIPS.TRACKS:
				if absf(q[b].length() - 1.0) > 0.01:
					bad_unit += 1
			if hip.length() > 1.6 or is_nan(hip.x):
				bad_hip += 1
		if CLIPS._clips[clip].loop:
			# A loop's end meets its start: going round is no bigger a step than any other frame
			var n := int(CLIPS._clips[clip].frames)
			var inside := 0.0
			for f in n - 1:
				CLIPS.sample(clip, f / 24.0, q)
				CLIPS.sample(clip, (f + 1) / 24.0, q2)
				for b in 13:
					inside = maxf(inside, q[b].angle_to(q2[b]))
			CLIPS.sample(clip, (n - 1) / 24.0, q)
			CLIPS.sample(clip, 0.0, q2)
			for b in 13:
				var a := q[b].angle_to(q2[b]) - inside * 1.5
				if a > seam:
					seam = a
					seam_at = clip
	check(bad_unit == 0 and bad_hip == 0, "every frame is a sound pose (%d bad turns, %d bad hips)" % [bad_unit, bad_hip])
	check(seam < 0.05, "loops meet their own start (the worst step round is %.2f rad more than a step inside, %s)" % [seam, seam_at])

	# --- a body walking: feet on the floor, in step with it
	var m: Node3D = MODEL.new()
	m.build_reporter(3)
	m.free_hands = true
	var cart := Node3D.new()
	root.add_child(cart)
	cart.add_child(m)
	await process_frame
	var sole := 0.08 * float(m.look.get("height", 1.0))
	for gait in [["walk", 0.0, 1.6], ["run", 1.0, 3.2]]:
		var run: float = gait[1]
		var speed: float = gait[2]
		var phase := 0.0
		var dt := 1.0 / 60.0
		var low := INF
		var high := -INF
		var slid := 0.0
		var planted := 0.0
		var last := {}
		cart.position = Vector3.ZERO
		for i in 240:
			phase += speed * dt * m.stride_rate(run)
			cart.position.z -= speed * dt
			m.animate(phase, true, false, dt, run)
			if i < 40:
				continue   # into its stride first
			var lowest := INF
			var down: Node3D = null
			for foot: Node3D in [m.foot_l, m.foot_r]:
				var y := foot.global_position.y - sole
				if y < lowest:
					lowest = y
					down = foot
			low = minf(low, lowest)
			high = maxf(high, lowest)
			# The foot that's down should stay where it is on the floor while the body passes over
			# it (measured at the ball of the foot, which is the last part to leave)
			var ball: Vector3 = down.global_transform * Vector3(0, -sole, -0.12)
			if ball.y < 0.03 and last.get("foot") == down:
				slid += absf(ball.z - float(last.z))
				planted += speed * dt
			last = {"foot": down, "z": ball.z}
		check(low > -0.035 and low < 0.04, "%s: the feet come down onto the floor, not through it or above it (lowest %.3f m)" % [gait[0], low])
		var slip := slid / maxf(planted, 0.001)
		check(slip < 0.4, "%s: the foot on the floor stays put as the body passes over it (slips %.0f%% of the way)" % [gait[0], slip * 100.0])
		if run > 0.0:
			check(high > 0.02, "run: both feet leave the floor between strides (%.3f m)" % high)
	check(m.stride_rate(1.0) < m.stride_rate(0.0), "a run's stride is longer than a walk's")

	# --- changes of clip fade: nothing snaps from one pose to another
	var worst := 0.0
	var worst_at := ""
	var prev: Array = []
	var script := [[0, "walk"], [40, "swing"], [80, "idle"], [110, "aim"], [150, "shot"], [190, "hit"], [230, "walk"], [270, "stop"]]
	var moving := false
	var phase2 := 0.0
	for i in 320:
		for step in script:
			if step[0] == i:
				match step[1]:
					"walk": moving = true
					"idle": moving = false
					"swing": m.play("axe_swing", {"land": [CLIPS.mark("axe_swing", "hit"), 0.16]})
					"aim": m.stance = "pistol_aim"
					"shot": m.play("pistol_fire", {"from": 0.08, "to": 0.4, "fade": 0.03})
					"hit": m.play("hit_head", {"fade": 0.12})
					"stop":
						m.stance = ""
						moving = false
		if moving:
			phase2 += 1.6 / 60.0 * m.stride_rate()
		m.animate(phase2, moving, false, 1.0 / 60.0)
		var now: Array = []
		for b in 13:
			now.append(m._nodes[b].quaternion)
		if not prev.is_empty():
			for b in 13:
				var a := (prev[b] as Quaternion).angle_to(now[b])
				if a > worst:
					worst = a
					worst_at = "frame %d, bone %d" % [i, b]
		prev = now
	check(worst < 0.7, "through a walk, a swing, a raised gun, a shot and a blow, no joint jumps (most in one frame: %.2f rad, %s)" % [worst, worst_at])

	# --- play(): landing on time, the legs left walking, holding the last frame
	m.stance = ""
	m.play("swing_two", {"land": [CLIPS.mark("swing_two", "hit"), 0.16], "speed": 1.0})
	for i in 16:
		m.animate(0.0, false, false, 0.01)
	check(absf(m._act_at() - CLIPS.mark("swing_two", "hit")) < 0.02, "a swing's clip is hurried so the blow lands when the game says (%.2f s into the clip after 0.16 s)" % m._act_at())
	m.stop(0.0)
	for i in 30:
		m.animate(0.0, false, false, 0.02)
	var ph := 1.9
	for i in 30:
		m.animate(ph, true, false, 0.02)
	var walking_leg: Quaternion = m.leg_l.quaternion
	var walking_arm: Quaternion = m.arm_l.quaternion
	m.play("pistol_reload", {"parts": "upper", "fade": 0.0})
	for i in 20:
		m.animate(ph, true, false, 0.02)
	check(m.leg_l.quaternion.angle_to(walking_leg) < 0.02 and m.arm_l.quaternion.angle_to(walking_arm) > 0.3, "an action for the arms leaves the legs walking")
	m.play("fall_back", {"hold": true})
	for i in 300:
		m.animate(0.0, false, false, 0.02)
	check(m.playing() == "fall_back" and m.hips.position.y < m._hip_y * 0.5, "a fall holds its last frame: the body stays down (hips %.2f m)" % m.hips.position.y)
	m.stop()
	for i in 60:
		m.animate(0.0, false, false, 0.02)
	check(m.playing() == "" and absf(m.hips.position.y - m._hip_y) < 0.06, "and stop() gives it back to the idle")
	# Someone standing in the room with you breathes a few times a second, not sixty
	m.idle_life = false
	m.idle_fps = 8.0
	for i in 60:
		m.animate(0.0, false, false, 1.0 / 60.0)
		m.sync()
	var ticks := 0
	for i in 60:
		m.animate(0.0, false, false, 1.0 / 60.0)
		if m.sync() > 0:
			ticks += 1
	check(ticks >= 4 and ticks <= 10, "with idle_fps 8 a standing body moves on %d frames in a second of 60" % ticks)
	cart.queue_free()

	# --- the reporter, through player.gd
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	cs.shape = box
	cs.position.y = -0.5
	floor_body.add_child(cs)
	root.add_child(floor_body)
	gs.meta.reporter = 4
	gs.equipped = ""
	var p: CharacterBody3D = player_script.new()
	root.add_child(p)
	await frames(5)
	var body: Node3D = p.get_node("Model")
	check(body.held_item() == null and (body.get_node("Book") as MeshInstance3D).visible, "with nothing ready the reporter holds the notebook")
	var held_ok := true
	for w: String in arms:
		gs.equipped = w
		await frames(3)
		await process_frame   # on a busy machine three physics frames can pass between two pictures
		await process_frame
		var item: Node3D = body.held_item()
		var meshes: Array[Node] = []
		if item != null:
			meshes = item.find_children("*", "MeshInstance3D", true, false)
		if item == null or meshes.size() != 1 or (meshes[0] as MeshInstance3D).mesh.get_surface_count() != 1 or item.get_parent() != body.hand_r:
			held_ok = false
			print("  not held properly: ", w)
	check(held_ok, "each of the %d weapons is in the right hand when it's ready, as one mesh and one draw call" % arms.size())
	check(not (body.get_node("Book") as MeshInstance3D).visible, "and the notebook is put away")
	gs.equipped = "revolver"
	await frames(3)
	Input.action_press("aim")
	await frames(40)
	var muzzle: Vector3 = body.held_item().global_transform * Vector3(0.2, 0.016, -0.008)
	var grip: Vector3 = body.held_item().global_transform * Vector3(-0.066, 0.016, 0.055)
	var aim := (muzzle - grip).normalized()
	var facing := -p.global_basis.z
	check(p.aiming and body.stance == "pistol_aim", "holding Aim raises the revolver")
	check(aim.dot(facing) > 0.8 and grip.y > 1.1 and (grip - p.global_position).dot(facing) > 0.3, "it is out in front at shoulder height, pointing where the reporter faces (%.2f, %.2f m up)" % [aim.dot(facing), grip.y])
	check(palm_off(body, grip) < 0.09, "and the other hand comes up to it (%.2f m from the grip)" % palm_off(body, grip))
	p.attack_motion(true)
	await frames(2)
	check(body.playing() == "pistol_fire", "a shot plays its kick")
	check(palm_off(body, body.held_item().global_transform * Vector3(-0.066, 0.016, 0.055)) < 0.09, "with both hands on it")
	await frames(60)
	check(body.playing() == "" and body.stance == "pistol_aim", "and the gun comes back to the aim")
	p.load_motion(1.4)
	await frames(3)
	check(body.playing() == "pistol_reload", "loading the revolver has its own motion")
	await frames(100)
	Input.action_release("aim")
	# Everything held in both hands is (a playtest, Dec 29: "gun aim doesn't pull extra hand to weapon")
	var one_hand := []
	for w: String in arms:
		if not arms[w].has("raised") and not arms[w].has("second"):
			continue
		gs.equipped = w
		await frames(3)
		Input.action_press("aim")
		await frames(45)
		var where: Vector3 = body.held_item().global_transform * (arms[w].get("raised", arms[w].get("second")) as Vector3)
		if palm_off(body, where) > 0.05:
			one_hand.append("%s %.2f" % [w, palm_off(body, where)])
		Input.action_release("aim")
		await frames(20)
	check(one_hand.is_empty() and arms.revolver.has("raised"), "every weapon for two hands has both on it when it's raised (%s)" % ", ".join(one_hand))
	gs.equipped = "pipe"
	await frames(5)
	Input.action_press("aim")
	await frames(20)
	var tip0: Vector3 = body.held_item().global_transform * Vector3(0.37, 0.027, 0.0)
	p.attack_motion(false)
	var swept := 0.0
	var fastest_at := 0.0
	var fastest := 0.0
	var t := 0.0
	var tip := tip0
	for i in 30:
		await physics_frame
		t += 1.0 / 60.0
		var now: Vector3 = body.held_item().global_transform * Vector3(0.37, 0.027, 0.0)
		var v := (now - tip).length() * 60.0
		swept += (now - tip).length()
		if v > fastest and t < 0.3:
			fastest = v
			fastest_at = t
		tip = now
	check(swept > 1.5 and fastest > 6.0, "a swing carries the pipe's end through an arc (%.1f m, %.0f m/s at its fastest)" % [swept, fastest])
	check(absf(fastest_at - p.SWING_HIT) < 0.09, "and it is moving fastest about when the blow lands (%.2f s, the blow at %.2f s)" % [fastest_at, p.SWING_HIT])
	Input.action_release("aim")
	gs.equipped = ""
	await frames(40)
	p.shove(p.global_position - p.global_basis.z)
	await frames(2)
	check(body.playing() == "blast_two", "a shove is both hands thrown out")
	await frames(60)
	p.take_hit(p.global_position - p.global_basis.z)
	await frames(2)
	check(body.playing() in ["hit_head", "hit_chest"], "a blow taken shows (%s)" % body.playing())
	await frames(80)
	p.health = 1
	p._mercy = 0.0
	p.take_hit(p.global_position - p.global_basis.z)
	await frames(200)
	var lying: AABB = body.posed_aabb()
	check(p.health == 0 and body.playing() == "fall_back", "the last blow drops the reporter")
	check(lying.end.y < 0.6 and lying.position.y > -0.03, "flat on the floor, nothing under it (%.2f to %.2f m)" % [lying.position.y, lying.end.y])
	p.queue_free()

	# --- one of the Kept, through resident.gd
	var prey := Node3D.new()
	root.add_child(prey)
	prey.position = Vector3(30, 0, 0)
	var r: CharacterBody3D = resident_script.new()
	r.kind = "member"
	r.resident_id = "anim_test"
	r.lines = PackedStringArray()
	r.talk_lines = PackedStringArray()
	r.threshold = 99
	root.add_child(r)
	r.bounds = AABB(Vector3(-50, -2, -50), Vector3(100, 6, 100))
	r.target = prey
	await frames(5)
	var rb: Node3D = r.get_node("Model")
	var calm: Array = rc["CALM"].map(func(x) -> String: return x[0])
	check(rb.gait.idle in calm and rb.idle_fps > 0.0, "calm, a member stands in one of the calm ways, and breathes with you in the room")
	prey.position = Vector3(8, 0, 0)
	r.start_hostile()
	await frames(90)
	var shambles: Array = rc["SHAMBLES"].map(func(x) -> String: return x[1])
	check(rb.gait.walk in shambles, "turned, they take one of the shambles (%s)" % rb.gait.walk)
	var other: CharacterBody3D = resident_script.new()
	other.kind = "member"
	other.resident_id = "anim_test"
	root.add_child(other)
	await frames(2)
	other._set_gait(true)
	check(other.get_node("Model").gait.walk == rb.gait.walk, "the same resident shambles the same way every night")
	other.queue_free()
	check(r.global_position.x > 0.5, "and comes for you (%.1f m closer)" % r.global_position.x)
	prey.position = r.global_position + Vector3(1.5, 0, 0)
	var clawed := false
	for i in 60:
		await physics_frame
		if r.state == r.State.WINDUP and rb.playing() in rc["BLOWS"][""].map(func(b) -> String: return b.clip):
			clawed = true
	check(clawed, "in reach, the claw: one clip from the wind-up through the lunge")
	prey.position = r.global_position + Vector3(9, 0, 0)
	await frames(140)
	r.stagger(r.global_position + Vector3(1, 0, 0))
	await frames(3)
	check(r.state == r.State.STUNNED and rb.stance == "dizzy" and rb.playing() != "", "shoved, they reel (%s over %s)" % [rb.playing(), rb.stance])
	r.hit_pose("pipe", r.global_position + Vector3(1, 0, 0.5))
	await frames(2)
	check(rb.playing() == "hit_head", "a pipe snaps the head round")
	r.down_time = 1.0
	r.damage(99, r.global_position + Vector3(1, 0, 0))
	await frames(50)
	check(r.is_down() and r.lying() > 0.9, "put down, they lie on the floor as before (%.2f)" % r.lying())
	await frames(200)
	check(r.state == r.State.STALKING and rb.stance == "" and not rb._posed, "and get back up into the shamble")
	r.queue_free()
	prey.queue_free()

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

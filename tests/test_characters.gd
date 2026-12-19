extends SceneTree
## Headless test: the character models. Every kind builds as a person (one skinned body and a head
## on a rig of bones) in two draw calls and a small triangle budget, everyone bends at the knees and elbows
## and runs with its own cycle, no two of the first 60 reporters look alike, two in
## a row never share a coat, a reporter's look never changes, and in the game tonight's reporter wears
## their own look while the one in Cold Storage wears the last reporter's.
## Run: godot --headless --path . -s tests/test_characters.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

const MODEL := preload("res://scripts/character_model.gd")
const MAX_TRIS := 2000


func _initialize() -> void:
	await process_frame
	for k in MODEL.KINDS:
		var m: Node3D = MODEL.new()
		if k == "reporter":
			m.build_reporter(1)
		else:
			m.build_kind(k, "test")
		root.add_child(m)
		await process_frame
		var meshes := m.find_children("*", "MeshInstance3D", true, false)
		var limbs: bool = m.arm_l != null and m.arm_r != null and m.leg_l != null and m.leg_r != null
		var joints: bool = m.shin_l != null and m.shin_r != null and m.fore_l != null and m.fore_r != null
		check(meshes.size() == 2 and limbs and joints and m.has_node("Rig") and m.has_node("Head"), "%s: one skinned body and a head on a rig with knees and elbows, in %d meshes" % [k, meshes.size()])
		var tris: int = m.triangle_count()
		check(tris > 150 and tris <= MAX_TRIS, "%s: %d triangles" % [k, tris])
		var aabb: AABB = m.posed_aabb()
		check(aabb.position.y > -0.02 and aabb.end.y > 1.6 and aabb.end.y < 2.05, "%s: stands on the floor, %.2f m tall" % [k, aabb.end.y])
		# Arms swing when walking and reach out in front (towards -z)
		for i in 30:
			m.animate(1.2, true, true, 0.05)
		var hand: Vector3 = m.arm_r.global_transform * Vector3(0, -0.6, 0)
		check(hand.z < -0.25 or k in ["reporter", "nurse", "choir", "observer"], "%s: arms reach forward (%.2f)" % [k, hand.z])
		# The shotgun can take the head: it goes, and a stump is left at the neck
		var head_y: float = (m.get_node("Head") as MeshInstance3D).get_aabb().get_center().y
		check(head_y > 1.45, "%s: the head's own mesh is the head (%.2f m up)" % [k, head_y])
		check(m.lose_head() and not m.has_head() and m.has_node("Stump"), "%s: losing the head leaves a stump" % k)
		m.queue_free()

	# The run is its own cycle, not a faster walk
	var rr: Node3D = MODEL.new()
	rr.jointed = true
	rr.build_reporter(3)
	root.add_child(rr)
	await process_frame
	var rm := rr.find_children("*", "MeshInstance3D", true, false).size()
	check(rm == 2 and rr.shin_l != null and rr.shin_r != null, "the reporter you play bends at the knees, in %d meshes" % rm)
	check(rr.fore_l != null and rr.fore_r != null and absf(rr.fore_r.rotation.x) > 0.8, "the reporter's free arm bends at the elbow; the notebook arm stays bent")
	check(rr.triangle_count() <= MAX_TRIS, "the jointed reporter is %d triangles" % rr.triangle_count())
	for i in 30:
		rr.animate(1.2, true, true, 0.05)
	check(absf(rr.fore_l.rotation.x) < 0.1, "aiming arms are straight at the elbow (%.2f)" % rr.fore_l.rotation.x)
	for i in 60:
		rr.animate(0.0, false, false, 0.05)   # lower the arms again
	var walk := _pose(rr, 0.0)
	var run := _pose(rr, 1.0)
	check(run.thigh > walk.thigh + 0.25, "running drives the knee higher (thigh %.2f vs %.2f walking)" % [run.thigh, walk.thigh])
	check(run.kick > 1.2 and walk.kick < 0.6, "running kicks the back foot up behind (knee %.2f vs %.2f walking)" % [run.kick, walk.kick])
	check(run.elbow > 1.1 and walk.elbow < 0.4, "running bends the elbow and pumps (%.2f vs %.2f walking)" % [run.elbow, walk.elbow])
	check(run.arm > walk.arm + 0.25, "running swings the arms further (%.2f vs %.2f walking)" % [run.arm, walk.arm])
	check(MODEL.run_lean(1.0) < -0.1 and MODEL.run_lean(0.0) == 0.0, "running leans forward")
	check(rr.stride_bob(PI * 0.5, 1.0) > rr.stride_bob(PI * 0.5, 0.0) + 0.04, "a run floats between strides")
	check(rr.stride_bob(0.0, 1.0) < rr.stride_bob(0.0, 0.0), "a run sinks as the legs pass, a walk rises")
	var half := _pose(rr, 0.5)
	check(half.thigh > walk.thigh and half.thigh < run.thigh, "a half run sits between the walk and the run")
	rr.queue_free()

	# Getting up off the floor is a staged motion, not a plank tipping upright (Jaime, v0.9.36:
	# "These enemies still get up like Michael Jackson in moonwalker")
	# (Measured on someone in a coat: a long robe's hem is cloth, and pools into the floor.)
	var gm: Node3D = MODEL.new()
	gm.build_reporter(1)
	root.add_child(gm)
	await process_frame
	var stand_hips: float = gm.hips.position.y
	var mids := {}
	for style in MODEL.FLOOR_STYLES:
		gm.floor_pose(0.0, style)
		var flat: AABB = gm.posed_aabb()
		check(flat.position.y > -0.01 and flat.position.y < 0.03 and flat.end.y < 0.45, "%s: lying, the body is flat on the floor (%.3f to %.2f m)" % [style, flat.position.y, flat.end.y])
		var plank := 0
		var sunk := 0.0
		var crouched := false
		var last := 0.0
		var dipped := false
		for i in 41:
			gm.floor_pose(float(i) / 40.0, style)
			var h: float = gm.hips.position.y
			var knees: float = maxf(absf(gm.shin_l.rotation.x), absf(gm.shin_r.rotation.x))
			if h > stand_hips * 0.3 and h < stand_hips * 0.6:
				crouched = crouched or knees > 1.0 or maxf(absf(gm.leg_l.rotation.x), absf(gm.leg_r.rotation.x)) > 0.7
				# Stiff is straight knees AND straight hips; folded double at the waist isn't a plank
				if knees < 0.4 and maxf(absf(gm.leg_l.rotation.x), absf(gm.leg_r.rotation.x)) < 0.35:
					plank += 1
			sunk = minf(sunk, gm.posed_aabb().position.y)
			dipped = dipped or h < last - 0.12
			last = h
			if i == 20:
				mids[style] = [gm.hips.position, gm.leg_l.rotation, gm.leg_r.rotation, gm.arm_l.rotation]
		check(crouched and plank == 0, "%s: on the way up the body folds at the knees or the waist, never a stiff plank (%d stiff moments)" % [style, plank])
		check(sunk > -0.06 and not dipped, "%s: nothing goes through the floor on the way up (%.2f m)" % [style, sunk])
		var up: AABB = gm.posed_aabb()
		check(up.end.y > 1.6 and absf(gm.hips.position.y - stand_hips) < 0.02, "%s: and ends standing (%.2f m tall)" % [style, up.end.y])
	var differ := true
	for a in MODEL.FLOOR_STYLES:
		for b in MODEL.FLOOR_STYLES:
			if a < b:
				var d := 0.0
				for j in 4:
					d += ((mids[a][j] as Vector3) - (mids[b][j] as Vector3)).length()
				differ = differ and d > 0.3
	check(differ, "the %d ways up are different motions" % MODEL.FLOOR_STYLES.size())
	gm.stand_clear()
	gm.animate(0.0, false, false, 0.05)
	check(not gm._posed, "back on their feet, the walk takes the body again")
	# Standing still, the Kept hold still: a body that keeps moving makes its room's shadowed light
	# redraw every frame (Chapel went from 104 to 235 draw calls with one worshipper breathing)
	for i in 240:
		gm.animate(0.0, false, false, 1.0 / 60.0)
		gm.sync()
	var moved := 0
	for i in 60:
		gm.animate(0.0, false, false, 1.0 / 60.0)
		moved += gm.sync()
	check(moved == 0, "someone standing still sends no bones to the graphics card (%d sent in a second)" % moved)
	gm.idle_life = true
	moved = 0
	for i in 60:
		gm.animate(0.0, false, false, 1.0 / 60.0)
		moved += gm.sync()
	check(moved > 30, "the reporter you play breathes and shifts their weight (%d sent in a second)" % moved)
	gm.queue_free()

	# The Tireless and the Keeper are built the same way as everyone else
	const CREATURE := preload("res://scripts/creature_model.gd")
	var tl: Node3D = CREATURE.new()
	tl.build_tireless("test")
	root.add_child(tl)
	await process_frame
	var tm := tl.find_children("*", "MeshInstance3D", true, false).size()
	check(tm == 2 and tl.has_node("Rig") and tl.triangle_count() <= MAX_TRIS, "the Tireless is one skinned body and a head (%d meshes, %d triangles)" % [tm, tl.triangle_count()])
	var reach: float = tl.posed_aabb().position.y
	var hands: float = INF
	for pt in tl.posed_points():
		if absf(pt.x) > 0.2:
			hands = minf(hands, pt.y)
	check(hands < tl._hip_y * 0.55, "its hands hang past its knees (%.2f m up, hips at %.2f)" % [hands, tl._hip_y])
	tl.floor_pose(0.0, "pike")
	var tflat: AABB = tl.posed_aabb()
	check(tflat.position.y > -0.01 and tflat.position.y < 0.03 and tflat.end.y < 0.5, "down, it lies flat on the floor (%.3f to %.2f m)" % [tflat.position.y, tflat.end.y])
	var tsunk := 0.0
	for i in 41:
		tl.floor_pose(float(i) / 40.0, "pike")
		tsunk = minf(tsunk, tl.posed_aabb().position.y)
	check(tsunk > -0.06, "and gets up hips first without its long arms going through the floor (%.2f m)" % tsunk)
	tl.queue_free()
	var kp: Node3D = CREATURE.new()
	kp.build_keeper()
	root.add_child(kp)
	await process_frame
	check(kp.find_children("*", "MeshInstance3D", true, false).size() == 2 and kp.triangle_count() <= MAX_TRIS, "the Keeper is one skinned body and a head (%d triangles)" % kp.triangle_count())
	# What is worn on the head goes where the head goes (the Listener's blindfold)
	var band := Node3D.new()
	kp.wear_on_head(band, kp._head)
	var before_at: Vector3 = band.global_position
	kp.floor_pose(0.0, "push")
	check(band.global_position.distance_to(before_at) > 1.0 and band.global_position.y < 0.5, "something worn on the head goes down with the head")
	kp.queue_free()

	var seen := {}
	var same := []
	var coat_repeat := []
	for n in range(1, 61):
		var s := MODEL.signature(MODEL.reporter_look(n))
		if seen.has(s):
			same.append([seen[s], n])
		seen[s] = n
		if MODEL.reporter_look(n).coat == MODEL.reporter_look(n + 1).coat:
			coat_repeat.append(n)
	check(same.is_empty(), "the first 60 reporters all look different %s" % [same])
	check(coat_repeat.is_empty(), "two reporters in a row never wear the same coat %s" % [coat_repeat])
	check(MODEL.signature(MODEL.reporter_look(8)) == MODEL.signature(MODEL.reporter_look(8)), "a reporter's look never changes")
	var styles := {}
	var coats := {}
	for n in range(1, 21):
		styles[MODEL.reporter_look(n).hair] = true
		coats[MODEL.reporter_look(n).coat] = true
	check(styles.size() >= 6 and coats.size() >= 9, "20 reporters use %d hairstyles and %d coats" % [styles.size(), coats.size()])

	# In the game
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.reporter = 6
	gs.save_meta()
	gs.force_seed = 14
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	var model: Node3D = main.player.get_node("Model")
	check(model.look.number == 7, "tonight's reporter (#7) wears their own look: %s" % model.look.coat)
	var former = null
	for r in main.residents:
		if r.kind == "reporter":
			former = r
	if former != null:
		var fl: Dictionary = former.get_node("Model").look
		check(fl.number == 6 and fl.turned, "the reporter in Cold Storage is #6, turned, in the %s" % fl.coat)
	else:
		print("SKIP no reporter in Cold Storage on this seed")
	# Holding Run while walking forward eases the reporter into the run cycle, and letting go eases back
	var pl = main.player
	pl.frozen = false
	Input.action_press("move_forward")
	Input.action_press("run")
	for i in 40:
		await physics_frame
	var ran: float = pl._run
	var lean: float = model.rotation.x
	Input.action_release("run")
	for i in 40:
		await physics_frame
	var walked: float = pl._run
	Input.action_release("move_forward")
	check(model.shin_l != null, "the reporter you play has knees")
	check(ran > 0.95 and lean < -0.1, "holding Run runs and leans in (blend %.2f, lean %.2f)" % [ran, lean])
	check(walked < 0.05, "letting go of Run eases back into the walk (blend %.2f)" % walked)
	# In the game, the Kept get up their own ways and end on their feet
	var ways := {}
	for x in main.residents:
		if x._floor_style != "":
			ways[x._floor_style] = true
	check(ways.size() >= 2, "the Kept in tonight's compound get up %d different ways" % ways.size())
	var riser = null
	for x in main.residents:
		if x._floor_style != "" and x.is_target() and not x._in_bed and x.kind != "founder":
			riser = x
			break
	if riser != null:
		riser.hp = 1
		riser.damage(5, riser.global_position + Vector3(0, 0, 1))
		for i in 60:
			await physics_frame
		check(riser.is_down() and riser.lying() > 0.99, "one struck down lies flat (%s)" % riser.kind)
		riser._timer = 0.05
		var bent_up := false
		for i in 400:
			await physics_frame
			if riser.state == riser.State.RISING and riser.lying() > 0.2 and riser.lying() < 0.8 and absf(riser._body.shin_l.rotation.x) + absf(riser._body.shin_r.rotation.x) > 1.0:
				bent_up = true
			if riser.state not in [riser.State.DOWN, riser.State.RISING]:
				break
		check(bent_up, "and gets up through bent knees")
		check(riser.state not in [riser.State.DOWN, riser.State.RISING] and not riser._body._posed and riser._body.position.length() < 0.01, "then stands on their feet again (%s)" % riser.state_name())
	else:
		print("SKIP nobody to knock down on this seed")
	# Burned bodies go black
	var someone = main.residents[0]
	someone.get_node("Model").scorch()
	check(someone.get_node("Model").char_material.albedo_color.v < 0.2, "a burned body goes black")
	main.queue_free()
	await process_frame
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit()


## Runs the cycle through and returns the biggest swings: forward thigh, knee bend, elbow, arm.
func _pose(m: Node3D, run: float) -> Dictionary:
	var out := {"thigh": 0.0, "kick": 0.0, "elbow": 0.0, "arm": 0.0}
	for i in 240:
		var ph := i * TAU / 60.0
		for j in 6:
			m.animate(ph, true, false, 0.016, run)
		out.thigh = maxf(out.thigh, m.leg_l.rotation.x)
		out.kick = maxf(out.kick, -m.shin_l.rotation.x)
		out.elbow = maxf(out.elbow, m.fore_l.rotation.x)
		out.arm = maxf(out.arm, m.arm_l.rotation.x)
	return out

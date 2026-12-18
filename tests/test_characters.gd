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

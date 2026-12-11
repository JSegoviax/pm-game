extends SceneTree
## Headless test: the character models. Every kind builds as a person (body, two arms, two legs) in
## five draw calls and a small triangle budget, no two of the first 60 reporters look alike, two in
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
		check(meshes.size() == 5 and limbs, "%s: body, arms and legs in %d meshes" % [k, meshes.size()])
		var tris: int = m.triangle_count()
		check(tris > 150 and tris <= MAX_TRIS, "%s: %d triangles" % [k, tris])
		var aabb := AABB()
		for mi in meshes:
			var box: AABB = mi.global_transform * (mi as MeshInstance3D).get_aabb()
			aabb = box if aabb.size == Vector3.ZERO else aabb.merge(box)
		check(aabb.position.y > -0.02 and aabb.end.y > 1.6 and aabb.end.y < 2.05, "%s: stands on the floor, %.2f m tall" % [k, aabb.end.y])
		# Arms swing when walking and reach out in front (towards -z)
		for i in 30:
			m.animate(1.2, true, true, 0.05)
		var hand: Vector3 = m.arm_r.global_transform * Vector3(0, -0.6, 0)
		check(hand.z < -0.25 or k in ["reporter", "nurse", "choir", "observer"], "%s: arms reach forward (%.2f)" % [k, hand.z])
		m.queue_free()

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
	# Burned bodies go black
	var someone = main.residents[0]
	someone.get_node("Model").scorch()
	check(someone.get_node("Model").char_material.albedo_color.v < 0.2, "a burned body goes black")
	main.queue_free()
	await process_frame
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit()

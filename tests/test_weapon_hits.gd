extends SceneTree
## Headless test: every weapon throws a body its own way (Jaime, after v0.9.33: "We need
## different animations for the different weapons"), and up close the shotgun can take the head
## off, likelier the closer; a headless body goes down for good, and a paused night keeps it so.
## Run: godot --headless --path . -s tests/test_weapon_hits.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _face(who: Node3D, at: Vector3) -> void:
	var d := at - who.global_position
	who.rotation.y = atan2(-d.x, -d.z)


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(5)
	gs.settings.aim_assist = false
	var p = main.player
	var r = main.get_node("Resident_hall")
	var home: Vector3 = r.global_position
	r._talked = true   # no small talk: a line on screen would hold the night still
	r.lines = PackedStringArray()
	r.start_hostile()
	for x in main.residents:
		if x != r:
			x.target = null
	p.global_position = home + Vector3(0, 0.05, 1.4)
	_face(p, home)
	r.look_at(p.global_position, Vector3.UP)
	main._update_camera(true)
	await frames(3)

	# --- each weapon's pose
	gs.hold_attacks(10000.0)   # nobody swings at the reporter during this part
	var poses := {}
	for w in ["pipe", "fire_axe", "revolver", "shotgun"]:
		r.hp = 50
		r.start_hostile()
		r.global_position = home
		r.target = p
		r.stagger(p.global_position, 1.0)
		r.hit_pose(w, p.global_position)
		await frames(3)
		var b: Node3D = r._body
		poses[w] = b.rotation
		check(r._pose == r.POSES[w], "%s: the %s pose" % [w, r._pose])
		await frames(80)
		check(absf(b.rotation.x) < 0.01 and absf(b.rotation.y) < 0.01 and absf(b.rotation.z) < 0.07, "%s: back upright once it's over" % w)
	check(absf(poses.pipe.z) > 0.2, "a pipe snaps the head and shoulders sideways")
	check(poses.fire_axe.x < -0.2, "the axe doubles them over")
	check(absf(poses.revolver.y) > 0.3, "a round spins them at the shoulder")
	# Since v0.9.45 the hit clip does part of the reel, so the whole-body lean is 0.6 of what it was
	# (resident.gd POSE_LEAN); the blast is still the hardest lean of the four
	check(poses.shotgun.x > 0.35 and poses.shotgun.x > absf(poses.fire_axe.x), "the shotgun bends them right back")
	check(poses.pipe != poses.fire_axe and poses.fire_axe != poses.revolver and poses.revolver != poses.shotgun, "four different reactions")

	# --- the chance by distance
	check(main.head_chance(1.0) > main.head_chance(2.5) and main.head_chance(2.5) > main.head_chance(5.0) and main.head_chance(8.0) == 0.0,
		"the closer the shot, the likelier the head comes off (%.2f, %.2f, %.2f, none past 5.5 m)" % [main.head_chance(1.0), main.head_chance(2.5), main.head_chance(5.0)])
	check(main.shotgun_damage(6, 1.0) > main.shotgun_damage(6, 2.5), "and point blank it does more damage")

	# --- the head comes off
	r.global_position = home
	r.hp = 50
	r.start_hostile()
	r.target = null
	gs.attack_hold = 0.0
	p.global_position = home + Vector3(0, 0.05, 1.2)
	_face(p, home)
	await frames(3)
	gs.add_item("shotgun"); gs.add_item("shells")
	gs.equipped = "shotgun"
	main.head_odds = 1000.0
	p.attack_cd = 0.0
	main._attack()
	await frames(40)
	check(r.headless and not r.get_node("Model").has_head() and r.get_node("Model").has_node("Stump"), "point blank, the blast takes the head")
	check(r.is_dead() and gs.flags.get("dead_" + r.resident_id, "") == "headless", "and it's down for good")
	check(not r.is_target() and main._resident_prompt(r) == "", "nothing left to finish")
	var bits: int = main.get_children().filter(func(n) -> bool: return n is MeshInstance3D and n.mesh is BoxMesh).size()
	check(bits >= 9, "red and bone thrown across the floor (%d pieces)" % bits)
	r.down_time = 0.1
	await frames(90)
	check(r.is_dead(), "it never gets back up")

	# --- a paused night keeps it headless
	var r2 = load("res://scripts/resident.gd").new()
	r2.kind = "member"; r2.resident_id = "t"
	root.add_child(r2)
	await frames(1)
	r2.start_dead("headless")
	check(r2.headless and not r2.get_node("Model").has_head(), "a body put back from a paused night is still headless")

	# --- the Keeper keeps his
	check(not r2.can_lose_head(), "a body on the floor has nothing left to take")
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

extends SceneTree
## Headless test: the shotgun (v0.9.18). It hangs on the gun rack in the Grounds' safe room every
## night and comes off it loaded; its shells lie together in a slot of their own, apart from the
## revolver's rounds; it catches everyone in a wide cone, hardest up close, and throws them back;
## two shots, then it's broken open and loaded; and it can finish a body on the floor.
## Run: godot --headless --path . -s tests/test_shotgun.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

var gs


func _face(who: Node3D, at: Vector3) -> void:
	var d := at - who.global_position
	who.rotation.y = atan2(-d.x, -d.z)


func night(seed: int) -> Node:
	gs.force_seed = seed
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(3)
	return main


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	gs = root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.debug.infinite_ammo = false
	var C = load("res://scripts/combine.gd")

	# 1. Shells are an item of their own
	gs.new_night()
	check(gs.add_item("shells") and gs.shells == 2 and gs.inventory.count("shells") == 1 and gs.ammo == 0, "loose shells take a slot of their own, apart from the rounds")
	check(gs.add_item("shells_box") and gs.shells == 7 and gs.inventory.count("shells") == 1 and not gs.inventory.has("shells_box"), "a box of shells goes in with them")
	check(gs.add_item("rounds") and gs.ammo == 3 and gs.shells == 7, "rounds and shells are counted apart")
	check(C.load_gun("shells").contains("don't have one") and gs.equipped == "", "shells with no shotgun load nothing")
	check(not C.combine(gs.inventory.find("rounds"), gs.inventory.find("shells")).ok, "rounds and shells don't go together")
	gs.add_item("revolver")
	var out: Dictionary = C.combine(gs.inventory.find("shells"), gs.inventory.find("revolver"))
	check(not out.ok and str(out.text).contains("don't fit"), "shells don't fit the revolver")
	check(gs.add_item("shotgun") and gs.shells == 7 and gs.shotgun_loaded() == 2, "the shotgun comes off the rack loaded: two shells in the barrels, none added to the slot")
	out = C.combine(gs.inventory.find("shells"), gs.inventory.find("shotgun"))
	check(out.ok and gs.equipped == "shotgun" and gs.shells == 7 and str(out.text).contains("already loaded"), "shells with a loaded shotgun ready it and use nothing up (%s)" % out.text)
	check(gs.weapon_label() == "Shotgun: 2 loaded, 7 shells spare", "the weapon readout says what's loaded and what's spare (%s)" % gs.weapon_label())
	gs.set_loaded("shotgun", 1)
	out = C.combine(gs.inventory.find("shotgun"), gs.inventory.find("shells"))
	check(out.ok and gs.shotgun_loaded() == 2 and gs.shells == 6 and str(out.text).contains("one shell"), "one barrel empty: one shell goes in, six stay (%s)" % out.text)
	gs.set_loaded("shotgun", 0)
	gs.shells = 1
	out = C.combine(gs.inventory.find("shells"), gs.inventory.find("shotgun"))
	check(out.ok and gs.shotgun_loaded() == 1 and gs.shells == 0 and not gs.inventory.has("shells"), "the last shell goes in and its slot is gone")
	gs.add_item("shells_box")
	gs.set_loaded("shotgun", 2)
	var slots: int = gs.inventory.size()
	check(gs.add_item("shotgun") and gs.shells == 7 and gs.inventory.size() == slots, "a second shotgun is worth its two shells, not a slot")
	gs.equipped = "revolver"
	check(gs.can_fire() and gs.ammo_of("revolver") == 3 and gs.ammo_of("shotgun") == 7, "each gun fires what's its own")
	gs.remove_item("shells")
	check(gs.shells == 0 and not gs.inventory.has("shells") and gs.ammo == 3, "dropping the shells leaves the rounds")
	check(gs.can_fire("shotgun") and gs.can_fire("revolver"), "no shells carried, but the two in the barrels still fire")
	gs.set_loaded("shotgun", 0)
	check(not gs.can_fire("shotgun") and gs.can_fire("revolver"), "no shells anywhere, no shotgun shot")
	# A night paused before guns held their own (v0.9.30): the shells it had loaded go back in
	gs.add_item("shells_box")   # five
	gs.flags["shotgun_loaded"] = 2
	gs.save_game(Vector3.ZERO, 0.0, 5)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(gs.SAVE_PATH))
	data.erase("inv_format")
	data.flags.erase("revolver_loaded")
	var fw := FileAccess.open(gs.SAVE_PATH, FileAccess.WRITE)
	fw.store_string(JSON.stringify(data))
	fw.close()
	check(gs.load_game() and gs.shotgun_loaded() == 2 and gs.shells == 3, "an older paused night: its two loaded shells stay in the barrels, three in the slot (%d, %d)" % [gs.shotgun_loaded(), gs.shells])

	# 2. The rack, every night, in the Grounds' safe room; shells out there too
	var rooms := {}
	var main: Node
	for seed in [101, 202, 303]:
		gs.reset_all()
		gs.tutorial_seen = true
		main = await night(seed)
		var placed = main.Recorder.placed if "Recorder" in main else root.get_node("Recorder").placed
		var safe: Array = main.random_rooms.keys().filter(func(n) -> bool: return main.random_rooms[n].region == "grounds" and (main.random_rooms[n].tags as Array).has("safe"))
		check(not main.gun_racks.is_empty(), "night %d: the Grounds' safe room has its gun rack" % seed)
		check(safe.has(str(placed.get("shotgun", ""))), "night %d: the shotgun hangs on it, in the %s" % [seed, placed.get("shotgun", "?")])
		var shells_at := str(placed.get("shells", ""))
		check(main.random_rooms.values().any(func(x) -> bool: return x.region == "grounds" and shells_at.begins_with(str(x.id) + "_")), "night %d: shells lie out in the Grounds too (%s)" % [seed, shells_at])
		check(main.interactables.any(func(e) -> bool: return e.get("map", "") == "item" and (e.pos.call() as Vector3).distance_to(main.gun_racks[0].pos) < 0.01), "night %d: and it can be picked up" % seed)
		rooms[seed] = [placed.get("shotgun", ""), shells_at]
		main.queue_free()
		await frames(3)
	gs.reset_all()
	gs.tutorial_seen = true
	main = await night(202)
	var again = root.get_node("Recorder").placed
	check([again.get("shotgun", ""), str(again.get("shells", ""))] == rooms[202], "the same night puts them in the same places")
	main.queue_free()
	await frames(3)

	# 3. How it fights
	gs.reset_all()
	gs.pending = "night"
	gs.tutorial_seen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(30)
	gs.settings.aim_assist = false
	for x in main.residents:
		x.say_line = func(_t, _who = null): pass
	var p = main.player
	var r = main.get_node("Resident_hall")
	var two: Array = main.residents.filter(func(x) -> bool: return x != r and x.is_target() and x.kind in ["member", "worshipper", "nurse", "sleeper"])
	var a = two[0]
	var b = two[1]
	for x in [a, b]:
		x.target = null
		x.bounds = r.bounds
		x.start_hostile()
		x.collision_layer = 1
		x._body.rotation = Vector3.ZERO
		x._body.position = Vector3.ZERO
	r.target = null
	r.global_position = r.global_position + Vector3(0, 0, 40)   # out of the way
	var along: Vector3 = Vector3(1, 0, 0) if a.bounds.size.x > a.bounds.size.z else Vector3(0, 0, 1)
	var side: Vector3 = Vector3(along.z, 0, -along.x)
	var mid: Vector3 = a.bounds.get_center()
	mid.y = p.global_position.y - 0.05
	var stand := func(at: Vector3) -> void:
		p.global_position = at + Vector3(0, 0.05, 0)
	stand.call(mid - along * 2.0)
	a.global_position = mid + along * 0.3 + side * 0.6
	b.global_position = mid + along * 0.3 - side * 0.6
	_face(p, mid + along * 0.3)
	main._update_camera(true)
	await frames(3)
	gs.add_item("shotgun")
	gs.add_item("shells")
	gs.equipped = "shotgun"
	check(gs.shells == 2 and gs.shotgun_loaded() == 2, "two shells loaded, two carried")
	var t0: Node3D = main._weapon_target()
	check(t0 == a or t0 == b, "the mark goes on the nearest one in the spread")
	var hits: Array = main._spread_targets(main.SHOTGUN_REACH, main.SHOTGUN_CONE)
	check(hits.size() == 2, "the spread catches both of them, side by side")
	check(main._aim_target(main.GUN_REACH, main.GUN_CONE) == null or hits.size() > 1, "where the revolver's narrow line would catch one at most")
	a.hp = 20; b.hp = 20
	a.target = p; b.target = p   # they're coming for you: that's when a blast can throw them
	p.attack_cd = 0.0
	main.head_odds = 0.0   # heads stay on here (test_weapon_hits.gd has the head shots)
	main._attack()
	check(a.hp == 20 - main.shotgun_damage(6, 2.3) and b.hp == 20 - main.shotgun_damage(6, 2.3), "one shot hurts them both, hard up close (%d, %d)" % [a.hp, b.hp])
	check(a.state == a.State.STUNNED and b.state == b.State.STUNNED, "and stops them where they stand")
	check(a._timer > 1.0, "for longer than a revolver round does (%.2f s)" % a._timer)
	check(gs.shells == 2 and gs.shotgun_loaded() == 1, "one shell gone, one barrel left")
	var before: float = a.global_position.distance_to(p.global_position)
	await frames(30)
	check(a.global_position.distance_to(p.global_position) > before + 0.5, "the blast throws them back (%.2f m further)" % (a.global_position.distance_to(p.global_position) - before))
	a.target = null; b.target = null
	check(main.shotgun_damage(6, 2.0) > main.shotgun_damage(6, 4.5) and main.shotgun_damage(6, 4.5) > main.shotgun_damage(6, 7.0) and main.shotgun_damage(6, 7.0) > 0, "it hits less hard the further it spreads")
	# The second barrel, then it's broken open
	a.global_position = mid + along * 0.3 + side * 0.6
	_face(p, a.global_position)
	await frames(2)
	p.attack_cd = 0.0
	main._attack()
	check(gs.shells == 0 and gs.shotgun_loaded() == 2 and gs.count_events("reload") == 1, "after the second barrel it's loaded again from what's carried")
	check(p.attack_cd >= main.SHOTGUN_RELOAD, "and that takes a moment you stand there for (%.2f s)" % p.attack_cd)
	check(main._attack_prompt() == "[{fire}] Fire", "then it's ready to fire again")
	# Empty
	gs.shells = 0
	gs.set_loaded("shotgun", 0)
	p.attack_cd = 0.0
	check(main._attack_prompt() == "No shells", "with nothing left, the prompt says so")
	main._attack()
	check(gs.count_events("dry_fire") == 1, "and the trigger clicks on nothing")
	# Shells picked up since it emptied: it loads first
	gs.add_item("shells")
	check(main._attack_prompt() == "[{fire}] Load", "shells picked up after it emptied: the first pull loads")
	p.attack_cd = 0.0
	main._attack()
	check(gs.shotgun_loaded() == 2 and gs.shells == 0 and gs.count_events("reload") == 2, "and fires nothing")
	await frames(120)

	# 4. It can finish a body on the floor
	for x in [a, b]:
		x.target = null
	a.global_position = p.global_position + Vector3(0.9, -0.05, 0)
	a.hp = 1
	a.damage(5, p.global_position)
	await frames(60)
	check(a.is_down(), "down on the floor")
	check(main._resident_prompt(a) == "Finish with the shotgun", "with no oil or axe, the shotgun finishes it")
	main._finish_body(a)
	# (v0.9.40: the barrels go to the head, and the head bursts, so the body is remembered headless)
	check(a.finished_by == "headless" and not a._body.has_head() and gs.shotgun_loaded() == 1 and gs.flags.get("dead_" + a.resident_id, "") == "headless", "for one shell, the head bursts, and it stays down")
	gs.add_item("lamp_oil")
	b.hp = 1
	b.global_position = p.global_position + Vector3(-0.9, -0.05, 0)
	b.damage(5, p.global_position)
	await frames(60)
	p.global_position = b.global_position + Vector3(0.9, 0.05, 0)   # it was thrown to the very edge of reach: step up to it
	await frames(2)
	check(b.is_down() and main._resident_prompt(b) == "Burn the body", "oil still comes first")

	# 5. A paused night keeps the shells and what's loaded
	gs.add_item("shells")
	gs.set_loaded("shotgun", 1)
	gs.save_game(p.global_position, p.rotation.y, p.health)
	gs.shells = 0
	gs.flags = {}
	check(gs.load_game() and gs.shells == 2 and gs.shotgun_loaded() == 1 and gs.inventory.has("shells") and gs.inventory.has("shotgun"), "a paused night keeps the shells, their slot and the loaded barrel")

	# 6. The Debug menu hands it over, loaded
	gs.inventory.clear(); gs.shells = 0; gs.flags = {}; gs.equipped = ""
	main._debug_give_shotgun()
	check(gs.has_item("shotgun") and gs.equipped == "shotgun" and gs.shotgun_loaded() == 2 and gs.shells >= 10, "Debug: Hand me the shotgun puts it in your hands, loaded, with shells")

	gs.reset_all()
	print("\nDONE: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)

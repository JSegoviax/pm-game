extends SceneTree
## Headless test: the endgame. After the true ending: the Penitent, the Mimics, the loose choir
## and the Shepherd on the awake nights, and the Long Night, Unbroken and Hardcore modes.
## Run: godot --headless --path . -s tests/test_endgame.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func secs(t: float) -> void:
	await create_timer(t).timeout
	await process_frame

func start_night(gs) -> Node:
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(20)
	main._tut_step = -1
	paused = false
	for i in 60:
		await secs(0.1)
		if main.hud._choice_active:
			main.hud._picked.emit(0)
			await frames(5)
			break
	return main

func end(main) -> void:
	main.queue_free()
	await frames(5)

func find(main, id: String):
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == id:
			return r
	return null

func of_kind(main, k: String) -> Array:
	return main.residents.filter(func(r) -> bool: return is_instance_valid(r) and r.kind == k)

## Puts the reporter `d` metres from `r`, in front of it (`side` 1) or behind it (-1), in its room.
func stand(main, r, d: float, side: float) -> void:
	var fwd: Vector3 = -r.global_transform.basis.z
	fwd.y = 0.0
	main.player.global_position = r.global_position + fwd.normalized() * d * side
	main.player.velocity = Vector3.ZERO

func _initialize() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	var rec = root.get_node("Recorder")
	for m in ["long_night", "unbroken", "hardcore", "randomizer"]:
		gs.erase_mode(m)
	gs.back_to_story()
	gs.reset_all()

	# ------------------------------------------------ a story night: none of it
	var main = await start_night(gs)
	check(of_kind(main, "penitent").is_empty() and of_kind(main, "mimic").is_empty() and of_kind(main, "shepherd").is_empty(),
		"before the story runs, none of the endgame's Kept are there")
	var ch = find(main, "choir_a")
	check(ch != null and not ch.is_in_group("choir_pack"), "the choir waits for the founder, as before")
	check(main.endgame.typewriter_block() == "", "the typewriter works as it always has")
	await end(main)

	# ------------------------------------------------ the first awake night
	gs.remember("story_printed")
	main = await start_night(gs)
	check(int(gs.meta.endgame_nights) == 1, "the first endgame night is counted")
	var pen = find(main, "penitent")
	check(pen != null, "the Penitent is there on the first awake night")
	if pen == null:
		print("FAILS: %d" % (fails))
		quit(1)
		return
	check(main._bounds["Choir Nave"].has_point(pen.global_position + Vector3(0, 0.5, 0)), "he's in the Choir Nave")
	check(pen.kneeling and pen.state == pen.State.IDLE, "kneeling, with his back to the door")
	check(pen.is_in_group("penitents") and pen.hp == pen.P_HP, "he has his own toughness (%d)" % pen.hp)
	check(find(main, "choir_d") != null and find(main, "choir_e") != null, "two more of the choir in the Nave")
	check(find(main, "choir_a").is_in_group("choir_pack"), "the choir hunts as a pack now")
	var mimics: Array = of_kind(main, "mimic")
	check(mimics.size() == 4, "two rooms of bodies, each with a Mimic and a real body (%d)" % mimics.size())
	check(mimics.filter(func(m) -> bool: return m.real).size() == 2, "two of them are Mimics")
	check(of_kind(main, "shepherd").is_empty(), "no Shepherd on a night the Penitent walks")

	# The kneeling Penitent stands when you come close
	var p = main.player
	stand(main, pen, 6.0, -1.0)
	await secs(0.3)
	check(pen.kneeling, "he keeps kneeling while you're across the room")
	stand(main, pen, 3.5, -1.0)
	await secs(0.3)
	check(not pen.kneeling and pen.is_hostile(), "he stands when you come close (%s)" % pen.state_name())

	# The clock face turns blows aside; the back doesn't
	var hp0: int = pen.hp
	stand(main, pen, 2.0, 1.0)
	var down: bool = main._strike(pen, 3, "fire_axe")
	check(not down and pen.hp == hp0 and pen.last_hit == "deflect", "a blow on the clock face does nothing")
	check(pen.hit_line().contains("behind"), "and the game says to get behind him")
	stand(main, pen, 2.0, -1.0)
	main._strike(pen, 3, "fire_axe")
	check(pen.hp == hp0 - 4 and pen.last_hit == "back", "a blow to the back lands harder (%d -> %d)" % [hp0, pen.hp])
	check(pen.marks == 1, "and leaves a mark of penance")
	var s1: float = pen._speed()
	main._strike(pen, 1, "pipe")
	check(pen._speed() > s1, "every mark makes him faster")
	pen.stagger(p.global_position)
	check(pen.state != pen.State.STUNNED, "a shove doesn't move him")

	# The slam: two hits in front, then he's stuck
	pen.hp = 50
	pen.marks = 0
	p.health = p.MAX_HEALTH
	p._stagger = 0.0
	pen.state = pen.State.STALKING
	stand(main, pen, 1.5, 1.0)
	var slammed := false
	var stuck := false
	# This checks the slam itself, not the grace moment a line or a freeze just before would give
	# (main.gd text_grace); without this the choir closes in during the grace and lands first
	p.frozen = false
	gs.attack_hold = 0.0
	for i in 40:
		await secs(0.05)
		stand(main, pen, 1.5, 1.0)
		if p.health <= p.MAX_HEALTH - 2:
			slammed = true
		if pen.state == pen.State.RECOVER and pen._move == "slam":
			stuck = true
			break
	check(slammed, "the slam takes two (%d left)" % p.health)
	check(stuck, "then the pendulum sticks and he has to pull it free")

	# Linger behind him and he sweeps
	p.health = p.MAX_HEALTH
	p._stagger = 0.0
	pen.state = pen.State.STALKING
	pen._behind_t = 0.0
	var swept := false
	for i in 80:
		await secs(0.05)
		stand(main, pen, 1.4, -1.0)
		if pen.state == pen.State.WINDUP and pen._move == "sweep":
			swept = true
			break
	check(swept, "linger behind him and he swings the pendulum around")

	# The Clock Hand cracks the face
	pen.state = pen.State.STALKING
	stand(main, pen, 2.0, 1.0)
	var hp1: int = pen.hp
	main._strike(pen, 4, "clock_hand")
	check(pen.cracked and pen.hp == hp1 - 4, "the Clock Hand cracks the clock face, and hurts him")

	# The chain covers your steps from the blind Kept
	var lis = find(main, "listener_a")
	if lis:
		var b = pen.bounds
		pen.bounds = lis.bounds
		p.velocity = Vector3(1.4, 0, 0)
		p.running = false
		check(lis._loudness() == 0.0, "with him dragging his chain nearby, the blind Kept can't hear you walk")
		pen.bounds = b
		check(lis._loudness() > 0.0, "without him, they can")
		p.velocity = Vector3.ZERO

	# Put him down and finish him: he leaves the Clock Hand and his confession
	gs.add_item("lamp_oil")
	pen.hp = 1
	stand(main, pen, 2.0, -1.0)
	check(main._strike(pen, 3, "fire_axe"), "he goes down")
	main._finish_body(pen)
	check(pen.is_dead(), "and burns")
	await secs(4.0)
	check(gs.has_item("clock_hand") and gs.has_item("bellringer_note"), "he leaves the Clock Hand and his confession")
	check(int(gs.meta.penitents_put_down) == 1, "the compound remembers he was put down")
	check(str(gs.ITEMS.bellringer_note.secret).contains("eight minutes to midnight"), "the confession tells his story")

	# A Mimic gets up behind you; a real body doesn't
	var mim = mimics.filter(func(m) -> bool: return m.real)[0]
	var body = mimics.filter(func(m) -> bool: return not m.real)[0]
	check(mim.feigning and not mim.is_target(), "a Mimic lies still, and can't be told from a body at a glance")
	check(main._resident_prompt(mim) == "" or main._resident_prompt(mim) != "Talk", "it has no conversation")
	var into: Vector3 = mim.bounds.get_center() - mim.global_position   # beside it, on the room's side: a body by a wall has none on the other
	into.y = 0.0
	p.global_position = mim.global_position + (into.normalized() if into.length() > 0.1 else Vector3(1, 0, 0)) * 1.13
	gs.remove_item("lamp_oil")
	gs.remove_item("fire_axe")
	check(main._resident_prompt(mim) == "Stomp the body", "close up you can stomp it (%s)" % main._resident_prompt(mim))
	for i in 60:   # in steps of the game, not seconds: a busy machine runs few of them in 0.2 s
		if main.hud._message.text.contains("breath"): break
		await physics_frame
	check(main.hud._message.text.contains("breath"), "and you hear it hold its breath (%s / %s)" % [main.hud._message.text, mim.state])
	var away: Vector3 = mim.bounds.get_center() - mim.global_position   # into the room, not into a wall
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
	for i in 20:
		p.global_position = mim.global_position + Vector3(away.x, 0, away.z) * (1.0 + i * 0.15)
		await secs(0.05)
		if not mim.feigning:
			break
	check(not mim.feigning, "walk past and it gets up behind you (%s in %s)" % [mim.global_position, mim.bounds])
	p.global_position = body.global_position + Vector3(0.6, 0, 0.6)
	main._resident_action(body)
	check(body.feigning and main.hud._message.text.contains("just a body"), "stomp a real body and nothing happens")
	gs.add_item("lamp_oil")
	main._resident_action(body)
	check(body.is_dead() and not gs.has_item("lamp_oil"), "burn it and the oil is gone for nothing")

	# The pack goes quiet before it charges
	var pack: Array = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and r.is_in_group("choir_pack") and r.bounds == main._bounds["Choir Nave"])
	check(pack.size() >= 4, "the Nave's choir is a pack of %d" % pack.size())
	for r in pack:
		r.start_hostile()
		r._cd = 0.0
	p.global_position = pack[0].global_position + Vector3(0, 0, 5.0)
	if not main._bounds["Choir Nave"].has_point(p.global_position + Vector3(0, 0.5, 0)):
		p.global_position = pack[0].global_position + Vector3(0, 0, -5.0)
	var hushed := false
	for i in 30:
		await secs(0.05)
		if pack.any(func(r) -> bool: return r.hushed()):
			hushed = true
			break
	check(hushed, "the humming stops before the pack charges")
	check(pack.filter(func(r) -> bool: return r.hushed()).size() >= 2, "they go quiet together")
	for r in pack:
		r.start_dead("burned")
	p.global_position = main.FOYER + Vector3(0, 0.05, 2)
	await end(main)

	# ------------------------------------------------ a later night: the Shepherd
	main = await start_night(gs)
	check(int(gs.meta.endgame_nights) == 2, "a later endgame night")
	var lab = find(main, "lab_choir_0")
	check(lab != null and main._bounds["Lab Corridor"].has_point(lab.global_position + Vector3(0, 0.5, 0)), "from the second night, a pack hunts the lab too")
	check(main.interactables.any(func(it) -> bool: return it.get("map", "") == "item" and main._room_at(it.pos.call()) == "Choir Nave" and it.pos.call().distance_to(main.CHOIR) < 7.0), "the Clock Hand is left where he knelt")
	var sh = find(main, "shepherd")
	check(sh == null or find(main, "penitent") == null, "the Shepherd walks only on nights without the Penitent")
	if sh == null:
		var old = find(main, "penitent")
		if old:
			old.start_dead("burned")
		main.endgame.spawn_shepherd()
		sh = find(main, "shepherd")
	check(sh != null and main._bounds["Trial Ward"].has_point(sh.global_position + Vector3(0, 0.5, 0)), "she works the lab, in the Trial Ward")
	var flock = find(main, "subject_a")
	if flock and not flock.is_dead() and sh:
		main.player.global_position = main.FOYER + Vector3(0, 0.05, 2)
		flock.start_hostile()
		flock.global_position = sh.global_position + Vector3(1.0, 0, 0)
		# Some nights she already stands close enough to light it: measure it as it was before
		var f0: float = float(flock.get_meta("lit")[0]) if flock.has_meta("lit") else flock.fury
		# Her lantern looks every quarter second of physics time; a heavy frame can run behind the clock
		for i in 60:
			await physics_frame
			if flock.has_meta("lit"):
				break
		check(flock.has_meta("lit") and is_equal_approx(flock.fury, f0 * sh.LIT_FURY), "the Kept in her lantern light are quicker")
		sh.start_hostile()
		sh.hp = 1
		sh.damage(3, sh.global_position + Vector3(0, 0, 1))
		await frames(2)
		check(is_equal_approx(flock.fury, f0) and not flock.has_meta("lit"), "put her down and the light goes out")
		check(flock.state == flock.State.STUNNED, "and her flock is lost for a moment")
	await end(main)

	# ------------------------------------------------ Hardcore
	var story_reporters := int(gs.meta.reporter)
	gs.begin_mode("hardcore")
	check(gs.profile == "hardcore" and int(gs.meta.reporter) == 0, "Hardcore has a compound of its own")
	main = await start_night(gs)
	check(not main.awake(), "Hardcore is the story again, not the awake compound")
	var hall = find(main, "hall")
	check(hall != null and hall.hp == main.HARDCORE_HP and hall.fury == 1.0, "the Kept are tougher, and still talk first")
	var ribbons: Array = rec.placed.keys().filter(func(k) -> bool: return str(k).begins_with("ink_ribbon"))
	check(ribbons.size() >= 4 and ribbons.all(func(k) -> bool: return rec.placed[k] in main.SAFE_ROOMS), "ink ribbons by the typewriters (%d)" % ribbons.size())
	check(main.endgame.typewriter_block().contains("ink ribbon"), "no ribbon, no typewriter")
	gs.add_item("ink_ribbon")
	check(gs.ribbons == 1 and not gs.inventory.has("ink_ribbon"), "ribbons go in a stack of their own, not a slot")
	check(main.endgame.typewriter_block() == "" and main.endgame.typewriter_note().contains("Ink ribbons: 1"), "with one, it works")
	main.endgame.typewriter_used()
	check(gs.ribbons == 0, "and each use takes one")
	gs.ribbons = 2
	gs.save_game(main.player.global_position, 0.0, 5)
	check(gs.save_mode() == "hardcore", "the paused night knows it's Hardcore")
	await end(main)
	gs.back_to_story()
	check(gs.profile == "main" and int(gs.meta.reporter) == story_reporters, "the story's reporters are untouched")
	check(gs.load_game() and gs.mode == "hardcore" and gs.ribbons == 2, "continuing picks Hardcore back up, ribbons and all")
	check(gs.has_save(), "a Hardcore pause stays until you die, as in the story")
	gs.clear_save()

	# ------------------------------------------------ the Long Night
	gs.back_to_story()
	gs.begin_mode("long_night")
	main = await start_night(gs)
	check(main.awake() and gs.world("door_records_open") == gs.story_meta().world.get("door_records_open", false), "the awake compound, with the doors the story opened")
	check(main.endgame.typewriter_block().contains("dawn"), "no evidence to send tonight")
	check(find(main, "penitent") == null, "the Penitent waits for Matins")
	check(main._night_intro_text().contains("Long Night"), "the night says what it is")
	check(of_kind(main, "tireless").size() > 0, "the Tireless are out from Vespers")
	check(main.keeper != null and main.keeper.held, "the Keeper waits for Compline")
	main.player.global_position = main.FOYER + Vector3(0, 0.05, 2)
	main._room = "Foyer"
	gs.night_time = 250.0
	for i in 3: await physics_frame   # the bell is rung on a physics step; a busy machine can draw several frames between two
	await frames(3)
	check(gs.flags.get("hour_compline", false), "the bell rings Compline")
	check(find(main, "mimic_10") != null, "Compline lays out the dead")
	check(not main.keeper.held and main.keeper.where != main.keeper.Where.DORMANT, "Compline sends the Keeper")
	gs.night_time = 490.0
	for i in 3: await physics_frame   # the bell is rung on a physics step; a busy machine can draw several frames between two
	await frames(3)
	check(find(main, "penitent") != null, "Matins brings the Penitent")
	gs.night_time = 730.0
	for i in 3: await physics_frame   # the bell is rung on a physics step; a busy machine can draw several frames between two
	await frames(3)
	check(find(main, "lab_choir_0") != null, "Lauds brings the pack to the lab")
	check(main.endgame.hour_name() == "Lauds", "the hour is kept")
	gs.save_game(main.player.global_position, 0.0, 5)
	check(gs.load_game(), "a suspended Long Night picks up")
	check(not gs.has_save(), "once: it's gone as soon as you continue it")
	await end(main)

	# ------------------------------------------------ Unbroken
	gs.back_to_story()
	gs.begin_mode("unbroken")
	main = await start_night(gs)
	check(int(gs.meta.reporter) == 1 and not main.awake(), "Unbroken starts from nothing, with one reporter")
	check(find(main, "founder") != null, "the whole story is there to do")
	var k = main.keeper
	check(k != null and k.never_kneels, "Unbroken's Keeper never kneels")
	k.provoked = true
	k.where = k.Where.HERE
	k.state = k.State.STALKING
	var dropped: bool = k.damage(999, k.global_position + Vector3(0, 0, 2))
	check(not dropped and k.state != k.State.DOWN and k.hp == k.max_hp(), "a blow that would drop him only staggers him")
	await end(main)
	gs.erase_mode("unbroken")
	check(not FileAccess.file_exists("user://meta_unbroken.json"), "a lost Unbroken run is erased")

	# ------------------------------------------------ the Randomizer
	gs.back_to_story()
	gs.begin_mode("randomizer")
	main = await start_night(gs)
	check(gs.profile == "randomizer" and not main.awake(), "the Randomizer is the story, in a compound of its own")
	var eg2 = main.endgame
	var spot_needs := func(id: String) -> Array:
		var mid = rec.placed.get(id, "")
		for m in main.markers:
			if m.id == mid:
				return m.needs
		return ["missing"]
	var ok_nights := 0
	var moved := {}
	for n in 25:
		gs.night_seed = 1000 + n * 7919
		gs._streams.clear()
		for id in eg2.RANDOM_KEYS:
			rec.placed.erase(id)
		eg2.shuffled_pickups()
		# Walk the compound from the front door: a key counts once every lock before its spot is open
		var opened := ["door_infirmary_open", "lab", "gate_open"]
		var left: Array = eg2.RANDOM_KEYS.keys()
		var progress := true
		while progress and not left.is_empty():
			progress = false
			for id in left.duplicate():
				if (spot_needs.call(id) as Array).all(func(x) -> bool: return opened.has(x)):
					opened.append(eg2.RANDOM_KEYS[id])
					left.erase(id)
					progress = true
		if left.is_empty():
			ok_nights += 1
		moved[str(rec.placed.get("key_crypt", ""))] = true
	check(ok_nights == 25, "every key can be reached before its door, on every night (%d of 25)" % ok_nights)
	check(moved.size() > 3, "and the keys really move (the crypt key turned up in %d places)" % moved.size())
	await end(main)
	gs.erase_mode("randomizer")

	# ------------------------------------------------ records and the title
	gs.back_to_story()
	gs.story_record("long_night_won", true)
	check(gs.story_meta().get("long_night_won", false), "the modes keep their records in the story's memory")
	var eg = load("res://scripts/endgame.gd").new()
	check(eg._record_line(gs.story_meta(), "long_night").contains("dawn"), "and the Endgame menu shows them")
	eg.free()

	for m in ["long_night", "unbroken", "hardcore", "randomizer"]:
		gs.erase_mode(m)
	gs.back_to_story()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

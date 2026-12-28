extends SceneTree
## Headless test: what the compound turned over gives you for the last fight (scripts/overturned.gd).
## The Observer looks and talks differently in there and gives away the bandana: no gun runs dry, it
## hits Father Ashgrove three times as hard, and the Keeper can be finished on his knee and stays
## dead on every later night in there. He leaves his plate, which halves every blow. In the story
## none of it is so.
## Run: godot --headless --path . -s tests/test_inverted_gifts.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func secs(t: float) -> void:
	await create_timer(t).timeout
	await process_frame

func start_night(gs, how := "night") -> Node:
	gs.pending = how
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started and not main.overturned.turning: break
		await process_frame
	await frames(10)
	main._tut_step = -1
	paused = false
	for i in 30:
		await secs(0.1)
		if main.hud._choice_active:
			main.hud._picked.emit(0)
			await frames(5)
			break
	return main

func end(main) -> void:
	main.queue_free()
	paused = false
	await frames(5)

func who(main, kind: String) -> Node:
	for r in main.residents:
		if is_instance_valid(r) and r.kind == kind: return r
	return null

## Talks to the Observer, reading every line, and takes (0) or leaves (1) what he holds out.
func talk(main, r, pick := 0) -> Array:
	var said := []
	main._resident_action(r)
	for i in 1500:
		await process_frame
		if main.hud._choice_active:
			main.hud._picked.emit(pick)
			await frames(3)
		elif main.hud.get("_saying"):
			pass
		if not main.overturned._talking: break
		Input.action_press("interact")
		await process_frame
		Input.action_release("interact")
	return said

func gone(main, keep) -> void:
	for r in main.residents:
		if is_instance_valid(r) and r != keep:
			r.target = null
			if r.global_position.distance_to(main.player.global_position) < 14.0:
				r.global_position += Vector3(0, -40, 0)

func _initialize() -> void:
	await process_frame
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	var KEEPER = load("res://scripts/keeper.gd")
	gs.erase_mode("overturned"); gs.back_to_story(); gs.reset_all()
	gs.meta.tutorial_done = true

	print("-- in the story nothing changes")
	gs.new_night()
	gs.add_item("bandana")
	check(gs.worn("bandana") and gs.inventory.is_empty(), "the bandana is worn: no slot")
	var k0 = KEEPER.new()
	check(not k0.can_finish() and not KEEPER.slain(), "in the story the Keeper can't be finished, whatever is worn")
	k0.free()

	print("-- the plate halves every blow")
	gs.new_night()
	check(gs.through_armor(2) == 2 and gs.through_armor(1) == 1, "without it a blow is a blow")
	gs.add_item("keepers_plate")
	check(gs.through_armor(2) == 1 and gs.through_armor(4) == 2, "with it, half")
	check(gs.through_armor(1) + gs.through_armor(1) == 1, "and two small blows take one piece between them")
	check(gs.through_armor(3) + gs.through_armor(3) == 3, "odd ones too")
	check(gs.fits("keepers_plate") and gs.fits("bandana"), "there's always room for what's worn")
	check(gs.carried_names().has("The Keeper's Plate"), "the post-mortem lists it")
	gs.new_night()
	check(not gs.worn("keepers_plate"), "a new reporter starts without it")

	print("-- the Observer")
	gs.begin_mode("overturned")
	gs.force_seed = 20261211
	var main = await start_night(gs)
	var ob = who(main, "observer")
	check(ob != null and ob._body.kind == "observer_bandana", "he's turned over, with the bandana on")
	check(not ob.is_target(), "and can't be struck down before he gives it to you")
	main.player.global_position = ob.global_position + Vector3(0, 0, 1.2)
	main._room = "Monitor Room"
	gone(main, ob)
	await frames(3)
	var layers: int = ob._body.get_node("Mesh").layers
	await talk(main, ob, 1)
	check(not gs.worn("bandana") and ob._body.kind == "observer_bandana", "left with him, he keeps it on and will offer it again")
	gs.inventory.assign(["dracula_sword"])
	await talk(main, ob)
	check(gs.worn("bandana"), "taken, it's on the reporter")
	check(ob._body.kind == "observer_inverted" and ob._body.get_node("Mesh").layers == layers, "and off him, drawn by the same cameras")
	check(main.player._body.look.get("bandana", false), "it shows on the reporter")
	# talk() presses until he's done, so its last press can be the start of another talk: read that out
	# too, or its line holds the game (paused) all through what comes next
	await frames(10)
	for i in 600:
		if not main.overturned._talking and not main._busy: break
		Input.action_press("interact")
		await process_frame
		Input.action_release("interact")
		await process_frame
	await secs(4.6)
	check(gs.has_item("revolver"), "with no gun, he hands over a revolver")
	gs.equipped = "revolver"
	check(gs.loaded("revolver") == 6 and gs.can_fire(), "it's loaded")
	for i in 20: gs.spend_ammo("revolver")
	check(gs.loaded("revolver") == 6 and gs.ammo == 0, "and twenty shots later it still is")
	check(gs.weapon_label() == "Revolver: never runs dry", "the label says so (%s)" % gs.weapon_label())
	check(main.menus._status().contains("Wearing: Unspent Bandana."), "the pause menu says what's worn")

	print("-- the Keeper")
	gs.equipped = "dracula_sword"
	var k = main.keeper
	var spot: Vector3 = main.WELCOME + Vector3(0, 0.05, 0.6)
	main.player.global_position = spot + Vector3(0, 0, 1.6)
	main.player.face_point(spot)
	main._room = "Welcome Hall"
	k._track_room = "Welcome Hall"
	gone(main, k)
	k.release_now(100.0)
	k._appear("Welcome Hall", spot, 0.0)
	k.where = k.Where.HERE
	await frames(4)
	main._sword_cut(k)
	await secs(0.3)
	check(k.is_down() and not k.is_dead(), "one cut puts him on his knee, and only that")
	await secs(1.2)
	check(not k.is_dead(), "he isn't finished by the same cut")
	check(main._resident_prompt(k) == "Finish with the sword", "he can be finished there (%s)" % main._resident_prompt(k))
	main._finish_body(k)
	await secs(0.2)
	check(k.is_dead() and gs.world("keeper_slain"), "and he's dead")
	# His last two seconds stop while a line holds the game, so wait for the plate and not the clock
	var lies := []
	for i in 40:
		lies = main.interactables.filter(func(e) -> bool: return e.get("item", "") == "keepers_plate")
		if not lies.is_empty():
			break
		await secs(0.25)
	check(lies.size() == 1, "his plate is on the floor")
	check(k.visible and k.where == k.Where.HERE and k._body._posed, "and he lies there, still")
	k.release_now(1.0)
	await secs(1.5)
	check(k.is_dead() and k.where == k.Where.HERE, "nothing brings him back")
	check(k.pressure() == 0.0, "and the music lets go")

	print("-- a paused night keeps all of it")
	var fell: Vector3 = k.global_position
	gs.save_game(main.player.global_position, 0.0, 5)
	await end(main)
	gs.load_meta()
	main = await start_night(gs, "continue")
	k = main.keeper
	check(gs.worn("bandana") and main.player._body.look.get("bandana", false), "the bandana is still on")
	check(k.is_dead() and k.visible and k.global_position.distance_to(fell) < 0.3, "he lies where he fell")
	lies = main.interactables.filter(func(e) -> bool: return e.get("item", "") == "keepers_plate")
	check(lies.size() == 1, "the plate is still there")
	if lies.size() == 1:
		main.player.global_position = (lies[0].pos.call() as Vector3) + Vector3(0, 0.05, 0.6)
		lies[0].action.call()
		for i in 300:
			await process_frame
			if main.hud._choice_active:
				main.hud._picked.emit(0)
				break
		await secs(0.3)
	check(gs.worn("keepers_plate") and main.player._body.look.get("plate", false), "picked up, it's on the reporter and shows")
	var before: int = main.player.health
	main.player._mercy = 0.0
	main.player._stagger = 0.0
	main.player.take_hit(main.player.global_position + Vector3(0, 0, 1), 2)
	check(main.player.health == before - 1, "a blow of two takes one")

	print("-- Father Ashgrove")
	var f = who(main, "founder")
	main.overturned._wake_founder(f, true)
	gone(main, f)
	main.player.global_position = f.global_position + Vector3(0, 0, 1.6)
	main._room = "Ashgrove's Sanctum"
	f.start_hostile()
	await frames(3)
	check(f.hp == main.overturned.BOSS_HP, "he has %d in him" % main.overturned.BOSS_HP)
	gs.flags["worn_bandana"] = false
	main._sword_cut(f)
	var one: int = main.overturned.BOSS_HP - f.hp
	main._sword_cut(f)
	var two: int = main.overturned.BOSS_HP - f.hp
	check(one == 10 and two == 20 and not f.is_down(), "a cut takes a quarter of him, reeling or not (%d, %d)" % [one, two])
	f.hp = main.overturned.BOSS_HP
	gs.flags["worn_bandana"] = true
	main._sword_cut(f)
	check(not f.is_down() and f.hp == 10, "with the bandana, three quarters")
	f.hp = 400
	f.state = f.State.STALKING
	main._strike(f, 3, "revolver")
	check(f.hp == 391, "and a round does nine, not three (%d)" % f.hp)
	var m = who(main, "member")
	check(main.overturned.blow_on(m, 3) == 3, "everyone else is hit as before")
	f.hp = 5
	main._sword_cut(f)
	check(f.is_down(), "the last cut puts him down")
	await end(main)

	print("-- the next reporter in there")
	gs.clear_save()
	gs.meta.ending = ""
	gs.end_night("caught in the Foyer")
	gs.meta.reporter += 1
	main = await start_night(gs)
	check(not gs.worn("bandana") and not gs.worn("keepers_plate"), "starts with neither")
	k = main.keeper
	k.release_now(0.1)
	await secs(0.6)
	check(k.where == k.Where.DORMANT and not k.visible, "the Keeper is still dead: he never comes")
	ob = who(main, "observer")
	main.player.global_position = ob.global_position + Vector3(0, 0, 1.2)
	main._room = "Monitor Room"
	gone(main, ob)
	await talk(main, ob)
	check(gs.worn("bandana"), "the Observer has the bandana again")
	await talk(main, ob)
	check(gs.worn("keepers_plate"), "and hands over the plate nobody took")
	await end(main)

	print("-- back in the story")
	gs.erase_mode("overturned")
	gs.back_to_story()
	check(not KEEPER.slain(), "he's alive in the story")
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

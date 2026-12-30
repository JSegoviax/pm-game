extends SceneTree
## Headless test: the debug menu's switches for the Inverted Compound (scripts/debug_tools.gd):
## nothing can hurt you, any of the Kept in front of you, the sword's next kills, the bandana and the
## plate on and off, and straight to the Observer or the last fight, from in there or from the story.
## Run: godot --headless --path . -s tests/test_debug_inverted.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func secs(t: float) -> void:
	await create_timer(t).timeout
	await process_frame

func night() -> Node:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	return await ready_(main)

func ready_(main) -> Node:
	for i in 1500:
		if main._started and not main.overturned.turning: break
		await process_frame
	main._tut_step = -1
	await frames(10)
	for i in 20:
		await secs(0.1)
		if main.hud._choice_active:
			main.hud._picked.emit(0)
			break
	paused = false
	return main

func pick(main, name_: String) -> void:
	for i in 60:
		if main.hud._choice_active: break
		await process_frame
	await frames(3)
	var at := -1
	for i in main.hud._options.size():
		if str(main.hud._options[i]).begins_with(name_): at = i
	if at < 0:
		check(false, "'%s' is on the menu (%s)" % [name_, main.hud._options])
	main.hud._picked.emit(at)
	await frames(4)

func _initialize() -> void:
	await process_frame
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.erase_mode("overturned"); gs.back_to_story(); gs.reset_all()
	gs.meta.tutorial_done = true
	gs.force_seed = 20261211
	gs.pending = "night"
	var main = await night()

	print("-- can't be hurt")
	main._debug_menu()
	await pick(main, "Can't be hurt: OFF")
	await pick(main, "Close")
	var hp: int = main.player.health
	main.player.take_hit(main.player.global_position + Vector3(0, 0, 1), 3)
	check(gs.debug.no_hurt and main.player.health == hp, "a blow does nothing")
	gs.debug.no_hurt = false
	main.player.take_hit(main.player.global_position + Vector3(0, 0, 1), 1)
	check(main.player.health == hp - 1, "off again, it does")
	gs.debug.no_hurt = true

	print("-- an enemy in front of me")
	main.player.global_position = main.WELCOME + Vector3(0, 0.05, 3.0)
	main.player.face(0.0)
	main._room = "Welcome Hall"
	for r in main.residents:
		if r != main.keeper: r.global_position += Vector3(0, -40, 0)
	await secs(0.4)
	for e in main.debug_tools.ENEMIES:
		var r = main.debug_tools.put_enemy(e[1])
		await secs(0.35)
		var to: Vector3 = r.global_position - main.player.global_position
		check(r.is_hostile() and r.visible and to.length() < 4.5 and (e[1].kind != "keeper" or r.where == r.Where.HERE), "%s: there, and after you (%.1f m)" % [e[0], to.length()])
		if r == main.keeper:
			r._park()
		else:
			r.global_position += Vector3(0, -40, 0)
			r.target = null
	main._debug_menu()
	await pick(main, "Put an enemy in front of me")
	await pick(main, "A nurse")
	check(not paused and not main._busy and main.residents[-1].kind == "nurse", "from the menu, and the game is running again")
	main.residents[-1].global_position += Vector3(0, -40, 0)

	print("-- the Inverted Compound's list")
	main._debug_menu()
	await pick(main, "The Inverted Compound")
	await pick(main, "The sword's next kills: Left to chance")
	await pick(main, "The head bursts")
	check(gs.debug.sword_cut == "burst", "the sword's next kills are picked")
	await pick(main, "Bandana: OFF")
	await pick(main, "The Keeper's Plate: OFF")
	check(gs.worn("bandana") and gs.worn("keepers_plate") and main.player._body.look.get("plate", false), "the bandana and the plate go on")
	await pick(main, "Bandana: ON")
	check(not gs.worn("bandana"), "and come off")
	await pick(main, "Hand me Dracula's Sword")
	check(gs.equipped == "dracula_sword", "the sword is in hand")
	await pick(main, "Go to the last fight")
	for i in 900:
		await process_frame
		if gs.mode == "overturned" and current_scene != null and current_scene != main: break
	check(gs.mode == "overturned", "from the story it turns the compound over first")
	main = await ready_(current_scene)
	for i in 600:
		await process_frame
		if main._room == "Ashgrove's Sanctum" and not main._busy: break
	check(main._room == "Ashgrove's Sanctum", "and takes you to the Sanctum")
	var f = main.residents.filter(func(r) -> bool: return r.kind == "founder")[0]
	check(f.takeable and f.hp == main.overturned.BOSS_HP and main.overturned.left() == 0, "Father Ashgrove is up, and it's only him")
	await secs(1.0)
	check(f.is_hostile() or f.wants_you(), "and he's after you")
	main.debug_tools.go("observer")
	for i in 600:
		await process_frame
		if main._room == "Monitor Room" and not main._busy: break
	check(main._room == "Monitor Room", "from in there it goes straight to the Observer")
	gs.remember("keeper_slain")
	gs.flags["dead_keeper"] = "sword"
	var k = main.debug_tools.put_enemy({"kind": "keeper"})
	await secs(0.4)
	check(not k.slain() and not k.is_dead() and k.where == k.Where.HERE, "a dead Keeper gets up again when he's asked for (slain %s, dead %s, where %s, in %s with you in %s)" % [k.slain(), k.is_dead(), k.Where.keys()[k.where], k.room, main._room])
	gs.debug.no_hurt = false
	gs.debug.sword_cut = ""
	main.queue_free()
	await frames(5)
	gs.erase_mode("overturned"); gs.back_to_story(); gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

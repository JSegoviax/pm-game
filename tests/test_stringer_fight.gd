extends SceneTree
## Headless test: Bath No. 3 and the Stringer (scripts/bath_hall.gd, scripts/stringer_boss.gd). The
## fight is won twice with the game's own buttons, once with a revolver and once with nothing but the
## two switches; what each of his three attacks can and can't reach; and that the Trial Keycard can be
## had in every compound, in every mode, on every reporter's night and after every kind of save.
## Run: godot --headless --path . -s tests/test_stringer_fight.gd [-- part ...]
const FIGHTER := preload("res://tests/stringer_fighter.gd")
var fails := 0
var gs


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1


func frames(n: int) -> void:
	for i in n: await physics_frame


func until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if done.call(): return true
		await physics_frame
	return done.call()


func _initialize() -> void:
	gs = root.get_node("GameState")
	await process_frame
	gs.settings.direct_keys = false
	gs.settings.direct_move = false
	var asked := OS.get_cmdline_user_args()
	for part in ["guns", "switches", "blows", "doors", "card", "saves", "dies", "debug", "flashgun", "modern", "blink", "tough"]:
		if asked.is_empty() or part in asked:
			print("-- " + part)
			await call(part)
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


## A night, with `world` already remembered by the compound.
func night(reporter := 1, world := {}, mode := "", seed_ := 7100) -> Node:
	paused = false
	gs.back_to_story()
	gs.reset_all()
	if mode != "":
		gs.begin_mode(mode)
	gs.meta.reporter = reporter - 1
	gs.meta.tutorial_done = true
	for w in world:
		gs.meta.world[w] = world[w]
	gs.save_meta()
	gs.tutorial_seen = true
	gs.force_seed = seed_
	return await start("night")


func start(how: String) -> Node:
	gs.pending = how
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await until(func() -> bool: return main._started, 60.0)
	main.story.events = []
	main.eggs.stringer.skip()
	main._tut_step = -1
	return main


func gone(main: Node) -> void:
	paused = false
	main.queue_free()
	await process_frame
	await process_frame


## The first reporter's night with him just carried down, and the reporter in the room with him.
func shut_in(main: Node) -> void:
	main.bath.he_is_below()
	main._use_door(main.bath.door)
	await until(func() -> bool: return main.bath.boss != null and main.bath.boss.is_target() and not main.player.frozen, 30.0)


func win(guns: bool) -> void:
	var main = await night()
	var h = main.bath
	check(h.here() and h.room != null and h.boss == null, "the room is there from the start of the first night, with nobody in it")
	if guns:
		gs.add_item("revolver")
		gs.add_item("rounds_box")
		gs.load_from_bag("revolver")
		gs.equipped = "revolver"
	h.he_is_below()
	main._use_door(h.door)
	await until(func() -> bool: return main._room == h.NAME and h.boss != null, 20.0)
	check(h._way_out.get("shut", "") == "bath" and main.player.frozen and h._him == null, "the door is shut behind the reporter and the man goes under")
	await until(func() -> bool: return h.boss.is_target() and not main.player.frozen, 15.0)
	check(h.boss.hp == h.boss.HP and absf(h.boss.global_position.y) < 0.1 and h.BATH.has_point(h._flat(h.boss.global_position)), "he's on his feet in the bath, and the reporter can move")
	main._use_door(h._way_out)
	check(main._room == h.NAME and main.hud._message.text == main.story.line("stringer.bath.shut"), "the way out won't open")
	await frames(3)
	check(gs.chase >= 1.0, "it's as bad as it gets, and the music knows it")
	gs.flags["keeper_lab_t"] = 9999.0   # the Keeper is due, and waits his turn
	gs.remember("been_below")
	var keeper: Node = main.keeper
	keeper.held = false
	var stages := {}
	var f = FIGHTER.new(main, guns)
	root.add_child(f)
	var from: float = gs.night_time
	await until(func() -> bool:
		if h.boss != null and is_instance_valid(h.boss):
			stages[h.boss.stage] = true
		return gs.world(h.BEATEN) or main._dead, 240.0)
	var took: float = gs.night_time - from
	check(gs.world(h.BEATEN) and not main._dead, "%s: beaten in %.0f s with %d of 5 health left (%d switches, %d rounds)" % ["with a revolver" if guns else "with only the switches", took, main.player.health, f.thrown, f.shots])
	check((f.shots > 0) == guns and f.thrown > 0 and took > 35.0 and took < 90.0, "the way it was meant to be")
	check(stages.has(0) and stages.has(1), "he kept to the bath for half of it, and then he climbed out")
	f.queue_free()
	await until(func() -> bool: return not h._way_out.has("shut"), 20.0)
	check(h.boss == null and not main.residents.any(func(r) -> bool: return not is_instance_valid(r) or r.kind == "stringer") and not main.hostile_here(), "he's gone, and nobody is left of him")
	check(not main.player.frozen and not main._busy, "and the reporter can walk")
	check(keeper.hunt < 0, "the Keeper hasn't come into it")
	await until(func() -> bool: return keeper.hunt >= 0, 35.0)
	check(keeper.hunt >= 0, "and comes for them once it's over")
	keeper.held = true
	check(keeper._safe("Monitor Room") and not keeper._safe("Lab Corridor"), "but never into the Monitor Room, as the Observer says")
	check(str(main.keys_lying().get("key_keycard", "")) == h.NAME, "the Trial Keycard is on the floor")
	var lying: Array = main.interactables.filter(func(it) -> bool: return it.has("item") and main._room_at(it.pos.call()) == h.NAME)
	check(lying.any(func(it) -> bool: return it.item == "flash_gun"), "and his flashgun")
	check(lying.all(func(it) -> bool: return main._free_spot(Vector3(it.pos.call().x, 0.05, it.pos.call().z)) or str(it.item) in ["rounds", "bandages"]), "both on open floor")
	check(main.eggs.entries.has("stringer_notes") and main.has_node("StringersCoat"), "his raincoat stays, with something in the pocket")
	check(not h.wet(h.AT + h.LIES), "the bath has run dry")
	# The card goes in the pocket and opens the Monitor Room
	var card: Dictionary = lying.filter(func(it) -> bool: return it.item == "key_keycard")[0]
	card.action.call()
	await until(func() -> bool: return main.hud._choice_active, 5.0)
	main.hud._picked.emit(0)
	await until(func() -> bool: return gs.has_item("key_keycard"), 5.0)
	check(gs.has_item("key_keycard"), "the card is picked up like any other key")
	paused = false
	main._busy = false
	main._use_door(h._way_out)
	await until(func() -> bool: return main._room == "Lab Corridor", 8.0)
	check(main._room == "Lab Corridor", "and the door lets them out")
	var d: Dictionary = main.door_dicts.filter(func(x) -> bool: return str(x.get("flag", "")) == main.LOCK_MONITOR)[0]
	main._use_door(d)
	check(gs.world(main.LOCK_MONITOR), "and the Monitor Room opens with it")
	await gone(main)


func guns() -> void:
	await win(true)


func switches() -> void:
	await win(false)


## Puts him at `at` with the reporter at `you`, both on the bath hall's floor, and has him do `what`.
func set_up(main: Node, at: Vector2, you: Vector2, facing_him: bool, what: int, clip: String) -> void:
	var b = main.bath.boss
	var p = main.player
	var c: Vector3 = main.bath.AT
	b.global_position = c + Vector3(at.x, 0.02, at.y)
	p.global_position = c + Vector3(you.x, 0.05, you.y)
	p.velocity = Vector3.ZERO
	p._mercy = 0.0
	p._stagger = 0.0
	p.health = 5
	gs.attack_hold = 0.0
	b.rotation.y = atan2(-(p.global_position.x - b.global_position.x), -(p.global_position.z - b.global_position.z))
	p.face_point(b.global_position)
	if not facing_him:
		p.rotation.y += PI
	b._do(what)
	b._body.play(clip)


func blows() -> void:
	var main = await night()
	await shut_in(main)
	var h = main.bath
	var b = h.boss
	var D = b.Doing
	# The club: right in front, two; a step to the side, nothing
	await set_up(main, Vector2(0, 0), Vector2(0, 1.3), true, D.CLUB, "tall_club")
	await frames(90)
	check(main.player.health == 3, "the club takes two (%d left)" % main.player.health)
	await set_up(main, Vector2(0, 0), Vector2(0, 1.3), true, D.CLUB, "tall_club")
	await frames(58)
	main.player.global_position += Vector3(1.4, 0, 0)
	await frames(30)
	check(main.player.health == 5, "and misses whoever steps aside once it's up")
	await set_up(main, Vector2(0, 0), Vector2(0, 2.1), true, D.SWEEP, "tall_sweep")
	await frames(75)
	check(main.player.health == 4, "the sweep takes one, from further off")
	await set_up(main, Vector2(0, 0), Vector2(0, 2.7), true, D.SWEEP, "tall_sweep")
	await frames(75)
	check(main.player.health == 5, "and stops short of whoever steps back")
	# The flash: in the eyes, behind a turned back, behind a pillar
	gs.settings.less_flash = false
	await set_up(main, Vector2(0, 0), Vector2(0, 3.6), true, D.FLASH, "tall_look")
	await frames(80)
	check(main.hud._white.color.a < 0.05 and b._rush <= 0.0, "nothing happens till the whine is over")
	await frames(16)
	check(main.hud._white.color.a > 0.6 and main.hud._white.color.v > 0.8 and b._rush > 0.0, "look at the flash and it's all white, and he's coming")
	var last := 9.0
	var falls := true
	await frames(10)
	for i in 100:
		await physics_frame
		falls = falls and main.hud._white.color.a <= last + 0.001
		last = main.hud._white.color.a
	check(falls and last < 0.4, "one flash, that only fades: no flicker")
	var out := false
	for i in 200:
		await physics_frame
		out = out or not h.BATH.grow(0.6).has_point(h._flat(b.global_position))
		main.player.health = 5
		if b._rush > 0.0 and b.doing == D.WALKING: main.player.global_position = h.AT + Vector3(0, 0.05, 4.4)
	await set_up(main, Vector2(0, 0), Vector2(0, 3.6), false, D.FLASH, "tall_look")
	await frames(96)
	check(b._rush <= 0.0 and main.hud._white.color.a < 0.3, "turn your back and it's only a light on the wall")
	await set_up(main, Vector2(0, 0), Vector2(4.6, -5.0 + 0.5), true, D.FLASH, "tall_look")
	main.player.global_position = h.AT + (h.PILLARS[0] as Vector3) * 1.42 + Vector3(0, 0.05, 0)
	main.player.face_point(b.global_position)
	await frames(96)
	check(b._rush <= 0.0, "so does a pillar")
	gs.settings.less_flash = true
	await set_up(main, Vector2(0, 0), Vector2(0, 3.6), true, D.FLASH, "tall_look")
	await frames(110)
	check(b._rush > 0.0 and main.hud._white.color.v < 0.5 and main.hud._white.color.a > 0.3, "Reduce flashing: the picture dims to grey instead, and he still comes")
	gs.settings.less_flash = false
	# He stays in the bath, stands still for the current, and twice as much goes in while he does
	await set_up(main, Vector2(0, 0), Vector2(4.6, 0.0), true, D.WALKING, "tall_look")
	b._rush = 0.0
	b._next_flash = 99.0
	b._body.stop(0.0)
	await frames(260)
	check(h.BATH.grow(0.6).has_point(h._flat(b.global_position)) and b.stage == 0, "he comes to the edge of the bath and no further")
	var hp: int = b.hp
	b.damage(3, main.player.global_position)
	check(b.hp == hp - 3 and b.doing == D.WALKING, "a round doesn't stop him")
	main.player.global_position = h.AT + Vector3(-0.7, 0.05, 4.5)
	h._ready_at = [0.0, 0.0]
	hp = b.hp
	h.throw(1)
	await frames(40)
	check(b.hp == hp - b.SHOCK and b.doing == D.SHORT and main.player.health == 5, "the current does, and the reporter on dry tile doesn't feel it")
	hp = b.hp
	b.damage(3, main.player.global_position)
	check(b.hp == hp - 6, "and a round counts twice while it has him")
	check(not h._can_throw(1) and h._can_throw(0), "that switch has to build again; the other one is ready")
	h.throw(1)
	await frames(30)
	check(b.hp == hp - 6, "throwing it early does nothing")
	main.player._mercy = 0.0
	main.player.health = 5
	main.player.global_position = h.AT + Vector3(-0.7, 0.05, -1.5)
	h.throw(0)
	await frames(30)
	check(main.player.health == 4, "standing in the water with him, it bites the reporter too")
	# His puddles carry it as well
	await until(func() -> bool: return b.doing != D.SHORT, 5.0)
	b.hp = b.HP / 2
	await until(func() -> bool: return b.stage == 1 and b.doing == D.WALKING, 6.0)
	b._next_flash = 99.0
	main.player.health = 5
	main.player.global_position = h.AT + Vector3(5.0, 0.05, 4.2)
	await until(func() -> bool: return not h.BATH.grow(1.0).has_point(h._flat(b.global_position)), 8.0)
	check(b.stage == 1 and not h.BATH.grow(1.0).has_point(h._flat(b.global_position)) and h.wet(b.global_position), "out of the bath he stands in water of his own")
	check(b.can_finish() == false and not b.can_talk() and not main.interactables.any(func(it) -> bool: return it.pos.call().distance_to(b.global_position) < 0.1), "there's no finishing him on the floor, no talking and no shoving")
	check(main.keeper._safe(h.NAME), "and the Keeper stays out of it")
	await gone(main)


func sealed(main: Node) -> Dictionary:
	for d in main.door_dicts:
		if str(d.get("flag", "")) in ["never_open", "stringer_below"] and d.pos.distance_to(main.LAB_HALL) < 14.0:
			return d
	return {}


## The door marked OUT OF SERVICE, on every kind of night.
func doors() -> void:
	var main = await night()
	var d := sealed(main)
	check(not d.is_empty() and d.flag == main.bath.BELOW and main._door_prompt(d) == "Examine door", "the first reporter's door is shut")
	main._use_door(d)
	check(main.hud._message.text == main.SEALED_LOCK.text, "painted over and screwed shut, as it always was")
	check(str(main.keys_lying().get("key_keycard", "")) != "", "until they take him down the card lies in the lab")
	main.bath.he_is_below()
	await frames(2)
	check(not main.keys_lying().has("key_keycard") and main.bath.holds_card(), "then he has it")
	check(main._door_prompt(d) == "Open door", "and the door opens")
	gs.leads.append("lead_trial")
	gs.flags.below_tonight = true
	var lead: Dictionary = load("res://scripts/next_lead.gd").next(main)
	check(str(lead.get("room", "")) == main.bath.NAME, "the notebook says where to look for the card")
	await gone(main)
	main = await night(1, {"door_monitor_open": true})
	d = sealed(main)
	check(d.flag == "never_open" and main.bath.room == null and not main.bath.holds_card(), "a compound that has the Monitor Room open never had him")
	await gone(main)


## Where the card can be had from.
func reachable(main: Node) -> String:
	if gs.world("door_monitor_open"): return "not needed"
	if gs.has_item("key_keycard"): return "in hand"
	if main.keys_lying().has("key_keycard"): return "lying in " + str(main.keys_lying().key_keycard)
	if main.bath.holds_card() and main.bath.room != null and gs.world(main.bath.BELOW) and main.bath._him != null: return "on him"
	return ""


func card() -> void:
	for reporter in [1, 2, 5]:
		var main = await night(reporter, {}, "", 7100 + reporter)
		var how := reachable(main)
		check(how.begins_with("lying") if reporter == 1 else how == "on him", "reporter %d: the card is %s" % [reporter, how])
		if reporter > 1:
			check(main.bath._him != null and main._door_prompt(main.bath.door) == "Open door", "he's been put down there, and the door is open")
		await gone(main)
	var main = await night(3, {"stringer_below": true, "stringer_beaten": true, "stringer_met": true})
	check(reachable(main).begins_with("lying in ") and main.bath._him == null and main.bath.boss == null, "after he's beaten: %s" % reachable(main))
	check(main.has_node("StringersCoat") and main.eggs.entries.has("stringer_notes"), "his raincoat is still in there")
	main.player.global_position = main.bath.AT + main.bath.ENTRY
	await frames(90)
	check(not main.bath.fighting, "and nobody gets up")
	await gone(main)
	for mode in ["hardcore", "randomizer"]:
		main = await night(2, {}, mode)
		check(reachable(main).begins_with("lying in ") and main.bath.room == null and sealed(main).flag == "never_open", "%s: %s, and he isn't in it" % [mode, reachable(main)])
		await gone(main)
	gs.erase_mode("hardcore")
	gs.erase_mode("randomizer")


## Typed up at a typewriter and picked up again: the night is what it was, whatever happened since.
func saves() -> void:
	# Saved before he was taken, then taken down (and even beaten) before the game was left
	for later in ["below", "beaten"]:
		var main = await night()
		gs.save_game(main.player.global_position, 0.0, 5)
		main.bath.he_is_below()
		if later == "beaten": main.bath._be("beaten")
		await gone(main)
		main = await start("continue")
		check(reachable(main).begins_with("lying in ") and not gs.world("stringer_below") and not gs.world("stringer_beaten"), "saved before it, %s after: %s" % [later, reachable(main)])
		await gone(main)
	# Saved with him down there, beaten after
	var main = await night()
	main.bath.he_is_below()
	gs.save_game(main.player.global_position, 0.0, 5)
	main.bath._be("beaten")
	await gone(main)
	main = await start("continue")
	check(reachable(main) == "on him" and not gs.world("stringer_beaten"), "saved with him down there, beaten after: %s" % reachable(main))
	# And beaten, the card left on the floor, then saved
	main.bath._be("beaten")
	gs.flags["picked_key_keycard"] = true
	gs.leave_on_floor({"id": "key_keycard"}, main.bath.AT + Vector3(1.0, 0.06, 3.0))
	gs.save_game(main.player.global_position, 0.0, 5)
	await gone(main)
	main = await start("continue")
	var cards: Array = main.interactables.filter(func(it) -> bool: return str(it.get("item", "")) == "key_keycard")
	check(cards.size() == 1 and reachable(main) == "lying in Bath Hall", "beaten, with the card still on the floor: one card, %s" % reachable(main))
	await gone(main)
	# A night from before there was a bath
	main = await night(3)
	gs.flags.erase("bath")
	gs.save_game(main.player.global_position, 0.0, 5)
	await gone(main)
	main = await start("continue")
	check(reachable(main).begins_with("lying in ") and main.bath.room == null, "an older version's night: %s" % reachable(main))
	await gone(main)


## Killed in there: the next one finds him where he was, and it goes quicker.
func dies() -> void:
	var main = await night()
	await shut_in(main)
	gs.end_night("caught in the Bath Hall")
	await gone(main)
	gs.force_seed = 7201
	main = await start("night")
	check(int(gs.meta.reporter) == 2 and reachable(main) == "on him", "the next reporter finds him in the water")
	var from: float = gs.night_time
	main._use_door(main.bath.door)
	await until(func() -> bool: return main.bath.boss != null and main.bath.boss.is_target() and not main.player.frozen, 30.0)
	check(main.bath.fighting and gs.night_time - from < 9.5, "and it starts sooner (%.1f s)" % (gs.night_time - from))
	await gone(main)


## Debug > Fight the Stringer: as often as you like, beaten already or not.
func debug() -> void:
	var main = await night(2, {"stringer_below": true, "stringer_beaten": true})
	var tools = load("res://scripts/debug_tools.gd").new(main)
	check(main.bath.room != null and tools.stringer(), "Debug > Fight the Stringer")
	await until(func() -> bool: return main.bath.boss != null and main.bath.boss.is_target() and not main.player.frozen, 30.0)
	check(main.bath.fighting and not main.has_node("StringersCoat"), "and he's back on his feet, in a full bath")
	await gone(main)


## What he leaves: three bulbs, and everyone hostile in the room stands still for each.
func flashgun() -> void:
	var main = await night()
	gs.add_item("flash_gun")
	check(int(gs.wear.get("flash_gun", 0)) == 3, "three bulbs")
	var r: Node3D = main.debug_tools_enemy() if main.has_method("debug_tools_enemy") else load("res://scripts/debug_tools.gd").new(main).put_enemy({"kind": "member"})
	await frames(20)
	check(r.is_hostile(), "one of the Kept is after the reporter")
	main.bath.use_flash()
	await frames(5)
	check(r.state == r.State.STUNNED and int(gs.wear.flash_gun) == 2, "the light stops him, and a bulb is gone")
	await frames(150)
	check(r.state == r.State.STUNNED, "for a good while")
	var st: Dictionary = gs.stack_of("flash_gun")
	check(int(st.get("wear", 0)) == 2, "put down, it keeps its count")
	main.bath.use_flash()
	main.bath.use_flash()
	check(not gs.has_item("flash_gun"), "after the third there's nothing left to carry")
	await gone(main)


## Modern saves by itself, but not while he's up: close the game in there and it's the corridor again.
func modern() -> void:
	var was: bool = gs.settings.autosave
	gs.settings.autosave = true
	var main = await night()
	main.bath.he_is_below()
	main._travel(main.bath.door.pos + main.bath.door._inward * 1.2, 0.0, "Lab Corridor")
	await until(func() -> bool: return str(gs.saved_as.get("room", "")) == "Lab Corridor", 20.0)
	check(str(gs.saved_as.get("room", "")) == "Lab Corridor", "Modern: saved in the corridor")
	await shut_in(main)
	var n: int = main.autosave.saves
	main.autosave.due = "room"
	await frames(120)
	check(main.autosave.saves == n and main.bath.fighting, "and not once the door is shut")
	await gone(main)
	main = await start("continue")
	await frames(200)
	check(main._room == "Lab Corridor" and reachable(main) == "on him" and not main.bath.fighting, "picked up again: outside the door, with him in the water")
	await shut_in(main)
	n = main.autosave.saves
	main.bath.boss.hp = 1
	main.bath.boss.stage = 1
	main.player.global_position = main.bath.AT + Vector3(4.6, 0.05, 0)
	main.bath.boss.damage(2, main.player.global_position)
	await until(func() -> bool: return main.autosave.saves > n, 20.0)
	check(main.autosave.saves > n and gs.dropped.any(func(st) -> bool: return st.id == "key_keycard"), "beaten, it's saved, with the card on the floor")
	await gone(main)
	main = await start("continue")
	await frames(200)
	check(main._room == main.bath.NAME and reachable(main) == "lying in Bath Hall" and not main.bath.fighting and main.has_node("StringersCoat"), "and picked up again in there: the card, the coat, and nobody else")
	await gone(main)
	gs.settings.autosave = was


## The first look at him: close on the camera in his face while its shutter comes down like an
## eyelid. Then a habit for the rest of the fight, and never with the flash on its way.
func blink() -> void:
	var main = await night()
	var h = main.bath
	h.he_is_below()
	main._use_door(h.door)
	var seen := {"shut": false, "close": false, "said": "", "asked": "", "order": []}
	await until(func() -> bool:
		var said: String = main.hud._message.text
		if said == main.story.line("stringer.bath.wink"):
			seen.asked = main.hud._who.text
		for id in ["stringer.bath.blinks", "stringer.bath.wink", "stringer.boss.first"]:
			if said == main.story.line(id) and not id in seen.order:
				seen.order.append(id)
		if h.boss != null and h.boss._body._lids[0].get_parent().scale.y > 0.98 and h.boss._body._lids[0].is_visible_in_tree():
			seen.shut = true
			var cam: Camera3D = main.get_viewport().get_camera_3d()
			seen.close = cam.name == "StoryCut" and cam.global_position.distance_to(h.boss._body.lens_point()) < 0.8
		return h.boss != null and h.boss.is_target() and not main.player.frozen, 40.0)
	check(seen.shut and seen.close, "his shutter comes down over the glass, seen from close to")
	check(seen.order == ["stringer.bath.blinks", "stringer.bath.wink", "stringer.boss.first"], "what's said, in order: the shutter, the reporter, him %s" % [seen.order])
	check(seen.asked != "" and seen.asked != "The Stringer", "the reporter asks it by name (%s)" % seen.asked)
	check(not h.boss._body._lids[0].is_visible_in_tree(), "and it's open again")
	var b = h.boss
	var n: int = b.blinks
	var during := false
	var from: float = gs.night_time   # (frames are no clock: how many there are in a second is up to the machine)
	while gs.night_time - from < 16.0:
		main.player.health = 5
		main.player.global_position = h.AT + Vector3(5.0, 0.05, 3.5)
		await process_frame
		if b.doing == b.Doing.FLASH and b._body._lids[0].is_visible_in_tree():
			during = true
	check(b.blinks - n >= 2 and b.blinks - n <= 6, "it stays a habit (%d in 16 s)" % (b.blinks - n))
	check(not during, "never with the flash coming")
	await gone(main)


## How much of him there is: what a bullet is worth against a switch, that nothing skips the moment he
## climbs out, that shooting from one spot brings him, and that the picture says what to try instead.
func tough() -> void:
	var main = await night()
	await shut_in(main)
	var b = main.bath.boss
	var far: Vector3 = main.bath.AT + Vector3(4.6, 0.05, 0)
	var by := func(amount: int, w: String) -> int:
		var was: int = b.hp
		main._strike(b, amount, w)
		return was - b.hp
	b._do(b.Doing.WALKING)
	var round_: int = by.call(int(gs.ITEMS.revolver.damage), "revolver")
	check(b.HP / float(round_) >= 34.0, "a whole fight's worth of rounds is more than anyone carries (%d)" % ceili(b.HP / float(round_)))
	check(b.SHOCK >= round_ * 5, "one switch is worth five of them")
	check(by.call(3, "pipe") > 3, "what's in the hand counts for more than a bullet")
	# A hundred at once, in the bath and held by the current
	b._do(b.Doing.SHORT)
	by.call(100, "shotgun")
	check(b.hp == b.HP / 2 and b.stage == 1 and b.doing == b.Doing.CLIMBING, "whatever hits him in the bath, he climbs out of it at half (%d)" % b.hp)
	await gone(main)
	# Shot at from across the room
	main = await night()
	await shut_in(main)
	b = main.bath.boss
	var said := []
	for i in 7:
		b._do(b.Doing.WALKING)
		b._next_flash = 99.0
		if i == 4:
			check(b._shot >= 1.0, "four rounds and he has had enough")
			await until(func() -> bool: return b._rush > 0.0, 3.0)
			check(b._rush > 0.0 and b._pace() > 2.0, "and he comes for whoever is shooting")
			b._rush = 0.0
		main.player.global_position = far
		main.player.health = 5
		main._strike(b, int(gs.ITEMS.revolver.damage), "revolver")
		main._hit_line(b)
		said.append(main.hud._message.text)
	check(said.count("It doesn't slow him.") >= 2 and said[-1] == main.story.line("stringer.boss.water"), "and by the seventh the picture says what's on the wall: %s" % said[-1])
	check(b.hit_line() == "", "once")
	await gone(main)

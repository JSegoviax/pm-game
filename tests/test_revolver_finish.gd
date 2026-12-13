extends SceneTree
## Headless test: the revolver finishes a body on the floor, like lamp oil or the Fire Axe.
## Standing over it (the prompt) or aimed at it from close, one round keeps it down. Oil still
## goes first, the weapon in your hand goes before the other, the Keeper still can't be finished,
## and a Mimic can be shot where it lies.
## Run: godot --headless --path . -s tests/test_revolver_finish.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func secs(t: float) -> void:
	await create_timer(t).timeout
	await process_frame

var gs
var main


func _night() -> void:
	if main:
		main.queue_free()
		await frames(5)
	load("res://scripts/story_events.gd").muted = true
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(20)
	main._tut_step = -1
	paused = false
	for i in 30:
		await secs(0.1)
		if main.hud._choice_active:
			main.hud._picked.emit(0)
			await frames(5)
			break


func _find(id: String):
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == id:
			return r
	return null


## Empties the reporter's hands and pockets, then gives them `items` (the revolver comes readied
## with `rounds` rounds when it's one of them).
func _carry(items: Array, rounds := 0, hold := "") -> void:
	gs.inventory.clear()
	gs.equipped = ""
	gs.ammo = 0
	gs.shells = 0
	for id in items:
		gs.add_item(id)
	if rounds > 0:
		gs.set_loaded("revolver", rounds)   # in the cylinder, ready to fire
	gs.equipped = hold


## Puts `r` on the floor in front of the reporter, `d` metres away, facing it.
func _down_in_front(r, d: float) -> void:
	var p = main.player
	if not r.is_down():
		r.damage(99, p.global_position)
	await frames(2)
	p.global_position = r.global_position + Vector3(0, 0, d)
	p.face_point(r.global_position)
	p.velocity = Vector3.ZERO
	await frames(3)


func _initialize() -> void:
	await process_frame
	gs = root.get_node("GameState")
	for m in ["long_night", "unbroken", "hardcore", "randomizer"]:
		gs.erase_mode(m)
	gs.back_to_story()
	gs.reset_all()
	await _night()
	var p = main.player

	# ------------------------------------------------ standing over the body
	var r = _find("hall")
	check(r != null, "the hallway resident is there")
	r.start_hostile()
	r.set_physics_process(false)
	r.global_position = main.HALL + Vector3(0, 0.05, -3.0)
	await _down_in_front(r, 1.2)
	check(r.is_down() and r.can_finish(), "he's on the floor, and can be finished")

	_carry([], 0)
	check(main._resident_prompt(r) == "Examine", "with nothing to finish him, only Examine (%s)" % main._resident_prompt(r))
	_carry(["revolver"], 0, "revolver")
	check(main._resident_prompt(r) == "Examine", "an empty revolver can't finish him (%s)" % main._resident_prompt(r))
	_carry(["revolver", "fire_axe"], 3, "fire_axe")
	check(main._resident_prompt(r) == "Finish with the axe", "with the axe in hand, the axe (%s)" % main._resident_prompt(r))
	gs.equipped = "revolver"
	check(main._resident_prompt(r) == "Finish with the revolver", "with the revolver in hand, the revolver (%s)" % main._resident_prompt(r))
	_carry(["revolver", "lamp_oil"], 3, "revolver")
	check(main._resident_prompt(r) == "Burn the body", "oil still goes first (%s)" % main._resident_prompt(r))
	_carry(["revolver", "shotgun"], 3, "revolver")
	gs.shells = 2
	check(main._resident_prompt(r) == "Finish with the revolver", "the revolver in hand goes before the shotgun (%s)" % main._resident_prompt(r))
	gs.equipped = "shotgun"
	check(main._resident_prompt(r) == "Finish with the shotgun", "the shotgun in hand goes before the revolver (%s)" % main._resident_prompt(r))
	gs.equipped = ""
	check(main._resident_prompt(r) == "Finish with the shotgun", "with neither in hand, the shotgun before the revolver (%s)" % main._resident_prompt(r))
	gs.shells = 0
	gs.set_loaded("shotgun", 0)
	check(main._resident_prompt(r) == "Finish with the revolver", "and with no shells, the revolver (%s)" % main._resident_prompt(r))
	_carry(["revolver"], 3, "")
	check(main._resident_prompt(r) == "Finish with the revolver", "the revolver alone, carried, can do it (%s)" % main._resident_prompt(r))

	var shots0: int = gs.count_events("shot")
	main._resident_action(r)
	check(r.is_dead() and r.finished_by == "shot", "one round finishes him (%s)" % r.state_name())
	check(gs.flags.get("dead_hall") == "shot", "the night remembers how")
	check(gs.loaded("revolver") == 2, "it costs a round (%d left)" % gs.loaded("revolver"))
	check(gs.count_events("shot") == shots0 + 1, "it's logged as a shot")
	var fin: Array = gs.events.filter(func(e) -> bool: return e.type == "finished" and e.get("who") == "hall")
	check(not fin.is_empty() and fin[-1].how == "shot", "and as a body finished by a shot")
	r.set_physics_process(true)
	r._timer = 0.0
	await frames(90)
	check(r.is_dead(), "a shot body stays down")

	# Debug unlimited ammo spends nothing
	var n = _find("nurse")
	if n == null:
		for x in main.residents:
			if is_instance_valid(x) and x != r and x.can_finish() and x.kind != "founder" and not x.is_dead():
				n = x
				break
	check(n != null, "someone else to put down")
	n.start_hostile()
	n.set_physics_process(false)
	await _down_in_front(n, 1.2)
	_carry(["revolver"], 1, "revolver")
	gs.debug.infinite_ammo = true
	main._resident_action(n)
	check(n.is_dead() and int(gs.flags.get("revolver_loaded", 0)) == 1, "with unlimited ammo, no round is spent (%d)" % int(gs.flags.get("revolver_loaded", 0)))
	gs.debug.infinite_ammo = false

	# ------------------------------------------------ an aimed shot, from close
	await _night()
	p = main.player
	r = _find("hall")
	r.start_hostile()
	r.set_physics_process(false)
	r.global_position = main.HALL + Vector3(0, 0.05, -3.0)
	await _down_in_front(r, 1.8)
	_carry(["revolver"], 3, "revolver")
	p.aiming = true
	check(main._weapon_target() == r, "aiming at a body on the floor marks it")
	main._update_aim_mark()
	check(main.marked == r and main._aim_mark.visible, "and the mark shows over it")
	main._attack()
	await frames(3)
	check(r.is_dead() and r.finished_by == "shot" and gs.loaded("revolver") == 2, "a shot into it finishes it (%s, %d left)" % [r.state_name(), gs.loaded("revolver")])
	p.aiming = false

	# Too far away, it isn't a finishing shot
	await _night()
	p = main.player
	r = _find("hall")
	r.start_hostile()
	r.set_physics_process(false)
	r.global_position = main.HALL + Vector3(0, 0.05, -3.0)
	await _down_in_front(r, 4.0)
	_carry(["revolver"], 3, "revolver")
	p.aiming = true
	check(main._weapon_target() == null, "a body four metres off isn't marked")
	main._attack()
	await frames(3)
	check(r.is_down() and not r.is_dead() and gs.loaded("revolver") == 2, "the round misses, and he'll still get up (%s)" % r.state_name())
	p.aiming = false

	# A shot over a body is as loud as any: a sleeper in the same room wakes
	var sleeper = null
	for x in main.residents:
		if is_instance_valid(x) and x.state_name() == "asleep":
			sleeper = x
			break
	check(sleeper != null, "someone is asleep tonight")
	if sleeper:
		var sb: AABB = sleeper.bounds
		r.set_physics_process(false)
		r.global_position = Vector3(sb.get_center().x, sleeper.global_position.y, sb.get_center().z)
		await frames(2)
		p.global_position = r.global_position + Vector3(0.9, 0, 0)
		if not sb.has_point(p.global_position + Vector3(0, 0.5, 0)):
			p.global_position = r.global_position - Vector3(0.9, 0, 0)
		await frames(3)
		check(sb.has_point(p.global_position + Vector3(0, 0.5, 0)) and r.is_down() and not r.is_dead(), "standing over a body in a sleeper's room")
		_carry(["revolver"], 2, "revolver")
		check(main._resident_prompt(r) == "Finish with the revolver", "the revolver can finish it there (%s)" % main._resident_prompt(r))
		main._resident_action(r)
		await frames(3)
		check(r.is_dead(), "the body is finished")
		check(sleeper.state_name() != "asleep", "and the shot woke the sleeper (%s)" % sleeper.state_name())

	# ------------------------------------------------ the Keeper can't be finished, shot or not
	var K = main.keeper
	if K:
		K.state = K.State.DOWN   # on one knee, however he got there (test_enemies puts him there)
		check(K.is_down(), "the Keeper is down on one knee")
		check(not main._shot_finishes(K), "a round can't finish him")
		_carry(["revolver"], 3, "revolver")
		p.global_position = K.global_position + Vector3(0, 0, 1.2)
		await frames(2)
		check(main._resident_prompt(K) in ["", "Examine"], "there's no finishing him (%s)" % main._resident_prompt(K))

	# ------------------------------------------------ a Mimic, shot where it lies
	main.queue_free()
	main = null
	await frames(5)
	gs.remember("story_printed")
	await _night()
	p = main.player
	var mimics: Array = main.residents.filter(func(x) -> bool: return is_instance_valid(x) and x.kind == "mimic")
	check(mimics.size() >= 2, "the awake night has bodies laid out (%d)" % mimics.size())
	var mim = null
	var body = null
	for m in mimics:
		if m.real and mim == null: mim = m
		if not m.real and body == null: body = m
	if mim and body:
		mim.set_physics_process(false)
		body.set_physics_process(false)
		_carry(["revolver"], 3, "revolver")
		p.global_position = body.global_position + Vector3(0.6, 0, 0.6)
		check(main._resident_prompt(body) == "Shoot the body", "over a body, with the revolver: Shoot the body (%s)" % main._resident_prompt(body))
		main._resident_action(body)
		check(body.is_dead() and gs.loaded("revolver") == 2 and main.hud._message.text.contains("only ever a body"),
			"a real body takes the round for nothing (%s)" % main.hud._message.text)
		var into: Vector3 = mim.bounds.get_center() - mim.global_position   # into the room, not into a wall
		into.y = 0.0
		into = into.normalized() if into.length() > 0.1 else Vector3(0, 0, 1)
		p.global_position = mim.global_position + into * 1.8
		p.face_point(mim.global_position)
		await frames(2)
		p.aiming = true
		check(main._weapon_target() == mim, "aiming at a body that's pretending marks it")
		main._attack()
		await frames(3)
		p.aiming = false
		check(mim.is_dead() and mim.finished_by == "shot" and gs.loaded("revolver") == 1, "a Mimic shot where it lies stays down (%s)" % mim.state_name())

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

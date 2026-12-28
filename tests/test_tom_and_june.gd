extends SceneTree
## Headless test: Tom Garrow in drawer 12 (L04_drawer_12) and June Hadley, Subject 13
## (L05_subject_13, L05b_he_heard_her_name), her counter and her statement (story spec, package 6).
## Run: godot --headless --path . -s tests/test_tom_and_june.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

var gs
var main

func night(seed_: int, keep := false, setup := Callable()) -> void:
	if main != null:
		main.free()
		await frames(2)
	if not keep:
		gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = seed_
	if setup.is_valid():
		setup.call()
	gs.pending = "night"
	paused = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await physics_frame
	await frames(4)


func who(id: String) -> Node:
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == id:
			return r
	return null


## Waits for a menu, checks it offers `option` and picks it.
func pick(option: String) -> bool:
	for i in 60:
		if main.hud._choice_active and main.hud._options.has(option):
			main.hud._picked.emit(main.hud._options.find(option))
			await process_frame
			await process_frame
			return true
		await process_frame
	print("  no \"%s\" in %s" % [option, main.hud._options])
	return false


func said(text: String) -> bool:
	return gs.events.any(func(e) -> bool: return str(e.get("text", "")).contains(text) or str(e.get("body", "")).contains(text))


func _initialize() -> void:
	gs = root.get_node("GameState")
	load("res://scripts/story_events.gd").muted = false

	# ---- the bed: every layout of the ward has one for her, that nobody else is in
	var layouts := {}
	for k in 8:
		await night(300 + k * 41)
		var ju = who("june")
		check(ju != null, "June is in the ward (%s)" % main._layout["Trial Ward"])
		if ju == null:
			continue
		layouts[main._layout["Trial Ward"]] = true
		var alone: bool = main.residents.all(func(r) -> bool: return r == ju or r.kind != "subject" or r.global_position.distance_to(ju.global_position) > 1.0)
		check(alone and ju.state == ju.State.ASLEEP, "she lies in a bed of her own")
		if layouts.size() == 3:
			break

	# ---- not yet named: only her number to call her by
	var j = who("june")
	main.player.global_position = j.global_position + Vector3(0.9, 0, 0.6)
	await frames(3)
	check(gs.june() == 2, "her counter starts at 2")
	check(main._resident_prompt(j) == "Speak to her", "the button speaks to her")
	j.hear(j.global_position)
	check(not j.is_target() and j.state == j.State.ASLEEP and not main.hostile_here(), "nothing wakes or hurts her")
	main._resident_action(j)
	for i in 10: await process_frame
	check(main.hud._options == ["\"Subject 13?\"", "Leave her be"], "without a page of her diary at the office, she's a number (%s)" % str(main.hud._options))
	await pick("Leave her be")
	check(j.called() == "" and not main._busy, "she can be left be")
	gs.flags["files"] = ["june_2"]
	check(j.name_unsent() and not j.name_known(), "a page read and not sent isn't enough")

	# ---- by number: she's Kept from then on
	main._resident_action(j)
	await pick("\"Subject 13?\"")
	check(said("Thirteen. Yes, Father."), "by her number she answers to Father")
	await pick("Go on")
	for i in 200:
		await physics_frame
		if j.is_hostile() or j.state == j.State.RISING:
			break
	check(j.kept() and j.state == j.State.RISING, "and she gets up")
	check(not gs.flags.get("june_named", false) and not gs.leads.has("lead_june"), "with nothing said for the record")

	# ---- the counter: past her without her name costs one; at 0 she's in the choir
	gs.log_event("room", {"room": "Lab Corridor"})
	gs.end_night("caught in the Trial Ward")
	check(gs.june() == 1, "a night in the lab without her name: 1")
	gs.next_reporter() if gs.has_method("next_reporter") else null
	gs.events.clear(); gs.flags.clear()
	gs.log_event("room", {"room": "Chapel"})
	gs.end_night("caught in the Chapel")
	check(gs.june() == 1, "a night that never got down there costs her nothing")
	gs.events.clear(); gs.flags.clear()
	gs.log_event("room", {"room": "Cold Storage"})
	gs.end_night("caught in Cold Storage")
	check(gs.june() == 0 and gs.world("june_sings"), "and at 0 she sings")
	gs.june_named()
	check(gs.june() == 0, "for good: her name doesn't bring her back")
	await night(900, true, func() -> void: gs.meta.reporter = 4)
	check(who("june") == null, "her bed is empty")
	var c = who("choir_june")
	check(c != null and c.kind == "choir" and c.home_room == "Choir Nave", "and there's one more in the choir")
	if c != null:
		check(c.talk_lines.size() == 2 and str(c.talk_lines[0]).contains("wrist"), "with something about her")
		var clash: bool = main.residents.any(func(r) -> bool: return r != c and r.kind == "choir" and r.global_position.distance_to(c.global_position) < 0.5)
		check(not clash, "standing where nobody else stands")

	# ---- by name, once the office has a page
	await night(1234, false, func() -> void: gs.meta["files"] = ["june_1"])
	j = who("june")
	main.player.global_position = j.global_position + Vector3(0.9, 0, 0.6)
	main._update_camera(true)
	await frames(3)
	main._resident_action(j)
	await pick("\"June Hadley?\"")
	check(said("Carrow, nineteen sixty-one"), "by her name she is herself")
	await pick("\"I'm writing it down.\"")
	await pick("Go on")
	await pick("Go on")
	await pick("\"I will.\"")
	await frames(3)
	check(gs.june() == 3 and gs.flags.get("june_named", false), "saying her name gives her one back: 3, the most there is")
	check(gs.leads.has("lead_june"), "and her statement is evidence")
	check(main._resident_prompt(j) == "Listen" and not main._busy, "after that you can only listen")
	gs.june_named()
	check(gs.june() == 3, "once a night")
	main.story.trigger("room_exited", {"room": "Trial Ward", "to": "Lab Corridor"})
	for i in 60 * 30:
		await physics_frame
		if said("talking with Thirteen"):
			break
	check(said("talking with Thirteen"), "he heard: the speakers call her Thirteen")
	gs.log_event("room", {"room": "Trial Ward"})
	gs.end_night("caught in the Trial Ward")
	check(gs.june() == 3, "and that night costs her nothing")
	await night(1235, true, func() -> void: gs.meta.reporter = 2)
	j = who("june")
	gs.flags["june_called_name"] = true
	check(main.story.line("june.named").contains("different coat"), "the next one she knows by the coat")
	gs.flags.erase("june_called_name")

	# ---- drawer 12
	check(main.puzzles.tom == null, "drawer 12 is shut")
	main.player.global_position = main.COLD + main.puzzles.DRAWER_AT + Vector3(0, -0.73, -0.7)
	main.puzzles.solve_coolant()
	await frames(3)
	check(main.puzzles.tom != null and main.puzzles.tom.face.lids == 2, "it opens on Tom Garrow, eyes shut")
	check(main.player.global_position.x < main.COLD.x + 2.5, "and nobody is left standing inside the drawer")
	var seal: Array = main.interactables.filter(func(e) -> bool: return str(e.get("item", "")) == "seal_blood")
	check(seal.size() == 1 and seal[0].pos.call().distance_to(main.puzzles.tom.global_position) < 2.0, "with the Seal of the Blood")
	main.puzzles._look_at_tom()
	await pick("Tom Garrow?")
	check(main.puzzles.tom.face.lids == 0 and said("His eyes open"), "at his name his eyes open")
	await pick("\"Nell is looking for you.\"")
	check(said("all the answer there is"), "and he doesn't answer")
	await pick("Leave him")
	await frames(2)
	check(gs.leads.has("lead_tom") and gs.world("found_tom") and not main._busy, "that goes in the notebook")
	var tag: Dictionary = main.puzzles.entries["drawer_tag"]
	check(str(tag.prompt.call()) == "", "and the tag has nothing more to say")
	await night(1236, true)
	check(main.puzzles.tom != null, "he's there on later nights too")
	for id in ["L04_drawer_12", "L05_subject_13", "L05b_he_heard_her_name"]:
		check(not main.story.event(id).is_empty(), id + " is in the story's data")

	# ---- the bed's room on every ward layout that turned up
	check(layouts.size() >= 2, "seen in %d layouts of the ward" % layouts.size())
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)

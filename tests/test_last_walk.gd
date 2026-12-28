extends SceneTree
## Headless test: how the story ends (scripts/last_walk.gd): the Founder's Stair and the Belfry, the walk
## out of both of his endings, and the third one, from what the reporter says to him to the last page.
## Run: godot --headless --path . -s tests/test_last_walk.gd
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


func until(what: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await physics_frame
	return false


func door(from: String, to: String) -> Dictionary:
	for d in main.door_dicts:
		if str(d.room) == to and main._room_at(d.pos + d._inward * 0.7) == from:
			return d
	return {}


func texts(n: Node) -> String:
	var out := ""
	for l in n.find_children("*", "Label", true, false):
		out += (l as Label).text + "\n"
	return out


func press() -> void:
	await create_timer(1.4).timeout
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame


## Walks the whole way out, door by door, as the reporter would. Returns the lines said on the way.
func walk_out() -> Array:
	var walk = main.last_walk
	var said_ := []
	for i in walk.route.size():
		var room: String = walk.route[i]
		check(main._room == room, "in %s" % room)
		for p in walk.people:
			if p.room == room and str(p.key) != "":
				main.player.global_position = (p.node as Node3D).global_position + Vector3(0.8, 0.05, 0.4)
				await until(func() -> bool: return p.said, 1.0)
				said_.append(main.hud._message.text)
		if i + 1 < walk.route.size():
			var d := door(room, walk.route[i + 1])
			check(not d.is_empty() and main._door_prompt(d) not in ["Examine door", ""], "  the way on is open (%s)" % ("no door" if d.is_empty() else main._door_prompt(d)))
			for e in walk._doors_of(room):
				if e != d and not str(e.room) in walk.route:
					check(main._door_prompt(e) == "Examine door", "  the door to %s isn't the way" % e.room)
			await main._use_door(d)
			await until(func() -> bool: return not main._busy, 6.0)
	return said_


func open_all() -> void:
	gs.meta.reporter = 4
	for f in ["door_infirmary_open", "lift_powered", "sanctum_open", "door_crypt_open", "seal_word_set", "seal_blood_set", "seal_bone_set"]:
		gs.remember(f)


func rooms() -> void:
	await night(1231, false, open_all)
	var walk = main.last_walk
	var back := door("Ashgrove's Sanctum", walk.STAIR)
	var chapel := door("Chapel", walk.STAIR)
	var belfry := door("Chapel", walk.BELFRY)
	check(main._door_prompt(back) == "Examine door" and main._door_prompt(chapel) == "Examine door" and main._door_prompt(belfry) == "Examine door", "all three doors are locked without the Lauds Key")
	main._use_door(chapel)
	check(said("bolted from the other"), "the Chapel's side has no keyhole")
	check(not walk.can_say(), "there's nothing to say to him yet")
	gs.add_item("key_lauds")
	check(main._door_prompt(back) == "Use Lauds Key" and main._door_prompt(belfry) == "Use Lauds Key", "the Lauds Key opens the Sanctum's back door and the Belfry")
	main._use_door(back)
	await main._use_door(back)
	await frames(5)
	check(main._room == walk.STAIR, "behind his desk: %s" % main._room)
	var up := door(walk.STAIR, "Chapel")
	check(main._door_prompt(up) == "Draw the bolts", "the stair's other door is bolted from in here")
	main._use_door(up)
	await main._use_door(up)
	await frames(5)
	check(main._room == "Chapel" and main._door_prompt(chapel) == "Go down the Founder's Stair", "and then it's open from both sides, for good")
	# The Belfry before he's been told: it can be looked at, and it says what's missing
	main._use_door(belfry)
	await main._use_door(belfry)
	await frames(5)
	check(main._room == walk.BELFRY and walk._rope_prompt() == "Look at the bell rope", "the Belfry can be seen first")
	walk._use_rope()
	walk._use_pin()
	check(said("Somebody ought to say it to him first") and not gs.flags.get(walk.UNTIED, false), "but not rung behind his back")
	check(not walk.knows_why(), "nobody has told this reporter what she wanted")
	gs.flags["files"] = ["bell_tag"]
	check(walk.can_say(), "the tag on the rope is enough to know it")
	for id in walk.WHY + ["stair_marks"]:
		check(not main.lore.info(id).is_empty(), "file %s exists" % id)
	# Every night has a clear way out, and it's never by the lift
	for k in 6:
		await night(500 + k * 31, false, open_all)
		var way: Array = main.last_walk.way_out("Ashgrove's Sanctum")
		check(way.slice(0, 3) == ["Ashgrove's Sanctum", main.last_walk.STAIR, "Chapel"] and way.has("Welcome Hall") and way[-1] == "Foyer" and way.size() <= 9, "the way out: %s" % ", ".join(way))


## His conversation, as the reporter would have it, and the walk that follows it.
func his_ending(which: String) -> void:
	await night(1154 if which == "expose" else 1077, false, open_all)
	if which == "expose":
		gs.meta["sent"] = ["lead_trial", "lead_tapes", "lead_founding"]
	main.player.global_position = main.SANCTUM + Vector3(0, 0.05, -1.2)
	main._update_camera(true)
	await frames(5)
	main._founder_talk(who("founder"))
	await pick("Go on")
	await pick("Go on")
	await pick("The story isn't about you living forever.")
	if which == "expose":
		check(await pick("Go on") and said_menu("cornerstone laid in 1931") == false, "he hears what the office has")
		await pick("Go on")
	else:
		await pick("Write the story he wants")
	check(await until(func() -> bool: return main.last_walk.kind == which, 3.0), "%s: the walk out begins" % which)
	check(not gs.meta.get("endings", {}).has(which), "nothing's over until the front door")
	check(main.residents.all(func(r) -> bool: return not is_instance_valid(r) or r.process_mode == Node.PROCESS_MODE_DISABLED), "nobody comes for the reporter any more")
	main._save_prompt()
	check(said("nothing left to send"), "and there's nothing left to type")
	var lines := await walk_out()
	check(lines.size() >= 2 and lines.all(func(l) -> bool: return l != ""), "%d people on the way, and each has a line" % lines.size())
	if which == "his_story":
		check(lines.slice(0, -1).all(func(l) -> bool: return l.contains("Good night, Number %d" % int(gs.meta.reporter))), "they all say good night, by number")
	check(lines[-1].contains("book open") if which == "his_story" else lines[-1].contains("I had a sister"), "Brother Ames has the front door")
	main.player.global_position = main.FOYER + Vector3(0, 0.05, 4.2)
	await frames(3)
	main.last_walk._go_out()
	check(await until(func() -> bool: return texts(main.endings).contains("THE COURIER"), 8.0), "then the front page")
	check(gs.meta.endings.has(which), "and the ending is recorded")


## A menu's words, now.
func said_menu(text: String) -> bool:
	return texts(main.hud).contains(text)


func morning() -> void:
	await night(1231, false, open_all)
	gs.add_item("key_lauds")
	gs.meta["files"] = ["music_room"]
	gs.set_june(1)   # the last chance, and this reporter only passed her door
	gs.log_event("room", {"room": "Trial Ward"})
	var K = main.keeper   # the crypt's hunt has been and gone, as it has by the time anybody sits down with him
	gs.flags["keeper_last_hunt"] = 2
	gs.flags["keeper_went_to_sanctum"] = true
	K._last_hunt = 2
	var walk = main.last_walk
	main.player.global_position = main.SANCTUM + Vector3(0, 0.05, -1.2)
	main._update_camera(true)
	await frames(5)
	main._founder_talk(who("founder"))
	await pick("Go on")
	await pick("Go on")
	check(await pick("She wanted to ring Lauds."), "with the key in hand and her practice book read, there's something to say")
	await pick("Go on")
	await pick("Put the key on his desk")
	await pick("Take the key")
	await frames(10)
	check(gs.flags.get(walk.TOLD, false), "he knows")
	check(main.residents.any(func(r) -> bool: return is_instance_valid(r) and str(r.resident_id) == "lauds_0" and r.is_hostile()), "and two of them are in the Chapel")
	await frames(30)
	check(K.where == K.Where.COMING and not said("He won't come in here"), "and the Keeper is coming, though his hunt in the crypt is over")
	check(not walk.can_say(), "it's only said once")
	# Up to the Belfry
	main.player.global_position = walk.BELFRY_AT + Vector3(1.8, 0.05, 1.2)
	main._update_camera(true)
	await frames(3)
	check(walk._rope_prompt() == "Untie the bell rope", "now the rope can be untied")
	walk._use_rope()
	walk._use_rope()
	check(said("won't lift while the clock is pinned") and walk.kind == "", "it won't ring while the clock is pinned")
	walk._use_pin()
	check(walk._rope_prompt() == "Ring Lauds" and walk._pin_prompt() == "", "with the pin out, it will")
	walk._use_rope()
	check(await until(func() -> bool: return not main._busy and walk.kind == "morning" and not walk.route.is_empty(), 14.0), "the bell rings, and the minute goes by")
	check(said("Eleven fifty-three"), "it's 11:53")
	check(is_equal_approx(walk._clock.minute.rotation.z, -TAU * 53.0 / 60.0), "on the tower clock")
	check(main.player.health > 0 and not main.player.frozen, "and the reporter's on their feet")
	check(walk._clocks.size() > 0, "%d clocks on the way are going" % walk._clocks.size())
	var lines := await walk_out()
	check(lines.any(func(l) -> bool: return l.contains("What day is it")), "somebody asks what day it is")
	check(lines.any(func(l) -> bool: return l.contains("June Hadley")), "June says her name")
	check(lines.any(func(l) -> bool: return l.contains("ring of keys on the floor")), "the warden has put his keys down")
	check(lines[-1].contains("What time is it"), "and Brother Ames asks the time")
	walk._go_out()
	check(await until(func() -> bool: return said("They stop at the smallest stone"), 14.0), "the footprints stop at the small stone")
	check(await until(func() -> bool: return texts(main.endings).contains("BELL RINGS AT ASHGROVE"), 12.0), "BELL RINGS AT ASHGROVE COMPOUND")
	check(gs.meta.endings.has("morning") and not gs.world("story_printed"), "it's an ending of its own: the story that ran is still to be written")
	check(gs.june() == 1 and not gs.world("june_sings"), "June walked out with everybody else: she isn't counted lost")
	check(gs.meta.history[-1].cause == "came back with the morning", "and the reporter came back")
	await create_timer(1.5).timeout
	await press()
	check(await until(func() -> bool: return texts(main.endings).contains("THE REPORTERS"), 10.0), "the credits roll")
	Input.action_press("interact")
	await until(func() -> bool: return texts(main.endings).contains("Press any button"), 90.0)
	Input.action_release("interact")
	await press()
	check(await until(func() -> bool: return said_menu("LENORE ASHGROVE, aged nine"), 12.0), "and the last page is hers")
	check(said_menu("Filed by " + gs.reporter_name(int(gs.meta.reporter))), "filed by the reporter's name")


## After the story has run: he's gone, the Sanctum's clock has moved one minute, and there's nobody to ask.
func after() -> void:
	await night(77, false, func() -> void:
		open_all()
		gs.remember("story_printed"))
	check(who("founder") == null, "the founder's chair is empty")
	check(main.last_walk.may_ring(), "the bell can be rung without him")
	gs.last_edition = "x"
	check(not main.last_walk.may_ring(), "but not in the Last Edition, which has its own way out")
	gs.last_edition = ""
	check(not main.get_node("FoundersStair").find_children("*", "MultiMeshInstance3D", true, false).is_empty(), "wet footprints go up his stair")
	await night(78, false, open_all)
	check(main.get_node("FoundersStair").find_children("*", "MultiMeshInstance3D", true, false).is_empty(), "and none on a night he's still there")


## Debug > Try an ending: from the front door to the end of each.
func debug() -> void:
	for which in [["The story runs: the walk out", "expose"], ["You write his story: the walk out", "his_story"], ["The bell: talk to him, with the Lauds Key", ""]]:
		await night(1231, false, Callable())
		main._debug_menu()
		await until(func() -> bool: return main.hud._options.has("Try an ending"), 3.0)
		await pick("Try an ending")
		check(await pick(which[0]), "Debug > Try an ending > %s" % which[0])
		await until(func() -> bool: return main._room == "Ashgrove's Sanctum" and not main._busy, 12.0)
		await frames(10)
		check(main._room == "Ashgrove's Sanctum" and not paused and str(main.last_walk.kind) == which[1],
			"it's under way in the Sanctum (%s)" % main.last_walk.kind)
		if which[1] == "":
			check(main.last_walk.can_say(), "and there's something to say to him")
		else:
			check(main.last_walk.route.size() >= 4 and main.last_walk.route[-1] == "Foyer", "with the way out open")
	gs.remember("story_printed")
	await night(1231, false, func() -> void: gs.remember("story_printed"))
	main.debug_tools.try_ending("morning")
	await until(func() -> bool: return main._room == "The Belfry" and not main._busy, 12.0)
	check(main._room == "The Belfry" and main.last_walk.may_ring(), "after the story has run, straight to the bell")


func _initialize() -> void:
	gs = root.get_node("GameState")
	load("res://scripts/story_events.gd").muted = false
	var only := OS.get_environment("ONLY")   # one part alone: rooms, his_story, expose, morning, after or debug
	for part in ["rooms", "his_story", "expose", "morning", "after", "debug"]:
		if only != "" and only != part:
			continue
		if part in ["his_story", "expose"]:
			await his_ending(part)
			paused = false
		else:
			await call(part)
	print("%d failed" % fails)
	paused = false
	gs.reset_all()
	quit(1 if fails > 0 else 0)

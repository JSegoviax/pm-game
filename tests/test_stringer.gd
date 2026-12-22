extends SceneTree
## Headless test: the man in the raincoat, S01_the_man_in_the_raincoat (scripts/stringer.gd): what
## the text says is on the screen, Ames can be asked about him while he lies there, what he says
## changes once the badge has been read, and the man is gone when the reporter comes back.
## Run: godot --headless --path . -s tests/test_stringer.gd
var fails := 0
var gs
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func night(reporter: int, keep := {}) -> Node:
	gs.reset_all()
	gs.meta.reporter = reporter - 1
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.tutorial_seen = true
	gs.force_seed = 7100
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	main.story.events = main.story.events.filter(func(e) -> bool: return str(e.id).begins_with("S01"))
	return main

func gone(main: Node) -> void:
	paused = false
	main.queue_free()
	await process_frame
	await process_frame

func walk_in(main: Node) -> void:
	main._travel(main.HALL + Vector3(0, 0.05, 6.5), 0.0, "East Hallway")
	for i in 600:
		await physics_frame
		if main._room == "East Hallway" and not main._busy: break

func tap() -> void:
	Input.action_press("interact")
	for i in 3: await process_frame
	Input.action_release("interact")
	for i in 3: await process_frame

func ask(main: Node, ames: Node) -> Array:
	var said := []
	main._resident_action(ames)
	for i in 900:
		await process_frame
		if main.hud.talking:
			said.append([main.hud.speaker_text(), main.hud._message.text])
			await tap()
		elif i > 5: break
	return said


func _initialize() -> void:
	gs = root.get_node("GameState")
	var main = await night(1)
	var s = main.eggs.stringer
	var ames = s.ames
	check(ames != null and s.body != null and ames.resident_id == "hall", "reporter 1: Ames and the man are in the hall")
	check(ames._body.gait.idle == "crouch_over", "Ames is down on one knee over him")
	check(Vector2(ames.global_position.x - s.body.hips.global_position.x, ames.global_position.z - s.body.hips.global_position.z).length() < 1.3, "close enough to have his hands in his coat")
	check(not ames.can_talk(), "and can't be spoken to before he's seen you")
	await walk_in(main)
	var words := []
	var eyes := []
	for i in 60 * 40:
		await process_frame
		var t: String = main.hud._message.text
		if t != "" and (words.is_empty() or words[-1][1] != t): words.append([main.hud.speaker_text(), t])
		if ames.eyes_to != Vector3.INF: eyes.append(ames.eyes_to)
		if main.hud.talking: await tap()
		if str(gs.flags.get("stringer", "")) == "here" and ames.held_until <= 0.0: break
	var all := "\n".join(words.map(func(w) -> String: return w[0] + ": " + w[1]))
	check(all.contains("crouched over a man in a raincoat") and all.contains("Slowly, he turns his head") and all.contains("Is he breathing?") and all.contains("Not for some time"),
		"the scene says what it shows:\n%s" % all)
	check(eyes.size() > 20 and (eyes[0] as Vector3).distance_to(eyes[-1]) > 1.0, "his head really comes round (%d frames)" % eyes.size())
	check(not main.player.frozen and ames._body.gait.idle != "crouch_over" and ames.can_talk(), "then he's on his feet and the reporter has the stick back")
	check(gs.flags.get("stringer", "") == "here" and s.body != null, "and the man is still there")

	# Which of them the button is for
	var p = main.player
	p.global_position = Vector3(ames.global_position.x + 0.5, p.global_position.y, ames.global_position.z + 1.2)
	await frames(3)
	check(main.hud._prompt.text.contains("Talk"), "beside Ames the button is for Ames (%s)" % main.hud._prompt.text)
	p.global_position = Vector3(main.HALL.x + 0.9, p.global_position.y, main.HALL.z - 2.3)
	await frames(3)
	check(main.hud._prompt.text.contains("Examine"), "beside the man it's for him (%s)" % main.hud._prompt.text)

	var first := await ask(main, ames)
	check(first.size() == 4 and str(first[0]).contains("Who is he?") and str(first[1]).contains("Friday"), "asked about him, Ames answers about him %s" % [first])
	check(first.size() == 4 and first[0][0] == gs.reporter_name() and first[1][0] == "Man in a robe", "each under their own name")
	var again := await ask(main, ames)
	check(again.size() == 1 and again[0][1].contains("I'll see to him") and again[0][0] == "Brother Ames", "asked again, he has no more to say, and he has a name now %s" % [again])
	gs.flags["stringer_read"] = true
	var badge := await ask(main, ames)
	check(badge.size() == 5 and str(badge[0]).contains("stringer") and str(badge[-1]).contains("Father hopes you will"), "with the badge read it's another conversation %s" % [badge])

	s.on_room("Foyer")
	check(gs.flags.stringer == "gone" and s.body == null and main.has_node("WetPatch"), "leave the hall, and he's gone, all but the wet")
	check(ames._things.has("ledger"), "and Ames has his ledger back")
	check(main.story.beats.calm("member", "East Hallway") == null, "and doesn't come by with a tray of cups before it's over")
	s.on_room("East Hallway")
	var told := false
	for i in 60 * 8:
		await process_frame
		told = told or main.hud._message.text.contains("is gone")
	check(told, "coming back, the text says so")
	var denied := await ask(main, ames)
	check(str(denied).contains("nobody here tonight"), "and Ames says there was never anybody %s" % [denied])
	var usual := await ask(main, ames)
	check(not str(usual).contains("nobody here tonight") and not usual.is_empty(), "after that he's back to his own talk %s" % [usual])
	check(main.story.beats.calm("member", "East Hallway") == ames, "and the tray of cups can come by another time")
	await main.story.beats.beat_tray({}, {"room": "East Hallway"})
	check(ames.has_node("Tray") and ames._things.is_empty(), "with both hands on it, and no ledger")
	var book := []
	for i in 14:
		for l in main.story.chat(ames, "talk"):
			if str(l).contains("ledger"):
				book.append(l)
		ames.talks += 1
	check(book.is_empty(), "so nothing he says is about a book he isn't holding %s" % [book])
	await gone(main)

	# Shot at while he's down there
	main = await night(1)
	s = main.eggs.stringer
	ames = s.ames
	await walk_in(main)
	await create_timer(2.6).timeout
	ames.damage(1, main.player.global_position)
	await create_timer(6.0).timeout
	check(ames.provoked and not ames._body.gait.idle.begins_with("crouch"), "shot at on his knee, he's up and after you (%s)" % ames._body.gait.idle)
	check(not main.player.frozen and root.get_camera_3d().name != "StoryCut", "and the reporter isn't left standing there")
	await gone(main)

	main = await night(2)
	check(int(gs.meta.reporter) == 2 and main.eggs.stringer.body == null and not main.has_node("WetPatch"), "nobody on the floor after reporter 1")
	await gone(main)
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)

extends SceneTree
## Headless test: after the true ending the Kept are awake. More of them, tougher, faster,
## and they turn on sight. The compound leaves you weapons for it.
## Run: godot --headless --path . -s tests/test_hard_mode.gd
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
	# The briefing from earlier reporters comes up a few seconds in: wave it through
	for i in 60:
		await secs(0.1)
		if main.hud._choice_active:
			main.hud._picked.emit(0)
			await frames(5)
			break
	return main

func find(main, id: String):
	for r in main.residents:
		if r.resident_id == id:
			return r
	return null

func _initialize() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	var rec = root.get_node("Recorder")
	gs.reset_all()

	# A normal night first
	var main = await start_night(gs)
	var hall = find(main, "hall")
	check(not main.awake(), "a normal night isn't awake")
	check(hall != null and hall.fury == 1.0 and hall.threshold == 1, "the hallway member is his usual self")
	check(find(main, "hall_b") == null, "no extra Kept on a normal night")
	var normal_count: int = main._threats().size()
	main.queue_free()
	await frames(5)

	# The story ran
	gs.remember("story_printed")
	main = await start_night(gs)
	check(main.awake(), "after the story runs, the compound is awake")
	check(main._night_intro_text().contains("The Kept are awake"), "the night opens by saying so")
	hall = find(main, "hall")
	check(hall != null and hall.fury == main.AWAKE_FURY, "the Kept are faster and meaner")
	check(hall != null and hall.hp == main.AWAKE_HP and hall.down_time == main.AWAKE_DOWN_TIME, "and tougher, and quicker to get back up")
	for id in ["hall_b", "welcome", "chapel_b", "nurse_b"]:
		check(find(main, id) != null, "an extra Kept is up tonight: " + id)
	var threats: int = main._threats().size()
	check(threats >= normal_count + 4, "more of them than a normal night (%d vs %d)" % [threats, normal_count])
	var ch = find(main, "choir_a")
	check(ch != null and ch.threshold == 0, "the choir no longer waits for the founder")
	check(find(main, "founder") == null, "the founder isn't there")
	var obs = find(main, "observer")
	check(obs != null and obs.fury == 1.0 and obs.threshold == 99, "the Observer stays as he was")
	for id in ["revolver", "fire_axe", "rounds#3", "rounds#4", "lamp_oil#3"]:
		check(rec.placed.has(id), "something to fight with is placed: " + id)
	check(hall.STALK_SPEED * hall.fury < main.player.WALK_SPEED, "walking still outpaces them")

	# Turns on sight, alert or not
	gs.flags["alert"] = 0
	var p = main.player
	var to: Vector3 = hall.global_position - p.global_position
	p.global_position = hall.global_position + Vector3(0, 0, 4.5) if main._bounds["East Hallway"].has_point(hall.global_position + Vector3(0, 0.5, 4.5)) else hall.global_position + Vector3(0, 0, -4.5)
	await secs(0.6)
	check(hall.is_hostile(), "a Kept turns on you on sight, with the compound calm (%s)" % hall.state_name())

	# Stun is shorter
	hall.stagger(p.global_position)
	check(hall._timer < hall.STUN_TIME * 0.8, "a shove holds them for less time")

	# Clearing a room (with the hallway Kept put down first, so it can't catch the reporter meanwhile)
	hall.start_dead("burned")
	p.global_position = main.FOYER + Vector3(0, 0.05, 2)
	var oss: Array = main.residents.filter(func(x) -> bool: return x.bounds == main._bounds["Ossuary"])
	check(not oss.is_empty(), "the Ossuary has Kept in it")
	for x in oss:
		x.start_dead("burned")
	main._check_room_cleared(oss[0])
	var msg := ""
	for i in 80:
		await secs(0.1)
		if main.hud._message.text.contains("quiet now"):
			msg = main.hud._message.text
			break
	if msg == "":
		print("DEBUG title=", main.hud._menu_title.text, " paused=", paused, " dead=", main._dead, " busy=", main._busy, " room=", main._room, " last=", main.hud._message.text, " events=", gs.events.slice(-6).map(func(e): return e.type))
	check(msg.contains("Ossuary is quiet now"), "clearing a room says so (%s)" % msg)
	var rest: Vector2i = main.put_to_rest()
	check(rest.x == oss.size() + 1 and rest.y == threats, "counts who is put to rest (%d of %d)" % [rest.x, rest.y])
	var pm: String = main._post_mortem_text({"reporter": 3, "time": 90, "cause": "caught in Ossuary", "sent": [], "lost": [], "hits": 1, "opened": [], "night_seed": 1})
	check(pm.contains("Put to rest: %d of %d" % [rest.x, rest.y]), "the post-mortem keeps the tally")
	check(int(gs.meta.get("best_rest", 0)) == rest.x, "and remembers the best night")

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

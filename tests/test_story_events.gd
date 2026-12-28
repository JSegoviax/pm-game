extends SceneTree
## Headless test: the scripted-event runner (scripts/story_events.gd) and its data.
## Run: godot --headless --path . -s tests/test_story_events.gd
##
## The validator: every event in data/story has a known anchor, a purpose, a test file and lines
## that exist, and every line's placeholders resolve. Then the two events that moved into data,
## R04_the_bell_below and R09_the_founder_speaks, fire on 50 seeds; the Night Director's spacing,
## counting and memory; line choice; and the playtest command that fires an event by id.
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
## Waits n frames; a resident who stops the reporter to talk is answered, as a player would.
func frames_talking(main, n: int) -> void:
	for i in n:
		await physics_frame
		if main.hud.talking and i % 10 == 0:
			Input.action_press("interact"); await physics_frame; Input.action_release("interact")


func _initialize() -> void:
	var gs = root.get_node("GameState")
	var story = load("res://scripts/story_events.gd").new()
	root.add_child(story)
	await frames(2)

	# ---- the validator
	var errs: Array = story.validate()
	for e in errs:
		print("  ", e)
	check(errs.is_empty(), "the story data passes the validator (%d problems)" % errs.size())
	check(story.events.size() >= 2 and story.lines.size() >= 2, "events and lines read from data/story")
	var bad_events := [
		{"id": "X_bad", "purpose": "decorate", "anchor": {"story_room": "Attic"}, "trigger": "room_entered",
			"steps": [{"do": "say", "line": "no.such.line"}, {"do": "hold_player", "seconds": 4.0}, {"do": "dance"}],
			"test": "tests/nowhere.gd"},
		{"id": "X_" + "nobody_" + "named", "purpose": "teach", "anchor": {"alert": "uneasy"}, "trigger": "alert_raised",
			"safe_room_ok": true, "steps": [], "test": "tests/test_story_events.gd"},
	]
	var bad_lines := [{"id": "x.line", "speaker": "member", "text": "Hello {nobody}."}]
	var found: Array = story.check_data(bad_events, bad_lines)
	var joined := "\n".join(found)
	check(joined.contains("no purpose"), "the validator catches a missing purpose")
	check(joined.contains("no known anchor"), "the validator catches an unknown anchor")
	check(joined.contains("no test file"), "the validator catches a missing test file")
	check(joined.contains("isn't in the line table"), "the validator catches a line that doesn't exist")
	check(joined.contains("which nothing fills"), "the validator catches a placeholder nothing fills")
	check(joined.contains("holds the player for 4.0 s"), "the validator keeps the stick hold to 3 seconds")
	check(joined.contains("unknown step dance"), "the validator catches an unknown step")
	check(joined.contains("doesn't say why"), "a safe-room event has to say why")
	check(joined.contains("never mentions it"), "an event's test file has to name it")

	# ---- lines: the most specific matching line wins; once lines aren't repeated
	gs.reset_all()
	gs.meta.reporter = 3
	gs.meta.history = [{"rooms": ["Foyer", "Chapel"]}]
	story.lines = [
		{"id": "t.greet", "speaker": "member", "when": {}, "priority": 0, "text": "Hello."},
		{"id": "t.greet.later", "speaker": "member", "when": {"reporter_at_least": 2}, "priority": 0,
			"text": "Number {n}. Number {n_prev} stopped at the {last_room}."},
		{"id": "t.greet.urgent", "speaker": "member", "when": {"alert_at_least": "roused"}, "priority": 10, "text": "Run."},
		{"id": "t.once", "speaker": "member", "when": {}, "priority": 0, "once": true, "text": "Only once."},
	]
	check(story.line("t.greet") == "Number 3. Number 2 stopped at the Chapel.",
		"a line with more conditions met beats a plainer one, and placeholders fill (%s)" % story.line("t.greet"))
	gs.flags["alert"] = 2
	check(story.line("t.greet") == "Run.", "a higher priority beats a more specific line")
	gs.flags["alert"] = 0
	gs.meta.reporter = 1
	check(story.line("t.greet") == "Hello.", "the plain line when nothing else matches")
	check(story.line("t.once") == "Only once." and story.line("t.once") == "", "a once line is said once")
	story.queue_free()
	await frames(2)

	# ---- the Night Director inside a real night
	var scene: PackedScene = load("res://scenes/main.tscn")
	gs.reset_all(); gs.tutorial_seen = true
	gs.pending = "night"
	var main = scene.instantiate(); root.add_child(main)
	await frames(30)
	var s = main.story
	check(s != null and s.events.size() >= 2, "every night has the runner, with the events loaded")
	var log_before: int = gs.events.size()
	# The spacing tests run on test events alone: the slice's own events have their test
	s.events = []
	s._by_id = {}
	s._running = ""
	# Two test events: A spaced (90 s), B spaced and waiting for A's gap
	s.events.append({"id": "T_a", "purpose": "teach", "anchor": {"story_room": "Foyer"}, "trigger": "moment",
		"repeat": "once_per_reporter", "steps": [{"do": "flag", "key": "t_a_done"}], "test": "tests/test_story_events.gd"})
	s.events.append({"id": "T_b", "purpose": "teach", "anchor": {"story_room": "Foyer"}, "trigger": "moment",
		"repeat": "once_per_reporter", "steps": [{"do": "flag", "key": "t_b_done"}], "test": "tests/test_story_events.gd"})
	s.events.append({"id": "T_ever", "purpose": "pay_off", "anchor": {"story_room": "Foyer"}, "trigger": "moment",
		"anchor_note": "", "repeat": "once_ever", "min_gap_seconds": 0, "steps": [], "test": "tests/test_story_events.gd"})
	for e in s.events:
		s._by_id[str(e.id)] = e
	main._room = "Foyer"
	gs.night_time = 200.0
	s._last_fired_at = -1000.0
	s.trigger("moment", {"room": "Foyer", "name": "x"})
	await frames(3)
	check(gs.flags.get("t_a_done", false), "an event fires on its trigger")
	check(not gs.flags.get("t_b_done", false), "a second event inside 90 seconds waits")
	gs.night_time = 260.0
	await frames(3)
	check(not gs.flags.get("t_b_done", false), "still waiting at 60 seconds")
	gs.night_time = 291.0
	await frames(3)
	check(gs.flags.get("t_b_done", false), "the waiting event fires once the gap has passed")
	gs.flags.erase("t_a_done")
	s.trigger("moment", {"room": "Foyer", "name": "x"})
	gs.night_time = 500.0
	await frames(3)
	check(not gs.flags.get("t_a_done", false), "a once-per-reporter event doesn't fire twice in a night")
	check(s.fired_ever("T_ever") and int(gs.meta.story.ever.T_ever) == int(gs.meta.reporter),
		"a once-ever event is kept in the compound's memory")
	check(gs.flags.story_fired.has("T_a"), "tonight's fired events are kept in the night's flags (a typewriter save keeps them)")
	# Kept out of safe rooms
	s.events.append({"id": "T_safe", "purpose": "scare", "anchor": {"story_room": "Records Room"}, "trigger": "moment",
		"repeat": "recurring", "min_gap_seconds": 0, "steps": [{"do": "flag", "key": "t_safe_done"}], "test": "tests/test_story_events.gd"})
	s._by_id["T_safe"] = s.events[-1]
	main._room = "Records Room"
	s.trigger("moment", {"room": "Records Room", "name": "x"})
	await frames(3)
	check(not gs.flags.get("t_safe_done", false), "an event waits while the reporter is in a safe room")
	main._room = "East Hallway"
	await frames(3)
	check(gs.flags.get("t_safe_done", false), "and fires once they've left it")
	# Debug: fire any event by id, here and now
	gs.flags.erase("t_a_done")
	check(s.debug_fire("T_a"), "the playtest command fires an event by id")
	await frames(3)
	check(gs.flags.get("t_a_done", false), "even one already fired tonight")
	check(not main.story.events.any(func(e) -> bool: return e.steps.any(func(st) -> bool: return str(st.get("do", "")) == "save")),
		"no event has a save step")
	main.queue_free(); await frames(3)

	# ---- R04 and R09 on 50 seeds: opening the Records Room rings the bell, opening the Infirmary
	# brings the founder on the speakers, every night
	# R06's member talks over the action now (v0.9.36), each line held for its reading time; on 50
	# nights that's minutes of waiting, so his lines move on quickly here
	load("res://scripts/main.gd").bark_pace = 0.15
	var r04 := 0
	var r09 := 0
	var bell_seen := 0
	var guest_seen := 0
	for k in 50:
		gs.reset_all(); gs.tutorial_seen = true
		gs.force_seed = 1000 + k * 7919
		gs.pending = "night"
		paused = false
		main = scene.instantiate(); root.add_child(main)
		for w in 900:   # the night is built behind its card
			if main._started: break
			await physics_frame
		await frames(12)
		main.eggs.stringer.skip()
		main.player.global_position = main.RECORDS + Vector3(0, 0.05, 0)
		main._update_camera(true)
		await frames_talking(main, 150)   # the 1.2 s wait, at 60 frames a second
		if main.story.fired_tonight("R04_the_bell_below"):
			r04 += 1
		if gs.events.any(func(e) -> bool: return e.type == "message" and str(e.text).contains("a bell rings once")):
			bell_seen += 1
		main.player.global_position = main.INFIRMARY + Vector3(0, 0.05, 0)
		main._update_camera(true)
		# Leaving the Records Room Uneasy also sets off R06 (package 4), and R09 waits its turn
		# behind it: up to 20 seconds
		for w in 1200:
			if gs.events.any(func(e) -> bool: return e.type == "message" and str(e.text).contains("found our kitchen")):
				break
			await frames_talking(main, 1)
		if main.story.fired_tonight("R09_the_founder_speaks"):
			r09 += 1
		if gs.events.any(func(e) -> bool: return e.type == "message" and str(e.text).contains("found our kitchen")):
			guest_seen += 1
		main.queue_free(); await frames(2)
	load("res://scripts/main.gd").bark_pace = 1.0
	check(r04 == 50 and bell_seen == 50, "R04 fires and the bell line shows on all 50 seeds (%d, %d)" % [r04, bell_seen])
	check(r09 == 50 and guest_seen == 50, "R09 fires and the founder's line shows on all 50 seeds (%d, %d)" % [r09, guest_seen])
	check(gs.alert() == 2, "the compound is Roused after both")

	gs.reset_all()
	print("DONE: %d failed" % fails)
	quit(1 if fails > 0 else 0)

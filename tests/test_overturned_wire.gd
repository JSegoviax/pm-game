extends SceneTree
## Headless test: the typewriter in the compound turned over (Jaime, 26 Dec: "I'm upside down but I
## have nothing to send back? Very odd"). The notebook and what the office has come along when it
## turns; there's always COMPOUND IS UPSIDE DOWN STOP to send, and Frank asks about the tonic; what's
## sent from in there counts for the story, and what never is goes to the story's next reporter.
## Run: godot --headless --path . -s tests/test_overturned_wire.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func start_night() -> Node:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started and not main.overturned.turning: break
		await create_timer(0.02).timeout
	main._tut_step = -1
	paused = false
	return main

func end(main) -> void:
	paused = false
	main.queue_free()
	await frames(5)

## Works through the menu that's up and the ones after it: [title, subtitle] of each.
func answer(main, picks: Array) -> Array:
	var seen := []
	for pick in picks:
		for i in 300:
			if main.hud._choice_active: break
			await process_frame
		await frames(3)
		seen.append([main.hud._menu_title.text, main.hud._menu_base_sub if main.hud._menu_base_sub != "" else main.hud._menu_sub.text, main.hud._options.duplicate()])
		main.hud._picked.emit(pick)
		await frames(3)
	return seen


func _initialize() -> void:
	await process_frame
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()
	# A story night: one thing sent, two still in the notebook, one of them holding a code
	gs.meta.reporter = 2
	gs.new_night()
	gs.add_lead("lead_ledger")
	gs.send_leads()
	gs.add_lead("lead_code")
	gs.add_lead("lead_trial")
	var code: String = gs.fact("cabinet_code")
	gs.begin_mode("overturned", true)
	check(gs.is_sent("lead_ledger"), "what the office has comes along when the compound turns")
	check(gs.story_meta().get("notebook", {}).get("leads", []) == ["lead_code", "lead_trial"], "and the story keeps a copy of what's unsent")
	gs.pending = "night"
	var main = await start_night()
	check(gs.leads.has("lead_code") and gs.leads.has("lead_trial") and not gs.leads.has("lead_ledger"), "the notebook is still in the reporter's hand %s" % [gs.leads])
	check(gs.lead_text("lead_code", "words").contains(code), "with the code it was found with")
	check(int(gs.meta.reporter) == 3, "the same reporter")
	var lying: Array = main.interactables.filter(func(e) -> bool: return e.has("lead")).map(func(e) -> String: return str(e.item))
	check(not lying.has("lead_trial") and not lying.has("lead_code"), "and none of it lies about to be found twice")

	# The typewriter: the leads and the news go together, and the office answers
	main._save_prompt()
	var seen: Array = await answer(main, [0, 0, 0])
	check(str(seen[0][2][0]) == "Send evidence home (2)" and str(seen[0][1]).contains("the compound is upside down"), "ready to send: the leads, and that the compound is upside down (%s)" % str(seen[0][1]).get_slice("\n", 0))
	check(str(seen[1][0]) == "Dispatch sent" and str(seen[1][1]).contains("COMPOUND IS UPSIDE DOWN STOP"), "the wire says COMPOUND IS UPSIDE DOWN STOP")
	check(str(seen[2][0]) == "The Courier, by wire" and str(seen[2][1]).contains("DRINKING THE TONIC"), "Frank asks if they've been drinking the tonic")
	await frames(5)
	check(not paused and not main._busy, "and the night goes on")
	var st: Dictionary = gs.story_meta()
	check((st.sent as Array).has("lead_trial") and (st.sent as Array).has("lead_code") and str(st.facts.get("cabinet_code", "")) == code, "what's sent from in here counts for the story too")
	check(not st.has("notebook"), "so nothing is left over for its next reporter")

	# Once a night; then the typewriter says so
	main._save_prompt()
	seen = await answer(main, [-1])
	check(str(seen[0][2][0]) == "Pause the night" and str(seen[0][1]).contains("The office knows"), "it goes once a night, and the typewriter says so")
	await frames(5)
	# With nothing else to send, there's still that
	gs.flags.erase("wired_upside_down")
	main._save_prompt()
	seen = await answer(main, [0, 0, 0])
	check(str(seen[0][2][0]) == "Send word home" and str(seen[2][1]).contains("SO I HAVE HEARD"), "with an empty notebook there's still that to send, and the office has heard it before")
	check(gs.briefing_notes().has("The whole compound is upside down, or so the wire says."), "the office tells the next one")
	await end(main)

	# Never sent: the story's next reporter has it
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()
	gs.meta.reporter = 1
	gs.new_night()
	gs.add_lead("lead_batch")
	gs.begin_mode("overturned", true)
	gs.back_to_story()
	gs.new_night()
	check(gs.leads == ["lead_batch"] and not gs.meta.has("notebook"), "what was never sent goes to the story's next reporter %s" % [gs.leads])
	# Quitting a night keeps nothing: the notebook only comes along when the compound turns over
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.begin_mode("overturned")
	check(not gs.meta.has("notebook"), "going back in from the title carries nothing")

	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

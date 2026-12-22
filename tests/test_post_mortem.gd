extends SceneTree
## Headless test: the post-mortem tells the story (X02, v0.9.31).
## Run: godot --headless --path . -s tests/test_post_mortem.gd
##
## The post-mortem is two pages from the office. Tonight: who went missing, where and at what time
## by the office's clock, what reached the office and what each piece showed, what went with
## them (and that the next reporter may find it), what's left open. The story so far: what
## everything sent home adds up to (tying leads together), the still-unknown questions (where to
## look, never a puzzle's answer), the board, the reporters lost. A page too long for the screen
## is split, never cut. "Compound explored" counts tonight's rooms only.
var fails := 0
var gs
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const DECK := Vector2(426, 266)
const SMALL := Vector2(320, 240)


func _initialize() -> void:
	gs = root.get_node("GameState")
	load("res://scripts/story_events.gd").muted = true
	gs.reset_all(); gs.tutorial_seen = true
	gs.meta.reporter = 3
	gs.meta.history = [
		{"reporter": 1, "time": 252.0, "cause": "caught in Chapel", "rooms": ["Foyer", "Chapel"]},
		{"reporter": 2, "time": 400.0, "cause": "caught in Infirmary", "rooms": ["Foyer"]},
		{"reporter": 3, "time": 600.0, "cause": "caught in Records Room", "rooms": ["Foyer"]},
	]
	gs.meta.sent = ["lead_ledger", "lead_benefactors"]   # sent home on earlier nights
	gs.save_meta()
	gs.force_seed = 645907682
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(5)
	var me: String = gs.reporter_name()
	check(int(gs.meta.reporter) == 4 and me != "", "reporter four is in (%s)" % me)

	# ---- tonight: two leads sent, one still in the pocket, a pipe in hand, a door left open
	gs.add_lead("lead_batch")
	gs.add_lead("lead_trial")
	gs.send_leads()
	gs.add_lead("lead_code")
	gs.add_item("pipe")
	gs.log_event("opened", {"what": "the basement gate"})
	gs.night_time = 22 * 60 + 6
	var summary: Dictionary = gs.end_night("caught in Boathouse")
	var pages: Array = main._post_mortem_pages(summary)
	check(pages.size() == 2 and pages[0].title == "POST-MORTEM" and pages[1].title == "THE STORY SO FAR", "two pages: tonight, then the story so far")
	var p1 := "\n".join(pages[0].blocks)
	var p2 := "\n".join(pages[1].blocks)
	print(p1 + "\n----\n" + p2)
	check(p1.begins_with("%s went missing in the Boathouse at 11:52 P.M.: 22 minutes by our clock, none by theirs." % me), "who and where, the stopped clock, and how long the office says it was")
	check(p1.contains("What went well: Batch label and Consent form reached the office."), "what reached the office tonight")
	check(p1.contains("- The tonic is bottled here in two grades") and p1.contains("- Perennial Biosciences is testing the tonic on members"), "and what each piece showed")
	check(p1.contains("What didn't: Note with numbers never left their pocket."), "what never left their pocket")
	check(p1.contains("On them when they went missing: Lead Pipe.") and p1.contains("Whoever goes in next may find them, somewhere below."), "what went with them, and that the next reporter may find it")
	check(p1.contains("Action item for the next reporter: find a typewriter"), "one action item that fits the night")
	check(p1.contains("Left open for the next reporter: the basement gate."), "what's left open")
	check(not p1.contains("Recommended"), "no drop-in line on a night without one")
	var all: String = main._post_mortem_text(summary)
	check(not all.contains(gs.fact("cabinet_code")), "no puzzle answer: the cabinet's code isn't in the post-mortem")

	# ---- the story so far ties what every reporter sent together
	check(p2.contains("pieced together from 4 reporters:"), "it counts the reporters")
	check(p2.contains("- The tonic comes in two grades. The one drawn by hand goes to the members who give the most."), "it ties tonight's batch label to an earlier night's benefactor roll")
	check(p2.contains("- The members pay huge sums") and not p2.contains("- The biggest givers"), "and tells each lead once")
	check(p2.contains("its own consent form says it makes them obedient"), "the trial")
	check(p2.contains("Still unknown:\n- Someone below has been recording the trial.") and p2.contains("- Who is the man they call Father?"), "two still-unknown questions, the board's first")
	check(not p2.contains("What does the tonic do"), "and not one the office has answered")
	check(p2.contains("Half a trial is a libel suit"), "and the editor's note on what comes next")
	check(p2.contains("Lost in the compound so far:") and p2.contains(me) and p2.contains(gs.reporter_name(1)), "the reporters lost, by name")
	check(p1.contains("Night seed 645907682"), "the night's seed")

	# ---- explored: tonight's rooms only, never past 100% before every room is walked
	var rooms: Array = main._bounds.keys()
	for k in gs.meta.world.keys():
		if str(k).begins_with("seen_"):
			gs.meta.world.erase(k)
	for i in 300:
		gs.remember("seen_some_other_nights_room_%d" % i)
	check(main.eggs.explored(rooms) == 0.0, "rooms from other nights don't count (it was 103.60% on the Deck)")
	gs.remember("seen_" + str(rooms[0]).to_snake_case())
	check(main.eggs.explored(rooms) > 0.0 and main.eggs.explored(rooms) < 100.0, "one room walked: %.2f%%" % main.eggs.explored(rooms))
	for r in rooms:
		gs.remember("seen_" + str(r).to_snake_case())
	var pct: float = main.eggs.explored(rooms)
	check(pct >= 100.0, "every room walked: %.2f%%" % pct)
	var t2: String = main._post_mortem_text(summary)
	check(t2.contains("Compound explored: %.2f%%" % pct) and (pct == 100.0 or t2.contains("more than the plans show")), "past 100%% says why")

	# ---- an old summary (names only) still says what the leads showed
	var old := summary.duplicate()
	old.erase("sent_ids")
	check(main._post_mortem_text(old).contains("- Perennial Biosciences is testing"), "an old summary without lead ids still gets them")

	# ---- the drop-in, the first time
	gs.flags["egg_drop_in_first"] = true
	check(main._post_mortem_text(summary).contains("They jumped down onto a Kept on the Basement Stairs. Recommended."), "the drop-in says what happened, the night it happens")
	gs.flags.erase("egg_drop_in_first")

	# ---- everything sent: the whole story, and pages that fit
	for id in gs.LEADS:
		if not gs.meta.sent.has(id):
			gs.meta.sent.append(id)
	var full: Dictionary = summary.duplicate()
	full.sent_ids = gs.LEADS.keys()
	full.sent = full.sent_ids.map(func(id) -> String: return gs.item_name(id))
	var fp: Array = main._post_mortem_pages(full)
	var f2 := "\n".join(fp[1].blocks)
	print(f2)
	check(f2.contains("His face hasn't changed since, and his voice is on a tape from last month."), "who he is, from all three proofs")
	check(f2.contains("Subject 12 on the tapes is T. Garrow"), "the tapes tie back to Tom Garrow")
	check(f2.contains("Now get the man himself on the record."), "and the note says what comes next")
	check(f2.contains("- The tapes stop at week nine. Where is Tom Garrow now?") and not f2.contains("Who is the man"), "only questions that are still open")
	for scr in [DECK, SMALL]:
		for set in [pages, fp]:
			for p in set:
				var shown: Array = main._fit_page(p.title, p.blocks, ["Send the next reporter"], scr)
				if set == pages and scr == DECK:
					check(shown.size() == 1, "%s: one screen on the Deck on an ordinary night" % p.title)
				check(shown.all(func(t) -> bool: return main.hud.page_fits(p.title, t, ["Send the next reporter"], scr)),
					"%s fits at %dx%d on %d screen(s)" % [p.title, scr.x, scr.y, shown.size()])
				var words := "\n".join(main._trim_blocks(p.blocks)).replace("\n", " ").split(" ", false)
				var back := "\n".join(shown).replace("\n", " ").split(" ", false)
				check(words == back, "%s: no words lost in the split" % p.title)

	# ---- shown in the game: page by page, then the last page's option
	var seen := []
	var done := [false]
	var run := func() -> void:
		await main._show_pages(pages, ["Send the next reporter"])
		done[0] = true
	run.call()
	for i in 60 * 20:
		await physics_frame
		if done[0]: break
		if main.hud._choice_active and main.hud._arm <= 0:
			seen.append([main.hud._menu_title.text, main.hud._options.duplicate()])
			Input.action_press("interact"); await physics_frame; await physics_frame; Input.action_release("interact")
			await frames(3)
	print(seen)
	check(done[0] and seen.size() >= 2, "the pages are shown one after another (%d)" % seen.size())
	check(not seen.is_empty() and seen[0][0] == "POST-MORTEM" and (seen[0][1] == ["Read the file"] or seen[0][1] == ["Read on"]), "the first page leads on")
	check(not seen.is_empty() and seen[-1][0] == "THE STORY SO FAR" and seen[-1][1] == ["Send the next reporter"], "the last one sends the next reporter")

	main.queue_free(); await frames(3)
	gs.reset_all()
	print("\n%s: %d failed" % ["OK" if fails == 0 else "FAILED", fails])
	quit(1 if fails > 0 else 0)

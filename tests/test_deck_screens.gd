extends SceneTree
## Headless test: the title and the "Before you left" screen on the Steam Deck. The title is laid
## out again when the screen changes size while it's up (the Deck can start a game on a bigger
## screen and then hand it 1280x800), and every option fits. The briefing tells the earlier
## reporters' findings in plain sentences, without the telegrams' capitals and STOPs.
## Run: godot --headless --path . -s tests/test_deck_screens.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame


## The title's name, tagline and options sit down the left, clear of the picture, and the options show.
func _title_fits(hud, what: String) -> void:
	var scr: Vector2 = root.get_visible_rect().size
	var left: float = hud._menu_title.position.x
	check(absf(left - scr.x * 0.05) <= 1.0, "%s: the name starts at the left margin (%.0f of %.0f)" % [what, left, scr.x])
	var sub: Rect2 = hud._menu_sub.get_rect()
	check(absf(sub.position.x - left - 2.0) <= 1.0 and sub.end.x <= scr.x * 0.62, "%s: the tagline is under it, clear of the picture" % what)
	var words: float = sub.position.y + hud._menu_sub.get_line_count() * 11.0   # the box can be taller than its words
	check(words <= hud._menu_layout.y + 1.0 and hud._menu_title.position.y >= 0.0, "%s: the tagline ends above the options (%.0f, %.0f)" % [what, words, hud._menu_layout.y])
	var n: int = hud._options.size()
	# 320x240 (a 4:3 screen) has room for 7 and scrolls to the 8th; the Deck's 426x266 shows all
	var want := n if scr.y >= 266.0 else mini(n, 7)
	check(hud._menu_fit >= want, "%s: %d of the %d options show at once (%d)" % [what, want, n, hud._menu_fit])
	var last_y: float = hud._menu_layout.y + (hud._menu_fit - 1) * 12.0 + 11.0
	check(last_y <= hud._menu_layout.help_y and hud._menu_layout.help_y + 12.0 <= scr.y,
		"%s: the last option and the help line are on screen (%.0f, %.0f of %.0f)" % [what, last_y, hud._menu_layout.help_y, scr.y])
	for r in hud._menu_rows:
		if r.visible:
			check(r.position.x >= 0.0 and r.position.x + r.size.x <= scr.x, "%s: '%s' is inside the screen" % [what, r.text])


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")

	# ---- the plain sentences
	for id in gs.LEADS:
		var lead: Dictionary = gs.LEADS[id]
		check(lead.has("said"), "%s has a plain sentence" % id)
		var said := str(lead.get("said", ""))
		check(not said.contains("STOP") and said != said.to_upper() and said.ends_with("."),
			"%s reads as a sentence: %s" % [id, said])
		var tele: String = str(lead.words).replace("{cabinet_code}", "401") + " STOP"
		check(gs.said_for(tele) == said.replace("{cabinet_code}", "401"),
			"an old telegram for %s reads back as its sentence" % id)
	check(gs.said_for("CONSENT FORMS SIGNED BY TRIAL SUBJECTS STOP") == "Consent forms signed by trial subjects.",
		"a telegram from no known lead is put in sentence case without its STOP")

	gs.reset_all()
	gs.meta.reporter = 1
	gs.meta.facts["cabinet_code"] = "401"
	gs.meta.dispatches.append({"reporter": 1, "header": "", "lines": [
		"RECORDS ROOM CABINET PADLOCK CODE IS 401 STOP", "TONIC BOTTLED HERE IN TWO GRADES STOP"]})
	gs.leads.assign(["lead_roadmap", "lead_founding"])
	var sent: Array = gs.send_leads()
	check(sent.size() == 3 and str(sent[1]).ends_with(" STOP"), "the typewriter still sends telegrams")
	check(gs.meta.dispatches[-1].get("ids", []) == ["lead_roadmap", "lead_founding"], "a dispatch keeps the leads it sent")
	var notes: Array = gs.briefing_notes()
	check(notes == [
		"The Records Room cabinet's padlock code is 401.",
		"The tonic is bottled here, in two grades.",
		"The tonic's planners list obedience as a known issue.",
		"Father Silas Ashgrove founded the Fellowship in 1931."], "the briefing reads every finding in order:\n%s" % "\n".join(notes))
	check(str(gs.briefing()[-1]).ends_with(" STOP"), "the telegrams themselves are kept (the Founder reads one out word for word)")

	# ---- the title on the Deck, opened on a 1920x1080 screen that becomes 1280x800
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.meta.reporter = 3
	gs.meta["endings"] = {"expose": true}
	gs.meta.world["story_printed"] = true
	gs.save_meta()
	gs.pending = ""
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(30)
	var hud = main.hud
	check(hud._choice_active and hud._menu_big, "the title is up")
	check(hud._options.size() == 10, "after an ending the title has 10 options: %s" % str(hud._options))
	_title_fits(hud, "as opened")
	# The screen changes size while the title is up (headless, the picture stays 320x240, so the
	# title is knocked out of place by hand): it's laid out again for the screen it's on.
	# tests/render_title_deck.gd takes the real pictures at 1280x800.
	hud._menu_title.position.x += 120.0
	hud._menu_sub.position.x += 120.0
	root.size_changed.emit()
	await frames(3)
	_title_fits(hud, "after the screen changed size")

	# ---- the briefing at 1280x800: one finding to a line, all of it showing, inside the screen
	for id in ["lead_trial", "lead_tapes", "lead_shipping", "lead_congregation", "lead_benefactors", "lead_ledger"]:
		gs.leads.append(id)
	gs.send_leads()
	gs.meta.reporter = 34
	var text: String = main.briefing_text("The board at the office: Consent forms, in. Trial tapes, in. Who he is, in.")
	check(not text.contains("STOP") and text.contains("\n- The church takes in huge donations, all marked for the Work."),
		"the findings are plain sentences, one to a line:\n%s" % text)
	var hud2 = load("res://scripts/hud.gd").new()
	root.add_child(hud2)
	await frames(2)
	hud2.choose("Before you left", ["Go in"], false, text)
	await frames(4)
	var sub: Label = hud2._menu_sub
	check(sub.max_lines_visible < 0 or sub.get_line_count() <= sub.max_lines_visible,
		"the whole briefing shows (%d lines, room for %d)" % [sub.get_line_count(), sub.max_lines_visible])
	check(text.contains("- Twelve crates of tonic go out across the city this week.") and text.ends_with("Who he is, in."),
		"the latest findings and the board are on it")
	_inside(hud2, "the briefing")
	hud2._picked.emit(0)
	await frames(2)

	# ---- the Debug menu keeps its size when a switch flips or a screenshot is saved
	var opts := func(on: bool) -> Array:
		return ["Save a screenshot", "Unlimited rounds and shells: " + ("ON" if on else "OFF"), "Send the Keeper now", "Close"]
	var base := "For playtesting. Every run report records which switches were on."
	hud2.choose("Debug", opts.call(false), true, base)
	await frames(3)
	var first: Rect2 = hud2._menu_panel.get_rect()
	var rows_y: float = hud2._menu_layout.y
	for step in [[true, base, "the switch flipped on"], [false, base, "the switch flipped off"],
			[false, "Screenshot saved in PMLogs (Home > PMLogs on the Deck).", "a screenshot saved"]]:
		hud2._picked.emit(0)
		await frames(2)
		hud2.choose("Debug", opts.call(step[0]), true, step[1])
		await frames(3)
		check(hud2._menu_panel.get_rect() == first and hud2._menu_layout.y == rows_y,
			"the Debug menu keeps its size and place after %s (%s, was %s)" % [step[2], hud2._menu_panel.get_rect(), first])
	check(hud2._menu_sub.max_lines_visible < 0 or hud2._menu_sub.get_line_count() <= hud2._menu_sub.max_lines_visible,
		"the screenshot note shows whole")
	hud2._picked.emit(0)
	await frames(2)
	# A switch opened fresh in either state is as wide
	hud2.choose("Switches", ["Lamp: ON", "Close"], true)
	await frames(3)
	var w_on: float = hud2._menu_panel.size.x
	hud2._picked.emit(0)
	await frames(2)
	hud2.choose("Other", ["X"], true)
	hud2._picked.emit(0)
	await frames(2)
	hud2.choose("Switches", ["Lamp: OFF", "Close"], true)
	await frames(3)
	check(hud2._menu_panel.size.x == w_on, "a switch's menu is as wide ON as OFF")
	hud2._picked.emit(0)
	await frames(2)

	print("deck screens: %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _inside(hud, what: String) -> void:
	var scr: Vector2 = root.get_visible_rect().size
	var panel: Control = hud._menu_panel
	check(panel.position.x >= 0.0 and panel.position.x + panel.size.x <= scr.x and panel.position.y >= 0.0 \
		and panel.position.y + panel.size.y <= scr.y, "%s: the panel is inside the screen (%s in %s)" % [what, panel.get_rect(), scr])

extends SceneTree
## Headless test: lines at the bottom of the screen are timed by their length, a long line that
## hasn't been read yet isn't cut off by the next one, and the lines for things the player can
## see and hear happen (a Kept going down, getting up) are said once a night.
## Run: godot --headless --path . -s tests/test_messages.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	await frames(30)
	var hud = main.hud
	# Let the night's own opening lines (the board waits its turn) finish first
	var quiet := 0.0
	var waited := 0.0
	while quiet < 1.5 and waited < 40.0:
		await create_timer(0.25).timeout
		waited += 0.25
		quiet = quiet + 0.25 if hud._message_t <= 0.0 and waited > 5.0 else 0.0
	hud.show_message("")

	var long := "A chain as thick as your wrist, and new. It's hooked on the far side, out of reach."
	var short := "Click. Empty."
	check(hud.read_time(long) > 5.0 and hud.read_time(short) < 2.0, "a long line needs longer than a short one (%.1f s, %.1f s)" % [hud.read_time(long), hud.read_time(short)])

	# Timed by length: asking for two seconds still gives a long line its reading time
	hud.show_message(long, 2.0)
	check(hud._message_t >= hud.read_time(long) - 0.01, "a long line stays for as long as it takes to read (%.1f s)" % hud._message_t)
	hud.show_message("")
	hud.show_message(short, 2.5)
	check(is_equal_approx(hud._message_t, 2.5), "a short line keeps the time it was given")
	hud.show_message("")
	check(hud._message.text == "" and hud.held_text() == "", "clearing the line clears everything")

	# A long line that hasn't been read stays when the next arrives
	hud.show_message(long, 4.0)
	await create_timer(1.0).timeout
	hud.show_message(short, 1.5)
	check(hud._message.text == short, "the new line shows at once")
	check(hud.held_text() == long, "and the long line stays above it to be finished")
	await create_timer(2.2).timeout
	check(hud._message.text == long and hud.held_text() == "", "when the short line goes, the long one is still there")
	await create_timer(hud.read_time(long) - 3.2 + 0.3).timeout
	check(hud._message.text == "" and hud.held_text() == "", "and it goes once it's had its reading time (%s / %.2f)" % [hud._message.text.left(12), hud._message_t])

	# A line that has been read is replaced as before
	hud.show_message(long, 9.0)
	await create_timer(hud.read_time(long) + 0.2).timeout
	hud.show_message(short, 1.5)
	check(hud.held_text() == "", "a line that's had its time is simply replaced")
	hud.show_message("")

	# Short lines never pile up
	hud.show_message("You can't carry any more.", 2.5)
	hud.show_message(short, 1.5)
	check(hud.held_text() == "" and hud._message.text == short, "a short line is replaced at once")
	hud.show_message("")

	# Too much to show at once: the newest wins
	var longer := "FELLOWSHIP OF THE QUIET HOUR. FOUNDED 1931 BY FATHER SILAS ASHGROVE. HE WILL KEEP US. A second sentence makes this line very long indeed."
	hud.show_message(long, 4.0)
	hud.show_message(longer, 4.0)
	check(hud.held_text() == "" and hud._message.text == longer, "two long lines that won't fit together: the new one replaces the old")
	hud.show_message("")

	# Dialogue (which waits for a button) has the screen to itself
	hud.show_message(long, 4.0)
	hud.show_message("He looks at you.", 0.0)
	check(hud.held_text() == "", "a line of dialogue has the screen to itself")
	hud.show_message("")

	# A line kept at the top of the screen, out of the reporter's way, and a tip that comes up there
	# while it's still being read (the Monitor Room): neither covers the other
	var tip := "The water carries it. Get him to stand in it, then throw a switch: [{interact}] at the wall."
	for what in ["a tip", "a place's name"]:
		hud.show_message(long, 6.0)
		hud.show_message("You can't carry any more.", 5.0)
		hud._held_up = true
		hud._held_top = hud.HELD_TOP
		await frames(3)
		check(hud.held_text() == long and hud._held_band.visible, "the long line is kept at the top of the screen")
		if what == "a tip":
			hud.flash_hint(tip, 5.0)
		else:
			hud.show_place("Atlas Springs", "Before it was theirs")
		await frames(5)
		var kept: Rect2 = hud._held_band.get_global_rect()
		var over: Control = hud._hint if what == "a tip" else hud._place_line
		var taken := Rect2(0, over.global_position.y, 320, over.get_minimum_size().y)
		check(over.text != "" and hud.held_text() == long and not kept.intersects(taken) and kept.end.y < 150.0,
			"%s that comes up then has its own place (%s, %s)" % [what, taken, kept])
		hud.flash_hint("", 0.0)
		hud.show_message("")
		await frames(3)

	# ---- said once a night
	var r = null
	for x in main.residents:
		if is_instance_valid(x) and x.can_finish() and x.get("resident_id") != null:
			r = x
			break
	check(r != null, "there's a Kept to test with")
	gs.meta["hint_finish"] = true
	var before: int = gs.events.filter(func(e) -> bool: return e.type == "message").size()
	main._on_resident_down(r)
	var said: int = gs.events.filter(func(e) -> bool: return e.type == "message").size()
	check(said == before + 1 and hud._message.text.contains("goes down"), "the first Kept to go down tonight gets its line")
	hud.show_message("")
	main._on_resident_down(r)
	check(gs.events.filter(func(e) -> bool: return e.type == "message").size() == said and hud._message.text == "",
		"after that the fall says it: no line")
	check(gs.events.filter(func(e) -> bool: return e.type == "resident_down").size() == 2, "the night's record still has both")
	gs.flags.clear()
	main._on_resident_down(r)
	check(hud._message.text.contains("goes down"), "a new night says it once again")
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

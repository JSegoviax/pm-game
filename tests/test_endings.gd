extends SceneTree
## Headless test: the endings' front page and credits, and the record of endings found.
## Run: godot --headless --path . -s tests/test_endings.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func press_key() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	var u := InputEventKey.new()
	u.keycode = KEY_E
	u.pressed = false
	Input.parse_input_event(u)
	await frames(2)

func texts(n: Node) -> Array:
	var out := []
	for c in n.find_children("*", "Label", true, false):
		if c.is_visible_in_tree():
			out.append(c.text)
	return out

func wait_for(n: Node, text: String, limit := 900) -> bool:
	for i in limit:
		for t in texts(n):
			if text in t:
				return true
		await process_frame
	return false

func _initialize() -> void:
	var gs = root.get_node("GameState")
	gs.reset_all()
	var E = load("res://scripts/endings.gd")
	check(E.title_line() == "", "no endings line on the title before any ending")
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(20)
	main._tut_step = -1

	# A history of reporters for the credits to remember
	gs.meta.history = [
		{"reporter": 1, "time": 252.0, "cause": "caught in Chapel"},
		{"reporter": 2, "time": 61.0, "cause": "caught in Dormitory"},
	]
	gs.meta.reporter = 3
	var lines: Array = E.reporter_lines()
	check(lines.size() == 2 and gs.reporter_name(1) in lines[0] and "Chapel" in lines[0] and "4:12" in lines[0], "credits list each reporter: %s" % [lines])

	# The false ending: his front page, then the night goes on
	main._ending_his_story()
	check(await wait_for(main.endings, "THE COURIER"), "his ending shows the Courier's front page")
	check("FOUNDER OF 1931 ALIVE AND WELL" in texts(main.endings), "with his headline")
	check(gs.meta.endings.has("his_story"), "his ending is recorded as found")
	check(E.title_line() == "Endings found: 1 of %d" % E.ENDINGS.size(), "title counts it: %s" % E.title_line())
	await create_timer(3.0).timeout
	await press_key()
	check(await wait_for(main.hud, "POST-MORTEM", 600), "after his front page, the post-mortem")
	check(not E.found().has("expose"), "the true ending isn't counted yet")
	main.hud._picked.emit(0)   # dismiss the post-mortem (the scene reload fails harmlessly in tests)
	await frames(10)

	# The true ending: front page, then the credits
	main._dead = false
	main._ending_expose()
	check(await wait_for(main.endings, "TONIC TRIAL"), "the true ending shows its front page")
	check(gs.world("story_printed"), "the compound remembers the story ran")
	check(E.title_line() == "Endings found: 2 of %d" % E.ENDINGS.size(), "title counts both endings")
	await create_timer(3.0).timeout
	await press_key()
	check(await wait_for(main.endings, "THE REPORTERS", 900), "the credits roll after the front page")
	check(await wait_for(main.endings, gs.reporter_name(2), 300), "the credits name the reporters")
	var rolled: Array = texts(main.endings)
	check(rolled.has("SPECIAL THANKS") and rolled.has("charmingtoad") and rolled.has("Everdred"), "and thank charmingtoad and Everdred")
	Input.action_press("interact")
	var done := await wait_for(main.endings, "Press any button", 6000)
	Input.action_release("interact")
	check(done, "the credits reach the end")
	await create_timer(1.2).timeout
	await press_key()
	await create_timer(1.2).timeout
	check(texts(main.endings).is_empty(), "credits close on a button")
	# The last page of the file (scripts/easter_eggs.gd): the post-mortem, with a photograph
	check(await wait_for(main.hud, "Photo on file", 600), "then the file's last page, with its photograph")
	main.hud._picked.emit(0)
	await frames(10)
	check(not paused, "the game isn't left paused")

	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(fails)

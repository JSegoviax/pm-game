extends SceneTree
## Headless test: the Controls page opens from the title, from Settings and from the pause menu,
## Back goes back to whichever it was, and it names what's in the player's hands: keys, a
## controller's buttons or the web build's on-screen ones.
## Run: godot --headless --path . -s tests/test_controls_page.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func tap(a: String) -> void:
	Input.action_press(a); await frames(3); Input.action_release(a); await frames(3)

var hud

func pick(option: String) -> void:
	hud._sel = hud._options.find(option)
	check(hud._sel >= 0, "%s offers %s" % [hud._menu_title.text, option])
	hud._refresh_menu()
	await tap("interact")
	await frames(5)

func title() -> String:
	return hud._menu_title.text if hud._choice_active else ""

## None of the page is cut off: it all fits over the Back row.
func whole(what: String) -> void:
	var need: int = hud._menu_sub.get_line_count()
	check(hud._menu_sub.max_lines_visible >= need, "%s: every line shows (%d of %d)" % [what, hud._menu_sub.max_lines_visible, need])


func _initialize() -> void:
	var gs = root.get_node("GameState")
	var kept: Dictionary = gs.settings.duplicate(true)
	gs.reset_all()
	gs.pending = ""
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(40)
	hud = main.hud
	hud.pad = false
	check(title() == "P.M.", "the title is up")
	var o: Array = hud._options
	check(o.find("Controls") > 0 and o.find("Controls") < o.find("Settings"), "Controls is on the title, before Settings (%s)" % str(o))

	# From the title, on a keyboard
	await pick("Controls")
	check(title() == "Controls", "it opens the Controls page")
	var t: String = hud._menu_sub.text
	for want in ["W, A, S, D", "arrow", "Turn your aim", "Tank controls are in Settings", "Hold Shift", "E", "Tab", "Q / Right-click", "Left-click", "Map:  M", "Pause:  Esc", "medicine you carry:  H"]:
		check(t.contains(want), "a keyboard is told \"%s\"" % want)
	check(not t.contains("stick") and not t.contains("Quick turn") and not t.contains("{"), "and nothing about sticks")
	whole("keyboard")
	await tap("cancel"); await frames(5)
	check(title() == "P.M.", "Esc goes back to the title")

	# From Settings, and back to Settings
	await pick("Settings")
	check(title() == "Settings" and hud._options[0] == "Controls", "Controls is the first thing in Settings")
	check(hud._menu_help.text.contains("Select") and not hud._menu_help.text.contains("Change"), "on Controls the help line says Select (%s)" % hud._menu_help.text)
	var before: Dictionary = gs.settings.duplicate(true)
	await tap("turn_right"); await tap("turn_left")
	check(gs.settings == before, "left and right on Controls change no setting")
	await pick("Controls")
	check(title() == "Controls", "it opens the page")
	await pick("Back")
	check(title() == "Settings" and hud._sel == 0, "Back goes back to Settings, on Controls")
	check(gs.settings == before, "and no setting has changed")
	await tap("move_back"); await tap("turn_left")
	check(hud._menu_help.text.contains("Change"), "on a setting it says Change")
	check(int(gs.settings.master) == int(before.master) - 1, "the row under it is the volume, and turns down")
	await pick("Back")
	check(title() == "P.M.", "and Settings' Back is still the title")

	# Tank controls, picked in Settings
	gs.settings.direct_keys = false
	await pick("Controls")
	t = hud._menu_sub.text
	for want in ["Walk forward / back:  W/S", "Turn:  A/D", "Quick turn:  Hold back, tap Shift", "Regular walking is in Settings"]:
		check(t.contains(want), "with tank controls a keyboard is told \"%s\"" % want)
	whole("tank keyboard")
	await tap("cancel"); await frames(5)
	gs.settings.direct_keys = true

	# A controller
	hud.pad = true
	await pick("Controls")
	t = hud._menu_sub.text
	for want in ["D-pad", "Hold B", "Right stick", "L2 / R1", "R2 / A", "L1 / View", "Pause:  Menu, and Sound on or off"]:
		check(t.contains(want), "a controller is told \"%s\"" % want)
	check(not t.contains("Shift") and not t.contains("arrow"), "and no keys")
	whole("controller")
	await tap("cancel"); await frames(5)

	# In a browser the controller can be anyone's: its own names (what each browser calls them)
	for n in [["DualSense Wireless Controller (STANDARD GAMEPAD Vendor: 054c Product: 0ce6)", "playstation", "[Cross] [Options] [Square]"],
			["Xbox Wireless Controller (STANDARD GAMEPAD Vendor: 045e Product: 0b13)", "xbox", "[A] [Menu] [X]"],
			["Pro Controller (STANDARD GAMEPAD Vendor: 057e Product: 2009)", "switch", "[B] [Plus] [Y]"],
			["8BitDo (Vendor: 2dc8 Product: 6001)", "", "[A] [Menu] [X]"]]:
		hud.pad_kind = hud.kind_of_pad(n[0])
		check(hud.pad_kind == n[1] and hud.keys("[{interact}] [{pause}] [{heal}]") == n[2], "%s: %s (%s)" % [n[0].get_slice(" (", 0), n[2], hud.keys("[{interact}] [{pause}] [{heal}]")])
	hud.pad_kind = "playstation"
	await pick("Controls")
	check(hud._menu_sub.text.contains("Hold Circle") and hud._menu_sub.text.contains("R2 / Cross"), "the page uses them too")
	whole("PlayStation")
	await tap("cancel"); await frames(5)
	hud.pad_kind = ""
	var web = load("res://scripts/web_share.gd")
	check(web.pad_line("none").contains("press any button") and web.pad_line("blocked: SecurityError").contains("can't"), "a web page says how to wake a controller, or that it can't use one")

	# The on-screen buttons of the web build
	var touch = root.get_node("TouchControls")
	touch.shown = true
	check(hud.keys("[{aim}] [{fire}]") == "[R1] [A]", "on-screen: R1 aims, A fires (%s)" % hud.keys("[{aim}] [{fire}]"))
	await pick("Controls")
	t = hud._menu_sub.text
	for want in ["Hold R1", ":  MAP", ":  MENU, and"]:
		check(t.contains(want), "a touchscreen is told \"%s\"" % want)
	for no in ["stick", "L2", "R2", "View"]:
		check(not t.contains(no), "and not \"%s\", which isn't on the screen" % no)
	await tap("cancel"); await frames(5)
	touch.shown = false
	hud.pad = false
	main.queue_free()
	await frames(5)

	# The pause menu
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(30)
	hud = main.hud
	main._busy = false
	main.menus.pause()
	await frames(5)
	await pick("Controls")
	check(title() == "Controls", "it opens from the pause menu")
	await tap("cancel"); await frames(5)
	check(title() == "Paused", "Esc goes back to the pause menu")
	await pick("Settings")
	await pick("Controls")
	await tap("cancel"); await frames(5)
	check(title() == "Settings", "through Settings, back to Settings")
	await tap("cancel"); await frames(5)
	check(title() == "Paused", "then to the pause menu")

	gs.settings = kept
	gs.save_settings()
	gs.apply_settings()
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)

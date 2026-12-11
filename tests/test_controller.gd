extends SceneTree
## Headless test: Steam Deck controls. Triggers aim and fire, button names match the pad,
## and leaving the game pauses it.
## Run: godot --headless --path . -s tests/test_controller.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func tap(a: String) -> void:
	Input.action_press(a); await frames(2); Input.action_release(a); await frames(2)

func has_axis(action: String, axis: int, value: float) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadMotion and e.axis == axis and signf(e.axis_value) == signf(value):
			return true
	return false

func has_button(action: String, index: int) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton and e.button_index == index:
			return true
	return false

func stick(axis: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)

func button(index: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = index
		e.pressed = down
		await physics_frame
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await frames(3)

func _initialize() -> void:
	# Bindings
	check(has_axis("aim", JOY_AXIS_TRIGGER_LEFT, 1.0), "L2 raises a weapon")
	check(has_button("aim", JOY_BUTTON_LEFT_SHOULDER) and has_button("aim", JOY_BUTTON_RIGHT_SHOULDER), "L1 and R1 raise a weapon too")
	check(InputMap.has_action("fire") and has_axis("fire", JOY_AXIS_TRIGGER_RIGHT, 1.0), "R2 fires")
	var click := false
	for e in InputMap.action_get_events("fire"):
		click = click or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)
	check(click, "left-click fires with a mouse")

	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	gs.debug.infinite_ammo = false
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main = scene.instantiate(); root.add_child(main)
	await frames(30)

	# Button names follow the last thing used
	main.hud.pad = true
	check(main.hud.keys("[{fire}]") == "[R2 / A]" and main.hud.keys("{aim}") == "L2 / R1", "pad names: R2 / A fires, L2 / R1 aims")
	main.hud.pad = false
	check(main.hud.keys("[{fire}]") == "[E / Left-click]", "keyboard names: E or left-click fires")
	check(not main.hud.keys(gs.ITEMS.revolver.desc).contains("{"), "the revolver's description names its buttons")

	# Fire with the fire action while aiming
	gs.add_item("revolver"); gs.equipped = "revolver"; gs.ammo = 3
	main.player.global_position = main.FOYER + Vector3(0, 0.05, 2)
	await frames(30)
	Input.action_press("aim"); await frames(3)
	await tap("fire")
	await frames(45)
	await tap("fire")
	await frames(10)
	Input.action_release("aim")
	var shots: int = gs.events.filter(func(e) -> bool: return e.type == "shot").size()
	check(shots == 2 and gs.ammo == 1, "R2 fires the raised revolver (%d shots, %d left)" % [shots, gs.ammo])
	main.hud.pad = true
	Input.action_press("aim"); await frames(3)
	check(main.hud._prompt.text.begins_with("[R2 / A] Fire"), "the prompt while aiming names R2 (%s)" % main.hud._prompt.text)
	Input.action_release("aim"); await frames(30)
	# Not aiming: the fire button does nothing
	await tap("fire"); await frames(10)
	shots = gs.events.filter(func(e) -> bool: return e.type == "shot").size()
	check(shots == 2, "the fire button does nothing with the weapon lowered")

	# Leaving the game pauses it
	check(not paused and not main._busy, "playing before the focus leaves")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(3)
	check(paused and main._busy and main.hud._choice_active, "losing focus opens the pause menu")
	check(not main.pause_if_playing(), "a second focus loss doesn't stack another menu")
	main.hud._picked.emit(0)   # Resume
	await frames(5)
	check(not paused and not main._busy, "Resume carries on")

	# Controls screen lists the fire button
	main.hud.pad = true
	main.menus.controls()
	await frames(3)
	check(main.hud._menu_sub.text.contains("R2 / A"), "the Controls screen names R2")
	main.hud._picked.emit(0)
	await frames(3)

	# The item screen, with the Deck's own controls: Y opens it, A picks, the stick turns the item
	for i in 20: await process_frame
	main._ui_cd = 0.0
	await button(JOY_BUTTON_Y)
	check(main.inventory_ui.visible, "Y opens the items")
	var slot: int = gs.inventory.find("revolver")
	main.inventory_ui._sel = slot
	main.inventory_ui._refresh("")
	await button(JOY_BUTTON_A)
	check(main.inventory_ui._mode == "menu", "A opens the item's menu")
	main.inventory_ui.examine()
	await frames(2)
	check(main.inventory_ui._mode == "examine" and main.inventory_ui._footer.text.contains("stick"), "Examine says to turn it with the stick (%s)" % main.inventory_ui._footer.text)
	var yaw0: float = main.inventory_ui._yaw
	stick(JOY_AXIS_LEFT_X, 1.0); await frames(20); stick(JOY_AXIS_LEFT_X, 0.0); await frames(2)
	check(absf(main.inventory_ui._yaw - yaw0) > 0.2, "the stick turns the item (%.2f)" % (main.inventory_ui._yaw - yaw0))
	var pitch0: float = main.inventory_ui._pitch
	stick(JOY_AXIS_LEFT_Y, 1.0); await frames(20); stick(JOY_AXIS_LEFT_Y, 0.0); await frames(2)
	check(absf(main.inventory_ui._pitch - pitch0) > 0.2, "the stick tips it over too")
	await button(JOY_BUTTON_B)
	await button(JOY_BUTTON_B)
	check(not main.inventory_ui.visible, "B backs out and closes the items")

	# The hymn board: the D-pad changes a number
	await frames(30)
	main._ui_cd = 0.0
	gs.flags["hymn_0"] = 0
	main.puzzles._use_hymn_board()
	await frames(5)
	check(main.hud._choice_active and main.hud._menu_sub.text != "", "the hymn board opens")
	await button(JOY_BUTTON_DPAD_RIGHT)
	await button(JOY_BUTTON_DPAD_RIGHT)
	check(int(gs.flags.get("hymn_0", 0)) == 2, "D-pad right turns the first number up (%s)" % gs.flags.get("hymn_0", 0))
	stick(JOY_AXIS_LEFT_X, -1.0); await frames(4); stick(JOY_AXIS_LEFT_X, 0.0); await frames(4)
	check(int(gs.flags.get("hymn_0", 0)) == 1, "the stick turns it down again (%s)" % gs.flags.get("hymn_0", 0))
	check(main.hud._menu_opts.text.contains("Left/Right") or main.hud._menu_sub.text.contains("Left and right"), "the board says how to change it")
	await button(JOY_BUTTON_B)
	await frames(5)
	check(not main.hud._choice_active, "B leaves the board")
	print("RESULT: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)

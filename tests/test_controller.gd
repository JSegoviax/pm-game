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

	print("RESULT: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)

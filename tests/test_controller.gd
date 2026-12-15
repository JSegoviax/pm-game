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


## A button the way the Deck sends it: the event waits in Godot's queue and is handed over at the
## start of the next frame, before that frame's physics step and its process step both run. (The
## `button()` helper above hands it over mid-physics-step, which hides bugs where a screen opened
## in the physics step sees the same press again in the process step and shuts at once.)
func pad(index: int, hold := 4) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = index
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)   # no flush: the main loop hands it over, as with real hardware
		for i in (hold if down else 4): await process_frame

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		for i in 4: await process_frame

func _initialize() -> void:
	# The scripted events take the stick and hold residents (R01 at the door, R03's count); this
	# test checks other things, and test_story_slice.gd covers them
	load("res://scripts/story_events.gd").muted = true
	# Bindings
	check(has_axis("aim", JOY_AXIS_TRIGGER_LEFT, 1.0), "L2 raises a weapon")
	check(has_button("aim", JOY_BUTTON_RIGHT_SHOULDER), "R1 raises a weapon too")
	check(has_button("map", JOY_BUTTON_LEFT_SHOULDER) and has_button("map", JOY_BUTTON_BACK) and not has_button("aim", JOY_BUTTON_LEFT_SHOULDER), "L1 opens the map, as View does, without pausing")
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
	gs.add_item("revolver"); gs.equipped = "revolver"; gs.set_loaded("revolver", 3)
	main.player.global_position = main.FOYER + Vector3(0, 0.05, 2)
	await frames(30)
	Input.action_press("aim"); await frames(3)
	await tap("fire")
	await frames(45)
	await tap("fire")
	await frames(10)
	Input.action_release("aim")
	var shots: int = gs.events.filter(func(e) -> bool: return e.type == "shot").size()
	check(shots == 2 and gs.loaded("revolver") == 1, "R2 fires the raised revolver (%d shots, %d left)" % [shots, gs.loaded("revolver")])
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

	# Movement: the right stick turns, a flick down turns you round, the left stick walks
	check(has_axis("turn_left", JOY_AXIS_RIGHT_X, -1.0) and has_axis("turn_right", JOY_AXIS_RIGHT_X, 1.0), "right stick left and right turn")
	check(has_axis("quick_turn", JOY_AXIS_RIGHT_Y, 1.0), "right stick down is the quick turn")
	check(gs.settings.direct_move == true, "the left stick walks where you push by default")
	await frames(20)
	var p = main.player
	p.global_position = main.FOYER + Vector3(0, 0.05, 2)
	p.rotation.y = 0.0
	await frames(5)
	stick(JOY_AXIS_RIGHT_X, 1.0); await frames(20); stick(JOY_AXIS_RIGHT_X, 0.0); await frames(2)
	check(p.rotation.y < -0.5, "the right stick turns him in place (%.2f)" % p.rotation.y)
	var before: float = p.rotation.y
	stick(JOY_AXIS_RIGHT_Y, 1.0); await frames(3); stick(JOY_AXIS_RIGHT_Y, 0.0); await frames(40)
	check(absf(angle_difference(p.rotation.y, before + PI)) < 0.1, "a flick down on the right stick turns him round (%.2f to %.2f)" % [before, p.rotation.y])
	# Direct: push right on screen and he walks screen-right
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	check(cam != null, "a camera is showing the room")
	var right := cam.global_basis.x; right.y = 0.0; right = right.normalized()
	var start: Vector3 = p.global_position
	stick(JOY_AXIS_LEFT_X, 1.0); await frames(40)
	var moved: Vector3 = p.global_position - start; moved.y = 0.0
	check(moved.length() > 0.3 and moved.normalized().dot(right) > 0.8, "direct: pushing right walks him right on screen (%.2f m, %.2f)" % [moved.length(), moved.normalized().dot(right) if moved.length() > 0 else 0.0])
	# A camera cut mid-walk: he keeps going the same way until you change direction
	stick(JOY_AXIS_LEFT_X, 0.0); await frames(3)
	p.global_position = main.FOYER + Vector3(0, 0.05, 2)
	await frames(3)
	stick(JOY_AXIS_LEFT_X, 1.0); await frames(10)
	var other := Camera3D.new()
	main.add_child(other)
	other.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * cam.global_basis, p.global_position + Vector3(0, 2, 0))
	other.make_current()
	var right2 := other.global_basis.x; right2.y = 0.0; right2 = right2.normalized()
	start = p.global_position
	await frames(12)
	moved = p.global_position - start; moved.y = 0.0
	check(main.get_viewport().get_camera_3d() == other and absf(right.dot(right2)) < 0.5, "the view has cut to a camera facing another way")
	check(moved.length() > 0.1 and moved.normalized().dot(right) > 0.8, "across a camera cut he keeps walking the same way (%.2f)" % (moved.normalized().dot(right) if moved.length() > 0 else 0.0))
	stick(JOY_AXIS_LEFT_X, 0.0); await frames(3)
	p.global_position = main.FOYER + Vector3(0, 0.05, 2)
	await frames(3)
	other.make_current()
	start = p.global_position
	stick(JOY_AXIS_LEFT_X, 1.0); await frames(25); stick(JOY_AXIS_LEFT_X, 0.0); await frames(2)
	moved = p.global_position - start; moved.y = 0.0
	check(moved.length() > 0.2 and moved.normalized().dot(right2) > 0.8, "let go and push again: the new camera's right (%.2f m, %.2f)" % [moved.length(), moved.normalized().dot(right2) if moved.length() > 0 else 0.0])
	other.queue_free(); await frames(2)
	# Direct mode: pulling down and running is a run toward the camera, not a quick turn
	p.global_position = main.FOYER + Vector3(0, 0.05, 2)
	stick(JOY_AXIS_LEFT_Y, 1.0); await frames(15)
	Input.action_press("run"); await frames(3)
	check(not p._quick_turning, "direct: down plus run doesn't spin him round")
	Input.action_release("run"); stick(JOY_AXIS_LEFT_Y, 0.0); await frames(40)
	# Tank on the stick when the setting is off
	gs.settings.direct_move = false
	p.global_position = main.FOYER + Vector3(0, 0.05, 2)
	p.rotation.y = 0.0
	await frames(3)
	start = p.global_position
	stick(JOY_AXIS_LEFT_X, 1.0); await frames(20); stick(JOY_AXIS_LEFT_X, 0.0); await frames(2)
	moved = p.global_position - start; moved.y = 0.0
	check(p.rotation.y < -0.5 and moved.length() < 0.05, "tank: stick right turns him in place (%.2f, %.2f m)" % [p.rotation.y, moved.length()])
	main.menus.settings()
	await frames(3)
	check(main.hud._menu_opts.text.contains("Stick movement: Tank"), "Settings shows Stick movement")
	main.hud._picked.emit(-1)
	await frames(3)
	gs.settings.direct_move = true
	main.hud.pad = true
	main.menus.controls()
	await frames(3)
	check(main.hud._menu_sub.text.contains("Right stick") and main.hud._menu_sub.text.contains("quick turn"), "the Controls screen explains the right stick")
	main.hud._picked.emit(0)
	await frames(3)

	# Every menu button, sent the way the Deck sends it. The frame rate is held at 30 with physics
	# at 60, so every frame has a physics step, as on the Deck (60 Hz screen, 60 Hz physics).
	await frames(30)
	var max_fps0 := Engine.max_fps
	Engine.max_fps = 30
	gs.equipped = ""
	main._ui_cd = 0.0
	for i in 20: await process_frame
	await pad(JOY_BUTTON_Y)
	check(main.inventory_ui.visible, "Deck: Y opens the items")
	for i in 10: await process_frame
	main.inventory_ui._sel = main.inventory_ui.FILES_SLOT
	main.inventory_ui._refresh("")
	await pad(JOY_BUTTON_A)
	check(main.inventory_ui.visible and main.inventory_ui._mode == "files", "Deck: A on the folder opens the files")
	await pad(JOY_BUTTON_B)
	check(main.inventory_ui.visible and main.inventory_ui._mode == "grid", "Deck: B goes back from the files to the items")
	await pad(JOY_BUTTON_Y)
	check(not main.inventory_ui.visible, "Deck: Y again closes the items")
	for i in 30: await process_frame
	await pad(JOY_BUTTON_Y)
	await pad(JOY_BUTTON_B)
	check(not main.inventory_ui.visible and not paused, "Deck: B closes the items too")
	for i in 30: await process_frame
	await pad(JOY_BUTTON_START)
	check(paused and main._busy and main.hud._choice_active, "Deck: Menu opens the pause menu")
	await pad(JOY_BUTTON_B)
	for i in 10: await process_frame
	check(not paused and not main._busy, "Deck: B resumes from the pause menu")
	for i in 30: await process_frame
	await pad(JOY_BUTTON_BACK)
	check(main.map_screen._open, "Deck: View opens the map")
	for i in 20: await process_frame
	await pad(JOY_BUTTON_BACK)
	for i in 10: await process_frame
	check(not main.map_screen._open and not main._busy, "Deck: View again closes the map")
	for i in 30: await process_frame
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	check(main.map_screen._open and not main.hud._choice_active, "Deck: L1 opens the map straight away, no pause menu")
	for i in 20: await process_frame
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	for i in 10: await process_frame
	check(not main.map_screen._open and not main._busy, "Deck: L1 again closes the map")
	for i in 30: await process_frame
	main.hud.pad = false
	await key(KEY_TAB)
	check(main.inventory_ui.visible, "keyboard: Tab opens the items")
	await key(KEY_TAB)
	check(not main.inventory_ui.visible, "keyboard: Tab again closes them")
	Engine.max_fps = max_fps0
	await frames(10)
	print("RESULT: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)

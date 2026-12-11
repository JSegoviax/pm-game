extends SceneTree
## Headless test: the web build's on-screen touch buttons press the same actions as a pad,
## and stay switched off in desktop builds.
## Run: godot --headless --path . -s tests/test_touch_controls.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func touch(tc: Node, index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	tc._input(e)

func drag(tc: Node, index: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	tc._input(e)

func _initialize() -> void:
	await frames(2)
	var auto = root.get_node("TouchControls")
	check(not auto.active, "touch buttons stay off outside the web build")
	check(Input.emulate_mouse_from_touch, "desktop builds keep touch-as-mouse as it was")

	var tc = load("res://scripts/touch_controls.gd").new()
	root.add_child(tc)
	tc.enable()
	await frames(2)
	check(tc.active and not tc.shown, "enabled, hidden until the first touch")

	var dpad: Vector2 = tc._dpad_pos()
	touch(tc, 0, dpad + Vector2(0, -20), true)
	await frames(1)
	check(tc.shown, "a touch shows the buttons")
	check(Input.is_action_pressed("move_forward") and not Input.is_action_pressed("turn_left"), "d-pad up walks forward")
	drag(tc, 0, dpad + Vector2(-16, -16))
	check(Input.is_action_pressed("move_forward") and Input.is_action_pressed("turn_left"), "sliding to up-left walks and turns")
	drag(tc, 0, dpad + Vector2(0, 20))
	check(Input.is_action_pressed("move_back") and not Input.is_action_pressed("move_forward") and not Input.is_action_pressed("turn_left"), "sliding down lets go of the rest and walks back")
	touch(tc, 0, dpad + Vector2(0, 20), false)
	check(not Input.is_action_pressed("move_back"), "lifting the finger lets go")

	# Face buttons, with two fingers at once
	var a_pos: Vector2 = tc._button_pos(tc.BUTTONS[0])
	var b_pos: Vector2 = tc._button_pos(tc.BUTTONS[1])
	touch(tc, 1, a_pos, true)
	touch(tc, 2, b_pos, true)
	check(Input.is_action_pressed("interact"), "A presses interact")
	check(Input.is_action_pressed("run") and Input.is_action_pressed("cancel"), "B holds run and cancel, like a pad's B")
	touch(tc, 1, a_pos, false)
	check(not Input.is_action_pressed("interact") and Input.is_action_pressed("run"), "each finger lets go of its own button")
	touch(tc, 2, b_pos, false)
	check(not Input.is_action_pressed("run") and not Input.is_action_pressed("cancel"), "B lets go")

	var menu_pos: Vector2 = tc._button_pos(tc.BUTTONS[5])
	touch(tc, 3, menu_pos, true)
	check(Input.is_action_pressed("pause"), "MENU presses pause")
	touch(tc, 3, menu_pos, false)

	# A key press hides the buttons and lets go of anything held
	touch(tc, 4, tc._button_pos(tc.BUTTONS[2]), true)
	check(Input.is_action_pressed("aim"), "X holds aim")
	touch(tc, 4, tc._button_pos(tc.BUTTONS[2]), false)
	var k := InputEventKey.new()
	k.pressed = true
	k.physical_keycode = KEY_W
	tc._input(k)
	check(not tc.shown, "using the keyboard hides the buttons")

	# A touch in empty space presses nothing
	touch(tc, 5, Vector2(160, 100), true)
	var any := false
	for act in ["interact", "run", "aim", "inventory", "map", "pause", "move_forward", "move_back", "turn_left", "turn_right"]:
		any = any or Input.is_action_pressed(act)
	check(not any, "a touch in the middle of the screen presses nothing")
	touch(tc, 5, Vector2(160, 100), false)

	print("touch controls: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)

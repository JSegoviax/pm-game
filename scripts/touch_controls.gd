extends CanvasLayer
## On-screen buttons for touchscreens in the web build (an iPad in Safari), registered as the
## autoload "TouchControls". Everywhere else (Windows, Linux, the Steam Deck, the editor, tests)
## it switches itself off in _ready and does nothing.
##
## The layout copies a gamepad, so the game's own button prompts (A, B, X, Y, R1) match what's on
## screen: a d-pad on the left, four face buttons on the right with R1 above them, Map and Menu
## at the top right. Each button does what the same button does on a pad: X is the quick heal
## and R1 raises a weapon, so raising a weapon never uses up a heal.
## A touch presses the same input actions a pad would, through Input.action_press, so every
## part of the game that reads Input.is_action_* works without knowing touch exists.
## The buttons hide while a keyboard or a Bluetooth controller is in use and come back on a touch.

const PIXEL_FONT := preload("res://scripts/pixel_font.gd")

## Each button: label, the actions it holds down, centre offset and radius. Offsets are from the
## bottom-right corner of the screen (negative x and y), except the top row (y from the top).
const BUTTONS := [
	{"label": "A", "actions": ["interact"], "from": "br", "at": Vector2(-44, -24), "r": 13.0},
	{"label": "B", "actions": ["run", "cancel"], "from": "br", "at": Vector2(-20, -46), "r": 13.0},
	{"label": "X", "actions": ["quick_heal"], "from": "br", "at": Vector2(-68, -46), "r": 13.0},
	{"label": "Y", "actions": ["inventory"], "from": "br", "at": Vector2(-44, -68), "r": 13.0},
	{"label": "R1", "actions": ["aim"], "from": "br", "at": Vector2(-20, -94), "r": 12.0},
	{"label": "MAP", "actions": ["map"], "from": "tr", "at": Vector2(-48, 15), "r": 12.0},
	{"label": "MENU", "actions": ["pause"], "from": "tr", "at": Vector2(-18, 15), "r": 12.0},
]
const DPAD_AT := Vector2(46, -48)   # from the bottom-left corner
const DPAD_R := 34.0
const DPAD_DEAD := 6.0              # a touch this close to the centre presses nothing
const DPAD_ACTIONS := ["move_forward", "move_back", "turn_left", "turn_right"]

var active := false   # true in a web build on a touchscreen
var shown := false    # the buttons are on screen (after the first touch)

var hushed := false   # a picture has the whole screen: no buttons on it, and a tap puts it away

var _canvas: Control
var _touches := {}     # touch index -> "dpad" or a button index
var _dpad_dirs := {}   # touch index -> Array of the d-pad actions that touch holds
var _held := {}        # action -> how many touches hold it


## Whether this build should offer touch buttons at all.
static func wanted() -> bool:
	return OS.has_feature("web") and DisplayServer.is_touchscreen_available()


func _ready() -> void:
	if wanted():
		enable()
	else:
		set_process_input(false)


## Turns the buttons on (the web build does this by itself on a touchscreen; tests call it).
func enable() -> void:
	if active:
		return
	active = true
	set_process_input(true)
	process_mode = Node.PROCESS_MODE_ALWAYS   # menus pause the tree; the buttons must still work
	layer = 100
	# The game is played with buttons, not a pointer. Without this, every touch would also act as
	# a mouse click and flip the prompts back to keyboard keys.
	Input.emulate_mouse_from_touch = false
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_buttons)
	add_child(_canvas)
	get_viewport().size_changed.connect(_canvas.queue_redraw)
	_canvas.visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_show(true)
			if not hushed:
				_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
		_canvas.queue_redraw()
	elif event is InputEventScreenDrag:
		if _touches.get(event.index) == "dpad":
			_set_dpad(event.index, event.position)
			_canvas.queue_redraw()
	elif event is InputEventKey or event is InputEventJoypadButton \
			or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		if _touches.is_empty():
			_show(false)


func _show(on: bool) -> void:
	if on == shown:
		return
	shown = on
	_canvas.visible = on and not hushed
	if not on:
		_release_all()


## Takes the buttons off the screen without forgetting that it's being played by touch.
func hush(on: bool) -> void:
	hushed = on
	if active:
		_release_all()
		_canvas.visible = shown and not hushed


# ---------------------------------------------------------------- where things are

func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func _button_pos(b: Dictionary) -> Vector2:
	var s := _screen()
	var at: Vector2 = b.at
	return Vector2(s.x + at.x, at.y) if b.from == "tr" else Vector2(s.x + at.x, s.y + at.y)


func _dpad_pos() -> Vector2:
	return Vector2(DPAD_AT.x, _screen().y + DPAD_AT.y)


# ---------------------------------------------------------------- pressing

func _touch_down(index: int, pos: Vector2) -> void:
	_touch_up(index)
	if pos.distance_to(_dpad_pos()) <= DPAD_R * 1.35:
		_touches[index] = "dpad"
		_set_dpad(index, pos)
		return
	var best := -1
	var best_d := INF
	for i in BUTTONS.size():
		var d := pos.distance_to(_button_pos(BUTTONS[i]))
		if d <= float(BUTTONS[i].r) * 1.5 and d < best_d:
			best = i
			best_d = d
	if best >= 0:
		_touches[index] = best
		for a in BUTTONS[best].actions:
			_hold(a)


func _touch_up(index: int) -> void:
	if not _touches.has(index):
		return
	var what = _touches[index]
	_touches.erase(index)
	if typeof(what) == TYPE_STRING:
		for a in _dpad_dirs.get(index, []):
			_let_go(a)
		_dpad_dirs.erase(index)
	else:
		for a in BUTTONS[what].actions:
			_let_go(a)


## Up and down walk, left and right turn; the diagonals do both, like a pad's d-pad.
func _set_dpad(index: int, pos: Vector2) -> void:
	var v := pos - _dpad_pos()
	var want := []
	if v.length() > DPAD_DEAD:
		var ang := rad_to_deg(v.angle())   # 0 is right, 90 is down
		if ang > -157.5 and ang < -22.5:
			want.append("move_forward")
		if ang > 22.5 and ang < 157.5:
			want.append("move_back")
		if absf(ang) > 112.5:
			want.append("turn_left")
		if absf(ang) < 67.5:
			want.append("turn_right")
	var had: Array = _dpad_dirs.get(index, [])
	for a in had:
		if not a in want:
			_let_go(a)
	for a in want:
		if not a in had:
			_hold(a)
	_dpad_dirs[index] = want


func _hold(action: String) -> void:
	_held[action] = int(_held.get(action, 0)) + 1
	if _held[action] == 1:
		Input.action_press(action)


func _let_go(action: String) -> void:
	if not _held.has(action):
		return
	_held[action] -= 1
	if _held[action] <= 0:
		_held.erase(action)
		Input.action_release(action)


func _release_all() -> void:
	for a in _held.keys():
		Input.action_release(a)
	_held.clear()
	_touches.clear()
	_dpad_dirs.clear()


## True while any touch holds this action (for tests).
func holding(action: String) -> bool:
	return _held.has(action)


# ---------------------------------------------------------------- drawing

func _draw_buttons() -> void:
	var font: Font = PIXEL_FONT.font()
	var ink := Color(0.92, 0.90, 0.86, 0.75)
	var fill := Color(0.05, 0.05, 0.06, 0.35)
	var lit := Color(0.90, 0.76, 0.45, 0.55)
	# d-pad: a plus sign, the held arms lit
	var c := _dpad_pos()
	var held_dirs := []
	for dirs in _dpad_dirs.values():
		held_dirs.append_array(dirs)
	var arm := DPAD_R * 0.38
	var arms := {"move_forward": Vector2(0, -1), "move_back": Vector2(0, 1), "turn_left": Vector2(-1, 0), "turn_right": Vector2(1, 0)}
	_canvas.draw_circle(c, DPAD_R, Color(0.05, 0.05, 0.06, 0.18))
	for a in DPAD_ACTIONS:
		var d: Vector2 = arms[a]
		var centre := c + d * (DPAD_R * 0.55)
		var size := Vector2(arm * 2, arm * 2)
		var rect := Rect2(centre - size * 0.5, size)
		_canvas.draw_rect(rect, lit if a in held_dirs else fill)
		_canvas.draw_rect(rect, ink, false, 1.0)
		# a small arrow
		var tip := centre + d * arm * 0.55
		var side := Vector2(-d.y, d.x) * arm * 0.45
		var back := centre - d * arm * 0.25
		_canvas.draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), ink)
	var mid := Rect2(c - Vector2(arm, arm), Vector2(arm * 2, arm * 2))
	_canvas.draw_rect(mid, fill)
	# face buttons and the top row
	var pressed := {}
	for what in _touches.values():
		if typeof(what) != TYPE_STRING:
			pressed[what] = true
	for i in BUTTONS.size():
		var b: Dictionary = BUTTONS[i]
		var p := _button_pos(b)
		var r: float = b.r
		_canvas.draw_circle(p, r, lit if pressed.has(i) else fill)
		_canvas.draw_arc(p, r, 0.0, TAU, 24, ink, 1.0)
		var label: String = b.label
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		_canvas.draw_string(font, p + Vector2(-w * 0.5, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)

extends CanvasLayer
## The map, on View or M. A plan of the rooms the reporters have been in, drawn from the rooms
## themselves: where each room is, which doors join them, and which doors are still locked.
## Rooms nobody has entered show as a question mark. The compound remembers every room any
## reporter has mapped.

signal _closed

const PAPER := Color(0.07, 0.07, 0.08)
const LINE := Color(0.55, 0.55, 0.58)
const LOCKED := Color(0.85, 0.25, 0.18)
const ROOM := Color(0.30, 0.31, 0.33)
const HERE := Color(0.90, 0.76, 0.45)
const UNKNOWN := Color(0.20, 0.20, 0.22)
const TEXT := Color(0.92, 0.90, 0.86)
const DIM := Color(0.55, 0.55, 0.60)

var main: Node
var _canvas: Control
var _open := false
var _ready_t := 0.0
var _last_room := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 15
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.visible = false
	_canvas.draw.connect(_draw_map)
	add_child(_canvas)
	GameState.logged.connect(_on_logged)


func _on_logged(e: Dictionary) -> void:
	if e.get("type", "") == "room":
		_mark_here(str(e.get("room", "")))


## Story rooms stay on the map for every reporter. Tonight's random rooms are gone tomorrow, so
## they're only known once entered tonight (Dead Cells redraws each biome's map every run).
func _mark_here(room: String) -> void:
	if room == "":
		return
	if main != null and main.random_rooms.has(room):
		GameState.flags["visited_" + room] = true
	else:
		mark(room)


func known(room: String) -> bool:
	if main != null and main.random_rooms.has(room):
		return GameState.flags.get("visited_" + room, false)
	return mapped(room)


## Remembers that a reporter has been in this room.
static func mark(room: String) -> void:
	if room == "":
		return
	var m = GameState.meta.get("mapped", [])
	if typeof(m) != TYPE_ARRAY:
		m = []
	if not m.has(room):
		m.append(room)
		GameState.meta["mapped"] = m
		GameState.save_meta()


static func mapped(room: String) -> bool:
	var m = GameState.meta.get("mapped", [])
	return typeof(m) == TYPE_ARRAY and m.has(room)


## Shows the map until View, M, Esc or B is pressed.
func show_map() -> void:
	_open = true
	_ready_t = 0.15
	_canvas.visible = true
	_canvas.queue_redraw()
	Sfx.play("paper", -6.0)
	GameState.log_event("map", {"room": main._room if main else ""})
	await _closed
	_canvas.visible = false
	Sfx.play("ui_back", -6.0)


func _process(delta: float) -> void:
	if main != null and str(main._room) != _last_room:
		_last_room = str(main._room)
		_mark_here(_last_room)
	if not _open:
		return
	_ready_t -= delta
	_canvas.queue_redraw()   # the reporter's marker blinks
	if _ready_t > 0.0:
		return
	for a in ["map", "cancel", "pause", "interact"]:
		if Input.is_action_just_pressed(a):
			_open = false
			_closed.emit()
			return


# ---------------------------------------------------------------- the plan

## Every room: its box on the plan, which floor and column it sits in.
func rooms() -> Dictionary:
	var out := {}
	for name in main._bounds:
		var b: AABB = main._bounds[name]
		var c := b.get_center()
		var cell: Vector2 = main.map_cell(name) if main.has_method("map_cell") else Vector2(roundf(c.x / 40.0), roundf(c.z / 40.0))
		out[name] = {"col": cell.x, "row": cell.y, "size": Vector2(b.size.x, b.size.z), "box": b, "random": main.random_rooms.has(name)}
	return out


## Every pair of rooms a door joins, with the lock that keeps it shut (if any).
func links() -> Array:
	var out := []
	var seen := {}
	for d in main.doors:
		if d.get("hidden", false):
			continue
		var from := room_at(d.pos)
		var to: String = d.to_room
		if from == "" or from == to or not main._bounds.has(to):
			continue
		var key := "%s|%s" % ([from, to] if from < to else [to, from])
		var flag: String = d.get("flag", "")
		if seen.has(key):
			# The two sides of one doorway: it's locked if either side is
			if flag != "" and (seen[key].flag == "" or GameState.world(seen[key].flag)):
				seen[key].flag = flag
			continue
		var l := {"a": from, "b": to, "flag": flag}
		seen[key] = l
		out.append(l)
	return out


func room_at(p: Vector3) -> String:
	for name in main._bounds:
		if (main._bounds[name] as AABB).grow(0.6).has_point(p + Vector3(0, 0.5, 0)):
			return name
	return ""


const CELL := Vector2(60, 46)
const ORIGIN := Vector2(16, 34)
const SCALE := 2.0


func _rect_of(r: Dictionary) -> Rect2:
	var s: Vector2 = (r.size as Vector2) * SCALE
	# With random rooms between them, story rooms draw smaller to leave room on the plan
	var few: bool = main == null or main.random_rooms.is_empty()
	s.x = clampf(s.x, 18, CELL.x - 8) if few else clampf(s.x * 0.6, 14, 30)
	s.y = clampf(s.y, 14, CELL.y - 8) if few else clampf(s.y * 0.6, 10, 22)
	if r.get("random", false):
		s = Vector2(10, 8)
	var centre := ORIGIN + Vector2((r.col + 0.5) * CELL.x, (r.row + 0.5) * CELL.y)
	return Rect2(centre - s / 2, s)


func _draw_map() -> void:
	if main == null:
		return
	var c := _canvas
	var font := ThemeDB.fallback_font
	var o := GameState.ui_offset()
	c.draw_set_transform(o)
	c.draw_rect(Rect2(-o, GameState.ui_size()), PAPER)
	c.draw_string(font, Vector2(0, 16), "THE COMPOUND", HORIZONTAL_ALIGNMENT_CENTER, 320, 11, TEXT)
	var all := rooms()
	for i in range(1, 4):   # a faint line between floors
		c.draw_line(Vector2(8, ORIGIN.y + i * CELL.y), Vector2(312, ORIGIN.y + i * CELL.y), Color(1, 1, 1, 0.05), 1.0)
	# Doors first, under the rooms
	for l in links():
		if not (known(l.a) or known(l.b)) or not all.has(l.a) or not all.has(l.b):
			continue
		var locked: bool = l.flag != "" and not GameState.world(l.flag)
		c.draw_polyline(_path(all[l.a], all[l.b]), LOCKED if locked else LINE, 1.0)
	# Then the rooms
	for name in all:
		var r: Dictionary = all[name]
		var rect := _rect_of(r)
		var here: bool = str(name) == str(main._room)
		var known := known(name) or here
		if not known and not _next_to_mapped(name):
			continue
		c.draw_rect(rect, (HERE.darkened(0.55) if here else ROOM) if known else UNKNOWN)
		c.draw_rect(rect, HERE if here else (LINE if known else UNKNOWN.lightened(0.2)), false, 1.0)
		var label: String = name if known else "?"
		if r.get("random", false):
			label = ""   # too small to label; the room you're in is named at the bottom
		var lines := _wrap(label, font, 6, CELL.x - 6)
		var y := rect.get_center().y - (lines.size() - 1) * 3.5 + 2
		for t in lines:
			var at := Vector2(rect.get_center().x - (CELL.x - 6) / 2, y)
			c.draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_CENTER, CELL.x - 6, 6, 3, Color.BLACK)
			c.draw_string(font, at, t, HORIZONTAL_ALIGNMENT_CENTER, CELL.x - 6, 6, (HERE.lightened(0.3) if here else TEXT) if known else DIM)
			y += 7
		if here and main.player:
			var b: AABB = r.box
			var p: Vector3 = main.player.global_position
			var f := Vector2((p.x - b.position.x) / b.size.x, (p.z - b.position.z) / b.size.z).clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.9))
			if int(Time.get_ticks_msec() / 400) % 2 == 0:
				c.draw_circle(rect.position + rect.size * f, 2.0, HERE)
	c.draw_string(font, Vector2(4, 234), "Red line: locked door", HORIZONTAL_ALIGNMENT_LEFT, 150, 6, LOCKED)
	if main.random_rooms.has(str(main._room)):
		c.draw_string(font, Vector2(0, 226), "You are in: " + str(main._room), HORIZONTAL_ALIGNMENT_CENTER, 320, 7, HERE)
	var close := "[%s] Close" % main.hud.keys("{map}")
	c.draw_string(font, Vector2(160, 234), close, HORIZONTAL_ALIGNMENT_RIGHT, 156, 6, DIM)


## The line for a door between two rooms. Rooms in the same row or column that aren't
## neighbours get a curve, so it doesn't run through the rooms between them.
func _path(ra: Dictionary, rb: Dictionary) -> PackedVector2Array:
	var a := _rect_of(ra).get_center()
	var b := _rect_of(rb).get_center()
	var cols := absi(int(ra.col) - int(rb.col))
	var rows := absi(int(ra.row) - int(rb.row))
	if ra.get("random", false) or rb.get("random", false) or fmod(float(ra.col), 1.0) != 0.0 or fmod(float(ra.row), 1.0) != 0.0:
		return PackedVector2Array([a, b])
	var bend := Vector2.ZERO
	if rows == 0 and cols > 1:
		# Two-room jumps bow up, longer ones bow down, so a hallway's doors don't overlap
		bend = Vector2(0, -CELL.y * 0.4) if cols == 2 else Vector2(0, CELL.y * 0.42 + 5.0 * (cols - 3))
	elif cols == 0 and rows > 1:
		bend = Vector2(CELL.x * 0.42 + 4.0 * (rows - 2), 0)
	if bend == Vector2.ZERO:
		return PackedVector2Array([a, b])
	var mid := (a + b) / 2 + bend
	var out := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		out.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	return out


func _next_to_mapped(name: String) -> bool:
	for l in links():
		if (l.a == name and known(l.b)) or (l.b == name and known(l.a)):
			return true
	return false


func _wrap(text: String, font: Font, size: int, width: float) -> Array:
	var out := []
	var line := ""
	for w in text.split(" "):
		var t := w if line == "" else line + " " + w
		if line != "" and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			out.append(line)
			line = w
		else:
			line = t
	if line != "":
		out.append(line)
	return out

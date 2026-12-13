extends CanvasLayer
## The map, on View or M. A plan of the rooms the reporters have been in, drawn from the rooms
## themselves: where each room is, which doors join them, and which doors are still locked.
## Rooms nobody has entered show as a question mark. The compound remembers every room any
## reporter has mapped.

signal _closed

const PAPER := Color(0.07, 0.07, 0.08)
const LINE := Color(0.55, 0.55, 0.58)
const LOCKED := Color(0.85, 0.25, 0.18)
const HAVE_KEY := Color(0.95, 0.70, 0.25)
const BARRED := Color(0.60, 0.30, 0.28)
const ROOM := Color(0.30, 0.31, 0.33)
const HERE := Color(0.90, 0.76, 0.45)
const UNKNOWN := Color(0.20, 0.20, 0.22)
const TEXT := Color(0.92, 0.90, 0.86)
const DIM := Color(0.55, 0.55, 0.60)
const LEAD := Color(0.98, 0.62, 0.30)    # the room your next lead points to
const KEEPER := Color(0.85, 0.30, 0.25)  # the Keeper's line, while he hunts
const NextLead := preload("res://scripts/next_lead.gd")
## A line of the small font, for the next lead and the Keeper's line under the plan.
const LINE_H := 9.0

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
	_spread(out)
	return out


## Moves random rooms off any room they'd sit on: around where the plan put them, nearest first.
## Story rooms never move. Sizes are in map cells (story rooms about a third of one, random a tenth).
func _spread(all: Dictionary) -> void:
	var half := func(n: String) -> Vector2:
		return Vector2(0.09, 0.09) if all[n].random else Vector2(0.27, 0.26)
	var placed: Array = all.keys().filter(func(n) -> bool: return not all[n].random)
	var rand: Array = all.keys().filter(func(n) -> bool: return all[n].random)
	rand.sort()
	for n in rand:
		var base := Vector2(all[n].col, all[n].row)
		var best := base
		for ring in 9:
			var found := false
			for k in (1 if ring == 0 else 8):
				var at: Vector2 = base + Vector2.from_angle(k * TAU / 8.0) * 0.12 * ring
				var clear := placed.all(func(o) -> bool:
					var gap: Vector2 = half.call(n) + half.call(o)
					return absf(at.x - all[o].col) >= gap.x or absf(at.y - all[o].row) >= gap.y)
				if clear:
					best = at
					found = true
					break
			if found:
				break
		all[n].col = best.x
		all[n].row = best.y
		placed.append(n)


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
		var key_id: String = d.get("key", "")
		if seen.has(key):
			# The two sides of one doorway: it's locked if either side is
			if flag != "" and (seen[key].flag == "" or GameState.world(seen[key].flag)):
				seen[key].flag = flag
				seen[key].key = key_id
			continue
		var l := {"a": from, "b": to, "flag": flag, "key": key_id}
		seen[key] = l
		out.append(l)
	return out


func room_at(p: Vector3) -> String:
	for name in main._bounds:
		if (main._bounds[name] as AABB).grow(0.6).has_point(p + Vector3(0, 0.5, 0)):
			return name
	return ""


## What a door on the plan shows: open, locked, locked with its key in your pocket, or one
## with no key at all (barred from the other side, or sealed).
func door_state(l: Dictionary) -> String:
	if l.flag == "" or GameState.world(l.flag):
		return "open"
	if l.key == "":
		return "barred"
	return "have_key" if GameState.has_item(l.key) else "locked"


## The marks drawn on each room: a typewriter (where you can save), items still lying there,
## and once the story has run, rooms whose Kept are all put to rest. Anything that can be used
## can carry a map mark: set "map" on the dictionary _add_interactable returns to one of the
## keys of MARKS ("save", "item", "puzzle"), and the room shows it while its prompt isn't empty.
const MARKS := {
	"save": {"label": "Typewriter and item box", "color": Color(0.45, 0.80, 0.70)},
	"item": {"label": "Items left", "color": Color(0.95, 0.85, 0.40)},
	"puzzle": {"label": "Something to work out", "color": Color(0.70, 0.55, 0.95)},
	"quiet": {"label": "All put to rest", "color": Color(0.55, 0.85, 0.45)},
}

func marks() -> Dictionary:
	var out := {}
	var seen := visited_tonight()
	for it in main.interactables:
		var kind: String = it.get("map", "")
		if kind == "" or not MARKS.has(kind):
			continue
		var room := room_at(it.pos.call())
		if room == "" or str(it.prompt.call()) == "":
			continue
		# Items show once someone has looked in the room tonight; the rest once it's on the map
		if (kind == "item" and not seen.has(room)) or (kind != "item" and not mapped(room)):
			continue
		if not out.has(room):
			out[room] = {}
		out[room][kind] = true
	for e in GameState.events:
		if e.get("type", "") == "room_cleared":
			var room := str(e.get("room", ""))
			if not out.has(room):
				out[room] = {}
			out[room]["quiet"] = true
	return out


## The rooms entered tonight (items are left where they lie only for one night).
func visited_tonight() -> Dictionary:
	var out := {}
	for e in GameState.events:
		if e.get("type", "") == "room":
			out[str(e.get("room", ""))] = true
	if main._room != "":
		out[str(main._room)] = true
	return out


const LEGEND_W := 96.0
var _cell := Vector2(60, 46)
var _origin := Vector2(16, 34)
var _first := Vector2i.ZERO


## Fits the plan into the room left of the legend, however many rooms there are.
func _fit(all: Dictionary) -> void:
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-(1 << 20), -(1 << 20))
	for n in all:
		# Random rooms sit between story rooms, at fractional cells
		lo = Vector2i(mini(lo.x, floori(all[n].col)), mini(lo.y, floori(all[n].row)))
		hi = Vector2i(maxi(hi.x, ceili(all[n].col)), maxi(hi.y, ceili(all[n].row)))
	if all.is_empty():
		lo = Vector2i.ZERO
		hi = Vector2i.ZERO
	_first = lo
	var area := plan_area()
	var cols := hi.x - lo.x + 1
	var rows := hi.y - lo.y + 1
	_cell = Vector2(minf(area.size.x / cols, 72.0), minf(area.size.y / rows, 58.0))
	_origin = area.position + (area.size - _cell * Vector2(cols, rows)) / 2.0


## Where the plan is drawn: the whole screen but the title, the footer and the legend.
func plan_area() -> Rect2:
	var size := GameState.ui_size()
	return Rect2(Vector2(4, 22), Vector2(size.x - LEGEND_W - 12, size.y - 36 - LINE_H * under_lines().size()))


## The lines under the plan, above "You are in": the next lead, then the Keeper's line while he
## hunts, each [text, color], wrapped to the plan's width.
func under_lines() -> Array:
	var size := GameState.ui_size()
	var width := size.x - LEGEND_W - 12 - 12
	var font := ThemeDB.fallback_font
	var out := []
	var said := NextLead.text(main) if main != null else ""
	if said != "":
		for t in _wrap("Next: " + said, font, 6, width):
			out.append([t, LEAD])
	var keeper := NextLead.keeper_text(main) if main != null else ""
	if keeper != "":
		for t in _wrap(keeper, font, 6, width):
			out.append([t, KEEPER])
	return out


func _rect_of(r: Dictionary) -> Rect2:
	var s: Vector2 = (r.size as Vector2) * 2.0 * (_cell.x / 60.0)
	# With random rooms between them, story rooms draw smaller to leave room on the plan
	var few: bool = main == null or main.random_rooms.is_empty()
	s.x = clampf(s.x, 18, _cell.x - 6) if few else clampf(s.x * 0.6, 14, maxf(14, _cell.x * 0.5))
	s.y = clampf(s.y, 14, _cell.y - 6) if few else clampf(s.y * 0.6, 10, maxf(10, _cell.y * 0.5))
	if r.get("random", false):
		s = _cell * 0.18
	var centre := _origin + Vector2((r.col - _first.x + 0.5) * _cell.x, (r.row - _first.y + 0.5) * _cell.y)
	return Rect2(centre - s / 2, s)


func _door_color(state: String) -> Color:
	match state:
		"locked":
			return LOCKED
		"have_key":
			return HAVE_KEY
		"barred":
			return BARRED
	return LINE


func _draw_door(c: Control, pts: PackedVector2Array, state: String) -> void:
	if state == "barred":
		for i in range(0, pts.size() - 1):
			c.draw_dashed_line(pts[i], pts[i + 1], BARRED, 1.0, 2.0)
		return
	c.draw_polyline(pts, _door_color(state), 1.0)


func _draw_mark(c: Control, rect: Rect2, kind: String, slot: int) -> void:
	var col: Color = MARKS[kind].color
	var at := rect.position + Vector2(3 + slot * 5, rect.size.y - 4)
	_glyph(c, at, kind, col)


## A small sign for each kind of mark, the same on the plan and in the legend.
func _glyph(c: Control, at: Vector2, kind: String, col: Color) -> void:
	match kind:
		"save":   # a typewriter: a little block with a sheet sticking out of it
			c.draw_rect(Rect2(at + Vector2(-1.5, -1), Vector2(4, 2.5)), col)
			c.draw_rect(Rect2(at + Vector2(-0.5, -2.5), Vector2(2, 1.5)), TEXT)
		"item":   # a diamond
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(0.5, -2.5), at + Vector2(2.5, -0.5), at + Vector2(0.5, 1.5), at + Vector2(-1.5, -0.5)]), col)
		"puzzle":   # a square on its edge, hollow
			c.draw_rect(Rect2(at + Vector2(-1.5, -2), Vector2(4, 4)), col, false, 1.0)
		"quiet":   # a tick
			c.draw_polyline(PackedVector2Array([at + Vector2(-1.5, -0.5), at + Vector2(0, 1), at + Vector2(2.5, -2)]), col, 1.0)


func _draw_map() -> void:
	if main == null:
		return
	var c := _canvas
	var font := ThemeDB.fallback_font
	var size := GameState.ui_size()
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var all := rooms()
	_fit(all)
	var area := plan_area()
	c.draw_string(font, Vector2(area.position.x, 15), "THE COMPOUND", HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 11, TEXT)
	var rows := int(roundf((area.size.y - (_origin.y - area.position.y) * 2.0) / _cell.y))
	for i in range(1, rows):   # a faint line between floors
		var y := _origin.y + i * _cell.y
		c.draw_line(Vector2(area.position.x + 4, y), Vector2(area.end.x - 4, y), Color(1, 1, 1, 0.05), 1.0)
	# Doors first, under the rooms
	var shown_doors := {}
	for l in links():
		if not (known(l.a) or known(l.b)) or not all.has(l.a) or not all.has(l.b):
			continue
		var state := door_state(l)
		shown_doors[state] = true
		_draw_door(c, _path(all[l.a], all[l.b]), state)
	# Then the rooms
	var room_marks := marks()
	var shown_marks := {}
	var lead: Dictionary = NextLead.next(main)
	var lead_room: String = str(lead.get("room", ""))
	var label_w := _cell.x - 6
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
		# A name goes in its room only where it fits whole; the room you're in is named at the
		# bottom either way, so a small room loses nothing
		var lines := _wrap(label, font, 6, rect.size.x - 4.0)
		var fits := lines.size() * 9.0 <= rect.size.y - 2.0
		for t in lines:
			if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x > rect.size.x - 3.0:
				fits = false
		if fits:
			var y := rect.get_center().y - (lines.size() - 1) * 4.5 + 3
			for t in lines:
				var at := Vector2(rect.position.x, y)
				c.draw_string(font, at + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 6, Color.BLACK)
				c.draw_string(font, at, t, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 6, (HERE.lightened(0.3) if here else TEXT) if known else DIM)
				y += 9
		if known and room_marks.has(name):
			var slot := 0
			for kind in MARKS:
				if room_marks[name].has(kind):
					_draw_mark(c, rect, kind, slot)
					shown_marks[kind] = true
					slot += 1
		if str(name) == lead_room:
			c.draw_rect(rect.grow(2.0), LEAD, false, 1.0)
			shown_marks["lead"] = true
		if here and main.player:
			var b: AABB = r.box
			var p: Vector3 = main.player.global_position
			var f := Vector2((p.x - b.position.x) / b.size.x, (p.z - b.position.z) / b.size.z).clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.9))
			if int(Time.get_ticks_msec() / 400) % 2 == 0:
				c.draw_circle(rect.position + rect.size * f, 2.0, HERE)
	_draw_legend(c, font, shown_marks)
	# The next lead, under the plan, in the notebook's words; then, while the Keeper hunts, where
	# and what ends it
	var under := under_lines()
	var ly := size.y - 6 - LINE_H * under.size()
	for l in under:
		c.draw_string(font, Vector2(area.position.x + 6, ly), l[0], HORIZONTAL_ALIGNMENT_LEFT, area.size.x - 12, 6, l[1])
		ly += LINE_H
	c.draw_string(font, Vector2(area.position.x + 6, size.y - 6), "You are in: " + str(main._room), HORIZONTAL_ALIGNMENT_LEFT, area.size.x - 12, 6, HERE)
	var close := "[%s] Close" % main.hud.keys("{map}")
	c.draw_string(font, Vector2(4, size.y - 6), close, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8, 6, DIM)


## The legend, down the right side. Rooms and doors always; the marks that can show tonight.
func legend_rows(shown_marks: Dictionary) -> Array:
	var out := [["here", "You are here"], ["room", "Been here"], ["unknown", "Not yet explored"]]
	for kind in MARKS:
		if kind in ["save", "item"] or shown_marks.has(kind) or (kind == "quiet" and main.has_method("awake") and main.awake()):
			out.append([kind, MARKS[kind].label])
	if shown_marks.has("lead"):
		out.append(["lead", "Your next lead"])
	out.append_array([["open", "Door"], ["locked", "Locked"], ["have_key", "Locked, you have the key"], ["barred", "Barred or sealed"]])
	return out


func _draw_legend(c: Control, font: Font, shown_marks: Dictionary) -> void:
	var size := GameState.ui_size()
	var x := size.x - LEGEND_W - 4
	var box := Rect2(Vector2(x, 22), Vector2(LEGEND_W, size.y - 36))
	c.draw_rect(box, Color(1, 1, 1, 0.03))
	c.draw_rect(box, Color(1, 1, 1, 0.08), false, 1.0)
	c.draw_string(font, Vector2(x + 5, 32), "KEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, DIM)
	var y := 43.0
	for row in legend_rows(shown_marks):
		var kind: String = row[0]
		var at := Vector2(x + 9, y - 2)
		match kind:
			"here":
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), HERE.darkened(0.55))
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), HERE, false, 1.0)
				c.draw_circle(at, 1.5, HERE)
			"room":
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), ROOM)
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), LINE, false, 1.0)
			"unknown":
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), UNKNOWN)
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), UNKNOWN.lightened(0.2), false, 1.0)
				c.draw_string(font, at + Vector2(-1.5, 2.5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, DIM)
			"open", "locked", "have_key", "barred":
				_draw_door(c, PackedVector2Array([at - Vector2(5, 0), at + Vector2(5, 0)]), kind)
			"lead":
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), ROOM)
				c.draw_rect(Rect2(at - Vector2(5, 4), Vector2(10, 8)), LEAD, false, 1.0)
			_:
				_glyph(c, at, kind, MARKS[kind].color)
		var lines := _wrap(row[1], font, 6, LEGEND_W - 22)
		for t in lines:
			c.draw_string(font, Vector2(x + 18, y + 1), t, HORIZONTAL_ALIGNMENT_LEFT, LEGEND_W - 20, 6, TEXT)
			y += 9
		y += 3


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
		bend = Vector2(0, -_cell.y * 0.4) if cols == 2 else Vector2(0, _cell.y * 0.42 + 5.0 * (cols - 3))
	elif cols == 0 and rows > 1:
		bend = Vector2(_cell.x * 0.42 + 4.0 * (rows - 2), 0)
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

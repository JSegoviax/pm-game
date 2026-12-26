extends CanvasLayer
## The map, on View or M. A plan of the rooms the reporters have been in, drawn from the rooms
## themselves: where each room is, which doors join them, and which doors are still locked.
## Rooms nobody has entered show as a question mark. The compound remembers every room any
## reporter has mapped.

signal _closed

## The plan is drawn in ink on an old survey sheet: brown for what's built, blue for you, red for
## what's locked, and a wash of colour for each part of the compound.
const SHEET := preload("res://data/tex/plan.png")
const LINE := Color(0.20, 0.13, 0.08)
const LOCKED := Color(0.78, 0.10, 0.06)
const HAVE_KEY := Color(0.86, 0.50, 0.02)
const BARRED := Color(0.55, 0.16, 0.12)
const ROOM := Color(0.86, 0.79, 0.62)
const HERE := Color(0.05, 0.24, 0.55)
const UNKNOWN := Color(0.60, 0.52, 0.38)
const TEXT := Color(0.13, 0.08, 0.05)
const DIM := Color(0.36, 0.27, 0.18)
const LEAD := Color(0.52, 0.13, 0.02)    # the room your next lead points to
const KEEPER := Color(0.66, 0.07, 0.05)  # the Keeper's line, while he hunts
const HINT := Color(0.72, 0.40, 0.02, 0.6)  # Debug: the way toward a key's room, dotted
const WASH := {
	"residence": Color(0.90, 0.76, 0.50), "grounds": Color(0.70, 0.77, 0.50),
	"lab": Color(0.62, 0.77, 0.74), "crypt": Color(0.72, 0.64, 0.72)}
const NextLead := preload("res://scripts/next_lead.gd")
const Regions := preload("res://scripts/regions.gd")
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

## Every room: its cell on the plan. The plan is a grid, like a metroidvania's: every room
## sits in a cell of its own, lined up in rows and columns, most rooms beside the room they open
## off, and the doors between them run straight along the gaps, never through a room.
func rooms() -> Dictionary:
	_ensure_layout()
	var out := {}
	for name in main._bounds:
		var b: AABB = main._bounds[name]
		var cell: Vector2i = _layout.get(name, Vector2i.ZERO)
		out[name] = {"col": cell.x, "row": cell.y, "size": Vector2(b.size.x, b.size.z), "box": b, "random": main.random_rooms.has(name)}
	return out


## Where a room that no door joins to the rest goes: where the compound has it (main.map_cell),
## this many cells to each of its story grid's.
const SPACING := 4
var _layout_key := ""
var _layout := {}   # room name -> Vector2i
var _routes := {}   # "a|b" -> Array of Vector2i, the cells a door's line runs through


func _ensure_layout() -> void:
	var names: Array = main._bounds.keys()
	names.sort()
	var key := "%s#%d" % [",".join(names), main.doors.size()]
	if key == _layout_key:
		return
	_layout_key = key
	_layout = {}
	_routes = {}
	var used := {}   # Vector2i -> room name
	var put := func(n: String, c: Vector2i) -> void:
		_layout[n] = c
		used[c] = n
	# Grow the plan out from the first room, door by door: each room goes in the free cell next
	# to the room it opens off, on the side the compound has it where that's free, so most doors
	# join two rooms that touch on the plan
	var pos := {}
	for n in names:
		pos[n] = main.map_cell(n)
	var nbrs := {}
	for l in links():
		for pair in [[l.a, l.b], [l.b, l.a]]:
			if not nbrs.has(pair[0]):
				nbrs[pair[0]] = []
			nbrs[pair[0]].append(pair[1])
	for n in nbrs:
		nbrs[n].sort()
	var first: String = "Foyer" if pos.has("Foyer") else str(names[0]) if not names.is_empty() else ""
	var todo := names.duplicate()
	todo.erase(first)
	todo.push_front(first)
	for root_ in todo:
		if _layout.has(root_):
			continue
		var c0: Vector2 = pos[root_]
		put.call(root_, _nearest_free(Vector2i(roundi(c0.x * SPACING), roundi(c0.y * SPACING)), used))
		var queue := [root_]
		while not queue.is_empty():
			var u: String = queue.pop_front()
			for v in nbrs.get(u, []):
				if _layout.has(v) or not pos.has(v):
					continue
				put.call(v, _next_to(_layout[u], (pos[v] as Vector2) - (pos[u] as Vector2), used))
				queue.append(v)
	# Then the doors. Their lines run on a finer grid, twice as fine: rooms on the even cells,
	# and between every two rooms a gap no room ever takes, so a line always has a way through
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	var walls := {}
	for n in _layout:
		lo = Vector2i(mini(lo.x, _layout[n].x), mini(lo.y, _layout[n].y))
		hi = Vector2i(maxi(hi.x, _layout[n].x), maxi(hi.y, _layout[n].y))
		walls[_layout[n] * 2] = n
	var bounds := Rect2i(lo * 2 - Vector2i.ONE, (hi - lo) * 2 + Vector2i(3, 3))
	var busy := {}   # (fine cell, 0 across or 1 up and down) a line already runs through
	var ls: Array = links().filter(func(l) -> bool: return _layout.has(l.a) and _layout.has(l.b))
	# Short doors first: they're the ones a reader follows by eye
	ls.sort_custom(func(x, y) -> bool:
		var dx: int = (_layout[x.a] - _layout[x.b]).abs().x + (_layout[x.a] - _layout[x.b]).abs().y
		var dy: int = (_layout[y.a] - _layout[y.b]).abs().x + (_layout[y.a] - _layout[y.b]).abs().y
		return dx < dy or (dx == dy and _link_key(x.a, x.b) < _link_key(y.a, y.b)))
	for l in ls:
		var route := _route(_layout[l.a] * 2, _layout[l.b] * 2, walls, busy, bounds)
		for i in range(1, route.size()):
			var axis := 0 if route[i].y == route[i - 1].y else 1
			for c in [route[i - 1], route[i]]:
				var k := Vector3i(c.x, c.y, axis)
				busy[k] = busy.get(k, 0) + 1
		_routes[_link_key(l.a, l.b)] = route


static func _link_key(a: String, b: String) -> String:
	return "%s|%s" % ([a, b] if a < b else [b, a])


const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]


func _nearest_free(c: Vector2i, used: Dictionary) -> Vector2i:
	if not used.has(c):
		return c
	for ring in range(1, 40):
		for dx in range(-ring, ring + 1):
			for dy in [-ring + absi(dx), ring - absi(dx)]:
				var p := c + Vector2i(dx, dy)
				if not used.has(p):
					return p
	return c


## The free cell next to c that lies most nearly the way dir points; failing all four, the
## nearest free cell that way.
func _next_to(c: Vector2i, dir: Vector2, used: Dictionary) -> Vector2i:
	var ways := DIRS.duplicate()
	if dir.length() < 0.001:
		dir = Vector2.RIGHT
	ways.sort_custom(func(x, y) -> bool: return Vector2(x).dot(dir) > Vector2(y).dot(dir))
	for d in ways:
		if not used.has(c + d):
			return c + d
	return _nearest_free(c + ways[0] * 2, used)


## The fine cells a door's line runs through from a to b, both ends included: no room in
## between, as few turns as it can, and off lines already drawn where there's another way.
func _route(a: Vector2i, b: Vector2i, used: Dictionary, busy: Dictionary, bounds: Rect2i) -> Array:
	# Dijkstra over (cell, heading): z is the way the line last went, 4 at the start
	var start := Vector3i(a.x, a.y, 4)
	var cost := {start: 0.0}
	var back := {}
	var open: Array[Vector3i] = [start]
	var goal := Vector3i(0, 0, -1)
	var done := {}
	while not open.is_empty():
		var bi := 0
		for i in open.size():
			if cost[open[i]] < cost[open[bi]]:
				bi = i
		var cur: Vector3i = open[bi]
		open.remove_at(bi)
		if done.has(cur):
			continue
		done[cur] = true
		if Vector2i(cur.x, cur.y) == b:
			goal = cur
			break
		for k in 4:
			var p: Vector2i = Vector2i(cur.x, cur.y) + DIRS[k]
			if p != b and (used.has(p) or not bounds.has_point(p)):
				continue
			var nxt := Vector3i(p.x, p.y, k)
			# Running along another line hides both; crossing one is fine
			var axis := k % 2
			# Through the gaps rather than an empty room's cell
			var c: float = cost[cur] + (0.9 if p.x % 2 != 0 or p.y % 2 != 0 else 1.2) + (0.6 if cur.z != 4 and cur.z != k else 0.0) \
				+ 1.5 * busy.get(Vector3i(p.x, p.y, axis), 0) + 0.2 * busy.get(Vector3i(p.x, p.y, 1 - axis), 0)
			if c < cost.get(nxt, 1e9):
				cost[nxt] = c
				back[nxt] = cur
				open.append(nxt)
	if goal.z == -1:
		return [a, b]
	var out := [Vector2i(goal.x, goal.y)]
	var s := goal
	while back.has(s):
		s = back[s]
		out.push_front(Vector2i(s.x, s.y))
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
	"save": {"label": "Typewriter and item box", "color": Color(0.02, 0.40, 0.34)},
	"item": {"label": "Items left", "color": Color(0.80, 0.42, 0.0)},
	"puzzle": {"label": "Something to work out", "color": Color(0.42, 0.14, 0.60)},
	"quiet": {"label": "All put to rest", "color": Color(0.16, 0.45, 0.10)},
	"key": {"label": "A key lies here", "color": Color(0.85, 0.42, 0.0)},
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
	# Keys, as Resident Evil's map keeps them: a room you've been in tonight shows the key still
	# lying there. Debug > Keys on the map shows every key, wherever it is.
	var lying: Dictionary = main.keys_lying() if main.has_method("keys_lying") else {}
	for k in lying:
		var room: String = lying[k]
		if room != "" and (seen.has(room) or GameState.debug.get("keys_on_map", false)):
			if not out.has(room):
				out[room] = {}
			out[room]["key"] = true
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
## The gap between two rooms on the plan, as a share of a room's cell; door lines run in it.
const GAP := 0.3
var _gap := 4.0
var _cell := Vector2(60, 46)
var _origin := Vector2(16, 34)
var _first := Vector2i.ZERO


## Fits the plan into the room left of the legend, however many rooms there are: the rooms,
## the gaps between them and the lines of the doors.
func _fit(everything: Dictionary) -> void:
	# Only what's drawn counts, so the plan starts large and draws back as more gets surveyed
	var keyed := marks()
	var all := {}
	for n in everything:
		if known(n) or str(n) == str(main._room) or _next_to_mapped(n) or keyed.get(n, {}).has("key"):
			all[n] = everything[n]
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-(1 << 20), -(1 << 20))
	var fine := []
	for n in all:
		fine.append(Vector2i(floori(all[n].col), floori(all[n].row)) * 2)
	for k in _routes:
		var ends: PackedStringArray = k.split("|")
		if all.has(ends[0]) and all.has(ends[1]):
			fine.append_array(_routes[k])
	for c in fine:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	if fine.is_empty():
		lo = Vector2i.ZERO
		hi = Vector2i.ZERO
	# Whole rooms, with a gap all round
	_first = Vector2i(_room_of(lo.x), _room_of(lo.y))
	var last := Vector2i(_room_of(hi.x), _room_of(hi.y))
	var cols := last.x - _first.x + 1
	var rows := last.y - _first.y + 1
	var area := plan_area()
	var pitch := floorf(minf(minf(area.size.x / (cols + GAP), area.size.y / (rows + GAP)), 40.0))
	_gap = maxf(2.0, roundf(pitch * GAP))
	_cell = Vector2(pitch, pitch)
	_origin = (area.position + (area.size - Vector2(cols * pitch + _gap, rows * pitch + _gap)) / 2.0).floor()


## The room a fine cell belongs to (a gap goes with the room before it).
static func _room_of(f: int) -> int:
	return floori(f / 2.0)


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
	# Story rooms fill their cell, random rooms less of it, so the plan shows which is which
	var room := _cell.x - _gap
	var side := room if not r.get("random", false) else roundf(room * 0.7)
	# And each has its own shape: a corridor is long, a ward is wide
	var s := Vector2(side, side)
	if r.has("box"):
		var b: Vector3 = (r.box as AABB).size
		var long := maxf(b.x, b.z)
		s = Vector2(maxf(0.42, b.x / long), maxf(0.42, b.z / long)) * side
		s = Vector2(maxf(s.x, minf(side, 9.0)), maxf(s.y, minf(side, 9.0))).round()
	return Rect2((_centre(Vector2i(floori(r.col), floori(r.row)) * 2) - s / 2).floor(), s)


## The middle of a fine cell on the plan: a room's cell, or the gap after it.
func _centre(f: Vector2i) -> Vector2:
	var room := _cell.x - _gap
	var at := Vector2.ZERO
	for i in 2:
		var u := _room_of(f[i])
		var base := _origin[i] + _gap + (u - _first[i]) * _cell.x
		at[i] = base + room / 2.0 if f[i] % 2 == 0 else base + room + _gap / 2.0
	return at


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


## How wide each mark's sign is, so a room's marks sit side by side.
const GLYPH_W := {"key": 7}

func _draw_mark(c: Control, rect: Rect2, kind: String, x: float) -> void:
	var col: Color = MARKS[kind].color
	var at := rect.position + Vector2(3 + x, rect.size.y - 4)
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
		"key":   # a key: a ring, a shaft and a tooth
			c.draw_rect(Rect2(at + Vector2(-1.5, -2), Vector2(3, 3)), col, false, 1.0)
			c.draw_line(at + Vector2(1.5, -0.5), at + Vector2(5, -0.5), col, 1.0)
			c.draw_line(at + Vector2(4, -0.5), at + Vector2(4, 1.5), col, 1.0)
		"quiet":   # a tick
			c.draw_polyline(PackedVector2Array([at + Vector2(-1.5, -0.5), at + Vector2(0, 1), at + Vector2(2.5, -2)]), col, 1.0)


func _draw_map() -> void:
	if main == null:
		return
	var c := _canvas
	var font := ThemeDB.fallback_font
	var size := GameState.ui_size()
	c.draw_set_transform(Vector2.ZERO)
	var sheet := SHEET.get_size()
	var zoom := maxf(1.0, ceilf(maxf(size.x / sheet.x, size.y / sheet.y) - 0.001))
	c.draw_texture_rect(SHEET, Rect2(((size - sheet * zoom) / 2.0).floor(), sheet * zoom), false)
	var all := rooms()
	_fit(all)
	var area := plan_area()
	c.draw_string(font, Vector2(area.position.x, 15), "THE INVERTED COMPOUND" if GameState.mode == "overturned" else "THE COMPOUND", HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 11, TEXT)
	# Doors first, under the rooms
	var shown_doors := {}
	for l in links():
		if not (known(l.a) or known(l.b)) or not all.has(l.a) or not all.has(l.b):
			continue
		var state := door_state(l)
		shown_doors[state] = true
		_draw_door(c, door_line(l.a, l.b, all), state)
	# In Debug, faint dots toward a key's room that nothing drawn yet reaches
	for l in hint_links():
		if all.has(l.a) and all.has(l.b):
			var pts := door_line(l.a, l.b, all)
			for i in range(0, pts.size() - 1):
				c.draw_dashed_line(pts[i], pts[i + 1], HINT, 1.0, 1.0)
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
		var keyed: bool = room_marks.get(name, {}).has("key")
		if not known and not _next_to_mapped(name) and not keyed:
			continue
		var wash: Color = WASH.get(main.story.region_of(str(name)) if main.story else "", ROOM)
		if known:
			# A shadow under it and its wash of colour, then the walls in ink
			c.draw_rect(Rect2(rect.position + Vector2(1, 1), rect.size), Color(LINE, 0.35))
			c.draw_rect(rect, wash.lerp(Color(0.55, 0.75, 1.0), 0.45) if here else wash)
		else:
			c.draw_rect(rect, Color(UNKNOWN, 0.55))
			for i in range(3, int(rect.size.x + rect.size.y), 4):   # hatched: nobody has surveyed it
				var from := Vector2(minf(i, rect.size.x), maxf(0.0, i - rect.size.x))
				var to := Vector2(maxf(0.0, i - rect.size.y), minf(i, rect.size.y))
				c.draw_line(rect.position + from, rect.position + to, Color(LINE, 0.22), 1.0)
		# A room with a key in it is outlined in the key's gold, so it stands out on the plan
		var edge: Color = HERE if here else (MARKS.key.color if keyed else (LINE if known else Color(LINE, 0.5)))
		c.draw_rect(rect, edge, false, 1.0)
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
				c.draw_string(font, at, t, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 6, (HERE if here else TEXT) if known else DIM)
				y += 9
		if (known or keyed) and room_marks.has(name):
			var x := 0.0
			for kind in MARKS:
				if room_marks[name].has(kind):
					_draw_mark(c, rect, kind, x)
					shown_marks[kind] = true
					x += GLYPH_W.get(kind, 4) + 1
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
	c.draw_rect(box, Color(0.93, 0.86, 0.68, 0.45))
	c.draw_rect(box, Color(LINE, 0.7), false, 1.0)
	c.draw_string(font, Vector2(x + 5, 32), "KEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, DIM)
	var y := 43.0
	for row in legend_rows(shown_marks):
		var kind: String = row[0]
		var at := Vector2(x + 9, y - 2)
		match kind:
			"here":
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), Color(0.66, 0.78, 0.80))
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), HERE, false, 1.0)
				c.draw_circle(at, 1.5, HERE)
			"room":
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), ROOM)
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), LINE, false, 1.0)
			"unknown":
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), UNKNOWN)
				c.draw_rect(Rect2(at - Vector2(4, 3), Vector2(8, 6)), Color(LINE, 0.5), false, 1.0)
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


## The line for a door between two rooms: from the middle of one, along the gaps between the
## cells, to the middle of the other. Only straight runs and right angles.
func door_line(a: String, b: String, all: Dictionary) -> PackedVector2Array:
	var cells: Array = _routes.get(_link_key(a, b), [])
	if cells.is_empty():
		cells = [Vector2i(all[a].col, all[a].row) * 2, Vector2i(all[b].col, all[b].row) * 2]
	if cells[0] != Vector2i(all[a].col, all[a].row) * 2:
		cells = cells.duplicate()
		cells.reverse()
	var out := PackedVector2Array()
	for i in cells.size():
		# Only the corners and the ends
		if i > 0 and i < cells.size() - 1 and cells[i] - cells[i - 1] == cells[i + 1] - cells[i]:
			continue
		out.append(_centre(cells[i]).floor() + Vector2(0.5, 0.5))
	return out


## Debug only (v0.9.36, Jaime: "Add lines only in debug mode"). Debug > Keys on the map marks a
## key's room before anyone has been near it, so it floats on the plan with no doors drawn. These
## are the doors of the shortest way to each such room from the rooms you know, past the one
## already drawn: the map draws them faint and dotted, a direction rather than a route. In normal
## play there are none.
func hint_links() -> Array:
	if not GameState.debug.get("keys_on_map", false):
		return []
	var nbrs := {}
	for l in links():
		for pair in [[l.a, l.b], [l.b, l.a]]:
			if not nbrs.has(pair[0]):
				nbrs[pair[0]] = []
			nbrs[pair[0]].append(pair[1])
	for n in nbrs:
		nbrs[n].sort()
	var is_known := func(n: String) -> bool: return known(n) or n == str(main._room)
	var out := []
	var seen := {}
	var room_marks := marks()
	var names: Array = room_marks.keys()
	names.sort()
	for room in names:
		if not room_marks[room].has("key") or is_known.call(room) or _next_to_mapped(room):
			continue
		# Out from the key's room until a room you know
		var prev := {room: ""}
		var queue: Array = [room]
		var found := ""
		while not queue.is_empty():
			var u: String = queue.pop_front()
			if u != room and is_known.call(u):
				found = u
				break
			for v in nbrs.get(u, []):
				if not prev.has(v):
					prev[v] = u
					queue.append(v)
		if found == "":
			continue
		var x: String = found
		while x != room:
			var y: String = prev[x]
			var k := _link_key(x, y)
			if not is_known.call(x) and not is_known.call(y) and not seen.has(k):
				seen[k] = true
				out.append({"a": x, "b": y})
			x = y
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

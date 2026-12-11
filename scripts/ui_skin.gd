extends RefCounted
## How P.M.'s screens look: the palette, framed panels, the selection cursor and button prompts
## drawn as key caps. Every menu and the item screen build from these, so they read as one game.
## The text itself is P.M.'s pixel font (pixel_font.gd), set for the whole game by GameState.

const INK := Color(0.90, 0.86, 0.78)       # body text: old bone
const DIM := Color(0.56, 0.53, 0.49)       # help text, things you can't pick
const FAINT := Color(0.30, 0.28, 0.27)
const BRASS := Color(0.88, 0.70, 0.38)     # what's selected, headings
const BRASS_DARK := Color(0.42, 0.32, 0.17)
const BLOOD := Color(0.70, 0.13, 0.10)
const FILL := Color(0.045, 0.040, 0.040, 0.94)
const FILL_DEEP := Color(0.020, 0.018, 0.020, 1.0)
const EDGE := Color(0.27, 0.24, 0.21)
const EDGE_LIGHT := Color(0.40, 0.36, 0.31)
const PAPER := Color(0.76, 0.70, 0.58)
const PAPER_EDGE := Color(0.52, 0.45, 0.34)
const PAPER_INK := Color(0.16, 0.12, 0.10)
const CONDITION := {"Fine": Color(0.50, 0.80, 0.42), "Caution": Color(0.92, 0.70, 0.26), "Danger": Color(0.90, 0.24, 0.18)}


## A framed panel: a dark fill, a dark outer line and a lighter inner line, like a plate
## set into a case. `lit` draws it selected: brass lines and brass corner marks.
class Frame extends Control:
	var fill := FILL
	var edge := EDGE
	var inner := EDGE_LIGHT
	var lit := false:
		set(v):
			lit = v
			queue_redraw()
	var corners := false   # corner marks even when not lit (the viewfinder)
	var pulse := 0.0       # 0..1, set each frame for a breathing selection

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, fill)
		draw_rect(r.grow(-0.5), edge.darkened(0.35) if not lit else BRASS_DARK, false, 1.0)
		var in_col := inner
		if lit:
			in_col = BRASS.lerp(BRASS.lightened(0.25), pulse)
		draw_rect(r.grow(-1.5), in_col, false, 1.0)
		if lit or corners:
			var c := BRASS.lerp(BRASS.lightened(0.3), pulse) if lit else DIM
			var k := minf(6.0, minf(size.x, size.y) / 3.0)
			for p: Vector2 in [Vector2(0, 0), Vector2(size.x, 0), Vector2(0, size.y), Vector2(size.x, size.y)]:
				var sx := 1.0 if p.x == 0.0 else -1.0
				var sy := 1.0 if p.y == 0.0 else -1.0
				var o: Vector2 = p + Vector2(-sx, -sy) * (0.0 if not lit else 1.0)
				draw_rect(Rect2(o + Vector2(0 if sx > 0 else -k, 0 if sy > 0 else -1), Vector2(k, 1)), c)
				draw_rect(Rect2(o + Vector2(0 if sx > 0 else -1, 0 if sy > 0 else -k), Vector2(1, k)), c)


## A thin rule with a brass dot at each end, under a heading.
class Rule extends Control:
	var color := EDGE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(2, 0, size.x - 4, 1), color)
		draw_rect(Rect2(0, 0, 1, 1), BRASS_DARK)
		draw_rect(Rect2(size.x - 1, 0, 1, 1), BRASS_DARK)


## Button prompts. Set `text` like "[E] Choose    [Esc] Back": what's in brackets is drawn as a
## key cap, the rest as plain words. `align` is 0 left, 1 centre, 2 right.
class PromptBar extends Control:
	const FACE_BUTTONS := ["A", "B", "X", "Y"]
	var text := "":
		set(v):
			if v != text:
				text = v
				queue_redraw()
	var align := 1
	var color := DIM

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _parts() -> Array:
		var out := []
		var i := 0
		while i < text.length():
			var o := text.find("[", i)
			if o < 0:
				out.append([text.substr(i), false])
				break
			if o > i:
				out.append([text.substr(i, o - i), false])
			var c := text.find("]", o)
			if c < 0:
				out.append([text.substr(o), false])
				break
			out.append([text.substr(o + 1, c - o - 1), true])
			i = c + 1
		return out

	func measure() -> float:
		var f := get_theme_default_font()
		var w := 0.0
		for p in _parts():
			if p[1] and FACE_BUTTONS.has(p[0]):
				w += 14.0
				continue
			var tw := f.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			w += tw + (6.0 if p[1] else 0.0)
		return w

	func _draw() -> void:
		var f := get_theme_default_font()
		var w := measure()
		var x := 0.0 if align == 0 else (floorf((size.x - w) / 2.0) if align == 1 else size.x - w)
		var base := floorf((size.y - 11.0) / 2.0) + 8.0
		for p in _parts():
			var s: String = p[0]
			var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			if p[1] and FACE_BUTTONS.has(s):
				# A controller's face button: round, its letter in the middle
				var c := Vector2(x + 6.0, base - 3.0)
				draw_circle(c, 6.0, Color(0.02, 0.02, 0.02))
				draw_circle(c, 5.5, Color(0.16, 0.15, 0.14))
				draw_arc(c, 5.5, PI * 1.1, PI * 1.9, 8, EDGE_LIGHT, 1.0)
				var lw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
				draw_string(f, Vector2(floorf(c.x - lw / 2.0) + 1.0, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK)
				x += 14.0
			elif p[1]:
				# A key cap: a raised plate with the key's name on it
				var cap := Rect2(x, base - 9.0, tw + 5.0, 12.0)
				draw_rect(cap, Color(0.14, 0.13, 0.12))
				draw_rect(Rect2(cap.position + Vector2(0, cap.size.y - 1), Vector2(cap.size.x, 1)), Color(0.02, 0.02, 0.02))
				draw_rect(Rect2(cap.position, Vector2(cap.size.x, 1)), EDGE_LIGHT)
				draw_string(f, Vector2(x + 3.0, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK)
				x += tw + 6.0
			else:
				draw_string(f, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
				x += tw


static func label(parent: Node, text: String, pos: Vector2, box: Vector2, color := INK, size := 8, shadow := true) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = box
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("line_spacing", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func frame(parent: Node, pos: Vector2, box: Vector2) -> Frame:
	var f := Frame.new()
	f.position = pos
	f.size = box
	parent.add_child(f)
	return f


static func rule(parent: Node, pos: Vector2, width: float) -> Rule:
	var r := Rule.new()
	r.position = pos
	r.size = Vector2(width, 1)
	parent.add_child(r)
	return r


static func prompts(parent: Node, pos: Vector2, box: Vector2, align := 1) -> PromptBar:
	var p := PromptBar.new()
	p.position = pos
	p.size = box
	p.align = align
	parent.add_child(p)
	return p

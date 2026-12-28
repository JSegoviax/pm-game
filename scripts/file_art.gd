extends RefCounted
## A picture of every file: the letter, the log book, the prayer card, the headstone. Shown in
## the Files folder beside the list, beside the page while a file is read, and beside the page
## read where the file lies. Like the rest of P.M.'s art they are painted in code, a few pixels
## at a time, so there are no image files to keep.
##
## Each file has its own drawing, a method of Picture called _f_<file id>. A file with no drawing
## of its own (one added later, or at run time) gets one picked from its title: a letter, a
## book, a notice, a card or a plain sheet. To give a new file its picture, add _f_<id> below
## and a line to KIND.

const UI := preload("res://scripts/ui_skin.gd")

const CANVAS := 112          # every picture is drawn on a square this many pixels across

## What each file is, in a word or two: shown under its picture.
const KIND := {
	"nell_letter": "Letter", "assignment": "Typed sheet", "evidence_board": "Corkboard", "visitor_rules": "Printed notice",
	"desk_log": "Log book", "june_1": "Diary", "door_lamps": "Chit", "line_card": "Line card",
	"warden_rule": "Letter", "mail_order": "Letter", "diamond_letter": "Letter",
	"portrait_plaque": "Brass plaque", "usher_note": "Note", "first_sermon": "Sermon",
	"choir_note": "Note", "lenore_card": "Prayer card", "dosing_log": "Log book",
	"bottling_card": "Instruction card", "lift_notice": "Notice", "june_2": "Diary",
	"june_3": "Diary", "bunk_roster": "Roster", "gate_notice": "Sign", "june_4": "Torn page",
	"warden_habits": "Note", "lab_placard": "Placard", "trial_seven": "Memo",
	"ward_chart": "Chart", "handover": "Note", "tom_letter": "Letter", "pryce_1987": "Lab book",
	"pryce_1991": "Lab book", "observer_log": "Printout", "telex_note": "Telex paper",
	"coolant_memo": "Memo", "shift_notice": "Notice", "drawer_index": "Index",
	"penn_page": "Torn page", "last_notebook": "Notebook", "compact": "Parchment",
	"sexton_warning": "Scratched words", "choir_rule": "Framed rule", "hymn_sheet": "Hymn sheet",
	"seal_notes": "Note", "ashgrove_1930": "Journal", "clara_letters": "Letters",
	"clippings": "Scrapbook", "study_ledger": "Ledger", "library_slip": "Library card",
	"kitchen_rota": "Rota", "bedroom_note": "Note", "parlor_card": "Seating card",
	"gallery_label": "Label", "phone_log": "Log book", "music_room": "Music book",
	"attic_trunk": "Label", "servant_letter": "Letter", "grower_notes": "Notes",
	"boat_log": "Log book", "gate_book": "Gate book", "lenore_stone": "Headstone",
	"stair_marks": "Pencil marks", "bell_tag": "Tag", "bell_card": "Card", "brochure_1902": "Brochure", "nursery_note": "Note",
	"board_minutes": "Minutes", "kept_roll": "Roll", "last_sample": "Sample note", "warden_cell": "Card",
	"egg_float_confession": "Torn page", "egg_keepers_log": "Door book",
	"egg_ticket_1152": "Notebook", "egg_sticky_note": "Sticky note",
	"egg_stringer": "Press badge", "egg_stringer_notes": "Typescript", "bath_orders": "Notice", "egg_subject_zero": "Specimen jar", "egg_roadmap": "Whiteboard",
	"egg_clock": "Tall clock", "egg_figurine": "Figurine",
	"hours_vespers": "Book page", "hours_compline": "Book page", "hours_matins": "Book page", "hours_lauds": "Book page",
}

## The small mark beside a file in the list: letter, book, notice, card, plaque, stone, music or sheet.
const FAMILY := {
	"Letter": "letter", "Letters": "letter", "Typescript": "letter", "Log book": "book", "Diary": "book", "Lab book": "book",
	"Journal": "book", "Ledger": "book", "Gate book": "book", "Roll": "book", "Door book": "book",
	"Notebook": "book", "Book page": "book", "Music book": "music", "Hymn sheet": "music", "Scrapbook": "book",
	"Printed notice": "notice", "Notice": "notice", "Sign": "notice", "Placard": "notice",
	"Roster": "notice", "Chart": "notice", "Index": "notice", "Framed rule": "notice", "Rota": "notice",
	"Whiteboard": "notice", "Corkboard": "notice",
	"Prayer card": "card", "Instruction card": "card", "Line card": "card", "Seating card": "card",
	"Library card": "card", "Card": "card", "Chit": "card", "Sticky note": "card", "Press badge": "card",
	"Brass plaque": "plaque", "Label": "plaque",
	"Headstone": "stone", "Scratched words": "stone",
	"Specimen jar": "thing", "Tall clock": "thing", "Figurine": "thing",
}

# Papers
const CREAM := Color(0.86, 0.82, 0.70)
const WHITE := Color(0.88, 0.87, 0.82)
const NEWS := Color(0.79, 0.74, 0.60)
const BUFF := Color(0.80, 0.70, 0.50)
const MANILA := Color(0.76, 0.63, 0.40)
const AGED := Color(0.74, 0.66, 0.48)
const PARCH := Color(0.70, 0.60, 0.40)
const LINED := Color(0.84, 0.86, 0.84)
const LEGAL := Color(0.86, 0.80, 0.48)
# Inks
const BLACK := Color(0.13, 0.11, 0.10)
const SEPIA := Color(0.32, 0.19, 0.10)
const BLUE := Color(0.15, 0.22, 0.48)
const PENCIL := Color(0.36, 0.35, 0.35)
const RED := Color(0.64, 0.13, 0.10)
const TEAL := Color(0.10, 0.40, 0.38)       # Perennial Biosciences' colour
const GOLD := Color(0.80, 0.62, 0.26)
const BLOOM := Color(0.48, 0.56, 0.44)      # the grey-green mould from the spring

## A tiny face, five pixels tall, for words small enough to sit on a card: capitals, numbers and
## a few marks. Each letter is its rows run together; its width is the length over five.
const TINY := {
	"A": "010101111101101", "B": "110101110101110", "C": "011100100100011",
	"D": "110101101101110", "E": "111100110100111", "F": "111100110100100",
	"G": "011100101101011", "H": "101101111101101", "I": "111010010010111",
	"J": "001001001101010", "K": "101101110101101", "L": "100100100100111",
	"M": "1000111011101011000110001", "N": "10011101101110011001", "O": "111101101101111",
	"P": "110101110100100", "Q": "010101101110011", "R": "110101110101101",
	"S": "011100010001110", "T": "111010010010010", "U": "101101101101111",
	"V": "101101101101010", "W": "1000110001101011101110001", "X": "101101010101101",
	"Y": "101101010010010", "Z": "111001010100111", "0": "111101101101111",
	"1": "010110010010111", "2": "111001111100111", "3": "111001011001111",
	"4": "101101111001001", "5": "111100111001111", "6": "111100111101111",
	"7": "111001001001001", "8": "111101111101111", "9": "111101111001111",
	".": "00001", ",": "0000000110", ":": "01010",
	"-": "000000111000000", "'": "11000", "!": "11101",
	"?": "110001010000010", "/": "001001010100100", "+": "000010111010000",
}


## A picture of file `id`, `box` in size (the drawing sits in its middle). `info` is the file's
## entry (title and so on), used to pick a drawing for a file that has none of its own.
## `cloth` draws the lamp-lit cloth behind it, for a picture that stands alone.
static func picture(id: String, info: Dictionary = {}, box := Vector2(CANVAS, CANVAS), cloth := false) -> Picture:
	var p := Picture.new()
	p.id = id
	p.info = info
	p.cloth = cloth
	p.guess = _guess(info)
	p.size = box
	p.custom_minimum_size = box
	return p


## True if file `id` has a drawing made for it (not one picked from its title).
static func has_own(id: String) -> bool:
	return Picture.new_free_has("_f_" + id)


## What the file is, in a word or two.
static func kind(id: String, info: Dictionary = {}) -> String:
	if KIND.has(id):
		return KIND[id]
	match _guess(info):
		"letter": return "Letter"
		"book": return "Book"
		"notice": return "Notice"
		"card": return "Card"
		"plaque": return "Plaque"
	return "Paper"


## The mark for the list: letter, book, notice, card, plaque, stone, music, thing or sheet.
static func family(id: String, info: Dictionary = {}) -> String:
	if KIND.has(id):
		return FAMILY.get(KIND[id], "sheet")
	var g := _guess(info)
	return g if g != "" else "sheet"


## Picks a drawing from a file's title and where it's kept, for a file with none of its own.
static func _guess(info: Dictionary) -> String:
	var t := str(info.get("title", "")).to_lower()
	var on := str(info.get("on", ""))
	if on == "book" or on == "plaque":
		return on
	for w in ["letter", "reply"]:
		if t.contains(w):
			return "letter"
	for w in ["log", "book", "journal", "diary", "ledger", "accounts", "roll"]:
		if t.contains(w):
			return "book"
	for w in ["notice", "rule", "placard", "roster", "rota", "chart", "index", "sign"]:
		if t.contains(w):
			return "notice"
	for w in ["card", "slip", "chit", "ticket"]:
		if t.contains(w):
			return "card"
	for w in ["plaque", "label"]:
		if t.contains(w):
			return "plaque"
	if on == "wall":
		return "notice"
	return ""


## Draws a list mark, 9 pixels square, with its top left corner at `at`.
static func draw_icon(c: CanvasItem, fam: String, at: Vector2, col: Color) -> void:
	var d := col.darkened(0.45)
	var x := at.x
	var y := at.y
	match fam:
		"letter":
			c.draw_rect(Rect2(x, y + 1, 9, 7), col)
			for k in 4:
				c.draw_rect(Rect2(x + 1 + k, y + 2 + k, 1, 1), d)
				c.draw_rect(Rect2(x + 7 - k, y + 2 + k, 1, 1), d)
		"book":
			c.draw_rect(Rect2(x + 1, y, 7, 9), col)
			c.draw_rect(Rect2(x + 1, y, 2, 9), d)
			c.draw_rect(Rect2(x + 4, y + 2, 3, 2), d)
		"notice":
			c.draw_rect(Rect2(x + 1, y + 1, 7, 8), col)
			c.draw_rect(Rect2(x + 4, y, 1, 2), UI.BLOOD)
			c.draw_rect(Rect2(x + 2, y + 3, 5, 1), d)
			c.draw_rect(Rect2(x + 2, y + 5, 5, 1), d)
			c.draw_rect(Rect2(x + 2, y + 7, 3, 1), d)
		"card":
			c.draw_rect(Rect2(x, y + 2, 9, 6), col)
			c.draw_rect(Rect2(x + 1, y + 4, 4, 1), d)
			c.draw_rect(Rect2(x + 1, y + 6, 6, 1), d)
		"plaque":
			c.draw_rect(Rect2(x, y + 2, 9, 5), col)
			c.draw_rect(Rect2(x + 1, y + 3, 1, 1), d)
			c.draw_rect(Rect2(x + 7, y + 3, 1, 1), d)
			c.draw_rect(Rect2(x + 2, y + 5, 5, 1), d)
		"stone":
			c.draw_rect(Rect2(x + 2, y, 5, 1), col)
			c.draw_rect(Rect2(x + 1, y + 1, 7, 8), col)
			c.draw_rect(Rect2(x + 4, y + 2, 1, 4), d)
			c.draw_rect(Rect2(x + 3, y + 3, 3, 1), d)
		"music":
			c.draw_rect(Rect2(x + 1, y, 7, 9), col)
			for k in 3:
				c.draw_rect(Rect2(x + 2, y + 2 + k * 2, 5, 1), d)
			c.draw_rect(Rect2(x + 3, y + 3, 1, 2), d)
			c.draw_rect(Rect2(x + 5, y + 5, 1, 2), d)
		"thing":
			c.draw_rect(Rect2(x + 2, y + 1, 5, 7), col)
			c.draw_rect(Rect2(x + 3, y, 3, 1), col)
			c.draw_rect(Rect2(x + 3, y + 3, 3, 3), d)
		_:
			c.draw_rect(Rect2(x + 1, y, 7, 9), col)
			c.draw_rect(Rect2(x + 2, y + 2, 5, 1), d)
			c.draw_rect(Rect2(x + 2, y + 4, 5, 1), d)
			c.draw_rect(Rect2(x + 2, y + 6, 3, 1), d)


class Picture extends Control:
	var id := ""
	var info := {}
	var cloth := false
	var guess := ""          # which stock drawing to use, for a file with none of its own
	var _r := RandomNumberGenerator.new()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	static func new_free_has(method: String) -> bool:
		var p := Picture.new()
		var has := p.has_method(method)
		p.free()
		return has

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if cloth:
			_cloth()
		var o := ((size - Vector2(CANVAS, CANVAS)) / 2.0).floor()
		draw_set_transform(o)
		_r.seed = hash(id) + 1993
		if has_method("_f_" + id):
			call("_f_" + id)
		else:
			match guess:
				"letter": _g_letter()
				"book": _g_book()
				"notice": _g_notice()
				"card": _g_card()
				"plaque": _g_plaque()
				_: _g_sheet()
		draw_set_transform(Vector2.ZERO)

	## Lamp light falling on a dark cloth, as in the item screen's viewfinder.
	func _cloth() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UI.FILL_DEEP)
		var c := size / 2.0 + Vector2(0, size.y * 0.08)
		var r := minf(size.x, size.y) * 0.62
		for k in 10:
			var t := 1.0 - k / 10.0
			draw_circle(c, r * t, Color(0.55, 0.42, 0.28, 0.018))
		for y in range(2, int(size.y), 4):
			draw_rect(Rect2(0, y, size.x, 1), Color(0, 0, 0, 0.18))

	# ------------------------------------------------------------ the brushes

	func box(x: float, y: float, w: float, h: float, c: Color) -> void:
		draw_rect(Rect2(x, y, w, h), c)

	func frame(x: float, y: float, w: float, h: float, c: Color) -> void:
		box(x, y, w, 1, c)
		box(x, y + h - 1, w, 1, c)
		box(x, y + 1, 1, h - 2, c)
		box(x + w - 1, y + 1, 1, h - 2, c)

	func line(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
		var dx := absi(x1 - x0)
		var dy := -absi(y1 - y0)
		var sx := 1 if x0 < x1 else -1
		var sy := 1 if y0 < y1 else -1
		var err := dx + dy
		while true:
			box(x0, y0, 1, 1, c)
			if x0 == x1 and y0 == y1:
				break
			var e2 := 2 * err
			if e2 >= dy:
				err += dy
				x0 += sx
			if e2 <= dx:
				err += dx
				y0 += sy

	func disc(cx: int, cy: int, r: int, c: Color) -> void:
		for dy in range(-r, r + 1):
			var half := int(floor(sqrt(float(r * r - dy * dy) + 0.6)))
			box(cx - half, cy + dy, half * 2 + 1, 1, c)

	func ring(cx: int, cy: int, r: int, c: Color) -> void:
		var x := r
		var y := 0
		var err := 1 - r
		while x >= y:
			for p: Vector2i in [Vector2i(x, y), Vector2i(y, x), Vector2i(-x, y), Vector2i(-y, x), Vector2i(x, -y), Vector2i(y, -x), Vector2i(-x, -y), Vector2i(-y, -x)]:
				box(cx + p.x, cy + p.y, 1, 1, c)
			y += 1
			if err < 0:
				err += 2 * y + 1
			else:
				x -= 1
				err += 2 * (y - x) + 1

	## Words in the 3x5 face. Returns the x after the last letter.
	func tiny(s: String, x: int, y: int, c: Color) -> int:
		for ch in s.to_upper():
			var g: String = TINY.get(ch, "")
			if g == "":
				x += 2 if ch == " " else 4
				continue
			var w := g.length() / 5
			for i in g.length():
				if g[i] == "1":
					box(x + i % w, y + i / w, 1, 1, c)
			x += w + 1
		return x

	func tiny_w(s: String) -> int:
		var w := 0
		for ch in s.to_upper():
			var g: String = TINY.get(ch, "")
			w += (2 if ch == " " else 4) if g == "" else g.length() / 5 + 1
		return w - 1

	func tiny_c(s: String, cx: int, y: int, c: Color) -> void:
		tiny(s, cx - tiny_w(s) / 2, y, c)

	## Words in the game's own face (5x7), for a heading big enough to read.
	func text(s: String, x: int, y: int, c: Color) -> void:
		draw_string(get_theme_default_font(), Vector2(x, y + 7), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)

	func text_w(s: String) -> int:
		return int(get_theme_default_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)

	func text_c(s: String, cx: int, y: int, c: Color) -> void:
		text(s, cx - text_w(s) / 2, y, c)

	func shadow(x: float, y: float, w: float, h: float, d := 2.0) -> void:
		box(x + d, y + d, w, h, Color(0, 0, 0, 0.42))

	## A sheet of paper: a soft shadow, a darker edge below and to the right, a few specks of age.
	func paper(x: int, y: int, w: int, h: int, c: Color, age := 0.5, shade := true) -> void:
		if shade:
			shadow(x, y, w, h)
		box(x, y, w, h, c)
		box(x, y, w, 1, c.lightened(0.10))
		box(x, y, 1, h, c.lightened(0.06))
		box(x + w - 1, y, 1, h, c.darkened(0.16))
		box(x, y + h - 1, w, 1, c.darkened(0.20))
		for i in int(w * h * 0.012 * age):
			box(x + _r.randi_range(1, w - 2), y + _r.randi_range(1, h - 2), 1, 1, c.darkened(_r.randf_range(0.05, 0.14)))

	## Browned edges, for paper that has been lying about for sixty years.
	func foxed(x: int, y: int, w: int, h: int, c := Color(0.42, 0.28, 0.12)) -> void:
		for i in int((w + h) * 0.9):
			var along := _r.randf()
			var side := _r.randi_range(0, 3)
			var depth := _r.randi_range(0, 3)
			var px := x + int(along * (w - 1))
			var py := y + int(along * (h - 1))
			match side:
				0: py = y + depth
				1: py = y + h - 1 - depth
				2: px = x + depth
				3: px = x + w - 1 - depth
			box(px, py, _r.randi_range(1, 2), 1, Color(c, _r.randf_range(0.18, 0.4)))

	## Faint ruled lines across a page.
	func rules(x: int, y: int, w: int, n: int, gap: int, c: Color) -> void:
		for i in n:
			box(x, y + i * gap, w, 1, c)

	## Lines of handwriting: `n` lines `gap` apart, the last one short. Returns the y below them.
	func hand(x: int, y: int, w: int, n: int, gap: int, ink: Color, last := 0.6, wild := 0.0) -> int:
		for i in n:
			var yy := y + i * gap
			var length := int(w * (last if i == n - 1 else 1.0)) - _r.randi_range(0, int(w * 0.14))
			var cx := x + (_r.randi_range(-1, 1) if wild > 0.0 else 0)
			var drift := 0.0
			while cx < x + length:
				var wl := mini(_r.randi_range(2, 7), x + length - cx)
				var up := 0
				for k in wl:
					if _r.randf() < 0.4:
						up = -1 if up == 0 else 0
					var py := yy + up + int(drift)
					box(cx + k, py, 1, 1, ink)
					if _r.randf() < 0.13:
						box(cx + k, py - 2, 1, 2, Color(ink, ink.a * 0.85))
					elif _r.randf() < 0.06:
						box(cx + k, py + 1, 1, 2, Color(ink, ink.a * 0.85))
				cx += wl + _r.randi_range(1, 2)
				drift += _r.randf_range(-wild, wild * 1.6)
		return y + n * gap

	## Lines from a typewriter: even, square, every letter the same weight.
	func typed(x: int, y: int, w: int, n: int, gap: int, ink: Color, last := 0.6) -> int:
		var c := Color(ink, ink.a * 0.78)
		for i in n:
			var yy := y + i * gap
			var length := int(w * (last if i == n - 1 else 1.0)) - _r.randi_range(0, int(w * 0.10))
			var cx := x
			while cx < x + length:
				var wl := mini(_r.randi_range(1, 6), x + length - cx)
				box(cx, yy, wl, 1, c)
				if wl > 2 and _r.randf() < 0.5:
					box(cx + _r.randi_range(0, wl - 1), yy - 1, 1, 1, Color(ink, ink.a * 0.5))
				cx += wl + 1
		return y + n * gap

	## Lines of small print: set by a printer, justified.
	func printed(x: int, y: int, w: int, n: int, gap: int, ink: Color, last := 0.7) -> int:
		var c := Color(ink, ink.a * 0.55)
		for i in n:
			var yy := y + i * gap
			var length := int(w * (last if i == n - 1 else 1.0))
			box(x, yy, length, 1, c)
			for k in int(length / 7.0):
				box(x + _r.randi_range(1, maxi(1, length - 2)), yy, 1, 1, Color(ink, ink.a * 0.18))
		return y + n * gap

	## A name signed with a flourish.
	func autograph(x: int, y: int, w: int, ink: Color) -> void:
		var py := y
		for k in w:
			py = y + int(round(sin(k * 0.9 + _r.randf() * 0.4) * 1.6))
			box(x + k, py, 1, 1, ink)
			if k % 5 == 2:
				box(x + k, py - 2, 1, 2, ink)
		line(x - 1, y + 3, x + w + 2, y + 2, Color(ink, ink.a * 0.7))

	## Paragraphs of handwriting filling a page, a short greeting first if `greet`.
	func hand_page(x: int, y: int, w: int, bottom: int, gap: int, ink: Color, greet := true, wild := 0.0) -> int:
		if greet:
			hand(x, y, int(w * 0.45), 1, gap, ink, 1.0, wild)
			y += gap * 2
		while y + gap * 2 <= bottom:
			var n := mini(_r.randi_range(2, 4), (bottom - y) / gap)
			y = hand(x, y, w, n, gap, ink, _r.randf_range(0.35, 0.8), wild) + gap
		return y

	func typed_page(x: int, y: int, w: int, bottom: int, gap: int, ink: Color) -> int:
		while y + gap * 2 <= bottom:
			var n := mini(_r.randi_range(2, 4), (bottom - y) / gap)
			y = typed(x, y, w, n, gap, ink, _r.randf_range(0.35, 0.8)) + gap
		return y

	func fold(x: int, y: int, w: int, c: Color) -> void:
		box(x + 1, y, w - 2, 1, c.darkened(0.14))
		box(x + 1, y + 1, w - 2, 1, c.lightened(0.07))

	## A ring left by a cup.
	func cup_ring(cx: int, cy: int, r: int) -> void:
		ring(cx, cy, r, Color(0.36, 0.22, 0.10, 0.30))
		ring(cx, cy, r - 1, Color(0.36, 0.22, 0.10, 0.12))

	## A patch gone dark with damp.
	func damp(cx: int, cy: int, r: int, c := Color(0.25, 0.22, 0.16, 0.16)) -> void:
		disc(cx, cy, r, c)
		disc(cx + _r.randi_range(-2, 2), cy + _r.randi_range(-1, 2), maxi(1, r - 2), c)

	func blot(cx: int, cy: int, c: Color) -> void:
		disc(cx, cy, 1, c)
		box(cx + 2, cy + 1, 1, 1, c)
		box(cx - 1, cy - 2, 1, 1, c)

	## A drawing pin with a round head.
	func pin(x: int, y: int, c := Color(0.70, 0.14, 0.11)) -> void:
		box(x + 1, y + 2, 3, 3, Color(0, 0, 0, 0.35))
		box(x, y, 3, 3, c)
		box(x, y, 1, 1, c.lightened(0.45))
		box(x + 2, y + 2, 1, 1, c.darkened(0.4))

	func tack(x: int, y: int) -> void:
		pin(x, y, GOLD)

	func tape(x: int, y: int, w: int, h: int) -> void:
		box(x, y, w, h, Color(0.86, 0.80, 0.56, 0.55))
		box(x, y, w, 1, Color(1, 1, 1, 0.18))

	func paperclip(x: int, y: int) -> void:
		var c := Color(0.62, 0.63, 0.66)
		frame(x, y, 5, 12, c)
		frame(x + 2, y + 3, 3, 7, c.darkened(0.25))
		box(x + 1, y + 1, 1, 1, Color(1, 1, 1, 0.5))

	func staple(x: int, y: int) -> void:
		box(x, y, 5, 1, Color(0.62, 0.63, 0.66))
		box(x, y + 1, 5, 1, Color(0, 0, 0, 0.25))

	## A blob of sealing wax.
	func wax(cx: int, cy: int, r: int, c := Color(0.55, 0.10, 0.08)) -> void:
		disc(cx + 1, cy + 1, r, Color(0, 0, 0, 0.3))
		disc(cx, cy, r, c)
		ring(cx, cy, r, c.darkened(0.3))
		ring(cx, cy, maxi(1, r - 2), c.lightened(0.12))
		box(cx - r / 2, cy - r / 2, 2, 1, c.lightened(0.4))

	## A rubber stamp: a box and a word, a little worn.
	func stamp(x: int, y: int, word: String, c: Color) -> void:
		var w := tiny_w(word) + 6
		var ink := Color(c, 0.78)
		frame(x, y, w, 11, ink)
		frame(x + 1, y + 1, w - 2, 9, Color(c, 0.3))
		tiny(word, x + 3, y + 3, ink)
		for i in 5:
			box(x + _r.randi_range(1, w - 2), y + _r.randi_range(1, 9), 2, 1, Color(1, 1, 1, 0.10))

	## The Fellowship's mark: a clock face stopped at eight minutes to midnight.
	func clock(cx: int, cy: int, r: int, c: Color, face := Color(0, 0, 0, 0)) -> void:
		if face.a > 0.0:
			disc(cx, cy, r, face)
		ring(cx, cy, r, c)
		line(cx, cy, cx - 1, cy - r + 2, c)                       # the hour hand, just short of twelve
		line(cx, cy, cx - r + 2, cy - r / 2, c)                   # the minute hand, at fifty-two
		if r >= 6:
			box(cx, cy - r + 1, 1, 1, c)
			box(cx, cy + r - 1, 1, 1, c)
			box(cx - r + 1, cy, 1, 1, c)
			box(cx + r - 1, cy, 1, 1, c)

	## Perennial Biosciences' letterhead: a teal band with the name reversed out of it.
	func perennial(x: int, y: int, w: int) -> void:
		box(x, y, w, 8, TEAL)
		box(x + 2, y + 2, 4, 4, Color(0.85, 0.90, 0.86))
		box(x + 3, y + 3, 2, 2, TEAL)
		tiny("PERENNIAL", x + 9, y + 2, Color(0.85, 0.90, 0.86))

	func envelope(x: int, y: int, w: int, h: int, c: Color, stamped := true, marked := true) -> void:
		shadow(x, y, w, h)
		box(x, y, w, h, c)
		box(x, y, w, 1, c.lightened(0.1))
		box(x + w - 1, y, 1, h, c.darkened(0.16))
		box(x, y + h - 1, w, 1, c.darkened(0.2))
		# the flap
		line(x + 1, y + 1, x + w / 2, y + h / 2, c.darkened(0.22))
		line(x + w - 2, y + 1, x + w / 2, y + h / 2, c.darkened(0.22))
		if stamped:
			box(x + w - 12, y + 3, 9, 10, Color(0.55, 0.22, 0.20))
			frame(x + w - 12, y + 3, 9, 10, c.lightened(0.15))
			box(x + w - 9, y + 6, 3, 4, Color(0.80, 0.62, 0.55))
		if marked:
			ring(x + w - 17, y + 9, 5, Color(BLACK, 0.5))
			for k in 3:
				box(x + w - 26, y + 6 + k * 3, 8, 1, Color(BLACK, 0.4))

	## A bound book, shut, seen from above: spine on the left, pages showing at the right and foot.
	func book(x: int, y: int, w: int, h: int, cover: Color, spine := 6) -> void:
		shadow(x, y, w + 2, h + 2, 3.0)
		box(x + 2, y + 2, w, h, Color(0.78, 0.74, 0.62))                 # the pages
		for k in range(y + 4, y + h + 1, 2):
			box(x + w, k, 2, 1, Color(0.60, 0.56, 0.46))
		box(x, y, w, h, cover)
		box(x, y, spine, h, cover.darkened(0.28))
		box(x + spine, y, 1, h, cover.darkened(0.45))
		box(x, y, w, 1, cover.lightened(0.14))
		box(x, y + h - 1, w, 1, cover.darkened(0.3))
		box(x + w - 1, y, 1, h, cover.darkened(0.2))
		for i in int(w * h * 0.01):
			box(x + _r.randi_range(1, w - 2), y + _r.randi_range(1, h - 2), 1, 1, cover.darkened(_r.randf_range(0.08, 0.2)))

	## A paper label stuck on a cover, with a word or two on it.
	func label(x: int, y: int, w: int, h: int, a: String, b := "", ink := BLACK, c := CREAM) -> void:
		box(x, y, w, h, c)
		frame(x, y, w, h, c.darkened(0.3))
		if b == "":
			tiny_c(a, x + w / 2, y + (h - 5) / 2, ink)
		else:
			tiny_c(a, x + w / 2, y + h / 2 - 6, ink)
			tiny_c(b, x + w / 2, y + h / 2 + 1, ink)

	## A book lying open: two pages, the cover showing round the edge. Returns the two pages'
	## rectangles (inside their margins) as [left, right].
	func open_book(x: int, y: int, w: int, h: int, cover: Color, page := CREAM) -> Array:
		shadow(x, y, w, h, 3.0)
		box(x, y, w, h, cover)
		box(x, y + h - 1, w, 1, cover.darkened(0.35))
		var half := w / 2
		box(x + 2, y + 2, half - 2, h - 5, page)
		box(x + half, y + 2, half - 2, h - 5, page)
		# the pages under these ones
		box(x + 2, y + h - 3, w - 4, 1, page.darkened(0.25))
		# the gutter
		for k in 4:
			box(x + half - 1 - k, y + 2, 1, h - 5, Color(0, 0, 0, 0.16 - k * 0.04))
			box(x + half + k, y + 2, 1, h - 5, Color(0, 0, 0, 0.16 - k * 0.04))
		box(x + 2, y + 2, w - 4, 1, page.lightened(0.1))
		for i in int(w * h * 0.006):
			box(x + _r.randi_range(3, w - 4), y + _r.randi_range(3, h - 5), 1, 1, page.darkened(_r.randf_range(0.05, 0.12)))
		return [Rect2i(x + 5, y + 6, half - 11, h - 13), Rect2i(x + half + 6, y + 6, half - 11, h - 13)]

	## A ribbon marking a page, hanging out of the foot of a book.
	func ribbon(x: int, y: int, h: int, c: Color) -> void:
		box(x, y, 2, h, c)
		box(x, y + h, 1, 2, c)
		box(x + 1, y + h, 1, 1, c.darkened(0.3))

	## A reporter's notebook: a wire spiral along the top.
	func spiral(x: int, y: int, w: int) -> void:
		for k in range(x + 3, x + w - 3, 4):
			box(k, y - 2, 2, 4, Color(0.62, 0.63, 0.66))
			box(k, y - 2, 1, 1, Color(1, 1, 1, 0.5))
			box(k, y + 1, 2, 1, Color(0, 0, 0, 0.5))

	## A torn edge along the bottom or left of a sheet: bites taken out of it.
	func torn_bottom(x: int, y: int, w: int, bg := Color(0.03, 0.028, 0.03)) -> void:
		var k := x
		while k < x + w:
			var bw := _r.randi_range(2, 5)
			var bh := _r.randi_range(1, 3)
			box(k, y - bh + 1, bw, bh + 3, bg)
			k += bw + _r.randi_range(0, 2)

	func torn_left(x: int, y: int, h: int, bg := Color(0.03, 0.028, 0.03)) -> void:
		var k := y
		while k < y + h:
			var bh := _r.randi_range(2, 5)
			var bw := _r.randi_range(1, 3)
			box(x - 3, k, bw + 3, bh, bg)
			k += bh + _r.randi_range(0, 2)

	## A brass plate, screwed on at the corners.
	func brass(x: int, y: int, w: int, h: int) -> void:
		shadow(x, y, w, h)
		var b := Color(0.62, 0.48, 0.20)
		box(x, y, w, h, b)
		for k in h:
			var t := float(k) / float(h)
			box(x, y + k, w, 1, b.lightened(0.22 * (1.0 - absf(t - 0.3) * 2.0)) if t < 0.8 else b.darkened(0.15))
		frame(x, y, w, h, b.darkened(0.45))
		frame(x + 1, y + 1, w - 2, h - 2, b.lightened(0.3))
		for p: Vector2i in [Vector2i(x + 4, y + 4), Vector2i(x + w - 5, y + 4), Vector2i(x + 4, y + h - 5), Vector2i(x + w - 5, y + h - 5)]:
			box(p.x - 1, p.y - 1, 3, 3, b.darkened(0.4))
			box(p.x, p.y, 1, 1, b.lightened(0.35))

	## A sheet on a clipboard.
	func clipboard(x: int, y: int, w: int, h: int, sheet := WHITE) -> void:
		shadow(x, y, w, h, 3.0)
		box(x, y, w, h, Color(0.36, 0.24, 0.13))
		box(x, y, w, 1, Color(0.46, 0.32, 0.18))
		box(x, y + h - 1, w, 1, Color(0.2, 0.13, 0.07))
		paper(x + 3, y + 6, w - 6, h - 9, sheet, 0.4, false)
		box(x + w / 2 - 9, y - 2, 18, 8, Color(0.55, 0.56, 0.60))
		box(x + w / 2 - 9, y - 2, 18, 1, Color(0.80, 0.81, 0.84))
		box(x + w / 2 - 6, y + 5, 12, 2, Color(0.30, 0.31, 0.34))
		box(x + w / 2 - 2, y - 4, 4, 3, Color(0.40, 0.41, 0.44))

	## A corked or capped bottle of the tonic.
	func bottle(x: int, y: int, glass: Color, cap: Color) -> void:
		box(x + 3, y, 4, 3, cap)
		box(x + 3, y + 3, 4, 4, glass.darkened(0.1))
		box(x + 1, y + 7, 8, 2, glass)
		box(x, y + 9, 10, 17, glass)
		box(x, y + 25, 10, 1, glass.darkened(0.3))
		box(x + 1, y + 10, 1, 13, glass.lightened(0.35))
		box(x + 8, y + 9, 2, 17, glass.darkened(0.18))

	## A big key with a round bow.
	func key(x: int, y: int, length: int, c: Color) -> void:
		ring(x + 4, y + 4, 4, c)
		ring(x + 4, y + 4, 3, c.darkened(0.2))
		box(x + 8, y + 3, length, 2, c)
		box(x + 8 + length - 5, y + 5, 2, 3, c)
		box(x + 8 + length - 2, y + 5, 2, 4, c)
		box(x + 8, y + 3, length, 1, c.lightened(0.25))

	# ------------------------------------------------------------ files with no drawing of their own

	func _g_sheet() -> void:
		paper(27, 13, 58, 84, CREAM)
		hand_page(33, 22, 46, 90, 5, BLACK, false)

	func _g_letter() -> void:
		envelope(14, 12, 56, 34, CREAM.darkened(0.08))
		paper(34, 24, 56, 78, CREAM)
		hand_page(39, 33, 46, 88, 5, SEPIA)
		autograph(62, 94, 18, SEPIA)

	func _g_book() -> void:
		book(27, 14, 56, 82, Color(0.30, 0.16, 0.12))
		label(41, 30, 34, 16, str(info.get("date", "")).right(4) if str(info.get("date", "")).right(4).is_valid_int() else "LOG")

	func _g_notice() -> void:
		paper(24, 14, 64, 84, CREAM)
		pin(54, 16)
		box(31, 26, 50, 2, BLACK)
		printed(31, 34, 50, 10, 5, BLACK)

	func _g_card() -> void:
		paper(18, 34, 76, 46, WHITE)
		frame(21, 37, 70, 40, Color(BLACK, 0.3))
		hand(27, 46, 58, 5, 6, BLACK)

	func _g_plaque() -> void:
		brass(12, 36, 88, 40)
		for k in 3:
			box(24, 47 + k * 7, 64 - k * 10, 1, Color(0.25, 0.17, 0.06))

	# ------------------------------------------------------------ what a reporter arrives with

	## Nell Garrow's letter: ruled writing paper in blue ink, its envelope under it.
	func _f_nell_letter() -> void:
		envelope(12, 10, 60, 36, Color(0.82, 0.80, 0.72))
		paper(34, 22, 58, 80, LINED)
		rules(36, 33, 54, 12, 5, Color(0.45, 0.58, 0.78, 0.30))
		box(41, 23, 1, 78, Color(0.75, 0.35, 0.35, 0.35))
		hand(44, 32, 30, 1, 5, BLUE, 1.0)
		var y := 42
		for n in [4, 3, 3]:
			y = hand(44, y, 44, n, 5, BLUE, 0.6) + 5
		autograph(64, 96, 20, BLUE)
		fold(34, 48, 58, LINED)
		fold(34, 75, 58, LINED)

	## The city desk's assignment: copy paper, typed, the editor's initials in grease pencil.
	func _f_assignment() -> void:
		paper(25, 12, 62, 86, NEWS)
		tiny("THE COURIER", 31, 17, BLACK)
		box(30, 24, 52, 1, BLACK)
		box(30, 26, 52, 1, Color(BLACK, 0.4))
		tiny("REPORTER NO.", 31, 31, Color(BLACK, 0.85))
		var y := 41
		for n in [4, 4, 2]:
			y = typed(31, y, 50, n, 4, BLACK, 0.6) + 4
		# F.D., big, in red grease pencil
		tiny("F.D.", 66, 88, RED)
		box(64, 95, 18, 1, RED)
		cup_ring(38, 80, 8)
		paperclip(77, 9)

	## The city desk's evidence board: a corkboard, three index cards in a row, red string to a
	## photograph of the compound, and F.D.'s note in grease pencil along the bottom.
	func _f_evidence_board() -> void:
		box(8, 16, 96, 78, Color(0.20, 0.13, 0.07))
		box(11, 19, 90, 72, Color(0.62, 0.45, 0.27))
		for k in 40:
			box(12 + _r.randi_range(0, 86), 20 + _r.randi_range(0, 68), 1, 1, Color(0.40, 0.27, 0.14, 0.5))
		# the compound, from the road
		paper(40, 23, 32, 22, WHITE, 0.2)
		box(42, 25, 28, 18, Color(0.22, 0.24, 0.25))
		box(46, 31, 20, 12, Color(0.12, 0.12, 0.13))
		box(54, 27, 4, 4, Color(0.12, 0.12, 0.13))
		pin(56, 22)
		# three cards, and the string from each to the picture
		for i in 3:
			var x := 15 + i * 30
			line(x + 12, 52, 56, 40, Color(0.70, 0.14, 0.11))
			paper(x, 50, 24, 18, WHITE, 0.3)
			box(x + 2, 53, 20, 1, Color(0.70, 0.14, 0.11, 0.6))
			typed(x + 2, 57, 20, 2, 4, BLACK, 0.5)
			pin(x + 12, 50)
		# F.D., in grease pencil
		hand(16, 76, 60, 1, 5, RED, 1.0, 0.3)
		tiny("F.D.", 80, 76, RED)

	# ------------------------------------------------------------ Foyer

	## Rules for visitors: printed in 1972, the stopped clock at the head, six rules.
	func _f_visitor_rules() -> void:
		paper(22, 10, 68, 92, CREAM)
		frame(25, 13, 62, 86, Color(SEPIA, 0.6))
		clock(56, 23, 6, SEPIA)
		tiny_c("WELCOME, GUEST", 56, 33, SEPIA)
		box(34, 41, 44, 1, Color(SEPIA, 0.5))
		for i in 6:
			var y := 46 + i * 8
			tiny(str(i + 1), 29, y, SEPIA)
			printed(35, y + 1, 48, 2, 3, SEPIA, 0.3 + _r.randf() * 0.6)
		tack(54, 6)

	## The front desk log: open at tonight, the time given once and then found unchanged.
	func _f_desk_log() -> void:
		var pages := open_book(8, 20, 96, 74, Color(0.24, 0.13, 0.09))
		var l: Rect2i = pages[0]
		var r: Rect2i = pages[1]
		for pg: Rect2i in [l, r]:
			rules(pg.position.x - 2, pg.position.y + 5, pg.size.x + 4, 10, 6, Color(0.40, 0.50, 0.70, 0.22))
		box(l.position.x + 10, l.position.y - 3, 1, l.size.y + 5, Color(0.70, 0.30, 0.30, 0.4))
		box(r.position.x + 17, r.position.y - 3, 1, r.size.y + 5, Color(0.70, 0.30, 0.30, 0.4))
		for i in 9:
			hand(l.position.x, l.position.y + 4 + i * 6, 8, 1, 6, Color(SEPIA, 0.7), 1.0)
			hand(l.position.x + 13, l.position.y + 4 + i * 6, l.size.x - 14, 1, 6, Color(SEPIA, 0.7), 0.5 + _r.randf() * 0.5)
		# tonight: five entries, the time against the first, and again where the last one ends
		var y := r.position.y + 2
		tiny("11:52", r.position.x - 2, y, BLACK)
		for n: int in [1, 2, 2, 1]:
			y = hand(r.position.x + 20, y + 2, r.size.x - 20, n, 5, BLACK, 0.8) + 2
		y = hand(r.position.x + 20, y + 2, r.size.x - 20, 1, 5, BLACK, 1.0)
		tiny("11:52", r.position.x + 20, y, BLACK)
		ribbon(54, 86, 9, RED)
		# the pen, laid in the gutter
		box(50, 30, 2, 30, Color(0.10, 0.10, 0.12))
		box(50, 60, 2, 4, GOLD)

	# ------------------------------------------------------------ East Hallway

	## June's diary: a small cloth book, open at its first page, her name inside the cover.
	func _diary(pages_done: int) -> Array:
		var pages := open_book(10, 18, 92, 76, Color(0.36, 0.22, 0.30), Color(0.87, 0.84, 0.76))
		for pg: Rect2i in pages:
			rules(pg.position.x - 1, pg.position.y + 6, pg.size.x + 2, 11, 5, Color(0.45, 0.55, 0.72, 0.22))
		ribbon(52, 88, 8, Color(0.62, 0.50, 0.20))
		return pages

	func _f_june_1() -> void:
		var pages := _diary(0)
		var l: Rect2i = pages[0]
		var r: Rect2i = pages[1]
		# inside the cover: marbled paper, and a bookplate
		box(l.position.x - 3, l.position.y - 4, l.size.x + 5, l.size.y + 6, Color(0.62, 0.52, 0.50))
		for i in 40:
			box(l.position.x - 2 + _r.randi_range(0, l.size.x + 2), l.position.y - 3 + _r.randi_range(0, l.size.y + 3), _r.randi_range(2, 4), 1, Color(0.48, 0.36, 0.40, 0.6))
		label(l.position.x + 2, l.position.y + 18, l.size.x - 5, 20, "JUNE", "HADLEY", BLUE)
		tiny("SEP 12", r.position.x, r.position.y - 1, BLUE)
		hand_page(r.position.x, r.position.y + 10, r.size.x, r.position.y + r.size.y + 2, 5, BLUE, false)

	## The warden's chit: a slip of buff paper in a square hand, a red lamp and a green one.
	func _f_door_lamps() -> void:
		paper(22, 26, 68, 60, BUFF)
		box(54, 29, 3, 3, Color(0.2, 0.2, 0.22))          # the nail it hangs on
		box(55, 30, 1, 1, Color(0.6, 0.6, 0.64))
		tiny("BROTHERS.", 28, 36, BLACK)
		disc(32, 49, 3, RED)
		box(31, 47, 1, 1, Color(1, 0.6, 0.5))
		tiny("LOCKED", 39, 47, BLACK)
		disc(32, 59, 3, Color(0.16, 0.52, 0.22))
		box(31, 57, 1, 1, Color(0.6, 1, 0.6))
		tiny("YOU MAY PASS", 39, 57, BLACK)
		for i in 3:
			box(28, 68 + i * 4, 44 - i * 9, 1, Color(BLACK, 0.7))
		tiny("A.T.", 72, 77, BLACK)

	# ------------------------------------------------------------ Records Room

	## The phone company's card for leased line 14, a pencilled note added years later.
	func _f_line_card() -> void:
		paper(16, 28, 80, 56, MANILA)
		disc(24, 36, 2, Color(0.03, 0.028, 0.03))             # punched for a card file
		# the telephone company's bell
		disc(89, 36, 3, BLACK)
		box(85, 39, 9, 1, BLACK)
		box(89, 41, 1, 1, BLACK)
		tiny("LEASED LINE 14", 29, 34, BLACK)
		box(21, 43, 70, 1, Color(BLACK, 0.6))
		for i in 3:
			typed(22, 48 + i * 6, 16, 1, 4, BLACK, 1.0)
			box(40, 49 + i * 6, 50, 1, Color(BLACK, 0.3))
			typed(41, 48 + i * 6, 40, 1, 4, BLACK, 0.5 + _r.randf() * 0.4)
		hand(22, 69, 68, 3, 4, Color(PENCIL, 0.7), 0.5)

	## The Founder's rule for his warden, 1936: laid paper, sepia ink, three things forbidden.
	func _founder_paper(x: int, y: int, w: int, h: int) -> void:
		paper(x, y, w, h, AGED, 0.8)
		foxed(x, y, w, h)

	func _f_warden_rule() -> void:
		_founder_paper(26, 12, 60, 86)
		hand(32, 20, 30, 1, 5, SEPIA, 1.0)
		hand(32, 28, 48, 2, 5, SEPIA, 0.7)
		for i in 3:
			# three rooms he may not enter, each struck with a cross
			line(32, 42 + i * 10, 36, 46 + i * 10, RED)
			line(36, 42 + i * 10, 32, 46 + i * 10, RED)
			hand(40, 43 + i * 10, 40, 2, 4, SEPIA, 0.5)
		hand(32, 74, 48, 2, 5, SEPIA, 0.5)
		autograph(58, 90, 20, SEPIA)
		key(30, 86, 14, Color(SEPIA, 0.55))

	## The reply that went out with every bottle: the Fellowship's letterhead, his photograph clipped on.
	func _f_mail_order() -> void:
		paper(24, 12, 62, 86, CREAM, 0.7)
		clock(55, 21, 5, SEPIA)
		tiny_c("THE QUIET HOUR", 55, 29, SEPIA)
		box(32, 36, 46, 1, Color(SEPIA, 0.5))
		hand(30, 42, 26, 1, 5, SEPIA, 1.0)
		var y := 50
		for n in [3, 4]:
			y = hand(30, y, 50, n, 5, SEPIA, 0.6) + 4
		autograph(56, 90, 22, SEPIA)
		# the photograph, clipped to the corner: the Founder, as he always looks
		shadow(64, 6, 24, 30)
		box(64, 6, 24, 30, Color(0.84, 0.80, 0.70))
		box(66, 8, 20, 22, Color(0.36, 0.28, 0.20))
		disc(76, 16, 4, Color(0.70, 0.60, 0.46))
		box(70, 22, 12, 8, Color(0.14, 0.11, 0.09))
		box(75, 21, 2, 3, Color(0.80, 0.76, 0.66))
		paperclip(79, 3)

	# ------------------------------------------------------------ Welcome Hall

	## The Judge's letter to the Circle: heavy white paper, a diamond engraved at its head.
	func _f_diamond_letter() -> void:
		paper(25, 11, 62, 88, WHITE, 0.3)
		for k in 6:
			box(56 - k, 15 + k, k * 2 + 1, 1, GOLD)
			box(56 - k, 27 - k, k * 2 + 1, 1, GOLD.darkened(0.2))
		box(55, 17, 2, 3, Color(1, 1, 0.9, 0.7))
		box(35, 33, 42, 1, GOLD)
		typed(31, 39, 26, 1, 4, BLACK, 1.0)
		var y := 46
		for n in [3, 2, 4]:
			y = typed(31, y, 50, n, 4, BLACK, 0.6) + 3
		autograph(54, 90, 24, BLACK)
		fold(25, 40, 62, WHITE)
		fold(25, 70, 62, WHITE)

	## The plaque under the Founder's portrait, and what someone scratched into it.
	func _f_portrait_plaque() -> void:
		brass(8, 30, 96, 52)
		var e := Color(0.22, 0.15, 0.05)
		tiny_c("FATHER SILAS ASHGROVE", 56, 38, e)
		tiny_c("1931", 38, 48, e)
		box(50, 50, 12, 1, e)
		tiny_c("1961", 74, 48, e)
		box(20, 57, 72, 1, Color(e, 0.5))
		# scratched in with something sharp
		var s := Color(0.95, 0.88, 0.62)
		tiny("HE WAS 41", 18, 62, s)
		tiny("COUNT.", 62, 70, s)
		line(16, 69, 52, 71, Color(s, 0.6))
		line(60, 77, 88, 76, Color(s, 0.5))

	## The usher's note: who sits where at the Founder's table, drawn out.
	func _f_usher_note() -> void:
		paper(24, 16, 64, 80, CREAM)
		hand(30, 23, 40, 1, 5, PENCIL, 1.0)
		# the table, the Founder at its head, the Circle down both sides by gift
		box(46, 36, 20, 30, Color(0.50, 0.36, 0.22))
		frame(46, 36, 20, 30, Color(0.30, 0.20, 0.12))
		disc(56, 32, 2, RED)
		for i in 3:
			disc(42, 42 + i * 9, 2, PENCIL)
			disc(70, 42 + i * 9, 2, PENCIL)
			tiny(str(i * 2 + 2), 34, 40 + i * 9, PENCIL)
			tiny(str(i * 2 + 1), 75, 40 + i * 9, PENCIL)
		hand(30, 74, 52, 3, 5, PENCIL, 0.5)
		tiny("H.", 76, 88, PENCIL)
		fold(24, 55, 64, CREAM)

	# ------------------------------------------------------------ Chapel

	## The first sermon, November 1931, in the Founder's hand: the minute he keeps, at its head.
	func _f_first_sermon() -> void:
		_founder_paper(24, 10, 64, 90)
		clock(56, 24, 9, SEPIA, Color(0.80, 0.73, 0.56))
		tiny_c("11:52", 56, 37, SEPIA)
		var y := 47
		for n in [3, 3, 2]:
			y = hand(30, y, 52, n, 5, SEPIA, 0.6) + 4
		autograph(60, 93, 20, SEPIA)
		blot(36, 90, Color(SEPIA, 0.7))

	## A page of the Founder's Book of Hours: the hour's red initial, its name, his hand, and the
	## hour's own mark in the corner (the evening lamp, the moon, the stopped clock, the bell).
	func _hours_page(word: String) -> void:
		_founder_paper(20, 8, 72, 94)
		frame(23, 11, 66, 88, Color(RED, 0.35))
		box(27, 16, 13, 13, RED)
		text_c(word.substr(0, 1), 34, 19, CREAM)
		tiny_c(word.to_upper(), 58, 20, RED)
		var y := 36
		for n in [3, 3, 2]:
			y = hand(27, y, 58, n, 5, SEPIA, 0.6) + 3
		autograph(62, 92, 18, SEPIA)

	func _f_hours_vespers() -> void:
		_hours_page("Vespers")
		# the evening lamp
		box(78, 24, 6, 5, Color(SEPIA, 0.8))
		box(80, 19, 2, 5, GOLD)
		box(80, 18, 2, 1, Color(1.0, 0.85, 0.4))

	func _f_hours_compline() -> void:
		_hours_page("Compline")
		# the moon, before sleep
		ring(81, 22, 5, Color(SEPIA, 0.8))
		box(81, 17, 5, 10, Color(AGED, 1.0))

	func _f_hours_matins() -> void:
		_hours_page("Matins")
		clock(81, 22, 5, SEPIA, Color(0.80, 0.73, 0.56))

	func _f_hours_lauds() -> void:
		_hours_page("Lauds")
		# the bell, never rung for it
		box(78, 18, 6, 2, Color(SEPIA, 0.8))
		box(77, 20, 8, 6, Color(SEPIA, 0.8))
		box(75, 26, 12, 2, Color(SEPIA, 0.8))
		box(80, 28, 2, 2, GOLD)
		line(74, 16, 88, 30, RED)

	## The cantor's note about the hymn board: three numbers that change every night.
	func _f_choir_note() -> void:
		paper(24, 14, 64, 84, CREAM)
		tape(48, 11, 16, 6)
		hand(30, 24, 44, 2, 5, BLACK, 0.6)
		# the board: three slots
		box(38, 38, 36, 30, Color(0.20, 0.11, 0.06))
		box(48, 35, 16, 3, Color(0.20, 0.11, 0.06))
		for i in 3:
			box(42, 41 + i * 9, 28, 7, Color(0.80, 0.77, 0.68))
			tiny_c("?", 56, 42 + i * 9, BLACK)
		line(78, 44, 74, 44, RED)
		line(78, 44, 76, 42, RED)
		line(78, 44, 76, 46, RED)
		tiny("1ST", 80, 42, RED)
		hand(30, 74, 52, 3, 5, BLACK, 0.5)

	## Lenore's prayer card, 1929: a lamb in the corner, a child's capitals.
	func _f_lenore_card() -> void:
		paper(14, 24, 84, 64, Color(0.90, 0.88, 0.80), 0.6)
		frame(17, 27, 78, 58, Color(0.50, 0.62, 0.76, 0.8))
		# the lamb, in the corner
		var wool := Color(0.97, 0.96, 0.92)
		disc(82, 68, 5, wool)
		disc(77, 69, 4, wool)
		disc(86, 70, 3, wool)
		box(73, 63, 5, 5, Color(0.86, 0.80, 0.72))
		box(74, 65, 1, 1, BLACK)
		box(77, 74, 1, 4, Color(0.3, 0.26, 0.24))
		box(85, 74, 1, 4, Color(0.3, 0.26, 0.24))
		box(70, 78, 22, 1, Color(0.36, 0.56, 0.30))
		# her writing: big letters, not on a line
		var crayon := Color(0.20, 0.24, 0.50)
		var words := ["DEAR GOD", "PLEASE"]
		for i in words.size():
			var x := 22
			for ch in words[i]:
				if ch == " ":
					x += 4
					continue
				text(ch, x, 31 + i * 11 + _r.randi_range(-1, 1), crayon)
				x += text_w(ch) + 1
		for i in 2:
			for k in range(22, 68 - i * 14, 3):
				box(k, 58 + i * 7 + _r.randi_range(-1, 1), 2, 2, Color(crayon, 0.75))
		tiny("LENORE, AGE 8", 22, 73, crayon)

	# ------------------------------------------------------------ Infirmary

	## Sister Kell's dosing log: names down the page, two of them struck off.
	func _f_dosing_log() -> void:
		var pages := open_book(8, 20, 96, 74, Color(0.16, 0.26, 0.24), WHITE)
		var l: Rect2i = pages[0]
		var r: Rect2i = pages[1]
		tiny("TRIAL 9", l.position.x, l.position.y - 2, BLACK)
		box(l.position.x, l.position.y + 5, l.size.x, 1, BLACK)
		for i in 3:
			var y := l.position.y + 12 + i * 12
			hand(l.position.x, y, 20, 1, 5, BLUE, 1.0)
			hand(l.position.x + 2, y + 5, l.size.x - 4, 1, 5, Color(BLUE, 0.6), 0.8)
			if i < 2:
				box(l.position.x - 1, y - 1, 24, 1, RED)
			# the evening cup, ticked
			for k in 3:
				box(l.position.x + 24 + k * 4, y - 1, 2, 2, Color(BLACK, 0.5 if (i < 2 and k > 0) else 0.0))
		# the cup itself, drawn in the margin of the facing page
		box(r.position.x + 12, r.position.y + 2, 12, 2, Color(0.5, 0.5, 0.52))
		box(r.position.x + 13, r.position.y + 4, 10, 8, Color(0.66, 0.66, 0.68))
		box(r.position.x + 14, r.position.y + 5, 8, 3, BLOOM)
		box(r.position.x + 15, r.position.y + 12, 6, 1, Color(0.4, 0.4, 0.42))
		hand_page(r.position.x, r.position.y + 20, r.size.x, r.position.y + r.size.y + 2, 5, BLUE, false)
		ribbon(54, 86, 9, Color(0.2, 0.4, 0.5))

	## Bottling instructions: two grades, brown glass and clear, never to be mixed.
	func _f_bottling_card() -> void:
		paper(12, 20, 88, 72, WHITE, 0.4)
		perennial(12, 20, 88)
		tiny_c("TWO GRADES. DO NOT MIX.", 56, 32, BLACK)
		bottle(27, 42, Color(0.36, 0.20, 0.08), Color(0.20, 0.14, 0.10))
		box(28, 55, 8, 7, CREAM)
		tiny("41", 28, 56, BLACK)
		bottle(73, 42, Color(0.70, 0.80, 0.80), RED)
		box(75, 42, 6, 2, RED.lightened(0.2))
		tiny_c("GENERAL", 32, 72, BLACK)
		tiny_c("CIRCLE", 78, 72, BLACK)
		# never together
		line(50, 46, 60, 62, RED)
		line(60, 46, 50, 62, RED)
		printed(18, 82, 76, 2, 3, BLACK, 0.5)

	## The lift's notice: staff only, 400 lb, and a line in pencil about the warden.
	func _f_lift_notice() -> void:
		paper(20, 12, 72, 86, WHITE, 0.3)
		perennial(20, 12, 72)
		for p: Vector2i in [Vector2i(22, 23), Vector2i(88, 23), Vector2i(22, 94), Vector2i(88, 94)]:
			box(p.x, p.y, 2, 2, Color(0.4, 0.4, 0.44))
		tiny_c("SERVICE LIFT", 56, 25, BLACK)
		# up and down
		for k in 7:
			box(44 - k, 36 + k, k * 2 + 1, 1, BLACK)
			box(68 - k, 49 - k, k * 2 + 1, 1, BLACK)
		box(42, 43, 5, 7, BLACK)
		box(66, 36, 5, 7, BLACK)
		text_c("400 LB", 56, 54, BLACK)
		tiny_c("STAFF ONLY", 56, 66, RED)
		box(28, 74, 56, 1, Color(BLACK, 0.4))
		hand(27, 80, 58, 3, 5, Color(PENCIL, 0.75), 0.6)

	# ------------------------------------------------------------ Dormitory

	## September 30: the hymnal she hollowed out, drawn in the margin.
	func _f_june_2() -> void:
		var pages := _diary(1)
		var l: Rect2i = pages[0]
		var r: Rect2i = pages[1]
		tiny("SEP 30", l.position.x, l.position.y - 1, BLUE)
		hand_page(l.position.x, l.position.y + 10, l.size.x, l.position.y + l.size.y + 2, 5, BLUE, false)
		hand(r.position.x, r.position.y + 4, r.size.x, 4, 5, BLUE, 0.6)
		# the little hymnal, a square cut out of its pages
		var bx := r.position.x + 6
		var by := r.position.y + 28
		box(bx, by, 22, 28, Color(0.36, 0.10, 0.08))
		box(bx + 2, by + 2, 18, 24, Color(0.80, 0.76, 0.64))
		box(bx + 6, by + 8, 10, 12, Color(0.10, 0.08, 0.08))
		frame(bx + 6, by + 8, 10, 12, BLUE)
		line(bx + 26, by + 6, bx + 18, by + 12, BLUE)
		hand(r.position.x, r.position.y + r.size.y - 3, r.size.x, 1, 5, BLUE, 0.7)

	## October 9: her father's revolver, and how to finish the ones that get back up.
	func _f_june_3() -> void:
		var pages := _diary(2)
		var l: Rect2i = pages[0]
		var r: Rect2i = pages[1]
		tiny("OCT 9", l.position.x, l.position.y - 1, BLUE)
		hand(l.position.x, l.position.y + 10, l.size.x, 3, 5, BLUE, 0.7, 0.15)
		# the revolver
		var gx := l.position.x + 2
		var gy := l.position.y + 30
		box(gx, gy, 20, 3, BLUE)
		box(gx + 14, gy + 3, 8, 5, BLUE)
		box(gx + 16, gy + 4, 4, 3, Color(0.87, 0.84, 0.76))
		box(gx + 22, gy + 2, 4, 3, BLUE)
		box(gx + 23, gy + 5, 5, 9, BLUE)
		box(gx + 17, gy + 8, 3, 3, BLUE)
		hand(l.position.x, l.position.y + 50, l.size.x, 3, 5, BLUE, 0.6, 0.15)
		var y := hand(r.position.x, r.position.y + 4, r.size.x, 3, 5, BLUE, 0.7, 0.2)
		# oil and a match, underlined twice
		hand(r.position.x, y + 4, r.size.x - 6, 1, 5, BLUE, 1.0, 0.2)
		box(r.position.x, y + 7, r.size.x - 6, 1, BLUE)
		box(r.position.x, y + 9, r.size.x - 6, 1, BLUE)
		# a match
		box(r.position.x + 8, y + 20, 16, 1, Color(0.70, 0.56, 0.36))
		box(r.position.x + 24, y + 19, 3, 3, RED)
		hand(r.position.x, r.position.y + r.size.y - 12, r.size.x, 3, 5, Color(BLUE, 0.8), 0.4, 0.5)

	## The bunk roster for the east row: six beds, the fourth name struck through.
	func _f_bunk_roster() -> void:
		paper(22, 10, 68, 92, CREAM)
		pin(54, 12)
		tiny_c("DORMITORY", 56, 20, BLACK)
		tiny_c("EAST ROW", 56, 27, BLACK)
		box(28, 35, 56, 1, BLACK)
		for i in 6:
			var y := 39 + i * 9
			frame(28, y, 56, 10, Color(BLACK, 0.55))
			box(38, y, 1, 10, Color(BLACK, 0.55))
			tiny(str(i + 1), 31, y + 3, BLACK)
			if i != 4:
				hand(42, y + 5, 30, 1, 5, BLUE, 0.6 + _r.randf() * 0.4)
			if i == 3:
				box(40, y + 4, 40, 1, RED)
				box(40, y + 6, 40, 1, RED)
		hand(60, 71, 26, 1, 4, RED, 1.0)
		printed(28, 96, 56, 1, 3, BLACK, 0.8)

	# ------------------------------------------------------------ Basement Stairs

	## The sign wired to the gate: enamel gone to rust at the edges, the chain hanging under it.
	func _f_gate_notice() -> void:
		for k in 7:
			box(12 + k * 15, 6, 3, 100, Color(0.10, 0.10, 0.11))
			box(12 + k * 15, 6, 1, 100, Color(0.20, 0.20, 0.22))
		box(8, 20, 96, 3, Color(0.10, 0.10, 0.11))
		box(8, 90, 96, 3, Color(0.10, 0.10, 0.11))
		shadow(18, 30, 76, 40)
		box(18, 30, 76, 40, Color(0.84, 0.82, 0.76))
		frame(18, 30, 76, 40, Color(0.45, 0.20, 0.08))
		frame(20, 32, 72, 36, BLACK)
		for i in 26:
			box(18 + _r.randi_range(0, 74), [30, 31, 68, 69][_r.randi_range(0, 3)], 2, 1, Color(0.50, 0.24, 0.10))
		for p: Vector2i in [Vector2i(22, 34), Vector2i(88, 34)]:
			disc(p.x, p.y, 1, Color(0.3, 0.3, 0.32))
		text_c("THIS GATE", 56, 37, BLACK)
		text_c("IS KEPT SHUT", 56, 49, BLACK)
		tiny("A.T. 1958", 56, 61, Color(BLACK, 0.7))
		# the chain
		for k in 12:
			var cx := 14 + k * 7
			var cy := 80 + int(sin(k / 11.0 * PI) * 6.0)
			frame(cx, cy, 6, 4, Color(0.50, 0.50, 0.54))
			box(cx + 5, cy + 1, 3, 2, Color(0.34, 0.34, 0.38))

	## The last page: torn out, her name over and over, the last line not finished.
	func _f_june_4() -> void:
		paper(27, 12, 58, 86, Color(0.87, 0.84, 0.76))
		torn_left(27, 12, 86)
		rules(31, 24, 52, 14, 5, Color(0.45, 0.55, 0.72, 0.22))
		tiny("OCT 17", 34, 16, BLUE)
		hand(34, 28, 46, 3, 5, BLUE, 0.7, 0.2)
		hand(34, 46, 46, 2, 5, BLUE, 0.7, 0.3)
		# my name is June Hadley, again and again, and worse each time
		for i in 5:
			hand(34, 60 + i * 5, 44 - i * 2, 1, 5, Color(BLUE, 1.0 - i * 0.1), 1.0, 0.3 + i * 0.3)
		hand(34, 88, 16, 1, 5, Color(BLUE, 0.6), 1.0, 1.2)
		# where the page got wet
		damp(70, 84, 5, Color(0.30, 0.34, 0.40, 0.14))
		damp(44, 94, 3, Color(0.30, 0.34, 0.40, 0.14))

	## Brother Ames on the warden: his ring of keys, and the three floors he walks in turn.
	func _f_warden_habits() -> void:
		paper(24, 12, 64, 86, CREAM)
		hand(30, 19, 50, 2, 5, BLACK, 0.5)
		# his ring of keys
		ring(42, 44, 8, BLACK)
		ring(42, 44, 7, Color(BLACK, 0.5))
		for k in 4:
			var a := 0.5 + k * 0.5
			var ex := 42 + int(cos(a) * 16.0)
			var ey := 44 + int(sin(a) * 16.0)
			line(42 + int(cos(a) * 8.0), 44 + int(sin(a) * 8.0), ex, ey, BLACK)
			box(ex - 1, ey, 3, 2, BLACK)
		# the house, the lab, the crypt: one floor at a time, going down
		var names := ["HOUSE", "LAB", "CRYPT"]
		for i in 3:
			frame(62, 34 + i * 11, 22, 9, BLACK)
			tiny_c(names[i], 73, 36 + i * 11, BLACK)
		line(58, 36, 58, 62, RED)
		line(58, 62, 56, 60, RED)
		line(58, 62, 60, 60, RED)
		hand(30, 74, 52, 4, 5, BLACK, 0.6)

	# ------------------------------------------------------------ Lab Corridor

	## Perennial's placard: everything down here is watched.
	func _f_lab_placard() -> void:
		shadow(14, 16, 84, 80)
		box(14, 16, 84, 80, Color(0.84, 0.68, 0.12))
		frame(14, 16, 84, 80, Color(0.5, 0.38, 0.05))
		frame(17, 19, 78, 74, BLACK)
		frame(18, 20, 76, 72, BLACK)
		# an eye
		for k in 9:
			var hw: int = [4, 9, 13, 15, 16, 15, 13, 9, 4][k]
			box(56 - hw, 36 + k, hw * 2, 1, BLACK)
		for k in 7:
			var hw2: int = [5, 9, 11, 12, 11, 9, 5][k]
			box(56 - hw2, 37 + k, hw2 * 2, 1, Color(0.90, 0.88, 0.80))
		disc(56, 40, 3, BLACK)
		box(55, 39, 1, 1, Color(0.90, 0.88, 0.80))
		tiny_c("THIS LABORATORY IS", 56, 52, BLACK)
		text_c("UNDER", 56, 59, BLACK)
		text_c("OBSERVATION", 56, 69, BLACK)
		box(18, 84, 76, 8, TEAL)
		tiny_c("PERENNIAL", 56, 86, Color(0.85, 0.90, 0.86))
		for p: Vector2i in [Vector2i(20, 22), Vector2i(90, 22)]:
			box(p.x, p.y, 2, 2, Color(0.3, 0.3, 0.32))

	## Pryce's memo closing Trial Seven, stamped.
	func _f_trial_seven() -> void:
		paper(24, 10, 64, 90, WHITE, 0.3)
		perennial(24, 10, 64)
		text("MEMO", 30, 22, BLACK)
		tiny("TO: ALL STAFF", 30, 34, BLACK)
		tiny("RE: TRIAL 7", 30, 41, BLACK)
		box(30, 49, 52, 1, BLACK)
		var y := 54
		for n in [3, 3]:
			y = typed(30, y, 52, n, 4, BLACK, 0.6) + 3
		tiny("L.P.", 68, 90, BLUE)
		stamp(30, 84, "CLOSED", RED)

	# ------------------------------------------------------------ Trial Ward

	## The ward chart on its clipboard: five subjects, one line struck out.
	func _f_ward_chart() -> void:
		clipboard(20, 12, 72, 88)
		tiny("TRIAL 9", 28, 22, BLACK)
		tiny("WEEK 9", 62, 22, BLACK)
		# a pulse, over the week
		frame(27, 30, 58, 16, Color(TEAL, 0.6))
		for k in 5:
			box(27 + k * 12, 30, 1, 16, Color(TEAL, 0.25))
		var prev := 40
		for k in 27:
			var ny: int = 40 + [0, 0, -1, 0, -6, 4, 0, 0, 0, -1, 0, -5, 3, 0, 0, 0, 0, -1, 0, -2, 1, 0, 0, 0, 0, 0, 0][k]
			line(29 + k * 2, prev, 31 + k * 2, ny, RED)
			prev = ny
		for i in 5:
			var y := 51 + i * 8
			tiny(str(9 + i), 27, y, BLACK)
			box(37, y - 2, 1, 8, Color(BLACK, 0.4))
			box(26, y + 6, 60, 1, Color(BLACK, 0.3))
			hand(40, y + 3, 42, 1, 5, BLUE, 0.5 + _r.randf() * 0.5)
			if i == 3:
				box(39, y + 2, 46, 1, RED)
		hand(27, 94, 40, 1, 4, Color(BLUE, 0.7), 1.0)

	## The night nurse's handover: a sheet off a pad, in ballpoint, a drip drawn beside the warning.
	func _f_handover() -> void:
		paper(26, 14, 60, 84, WHITE)
		box(26, 14, 60, 5, Color(0.60, 0.16, 0.14))
		tape(46, 10, 20, 6)
		hand(32, 26, 36, 1, 5, BLUE, 1.0)
		# bed ten, and her drip
		box(66, 30, 12, 14, Color(0.80, 0.86, 0.86))
		frame(66, 30, 12, 14, BLUE)
		box(68, 37, 8, 5, BLOOM)
		box(71, 26, 2, 4, BLUE)
		line(72, 44, 72, 52, BLUE)
		line(72, 52, 66, 56, BLUE)
		text("10", 32, 34, BLUE)
		ring(38, 38, 9, BLUE)
		var y := 54
		for n in [3, 2, 2]:
			y = hand(32, y, 48, n, 5, BLUE, 0.6) + 4
		box(32, 88, 44, 1, BLUE)

	## Tom's letter to his sister, never posted: pencil on a yellow pad, worse toward the foot.
	func _f_tom_letter() -> void:
		envelope(38, 58, 64, 44, Color(0.84, 0.82, 0.74), true, false)
		tiny("N. GARROW", 46, 88, PENCIL)
		tiny("ATLAS CITY", 46, 95, PENCIL)
		paper(12, 8, 58, 76, LEGAL)
		box(12, 8, 58, 5, Color(0.5, 0.2, 0.16))
		rules(14, 20, 54, 12, 5, Color(0.35, 0.50, 0.70, 0.30))
		box(20, 13, 1, 70, Color(0.75, 0.30, 0.30, 0.4))
		hand(23, 19, 22, 1, 5, PENCIL, 1.0)
		hand(23, 29, 42, 3, 5, PENCIL, 0.7)
		hand(23, 49, 42, 3, 5, PENCIL, 0.6, 0.25)
		hand(23, 67, 40, 3, 5, Color(PENCIL, 0.8), 0.4, 0.7)

	# ------------------------------------------------------------ Monitor Room

	## Pryce's lab book for 1987: black boards, red corners, shut.
	func _lab_book(x: int, y: int, w: int, h: int) -> void:
		book(x, y, w, h, Color(0.11, 0.11, 0.13))
		var red := Color(0.50, 0.12, 0.10)
		box(x, y, 6, h, red.darkened(0.2))
		for k in 8:
			box(x + w - 8 + k, y + k, 8 - k, 1, red)
			box(x + w - 8 + k, y + h - 1 - k, 8 - k, 1, red)

	func _f_pryce_1987() -> void:
		_lab_book(27, 12, 56, 84)
		label(39, 28, 36, 22, "L. PRYCE", "1987")
		tiny_c("PERENNIAL", 58, 60, Color(0.40, 0.40, 0.44))
		# a culture slide, taped to the cover
		box(42, 72, 28, 9, Color(0.72, 0.80, 0.80, 0.55))
		frame(42, 72, 28, 9, Color(0.85, 0.90, 0.90, 0.6))
		disc(56, 76, 2, BLOOM)
		box(53, 75, 2, 1, BLOOM.darkened(0.2))

	## The 1991 book, open: he has begun to watch. Six screens, drawn from memory.
	func _f_pryce_1991() -> void:
		var pages := open_book(8, 20, 96, 74, Color(0.11, 0.11, 0.13), WHITE)
		var l: Rect2i = pages[0]
		var r: Rect2i = pages[1]
		for pg: Rect2i in pages:
			for k in range(0, pg.size.x + 3, 5):
				box(pg.position.x - 1 + k, pg.position.y - 3, 1, pg.size.y + 5, Color(0.40, 0.55, 0.75, 0.16))
			rules(pg.position.x - 2, pg.position.y, pg.size.x + 4, 13, 5, Color(0.40, 0.55, 0.75, 0.16))
		tiny("1991", l.position.x, l.position.y - 2, BLACK)
		hand_page(l.position.x, l.position.y + 9, l.size.x, l.position.y + l.size.y + 2, 5, BLACK, false)
		for i in 6:
			var sx := r.position.x + 1 + (i % 3) * 11
			var sy := r.position.y + (i / 3) * 10
			box(sx, sy, 10, 8, BLACK)
			box(sx + 1, sy + 1, 8, 6, Color(0.30, 0.42, 0.40))
			if i == 4:
				box(sx + 4, sy + 2, 2, 4, Color(0.80, 0.90, 0.86))
		ring(r.position.x + 17, r.position.y + 14, 9, RED)
		hand(r.position.x, r.position.y + 28, r.size.x, 3, 5, BLACK, 0.6)
		text("WATCH", r.position.x, r.position.y + 46, BLACK)
		box(r.position.x, r.position.y + 56, 30, 1, BLACK)

	## The Observer's log: a printout on green-barred paper, a time on every line.
	func _f_observer_log() -> void:
		shadow(22, 8, 68, 96)
		box(22, 8, 68, 96, Color(0.86, 0.88, 0.82))
		for k in 8:
			box(28, 8 + k * 12, 56, 6, Color(0.66, 0.80, 0.66))
		for k in 16:
			disc(25, 11 + k * 6, 1, Color(0.03, 0.028, 0.03))
			disc(86, 11 + k * 6, 1, Color(0.03, 0.028, 0.03))
		box(28, 8, 1, 96, Color(0, 0, 0, 0.12))
		box(83, 8, 1, 96, Color(0, 0, 0, 0.12))
		box(22, 55, 68, 1, Color(0, 0, 0, 0.18))          # where the sheets tear apart
		var ink := Color(0.12, 0.14, 0.24)
		tiny("OBSERVER", 31, 12, ink)
		var hh := ["2352", "2352", "2352", "2352", "2352", "2352", "2352"]
		for i in 7:
			var y := 22 + i * 11
			tiny(hh[i].left(2) + ":" + hh[i].right(2), 31, y, ink)
			typed(54, y + 2, 28, 1, 4, ink, 0.5 + _r.randf() * 0.5)
			typed(31, y + 7, 50, 1, 4, ink, 0.4 + _r.randf() * 0.5)

	# ------------------------------------------------------------ Staff Lounge

	## The note on the telex: a strip off its own roll, typed in capitals, taped up.
	func _f_telex_note() -> void:
		paper(30, 6, 52, 100, Color(0.84, 0.80, 0.62), 0.4)
		torn_bottom(30, 105, 52)
		tape(26, 12, 12, 6)
		tape(74, 12, 12, 6)
		var ink := Color(0.24, 0.16, 0.30)
		tiny("LINE 14", 36, 14, ink)
		tiny("++++", 66, 14, ink)
		var y := 24
		for n in [4, 3, 3]:
			for i in n:
				var x := 36
				var length := 40 if i < n - 1 else 20
				while x < 36 + length:
					var wl := mini(_r.randi_range(1, 5) * 2, 36 + length - x)
					for k in range(0, wl, 2):
						box(x + k, y, 1, 3, Color(ink, 0.8))
					x += wl + 2
				y += 5
			y += 4
		tiny("NNNN", 36, 92, ink)

	## The engineer's memo: three valves on squared paper, and which way each one turns.
	func _f_coolant_memo() -> void:
		paper(20, 12, 72, 86, Color(0.84, 0.88, 0.86))
		for k in range(0, 72, 6):
			box(20 + k, 13, 1, 84, Color(0.35, 0.60, 0.70, 0.25))
		for k in range(0, 86, 6):
			box(21, 12 + k, 70, 1, Color(0.35, 0.60, 0.70, 0.25))
		hand(26, 18, 54, 1, 5, BLACK, 0.8)
		var names := ["A", "B", "C"]
		for i in 3:
			var cx := 34 + i * 22
			box(cx - 1, 42, 3, 22, Color(0.36, 0.38, 0.42))
			disc(cx, 44, 7, Color(0.62, 0.12, 0.10) if i < 2 else Color(0.80, 0.50, 0.10))
			disc(cx, 44, 4, Color(0.84, 0.88, 0.86))
			box(cx - 7, 44, 15, 1, BLACK)
			box(cx, 37, 1, 15, BLACK)
			text_c(names[i], cx, 26, BLACK)
			# A and B take heat out; C puts it back
			var down := i < 2
			line(cx, 68, cx, 76, BLUE if down else RED)
			line(cx, 76 if down else 68, cx - 2, 74 if down else 70, BLUE if down else RED)
			line(cx, 76 if down else 68, cx + 2, 74 if down else 70, BLUE if down else RED)
		box(24, 52, 64, 2, Color(0.36, 0.38, 0.42))
		hand(26, 84, 58, 2, 5, BLACK, 0.6)
		# a greasy thumb
		disc(82, 88, 5, Color(0.12, 0.10, 0.08, 0.22))
		disc(81, 87, 3, Color(0.12, 0.10, 0.08, 0.16))

	## No night shift: Pryce's notice, pinned to the lounge's cork board.
	func _f_shift_notice() -> void:
		box(6, 6, 100, 100, Color(0.50, 0.36, 0.20))
		for i in 220:
			box(6 + _r.randi_range(0, 98), 6 + _r.randi_range(0, 98), 2, 1, Color(0.36, 0.24, 0.12, 0.7))
		frame(6, 6, 100, 100, Color(0.24, 0.15, 0.08))
		frame(7, 7, 98, 98, Color(0.34, 0.22, 0.12))
		paper(24, 16, 64, 78, WHITE, 0.3)
		perennial(24, 16, 64)
		text_c("NO NIGHT", 56, 29, BLACK)
		text_c("SHIFT", 56, 39, BLACK)
		box(32, 51, 48, 1, BLACK)
		var y := 56
		for n in [2, 2, 3]:
			y = typed(31, y, 50, n, 4, BLACK, 0.6) + 3
		tiny("L.P.", 70, 86, BLUE)
		pin(54, 12)
		pin(14, 80, Color(0.16, 0.36, 0.60))

	# ------------------------------------------------------------ Cold Storage

	## The drawer index: sixteen drawers, twelve marked.
	func _f_drawer_index() -> void:
		paper(16, 10, 80, 92, WHITE, 0.3)
		perennial(16, 10, 80)
		tiny_c("COLD STORAGE", 56, 22, BLACK)
		for i in 16:
			var x := 22 + (i % 4) * 17
			var y := 31 + (i / 4) * 15
			var n := i + 1
			var fill := Color(0.78, 0.80, 0.80)
			if n <= 6:
				fill = BLOOM.lightened(0.25)
			elif n == 10 or n == 11:
				fill = Color(0.70, 0.84, 0.84)
			box(x, y, 16, 13, fill)
			frame(x, y, 16, 13, Color(0.30, 0.32, 0.36))
			box(x + 5, y + 9, 6, 2, Color(0.30, 0.32, 0.36))
			tiny_c(str(n), x + 8, y + 2, BLACK)
			if n == 12:
				frame(x - 1, y - 1, 18, 15, RED)
				frame(x - 2, y - 2, 20, 17, RED)
		tiny("12: T. GARROW", 22, 93, RED)

	## A page out of Walter Penn's notebook, 1964: pencil, gone soft with damp.
	func _f_penn_page() -> void:
		paper(29, 12, 54, 86, Color(0.80, 0.80, 0.72), 0.9)
		# the holes the wire went through, torn open
		for k in range(33, 80, 5):
			box(k, 12, 3, 3, Color(0.03, 0.028, 0.03))
			box(k + 1, 15, 1, _r.randi_range(0, 2), Color(0.03, 0.028, 0.03))
		rules(31, 26, 50, 13, 5, Color(0.40, 0.52, 0.70, 0.20))
		tiny("APR 9", 34, 19, Color(PENCIL, 0.8))
		var soft := Color(PENCIL, 0.6)
		hand(34, 30, 44, 3, 5, soft, 0.6, 0.2)
		hand(34, 50, 44, 3, 5, soft, 0.7, 0.2)
		hand(34, 70, 44, 4, 5, Color(PENCIL, 0.45), 0.5, 0.3)
		for p: Vector2i in [Vector2i(70, 40), Vector2i(40, 78), Vector2i(62, 88), Vector2i(50, 56)]:
			damp(p.x, p.y, _r.randi_range(5, 8), Color(0.22, 0.26, 0.24, 0.13))
		torn_bottom(29, 97, 54)

	## The notebook of the reporter sent before you: the cover folded back, a thumb print in blood.
	func _f_last_notebook() -> void:
		shadow(27, 16, 58, 84, 3.0)
		box(27, 16, 58, 84, Color(0.20, 0.24, 0.34))            # the card back
		paper(29, 18, 54, 80, Color(0.86, 0.86, 0.80), 0.5, false)
		box(29, 18, 54, 4, Color(0.60, 0.60, 0.56))
		spiral(29, 18, 54)
		rules(31, 31, 50, 13, 5, Color(0.40, 0.52, 0.70, 0.22))
		box(56, 23, 1, 74, Color(0.40, 0.52, 0.70, 0.22))
		tiny("THE COURIER", 33, 24, Color(BLACK, 0.7))
		hand(33, 35, 46, 4, 5, BLACK, 0.6, 0.2)
		hand(33, 59, 46, 3, 5, BLACK, 0.5, 0.4)
		hand(33, 78, 30, 1, 5, BLACK, 1.0, 0.9)
		# a thumb, in blood, where it was last held
		var b := Color(0.42, 0.06, 0.05, 0.75)
		disc(70, 86, 6, b)
		for k in 3:
			box(66, 83 + k * 3, 9, 1, Color(0.86, 0.86, 0.80, 0.35))
		box(60, 93, 3, 2, b)
		box(77, 80, 2, 2, b)
		# the pencil, pushed through the wire
		box(12, 22, 30, 3, Color(0.80, 0.62, 0.14))
		box(12, 22, 30, 1, Color(0.92, 0.76, 0.26))
		box(42, 22, 4, 3, Color(0.78, 0.68, 0.52))
		box(46, 23, 2, 1, BLACK)
		box(8, 22, 4, 3, Color(0.70, 0.36, 0.36))

	# ------------------------------------------------------------ Ossuary

	## The founders' compact, 1931: parchment, eight names in eight hands, sealed.
	func _f_compact() -> void:
		paper(20, 8, 72, 96, PARCH, 1.0)
		foxed(20, 8, 72, 96, Color(0.30, 0.18, 0.06))
		frame(24, 12, 64, 88, Color(SEPIA, 0.35))
		text_c("WE", 56, 16, SEPIA)
		hand(30, 30, 52, 4, 5, SEPIA, 0.7)
		box(30, 52, 52, 1, Color(SEPIA, 0.5))
		for i in 8:
			var x := 30 + (i % 2) * 28
			var y := 60 + (i / 2) * 8
			autograph(x, y, 16 + _r.randi_range(0, 6), SEPIA if i % 3 != 1 else BLACK)
		wax(56, 96, 6)
		clock(56, 96, 3, Color(0.30, 0.05, 0.04))

	## What someone scratched into the plaster by the stair, with a nail or a key.
	func _f_sexton_warning() -> void:
		var wall := Color(0.50, 0.48, 0.44)
		box(4, 4, 104, 104, wall)
		for i in 320:
			box(4 + _r.randi_range(0, 102), 4 + _r.randi_range(0, 103), _r.randi_range(1, 3), 1, wall.darkened(_r.randf_range(0.05, 0.22)))
		for i in 60:
			box(4 + _r.randi_range(0, 102), 4 + _r.randi_range(0, 103), 2, 1, wall.lightened(0.08))
		# a crack, and where the plaster has come away from the stone
		var cx := 84
		for k in 50:
			box(cx, 4 + k, 1, 1, Color(0.12, 0.11, 0.10))
			cx += _r.randi_range(-1, 1)
		box(4, 92, 30, 16, Color(0.30, 0.28, 0.26))
		box(10, 88, 16, 4, Color(0.30, 0.28, 0.26))
		var s := Color(0.84, 0.82, 0.76)
		var rows := ["THEY CANNOT", "SEE YOU.", "THEY HEAR YOU.", "", "WALK.", "DO NOT RUN."]
		var y := 16
		for row in rows:
			if row != "":
				var x := 12 + _r.randi_range(0, 4)
				for ch in row:
					x = tiny(ch, x, y + _r.randi_range(-1, 1), s) + (1 if _r.randf() < 0.3 else 0)
			y += 11
		text("GO QUIET", 40, 86, s)
		line(40, 97, 86, 96, Color(s, 0.6))

	# ------------------------------------------------------------ Choir Nave

	## The rule for the choir, 1958, in a dark frame: keep singing.
	func _f_choir_rule() -> void:
		shadow(14, 10, 84, 92, 3.0)
		var wood := Color(0.22, 0.12, 0.07)
		box(14, 10, 84, 92, wood)
		frame(14, 10, 84, 92, wood.darkened(0.4))
		frame(16, 12, 80, 88, wood.lightened(0.15))
		box(21, 17, 70, 78, AGED)
		frame(20, 16, 72, 80, wood.darkened(0.5))
		foxed(21, 17, 70, 78)
		# a clef
		line(56, 22, 56, 38, SEPIA)
		ring(56, 33, 3, SEPIA)
		ring(57, 25, 2, SEPIA)
		disc(55, 39, 1, SEPIA)
		tiny_c("RULE FOR THE CHOIR", 56, 44, SEPIA)
		box(30, 52, 52, 1, Color(SEPIA, 0.5))
		hand(28, 59, 56, 3, 5, SEPIA, 0.6)
		text_c("KEEP SINGING", 56, 76, SEPIA)
		# the glass
		line(24, 40, 44, 20, Color(1, 1, 1, 0.10))
		line(26, 44, 50, 20, Color(1, 1, 1, 0.07))

	## A hymn sheet, 1933: four lines of music and the words under them.
	func _staves(x: int, y: int, w: int, n: int, gap: int, ink: Color, big := false) -> void:
		var step := 3 if big else 2
		for s in n:
			var sy := y + s * gap
			for k in 5:
				box(x, sy + k * step, w, 1, Color(ink, 0.55))
			box(x, sy, 1, 4 * step + 1, ink)
			box(x + w - 1, sy, 1, 4 * step + 1, ink)
			var nx := x + 5
			while nx < x + w - 4:
				var pos := _r.randi_range(0, 7)
				var ny := sy + pos * step / 2 + (0 if big else 0)
				box(nx, ny, 2 if not big else 3, 2, ink)
				if pos > 3:
					box(nx + (1 if not big else 2), ny - (5 if not big else 7), 1, 5 if not big else 7, ink)
				else:
					box(nx, ny + 1, 1, 5 if not big else 7, ink)
				nx += _r.randi_range(4, 7) if not big else _r.randi_range(7, 10)

	func _f_hymn_sheet() -> void:
		paper(22, 8, 68, 96, CREAM, 0.8)
		foxed(22, 8, 68, 96)
		tiny_c("SLEEP, AND", 56, 12, BLACK)
		tiny_c("WAKE KEPT", 56, 19, BLACK)
		box(36, 27, 40, 1, BLACK)
		for s in 4:
			_staves(28, 32 + s * 16, 56, 1, 0, BLACK)
			printed(30, 43 + s * 16, 52, 1, 3, BLACK, 0.9)
		tiny("E.S. 1933", 54, 97, Color(BLACK, 0.7))

	## Brother Ames's notes on the Founder's door: three seals, and where each one is kept.
	func _f_seal_notes() -> void:
		paper(22, 10, 68, 90, CREAM)
		hand(28, 17, 50, 2, 5, BLACK, 0.5)
		# the door
		box(32, 32, 28, 44, Color(0.30, 0.20, 0.12))
		box(34, 28, 24, 4, Color(0.30, 0.20, 0.12))
		box(38, 26, 16, 2, Color(0.30, 0.20, 0.12))
		frame(34, 34, 24, 40, Color(0.18, 0.12, 0.07))
		var names := ["W", "B", "B"]
		for i in 3:
			var cy := 41 + i * 13
			disc(46, cy, 5, Color(0.72, 0.56, 0.24))
			ring(46, cy, 5, Color(0.36, 0.26, 0.08))
			tiny(names[i], 45, cy - 2, BLACK)
			line(52, cy, 64, cy, RED)
			hand(66, cy - 1, 20, 2, 4, BLACK, 0.7)
		hand(28, 84, 56, 2, 5, BLACK, 0.6)

	# ------------------------------------------------------------ Ashgrove's Sanctum

	## The Founder's journal for November 1930: oxblood leather, a brass clasp, his initials.
	func _f_ashgrove_1930() -> void:
		book(26, 12, 58, 86, Color(0.34, 0.09, 0.08), 7)
		frame(36, 16, 44, 78, Color(0.50, 0.36, 0.14, 0.7))
		frame(38, 18, 40, 74, Color(0.50, 0.36, 0.14, 0.35))
		text_c("S.A.", 58, 38, GOLD)
		box(48, 50, 20, 1, GOLD)
		tiny_c("1930", 58, 54, GOLD)
		# the clasp
		box(78, 50, 10, 8, Color(0.62, 0.48, 0.20))
		box(78, 50, 10, 1, Color(0.84, 0.70, 0.36))
		box(84, 53, 2, 2, Color(0.20, 0.14, 0.06))
		# worn at the corners
		for p: Vector2i in [Vector2i(80, 12), Vector2i(80, 94)]:
			box(p.x, p.y, 4, 4, Color(0.50, 0.26, 0.20))
		for i in 14:
			box(34 + _r.randi_range(0, 46), 14 + _r.randi_range(0, 80), 3, 1, Color(0.22, 0.05, 0.05, 0.6))

	## Clara's letters: three, tied with a ribbon, the last one slit open.
	func _f_clara_letters() -> void:
		envelope(22, 14, 64, 38, Color(0.74, 0.68, 0.54), true, true)
		envelope(18, 30, 64, 38, Color(0.80, 0.75, 0.62), true, true)
		envelope(24, 48, 64, 40, Color(0.86, 0.83, 0.74), true, true)
		# the last, slit along the top
		box(24, 48, 64, 2, Color(0.03, 0.028, 0.03))
		for k in range(24, 88, 4):
			box(k, 50, 2, 1, Color(0.86, 0.83, 0.74).darkened(0.25))
		box(30, 44, 50, 6, WHITE)
		hand(32, 46, 44, 1, 3, SEPIA, 0.9)
		hand(32, 70, 30, 1, 5, SEPIA, 1.0)
		hand(32, 76, 24, 1, 5, SEPIA, 1.0)
		# the ribbon
		var rb := Color(0.46, 0.50, 0.66)
		box(50, 12, 4, 80, rb)
		box(50, 12, 1, 80, rb.lightened(0.2))
		box(14, 58, 78, 3, rb)
		box(14, 58, 78, 1, rb.lightened(0.2))
		disc(52, 59, 3, rb.darkened(0.2))
		line(52, 59, 44, 68, rb)
		line(52, 59, 60, 68, rb)

	## A scrapbook of cuttings from the Courier, 1924 to 1964.
	func _f_clippings() -> void:
		shadow(8, 8, 96, 96, 3.0)
		box(8, 8, 96, 96, Color(0.20, 0.17, 0.15))
		for i in 80:
			box(8 + _r.randi_range(0, 94), 8 + _r.randi_range(0, 95), 2, 1, Color(0.26, 0.22, 0.19))
		var cuts := [[12, 12, 44, 30, "1924"], [50, 18, 50, 26, "1931"], [14, 46, 38, 26, "1946"], [56, 48, 44, 22, "1952"], [26, 74, 62, 28, "1964"]]
		for c in cuts:
			var x: int = c[0]
			var y: int = c[1]
			var w: int = c[2]
			var h: int = c[3]
			var col := NEWS.darkened(_r.randf_range(0.0, 0.12))
			paper(x, y, w, h, col, 0.6)
			box(x + 3, y + 3, w - 6 - 18, 2, BLACK)
			box(x + 3, y + 6, w - 6 - 24, 2, BLACK)
			tiny(c[4], x + w - 18, y + 3, Color(BLACK, 0.8))
			if c[4] == "1964":
				# the car, coming out of the river
				box(x + 4, y + 11, 22, 14, Color(0.34, 0.33, 0.30))
				box(x + 4, y + 19, 22, 6, Color(0.20, 0.22, 0.24))
				box(x + 9, y + 15, 12, 5, Color(0.10, 0.10, 0.10))
				box(x + 11, y + 13, 7, 2, Color(0.10, 0.10, 0.10))
				printed(x + 29, y + 11, w - 32, 5, 3, BLACK, 0.6)
			else:
				var half := (w - 8) / 2
				printed(x + 3, y + 11, half, (h - 13) / 3, 3, BLACK, 0.7)
				printed(x + 5 + half, y + 11, half, (h - 13) / 3, 3, BLACK, 0.5)

	# ------------------------------------------------------------ the rest of the house

	## The household accounts: a green ledger, red and blue columns, one sum that dwarfs the rest.
	func _f_study_ledger() -> void:
		var pages := open_book(6, 20, 100, 74, Color(0.12, 0.26, 0.16), Color(0.86, 0.86, 0.76))
		for p in 2:
			var pg: Rect2i = pages[p]
			rules(pg.position.x - 2, pg.position.y + 5, pg.size.x + 4, 10, 6, Color(0.40, 0.55, 0.75, 0.25))
			box(pg.position.x + pg.size.x - 12, pg.position.y - 3, 1, pg.size.y + 5, Color(0.75, 0.25, 0.25, 0.5))
			box(pg.position.x + pg.size.x - 10, pg.position.y - 3, 1, pg.size.y + 5, Color(0.75, 0.25, 0.25, 0.5))
			for i in 9:
				var y := pg.position.y + 4 + i * 6
				if p == 1 and i == 6:
					# received from the Circle: more than all the rest together
					tiny("CIRCLE", pg.position.x, y - 4, RED)
					box(pg.position.x + pg.size.x - 8, y - 1, 11, 2, BLACK)
					ring(pg.position.x + pg.size.x - 3, y - 1, 8, RED)
					continue
				hand(pg.position.x, y, pg.size.x - 16, 1, 5, BLACK, 0.4 + _r.randf() * 0.6)
				var digits := _r.randi_range(2, 3)
				box(pg.position.x + pg.size.x - 8 + (3 - digits) * 3, y, digits * 3, 1, BLACK)
		ribbon(55, 86, 9, RED)

	## A borrowing card from the back of "The Waters of Atlas Springs": two borrowers in sixty years.
	func _f_library_slip() -> void:
		# the pocket it came out of
		shadow(26, 56, 60, 44)
		box(26, 56, 60, 44, MANILA)
		frame(26, 56, 60, 44, MANILA.darkened(0.3))
		tiny_c("THE WATERS OF", 56, 84, BLACK)
		tiny_c("ATLAS SPRINGS", 56, 91, BLACK)
		paper(32, 8, 48, 70, CREAM)
		tiny_c("DATE DUE", 56, 12, BLACK)
		box(36, 20, 40, 1, BLACK)
		box(56, 20, 1, 56, Color(BLACK, 0.5))
		rules(36, 30, 40, 5, 10, Color(BLACK, 0.3))
		hand(38, 25, 16, 1, 5, SEPIA, 1.0)
		stamp(58, 21, "1930", Color(0.30, 0.20, 0.50))
		hand(38, 35, 16, 1, 5, BLUE, 1.0)
		stamp(58, 41, "1987", Color(0.30, 0.20, 0.50))
		tiny("NEVER", 58, 34, RED)
		hand(36, 62, 40, 3, 4, Color(PENCIL, 0.7), 0.6)

	## The kitchen rota: no breakfast, no lunch, soup and the Founder's table. Taped up, splashed.
	func _f_kitchen_rota() -> void:
		paper(20, 14, 72, 84, CREAM)
		tape(24, 10, 12, 7)
		tape(76, 10, 12, 7)
		text_c("ROTA", 56, 20, BLACK)
		var rows := ["B", "L", "S", "F"]
		for i in 4:
			var y := 32 + i * 12
			frame(26, y, 60, 13, Color(BLACK, 0.6))
			box(38, y, 1, 13, Color(BLACK, 0.6))
			text(rows[i], 29, y + 2, BLACK)
			if i < 2:
				tiny("NONE", 44, y + 4, BLACK)
				box(42, y + 6, 22, 1, RED)
			else:
				hand(42, y + 4, 40, 2, 4, BLACK, 0.6)
		hand(26, 82, 60, 3, 5, BLACK, 0.6)
		# soup
		var soup := Color(0.62, 0.36, 0.12, 0.35)
		disc(78, 66, 6, soup)
		disc(72, 72, 3, soup)
		disc(84, 74, 2, soup)
		box(64, 80, 2, 2, soup)

	## The note on the Founder's bedside table, and the child's hairbrush beside it.
	func _f_bedroom_note() -> void:
		_founder_paper(14, 16, 54, 72)
		hand(20, 24, 42, 3, 5, SEPIA, 0.6)
		hand(20, 44, 42, 4, 5, SEPIA, 0.6)
		hand(20, 68, 42, 2, 5, SEPIA, 0.5)
		fold(14, 50, 54, AGED)
		# the hairbrush, lying on its bristles: a silver back with her initial, fair hairs still in it
		var silver := Color(0.66, 0.67, 0.70)
		var rows := [5, 8, 10, 11, 12, 12, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 12, 12, 11, 10, 9, 7, 5, 4, 3]
		for k in rows.size():
			var hw: int = rows[k]
			box(84 - hw + 2, 28 + k + 2, hw * 2, 1, Color(0, 0, 0, 0.4))
		box(83, 53, 6, 42, Color(0, 0, 0, 0.4))
		box(81, 51, 6, 42, silver.darkened(0.12))
		box(81, 51, 2, 42, silver.lightened(0.18))
		box(81, 92, 6, 1, silver.darkened(0.4))
		for k in rows.size():
			var hw: int = rows[k]
			box(84 - hw, 28 + k, hw * 2, 1, silver)
			box(84 - hw, 28 + k, 2, 1, silver.lightened(0.25))
			box(84 + hw - 2, 28 + k, 2, 1, silver.darkened(0.3))
			if k > 2 and k < 20:
				box(84 - hw - 1, 28 + k, 1, 1, Color(0.24, 0.18, 0.12))       # bristles, showing at the edge
		ring(84, 40, 7, silver.darkened(0.3))
		text_c("L", 84, 36, silver.darkened(0.45))
		var fair := Color(0.92, 0.82, 0.50)
		line(72, 34, 66, 46, fair)
		line(66, 46, 70, 56, fair)
		line(73, 44, 62, 60, fair)
		line(96, 38, 102, 50, fair)

	## A gold-edged card from the Circle's dinner, and the place card left blank.
	func _f_parlor_card() -> void:
		paper(18, 10, 62, 76, Color(0.90, 0.88, 0.80), 0.3)
		frame(18, 10, 62, 76, GOLD)
		frame(20, 12, 58, 72, Color(GOLD, 0.5))
		for k in 5:
			box(49 - k, 17 + k, k * 2 + 1, 1, GOLD)
			box(49 - k, 27 - k, k * 2 + 1, 1, GOLD.darkened(0.2))
		for i in 6:
			hand(28, 36 + i * 7, 26 + _r.randi_range(0, 14), 1, 5, BLACK, 1.0)
			box(66, 36 + i * 7, 6, 1, Color(BLACK, 0.5))
		# the blank place card, standing in front
		shadow(50, 66, 50, 30, 3.0)
		box(50, 66, 50, 12, Color(0.80, 0.78, 0.70))
		box(50, 78, 50, 18, Color(0.93, 0.91, 0.84))
		frame(50, 78, 50, 18, GOLD)
		box(50, 66, 50, 1, GOLD)
		box(58, 88, 34, 1, Color(BLACK, 0.25))

	## The label under the portraits of the first eight, and the eight of them above it.
	func _f_gallery_label() -> void:
		for i in 8:
			var x := 10 + (i % 4) * 24
			var y := 8 + (i / 4) * 30
			box(x, y, 20, 26, Color(0.40, 0.28, 0.12))
			frame(x, y, 20, 26, GOLD.darkened(0.2))
			box(x + 3, y + 3, 14, 20, Color(0.12, 0.10, 0.09))
			disc(x + 10, y + 10, 3, Color(0.62, 0.52, 0.42))
			box(x + 5, y + 15, 10, 8, Color(0.20, 0.17, 0.15))
			box(x + 9, y + 14, 3, 2, Color(0.80, 0.78, 0.70))             # a white collar
		shadow(18, 72, 76, 30)
		box(18, 72, 76, 30, Color(0.86, 0.84, 0.74))
		frame(18, 72, 76, 30, GOLD.darkened(0.25))
		tiny_c("THE FIRST EIGHT", 56, 77, BLACK)
		tiny_c("1931    1958", 56, 85, BLACK)
		printed(24, 94, 64, 2, 3, BLACK, 0.6)

	## The telephone log: the same woman from Atlas City, every week.
	func _f_phone_log() -> void:
		shadow(20, 14, 72, 86, 3.0)
		box(20, 14, 72, 86, Color(0.16, 0.16, 0.20))
		paper(22, 18, 68, 80, WHITE, 0.4, false)
		spiral(22, 18, 68)
		# a handset
		box(28, 26, 22, 5, BLACK)
		box(27, 27, 6, 8, BLACK)
		box(45, 27, 6, 8, BLACK)
		tiny("CALLS", 56, 27, BLACK)
		box(26, 38, 60, 1, BLACK)
		box(46, 38, 1, 56, Color(BLACK, 0.4))
		var days := ["SEP 20", "SEP 27", "OCT 4", "OCT 11"]
		for i in 4:
			var y := 42 + i * 13
			tiny(days[i], 26 if days[i].length() < 6 else 24, y, BLUE)
			hand(49, y + 2, 38, 2, 5, BLUE, 0.6)
			box(26, y + 11, 60, 1, Color(BLACK, 0.25))

	## A child's practice book, open on the piano: big notes, the cantor's line at the foot.
	func _f_music_room() -> void:
		var pages := open_book(6, 18, 100, 78, Color(0.16, 0.24, 0.42), Color(0.90, 0.88, 0.80))
		var l: Rect2i = pages[0]
		var r: Rect2i = pages[1]
		tiny("SCALES", l.position.x, l.position.y - 2, BLACK)
		_staves(l.position.x - 1, l.position.y + 8, l.size.x + 2, 3, 19, BLACK, true)
		tiny("LULLABY", r.position.x, r.position.y - 2, BLACK)
		_staves(r.position.x - 1, r.position.y + 8, r.size.x + 2, 2, 19, BLACK, true)
		# fingering, pencilled over the notes
		for k in 5:
			tiny(str(k + 1), l.position.x + 3 + k * 7, l.position.y + 4, RED)
		hand(r.position.x, r.position.y + 52, r.size.x, 3, 4, BLUE, 0.6)

	## The label inside the attic trunk, and the tags on what was taken: each one a reporter's number.
	func _f_attic_trunk() -> void:
		# the lid's lining
		box(6, 6, 100, 100, Color(0.30, 0.16, 0.14))
		for k in range(6, 106, 6):
			box(k, 6, 2, 100, Color(0.36, 0.20, 0.17))
		frame(6, 6, 100, 100, Color(0.16, 0.10, 0.06))
		frame(7, 7, 98, 98, Color(0.50, 0.38, 0.18))
		for p: Vector2i in [Vector2i(10, 10), Vector2i(100, 10), Vector2i(10, 100), Vector2i(100, 100)]:
			disc(p.x, p.y, 1, GOLD)
		paper(18, 14, 76, 40, CREAM, 0.9)
		foxed(18, 14, 76, 40)
		tiny_c("TAKEN FROM GUESTS", 56, 20, BLACK)
		box(26, 28, 60, 1, BLACK)
		for i in 3:
			box(24, 33 + i * 6, 36 + _r.randi_range(0, 20), 1, Color(BLACK, 0.75))
		# the tags
		for i in 3:
			var x := 16 + i * 30
			var y := 66 + (i % 2) * 6
			line(x + 10, 54, x + 10, y, Color(0.70, 0.62, 0.46))
			shadow(x, y, 22, 28)
			box(x, y + 4, 22, 24, BUFF)
			box(x + 4, y, 14, 4, BUFF)
			frame(x, y + 4, 22, 24, BUFF.darkened(0.3))
			disc(x + 10, y + 4, 1, Color(0.16, 0.10, 0.06))
			text_c(str(i + 1), x + 11, y + 11, BLACK)
			box(x + 4, y + 23, 14, 1, Color(BLACK, 0.5))

	## The housemaid's letter home, 1934: cheap paper, never sent, a drop of candle wax on it.
	func _f_servant_letter() -> void:
		paper(24, 14, 62, 82, Color(0.72, 0.74, 0.72), 0.9)
		hand(30, 22, 26, 1, 5, BLACK, 1.0)
		var y := 32
		for n in [3, 3, 3]:
			y = hand(30, y, 50, n, 5, BLACK, 0.6) + 4
		blot(70, 40, BLACK)
		blot(40, 66, BLACK)
		box(48, 85, 24, 1, BLACK)             # a line crossed out
		hand(48, 85, 24, 1, 5, BLACK, 1.0)
		fold(24, 54, 62, Color(0.72, 0.74, 0.72))
		box(54, 15, 1, 80, Color(0, 0, 0, 0.08))
		# candle wax
		disc(74, 82, 4, Color(0.90, 0.88, 0.76))
		disc(73, 81, 2, Color(0.97, 0.96, 0.88))
		box(78, 86, 2, 2, Color(0.90, 0.88, 0.76))

	## The grower's notes: what the bloom wants. Water, the dark, and bone.
	func _f_grower_notes() -> void:
		paper(22, 10, 68, 90, Color(0.82, 0.80, 0.66), 0.9)
		hand(28, 17, 54, 2, 5, PENCIL, 0.6)
		# water
		for k in 6:
			box(36 - k / 2, 34 + k, k + 1, 1, Color(0.24, 0.42, 0.62))
		disc(36, 42, 3, Color(0.24, 0.42, 0.62))
		# the dark
		disc(56, 39, 6, BLACK)
		disc(59, 37, 5, Color(0.82, 0.80, 0.66))
		# bone
		box(70, 38, 14, 3, Color(0.93, 0.91, 0.84))
		for p: Vector2i in [Vector2i(70, 37), Vector2i(70, 41), Vector2i(84, 37), Vector2i(84, 41)]:
			disc(p.x, p.y, 2, Color(0.93, 0.91, 0.84))
		tiny_c("1", 36, 49, PENCIL)
		tiny_c("2", 56, 49, PENCIL)
		tiny_c("3", 77, 49, PENCIL)
		# a bed of it
		box(30, 62, 52, 12, Color(0.36, 0.26, 0.16))
		frame(30, 62, 52, 12, Color(0.20, 0.14, 0.08))
		for i in 40:
			box(32 + _r.randi_range(0, 47), 60 + _r.randi_range(0, 6), 2, 2, BLOOM.lightened(_r.randf_range(-0.1, 0.25)))
		hand(28, 82, 54, 3, 5, PENCIL, 0.6)
		# soil, off his thumb
		disc(84, 92, 4, Color(0.24, 0.16, 0.08, 0.3))

	## The boat log: a canvas-covered book gone stiff with river water, an anchor on its label.
	func _f_boat_log() -> void:
		book(26, 12, 58, 86, Color(0.20, 0.28, 0.36), 7)
		# water marks
		for k in 30:
			box(33 + k * 5 / 3, 82 + int(sin(k * 0.7) * 2.0), 2, 1, Color(0.62, 0.68, 0.70, 0.5))
		box(33, 84, 50, 13, Color(0, 0, 0, 0.14))
		label(38, 22, 40, 34, "", "", BLACK, Color(0.84, 0.82, 0.72))
		tiny_c("BOAT LOG", 58, 26, BLACK)
		# an anchor
		ring(58, 37, 2, BLACK)
		box(58, 39, 1, 12, BLACK)
		box(54, 42, 9, 1, BLACK)
		line(52, 46, 55, 50, BLACK)
		line(55, 50, 58, 51, BLACK)
		line(64, 46, 61, 50, BLACK)
		line(61, 50, 58, 51, BLACK)
		tiny_c("1964", 58, 59, Color(0.75, 0.80, 0.84))
		# a length of cord, to tie it shut
		box(26, 68, 60, 2, Color(0.74, 0.66, 0.48))
		box(26, 68, 60, 1, Color(0.86, 0.78, 0.60))
		disc(72, 69, 2, Color(0.74, 0.66, 0.48))
		line(72, 69, 78, 76, Color(0.74, 0.66, 0.48))
		line(72, 69, 66, 77, Color(0.74, 0.66, 0.48))

	## The gate book: who came in, and when. No column for when they left.
	func _f_gate_book() -> void:
		var pages := open_book(10, 14, 92, 84, Color(0.26, 0.20, 0.12), CREAM)
		var names := ["IN", "NAME", "IN", "NAME"]
		for p in 2:
			var pg: Rect2i = pages[p]
			tiny(names[p * 2], pg.position.x, pg.position.y - 3, BLACK)
			tiny(names[p * 2 + 1], pg.position.x + 13, pg.position.y - 3, BLACK)
			box(pg.position.x - 2, pg.position.y + 4, pg.size.x + 4, 1, BLACK)
			box(pg.position.x + 10, pg.position.y - 4, 1, pg.size.y + 6, Color(BLACK, 0.5))
			for i in 10:
				var y := pg.position.y + 9 + i * 6
				box(pg.position.x - 2, y + 2, pg.size.x + 4, 1, Color(BLACK, 0.2))
				if p == 1 and i > 5:
					continue
				hand(pg.position.x, y, 8, 1, 5, BLUE, 1.0)
				hand(pg.position.x + 13, y, pg.size.x - 14, 1, 5, BLUE, 0.5 + _r.randf() * 0.5)
		var r: Rect2i = pages[1]
		# the last line: the press, tonight
		box(r.position.x - 2, r.position.y + 37, r.size.x + 4, 7, Color(RED, 0.16))
		# the pen, on its chain
		box(55, 36, 2, 26, Color(0.10, 0.10, 0.12))
		box(55, 62, 2, 3, GOLD)
		for k in 11:
			box(55 + (k % 2), 34 - k * 2, 2, 2, Color(0.60, 0.60, 0.64))

	## Lenore's headstone: the smallest in the yard, kept clean, and two words cut in later.
	func _f_lenore_stone() -> void:
		# the yard at night
		for i in 30:
			box(_r.randi_range(4, 106), _r.randi_range(4, 40), 1, 1, Color(1, 1, 1, _r.randf_range(0.1, 0.4)))
		box(4, 92, 104, 16, Color(0.08, 0.13, 0.08))
		var stone := Color(0.60, 0.60, 0.58)
		shadow(30, 22, 52, 76, 3.0)
		disc(56, 40, 26, stone)
		box(30, 40, 53, 58, stone)
		for k in 58:
			box(30, 40 + k, 2, 1, stone.lightened(0.14))
			box(80, 40 + k, 3, 1, stone.darkened(0.2))
		for i in 70:
			box(32 + _r.randi_range(0, 47), 22 + _r.randi_range(0, 72), 2, 1, stone.darkened(_r.randf_range(0.04, 0.12)))
		var cut := Color(0.20, 0.20, 0.20)
		# a lamb, lying down, as on her card
		disc(56, 30, 4, cut)
		disc(51, 31, 3, cut)
		box(46, 28, 4, 4, cut)
		tiny_c("LENORE", 56, 42, cut)
		tiny_c("ASHGROVE", 56, 49, cut)
		box(44, 57, 24, 1, cut)
		tiny_c("1921 - 1930", 56, 61, cut)
		tiny_c("SHE SLEEPS", 56, 70, cut)
		# cut in much later, and much deeper
		var deep := Color(0.05, 0.05, 0.05)
		text_c("NOT HERE", 56, 79, deep)
		text_c("NOT HERE", 57, 79, Color(deep, 0.6))
		for k in 26:
			box(4 + k * 4 + _r.randi_range(0, 2), 90 + _r.randi_range(0, 2), 1, _r.randi_range(2, 5), Color(0.14, 0.24, 0.12))

	## Lenore's height on the plaster, and the years he went on marking it without her.
	func _f_stair_marks() -> void:
		# plaster, and a ladder of pencil lines up it: hers dark, the ones after her fainter
		box(4, 4, 104, 104, Color(0.62, 0.58, 0.50))
		for i in 160:
			box(4 + _r.randi_range(0, 102), 4 + _r.randi_range(0, 102), 2, 1, Color(0.50, 0.46, 0.39, _r.randf_range(0.2, 0.6)))
		line(84, 6, 90, 40, Color(0.42, 0.38, 0.32, 0.6))
		var years := ["1926", "1927", "1928", "1929", "1930", "31", "33", "35", "37", "39", "41", "44"]
		for i in years.size():
			var y := 96 - i * 7
			var c := Color(PENCIL, 1.0 if i < 5 else 0.62)
			box(26, y, 34 if i < 5 else 24, 1, c)
			tiny(years[i], 64 if i < 5 else 54, y - 3, c)
			if i < 5:
				hand(28, y - 2, 22, 1, 3, c, 1.0)
		box(22, 8, 1, 92, Color(PENCIL, 0.35))
		tiny("LENORE", 28, 100, Color(PENCIL, 0.9))

	## The tag he tied on the bell rope: card, black ribbon, and his square hand.
	func _f_bell_tag() -> void:
		box(52, 4, 7, 26, Color(0.62, 0.52, 0.36))       # the rope
		for i in 6:
			box(52, 5 + i * 4, 7, 1, Color(0.44, 0.36, 0.24))
		box(46, 22, 20, 6, Color(0.05, 0.05, 0.06))      # the ribbon
		line(48, 28, 40, 44, Color(0.05, 0.05, 0.06))
		line(64, 28, 72, 42, Color(0.05, 0.05, 0.06))
		paper(24, 36, 64, 62, CREAM, 0.8)
		disc(56, 41, 2, Color(0.03, 0.028, 0.03))
		tiny_c("11 NOV 1930", 56, 47, SEPIA)
		hand(30, 57, 52, 2, 6, SEPIA, 1.0)
		hand(30, 71, 52, 2, 6, SEPIA, 1.0)
		text_c("S.A.", 74, 87, SEPIA)

	## The bell-ringer's card: the four services, and the hour that is not rung.
	func _f_bell_card() -> void:
		line(56, 4, 56, 14, Color(0.70, 0.62, 0.46))
		paper(24, 12, 64, 88, CREAM, 0.8)
		disc(56, 17, 2, Color(0.03, 0.028, 0.03))
		# a bell
		disc(56, 30, 6, SEPIA)
		box(49, 30, 15, 7, SEPIA)
		box(47, 37, 19, 2, SEPIA)
		disc(56, 41, 1, SEPIA)
		box(55, 22, 3, 3, SEPIA)
		tiny_c("THE HOURS", 56, 46, SEPIA)
		box(34, 53, 44, 1, Color(SEPIA, 0.5))
		var hours := ["VESPERS", "COMPLINE", "MATINS", "LAUDS", "QUIET HOUR"]
		for i in 5:
			var y := 57 + i * 7
			tiny(hours[i], 32, y, RED if i == 4 else SEPIA)
			box(74, y + 2, 8, 1, Color(SEPIA, 0.5))
		box(30, 80, 46, 1, Color(PENCIL, 0.7))    # Lauds, struck in pencil
		hand(30, 94, 52, 1, 4, Color(PENCIL, 0.7), 1.0)

	## The sanatorium's brochure, 1902: the house above the river, in green ink.
	func _f_brochure_1902() -> void:
		var ink := Color(0.14, 0.30, 0.22)
		paper(34, 12, 56, 88, AGED.darkened(0.1), 0.6)       # the other leaves, folded behind
		paper(22, 10, 56, 90, AGED, 0.9)
		foxed(22, 10, 56, 90)
		frame(25, 13, 50, 84, ink)
		frame(27, 15, 46, 80, Color(ink, 0.45))
		tiny_c("ATLAS", 50, 19, ink)
		tiny_c("SPRINGS", 50, 26, ink)
		# the house on its hill
		box(31, 46, 38, 16, ink)
		for k in 8:
			box(46 - k, 38 + k, k * 2 + 8, 1, ink)
		box(34, 40, 4, 6, ink)
		box(62, 40, 4, 6, ink)
		for i in 5:
			for j in 2:
				box(34 + i * 7, 49 + j * 6, 3, 4, AGED)
		box(48, 55, 4, 7, AGED)
		box(28, 62, 44, 1, ink)
		# the river under it
		for k in 3:
			for j in range(29, 70, 6):
				box(j + (k % 2) * 3, 66 + k * 3, 4, 1, Color(ink, 0.7))
		tiny_c("SANATORIUM", 50, 77, ink)
		text_c("1902", 50, 86, ink)
		hand(80, 30, 9, 8, 5, Color(PENCIL, 0.7), 0.8)

	## Clara's note, pinned to the bars of the cot.
	func _f_nursery_note() -> void:
		var white := Color(0.80, 0.80, 0.76)
		box(6, 14, 100, 5, white)
		box(6, 14, 100, 1, white.lightened(0.2))
		box(6, 18, 100, 1, white.darkened(0.3))
		box(6, 96, 100, 5, white)
		box(6, 100, 100, 1, white.darkened(0.3))
		for k in 9:
			box(10 + k * 12, 19, 4, 77, white.darkened(0.08))
			box(10 + k * 12, 19, 1, 77, white.lightened(0.15))
			box(13 + k * 12, 19, 1, 77, white.darkened(0.3))
		paper(30, 26, 54, 62, Color(0.88, 0.84, 0.78))
		# a safety pin
		box(50, 24, 14, 1, Color(0.70, 0.71, 0.74))
		box(50, 27, 14, 1, Color(0.70, 0.71, 0.74))
		box(49, 24, 2, 4, Color(0.70, 0.71, 0.74))
		box(63, 23, 3, 6, Color(0.50, 0.51, 0.54))
		hand(36, 36, 20, 1, 5, SEPIA, 1.0)
		hand(36, 46, 42, 3, 5, SEPIA, 0.6)
		hand(36, 64, 42, 2, 5, SEPIA, 0.6)
		text("C.", 70, 76, SEPIA)

	## The board's minutes, October 1993: typed, stapled, stamped.
	func _f_board_minutes() -> void:
		paper(30, 14, 60, 84, WHITE.darkened(0.12), 0.2)
		paper(27, 12, 60, 84, WHITE.darkened(0.06), 0.2)
		paper(24, 10, 60, 84, WHITE, 0.3)
		perennial(24, 10, 60)
		staple(27, 21)
		text("MINUTES", 36, 22, BLACK)
		tiny("PRESENT:", 30, 35, BLACK)
		typed(64, 36, 16, 1, 4, BLACK, 1.0)
		var y := 44
		for n in [3, 3, 3]:
			y = typed(30, y, 48, n, 4, BLACK, 0.6) + 3
		stamp(34, 80, "CONFIDENTIAL", RED)

	## The roll of the Kept: a great book, every name since 1931, the last ones still wet.
	func _f_kept_roll() -> void:
		var pages := open_book(4, 14, 104, 86, Color(0.18, 0.10, 0.07), PARCH.lightened(0.15))
		for p: Vector2i in [Vector2i(4, 14), Vector2i(100, 14), Vector2i(4, 92), Vector2i(100, 92)]:
			box(p.x, p.y, 8, 8, Color(0.62, 0.48, 0.20))
			box(p.x + 1, p.y + 1, 6, 1, Color(0.84, 0.70, 0.36))
		for p in 2:
			var pg: Rect2i = pages[p]
			tiny("1931" if p == 0 else "1993", pg.position.x + pg.size.x / 2 - 8, pg.position.y - 3, SEPIA)
			for c in 2:
				for i in 11:
					var x := pg.position.x + c * (pg.size.x / 2 + 1)
					var y := pg.position.y + 7 + i * 6
					if p == 1 and c == 1 and i > 6:
						continue
					var fresh := p == 1 and c == 1 and i > 4
					hand(x, y, pg.size.x / 2 - 4, 1, 5, BLACK if fresh else SEPIA, 0.6 + _r.randf() * 0.4)
					box(x - 3, y - 2, 1, 3, RED)
					box(x - 4, y - 1, 3, 1, RED)
		ribbon(54, 92, 10, RED)

	## The warden's card on his cot: a few square lines, and a row of hooks with nothing on them.
	func _f_warden_cell() -> void:
		paper(26, 18, 60, 76, Color(0.80, 0.76, 0.64), 0.7)
		hand(32, 25, 48, 4, 6, BLACK, 0.5)
		# the rail, and every hook on it empty
		box(32, 56, 48, 3, Color(0.30, 0.20, 0.12))
		for k in 8:
			box(34 + k * 6, 59, 1, 4, BLACK)
			box(34 + k * 6, 62, 3, 1, BLACK)
		# one drop of green, from the spring under the cot
		disc(72, 82, 3, Color(0.32, 0.72, 0.40))
		hand(32, 72, 30, 2, 6, BLACK, 0.7)

	## Pryce's last sample: a vial from the spring, and the flow falling year on year.
	func _f_last_sample() -> void:
		paper(16, 16, 66, 80, WHITE, 0.4)
		for k in range(0, 66, 6):
			box(16 + k, 17, 1, 78, Color(0.35, 0.60, 0.70, 0.18))
		for k in range(0, 80, 6):
			box(17, 16 + k, 64, 1, Color(0.35, 0.60, 0.70, 0.18))
		tiny("FLOW", 22, 22, BLACK)
		box(24, 30, 1, 34, BLACK)
		box(24, 63, 50, 1, BLACK)
		line(26, 34, 44, 40, RED)
		line(44, 40, 58, 50, RED)
		line(58, 50, 72, 60, RED)
		tiny("1987", 22, 66, BLACK)
		tiny("1993", 58, 66, BLACK)
		hand(22, 78, 54, 3, 5, BLACK, 0.5)
		# the vial
		shadow(80, 20, 14, 62, 3.0)
		box(80, 20, 14, 62, Color(0.70, 0.80, 0.80, 0.55))
		disc(87, 82, 6, Color(0.70, 0.80, 0.80, 0.55))
		box(81, 62, 12, 20, BLOOM)
		disc(87, 82, 5, BLOOM)
		box(81, 62, 12, 1, BLOOM.lightened(0.3))
		box(82, 22, 2, 56, Color(1, 1, 1, 0.35))
		box(79, 14, 16, 7, Color(0.16, 0.16, 0.18))
		box(79, 14, 16, 1, Color(0.34, 0.34, 0.38))
		box(80, 34, 14, 16, CREAM)
		tiny("93", 84, 39, BLACK)

	# ------------------------------------------------------------ the Easter eggs' papers

	## The bell-ringer's confession: a page torn from the Founding Day order of service.
	func _f_egg_float_confession() -> void:
		paper(24, 12, 62, 86, AGED, 0.9)
		foxed(24, 12, 62, 86)
		torn_left(24, 12, 86)
		# the printed side shows through at the head
		tiny_c("FOUNDING DAY", 56, 17, Color(SEPIA, 0.45))
		tiny_c("1931", 56, 24, Color(SEPIA, 0.45))
		box(36, 32, 40, 1, Color(SEPIA, 0.35))
		hand(32, 38, 30, 1, 5, BLACK, 1.0)
		var y := 46
		for n in [3, 3, 2]:
			y = hand(32, y, 50, n, 5, BLACK, 0.6, 0.2) + 4
		# a boot print, where the bearers stood on it
		for k in 6:
			box(60, 70 + k * 4, 16 - absi(k - 2) * 2, 2, Color(0.20, 0.14, 0.08, 0.22))
		fold(24, 56, 62, AGED)

	## The Door Book: the doorkeeper's own, a key laid across it.
	func _f_egg_keepers_log() -> void:
		book(24, 12, 60, 86, Color(0.26, 0.17, 0.09), 8)
		for p: Vector2i in [Vector2i(76, 12), Vector2i(76, 90)]:
			box(p.x, p.y, 8, 8, Color(0.34, 0.34, 0.36))
		label(38, 24, 40, 20, "THE DOOR", "BOOK")
		tiny_c("1931", 58, 50, GOLD)
		# an iron key, on a cord
		key(35, 65, 40, Color(0, 0, 0, 0.45))
		key(34, 64, 40, Color(0.46, 0.46, 0.50))
		line(38, 68, 30, 96, Color(0.70, 0.62, 0.46))
		line(30, 96, 24, 104, Color(0.70, 0.62, 0.46))
		tiny_c("41", 58, 82, Color(0.70, 0.62, 0.46))

	## The notebook from Cold Storage: soaked through, the last page set out like a form.
	func _f_egg_ticket_1152() -> void:
		shadow(26, 16, 60, 84, 3.0)
		var wet := Color(0.62, 0.66, 0.66)
		box(26, 16, 60, 84, wet)
		for k in 84:
			var wob := int(sin(k * 0.3) * 1.5)
			box(26 + wob, 16 + k, 1, 1, wet.darkened(0.2))
			box(85 + wob, 16 + k, 2, 1, Color(0.03, 0.028, 0.03))
		box(26, 16, 60, 4, wet.darkened(0.3))
		spiral(26, 16, 60)
		for i in 12:
			damp(_r.randi_range(32, 80), _r.randi_range(24, 94), _r.randi_range(4, 9), Color(0.16, 0.22, 0.26, 0.12))
		text("TICKET", 32, 24, Color(0.10, 0.12, 0.24))
		text("1152", 32, 34, Color(0.10, 0.12, 0.24))
		for i in 3:
			tiny(str(i + 1) + ".", 32, 47 + i * 7, Color(0.10, 0.12, 0.24))
			hand(41, 50 + i * 7, 38, 1, 5, Color(0.10, 0.12, 0.24, 0.7), 0.5 + _r.randf() * 0.5, 0.3)
		hand(32, 72, 46, 2, 5, Color(0.10, 0.12, 0.24, 0.6), 0.6, 0.3)
		stamp(40, 84, "WON'T FIX", RED)

	## The sticky note on the telex.
	func _f_egg_sticky_note() -> void:
		shadow(20, 20, 72, 72, 3.0)
		var y := Color(0.92, 0.84, 0.30)
		box(20, 20, 72, 72, y)
		box(20, 20, 72, 9, y.darkened(0.08))
		box(20, 91, 72, 1, y.darkened(0.25))
		# the corner curling up
		for k in 10:
			box(82 + k, 91 - k, 10 - k, 1, Color(0.03, 0.028, 0.03))
			box(82 + k, 91 - k, 1, 1, y.darkened(0.3))
		var ink := Color(0.10, 0.10, 0.14)
		var rows := ["IF IT ISN'T", "TELEXED,", "IT DIDN'T", "HAPPEN."]
		for i in 4:
			var x := 26
			for ch in rows[i]:
				if ch == " ":
					x += 4
					continue
				text(ch, x, 34 + i * 12 + _r.randi_range(-1, 0), ink)
				x += text_w(ch) + 1

	# ------------------------------------------------------------ things the eggs let you look at

	## The press badge on the man on the floor.
	func _f_egg_stringer() -> void:
		# the raincoat's lapel
		box(4, 4, 104, 104, Color(0.42, 0.38, 0.28))
		for k in 104:
			box(4 + k, 4, 1, 104, Color(0, 0, 0, 0.0 + 0.25 * float(k) / 104.0))
		line(20, 4, 70, 108, Color(0.26, 0.23, 0.16))
		line(21, 4, 71, 108, Color(0.26, 0.23, 0.16))
		shadow(22, 34, 68, 44, 3.0)
		box(22, 34, 68, 44, Color(0.88, 0.86, 0.78))
		frame(22, 34, 68, 44, BLACK)
		box(22, 34, 68, 12, BLACK)
		text_c("PRESS", 56, 36, Color(0.88, 0.86, 0.78))
		tiny_c("THE GAZETTE", 56, 51, BLACK)
		box(30, 59, 52, 1, Color(BLACK, 0.5))
		text_c("STRINGER", 56, 63, RED)
		box(52, 28, 8, 8, Color(0.60, 0.60, 0.64))
		box(54, 30, 4, 4, Color(0.30, 0.30, 0.34))
		# rain, long dried
		damp(34, 70, 5, Color(0.2, 0.16, 0.10, 0.2))

	## The page out of his raincoat: typed, folded in eight, wet through, and nobody's name on it.
	func _f_egg_stringer_notes() -> void:
		paper(22, 6, 68, 100, Color(0.80, 0.80, 0.70))
		for k in [31, 56, 81]:
			box(22, k, 68, 1, Color(0, 0, 0, 0.16))
			box(22, k + 1, 68, 1, Color(1, 1, 1, 0.18))
		box(56, 6, 1, 100, Color(0, 0, 0, 0.14))
		tiny_c("THE ATLAS CITY", 56, 12, BLACK)
		text_c("GAZETTE", 56, 19, BLACK)
		box(28, 30, 56, 1, Color(BLACK, 0.6))
		text("BY", 30, 35, BLACK)
		box(46, 43, 36, 1, Color(BLACK, 0.45))
		for i in 9:
			typed(28, 51 + i * 5, 56, 1, 5, BLACK, 0.85 if i % 4 != 3 else 0.45)
		for i in 7:
			damp(_r.randi_range(28, 84), _r.randi_range(60, 102), _r.randi_range(5, 11), Color(0.10, 0.30, 0.16, 0.13))

	## The sanatorium's standing orders for the bath: a printed card in a tin frame, and the line
	## somebody typed under it when the bath was closed.
	func _f_bath_orders() -> void:
		box(14, 6, 84, 100, Color(0.34, 0.38, 0.40))
		frame(14, 6, 84, 100, Color(0.18, 0.20, 0.22))
		paper(20, 12, 72, 88, Color(0.84, 0.82, 0.70))
		text_c("BATH NO. 3", 56, 17, BLACK)
		tiny_c("STANDING ORDERS", 56, 28, BLACK)
		box(28, 36, 56, 1, Color(BLACK, 0.6))
		for i in 4:
			tiny(str(i + 1) + ".", 25, 41 + i * 9, BLACK)
			typed(34, 42 + i * 9, 52, 2, 4, BLACK, 0.9)
		# The switch, open, with its lamp
		box(50, 78, 12, 10, Color(0.40, 0.42, 0.44))
		line(56, 84, 64, 76, Color(0.62, 0.34, 0.16))
		disc(56, 75, 2, Color(0.20, 0.52, 0.24))
		typed(28, 93, 56, 1, 5, RED, 0.9)

	## The specimen jar: the lid pushed off from the inside.
	func _f_egg_subject_zero() -> void:
		box(6, 96, 100, 6, Color(0.30, 0.31, 0.34))
		box(6, 96, 100, 1, Color(0.46, 0.47, 0.50))
		var glass := Color(0.62, 0.74, 0.72, 0.38)
		shadow(30, 24, 52, 72, 3.0)
		box(30, 28, 52, 68, glass)
		box(30, 28, 2, 68, Color(1, 1, 1, 0.25))
		box(34, 30, 3, 60, Color(1, 1, 1, 0.14))
		box(80, 28, 2, 68, Color(0, 0, 0, 0.25))
		box(28, 24, 56, 5, Color(0.70, 0.80, 0.78, 0.6))
		# what is left of it, and what it left on the rim
		box(32, 84, 48, 12, Color(BLOOM, 0.5))
		var glow := Color(0.45, 0.95, 0.40)
		for i in 9:
			box(30 + _r.randi_range(0, 50), 23 + _r.randi_range(0, 5), _r.randi_range(2, 5), 2, glow)
		box(44, 28, 3, 12, Color(glow, 0.7))
		box(66, 28, 2, 7, Color(glow, 0.7))
		# the lid, off, lying against it
		box(70, 88, 34, 8, Color(0.36, 0.37, 0.40))
		box(70, 88, 34, 2, Color(0.56, 0.57, 0.60))
		box(36, 48, 40, 26, CREAM)
		frame(36, 48, 40, 26, Color(0.4, 0.36, 0.28))
		tiny_c("SUBJECT", 56, 51, BLACK)
		text_c("0", 56, 59, BLACK)
		box(40, 70, 32, 1, Color(PENCIL, 0.7))

	## The whiteboard: this quarter's tonic.
	func _f_egg_roadmap() -> void:
		shadow(6, 14, 100, 78, 3.0)
		box(6, 14, 100, 78, Color(0.62, 0.63, 0.66))
		box(9, 17, 94, 72, Color(0.92, 0.93, 0.92))
		box(6, 90, 100, 3, Color(0.46, 0.47, 0.50))
		box(20, 88, 12, 3, RED)
		box(36, 88, 12, 3, Color(0.10, 0.30, 0.60))
		var blue := Color(0.10, 0.26, 0.56)
		tiny("TONIC: THIS QUARTER", 14, 21, blue)
		box(14, 28, 76, 1, blue)
		var cols := ["NOW", "NEXT", "LATER"]
		for i in 3:
			var x := 12 + i * 30
			frame(x, 33, 28, 34, blue)
			tiny_c(cols[i], x + 14, 36, blue)
			box(x + 3, 43, 22, 1, Color(blue, 0.6))
			hand(x + 3, 49, 22, 3, 5, BLACK, 0.6)
		# a sticky note: ship Monday
		box(16, 54, 20, 14, Color(0.92, 0.84, 0.30))
		tiny("SHIP", 18, 56, BLACK)
		tiny("MON", 18, 62, BLACK)
		tiny("RISKS:", 14, 72, RED)
		hand(40, 74, 40, 1, 5, BLACK, 1.0)
		box(38, 74, 46, 1, RED)
		tiny("KNOWN ISSUE", 40, 80, Color(0.10, 0.45, 0.20))

	## The tall clock, stopped, and the two hollows in its door.
	func _f_egg_clock() -> void:
		var wood := Color(0.20, 0.11, 0.06)
		shadow(34, 6, 44, 100, 3.0)
		box(38, 34, 36, 62, wood)
		box(34, 10, 44, 26, wood.lightened(0.05))
		box(32, 6, 48, 5, wood.darkened(0.2))
		box(34, 96, 44, 8, wood.darkened(0.2))
		box(38, 34, 2, 62, wood.lightened(0.14))
		clock(56, 23, 10, Color(0.16, 0.12, 0.08), Color(0.86, 0.82, 0.68))
		ring(56, 23, 11, GOLD.darkened(0.2))
		# the pendulum door, and the two hollows
		box(44, 42, 24, 44, wood.darkened(0.25))
		frame(44, 42, 24, 44, wood.lightened(0.18))
		box(55, 44, 2, 22, GOLD.darkened(0.2))
		disc(56, 68, 4, GOLD)
		ring(51, 80, 2, Color(0.04, 0.03, 0.02))
		ring(61, 80, 2, Color(0.04, 0.03, 0.02))
		box(46, 90, 20, 5, Color(0.62, 0.48, 0.20))
		box(48, 92, 16, 1, Color(0.25, 0.17, 0.06))

	## A little plaster Father Ashgrove, eyes painted shut.
	func _f_egg_figurine() -> void:
		var pl := Color(0.84, 0.82, 0.76)
		shadow(38, 20, 36, 82, 3.0)
		box(34, 90, 44, 12, pl.darkened(0.15))
		box(34, 90, 44, 2, pl)
		tiny_c("OF 12", 56, 94, Color(0.3, 0.28, 0.26))
		# robes
		for k in 56:
			var hw := 9 + k / 6
			box(56 - hw, 34 + k, hw * 2, 1, pl.darkened(0.04 if k % 9 else 0.16))
		box(56, 40, 1, 50, pl.darkened(0.25))
		# head
		disc(56, 24, 8, pl)
		box(50, 12, 13, 6, Color(0.50, 0.48, 0.46))
		box(51, 24, 4, 1, Color(0.2, 0.18, 0.16))
		box(58, 24, 4, 1, Color(0.2, 0.18, 0.16))
		box(54, 29, 5, 1, Color(0.5, 0.36, 0.32))
		# hands, folded
		disc(56, 52, 4, pl.lightened(0.06))
		box(52, 52, 9, 1, pl.darkened(0.3))
		box(46, 44, 4, 10, pl.darkened(0.12))
		box(63, 44, 4, 10, pl.darkened(0.12))
		box(62, 20, 3, 3, pl.darkened(0.3))     # a chip out of it

## Words on walls: brass plates, enamel signs and painted letters you can read from where the
## room's cameras hang.
##
## The picture is about 426 by 266 pixels on a Steam Deck, so what decides whether a sign can be
## read is how many of those pixels one letter gets. Signs used to be sized by their board, with
## the words fitted inside, and a smooth typeface shrunk to five pixels tall is a smear. Here a
## sign is sized by its letters: they are the game's own 5x7 pixel letters (pixel_font.gd), and
## `letter` is how big one of those pixels is on the wall, in metres. The board comes out as big
## as its words need. `placed` keeps a list of every sign, for tests/test_signs.gd to measure.
extends RefCounted

const D := preload("res://scripts/dressing.gd")
const FONT := preload("res://scripts/pixel_font.gd")

const TALL := 7          # a capital, in font pixels
const LEADING := 10      # from one line to the next
const SPACE := 3
const FINE := 6          # texels to a font pixel, so the edges stay straight at an angle

## [board, ink, edge, how much it glows on its own]
const STYLES := {
	"brass": [Color(0.70, 0.53, 0.22), Color(0.06, 0.035, 0.015), Color(0.93, 0.77, 0.42), 0.35],
	"enamel": [Color(0.80, 0.77, 0.66), Color(0.08, 0.08, 0.10), Color(0.30, 0.28, 0.24), 0.16],
	"stone": [Color(0.50, 0.47, 0.41), Color(0.07, 0.06, 0.05), Color(0.34, 0.31, 0.27), 0.16],
	"card": [Color(0.86, 0.82, 0.70), Color(0.10, 0.09, 0.14), Color(0.66, 0.60, 0.46), 0.18],
	"tonic": [Color(0.76, 0.71, 0.53), Color(0.08, 0.26, 0.13), Color(0.10, 0.30, 0.15), 0.16],
}

## Every sign up tonight: {"in": the node it hangs on, "at", "front", "size", "letter", "words"}.
static var placed: Array = []

static var _tex := {}


static func _wide(line: String) -> int:
	var n := 0
	for c in line:
		n += SPACE + 1 if c == " " or not FONT.GLYPHS.has(c) else (FONT.GLYPHS[c][0] as String).length() + 1
	return maxi(0, n - 1)


## How big those lines are, in font pixels, with `pad` of them round the edge.
static func measure(lines: Array, pad := Vector2i(4, 3)) -> Vector2i:
	var w := 0
	for l in lines:
		w = maxi(w, _wide(str(l)))
	return Vector2i(w, TALL + LEADING * (lines.size() - 1)) + pad * 2


static func _write(img: Image, lines: Array, size: Vector2i, top: int, ink: Color, lip: Color) -> void:
	for i in lines.size():
		var line := str(lines[i])
		var x := (size.x - _wide(line)) / 2
		var y := top + i * LEADING
		for c in line:
			if c == " " or not FONT.GLYPHS.has(c):
				x += SPACE + 1
				continue
			var rows: Array = FONT.GLYPHS[c]
			for yy in TALL:
				var row: String = rows[yy]
				for xx in row.length():
					if row[xx] == "#":
						img.fill_rect(Rect2i((x + xx) * FINE, (y + yy) * FINE, FINE, FINE), ink)
						if lip.a > 0.0 and rows[yy + 1][xx] != "#":
							img.fill_rect(Rect2i((x + xx) * FINE, (y + yy + 1) * FINE, FINE, 1), lip)   # the cut catches the light
			x += (rows[0] as String).length() + 1


static func _finish(key: String, img: Image, glow: float, cut: bool) -> StandardMaterial3D:
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	# Smoothly shrunk, not picked texel by texel: a letter five pixels tall keeps all its strokes
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	m.metallic_specular = 0.25
	if cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color.BLACK
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = glow
	_tex[key] = m
	return m


static func _note(p: Node3D, pos: Vector3, front: Vector3, size: Vector2, letter: float, lines: Array) -> void:
	placed = placed.filter(func(s: Dictionary) -> bool: return is_instance_valid(s["in"]))
	placed.append({"in": p, "at": pos, "front": front, "size": size, "letter": letter, "words": " ".join(lines)})


## A board screwed to the wall with words on it. `pos` is its middle, `front` points into the room.
## Returns its size in metres.
static func plate(p: Node3D, pos: Vector3, front: Vector3, lines: Array, letter: float, style := "brass", least := Vector2.ZERO) -> Vector2:
	var look: Array = STYLES[style]
	var px := measure(lines)
	px = Vector2i(maxi(px.x, ceili(least.x / letter)), maxi(px.y, ceili(least.y / letter)))
	var key := "%s|%s|%s" % ["/".join(lines), style, px]
	var m: StandardMaterial3D = _tex.get(key)
	if m == null:
		var img := Image.create(px.x * FINE, px.y * FINE, false, Image.FORMAT_RGB8)
		var board: Color = look[0]
		for y in px.y:   # paler at the top, where the light falls
			img.fill_rect(Rect2i(0, y * FINE, px.x * FINE, FINE), board * (1.08 - 0.20 * y / px.y))
		var edge: Color = look[2]
		for r: Rect2i in [Rect2i(0, 0, px.x * FINE, FINE / 2), Rect2i(0, 0, FINE / 2, px.y * FINE)]:
			img.fill_rect(r, edge)
		for r: Rect2i in [Rect2i(0, px.y * FINE - FINE / 2, px.x * FINE, FINE / 2), Rect2i(px.x * FINE - FINE / 2, 0, FINE / 2, px.y * FINE)]:
			img.fill_rect(r, board * 0.45)
		if style in ["brass", "enamel"]:
			for sx in [1, px.x - 2]:
				for sy in [1, px.y - 2]:
					img.fill_rect(Rect2i(sx * FINE, sy * FINE, FINE, FINE), board * 0.40)
		_write(img, lines, px, (px.y - TALL - LEADING * (lines.size() - 1)) / 2, look[1], (board * 1.2) if style != "card" else Color(0, 0, 0, 0))
		m = _finish(key, img, look[3], false)
	var size := Vector2(px) * letter
	var rot := Vector3(0, D.yaw_to(front), 0)
	var thick := 0.008 if style in ["card", "tonic"] else 0.035
	D.box(p, Vector3(size.x, size.y, thick), pos, D.flat((look[0] as Color) * 0.5), rot)
	D.decal(p, size, pos + front * (thick / 2.0 + 0.004), m, rot)
	_note(p, pos, front, size, letter, lines)
	return size


## Letters painted straight on the wall.
static func paint(p: Node3D, pos: Vector3, front: Vector3, lines: Array, letter: float, color: Color) -> Vector2:
	var px := measure(lines, Vector2i.ONE)
	var key := "%s|%s" % ["/".join(lines), color.to_html()]
	var m: StandardMaterial3D = _tex.get(key)
	if m == null:
		var img := Image.create(px.x * FINE, px.y * FINE, false, Image.FORMAT_RGBA8)
		img.fill(Color(color, 0.0))
		_write(img, lines, px, 1, color, Color(0, 0, 0, 0))
		m = _finish(key, img, 0.12, true)
	var size := Vector2(px) * letter
	D.decal(p, size, pos + front * 0.008, m, Vector3(0, D.yaw_to(front), 0))
	_note(p, pos, front, size, letter, lines)
	return size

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


## The words as a see-through picture: ink where the letters are, nothing round them. Shrunk smoothly
## and then cut hard at the edge, so a letter five pixels tall has all its strokes and no blur.
static func _ink(lines: Array, color: Color, glow: float) -> StandardMaterial3D:
	var key := "%s|%s" % ["/".join(lines), color.to_html()]
	if _tex.has(key):
		return _tex[key]
	var size := measure(lines, Vector2i.ONE)
	var img := Image.create(size.x * FINE, size.y * FINE, false, Image.FORMAT_RGBA8)
	img.fill(Color(color, 0.0))
	for i in lines.size():
		var line := str(lines[i])
		var x := (size.x - _wide(line)) / 2
		for c in line:
			if c == " " or not FONT.GLYPHS.has(c):
				x += SPACE + 1
				continue
			var rows: Array = FONT.GLYPHS[c]
			for yy in TALL:
				for xx in (rows[yy] as String).length():
					if rows[yy][xx] == "#":
						img.fill_rect(Rect2i((x + xx) * FINE, (1 + i * LEADING + yy) * FINE, FINE, FINE), color)
			x += (rows[0] as String).length() + 1
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.38
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	m.metallic_specular = 0.1
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_tex[key] = m
	return m


## A place on a wall for a sign: local +z looks into the room. A `free` one may be moved along the
## walls once the cameras are known (settle), so it stays out of the merged room.
static func holder(p: Node3D, pos: Vector3, front: Vector3, size: Vector2, letter: float, lines: Array, free := false) -> Node3D:
	var n := Node3D.new()
	n.name = "Sign"
	n.position = pos
	n.rotation.y = D.yaw_to(front)
	if free:
		n.set_meta("keep", true)
	p.add_child(n)
	placed = placed.filter(func(s: Dictionary) -> bool: return is_instance_valid(s.node))
	placed.append({"node": n, "size": size, "letter": letter, "words": " ".join(lines), "free": free})
	return n


## A board screwed to the wall with words on it. `pos` is its middle, `front` points into the room.
## Returns its size in metres.
static func plate(p: Node3D, pos: Vector3, front: Vector3, lines: Array, letter: float, style := "brass", least := Vector2.ZERO, pad := Vector2i(4, 3), free := false) -> Vector2:
	var look: Array = STYLES[style]
	var size := (Vector2(measure(lines, pad)) * letter).max(least)
	var n := holder(p, pos, front, size, letter, lines, free)
	var thick := 0.008 if style in ["card", "tonic"] else 0.035
	var rim := minf(0.02, letter * 0.8)
	D.box(n, Vector3(size.x, size.y, thick), Vector3.ZERO, D.flat(look[2], look[3]))
	D.box(n, Vector3(size.x - rim * 2.0, size.y - rim * 2.0, thick + 0.006), Vector3.ZERO, D.flat(look[0], look[3]))
	if style in ["brass", "enamel"]:
		for x in [-1.0, 1.0]:   # the screws
			for y in [-1.0, 1.0]:
				D.box(n, Vector3(0.018, 0.018, thick + 0.014), Vector3(x * (size.x / 2.0 - 0.045), y * (size.y / 2.0 - 0.045), 0), D.flat(look[2], look[3]))
	D.decal(n, Vector2(measure(lines, Vector2i.ONE)) * letter, Vector3(0, 0, thick / 2.0 + 0.009), _ink(lines, look[1], 0.0))
	_no_shadow(n)
	return size


## A sign is flat against its wall, so a shadow of it shows nothing and costs a draw call for each
## of its colours.
static func _no_shadow(n: Node3D) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Letters painted straight on the wall.
static func paint(p: Node3D, pos: Vector3, front: Vector3, lines: Array, letter: float, color: Color, free := false) -> Vector2:
	var size := Vector2(measure(lines, Vector2i.ONE)) * letter
	var n := holder(p, pos, front, size, letter, lines, free)
	D.decal(n, size, Vector3(0, 0, 0.008), _ink(lines, color, 0.12))
	_no_shadow(n)
	return size


# ---------------------------------------------------------------- can it be read?

const VIEW := Vector2(426, 266)   # the picture on a Deck
const ENOUGH := 0.80              # pixels of the picture to a pixel of the letters
const SHOWN := 0.93               # how much of the words has to be in frame and in the clear


## How well a camera shows a sign: x is the share of it in frame with nothing in the way, y how many
## pixels of the picture one pixel of its letters gets.
static func seen(main: Node3D, cam: Camera3D, at: Vector3, front: Vector3, size: Vector2, letter: float) -> Vector2:
	at += front * 0.05
	var side := Vector3.UP.cross(front).normalized()
	if (cam.global_position - at).dot(front) <= 0.1:
		return Vector2.ZERO
	var f := 0.5 * VIEW.y / tan(deg_to_rad(cam.fov) / 2.0)
	var inv := cam.global_transform.affine_inverse()
	var shot := func(p: Vector3) -> Vector2:
		var q: Vector3 = inv * p
		return Vector2(-9999, -9999) if q.z > -0.05 else Vector2(VIEW.x / 2.0 + q.x / -q.z * f, VIEW.y / 2.0 - q.y / -q.z * f)
	var wide: float = (shot.call(at + side * 0.5 * letter) as Vector2).distance_to(shot.call(at - side * 0.5 * letter))
	var tall: float = (shot.call(at + Vector3.UP * 0.5 * letter) as Vector2).distance_to(shot.call(at - Vector3.UP * 0.5 * letter))
	var px := minf(wide, tall)
	if px < 0.2:
		return Vector2(0.0, px)
	var clear := 0
	var space := main.get_world_3d().direct_space_state
	for i in 7:
		for j in 3:
			var p: Vector3 = at + side * (i / 6.0 - 0.5) * (size.x - letter * 4.0) + Vector3.UP * (j / 2.0 - 0.5) * (size.y - letter * 4.0)
			if not Rect2(Vector2.ZERO, VIEW).grow(-3.0).has_point(shot.call(p)):
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, p))
			if hit.is_empty() or hit.position.distance_to(p) < 0.3:
				clear += 1
	return Vector2(clear / 21.0, px)


## The best any of those cameras does: over 1 is readable.
static func best(main: Node3D, cams: Array, at: Vector3, front: Vector3, size: Vector2, letter: float) -> float:
	var top := 0.0
	for cam: Camera3D in cams:
		var got := seen(main, cam, at, front, size, letter)
		top = maxf(top, minf(got.x / SHOWN, 1.0) * minf(got.y / ENOUGH, 1.0) + (0.1 * minf(got.y, 3.0) if got.x >= SHOWN and got.y >= ENOUGH else 0.0))
	return top


## Is any of it behind a door, its frame or the lamp over it?
static func behind_door(main: Node3D, at: Vector3, front: Vector3, size: Vector2) -> bool:
	for d: Dictionary in main.doors:
		var off: Vector3 = d.pos - at
		if absf(off.dot(front)) < 0.4 and absf(off.dot(Vector3.UP.cross(front))) < 0.76 + size.x / 2.0 and at.y - size.y / 2.0 < d.pos.y + 2.96:
			return true
	return false


## The cameras that show a room.
static func cameras(main: Node3D, room: String) -> Array:
	var out := []
	for z: Dictionary in main.zones:
		if z.room == room and z.camera not in out:
			out.append(z.camera)
	return out


## Once tonight's cameras are set: a free sign that none of its room's cameras can read moves to the
## clearest bare stretch of that room's walls (fittings.gd leaves its list of what's taken).
static func settle(main: Node3D) -> void:
	for s: Dictionary in placed:
		if not s.free or not is_instance_valid(s.node) or not main.is_ancestor_of(s.node):
			continue
		var n: Node3D = s.node
		var room: Node3D = n.get_parent()
		var at := n.global_position
		var cams := cameras(main, main._room_at(at))
		var size: Vector2 = s.size
		if cams.is_empty() or (best(main, cams, at, n.global_transform.basis.z, size, s.letter) > 1.0 and not behind_door(main, at, n.global_transform.basis.z, size)):
			continue
		var top := 1.0
		for w in room.get_meta("walls", []):
			var x: float = -w.long / 2.0 + size.x / 2.0 + 0.1
			while x <= w.long / 2.0 - size.x / 2.0 - 0.1:
				for y: float in [2.5, 2.1, 2.85]:
					if y + size.y / 2.0 > 3.6 or not w.clear(x - size.x / 2.0, x + size.x / 2.0, y - size.y / 2.0, y + size.y / 2.0):
						continue
					var p: Vector3 = w.node.global_transform * Vector3(x, y, 0.03)
					var good := best(main, cams, p, w.node.global_transform.basis.z, size, s.letter)
					if good > top:
						top = good
						n.global_position = p
						n.global_rotation.y = w.node.global_rotation.y
				x += 0.35

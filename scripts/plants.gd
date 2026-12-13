## Plants and other soft, lumpy things, built the PlayStation way: a low-poly core for the body and
## crossed see-through leaf cards for the edge, all from textures painted in code.
##
## Looks only, like dressing.gd and props.gd: collision stays where the rooms put it. Every plant
## uses one shared leaf atlas, so after the room is merged a whole garden costs one or two draw
## calls. Shapes vary by a seed (a plain number, usually the plant's index in its room), never by
## randi(), so a night always looks the same when it comes back.
extends RefCounted

const D := preload("res://scripts/dressing.gd")

const CELL := 32          # texels per leaf card
const COLS := 4
const ROWS := 2
# Cells of the leaf atlas
const FROND := Vector2i(0, 0)
const BROAD := Vector2i(1, 0)
const HERB := Vector2i(2, 0)
const LAVENDER := Vector2i(3, 0)
const BITTER := Vector2i(0, 1)
const DEAD := Vector2i(1, 1)
const IVY := Vector2i(2, 1)
const STRAW := Vector2i(3, 1)

static var _tex := {}
static var _mats := {}


# ================================================================ materials

## The shared leaf atlas, see-through where there is no leaf. `glow` lights it from inside (the
## plants that were fed tonic).
static func leaf_mat(glow := 0.0) -> StandardMaterial3D:
	var k := "leaf|%.2f" % glow
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _atlas()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glow > 0.0:
		m.albedo_color = Color(0.75, 1.15, 0.7)
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color(0.55, 1.0, 0.5)
		m.emission_energy_multiplier = glow
	m.set_meta("base_color", Color(0.22, 0.34, 0.18))
	_mats[k] = m
	return m


## A tiling texture (UVs in metres, `tile` metres a copy) for the bodies: dense foliage, straw,
## coal, potting soil, terracotta, burlap.
static func body_mat(key: String, tint := Color.WHITE, tile := 1.0, glow := 0.0) -> StandardMaterial3D:
	var k := "%s|%s|%.2f|%.2f" % [key, tint.to_html(), tile, glow]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _body_tex(key)
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = Vector3(1.0 / tile, 1.0 / tile, 1.0)
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color.WHITE
		m.emission_energy_multiplier = glow
	m.set_meta("base_color", D._average(m.albedo_texture.get_image()) * tint)
	m.set_meta("tiled", true)
	_mats[k] = m
	return m


## A flat see-through stain or scatter for the floor (spilled tonic, loose straw).
static func spill_mat(key: String, glow := 0.0, tint := Color.WHITE) -> StandardMaterial3D:
	var k := "spill|%s|%.2f|%s" % [key, glow, tint.to_html()]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _body_tex(key)
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color.WHITE
		m.emission_energy_multiplier = glow
	m.set_meta("base_color", Color(0.3, 0.5, 0.3))
	_mats[k] = m
	return m


# ================================================================ plants

## A leafy bush: a lumpy core with leaf cards breaking its outline. foot is where it meets the
## soil. kind: "broad", "herb", "bitter", "dead".
static func shrub(p: Node3D, foot: Vector3, radius: float, height: float, sd := 0, kind := "broad", glow := 0.0) -> void:
	var cell := _cell(kind)
	var tint := _core_tint(kind)
	if radius > 0.18:
		var core := Vector3(radius * 0.8, height * 0.42, radius * 0.8)
		_put(p, _blob_mesh(core, 7, 4, 0.22, sd, true), foot + Vector3(0, height * 0.12, 0),
			body_mat("foliage", tint, 1.0, glow * 0.5), Vector3(0, sd * 0.9, 0))
	var b := _Build.new()
	var turn := _r(sd, 1) * PI
	for i in 3:
		b.card(foot, turn + i * PI / 3.0, 0.0, radius * 2.1, height, cell, _r(sd, 10 + i) > 0.5)
	var ring := 5 if radius > 0.25 else 3
	for i in ring:
		var a := turn + (i + 0.5) * TAU / ring + _r(sd, 20 + i) * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		var h := height * (0.65 + _r(sd, 30 + i) * 0.3)
		b.card(foot + out * radius * 0.35, a, 0.45 + _r(sd, 40 + i) * 0.35, radius * 1.2, h, cell, i % 2 == 0)
	_put(p, b.mesh(), Vector3.ZERO, leaf_mat(glow))


## A fern or palm in a pot: long fronds arching out from the middle.
static func fern(p: Node3D, foot: Vector3, size: float, sd := 0, fronds := 7) -> void:
	var b := _Build.new()
	var turn := _r(sd, 1) * TAU
	for i in fronds:
		var a := turn + i * TAU / fronds + (_r(sd, 10 + i) - 0.5) * 0.5
		var length := size * (0.8 + _r(sd, 20 + i) * 0.35)
		b.frond(foot, a, 0.5 + _r(sd, 30 + i) * 0.3, 0.7, size * 0.32, length, FROND, i % 2 == 0)
	for i in 2:
		b.card(foot, turn + i * PI / 2.0, 0.1, size * 0.3, size * 0.9, FROND, i == 0)
	_put(p, b.mesh(), Vector3.ZERO, leaf_mat())


## A clump of herbs: thin stems, small leaves. kind: "herb" (sage-green), "lavender", "bitter"
## (the tonic's herb: dark, pale-veined), "dead". `flat` lays it on its side, pulled up.
static func herb(p: Node3D, foot: Vector3, size: float, sd := 0, kind := "herb", flat := false, glow := 0.0) -> void:
	var cell := _cell(kind)
	var b := _Build.new()
	var turn := _r(sd, 1) * PI
	if flat:
		# Pulled up and thrown down: the clump on its side, the root ball beside it
		for i in 3:
			b.card(foot + Vector3(0, 0.02 + i * 0.01, 0), turn + (i - 1) * 0.35, 1.45, size * 0.9, size * 1.1, cell, i == 1)
		var root := foot - Vector3(sin(turn), 0, cos(turn)) * size * 0.12 + Vector3(0, size * 0.09, 0)
		_put(p, _blob_mesh(Vector3.ONE * size * 0.18, 6, 3, 0.25, sd), root, body_mat("soil"))
	else:
		for i in 3:
			b.card(foot, turn + i * PI / 3.0, 0.08, size * 1.1, size, cell, _r(sd, 10 + i) > 0.5)
		for i in 3:
			var a := turn + (i + 0.5) * TAU / 3.0
			b.card(foot, a, 0.6 + _r(sd, 20 + i) * 0.25, size * 0.8, size * 0.85, cell, i == 1)
	_put(p, b.mesh(), Vector3.ZERO, leaf_mat(glow))


## Ivy up a wall or a glazing bar. foot on the floor at the wall; `front` points out into the room.
static func vine(p: Node3D, foot: Vector3, height: float, front: Vector3, sd := 0, width := 0.45) -> void:
	var b := _Build.new()
	var yaw := D.yaw_to(front)
	var side := Vector3(front.z, 0, -front.x)
	var y := 0.0
	var i := 0
	while y < height - 0.05:
		var h := minf(width * 1.2, height - y)
		var drift := side * (_r(sd, i) - 0.5) * 0.25
		b.card(foot + front * 0.03 + Vector3(0, y, 0) + drift, yaw + PI / 2.0, 0.0, width, h, IVY, i % 2 == 1, front)
		if i % 2 == 0 and y > 0.3:
			# A spray standing off the wall, so it isn't a painting of ivy
			b.card(foot + front * 0.05 + Vector3(0, y, 0) + drift, yaw, 0.9, width * 0.7, width * 0.6, IVY, i % 4 == 0)
		y += h * 0.85
		i += 1
	_put(p, b.mesh(), Vector3.ZERO, leaf_mat())


## A clipped topiary ball. centre is the ball's centre.
static func topiary(p: Node3D, centre: Vector3, radius: float, sd := 0) -> void:
	_put(p, _blob_mesh(Vector3.ONE * radius, 8, 6, 0.07, sd), centre, body_mat("foliage", Color(0.85, 0.95, 0.85), 0.6), Vector3(0, sd, 0))
	var b := _Build.new()
	for i in 6:
		var a := i * TAU / 6.0 + _r(sd, i) * 0.6
		var out := Vector3(sin(a), 0, cos(a))
		b.card(centre + out * radius * 0.55 - Vector3(0, radius * 0.2, 0), a, 0.9, radius * 0.7, radius * 0.6, BROAD, i % 2 == 0)
	_put(p, b.mesh(), Vector3.ZERO, leaf_mat())


## An overgrown hedge filling `size` (a box centred on `centre`): lumps of leaf, sprays sticking out.
static func hedge_mass(p: Node3D, centre: Vector3, size: Vector3, sd := 0) -> void:
	var long_x := size.x >= size.z
	var along := Vector3(1, 0, 0) if long_x else Vector3(0, 0, 1)
	var length := size.x if long_x else size.z
	var thick := size.z if long_x else size.x
	var lumps := maxi(2, int(ceil(length / 0.5)))
	# The same leaf as the hedge walls, so it reads as the hedge come loose into the walk
	var mat := D.mat("wall_hedge")
	var foot_y := centre.y - size.y / 2.0
	var b := _Build.new()
	for i in lumps:
		var t := (i + 0.5) / lumps - 0.5
		var h := size.y * (0.88 + _r(sd, i) * 0.18)
		var r := Vector3(length / lumps * 0.95, h, thick * 0.6)
		if not long_x:
			r = Vector3(r.z, r.y, r.x)
		var c := Vector3(centre.x, foot_y, centre.z) + along * t * length * 0.85
		_put(p, _blob_mesh(r, 7, 4, 0.16, sd * 7 + i, true), c, mat, Vector3(0, i * 1.3, 0))
		for k in 3:
			var a := _r(sd, 50 + i * 3 + k) * TAU
			var out := Vector3(sin(a), 0, cos(a))
			var at := c + Vector3(out.x * r.x, 0, out.z * r.z) * 0.75 + Vector3(0, h * (0.2 + k * 0.28), 0)
			b.card(at, a, 0.7 + k * 0.2, 0.5, 0.5, BROAD, k == 1)
	_put(p, b.mesh(), Vector3.ZERO, leaf_mat())


## A terracotta pot with soil in it. foot on the shelf or floor; returns the soil's centre.
static func pot(p: Node3D, foot: Vector3, radius := 0.12, height := 0.2, broken := false) -> Vector3:
	var clay := body_mat("terracotta", Color.WHITE, 0.5)
	D.cyl(p, radius * 0.72, height * 0.85, foot + Vector3(0, height * 0.425, 0), clay, 8, radius * 0.95)
	D.cyl(p, radius * 1.05, height * 0.18, foot + Vector3(0, height * 0.91, 0), clay, 8)
	if broken:
		for i in 3:
			var a := i * 2.1
			D.box(p, Vector3(radius * 0.6, 0.015, radius * 0.4), foot + Vector3(cos(a) * radius * 1.6, 0.01, sin(a) * radius * 1.6), clay, Vector3(0.2, a, 0.1))
	var soil := foot + Vector3(0, height * 0.97, 0)
	D.cyl(p, radius * 0.92, 0.02, soil, body_mat("soil"), 8)
	return soil


## A wooden planter box: plank sides, a rim, corner posts, soil. centre at the box's middle;
## returns where the soil's top is.
static func planter(p: Node3D, centre: Vector3, size: Vector3, wood := "wood_old") -> Vector3:
	var w := D.mat(wood)
	var h := size / 2.0
	D.box(p, size - Vector3(0.06, 0.0, 0.06), centre, w)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			D.box(p, Vector3(0.08, size.y + 0.04, 0.08), centre + Vector3(sx * (h.x - 0.04), 0.02, sz * (h.z - 0.04)), D.mat("wood_dark"))
	# A rim round the top and a band of iron near the foot
	D.box(p, Vector3(size.x, 0.05, 0.07), centre + Vector3(0, h.y, h.z - 0.035), D.mat("wood_dark"))
	D.box(p, Vector3(size.x, 0.05, 0.07), centre + Vector3(0, h.y, -h.z + 0.035), D.mat("wood_dark"))
	D.box(p, Vector3(0.07, 0.05, size.z), centre + Vector3(h.x - 0.035, h.y, 0), D.mat("wood_dark"))
	D.box(p, Vector3(0.07, 0.05, size.z), centre + Vector3(-h.x + 0.035, h.y, 0), D.mat("wood_dark"))
	D.box(p, Vector3(size.x + 0.01, 0.04, size.z + 0.01), centre - Vector3(0, h.y - 0.12, 0), D.mat("iron"))
	var top := centre + Vector3(0, h.y - 0.04, 0)
	D.box(p, Vector3(size.x - 0.14, 0.02, size.z - 0.14), top, body_mat("soil"))
	return top + Vector3(0, 0.01, 0)


# ================================================================ other soft things

## Spilled tonic (or anything) on the floor: an uneven puddle and a few splashes. pos on the floor.
static func spill(p: Node3D, pos: Vector3, radius: float, sd := 0, glow := 0.7, tint := Color.WHITE) -> void:
	var m := spill_mat("spill_tonic", glow, tint)
	var b := _Build.new()
	b.flat(Vector3(pos.x, 0.012, pos.z), radius * 2.2, _r(sd, 1) * TAU, Rect2(0, 0, 1, 1))
	for i in 3:
		var a := _r(sd, 10 + i) * TAU
		var d := radius * (1.15 + _r(sd, 20 + i) * 0.4)
		b.flat(Vector3(pos.x + cos(a) * d, 0.013, pos.z + sin(a) * d), radius * 0.5, a, Rect2(0, 0, 1, 1))
	_put(p, b.mesh(), Vector3.ZERO, m)


## A bale of straw tied with twine. centre is the bale's middle.
static func bale(p: Node3D, centre: Vector3, size: Vector3, yaw := 0.0, sd := 0) -> void:
	var rot := Vector3(0, yaw, 0)
	D.box(p, size, centre, body_mat("straw", Color.WHITE, 0.5), rot)
	var basis := Basis(Vector3.UP, yaw)
	var long_x := size.x >= size.z
	for s: float in [-0.25, 0.25]:
		var off := basis * (Vector3(size.x * s, 0, 0) if long_x else Vector3(0, 0, size.z * s))
		var band := Vector3(0.025, size.y + 0.01, size.z + 0.01) if long_x else Vector3(size.x + 0.01, size.y + 0.01, 0.025)
		D.box(p, band, centre + off, D.flat(Color(0.42, 0.30, 0.16)), rot)
	# A few loose stalks sticking up at the ends (the middle stays clear to set things on)
	var b := _Build.new()
	for i in 4:
		var a := _r(sd, i) * TAU
		var end := (0.38 if i % 2 == 0 else -0.38)
		var off := Vector3(end * size.x, 0, (_r(sd, 20 + i) - 0.5) * size.z * 0.7) if long_x \
			else Vector3((_r(sd, 20 + i) - 0.5) * size.x * 0.7, 0, end * size.z)
		b.card(centre + basis * off + Vector3(0, size.y / 2.0 - 0.02, 0), a, 0.9, 0.25, 0.14, STRAW, i % 2 == 0)
	_put(p, b.mesh(), Vector3.ZERO, leaf_mat())


## Loose straw strewn over a floor patch. centre on the floor.
static func straw(p: Node3D, centre: Vector3, size: Vector2, yaw := 0.0, bed := false) -> void:
	var mi := D.decal(p, size, Vector3(centre.x, 0.013, centre.z), spill_mat("straw_bed" if bed else "straw_loose"), Vector3(-PI / 2, yaw, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A lump of earth (a spoil heap, a clod, a filled hole). centre on the floor.
static func mound(p: Node3D, centre: Vector3, size: Vector3, sd := 0, key := "soil") -> void:
	_put(p, _blob_mesh(Vector3(size.x / 2.0, size.y, size.z / 2.0), 7, 3, 0.25, sd, true), centre, body_mat(key, Color.WHITE, 0.5), Vector3(0, sd, 0))


## A tuft of straw or dry grass. foot on the floor or on top of something.
static func tuft(p: Node3D, foot: Vector3, size: float, sd := 0) -> void:
	var b := _Build.new()
	for i in 3:
		b.card(foot, _r(sd, i) * PI + i * PI / 3.0, 0.3, size * 1.3, size, STRAW, i == 1)
	_put(p, b.mesh(), Vector3.ZERO, leaf_mat())


## A heap of coal against a wall. centre is the heap's middle on the floor.
static func coal_heap(p: Node3D, centre: Vector3, size: Vector3, sd := 0) -> void:
	var coal := body_mat("coal", Color.WHITE, 0.5)
	_put(p, _blob_mesh(Vector3(size.x / 2.0, size.y, size.z / 2.0), 8, 4, 0.2, sd, true), centre, coal)
	for i in 7:
		var a := _r(sd, i) * TAU
		var d := 0.55 + _r(sd, 10 + i) * 0.35
		var at := centre + Vector3(cos(a) * size.x * 0.5 * d, 0.05, sin(a) * size.z * 0.5 * d)
		D.box(p, Vector3.ONE * (0.08 + _r(sd, 20 + i) * 0.06), at, coal, Vector3(a, a * 1.7, a * 0.6))


## A burlap sack, full and slumped, tied at the neck. foot on the floor.
static func sack(p: Node3D, foot: Vector3, size: Vector3, tint := Color(0.62, 0.5, 0.36), yaw := 0.0, sd := 0) -> void:
	var cloth := D.mat("linen", Vector2.ONE, tint)
	var body := Vector3(size.x / 2.0, size.y * 0.42, size.z / 2.0)
	_put(p, _blob_mesh(body, 7, 4, 0.12, sd), foot + Vector3(0, body.y, 0), cloth, Vector3(0, yaw, 0))
	var neck := foot + Vector3(0, size.y * 0.84, 0) + Basis(Vector3.UP, yaw) * Vector3(size.x * 0.12, 0, 0)
	D.cyl(p, size.x * 0.12, size.y * 0.16, neck, cloth, 6, size.x * 0.2, Vector3(0, 0, -0.25))
	D.cyl(p, size.x * 0.13, 0.03, neck - Vector3(0, size.y * 0.05, 0), D.flat(Color(0.35, 0.25, 0.14)), 6)


## A knot of roots come through the wall or roof: thick tapering roots twisted round a gnarled core.
static func root_knot(p: Node3D, centre: Vector3, size: Vector3, sd := 0) -> void:
	var bark := D.mat("wood_old", Vector2.ONE, Color(1.25, 1.05, 0.85))
	_put(p, _blob_mesh(size * 0.46, 7, 4, 0.3, sd), centre, bark)
	for i in 9:
		var a := _r(sd, i) * TAU
		var span := 0.7 + _r(sd, 10 + i) * 0.6
		var at := centre + Vector3(cos(a) * size.x * 0.25, (_r(sd, 20 + i) - 0.5) * size.y * 0.7, sin(a) * size.z * 0.3)
		D.cyl(p, 0.07 + _r(sd, 30 + i) * 0.05, span, at, bark, 5, 0.02, Vector3(1.1 + _r(sd, 40 + i), a, 0.4))


# ================================================================ building

## Collects leaf cards and flat quads into one mesh.
class _Build:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, nrm: Vector3) -> void:
		var base := v.size()
		v.append_array([a, b, c, d])
		uv.append_array([ua, ub, uc, ud])
		for i in 4:
			n.append(nrm)
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	## A leaf card standing on `foot`: it faces along `yaw`, leans outward by `tilt` radians.
	## `face` overrides the lighting normal (a card flat on a wall uses the wall's).
	func card(foot: Vector3, yaw: float, tilt: float, w: float, h: float, cell: Vector2i, mirror := false, face := Vector3.ZERO) -> void:
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var up := Vector3.UP * cos(tilt) + out * sin(tilt)
		var r := _uv(cell)
		var u0 := r.position.x
		var u1 := r.end.x
		if mirror:
			var t := u0
			u0 = u1
			u1 = t
		var nrm := face if face != Vector3.ZERO else (Vector3.UP * 0.7 + out * 0.5).normalized()
		quad(foot - right * w / 2 + up * h, foot + right * w / 2 + up * h, foot + right * w / 2, foot - right * w / 2,
			Vector2(u0, r.position.y), Vector2(u1, r.position.y), Vector2(u1, r.end.y), Vector2(u0, r.end.y), nrm)

	## A frond in two bends: up and out, then drooping. The texture runs along it.
	func frond(foot: Vector3, yaw: float, tilt: float, bend: float, w: float, length: float, cell: Vector2i, mirror := false) -> void:
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var up1 := Vector3.UP * cos(tilt) + out * sin(tilt)
		var t2 := tilt + bend
		var up2 := Vector3.UP * cos(t2) + out * sin(t2)
		var mid := foot + up1 * length * 0.5
		var tip := mid + up2 * length * 0.5
		var r := _uv(cell)
		var u0 := r.position.x
		var u1 := r.end.x
		if mirror:
			var t := u0
			u0 = u1
			u1 = t
		var vm := (r.position.y + r.end.y) / 2.0
		var nrm := (Vector3.UP * 0.7 + out * 0.5).normalized()
		quad(mid - right * w / 2, mid + right * w / 2, foot + right * w * 0.2, foot - right * w * 0.2,
			Vector2(u0, vm), Vector2(u1, vm), Vector2(u1, r.end.y), Vector2(u0, r.end.y), nrm)
		quad(tip - right * w * 0.15, tip + right * w * 0.15, mid + right * w / 2, mid - right * w / 2,
			Vector2(u0, r.position.y), Vector2(u1, r.position.y), Vector2(u1, vm), Vector2(u0, vm), nrm)

	## A square lying flat on the floor, `size` across, turned by `yaw`. rect is in 0..1 UVs.
	func flat(centre: Vector3, size: float, yaw: float, rect: Rect2) -> void:
		var bas := Basis(Vector3.UP, yaw)
		var h := size / 2.0
		quad(centre + bas * Vector3(-h, 0, -h), centre + bas * Vector3(h, 0, -h), centre + bas * Vector3(h, 0, h), centre + bas * Vector3(-h, 0, h),
			rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), Vector3.UP)

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		if not v.is_empty():
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

	static func _uv(cell: Vector2i) -> Rect2:
		var ix := 0.5 / (CELL * COLS)
		var iy := 0.5 / (CELL * ROWS)
		return Rect2(float(cell.x) / COLS + ix, float(cell.y) / ROWS + iy, 1.0 / COLS - ix * 2.0, 1.0 / ROWS - iy * 2.0)


static func _put(p: Node3D, mesh: ArrayMesh, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi


## A lumpy low-poly ellipsoid (or the top half of one, `dome`), UVs in metres.
static func _blob_mesh(radii: Vector3, seg := 8, rings := 5, jitter := 0.15, sd := 0, dome := false) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var lat0 := 0.0 if dome else -PI / 2.0
	var circ := TAU * maxf(radii.x, radii.z)
	var tall := PI * radii.y
	for i in rings + 1:
		var lat := lerpf(lat0, PI / 2.0, float(i) / rings)
		for j in seg + 1:
			var lon := TAU * j / seg
			var dir := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
			var k := 1.0
			if i > 0 and i < rings:
				k += (_r(sd, 100 + i * 31 + (j % seg)) - 0.5) * 2.0 * jitter
			elif dome and i == 0:
				k += (_r(sd, 100 + (j % seg)) - 0.5) * jitter
			v.append(Vector3(dir.x * radii.x, dir.y * radii.y, dir.z * radii.z) * k)
			n.append(Vector3(dir.x / radii.x, dir.y / radii.y, dir.z / radii.z).normalized())
			uv.append(Vector2(circ * j / seg, tall * (1.0 - float(i) / rings)))
	for i in rings:
		for j in seg:
			var a := i * (seg + 1) + j
			var b := a + seg + 1
			idx.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## A steady number 0..1 from a sd and a slot: the same plant always grows the same way.
static func _r(sd: int, slot: int) -> float:
	return float(absi(hash([sd, slot])) % 10007) / 10007.0


static func _cell(kind: String) -> Vector2i:
	match kind:
		"herb": return HERB
		"lavender": return LAVENDER
		"bitter": return BITTER
		"dead": return DEAD
		"ivy": return IVY
		"fern": return FROND
	return BROAD


static func _core_tint(kind: String) -> Color:
	match kind:
		"herb", "lavender": return Color(1.15, 1.15, 1.05)
		"bitter": return Color(0.75, 0.8, 0.75)
		"dead": return Color(1.4, 1.0, 0.6)
	return Color.WHITE


# ================================================================ painting

static func _atlas() -> ImageTexture:
	if _tex.has("atlas"):
		return _tex["atlas"]
	var r := RandomNumberGenerator.new()
	r.seed = hash("plants")
	var img := Image.create(CELL * COLS, CELL * ROWS, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cells := {
		FROND: _paint_frond(Color(0.26, 0.46, 0.20), r),
		BROAD: _paint_broad(Color(0.28, 0.48, 0.21), r),
		HERB: _paint_herb(Color(0.44, 0.56, 0.36), Color(0, 0, 0, 0), r),
		LAVENDER: _paint_herb(Color(0.40, 0.50, 0.35), Color(0.62, 0.48, 0.82), r),
		BITTER: _paint_herb(Color(0.22, 0.40, 0.20), Color(0.70, 0.78, 0.50), r, true),
		DEAD: _paint_herb(Color(0.40, 0.32, 0.16), Color(0, 0, 0, 0), r),
		IVY: _paint_ivy(Color(0.22, 0.40, 0.18), r),
		STRAW: _paint_straw(Color(0.68, 0.56, 0.28), r, true),
	}
	for c: Vector2i in cells:
		img.blit_rect(cells[c], Rect2i(0, 0, CELL, CELL), Vector2i(c.x * CELL, c.y * CELL))
	D._quantize(img)
	var t := ImageTexture.create_from_image(img)
	_tex["atlas"] = t
	return t


static func _body_tex(key: String) -> ImageTexture:
	if _tex.has(key):
		return _tex[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	var img: Image
	match key:
		"foliage": img = _paint_foliage(Color(0.22, 0.38, 0.17), r)
		"soil": img = _paint_soil(Color(0.20, 0.14, 0.09), r)
		"terracotta": img = _paint_terracotta(Color(0.58, 0.31, 0.18), r)
		"straw": img = _paint_straw(Color(0.66, 0.54, 0.27), r, false)
		"straw_loose": img = _paint_loose_straw(Color(0.62, 0.50, 0.25), r)
		"straw_bed": img = _paint_straw_bed(Color(0.60, 0.49, 0.25), r)
		"coal": img = _paint_coal(r)
		"spill_tonic": img = _paint_spill(Color(0.30, 0.62, 0.28), r)
		_: img = D._new(16, 16, Color(1, 0, 1))
	D._quantize(img)
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


## One leaf: a pointed oval along `dir` from `at`, darker on one side of its midrib.
static func _leaf(img: Image, at: Vector2, dir: Vector2, length: float, width: float, c: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	var steps := int(ceil(length * 2.0))
	for s in steps + 1:
		var t := float(s) / maxf(steps, 1)
		var half := width * sin(t * PI) * 0.5
		var mid := at + dir * length * t
		var wsteps := int(ceil(half * 2.0)) + 1
		for k in range(-wsteps, wsteps + 1):
			var o := float(k) / 2.0
			if absf(o) > half + 0.25:
				continue
			var q := mid + side * o
			var x := int(round(q.x))
			var y := int(round(q.y))
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var shade := 0.82 if o < 0 else 1.08
			if absf(o) < 0.4 and t > 0.1 and t < 0.85:
				shade = 1.25   # the midrib catches the light
			img.set_pixel(x, y, Color(c.r * shade, c.g * shade, c.b * shade, 1.0))


static func _line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var steps := int(ceil(a.distance_to(b) * 2.0)) + 1
	for s in steps + 1:
		var q := a.lerp(b, float(s) / steps)
		var x := int(round(q.x))
		var y := int(round(q.y))
		if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
			img.set_pixel(x, y, c)


## A fern frond: midrib bottom to top, leaflets both sides, longest in the middle.
static func _paint_frond(base: Color, r: RandomNumberGenerator) -> Image:
	var img := D._new(CELL, CELL, Color(0, 0, 0, 0))
	var stem := base * 0.7
	stem.a = 1.0
	for y in range(2, 31, 3):
		var t := float(y) / 31.0   # 0 at the tip (top), 1 at the base
		var span := 2.0 + 11.0 * sin(t * PI) * (1.0 - t * 0.35)
		var x := 16.0 + sin(t * 3.0) * 1.0
		var c := base * (1.15 - t * 0.4 + r.randf() * 0.15)
		for s: int in [-1, 1]:
			_leaf(img, Vector2(x, y), Vector2(s * 0.9, -0.42).normalized(), span, 1.7, c)
	_line(img, Vector2(16, 31), Vector2(16, 1), stem)
	return img


## Broad leaves in a loose cluster, the stems showing at the bottom.
static func _paint_broad(base: Color, r: RandomNumberGenerator) -> Image:
	var img := D._new(CELL, CELL, Color(0, 0, 0, 0))
	var stem := Color(0.18, 0.24, 0.10)
	for i in 4:
		_line(img, Vector2(16, 31), Vector2(r.randf_range(6, 26), r.randf_range(14, 22)), stem)
	for i in 26:
		var y := r.randf_range(2, 25)
		var spread := 6.0 + (y / 25.0) * 6.0
		var at := Vector2(16 + r.randf_range(-spread, spread), y)
		var dir := (at - Vector2(16, 30)).normalized().rotated(r.randf_range(-0.6, 0.6))
		var c := base * (0.75 + r.randf() * 0.5) * (1.15 - y / 60.0)
		_leaf(img, at, dir, r.randf_range(4.0, 7.0), r.randf_range(2.6, 3.8), c)
	return img


## Herb stems: thin, branching, small paired leaves; flowers at the tips if `flower` has alpha.
static func _paint_herb(base: Color, flower: Color, r: RandomNumberGenerator, veined := false) -> Image:
	var img := D._new(CELL, CELL, Color(0, 0, 0, 0))
	var stem := base * (1.4 if veined else 0.75)
	stem.a = 1.0
	for i in 7:
		var top := Vector2(r.randf_range(3, 29), r.randf_range(2, 9))
		var foot := Vector2(16 + r.randf_range(-3, 3), 31)
		_line(img, foot, top, stem)
		for k in 5:
			var t := 0.2 + k * 0.17
			var at := foot.lerp(top, t)
			var dir := (top - foot).normalized()
			var c := base * (0.8 + r.randf() * 0.45)
			for s: int in [-1, 1]:
				_leaf(img, at, dir.rotated(s * 0.9), 2.5 + (1.0 - t) * 1.5, 1.8, c)
		if flower.a > 0.0:
			for k in 4:
				var q := top + Vector2(r.randi_range(-1, 1), r.randi_range(-1, 2))
				D._px(img, int(q.x), int(q.y), flower * (0.85 + r.randf() * 0.3))
	return img


## Ivy: a wandering stem with heart-shaped leaves either side. Tiles top to bottom.
static func _paint_ivy(base: Color, r: RandomNumberGenerator) -> Image:
	var img := D._new(CELL, CELL, Color(0, 0, 0, 0))
	var stem := Color(0.24, 0.20, 0.12)
	var prev := Vector2(16, 0)
	for y in range(0, 33, 4):
		var q := Vector2(16 + sin(y * 0.4) * 4.0, y)
		_line(img, prev, q, stem)
		prev = q
	for y in range(1, 32, 5):
		var x := 16 + sin(y * 0.4) * 4.0
		for s: int in [-1, 1]:
			var c := base * (0.8 + r.randf() * 0.45)
			var at := Vector2(x, y)
			_leaf(img, at, Vector2(s, 0.25).normalized(), 6.0, 5.0, c)
	return img


## Straw: pale stalks, mostly up and down (bale sides) or a loose tuft (see-through).
static func _paint_straw(base: Color, r: RandomNumberGenerator, tuft: bool) -> Image:
	if tuft:
		var img := D._new(CELL, CELL, Color(0, 0, 0, 0))
		for i in 30:
			var foot := Vector2(16 + r.randf_range(-8, 8), 31)
			var top := Vector2(foot.x + r.randf_range(-12, 12), r.randf_range(4, 22))
			_line(img, foot, top, base * (0.7 + r.randf() * 0.6))
		return img
	var img := D._new(16, 16, Color(base.r * 0.75, base.g * 0.75, base.b * 0.75))
	for i in 70:
		var x := r.randi_range(0, 15)
		var y := r.randi_range(0, 15)
		var c := base * (0.75 + r.randf() * 0.55)
		c.a = 1.0
		var span := r.randi_range(3, 7)
		for k in span:
			D._px(img, x + (k / 3 if r.randf() < 0.3 else 0), y + k, c)
	D._grain(img, r, 0.06)
	return img


static func _paint_loose_straw(base: Color, r: RandomNumberGenerator) -> Image:
	var img := D._new(32, 32, Color(0, 0, 0, 0))
	for i in 110:
		var d := 14.0 * sqrt(r.randf())
		var a := r.randf() * TAU
		var at := Vector2(16, 16) + Vector2(cos(a), sin(a)) * d
		var dir := Vector2.from_angle(r.randf() * TAU)
		_line(img, at, at + dir * r.randf_range(3, 6), base * (0.7 + r.randf() * 0.6))
	return img


## Bedding: straw over the whole patch, thinning out at the edges.
static func _paint_straw_bed(base: Color, r: RandomNumberGenerator) -> Image:
	var img := D._new(48, 48, Color(0, 0, 0, 0))
	for i in 520:
		var at := Vector2(r.randf_range(2, 46), r.randf_range(2, 46))
		var edge := minf(minf(at.x, 48 - at.x), minf(at.y, 48 - at.y))
		if edge < 6 and r.randf() > edge / 6.0:
			continue
		var dir := Vector2.from_angle(r.randf() * TAU)
		var c := base * (0.6 + r.randf() * 0.7)
		c.a = 1.0
		_line(img, at, at + dir * r.randf_range(2, 5), c)
	return img


## Dense foliage for the bodies of bushes and hedges: overlapping leaves, dark gaps between.
static func _paint_foliage(base: Color, r: RandomNumberGenerator) -> Image:
	var img := D._new(16, 16, Color(base.r * 0.62, base.g * 0.62, base.b * 0.62))
	for i in 34:
		var at := Vector2(r.randf_range(0, 16), r.randf_range(0, 16))
		var c := base * (0.7 + r.randf() * 0.7)
		var dir := Vector2.from_angle(r.randf() * TAU)
		# Painted twice, a tile apart, so leaves wrap round the edges
		for o: Vector2 in [Vector2.ZERO, Vector2(-16, 0), Vector2(0, -16), Vector2(-16, -16)]:
			_leaf(img, at + o, dir, 3.5, 2.6, c)
	return img


static func _paint_soil(base: Color, r: RandomNumberGenerator) -> Image:
	var img := D._new(16, 16, base)
	for i in 50:
		var c := base * (0.6 + r.randf() * 0.9)
		c.a = 1.0
		D._px(img, r.randi_range(0, 15), r.randi_range(0, 15), c)
	return img


static func _paint_terracotta(base: Color, r: RandomNumberGenerator) -> Image:
	var img := D._new(16, 16, base)
	D._grain(img, r, 0.08)
	for x in 16:
		D._shade(img, x, 2, 0.8)   # the line under the rim
	for i in 3:
		D._stain(img, r.randi_range(0, 15), r.randi_range(8, 15), 3, 0.2)
	return img


static func _paint_coal(r: RandomNumberGenerator) -> Image:
	var img := D._new(16, 16, Color(0.05, 0.05, 0.06))
	for i in 24:
		var x := r.randi_range(0, 15)
		var y := r.randi_range(0, 15)
		D._rect(img, x, y, 2, 2, Color(0.09, 0.09, 0.10))
		D._px(img, x, y, Color(0.22, 0.22, 0.24))   # a glint on each lump
	return img


## A splash: one uneven pool with a darker rim, and specks round it. See-through outside.
static func _paint_spill(base: Color, r: RandomNumberGenerator) -> Image:
	var img := D._new(32, 32, Color(0, 0, 0, 0))
	var lobes := []
	for i in 6:
		lobes.append([Vector2(16, 16) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(0, 7), r.randf_range(4.0, 8.0)])
	for y in 32:
		for x in 32:
			var q := Vector2(x, y)
			var best := 9.0
			for l in lobes:
				best = minf(best, q.distance_to(l[0]) / l[1])
			if best < 1.0:
				var c := base * (0.75 if best > 0.8 else 1.0 + (0.8 - best) * 0.4)
				c.a = 1.0
				img.set_pixel(x, y, c)
	for i in 10:
		var a := r.randf() * TAU
		var q := Vector2(16, 16) + Vector2.from_angle(a) * r.randf_range(12, 15)
		D._rect(img, int(q.x), int(q.y), 1 + r.randi() % 2, 1, Color(base.r, base.g, base.b, 1.0))
	return img


# ================================================================ cellar and wash-house things

## A wine barrel lying along Z: bulged staves, iron hoops, dark heads and a brass tap on the +Z head.
static func barrel(p: Node3D, centre: Vector3, radius: float, span: float, tap := true) -> void:
	var wood := D.mat("wood", Vector2.ONE, Color(0.95, 0.85, 0.78))
	var iron := D.mat("iron")
	var end_r := radius * 0.86
	var x := Vector3(PI / 2, 0, 0)
	D.cyl(p, end_r, span / 2.0, centre - Vector3(0, 0, span / 4.0), wood, 10, radius, x)
	D.cyl(p, radius, span / 2.0, centre + Vector3(0, 0, span / 4.0), wood, 10, end_r, x)
	for f in [-0.44, -0.2, 0.2, 0.44]:
		var t: float = 1.0 - absf(f) / 0.5
		D.cyl(p, lerpf(end_r, radius, t) + 0.012, 0.045, centre + Vector3(0, 0, f * span), iron, 10, -1.0, x)
	for sz in [-1.0, 1.0]:
		D.cyl(p, end_r * 0.9, 0.02, centre + Vector3(0, 0, sz * (span / 2.0 + 0.005)), D.mat("wood_dark"), 10, -1.0, x)
	if tap:
		var head := centre + Vector3(0, -end_r * 0.45, span / 2.0)
		D.cyl(p, 0.025, 0.12, head + Vector3(0, 0, 0.05), D.mat("brass"), 6, -1.0, x)
		D.box(p, Vector3(0.025, 0.07, 0.025), head + Vector3(0, 0.04, 0.08), D.mat("brass"))


## A bottle lying on its side, its base at `base` and its neck pointing along `dir` (a unit vector in XZ).
static func bottle_lying(p: Node3D, base: Vector3, dir: Vector3, glass: Material, cap: Material, size := 1.0) -> void:
	var basis := Basis.from_euler(Vector3(0, atan2(dir.x, dir.z), 0))
	var along := basis * Vector3(0, 0, 1)
	var b := D.cyl(p, 0.04 * size, 0.24 * size, base + along * 0.12 * size, glass, 6)
	b.basis = basis * Basis.from_euler(Vector3(PI / 2, 0, 0))
	var n := D.cyl(p, 0.016 * size, 0.08 * size, base + along * 0.28 * size, glass, 5, -1.0)
	n.basis = b.basis
	var c := D.cyl(p, 0.019 * size, 0.03 * size, base + along * 0.33 * size, cap, 5)
	c.basis = b.basis


## A sheet or shirt pegged on a line at `top`: a few hanging strips at slight angles for folds,
## with pegs along the top. Faces Z.
static func hung_cloth(p: Node3D, top: Vector3, width: float, drop: float, m: Material, sd := 0) -> void:
	var strips := 3
	var w := width / strips
	for i in strips:
		var x := -width / 2.0 + w * (i + 0.5)
		var d := drop * (0.92 + _r(sd, 40 + i) * 0.12)
		var z := (_r(sd, 50 + i) - 0.5) * 0.06
		D.box(p, Vector3(w + 0.02, d, 0.015), top + Vector3(x, -d / 2.0, z), m, Vector3(0.03 * (i - 1), (i - 1) * 0.12, 0))
	for i in 3:
		D.box(p, Vector3(0.025, 0.07, 0.03), top + Vector3(-width / 2.0 + 0.05 + i * (width - 0.1) / 2.0, -0.01, 0), D.mat("wood_light"))

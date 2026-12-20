## World dressing: PS1-style textures painted in code, and the furniture and props built from them.
##
## Everything here is looks only. Collision stays in main.gd, exactly where it was, so the camera
## planner, item spots and tests don't move. Textures are small (16 texels per metre), use a short
## palette and nearest filtering, and have their shading painted in, the way PlayStation-era
## survival horror did it. `merge()` folds a room's pieces into a few meshes so the extra detail
## doesn't cost draw calls in the browser.
extends RefCounted

const PX := 16   # texels per metre

static var _tex := {}
static var _mats := {}
static var _meshes := {}


# ================================================================ materials

## A textured material. `tile` is how many metres one copy of the texture covers (for a texture
## that fits one face exactly, pass that face's size).
static func mat(key: String, tile := Vector2(1, 1), tint := Color.WHITE, glow := 0.0) -> StandardMaterial3D:
	var k := "%s|%.3f|%.3f|%s|%.2f" % [key, tile.x, tile.y, tint.to_html(), glow]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(key)
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = Vector3(1.0 / tile.x, 1.0 / tile.y, 1.0)
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color.WHITE
		m.emission_energy_multiplier = glow
	# What the baseboard and other code that wants "the colour of this" should use
	m.set_meta("base_color", _average(m.albedo_texture.get_image()) * tint)
	m.set_meta("tiled", true)   # its UVs are metres: a decal with it gets a metre-UV quad
	_mats[k] = m
	return m


## A plain colour with no texture (small parts: handles, wicks, buttons).
static func flat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var k := "flat|%s|%.2f" % [c.to_html(), glow]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	m.set_meta("base_color", c)
	_mats[k] = m
	return m


## Scenery beyond an open-air room's walls: drawn at its own brightness, since no lamp in the
## room reaches it. `fit` textures cover the face once; the others tile in metres. The sky is
## not fogged, so the roofs and trees in front of it stand out darker.
static func backdrop(key: String, tile := Vector2.ZERO, fogged := true, cut := false) -> StandardMaterial3D:
	var k := "back|%s|%.2f|%.2f|%s|%s" % [key, tile.x, tile.y, fogged, cut]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(key)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = not fogged
	if tile != Vector2.ZERO:
		m.uv1_scale = Vector3(1.0 / tile.x, 1.0 / tile.y, 1.0)
		m.set_meta("tiled", true)
	if cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.set_meta("base_color", _average(m.albedo_texture.get_image()))
	_mats[k] = m
	return m


## A decal with see-through parts (the sigil, a flame).
static func cutout(key: String, glow := 0.0) -> StandardMaterial3D:
	var k := "cut|%s|%.2f" % [key, glow]
	if _mats.has(k):
		return _mats[k]
	var m := mat(key).duplicate() as StandardMaterial3D
	m.uv1_scale = Vector3.ONE
	# The copy carries mat()'s "tiled" mark, which made decal() count its picture in metres: a
	# 1.3 m sigil showed the picture one and a third times, a 0.4 m clock showed a corner of
	# its face. A cutout's picture fits its quad once.
	m.remove_meta("tiled")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color.WHITE
		m.emission_energy_multiplier = glow
	_mats[k] = m
	return m


static func _average(img: Image) -> Color:
	var s := Color(0, 0, 0)
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			s += img.get_pixel(x, y)
			n += 1
	return Color(s.r / n, s.g / n, s.b / n)


# ================================================================ meshes

## A box whose UVs are in metres on every face (v runs down from the top edge), so a material's
## `tile` decides how big the texture is, whatever the box's size.
static func cuboid(size: Vector3) -> ArrayMesh:
	var key := "%.3f,%.3f,%.3f" % [size.x, size.y, size.z]
	if _meshes.has(key):
		return _meshes[key]
	var h := size / 2.0
	var faces := [
		[Vector3(0, 0, 1), [Vector3(-h.x, h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z)], Vector2(size.x, size.y)],
		[Vector3(0, 0, -1), [Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z)], Vector2(size.x, size.y)],
		[Vector3(1, 0, 0), [Vector3(h.x, h.y, h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z)], Vector2(size.z, size.y)],
		[Vector3(-1, 0, 0), [Vector3(-h.x, h.y, -h.z), Vector3(-h.x, h.y, h.z), Vector3(-h.x, -h.y, h.z), Vector3(-h.x, -h.y, -h.z)], Vector2(size.z, size.y)],
		[Vector3(0, 1, 0), [Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)], Vector2(size.x, size.z)],
		[Vector3(0, -1, 0), [Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z)], Vector2(size.x, size.z)],
	]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for f in faces:
		var base := v.size()
		var c: Array = f[1]
		var s: Vector2 = f[2]
		var uvs := [Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(0, s.y)]
		for i in 4:
			v.append(c[i])
			n.append(f[0])
			uv.append(uvs[i])
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[key] = mesh
	return mesh


## A looks-only box.
static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = cuboid(size)
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## A low-poly cylinder (six or eight sides, the PlayStation way). `pos` is the centre.
static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, m: Material, sides := 6, top_radius := -1.0, rot := Vector3.ZERO) -> MeshInstance3D:
	var key := "cyl|%.3f|%.3f|%.3f|%d" % [radius, height, top_radius, sides]
	if not _meshes.has(key):
		var c := CylinderMesh.new()
		c.bottom_radius = radius
		c.top_radius = radius if top_radius < 0.0 else top_radius
		c.height = height
		c.radial_segments = sides
		c.rings = 0
		_meshes[key] = c
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## A texture that shows at its own painted colours however dark the room is (night seen through
## glass). mat()'s `glow` adds white on top of the texture, which washes a dark one out to grey;
## this adds only the texture.
static func self_lit(key: String, tile := Vector2(1, 1), energy := 1.0) -> StandardMaterial3D:
	var k := "selflit|%s|%.3f|%.3f|%.2f" % [key, tile.x, tile.y, energy]
	if _mats.has(k):
		return _mats[k]
	var m := mat(key, tile).duplicate() as StandardMaterial3D
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = energy
	m.set_meta("tiled", true)
	_mats[k] = m
	return m


## Paint with see-through gaps, fitted to a face of `size` metres (stencilled letters on a wall).
static func painted_on(key: String, size: Vector2) -> StandardMaterial3D:
	var k := "paint|%s|%.3f|%.3f" % [key, size.x, size.y]
	if _mats.has(k):
		return _mats[k]
	var m := mat(key, size).duplicate() as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.set_meta("tiled", true)
	_mats[k] = m
	return m


## A flat picture facing +z (turn it with `rot`). Its texture fits it exactly.
static func decal(parent: Node3D, size: Vector2, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	# Textured materials from mat() count UVs in metres (like cuboid), so their quad does too;
	# cutouts and flat colours use a plain 0..1 quad.
	var metres := m.has_meta("tiled")
	var key := "quad|%.3f|%.3f|%s" % [size.x, size.y, metres]
	if not _meshes.has(key):
		if metres:
			_meshes[key] = _quad_m(size)
		else:
			var q := QuadMesh.new()
			q.size = size
			_meshes[key] = q
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## A quad facing +z with UVs in metres, v running down from the top edge.
static func _quad_m(size: Vector2) -> ArrayMesh:
	var w := size.x / 2
	var h := size.y / 2
	var v := PackedVector3Array([Vector3(-w, h, 0), Vector3(w, h, 0), Vector3(w, -h, 0), Vector3(-w, -h, 0)])
	var uv := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(0, size.y)])
	var n := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## The yaw that turns a +z-facing decal to face `dir` (a unit vector on the floor plane).
static func yaw_to(dir: Vector3) -> float:
	return atan2(dir.x, dir.z)


# ================================================================ merging

const CELL := 4.0

## Folds every opaque, still mesh under `root` into one mesh per material per 4 m cell. Fewer
## draw calls, same picture. Nodes with meta "keep" (and everything under them) are left alone.
static func merge(root: Node3D) -> void:
	var inv := root.global_transform.affine_inverse()
	var groups := {}   # [material, cell x, cell z, shadows] -> [[mesh, transform], ...]
	var done: Array[MeshInstance3D] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.visible or _kept(mi, root):
			continue
		var m: Material = mi.material_override
		if m == null and mi.mesh.get_surface_count() > 0:
			m = mi.mesh.surface_get_material(0)
		if m == null:
			continue
		if m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
				and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			continue
		var xf := inv * mi.global_transform
		var centre := xf * mi.mesh.get_aabb().get_center()
		var key := [m, floori(centre.x / CELL), floori(centre.z / CELL), int(mi.cast_shadow)]
		if _one_piece(mi, root):
			key = [m, 0, 0, int(mi.cast_shadow)]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append([mi.mesh, xf])
		done.append(mi)
	for key in groups:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		for part in groups[key]:
			var mesh: Mesh = part[0]
			var xf: Transform3D = part[1]
			var nb := xf.basis.inverse().transposed()
			for s in mesh.get_surface_count():
				var a := mesh.surface_get_arrays(s)
				var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var norms := PackedVector3Array()
				if a[Mesh.ARRAY_NORMAL] != null:
					norms = a[Mesh.ARRAY_NORMAL]
				var uvs := PackedVector2Array()
				if a[Mesh.ARRAY_TEX_UV] != null:
					uvs = a[Mesh.ARRAY_TEX_UV]
				var base := v.size()
				for i in verts.size():
					v.append(xf * verts[i])
					n.append((nb * norms[i]).normalized() if i < norms.size() else Vector3.UP)
					uv.append(uvs[i] if i < uvs.size() else Vector2.ZERO)
				if a[Mesh.ARRAY_INDEX] == null:
					for i in verts.size():
						idx.append(base + i)
				else:
					var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
					for i in ids:
						idx.append(base + i)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var out_mesh := ArrayMesh.new()
		out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out_mesh.surface_set_material(0, key[0])
		var out := MeshInstance3D.new()
		out.mesh = out_mesh
		out.cast_shadow = key[3]
		out.name = "Merged"
		root.add_child(out)
	for mi in done:
		mi.get_parent().remove_child(mi)
		mi.free()


## Under a node with meta "one_piece" (the scenery past an open-air room's walls): one mesh per
## material however far it spreads, since it is all in view together.
static func _one_piece(n: Node, root: Node) -> bool:
	while n != null and n != root:
		if n.has_meta("one_piece"):
			return true
		n = n.get_parent()
	return false


static func _kept(n: Node, root: Node) -> bool:
	while n != null and n != root:
		if n.has_meta("keep"):
			return true
		n = n.get_parent()
	return false


# ================================================================ painting helpers

static func _new(w: int, h: int, c: Color) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return img


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	img.set_pixel(posmod(x, img.get_width()), posmod(y, img.get_height()), c)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_px(img, xx, yy, c)


static func _shade(img: Image, x: int, y: int, f: float) -> void:
	var xx := posmod(x, img.get_width())
	var yy := posmod(y, img.get_height())
	var c := img.get_pixel(xx, yy)
	img.set_pixel(xx, yy, Color(c.r * f, c.g * f, c.b * f, c.a))


## Per-texel brightness jitter: the hand-painted grain of a PS1 texture.
static func _grain(img: Image, r: RandomNumberGenerator, amount := 0.08) -> void:
	for y in img.get_height():
		for x in img.get_width():
			_shade(img, x, y, 1.0 + (r.randf() * 2.0 - 1.0) * amount)


## A soft dark patch: damp, soot, grime.
static func _stain(img: Image, cx: int, cy: int, rad: int, strength: float) -> void:
	for y in range(cy - rad, cy + rad + 1):
		for x in range(cx - rad, cx + rad + 1):
			var d := Vector2(x - cx, y - cy).length() / maxf(rad, 1)
			if d < 1.0:
				_shade(img, x, y, 1.0 - strength * (1.0 - d))


## Water run down from the top edge.
static func _drips(img: Image, r: RandomNumberGenerator, count: int, max_len: int, strength := 0.3) -> void:
	for i in count:
		var x := r.randi_range(0, img.get_width() - 1)
		var length := r.randi_range(max_len / 3, max_len)
		for y in length:
			var f := 1.0 - strength * (1.0 - float(y) / length)
			_shade(img, x, y, f)
			_shade(img, x + 1, y, 1.0 - (1.0 - f) * 0.5)


## Rounds every channel to 32 levels, like the PlayStation's 15-bit colour.
static func _quantize(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(roundf(c.r * 31.0) / 31.0, roundf(c.g * 31.0) / 31.0, roundf(c.b * 31.0) / 31.0, c.a))


const FONT := {
	"A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110",
	"E": "111100110100111", "F": "111100110100100", "G": "011100101101011", "H": "101101111101101",
	"I": "111010010010111", "J": "001001001101010", "K": "101101110101101", "L": "100100100100111",
	"M": "101111111101101", "N": "110101101101101", "O": "010101101101010", "P": "110101110100100",
	"Q": "010101101110011", "R": "110101110101101", "S": "011100010001110", "T": "111010010010010",
	"U": "101101101101111", "V": "101101101101010", "W": "101101111111101", "X": "101101010101101",
	"Y": "101101010010010", "Z": "111001010100111", "0": "111101101101111", "1": "010110010010111",
	"2": "110001010100111", "3": "110001010001110", "4": "101101111001001", "5": "111100110001110",
	"6": "011100110101010", "7": "111001010010010", "8": "010101010101010", "9": "010101011001110",
	".": "000000000000010", "-": "000000111000000", "'": "010010000000000",
}

## Blocky 3x5 letters.
static func _text(img: Image, s: String, x: int, y: int, c: Color) -> void:
	var cx := x
	for ch in s.to_upper():
		if FONT.has(ch):
			var bits: String = FONT[ch]
			for i in 15:
				if bits[i] == "1":
					_px(img, cx + i % 3, y + i / 3, c)
		cx += 4


static func _text_width(s: String) -> int:
	return s.length() * 4 - 1


## Lines of grey "writing" on paper.
static func _scribble(img: Image, r: RandomNumberGenerator, x0: int, y0: int, w: int, rows: int, gap: int, c: Color) -> void:
	for row in rows:
		var x := x0
		var end := x0 + w - r.randi_range(0, w / 3)
		while x < end:
			var word := r.randi_range(1, 4)
			for i in word:
				if x + i < end:
					_px(img, x + i, y0 + row * gap, c)
			x += word + 1


# ================================================================ the texture library

static func tex(key: String) -> ImageTexture:
	if _tex.has(key):
		return _tex[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	var img := _paint(key, r)
	_quantize(img)
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


## Wall textures are 2 m wide and 4 m tall (one per wall height); floor and ceiling textures
## 2 m square; prop textures either tile per metre or fit one face.
static func _paint(key: String, r: RandomNumberGenerator) -> Image:
	match key:
		# ---- walls
		"wall_foyer": return _wall_estate(Color(0.55, 0.48, 0.36), Color(0.42, 0.30, 0.20), Color(0.30, 0.18, 0.10), r)
		"wall_hall": return _wall_estate(Color(0.38, 0.40, 0.30), Color(0.28, 0.30, 0.20), Color(0.26, 0.16, 0.09), r)
		"wall_records": return _wall_estate(Color(0.28, 0.36, 0.28), Color(0.40, 0.42, 0.30), Color(0.30, 0.18, 0.10), r)
		"wall_welcome": return _wall_estate(Color(0.44, 0.12, 0.12), Color(0.70, 0.52, 0.22), Color(0.22, 0.12, 0.07), r)
		"wall_dorm": return _wall_plaster(Color(0.50, 0.46, 0.38), Color(0.32, 0.22, 0.14), 22, r)
		"wall_chapel": return _wall_stone(Color(0.48, 0.45, 0.40), Color(0.28, 0.26, 0.23), r, 0.12)
		"wall_infirmary": return _wall_tiled(Color(0.82, 0.85, 0.80), Color(0.46, 0.60, 0.52), Color(0.55, 0.66, 0.60), 24, r)
		"wall_lab": return _wall_tiled(Color(0.86, 0.88, 0.86), Color(0.20, 0.50, 0.30), Color(0.80, 0.82, 0.80), 20, r)
		"wall_cold": return _wall_tiled(Color(0.80, 0.85, 0.88), Color(0.40, 0.50, 0.56), Color(0.80, 0.85, 0.88), 64, r)
		"wall_monitor": return _wall_acoustic(r)
		"wall_lounge": return _wall_paneled(Color(0.46, 0.32, 0.20), Color(0.70, 0.64, 0.50), r)
		"wall_sanctum": return _wall_paneled(Color(0.24, 0.13, 0.08), Color(0.36, 0.08, 0.08), r)
		"wall_stairs": return _wall_stone(Color(0.34, 0.32, 0.29), Color(0.18, 0.17, 0.15), r, 0.16)
		"wall_crypt": return _wall_crypt(r)
		"wall_hedge": return _hedge(Color(0.13, 0.22, 0.11), r)
		"wall_brick": return _wall_stone(Color(0.42, 0.20, 0.14), Color(0.30, 0.27, 0.24), r, 0.1)
		"wall_boards": return _planks(Color(0.34, 0.31, 0.27), r)
		"wall_rock": return _wall_stone(Color(0.26, 0.24, 0.21), Color(0.10, 0.09, 0.08), r, 0.28)
		"wall_bottling": return _wall_tiled(Color(0.78, 0.74, 0.62), Color(0.36, 0.24, 0.14), Color(0.55, 0.50, 0.40), 30, r)
		# ---- floors
		"floor_foyer": return _planks(Color(0.34, 0.22, 0.13), r)
		"floor_hall": return _planks(Color(0.30, 0.20, 0.12), r)
		"floor_records": return _planks(Color(0.36, 0.24, 0.15), r)
		"floor_dorm": return _planks(Color(0.32, 0.24, 0.17), r)
		"floor_sanctum": return _planks(Color(0.22, 0.13, 0.08), r)
		"floor_welcome": return _carpet(Color(0.36, 0.05, 0.06), Color(0.62, 0.45, 0.16), r)
		"floor_chapel": return _flagstone(Color(0.42, 0.40, 0.36), r)
		"floor_crypt": return _flagstone(Color(0.30, 0.28, 0.25), r)
		"floor_infirmary": return _checker(Color(0.70, 0.72, 0.66), Color(0.30, 0.40, 0.36), r)
		"floor_lab": return _vinyl(Color(0.74, 0.75, 0.70), r)
		"floor_cold": return _small_tiles(Color(0.70, 0.74, 0.76), r)
		"floor_monitor": return _rubber(r)
		"floor_lounge": return _shag(Color(0.40, 0.30, 0.18), r)
		"floor_stone": return _concrete(Color(0.36, 0.34, 0.31), r)
		"floor_grass": return _grass(Color(0.17, 0.24, 0.12), r)
		"floor_gravel": return _gravel(Color(0.46, 0.44, 0.40), r)
		"floor_mud": return _concrete(Color(0.24, 0.18, 0.12), r)
		"floor_boards_old": return _planks(Color(0.30, 0.28, 0.24), r)
		"floor_water": return _concrete(Color(0.10, 0.14, 0.13), r)
		# ---- ceilings
		"ceil_plaster": return _ceil_plaster(Color(0.62, 0.58, 0.50), r)
		"ceil_plaster_dark": return _ceil_plaster(Color(0.40, 0.36, 0.32), r)
		"ceil_lab": return _ceil_drop(r)
		"ceil_stone": return _ceil_stone(r)
		"ceil_night": return _night_sky(r)
		"ceil_glass": return _ceil_glass(r)
		"glass_night": return _glass_night(r)
		# ---- what stands beyond an open-air room's walls (outdoors.gd)
		"sky_night": return _sky_night(r)
		"sky_top": return _sky_top(r)
		"facade_night": return _facade_night(r)
		"roof_night": return _roof_night(r)
		"window_dark": return _window_night(false, r)
		"window_lit": return _window_night(true, r)
		"tree_night": return _tree_night(false, r)
		"cypress_night": return _tree_night(true, r)
		"water_night": return _water_night(r)
		"ground_night": return _ground_night(r)
		"ceil_beams": return _planks(Color(0.18, 0.12, 0.08), r)
		# ---- materials for props (tile per metre unless the name says otherwise)
		"wood": return _wood(Color(0.34, 0.21, 0.12), r)
		"wood_dark": return _wood(Color(0.20, 0.11, 0.07), r)
		"wood_light": return _wood(Color(0.52, 0.38, 0.24), r)
		"wood_old": return _wood(Color(0.26, 0.20, 0.15), r, 0.16)
		"leather": return _leather(Color(0.34, 0.09, 0.07), r)
		"leather_green": return _leather(Color(0.18, 0.26, 0.20), r)
		"velvet": return _velvet(Color(0.42, 0.05, 0.08), r)
		"linen": return _linen(Color(0.86, 0.86, 0.82), r)
		"sheet_lab": return _linen(Color(0.84, 0.88, 0.90), r)
		"blanket": return _blanket(Color(0.34, 0.33, 0.27), Color(0.20, 0.16, 0.12), r)
		"blanket_red": return _blanket(Color(0.40, 0.14, 0.10), Color(0.80, 0.74, 0.60), r)
		"ticking": return _ticking(r)
		"steel": return _brushed(Color(0.62, 0.64, 0.66), r)
		"steel_dark": return _brushed(Color(0.34, 0.35, 0.37), r)
		"painted_green": return _painted(Color(0.30, 0.38, 0.32), r)
		"painted_cream": return _painted(Color(0.74, 0.70, 0.58), r)
		"iron": return _iron(r)
		"stone": return _stone_prop(Color(0.48, 0.46, 0.42), r)
		"stone_dark": return _stone_prop(Color(0.32, 0.30, 0.27), r)
		"marble": return _marble(r)
		"gold": return _gold(r)
		"brass": return _gold(r, Color(0.62, 0.48, 0.22))
		"bone": return _bone(r)
		"cardboard": return _cardboard(r)
		"plastic_beige": return _painted(Color(0.70, 0.66, 0.56), r, 0.03)
		"plastic_black": return _painted(Color(0.12, 0.12, 0.13), r, 0.04)
		"paper": return _paper(r)
		"wax_white": return _wax(Color(0.92, 0.88, 0.76), r)
		"wax_red": return _wax(Color(0.62, 0.08, 0.06), r)
		"tonic": return _glass_bottle(Color(0.20, 0.62, 0.30), r)
		# ---- textures that fit one face
		"books": return _books(r, [Color(0.36, 0.08, 0.06), Color(0.14, 0.24, 0.14), Color(0.12, 0.14, 0.28), Color(0.30, 0.20, 0.10), Color(0.10, 0.09, 0.08), Color(0.46, 0.38, 0.22)])
		"ledgers": return _books(r, [Color(0.22, 0.14, 0.08), Color(0.30, 0.10, 0.08), Color(0.18, 0.18, 0.16), Color(0.66, 0.60, 0.46)], true)
		"tapes": return _tapes(r)
		"newspapers": return _paper_stack(r)
		"drawers": return _file_drawers(r)
		"locker": return _locker(Color(0.30, 0.36, 0.32), r)
		"locker_lab": return _locker(Color(0.56, 0.60, 0.58), r)
		"morgue": return _morgue_door(r)
		"crate": return _crate(r)
		"crate_tonic": return _crate_tonic(r)
		"portrait": return _portrait_founder(r)
		"painting_a": return _painting(r, Color(0.20, 0.16, 0.10), Color(0.72, 0.62, 0.48))
		"painting_b": return _painting(r, Color(0.12, 0.16, 0.18), Color(0.70, 0.66, 0.60))
		"painting_c": return _landscape(r)
		"plaque": return _plaque(r)
		"plaque_big": return _plaque_big(r)
		"stencil_circle": return _stencil(["THE CIRCLE"], Color(0.84, 0.68, 0.28), r)
		"crt": return _crt(r, false)
		"crt_rec": return _crt(r, true)
		"console": return _console(r)
		"keys": return _keys(r)
		"telex_keys": return _keys(r, Color(0.20, 0.26, 0.22))
		"grille": return _grille(r)
		"door_wood": return _door_wood(Color(0.40, 0.23, 0.12), r)
		"door_steel": return _door_steel(r)
		"door_lift": return _door_lift(r)
		"door_crypt": return _door_crypt(r)
		"door_yard": return _door_yard(r)
		"door_sealed": return _door_sealed(r)
		"sigil": return _sigil(r)
		"sigil_plate": return _sigil_plate(r)
		"altar_cloth": return _altar_cloth(r)
		"newspaper": return _newspaper(r)
		"note": return _note(r)
		"skulls": return _skulls(r)
		"cornerstone": return _cornerstone(r)
		"drain": return _drain(r)
		"poster": return _poster(r)
		"stencil_staff": return _stencil(["STAFF", "ONLY"], Color(0.86, 0.84, 0.76), r)
		"stencil_keep_clear": return _stencil(["KEEP", "CLEAR"], Color(0.80, 0.68, 0.22), r)
		"stencil_cold": return _stencil(["COLD", "ROOM"], Color(0.10, 0.20, 0.42), r)
		"stencil_cold_line": return _stencil(["COLD ROOM"], Color(0.10, 0.20, 0.42), r)
		"stencil_trial": return _stencil(["TRIAL 7"], Color(0.08, 0.34, 0.16), r)
		"dock_face": return _dock_face(r)
		"dock_top": return _concrete(Color(0.50, 0.49, 0.46), r)
		"hazard": return _hazard(r)
		"shutter": return _shutter(r)
		"sign_staff": return _sign("STAFF ONLY", Color(0.86, 0.86, 0.82), Color(0.60, 0.08, 0.06), r)
		"sign_cold": return _sign("COLD ROOM", Color(0.86, 0.86, 0.82), Color(0.12, 0.22, 0.40), r)
		# ---- the intro (scripts/intro.gd)
		"sign_courier": return _sign("THE LISLE COURIER", Color(0.16, 0.13, 0.10), Color(0.86, 0.74, 0.42), r)
		"sign_wire": return _sign("WIRE ROOM", Color(0.86, 0.86, 0.82), Color(0.10, 0.10, 0.12), r)
		"sign_lisle": return _sign("LISLE SPRINGS", Color(0.86, 0.84, 0.76), Color(0.12, 0.22, 0.14), r)
		"sign_fellowship": return _sign("THE FELLOWSHIP OF THE QUIET HOUR", Color(0.86, 0.84, 0.76), Color(0.45, 0.10, 0.08), r)
		"sign_welcome": return _sign("ALL ARE WELCOME", Color(0.86, 0.84, 0.76), Color(0.12, 0.22, 0.14), r)
		"sign_trial": return _sign("TRIAL 7", Color(0.20, 0.50, 0.30), Color(0.90, 0.92, 0.88), r)
		"chart": return _chart(r)
		"label_tonic": return _label_tonic(r)
		"flame": return _flame(r)
		"shade": return _lampshade(r)
		"fluoro": return _fluoro(r)
		"rug": return _rug(r)
		"runner": return _runner(r)
		"clock": return _clock(r)
		"key_tag": return _note(r)
	push_warning("dressing: no texture called " + key)
	return _new(4, 4, Color.MAGENTA)


# ---------------------------------------------------------------- walls

## Wallpaper above a chair rail, wood panels below, damp coming down from the ceiling.
static func _wall_estate(paper: Color, motif: Color, wood: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 64, paper)
	for y in 45:
		for x in 32:
			if x % 8 == 0:
				img.set_pixel(x, y, paper * 0.86)
			elif x % 8 == 4 and (y + 2) % 8 < 5:
				var d := absi((y + 2) % 8 - 2)
				for dx in range(-(2 - d), 3 - d):
					_px(img, x + dx, y, motif.lerp(paper, 0.35))
	_drips(img, r, 5, 30, 0.28)
	for i in 3:
		_stain(img, r.randi_range(0, 31), r.randi_range(6, 38), r.randi_range(2, 5), 0.18)
	# crown moulding
	_rect(img, 0, 0, 32, 2, wood * 0.6)
	_rect(img, 0, 2, 32, 1, wood * 1.25)
	# chair rail at about 1.1 m
	_rect(img, 0, 45, 32, 1, wood * 1.35)
	_rect(img, 0, 46, 32, 2, wood)
	_rect(img, 0, 48, 32, 13, wood * 0.9)
	for px: int in [1, 17]:
		_rect(img, px, 50, 14, 9, wood * 1.15)
		_rect(img, px + 1, 51, 13, 8, wood * 0.7)
		_rect(img, px + 1, 51, 12, 7, wood * 0.95)
	_rect(img, 0, 61, 32, 3, wood * 0.45)
	_grain(img, r, 0.05)
	return img


static func _wall_plaster(paint: Color, wood: Color, rail_y: int, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 64, paint)
	_grain(img, r, 0.06)
	for i in 6:
		_stain(img, r.randi_range(0, 31), r.randi_range(4, 60), r.randi_range(2, 6), 0.16)
	_drips(img, r, 6, 40, 0.32)
	# cracks
	for i in 2:
		var x := r.randi_range(0, 31)
		var y := r.randi_range(4, 30)
		for s in 14:
			_shade(img, x, y, 0.65)
			x += r.randi_range(-1, 1)
			y += 1
	_rect(img, 0, 64 - rail_y, 32, 1, wood * 1.3)
	_rect(img, 0, 64 - rail_y + 1, 32, rail_y - 1, paint * 0.72)
	_rect(img, 0, 60, 32, 4, wood * 0.55)
	for y in range(64 - rail_y + 1, 60):
		for x in 32:
			_shade(img, x, y, 1.0 - float(y - (64 - rail_y)) / rail_y * 0.25)
	return img


## Cut stone in courses, darker towards the floor.
static func _wall_stone(stone: Color, mortar: Color, r: RandomNumberGenerator, var_amt: float) -> Image:
	var img := _new(32, 64, mortar)
	var bh := 6
	for row in 64 / bh + 1:
		var off := (8 if row % 2 == 1 else 0) + r.randi_range(-1, 1)
		var x := -off
		while x < 32:
			var bw := r.randi_range(10, 16)
			var c := stone * (1.0 + (r.randf() * 2.0 - 1.0) * var_amt)
			c.a = 1.0
			for y in range(row * bh + 1, row * bh + bh):
				for xx in range(x + 1, x + bw):
					if y < 64:
						_px(img, xx, y, c)
			# a lighter top edge on each stone
			for xx in range(x + 1, x + bw):
				if row * bh + 1 < 64:
					_px(img, xx, row * bh + 1, c * 1.15)
			x += bw
	_grain(img, r, 0.09)
	for y in 64:
		for x in 32:
			_shade(img, x, y, 1.0 - maxf(0.0, (y - 40) / 24.0) * 0.3)
	_drips(img, r, 4, 26, 0.3)
	return img


## Tiles to shoulder height with a coloured band on top, painted wall above.
static func _wall_tiled(tile: Color, band: Color, paint: Color, tile_rows: int, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 64, paint)
	_grain(img, r, 0.04)
	var top := 64 - tile_rows
	for y in range(top, 64):
		for x in 32:
			var c := tile * (0.97 + r.randf() * 0.05)
			if x % 4 == 0 or (y - top) % 4 == 0:
				c = tile * (0.72 if tile_rows < 64 else 0.88)
			c.a = 1.0
			img.set_pixel(x, y, c)
	if tile_rows < 64:
		_rect(img, 0, top - 2, 32, 2, band)
		_rect(img, 0, top - 2, 32, 1, band * 1.2)
	# grime collects low down and runs from the top
	for y in range(40, 64):
		for x in 32:
			_shade(img, x, y, 1.0 - (y - 40) / 24.0 * 0.22)
	_drips(img, r, 4, 24, 0.22)
	for i in 4:
		_stain(img, r.randi_range(0, 31), r.randi_range(30, 62), r.randi_range(1, 3), 0.25)
	return img


static func _wall_acoustic(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 64, Color(0.40, 0.42, 0.43))
	for y in 50:
		for x in 32:
			var c := Color(0.46, 0.48, 0.48)
			if x % 16 == 0 or y % 16 == 0:
				c = Color(0.28, 0.29, 0.30)
			elif x % 3 == 1 and y % 3 == 1:
				c = Color(0.34, 0.35, 0.36)
			img.set_pixel(x, y, c)
	_rect(img, 0, 50, 32, 14, Color(0.22, 0.23, 0.24))
	_rect(img, 0, 50, 32, 1, Color(0.36, 0.37, 0.38))
	_grain(img, r, 0.05)
	return img


static func _wall_paneled(wood: Color, upper: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 64, wood)
	for y in range(14, 64):
		for x in 32:
			var c := wood * (0.92 + r.randf() * 0.1)
			if x % 4 == 0:
				c = wood * 0.55
			elif r.randf() < 0.18:
				c = wood * 0.8
			c.a = 1.0
			img.set_pixel(x, y, c)
	_rect(img, 0, 0, 32, 12, upper)
	for y in 12:
		for x in 32:
			if (x + y) % 6 == 0:
				_shade(img, x, y, 0.82)
	_rect(img, 0, 12, 32, 2, wood * 1.3)
	_rect(img, 0, 61, 32, 3, wood * 0.45)
	_grain(img, r, 0.05)
	_drips(img, r, 3, 16, 0.25)
	return img


## The crypt: rough blocks, soot above the candles, roots of damp.
static func _wall_crypt(r: RandomNumberGenerator) -> Image:
	var img := _wall_stone(Color(0.38, 0.35, 0.31), Color(0.16, 0.14, 0.12), r, 0.2)
	for i in 5:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 30), r.randi_range(3, 7), 0.3)
	for i in 3:
		var x := r.randi_range(0, 31)
		for y in r.randi_range(10, 30):
			_px(img, x + int(sin(y * 0.7) * 1.5), 34 + y, Color(0.22, 0.24, 0.16))
	return img


# ---------------------------------------------------------------- floors

static func _planks(wood: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, wood)
	for row in 8:
		var x := -r.randi_range(0, 20)
		while x < 32:
			var length := r.randi_range(12, 22)
			var c := wood * (0.84 + r.randf() * 0.3)
			c.a = 1.0
			for y in range(row * 4, row * 4 + 4):
				for xx in range(x, x + length):
					if xx >= 0 and xx < 32:
						var g := c
						if r.randf() < 0.25:
							g = c * 0.85
						g.a = 1.0
						img.set_pixel(xx, y, g)
			# a seam where planks meet, and nail heads
			for y in range(row * 4, row * 4 + 4):
				_px(img, x, y, wood * 0.45)
			_px(img, x + 1, row * 4 + 1, wood * 0.4)
			x += length
		for xx in 32:
			_px(img, xx, row * 4, wood * 0.5)
	for i in 4:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(2, 4), 0.2)
	_grain(img, r, 0.05)
	return img


static func _carpet(base: Color, gold: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, base)
	for y in 32:
		for x in 32:
			var lx := x % 16
			var ly := y % 16
			var d := absi(lx - 8) + absi(ly - 8)
			if d == 6 or d == 2:
				img.set_pixel(x, y, gold)
			elif d < 2:
				img.set_pixel(x, y, base * 0.6)
			elif lx == 0 or ly == 0:
				img.set_pixel(x, y, base * 0.7)
	_grain(img, r, 0.12)
	for i in 3:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(2, 4), 0.25)
	return img


static func _flagstone(stone: Color, r: RandomNumberGenerator) -> Image:
	var mortar := stone * 0.45
	mortar.a = 1.0
	var img := _new(32, 32, mortar)
	var y := 0
	while y < 32:
		var h := r.randi_range(6, 10)
		if y + h > 32 or 32 - (y + h) < 5:
			h = 32 - y
		var x := -r.randi_range(0, 6)
		while x < 32:
			var w := r.randi_range(7, 13)
			var c := stone * (0.85 + r.randf() * 0.3)
			c.a = 1.0
			for yy in range(y + 1, y + h):
				for xx in range(x + 1, x + w):
					_px(img, xx, yy, c)
			x += w
		y += h
	_grain(img, r, 0.1)
	for i in 3:
		var cx := r.randi_range(0, 31)
		var cy := r.randi_range(0, 31)
		for s in 6:
			_shade(img, cx, cy, 0.6)
			cx += r.randi_range(0, 1)
			cy += r.randi_range(-1, 1)
	for i in 3:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(2, 5), 0.25)
	return img


static func _checker(a: Color, b: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, a)
	for y in 32:
		for x in 32:
			var c := a if ((x / 8) + (y / 8)) % 2 == 0 else b
			img.set_pixel(x, y, c)
	_grain(img, r, 0.06)
	for i in 5:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(1, 4), 0.22)
	return img


static func _vinyl(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, base)
	for ty in 4:
		for tx in 4:
			var c := base * (0.9 + r.randf() * 0.14)
			if r.randf() < 0.18:
				c = base * 0.78
			c.a = 1.0
			_rect(img, tx * 8, ty * 8, 8, 8, c)
			for i in 4:
				_px(img, tx * 8 + r.randi_range(1, 6), ty * 8 + r.randi_range(1, 6), c * 0.8)
	for y in 32:
		for x in 32:
			if x % 8 == 0 or y % 8 == 0:
				_shade(img, x, y, 0.82)
	_grain(img, r, 0.03)
	for i in 3:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(1, 3), 0.18)
	return img


static func _small_tiles(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, base)
	for y in 32:
		for x in 32:
			if x % 4 == 0 or y % 4 == 0:
				img.set_pixel(x, y, base * 0.7)
	_grain(img, r, 0.04)
	for i in 5:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(1, 4), 0.2)
	return img


static func _rubber(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, Color(0.20, 0.21, 0.22))
	for y in 32:
		for x in 32:
			if (x % 4 == 2 and y % 4 == 2):
				img.set_pixel(x, y, Color(0.27, 0.28, 0.29))
			if x % 16 == 0 or y % 16 == 0:
				img.set_pixel(x, y, Color(0.12, 0.12, 0.13))
	_grain(img, r, 0.06)
	return img


static func _shag(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, base)
	_grain(img, r, 0.2)
	for i in 3:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(2, 5), 0.3)
	return img


## Leaves: a dark mass with lighter clumps, darker toward the foot.
static func _hedge(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 64, base)
	for i in 140:
		var c := base * (0.7 + r.randf() * 0.8)
		c.a = 1.0
		var x := r.randi_range(0, 31)
		var y := r.randi_range(0, 63)
		for dx in 2:
			for dy in 2:
				_px(img, x + dx, y + dy, c)
	_grain(img, r, 0.1)
	for y in 64:
		for x in 32:
			_shade(img, x, y, 1.0 - maxf(0.0, (y - 44) / 20.0) * 0.35)
	return img


static func _grass(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, base)
	for i in 220:
		var c := base * (0.7 + r.randf() * 0.7)
		c.a = 1.0
		_px(img, r.randi_range(0, 31), r.randi_range(0, 31), c)
	for i in 3:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(3, 6), 0.25)
	return img


static func _gravel(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, base * 0.7)
	for i in 260:
		var c := base * (0.75 + r.randf() * 0.5)
		c.a = 1.0
		_px(img, r.randi_range(0, 31), r.randi_range(0, 31), c)
	_grain(img, r, 0.08)
	return img


## Overcast night overhead: near black, a few stars through the cloud.
static func _night_sky(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, Color(0.03, 0.04, 0.07))
	_grain(img, r, 0.2)
	for i in 5:
		_px(img, r.randi_range(0, 31), r.randi_range(0, 31), Color(0.55, 0.58, 0.65))
	return img


static func _concrete(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, base)
	_grain(img, r, 0.12)
	for i in 4:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(2, 6), 0.22)
	for i in 2:
		var x := r.randi_range(0, 31)
		var y := r.randi_range(0, 31)
		for s in 12:
			_shade(img, x, y, 0.6)
			x += 1
			y += r.randi_range(-1, 1)
	return img


# ---------------------------------------------------------------- ceilings

static func _ceil_plaster(c: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, c)
	_grain(img, r, 0.06)
	for i in 3:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(3, 7), 0.22)
	# a beam across
	_rect(img, 0, 14, 32, 4, Color(0.22, 0.14, 0.09))
	_rect(img, 0, 14, 32, 1, Color(0.30, 0.20, 0.12))
	return img


static func _ceil_drop(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, Color(0.78, 0.78, 0.74))
	for y in 32:
		for x in 32:
			if x % 16 == 0 or y % 16 == 0:
				img.set_pixel(x, y, Color(0.50, 0.50, 0.48))
			elif r.randf() < 0.12:
				img.set_pixel(x, y, Color(0.62, 0.62, 0.58))
	_stain(img, r.randi_range(2, 14), r.randi_range(2, 14), 5, 0.35)
	return img


static func _ceil_stone(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, Color(0.14, 0.13, 0.12))
	for row in 4:
		var off := 6 if row % 2 else 0
		for col in 3:
			var c := Color(0.26, 0.24, 0.22) * (0.85 + r.randf() * 0.3)
			c.a = 1.0
			_rect(img, col * 12 + off + 1, row * 8 + 1, 11, 7, c)
	_grain(img, r, 0.1)
	for i in 3:
		_stain(img, r.randi_range(0, 31), r.randi_range(0, 31), r.randi_range(3, 6), 0.35)
	return img


# ---------------------------------------------------------------- prop materials (16 px per metre)

static func _wood(base: Color, r: RandomNumberGenerator, roughness := 0.1) -> Image:
	var img := _new(16, 16, base)
	for y in 16:
		var f := 0.9 + sin(y * 1.7 + r.randf()) * 0.08
		for x in 16:
			var c := base * f * (1.0 + (r.randf() * 2.0 - 1.0) * roughness)
			if r.randf() < 0.06:
				c = base * 0.7
			c.a = 1.0
			img.set_pixel(x, y, c)
	_stain(img, r.randi_range(2, 13), r.randi_range(2, 13), 1, 0.4)
	return img


static func _leather(base: Color, r: RandomNumberGenerator) -> Image:
	# tufted: a button every 0.25 m with folds running between them
	var img := _new(8, 8, base)
	for y in 8:
		for x in 8:
			var d := absi(x - 4) + absi(y - 4)
			var c := base * (1.15 - d * 0.06)
			if x == y or x == 7 - y:
				c = base * 0.82
			c.a = 1.0
			img.set_pixel(x, y, c)
	img.set_pixel(4, 4, base * 0.4)
	_px(img, 0, 0, base * 0.4)
	_grain(img, r, 0.05)
	return img


static func _velvet(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(8, 8, base)
	for x in 8:
		for y in 8:
			_shade(img, x, y, 0.85 + 0.3 * absf(sin(x * 0.8)))
	_grain(img, r, 0.08)
	return img


static func _linen(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, base)
	for y in 16:
		for x in 16:
			if (x + y) % 2 == 0:
				_shade(img, x, y, 0.94)
	for i in 3:
		var y := r.randi_range(0, 15)
		for x in 16:
			_shade(img, x, y, 0.88)
	_stain(img, r.randi_range(2, 13), r.randi_range(2, 13), 2, 0.12)
	return img


static func _blanket(base: Color, stripe: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, base)
	for x in 16:
		img.set_pixel(x, 3, stripe)
		img.set_pixel(x, 5, stripe)
	_grain(img, r, 0.12)
	return img


static func _ticking(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, Color(0.80, 0.78, 0.70))
	for y in 16:
		for x in 16:
			if x % 4 == 0:
				img.set_pixel(x, y, Color(0.30, 0.36, 0.50))
	_grain(img, r, 0.06)
	_stain(img, r.randi_range(3, 12), r.randi_range(3, 12), 3, 0.25)
	return img


static func _brushed(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, base)
	for y in 16:
		var f := 0.94 + r.randf() * 0.1
		for x in 16:
			_shade(img, x, y, f)
	_grain(img, r, 0.03)
	for i in 2:
		_stain(img, r.randi_range(0, 15), r.randi_range(0, 15), 2, 0.15)
	return img


static func _painted(base: Color, r: RandomNumberGenerator, wear := 0.06) -> Image:
	var img := _new(16, 16, base)
	_grain(img, r, wear)
	for i in 2:
		_px(img, r.randi_range(0, 15), r.randi_range(0, 15), base * 0.6)
	return img


static func _iron(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, Color(0.17, 0.16, 0.16))
	_grain(img, r, 0.15)
	for i in 4:
		var cx := r.randi_range(0, 15)
		var cy := r.randi_range(0, 15)
		_px(img, cx, cy, Color(0.36, 0.20, 0.10))
		_px(img, cx + 1, cy, Color(0.30, 0.16, 0.08))
	return img


static func _stone_prop(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, base)
	_grain(img, r, 0.12)
	for i in 3:
		_px(img, r.randi_range(0, 15), r.randi_range(0, 15), base * 0.6)
	_stain(img, r.randi_range(0, 15), r.randi_range(0, 15), 3, 0.15)
	return img


static func _marble(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, Color(0.64, 0.62, 0.58))
	_grain(img, r, 0.05)
	for v in 2:
		var x := r.randi_range(0, 15)
		for y in 16:
			_px(img, x, y, Color(0.44, 0.43, 0.42))
			x += r.randi_range(-1, 1)
	return img


static func _gold(r: RandomNumberGenerator, base := Color(0.80, 0.62, 0.24)) -> Image:
	var img := _new(8, 8, base)
	for y in 8:
		for x in 8:
			if (x + y) % 8 < 2:
				img.set_pixel(x, y, base * 1.25)
			elif (x + y) % 8 > 5:
				img.set_pixel(x, y, base * 0.75)
	return img


static func _bone(r: RandomNumberGenerator) -> Image:
	var img := _new(8, 8, Color(0.78, 0.74, 0.62))
	_grain(img, r, 0.1)
	return img


static func _cardboard(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, Color(0.52, 0.40, 0.25))
	_grain(img, r, 0.06)
	return img


static func _paper(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, Color(0.86, 0.83, 0.74))
	_scribble(img, r, 1, 2, 14, 6, 2, Color(0.40, 0.38, 0.36))
	return img


static func _wax(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(8, 8, base)
	for i in 3:
		var x := r.randi_range(0, 7)
		for y in r.randi_range(2, 6):
			img.set_pixel(x, y, base * 1.1)
	return img


static func _glass_bottle(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(8, 8, base)
	for y in 8:
		img.set_pixel(2, y, base * 1.5)
	for y in range(3, 6):
		for x in 8:
			img.set_pixel(x, y, Color(0.86, 0.84, 0.74) if x != 2 else Color(0.92, 0.90, 0.80))
	return img


# ---------------------------------------------------------------- textures that fit one face

static func _books(r: RandomNumberGenerator, palette: Array, tall := false) -> Image:
	# one shelf of spines, 1 m wide by about 0.35 m
	var img := _new(32, 12, Color(0.05, 0.04, 0.03))
	var x := 0
	while x < 32:
		var w := r.randi_range(1, 3)
		var top := r.randi_range(0, 1 if tall else 4)
		var c: Color = palette[r.randi_range(0, palette.size() - 1)] * (0.85 + r.randf() * 0.3)
		c.a = 1.0
		if r.randf() < 0.06:
			x += 2   # a gap where one has been taken
			continue
		for y in range(top, 12):
			for xx in range(x, mini(x + w, 32)):
				img.set_pixel(xx, y, c if xx > x or w == 1 else c * 0.7)
		if w >= 2 and r.randf() < 0.7:
			for xx in range(x, mini(x + w, 32)):
				img.set_pixel(xx, top + 2, Color(0.72, 0.58, 0.24))
				img.set_pixel(xx, 9, Color(0.72, 0.58, 0.24))
		x += w
	return img


static func _tapes(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 12, Color(0.04, 0.04, 0.04))
	var x := 0
	while x < 32:
		for y in range(2, 12):
			img.set_pixel(x, y, Color(0.12, 0.12, 0.13))
			img.set_pixel(x + 1, y, Color(0.10, 0.10, 0.11))
		for y in range(5, 9):
			img.set_pixel(x, y, Color(0.86, 0.84, 0.76))
		if r.randf() < 0.3:
			img.set_pixel(x, 6, Color(0.70, 0.10, 0.08))
		x += 2
	return img


static func _paper_stack(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 12, Color(0.05, 0.04, 0.03))
	var y := 11
	while y > 1:
		var h := r.randi_range(1, 3)
		var c := Color(0.82, 0.78, 0.66) * (0.8 + r.randf() * 0.25)
		c.a = 1.0
		var inset := r.randi_range(0, 2)
		for yy in range(y - h + 1, y + 1):
			for x in range(inset, 32 - r.randi_range(0, 2)):
				img.set_pixel(x, yy, c)
		for x in range(inset, 30):
			img.set_pixel(x, y, c * 0.7)
		y -= h
	return img


static func _file_drawers(r: RandomNumberGenerator) -> Image:
	# a filing cabinet front, four drawers
	var base := Color(0.40, 0.44, 0.40)
	var img := _new(16, 40, base * 0.6)
	for d in 4:
		var y0 := d * 10
		_rect(img, 1, y0 + 1, 14, 8, base)
		_rect(img, 1, y0 + 1, 14, 1, base * 1.2)
		_rect(img, 5, y0 + 3, 6, 2, Color(0.82, 0.80, 0.72))   # label card
		_rect(img, 6, y0 + 6, 4, 1, Color(0.70, 0.70, 0.66))   # handle
		_rect(img, 6, y0 + 7, 4, 1, Color(0.25, 0.25, 0.24))
	_grain(img, r, 0.05)
	return img


static func _locker(base: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(12, 38, base)
	_rect(img, 0, 0, 12, 1, base * 0.6)
	_rect(img, 0, 0, 1, 38, base * 0.6)
	for i in 4:
		_rect(img, 3, 3 + i * 2, 6, 1, base * 0.4)
	_rect(img, 4, 12, 4, 3, Color(0.80, 0.78, 0.70))
	_text(img, str(r.randi_range(1, 9)), 5, 12, Color(0.1, 0.1, 0.1))
	_rect(img, 9, 18, 1, 4, Color(0.70, 0.70, 0.66))
	for i in 3:
		_stain(img, r.randi_range(0, 11), r.randi_range(16, 36), r.randi_range(1, 2), 0.3)
	_grain(img, r, 0.06)
	return img


static func _morgue_door(r: RandomNumberGenerator) -> Image:
	var base := Color(0.70, 0.72, 0.73)
	var img := _new(20, 10, base * 0.5)
	_rect(img, 1, 1, 18, 8, base)
	_rect(img, 1, 1, 18, 1, base * 1.15)
	_rect(img, 6, 4, 8, 1, Color(0.85, 0.86, 0.86))
	_rect(img, 6, 5, 8, 1, Color(0.30, 0.30, 0.30))
	_rect(img, 15, 2, 3, 2, Color(0.88, 0.86, 0.78))
	_grain(img, r, 0.04)
	return img


static func _crate(r: RandomNumberGenerator) -> Image:
	var wood := Color(0.50, 0.38, 0.22)
	var img := _new(16, 16, wood)
	for y in 16:
		for x in 16:
			if y % 4 == 0:
				img.set_pixel(x, y, wood * 0.55)
	_rect(img, 0, 0, 16, 2, wood * 1.15)
	_rect(img, 0, 14, 16, 2, wood * 1.15)
	_rect(img, 0, 0, 2, 16, wood * 1.15)
	_rect(img, 14, 0, 2, 16, wood * 1.15)
	for i in 12:
		_px(img, 2 + i, 2 + i, wood * 1.25)
		_px(img, 3 + i, 2 + i, wood * 1.25)
	_text(img, "P", 9, 9, Color(0.12, 0.30, 0.16))
	_grain(img, r, 0.07)
	return img


static func _crate_tonic(r: RandomNumberGenerator) -> Image:
	var c := Color(0.55, 0.42, 0.26)
	var img := _new(16, 16, c)
	_rect(img, 7, 0, 2, 16, Color(0.70, 0.62, 0.44))  # tape
	for y in 5:
		for x in 5:
			if Vector2(x - 2, y - 2).length() <= 2.2:
				_px(img, 2 + x, 3 + y, Color(0.20, 0.45, 0.26))
	_text(img, "TONIC", -1, 10, Color(0.15, 0.10, 0.06))
	_grain(img, r, 0.06)
	return img


static func _portrait_founder(r: RandomNumberGenerator) -> Image:
	# Father Ashgrove, as the faithful are meant to see him
	var img := _new(26, 34, Color(0.14, 0.10, 0.07))
	for y in 34:
		for x in 26:
			var d := Vector2((x - 13) / 13.0, (y - 14) / 17.0).length()
			_shade(img, x, y, 1.2 - d * 0.6)
	# coat and shoulders
	for y in range(22, 34):
		var half := 6 + (y - 22)
		for x in range(13 - half, 13 + half):
			_px(img, x, y, Color(0.06, 0.06, 0.07))
	_rect(img, 11, 22, 4, 2, Color(0.90, 0.88, 0.82))   # collar
	# face
	for y in range(8, 22):
		for x in range(8, 18):
			if Vector2((x - 12.5) / 4.6, (y - 15) / 7.0).length() < 1.0:
				var c := Color(0.78, 0.66, 0.54) * (1.05 - (x - 8) * 0.03)
				c.a = 1.0
				img.set_pixel(x, y, c)
	_rect(img, 8, 7, 10, 3, Color(0.70, 0.70, 0.68))   # white hair
	_rect(img, 10, 14, 2, 1, Color(0.10, 0.08, 0.06))
	_rect(img, 14, 14, 2, 1, Color(0.10, 0.08, 0.06))
	_rect(img, 11, 19, 4, 1, Color(0.40, 0.24, 0.20))
	_px(img, 13, 16, Color(0.60, 0.48, 0.38))
	_rect(img, 10, 13, 2, 1, Color(0.50, 0.40, 0.32))
	_rect(img, 14, 13, 2, 1, Color(0.50, 0.40, 0.32))
	_grain(img, r, 0.05)
	return img


static func _painting(r: RandomNumberGenerator, bg: Color, skin: Color) -> Image:
	# a member's portrait: a pale face in the dark, eyes a little too dark
	var img := _new(12, 16, bg)
	_grain(img, r, 0.1)
	for y in range(10, 16):
		for x in range(2, 10):
			img.set_pixel(x, y, bg * 0.5)
	for y in range(3, 10):
		for x in range(3, 9):
			if Vector2((x - 5.5) / 2.6, (y - 6.5) / 3.4).length() < 1.0:
				img.set_pixel(x, y, skin)
	img.set_pixel(4, 6, Color(0.05, 0.04, 0.04))
	img.set_pixel(7, 6, Color(0.05, 0.04, 0.04))
	_rect(img, 0, 0, 12, 1, Color(0.62, 0.48, 0.20))
	_rect(img, 0, 15, 12, 1, Color(0.62, 0.48, 0.20))
	_rect(img, 0, 0, 1, 16, Color(0.62, 0.48, 0.20))
	_rect(img, 11, 0, 1, 16, Color(0.62, 0.48, 0.20))
	return img


static func _landscape(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 12, Color(0.36, 0.38, 0.40))
	for y in range(6, 12):
		for x in 16:
			img.set_pixel(x, y, Color(0.18, 0.22, 0.14) * (0.8 + r.randf() * 0.3))
	for x in range(9, 13):
		for y in range(3, 7):
			img.set_pixel(x, y, Color(0.30, 0.24, 0.18))
	img.set_pixel(10, 2, Color(0.30, 0.24, 0.18))  # the compound on its hill
	_rect(img, 0, 0, 16, 1, Color(0.62, 0.48, 0.20))
	_rect(img, 0, 11, 16, 1, Color(0.62, 0.48, 0.20))
	_rect(img, 0, 0, 1, 12, Color(0.62, 0.48, 0.20))
	_rect(img, 15, 0, 1, 12, Color(0.62, 0.48, 0.20))
	return img


static func _plaque(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 6, Color(0.72, 0.56, 0.22))
	_rect(img, 0, 0, 16, 1, Color(0.90, 0.74, 0.34))
	_rect(img, 0, 5, 16, 1, Color(0.46, 0.34, 0.12))
	_scribble(img, r, 2, 2, 12, 2, 2, Color(0.34, 0.24, 0.08))
	return img


static func _crt(r: RandomNumberGenerator, rec: bool) -> Image:
	var img := _new(16, 12, Color(0.10, 0.20, 0.14))
	for y in 12:
		for x in 16:
			var c := Color(0.12, 0.26, 0.18) * (0.6 + r.randf() * 0.7)
			if y % 2 == 0:
				c *= 0.7
			c.a = 1.0
			img.set_pixel(x, y, c)
	# a rough shape of a room on the tape
	for x in range(2, 14):
		img.set_pixel(x, 8, Color(0.30, 0.60, 0.40))
	for y in range(3, 8):
		img.set_pixel(4, y, Color(0.26, 0.52, 0.36))
		img.set_pixel(11, y, Color(0.26, 0.52, 0.36))
	if rec:
		img.set_pixel(1, 1, Color(0.9, 0.15, 0.1))
		_text(img, "REC", 3, 1, Color(0.70, 0.90, 0.75))
	for x in 16:
		img.set_pixel(x, 0, Color(0.02, 0.04, 0.03))
		img.set_pixel(x, 11, Color(0.02, 0.04, 0.03))
	return img


static func _console(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 8, Color(0.16, 0.17, 0.18))
	for y in range(1, 8, 2):
		for x in range(1, 16, 2):
			var choices := [Color(0.30, 0.30, 0.30), Color(0.60, 0.15, 0.10), Color(0.20, 0.50, 0.25), Color(0.70, 0.60, 0.20)]
			img.set_pixel(x, y, choices[r.randi_range(0, 3)])
	return img


static func _keys(r: RandomNumberGenerator, base := Color(0.12, 0.12, 0.13)) -> Image:
	var img := _new(12, 6, base)
	for y in range(0, 6, 2):
		for x in range(y / 2, 12, 2):
			img.set_pixel(x, y, Color(0.80, 0.78, 0.70))
	return img


static func _grille(r: RandomNumberGenerator) -> Image:
	var img := _new(8, 8, Color(0.14, 0.13, 0.12))
	for y in 8:
		for x in 8:
			if x % 2 == 0 and y % 2 == 0:
				img.set_pixel(x, y, Color(0.04, 0.04, 0.04))
	_rect(img, 0, 0, 8, 1, Color(0.30, 0.28, 0.24))
	return img


## A panelled door, 1.3 x 2.5 m: two raised panels, worn round the handle.
static func _door_wood(wood: Color, r: RandomNumberGenerator) -> Image:
	var img := _new(26, 50, wood)
	for y in 50:
		for x in 26:
			_shade(img, x, y, 0.92 + sin(x * 1.3) * 0.05)
	for p in [[4, 4, 18, 18], [4, 26, 18, 20]]:
		var x0: int = p[0]
		var y0: int = p[1]
		var w: int = p[2]
		var h: int = p[3]
		_rect(img, x0, y0, w, 1, wood * 1.3)
		_rect(img, x0, y0, 1, h, wood * 1.25)
		_rect(img, x0, y0 + h - 1, w, 1, wood * 0.55)
		_rect(img, x0 + w - 1, y0, 1, h, wood * 0.6)
		_rect(img, x0 + 2, y0 + 2, w - 4, h - 4, wood * 1.05)
	_stain(img, 21, 26, 3, 0.3)
	_grain(img, r, 0.06)
	return img


static func _door_steel(r: RandomNumberGenerator) -> Image:
	var base := Color(0.66, 0.69, 0.70)
	var img := _new(26, 50, base)
	_grain(img, r, 0.04)
	# wired glass
	_rect(img, 9, 6, 8, 12, Color(0.12, 0.18, 0.22))
	for y in range(6, 18):
		for x in range(9, 17):
			if (x + y) % 3 == 0:
				img.set_pixel(x, y, Color(0.30, 0.36, 0.38))
	_rect(img, 8, 5, 10, 1, base * 0.6)
	_rect(img, 8, 18, 10, 1, base * 1.2)
	# push plate and kick plate
	_rect(img, 18, 24, 3, 6, base * 1.15)
	_rect(img, 0, 42, 26, 8, base * 0.8)
	for x in 26:
		img.set_pixel(x, 42, base * 0.55)
	for i in 3:
		_stain(img, r.randi_range(2, 24), r.randi_range(30, 48), 2, 0.2)
	return img


static func _door_lift(r: RandomNumberGenerator) -> Image:
	var img := _new(26, 50, Color(0.36, 0.38, 0.40))
	for y in 50:
		for x in 26:
			if y % 5 == 0:
				img.set_pixel(x, y, Color(0.18, 0.19, 0.20))
			elif y % 5 == 1:
				img.set_pixel(x, y, Color(0.50, 0.52, 0.54))
	for y in range(44, 50):
		for x in 26:
			img.set_pixel(x, y, Color(0.80, 0.66, 0.10) if (x + y) % 6 < 3 else Color(0.08, 0.08, 0.08))
	_grain(img, r, 0.06)
	_drips(img, r, 4, 30, 0.3)
	return img


static func _door_crypt(r: RandomNumberGenerator) -> Image:
	var wood := Color(0.24, 0.16, 0.09)
	var img := _new(26, 50, wood)
	for y in 50:
		for x in 26:
			var c := wood * (0.9 + r.randf() * 0.15)
			if x % 5 == 0:
				c = wood * 0.45
			c.a = 1.0
			img.set_pixel(x, y, c)
	for y0: int in [8, 38]:
		_rect(img, 0, y0, 26, 3, Color(0.14, 0.13, 0.13))
		for x in range(2, 26, 5):
			img.set_pixel(x, y0 + 1, Color(0.34, 0.30, 0.26))
	return img


## An outside door (v0.9.41, Jaime: "the doors still look like inside doors"): grey, rain-worn
## boards up and down, two ledges and a brace across the back of them, iron strap hinges and a
## latch. No panels, no paint: the yard and garden doors of a place nobody keeps up.
static func _door_yard(r: RandomNumberGenerator) -> Image:
	var wood := Color(0.36, 0.31, 0.25)
	var img := _new(26, 50, wood)
	for y in 50:
		for x in 26:
			var board := int(x / 5)
			var c := wood * (0.86 + float((board * 37) % 5) * 0.04 + r.randf() * 0.1)
			if x % 5 == 0:
				c = wood * 0.42   # the gap between two boards
			c.a = 1.0
			img.set_pixel(x, y, c)
	# Ledges top and bottom, and the brace climbing from the hinge side
	var ledge := wood * 1.12
	for y0: int in [7, 39]:
		_rect(img, 1, y0, 24, 4, ledge)
		_rect(img, 1, y0 + 4, 24, 1, wood * 0.5)
	for i in 28:
		var x := 2 + int(i * 21 / 28.0)
		var y := 38 - i
		_rect(img, x, y, 3, 1, ledge)
		_px(img, x, y + 1, wood * 0.55)
	# Strap hinges, black iron, nailed across the ledges from the left edge
	var iron := Color(0.10, 0.10, 0.10)
	for y0: int in [8, 40]:
		_rect(img, 0, y0, 15, 2, iron)
		_rect(img, 14, y0, 2, 2, iron * 1.6)
		for x in [3, 7, 11]:
			_px(img, x, y0, Color(0.30, 0.28, 0.25))
	# The latch: a thumb plate and a bar
	_rect(img, 21, 23, 2, 5, iron)
	_rect(img, 17, 24, 5, 1, iron * 1.8)
	# Weather: damp up from the ground, streaks from the top, moss in the gaps low down
	for x in 26:
		for y in range(40, 50):
			_shade(img, x, y, 0.75 + (50 - y) * 0.02)
	_drips(img, r, 5, 14, 0.18)
	for i in 7:
		var x := r.randi_range(0, 5) * 5
		_px(img, x, r.randi_range(41, 49), Color(0.22, 0.30, 0.14))
	_grain(img, r, 0.06)
	return img


static func _door_sealed(r: RandomNumberGenerator) -> Image:
	var img := _door_steel(r)
	# boarded over with a warning stripe
	for y in range(20, 30):
		for x in 26:
			img.set_pixel(x, y, Color(0.80, 0.66, 0.10) if (x + y) % 6 < 3 else Color(0.08, 0.08, 0.08))
	return img


## Is this pixel of the Fellowship's mark painted? `at` is measured from the middle of a 32x32
## picture. A seedling: a stem, a leaf each side, the ground under it; `ring` adds the ring round it.
## Drawn fat (a stem four pixels wide, two whole leaves) because thin strokes fall apart at
## 320x240: the first one was a stem with six hair-thin barbs and nobody could say what it was.
static func _sigil_mark(at: Vector2, ring: bool) -> bool:
	var d := at.length()
	var on := ring and d > 12.5 and d < 15.0
	on = on or (absf(at.x) < 2.0 and at.y > -1.0 and at.y < 9.0)      # the stem
	on = on or (absf(at.x) < 7.5 - maxf(0.0, at.y - 9.0) * 1.2 and at.y >= 8.0 and at.y < 11.0 and d < 12.5)   # the ground
	for side: float in [-1.0, 1.0]:                                   # a leaf each side
		var p := at - Vector2(side * 6.2, -4.2)
		var along := p.dot(Vector2(side * 0.80, -0.60))
		var across := p.dot(Vector2(side * 0.60, 0.80))
		on = on or (along * along / 44.0 + across * across / 10.5 < 1.0)
	return on


## The mark daubed in red straight onto a wall or a floor.
static func _sigil(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, Color(0, 0, 0, 0))
	var red := Color(0.55, 0.06, 0.05)
	for y in 32:
		for x in 32:
			if _sigil_mark(Vector2(x - 15.5, y - 15.5), true):
				img.set_pixel(x, y, red * (0.9 + r.randf() * 0.2))
	# where the paint ran
	for x: int in [9, 15, 22]:
		for y in range(28, 31):
			img.set_pixel(x, y, red * 0.8)
	return img


## The mark as the Fellowship hangs it: a pale painted roundel with the seedling in dark red, so
## it reads against any wallpaper. The iron hoop round it is a mesh (props.gd sigil).
static func _sigil_plate(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, Color(0, 0, 0, 0))
	var bone := Color(0.80, 0.74, 0.60)
	var red := Color(0.50, 0.05, 0.04)
	for y in 32:
		for x in 32:
			var at := Vector2(x - 15.5, y - 15.5)
			var d := at.length()
			if d > 15.6:
				continue
			var c := bone * (0.92 + r.randf() * 0.1)
			if d > 12.8:
				c = bone * 0.72
			if _sigil_mark(at, false):
				c = red * (0.9 + r.randf() * 0.2)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


static func _altar_cloth(r: RandomNumberGenerator) -> Image:
	var img := _new(48, 16, Color(0.86, 0.84, 0.78))
	_rect(img, 0, 12, 48, 4, Color(0.50, 0.06, 0.07))
	for x in range(0, 48, 2):
		img.set_pixel(x, 11, Color(0.72, 0.56, 0.22))
	for y in range(2, 10):
		img.set_pixel(23, y, Color(0.72, 0.56, 0.22))
		img.set_pixel(24, y, Color(0.72, 0.56, 0.22))
	_rect(img, 20, 4, 8, 1, Color(0.72, 0.56, 0.22))
	_grain(img, r, 0.04)
	_stain(img, 34, 6, 2, 0.25)
	return img


static func _newspaper(r: RandomNumberGenerator) -> Image:
	var img := _new(18, 24, Color(0.82, 0.80, 0.72))
	_text(img, "COURIER", 1, 1, Color(0.1, 0.1, 0.1))
	_rect(img, 1, 7, 16, 1, Color(0.2, 0.2, 0.2))
	_rect(img, 1, 9, 16, 3, Color(0.25, 0.25, 0.25))
	for col in 3:
		_scribble(img, r, 1 + col * 6, 14, 5, 5, 2, Color(0.45, 0.44, 0.42))
	return img


static func _note(r: RandomNumberGenerator) -> Image:
	var img := _new(12, 16, Color(0.88, 0.85, 0.74))
	_scribble(img, r, 1, 2, 10, 6, 2, Color(0.22, 0.22, 0.40))
	_rect(img, 0, 0, 12, 1, Color(0.70, 0.40, 0.36))
	return img


static func _skulls(r: RandomNumberGenerator) -> Image:
	var img := _new(18, 10, Color(0.04, 0.03, 0.03))
	for row in 2:
		for i in 3:
			var cx := 3 + i * 6 + (row * 3) - 1
			var cy := 3 + row * 5
			for y in range(cy - 2, cy + 2):
				for x in range(cx - 2, cx + 2):
					if Vector2(x - cx + 0.5, y - cy + 0.5).length() < 2.3:
						_px(img, x, y, Color(0.72, 0.66, 0.54) * (0.85 + r.randf() * 0.2))
			_px(img, cx - 1, cy - 1, Color(0.06, 0.05, 0.04))
			_px(img, cx + 1, cy - 1, Color(0.06, 0.05, 0.04))
			_px(img, cx, cy + 1, Color(0.30, 0.26, 0.20))
	return img


static func _cornerstone(r: RandomNumberGenerator) -> Image:
	var img := _new(24, 20, Color(0.50, 0.48, 0.43))
	_grain(img, r, 0.1)
	_rect(img, 1, 1, 22, 1, Color(0.32, 0.30, 0.27))
	_rect(img, 1, 18, 22, 1, Color(0.62, 0.60, 0.55))
	_text(img, "FOUNDED", 12 - _text_width("FOUNDED") / 2, 4, Color(0.22, 0.20, 0.18))
	_text(img, "1931", 12 - _text_width("1931") / 2, 11, Color(0.22, 0.20, 0.18))
	return img


static func _drain(r: RandomNumberGenerator) -> Image:
	var img := _new(8, 8, Color(0, 0, 0, 0))
	for y in 8:
		for x in 8:
			if Vector2(x - 3.5, y - 3.5).length() < 3.8:
				img.set_pixel(x, y, Color(0.30, 0.31, 0.32) if x % 2 == 0 else Color(0.03, 0.03, 0.03))
	return img


static func _poster(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 24, Color(0.88, 0.88, 0.84))
	for y in 9:
		for x in 9:
			if Vector2(x - 4, y - 4).length() < 4.2:
				_px(img, 4 + x, 2 + y, Color(0.20, 0.50, 0.30))
	for y in range(4, 10):
		img.set_pixel(8, y, Color(0.92, 0.92, 0.88))
	_text(img, "LIVE", 1, 13, Color(0.20, 0.50, 0.30))
	_text(img, "ON", 5, 19, Color(0.20, 0.50, 0.30))
	_stain(img, 13, 3, 2, 0.2)
	return img


static func _sign(s: String, bg: Color, fg: Color, r: RandomNumberGenerator) -> Image:
	var w := _text_width(s) + 4
	var img := _new(w, 9, bg)
	_text(img, s, 2, 2, fg)
	_grain(img, r, 0.04)
	return img


static func _chart(r: RandomNumberGenerator) -> Image:
	var img := _new(10, 14, Color(0.30, 0.22, 0.14))
	_rect(img, 1, 2, 8, 11, Color(0.88, 0.86, 0.80))
	_rect(img, 3, 0, 4, 2, Color(0.70, 0.70, 0.68))
	_scribble(img, r, 2, 4, 6, 4, 2, Color(0.30, 0.30, 0.40))
	return img


static func _label_tonic(r: RandomNumberGenerator) -> Image:
	var img := _new(8, 8, Color(0.86, 0.84, 0.74))
	img.set_pixel(3, 3, Color(0.20, 0.45, 0.26))
	img.set_pixel(4, 3, Color(0.20, 0.45, 0.26))
	return img


static func _flame(r: RandomNumberGenerator) -> Image:
	var img := _new(4, 8, Color(0, 0, 0, 0))
	for y in 8:
		var w: int = [0, 1, 1, 2, 2, 2, 1, 1][y]
		for x in 4:
			if absf(x - 1.5) < w:
				img.set_pixel(x, y, Color(1.0, 0.85, 0.45) if y > 4 else Color(1.0, 0.55, 0.20))
	return img


static func _lampshade(r: RandomNumberGenerator) -> Image:
	var img := _new(8, 8, Color(0.86, 0.70, 0.46))
	for x in 8:
		img.set_pixel(x, 0, Color(0.60, 0.42, 0.20))
		img.set_pixel(x, 7, Color(0.60, 0.42, 0.20))
	return img


static func _fluoro(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 4, Color(0.55, 0.56, 0.56))
	for x in range(1, 15):
		img.set_pixel(x, 1, Color(0.96, 1.0, 1.0))
		img.set_pixel(x, 2, Color(0.90, 0.96, 0.98))
	return img


static func _rug(r: RandomNumberGenerator) -> Image:
	# A worn Persian-style rug: dark red field, a gold-and-navy border, a medallion in the middle
	var w := 32
	var h := 24
	var field := Color(0.36, 0.07, 0.07)
	var gold := Color(0.62, 0.46, 0.18)
	var navy := Color(0.10, 0.10, 0.22)
	var img := _new(w, h, field)
	for y in h:
		for x in w:
			var e := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			if e == 0:
				img.set_pixel(x, y, gold * 0.8)
			elif e == 1 or e == 4:
				img.set_pixel(x, y, gold)
			elif e == 2 or e == 3:
				img.set_pixel(x, y, navy if (x + y) % 4 < 2 else navy * 1.6)
			else:
				# the medallion: nested diamonds, and small motifs dotted over the field
				var d := absi(x - w / 2) * 2 / 3 + absi(y - h / 2)
				if d <= 2:
					img.set_pixel(x, y, gold)
				elif d <= 4:
					img.set_pixel(x, y, navy)
				elif d == 5:
					img.set_pixel(x, y, gold * 0.9)
				elif (x % 6 == 0 and y % 6 == 3) or (x % 6 == 3 and y % 6 == 0):
					img.set_pixel(x, y, gold * 0.7)
	_grain(img, r, 0.08)
	# worn patches where people walk
	for i in 3:
		_stain(img, r.randi_range(6, w - 7), r.randi_range(6, h - 7), r.randi_range(2, 4), -0.15)
	return img


## A hall runner that repeats along its length: border at both edges, a diamond every tile.
static func _runner(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, Color(0.36, 0.07, 0.07))
	var gold := Color(0.62, 0.46, 0.18)
	for y in 16:
		for x in 16:
			var e := mini(x, 15 - x)
			if e == 0 or e == 3:
				img.set_pixel(x, y, gold)
			elif e == 1 or e == 2:
				img.set_pixel(x, y, Color(0.10, 0.10, 0.22) if y % 4 < 2 else Color(0.16, 0.16, 0.34))
			elif absi(x - 8) + absi(y - 8) == 3:
				img.set_pixel(x, y, gold * 0.9)
			elif absi(x - 8) + absi(y - 8) < 2:
				img.set_pixel(x, y, Color(0.10, 0.10, 0.22))
	_grain(img, r, 0.08)
	return img


static func _clock(r: RandomNumberGenerator) -> Image:
	var img := _new(10, 10, Color(0, 0, 0, 0))
	for y in 10:
		for x in 10:
			var d := Vector2(x - 4.5, y - 4.5).length()
			if d < 4.9:
				img.set_pixel(x, y, Color(0.20, 0.16, 0.10) if d > 4.0 else Color(0.84, 0.80, 0.70))
	# stopped at a quarter to three
	for i in 3:
		img.set_pixel(4, 4 - i, Color(0.1, 0.1, 0.1))
	for i in 3:
		img.set_pixel(5 + i, 5, Color(0.1, 0.1, 0.1))
	return img


# ================================================================ beyond the walls

## The night sky seen side-on, 28 m wide and 18 m tall at 8 texels a metre: lighter at the
## horizon so roofs and trees stand dark against it, banded cloud, a few small stars high up.
static func _sky_night(r: RandomNumberGenerator) -> Image:
	var img := _new(224, 144, Color.BLACK)
	var noise := FastNoiseLite.new()
	noise.seed = 1911
	noise.frequency = 0.035
	for y in 144:
		var t := float(y) / 143.0   # 0 at the top
		var base := Color(0.03, 0.04, 0.08).lerp(Color(0.13, 0.17, 0.27), pow(t, 1.6))
		for x in 224:
			var cloud := noise.get_noise_2d(x * 0.45, y * 2.2)
			var c := base
			if cloud > 0.12:
				c = base.lerp(Color(0.20, 0.23, 0.31), minf(0.55, (cloud - 0.12) * 1.6))
			if (x + y) % 2 == 0:
				c = c * 1.06   # dither the bands
			img.set_pixel(x, y, c)
	for i in 26:
		var x := r.randi_range(0, 223)
		var y := r.randi_range(0, 80)
		if noise.get_noise_2d(x * 0.45, y * 2.2) < 0.05:
			img.set_pixel(x, y, Color(0.50, 0.54, 0.62) if i % 3 == 0 else Color(0.32, 0.35, 0.44))
	return img


## Open water at night, seen from a pier or a bridge (v0.9.43): near black, a green-grey cast,
## long low ripples across it and a few points of light off them.
static func _water_night(r: RandomNumberGenerator) -> Image:
	var img := _new(64, 64, Color(0.03, 0.05, 0.06))
	var noise := FastNoiseLite.new()
	noise.seed = 4471
	noise.frequency = 0.09
	for y in 64:
		for x in 64:
			var w := noise.get_noise_2d(x * 0.5, y * 2.4)
			var c := Color(0.03, 0.05, 0.06).lerp(Color(0.09, 0.13, 0.14), clampf(w * 1.4 + 0.35, 0.0, 1.0))
			img.set_pixel(x, y, c)
	for i in 14:
		var x := r.randi_range(0, 60)
		var y := r.randi_range(0, 63)
		for k in r.randi_range(2, 4):
			_px(img, x + k, y, Color(0.30, 0.34, 0.36))
	return img


## Ground beyond a fence at night: dark grass and earth, a little stony.
static func _ground_night(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, Color(0.05, 0.07, 0.04))
	for y in 32:
		for x in 32:
			var c := Color(0.05, 0.07, 0.04) * (0.8 + r.randf() * 0.45)
			if r.randf() < 0.08:
				c = Color(0.09, 0.09, 0.08)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


static func _sky_top(r: RandomNumberGenerator) -> Image:
	var img := _new(64, 64, Color(0.03, 0.04, 0.08))
	for i in 9:
		img.set_pixel(r.randi_range(0, 63), r.randi_range(0, 63), Color(0.36, 0.40, 0.48))
	return img


## The house's brick at night, 4 m square: courses you can just make out, a stone band.
static func _facade_night(r: RandomNumberGenerator) -> Image:
	var img := _new(64, 64, Color(0.115, 0.085, 0.08))
	for y in 64:
		for x in 64:
			var row := y / 4
			var mortar := y % 4 == 3 or (x + (row % 2) * 4) % 8 == 7
			if mortar:
				img.set_pixel(x, y, Color(0.075, 0.065, 0.065))
			elif r.randf() < 0.22:
				img.set_pixel(x, y, Color(0.14, 0.095, 0.085))
	_rect(img, 0, 0, 64, 3, Color(0.15, 0.14, 0.14))
	return img


static func _roof_night(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, Color(0.06, 0.07, 0.09))
	for y in 16:
		for x in 16:
			if y % 4 == 3:
				img.set_pixel(x, y, Color(0.035, 0.04, 0.055))
			elif (x + (y / 4) * 3) % 6 == 5:
				img.set_pixel(x, y, Color(0.045, 0.05, 0.07))
	return img


## A sash window in the dark, 1 m by 1.5 m: unlit glass with a cold glint, or a room with a
## lamp on behind half-drawn curtains.
static func _window_night(lit: bool, r: RandomNumberGenerator) -> Image:
	var img := _new(16, 24, Color(0.20, 0.19, 0.18))
	for y in range(2, 22):
		for x in range(2, 14):
			var c := Color(0.03, 0.04, 0.07)
			if lit:
				c = Color(0.80, 0.58, 0.26)
				if x < 5 or x > 10:
					c = Color(0.46, 0.27, 0.12)   # the curtains
				elif y > 15:
					c = Color(0.66, 0.44, 0.18)
			elif absi((x - 2) - (y - 4)) <= 1 and y < 12:
				c = Color(0.13, 0.17, 0.26)       # the moon on the glass
			img.set_pixel(x, y, c)
	var bar := Color(0.20, 0.19, 0.18) if not lit else Color(0.12, 0.09, 0.07)
	_rect(img, 2, 11, 12, 1, bar)
	_rect(img, 7, 2, 2, 20, bar)
	_rect(img, 1, 22, 14, 2, Color(0.26, 0.25, 0.24))   # the sill
	return img


## A tree against the sky: a dark crown with a little moonlight down one side, bare at the
## edges. `tall` is a cypress, the kind that lines a drive.
static func _tree_night(tall: bool, r: RandomNumberGenerator) -> Image:
	var w := 16 if tall else 40
	var img := _new(w, 48, Color(0, 0, 0, 0))
	var dark := Color(0.03, 0.05, 0.045)
	var rim := Color(0.07, 0.10, 0.10)
	if tall:
		for y in range(0, 44):
			var half := 1.0 + 5.5 * sin(PI * pow(float(y) / 44.0, 0.7)) + r.randf() * 1.2
			for x in w:
				if absf(x - 7.5) < half:
					img.set_pixel(x, y, rim if x - 7.5 < -half + 1.6 and y % 3 != 0 else dark)
		_rect(img, 7, 44, 2, 4, dark)
		return img
	var blobs := [Vector3(20, 14, 13), Vector3(11, 20, 9), Vector3(29, 21, 10), Vector3(19, 25, 11), Vector3(14, 10, 7), Vector3(27, 11, 7)]
	for y in 40:
		for x in w:
			for b: Vector3 in blobs:
				var d := Vector2(x - b.x, y - b.y).length()
				if d < b.z - r.randf() * 1.6:
					img.set_pixel(x, y, rim if x < b.x - b.z * 0.55 and (x + y) % 3 != 0 else dark)
					break
	for y in range(30, 48):
		_rect(img, 18 + (1 if y < 36 else 0), y, 4 if y > 40 else 3, 1, dark)
	for i in 5:   # bare boughs
		var x := 19 + i * 2 - 4
		for k in 7:
			_px(img, x + (k if i > 2 else -k) / 2 + i, 34 - k, dark)
	return img


## Letters stencilled straight onto a wall, one word to a line, nothing behind them. Made to be
## read through the room's cameras at 320x240: props.gd stencil() hangs it at a tenth of a metre
## to the painted pixel, so a letter is 0.3 m by 0.5 m and its strokes stay about two screen
## pixels thick from across the room, even seen at a slant.
static func _stencil(lines: Array, fg: Color, r: RandomNumberGenerator) -> Image:
	var w := 0
	for s: String in lines:
		w = maxi(w, _text_width(s))
	var h := lines.size() * 6 - 1
	var img := _new(w, h, Color(fg.r, fg.g, fg.b, 0.0))
	var y := 0
	for s: String in lines:
		_text(img, s, (w - _text_width(s)) / 2, y, fg)
		y += 6
	for y2 in h:
		for x in w:
			_shade(img, x, y2, 1.0 - r.randf() * 0.12)   # paint gone thin in places
	return img


## The front of a loading dock: dark poured concrete, the board lines of its formwork, run-off.
static func _dock_face(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, Color(0.25, 0.24, 0.23))
	_grain(img, r, 0.10)
	for y in [10, 21]:
		for x in 32:
			_shade(img, x, y, 0.72)
	for i in 5:
		var x := r.randi_range(0, 31)
		for y in r.randi_range(8, 30):
			_shade(img, x, y, 0.80)
	for x in 32:
		_shade(img, x, 30, 0.75)
		_shade(img, x, 31, 0.6)
	return img


## Yellow and black warning stripes (1 m by 0.5 m a copy).
static func _hazard(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 8, Color(0.07, 0.07, 0.07))
	for y in 8:
		for x in 16:
			if posmod(x + y / 2, 8) < 4:
				img.set_pixel(x, y, Color(0.72, 0.58, 0.12))
	_grain(img, r, 0.10)
	return img


## A roller shutter: painted steel slats, a quarter of a metre each.
static func _shutter(r: RandomNumberGenerator) -> Image:
	var img := _new(16, 16, Color(0.33, 0.38, 0.36))
	for y in 16:
		var f := [1.18, 1.0, 0.94, 0.66][y % 4] as float
		for x in 16:
			_shade(img, x, y, f)
	_grain(img, r, 0.05)
	for i in 3:
		_stain(img, r.randi_range(0, 15), r.randi_range(0, 15), 2, 0.2)
	return img


## One pane of glass with the night behind it, painted into `img` at (x0, y0): its own depth of
## blue, sometimes a slanting glint, dirt gathered along its bottom edge. `low` panes have the
## dark of the garden's bushes standing up into them.
static func _night_pane(img: Image, r: RandomNumberGenerator, x0: int, y0: int, w: int, h: int, low: bool) -> void:
	var tone := 0.7 + r.randf() * 0.7
	var glint := r.randi_range(-h, w + h) if r.randf() < 0.6 else -99
	var bush := r.randi_range(h / 3, h * 2 / 3)
	for y in h:
		for x in w:
			var c := Color(0.045, 0.07, 0.125) * tone * (1.25 - 0.5 * float(y) / h)   # a little sky glow high up
			if absi(x + y - glint) <= 1:
				c = c * 2.2 + Color(0.02, 0.03, 0.04)
			if low and y > h - bush - int(2.0 * sin(x * 1.3 + tone * 9.0)):
				c = Color(0.008, 0.012, 0.014)
			if y >= h - 3 and r.randf() < 0.3 + 0.25 * (y - (h - 3)):
				c = c.lerp(Color(0.10, 0.12, 0.07), 0.7)   # green dirt along the bottom of the pane
			c.a = 1.0
			img.set_pixel(x0 + x, y0 + y, c)
	if r.randf() < 0.35:   # a run of old water down it
		var dx := x0 + r.randi_range(1, w - 2)
		for y in r.randi_range(h / 3, h):
			_shade(img, dx, y0 + y, 1.6)


## The Greenhouse's glazed walls: four panes across and two up (4 m by 2.85 m a copy), no two
## alike, a white bar between the rows. The upright bars are real ones in the room.
static func _glass_night(r: RandomNumberGenerator) -> Image:
	var img := _new(64, 48, Color(0.03, 0.05, 0.09))
	for row in 2:
		for i in 4:
			_night_pane(img, r, i * 16, row * 24, 16, 24, row == 1)
	_grain(img, r, 0.06)
	for x in 64:
		img.set_pixel(x, 24, Color(0.50, 0.47, 0.38))
	return img


## The Greenhouse's roof from below (2 m a copy): white glazing bars a metre apart, the night
## through dirty glass, a star or two.
static func _ceil_glass(r: RandomNumberGenerator) -> Image:
	var img := _new(32, 32, Color(0.03, 0.05, 0.09))
	for py in 2:
		for px in 2:
			_night_pane(img, r, px * 16, py * 16, 16, 16, false)
	_grain(img, r, 0.06)
	for i in 3:
		img.set_pixel(r.randi_range(2, 29), r.randi_range(2, 29), Color(0.55, 0.58, 0.62))
	for i in 32:
		for k: int in [0, 16]:
			img.set_pixel(i, k, Color(0.42, 0.40, 0.33))
			img.set_pixel(k, i, Color(0.42, 0.40, 0.33))
	return img


## A giver's brass plaque, big enough to see what it is from across the hall: a bevelled plate,
## a screw in each corner, a name cut in one line and a smaller line under it.
static func _plaque_big(r: RandomNumberGenerator) -> Image:
	var img := _new(24, 14, Color(0.70, 0.54, 0.20))
	_grain(img, r, 0.06)
	_rect(img, 0, 0, 24, 1, Color(0.94, 0.80, 0.42))
	_rect(img, 0, 0, 1, 14, Color(0.86, 0.70, 0.34))
	_rect(img, 0, 13, 24, 1, Color(0.36, 0.26, 0.09))
	_rect(img, 23, 0, 1, 14, Color(0.42, 0.31, 0.11))
	for p: Vector2i in [Vector2i(2, 2), Vector2i(21, 2), Vector2i(2, 11), Vector2i(21, 11)]:
		img.set_pixel(p.x, p.y, Color(0.30, 0.22, 0.08))
	var cut := Color(0.24, 0.16, 0.05)
	var x := 5
	while x < 19:   # the name: a line of cut letters with gaps between the words
		var w := r.randi_range(2, 4)
		_rect(img, x, 5, mini(w, 19 - x), 2, cut)
		x += w + 1
	_rect(img, 8, 9, 8, 1, cut)
	return img

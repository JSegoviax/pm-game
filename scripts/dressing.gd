## World dressing: the game's textures and materials, and the shapes they go on.
##
## Everything here is looks only. Collision stays in main.gd, exactly where it was, so the camera
## planner, item spots and tests don't move. The textures are painted by the code in
## tools/textures (64 texels a metre, nearest filtering) and kept in data/tex, each with a relief
## map so lamps catch its edges, and an entry in catalog.json that says how it takes light.
## `merge()` folds a room's pieces into a few meshes so the detail doesn't cost draw calls, and
## shades their corners and feet as it goes (shade.gd).
extends RefCounted

const Shade := preload("res://scripts/shade.gd")
const TEX_DIR := "res://data/tex/"

static var _catalog := {}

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
	var info := about(key)
	var span: Array = info.get("span", [1, 1])
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(key)
	m.albedo_color = tint
	m.texture_filter = LETTERING if info.has("text") else FILTER
	m.uv1_scale = Vector3(1.0 / (tile.x * float(span[0])), 1.0 / (tile.y * float(span[1])), 1.0)
	m.vertex_color_use_as_albedo = true   # the shading merge() lays in corners and at the floor
	m.roughness = float(info.get("rough", 1.0))
	m.metallic_specular = float(info.get("spec", 0.0))
	m.metallic = float(info.get("metal", 0.0))
	if info.has("n"):
		m.normal_enabled = true
		m.normal_texture = load(TEX_DIR + key + "_n.png")
		m.normal_scale = float(info.get("bump", 1.0))
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color.WHITE
		m.emission_energy_multiplier = glow
	# What the baseboard and other code that wants "the colour of this" should use
	m.set_meta("base_color", average(key) * tint)
	m.set_meta("tiled", true)   # its UVs are metres: a decal with it gets a metre-UV quad
	_mats[k] = m
	return m


## Near texels stay square and hard-edged; far ones come from the smaller copies, so a floor
## doesn't crawl as the camera cuts.
const FILTER := BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC


## Words to read from across a room are shrunk smoothly. Picked texel by texel, a letter shown
## five pixels tall loses whichever of its strokes fall between them.
const LETTERING := BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## A surface as worn as its room is: 0 is a room somebody dusts, 1 is one nobody has kept for
## years. Only the house's papers, plaster and floors come in younger copies (tools/textures/
## library.py AGES); the rest look the same everywhere.
static func aged(key: String, decay: float) -> String:
	if decay < 0.28 and not about(key + "_kept").is_empty():
		return key + "_kept"
	if decay < 0.62 and not about(key + "_aging").is_empty():
		return key + "_aging"
	return key


## What catalog.json says about a texture: "span" (how many tiles' worth of ground one copy
## covers), "rough", "spec", "metal" (how it takes light), "n" (it has a relief map), "avg"
## (its average colour), "text" (it has words on it) and "size" (how big it hangs, in the units
## props.gd hangs it by).
static func about(key: String) -> Dictionary:
	if _catalog.is_empty():
		_catalog = JSON.parse_string(FileAccess.get_file_as_string(TEX_DIR + "catalog.json"))
	return _catalog.get(key, {})


static func average(key: String) -> Color:
	var c: Array = about(key).get("avg", [0.5, 0.5, 0.5])
	return Color(c[0], c[1], c[2])


## How big a picture hung as a sign is, in the units props.gd hangs it by.
static func sign_size(key: String) -> Vector2:
	var t := tex(key)
	var s: Array = about(key).get("size", [t.get_width(), t.get_height()])
	return Vector2(s[0], s[1])


## A plain colour with no texture (small parts: handles, wicks, buttons).
static func flat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var k := "flat|%s|%.2f" % [c.to_html(), glow]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	m.metallic_specular = 0.2
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	else:
		m.set_meta("plain", true)   # merge() can fold it in with every other plain colour
	m.set_meta("base_color", c)
	_mats[k] = m
	return m


## What every plain colour in a room becomes once it's merged: white, with the colour in the mesh.
static var _plain: StandardMaterial3D

static func _plain_mat() -> StandardMaterial3D:
	if _plain == null:
		_plain = StandardMaterial3D.new()
		_plain.vertex_color_use_as_albedo = true
		_plain.vertex_color_is_srgb = true
		_plain.roughness = 0.8
		_plain.metallic_specular = 0.2
	return _plain


## Scenery beyond an open-air room's walls: drawn at its own brightness, since no lamp in the
## room reaches it. `fit` textures cover the face once; the others tile in metres. The sky is
## not fogged, so the roofs and trees in front of it stand out darker.
static func backdrop(key: String, tile := Vector2.ZERO, fogged := true, cut := false) -> StandardMaterial3D:
	var k := "back|%s|%.2f|%.2f|%s|%s" % [key, tile.x, tile.y, fogged, cut]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(key)
	m.texture_filter = FILTER
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = not fogged
	if tile != Vector2.ZERO:
		var span: Array = about(key).get("span", [1, 1])
		m.uv1_scale = Vector3(1.0 / (tile.x * float(span[0])), 1.0 / (tile.y * float(span[1])), 1.0)
		m.set_meta("tiled", true)
	if cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.set_meta("base_color", average(key))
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


# ================================================================ meshes

## A mesh of one surface that keeps its own copy of the arrays it was made from, for merge() and
## the other welders. Godot's surface_get_arrays asks the graphics card for them, and in a browser
## every ask holds the page still until the card has caught up: a night asked 23,000 times, and the
## page froze (v0.9.56). So read a mesh with arrays_of(), and make one that will be read with this.
static func mesh_of(arr: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.set_meta(ARRAYS, [arr])
	return mesh


## A SurfaceTool's mesh, made with mesh_of().
static func commit(st: SurfaceTool) -> ArrayMesh:
	return mesh_of(st.commit_to_arrays())


## What surface_get_arrays gives, from the copy the mesh carries. One that carries none is read from
## the graphics card once.
static func arrays_of(mesh: Mesh, surface: int) -> Array:
	if not mesh.has_meta(ARRAYS) or (mesh.get_meta(ARRAYS) as Array).size() != mesh.get_surface_count():
		var all := []
		for s in mesh.get_surface_count():
			all.append(mesh.surface_get_arrays(s))
			card_reads += 1
		mesh.set_meta(ARRAYS, all)
	return (mesh.get_meta(ARRAYS) as Array)[surface]


const ARRAYS := "arrays"
static var card_reads := 0   # how often arrays_of had to ask the card (tests/test_web_build.gd)


## A box whose UVs are in metres on every face (v runs down from the top edge), so a material's
## `tile` decides how big the texture is, whatever the box's size. `step` cuts each face into
## squares about that many metres across, so the corners of a big wall or floor can be shaded.
static func cuboid(size: Vector3, step := 0.0) -> ArrayMesh:
	var key := "%.3f,%.3f,%.3f,%.2f" % [size.x, size.y, size.z, step]
	if _meshes.has(key):
		return _meshes[key]
	var h := size / 2.0
	# Each face: its normal, its top left corner, the way u runs and the way v runs (in metres)
	var faces := [
		[Vector3(0, 0, 1), Vector3(-h.x, h.y, h.z), Vector3(size.x, 0, 0), Vector3(0, -size.y, 0)],
		[Vector3(0, 0, -1), Vector3(h.x, h.y, -h.z), Vector3(-size.x, 0, 0), Vector3(0, -size.y, 0)],
		[Vector3(1, 0, 0), Vector3(h.x, h.y, h.z), Vector3(0, 0, -size.z), Vector3(0, -size.y, 0)],
		[Vector3(-1, 0, 0), Vector3(-h.x, h.y, -h.z), Vector3(0, 0, size.z), Vector3(0, -size.y, 0)],
		[Vector3(0, 1, 0), Vector3(-h.x, h.y, -h.z), Vector3(size.x, 0, 0), Vector3(0, 0, size.z)],
		[Vector3(0, -1, 0), Vector3(-h.x, -h.y, h.z), Vector3(size.x, 0, 0), Vector3(0, 0, -size.z)],
	]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var tan := PackedFloat32Array()
	var idx := PackedInt32Array()
	for f in faces:
		var u_way: Vector3 = f[2]
		var v_way: Vector3 = f[3]
		var lu := u_way.length()
		var lv := v_way.length()
		var nu := 1
		var nv := 1
		if step > 0.0 and minf(lu, lv) > 0.5:
			nu = maxi(1, ceili(lu / step))
			nv = maxi(1, ceili(lv / step))
		var base := v.size()
		var way := u_way.normalized()
		for j in nv + 1:
			for i in nu + 1:
				var a := float(i) / nu
				var b := float(j) / nv
				v.append((f[1] as Vector3) + u_way * a + v_way * b)
				n.append(f[0])
				uv.append(Vector2(lu * a, lv * b))
				tan.append_array([way.x, way.y, way.z, -1.0])
		for j in nv:
			for i in nu:
				var c := base + j * (nu + 1) + i
				idx.append_array([c, c + 1, c + nu + 2, c, c + nu + 2, c + nu + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TANGENT] = tan
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := mesh_of(arr)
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
		_meshes[key] = mesh_of(drum(radius, radius if top_radius < 0.0 else top_radius, height, sides))
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## A cylinder's arrays, corner for corner what Godot's CylinderMesh makes with no rings
## (tests/test_web_build.gd), worked out here so merge() needn't read them back (see mesh_of).
static func drum(bottom: float, top: float, height: float, sides: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var tan := PackedFloat32Array()
	var idx := PackedInt32Array()
	var slope := (bottom - top) / height
	for j in 2:
		for i in sides + 1:
			var x := sin(TAU * i / sides) if i < sides else 0.0
			var z := cos(TAU * i / sides) if i < sides else 1.0
			var r := top if j == 0 else bottom
			v.append(Vector3(x * r, height * (0.5 - j), z * r))
			n.append(Vector3(x, slope, z).normalized())
			uv.append(Vector2(float(i) / sides, j * 0.5))
			tan.append_array([z, 0.0, -x, 1.0])
	for i in range(1, sides + 1):
		var low := sides + 1 + i
		idx.append_array([i - 1, i, low - 1, i, low, low - 1])
	for cap: Array in [[top, 1.0], [bottom, -1.0]]:
		if cap[0] <= 0.0:
			continue
		var up: bool = cap[1] > 0.0
		var mid := v.size()
		for i in range(-1, sides + 1):
			var x := sin(TAU * i / sides) if i in range(0, sides) else 0.0
			var z := cos(TAU * i / sides) if i in range(0, sides) else (1.0 if i == sides else 0.0)
			v.append(Vector3(x * cap[0], height * 0.5 * cap[1], z * cap[0]))
			n.append(Vector3(0, cap[1], 0))
			uv.append(Vector2((x + 1.0) * 0.25, 0.5 + (z + 1.0) * 0.25) if up else Vector2(0.5 + (x + 1.0) * 0.25, 1.0 - (z + 1.0) * 0.25))
			tan.append_array([1.0, 0.0, 0.0, 1.0])
			if i > 0:
				idx.append_array([mid, mid + i + 1, mid + i] if up else [mid, mid + i, mid + i + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TANGENT] = tan
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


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
			_meshes[key] = _quad_m(size, false)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## A quad facing +z with UVs in metres (or 0 to 1), v running down from the top edge.
static func _quad_m(size: Vector2, metres := true) -> ArrayMesh:
	var u := size if metres else Vector2.ONE
	var w := size.x / 2
	var h := size.y / 2
	var v := PackedVector3Array([Vector3(-w, h, 0), Vector3(w, h, 0), Vector3(w, -h, 0), Vector3(-w, -h, 0)])
	var uv := PackedVector2Array([Vector2(0, 0), Vector2(u.x, 0), u, Vector2(0, u.y)])
	var n := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, -1, 1, 0, 0, -1, 1, 0, 0, -1, 1, 0, 0, -1])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	return mesh_of(arr)


## The yaw that turns a +z-facing decal to face `dir` (a unit vector on the floor plane).
static func yaw_to(dir: Vector3) -> float:
	return atan2(dir.x, dir.z)


# ================================================================ merging

const CELL := 8.0

## Folds every opaque, still mesh under `root` into one mesh per material per 8 m cell, and every
## plain colour into one mesh whatever the colour (it goes into the corners). Fewer draw calls,
## same picture. Nodes with meta "keep" (and everything under them) are left alone.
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
		var plain := Color.WHITE
		if m.has_meta("plain"):
			plain = ((m as StandardMaterial3D).albedo_color as Color)
			m = _plain_mat()
		var xf := inv * mi.global_transform
		var centre := xf * mi.mesh.get_aabb().get_center()
		var key := [m, floori(centre.x / CELL), floori(centre.z / CELL), int(mi.cast_shadow)]
		if _one_piece(mi, root):
			key = [m, 0, 0, int(mi.cast_shadow)]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append([mi.mesh, xf, plain])
		done.append(mi)
	var shade := Shade.new(root)
	for key in groups:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var tan := PackedFloat32Array()
		var tint := PackedColorArray()
		var idx := PackedInt32Array()
		var shaded := shade.wants(key[0])
		for part in groups[key]:
			var mesh: Mesh = part[0]
			var xf: Transform3D = part[1]
			var plain: Color = part[2]
			var nb := xf.basis.inverse().transposed()
			var small: bool = shaded and shade.small(xf * mesh.get_aabb())
			for s in mesh.get_surface_count():
				var a := arrays_of(mesh, s)
				var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var norms := PackedVector3Array()
				if a[Mesh.ARRAY_NORMAL] != null:
					norms = a[Mesh.ARRAY_NORMAL]
				var uvs := PackedVector2Array()
				if a[Mesh.ARRAY_TEX_UV] != null:
					uvs = a[Mesh.ARRAY_TEX_UV]
				var tans := PackedFloat32Array()
				if a[Mesh.ARRAY_TANGENT] != null:
					tans = a[Mesh.ARRAY_TANGENT]
				var own := PackedColorArray()
				if a[Mesh.ARRAY_COLOR] != null:
					own = a[Mesh.ARRAY_COLOR]
				var base := v.size()
				for i in verts.size():
					var p := xf * verts[i]
					var nm := (nb * norms[i]).normalized() if i < norms.size() else Vector3.UP
					v.append(p)
					n.append(nm)
					uv.append(uvs[i] if i < uvs.size() else Vector2.ZERO)
					var t := (xf.basis * Vector3(tans[i * 4], tans[i * 4 + 1], tans[i * 4 + 2])).normalized() if i * 4 + 3 < tans.size() \
						else nm.cross(Vector3.UP if absf(nm.y) < 0.9 else Vector3.RIGHT).normalized()
					tan.append(t.x)
					tan.append(t.y)
					tan.append(t.z)
					tan.append(tans[i * 4 + 3] if i * 4 + 3 < tans.size() else 1.0)
					var c := own[i] if i < own.size() else plain
					if shaded:
						var dim := shade.at(p, nm, small)
						c *= dim if key[0] != _plain else dim.linear_to_srgb()   # its colours are kept as seen
					tint.append(c)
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
		arr[Mesh.ARRAY_TANGENT] = tan
		arr[Mesh.ARRAY_COLOR] = tint
		arr[Mesh.ARRAY_INDEX] = idx
		var out_mesh := ArrayMesh.new()
		out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out_mesh.surface_set_material(0, key[0])
		if not root.has_meta("half"):
			out_mesh.set_meta(ARRAYS, [arr])   # a door, say: its room's merge folds it in again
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

## The average colour of a texture some other script painted.
static func _average(img: Image) -> Color:
	var small := img.duplicate() as Image
	small.resize(1, 1, Image.INTERPOLATE_LANCZOS)
	return small.get_pixel(0, 0)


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


## Rounds every channel to 32 levels, like the PlayStation's 15-bit colour.
static func _quantize(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(roundf(c.r * 31.0) / 31.0, roundf(c.g * 31.0) / 31.0, roundf(c.b * 31.0) / 31.0, c.a))


# ================================================================ the texture library

## A texture by name, from data/tex. tools/textures/library.py lists them all and paints them.
static func tex(key: String) -> Texture2D:
	if _tex.has(key):
		return _tex[key]
	var path := TEX_DIR + key + ".png"
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	else:
		push_warning("dressing: no texture called " + key)
		var img := _new(4, 4, Color.MAGENTA)
		t = ImageTexture.create_from_image(img)
	_tex[key] = t
	return t

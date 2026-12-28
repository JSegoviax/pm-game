extends RefCounted
## What the things a reporter carries look like: the remade item models (v0.9.37).
##
## Every model is built for its outline first. An item has to be told from every other by its
## shape alone at the size of a slot on the item screen, about 50 pixels across, so each one
## is a few chunky parts with one feature pushed further than life (a key's bow and bit, a
## revolver's cylinder and grip, the elbow on the pipe) and nothing that turns to noise when
## it's small. Flat colours, no textures: three or four tones a material, PlayStation style.
##
## Models lie flat on the floor (y up) with their length along x, the end you hold at -x.
## Things that stand (bottles, tins) stand on y.
##
## main._item_look asks `build` first and only draws its older model when this returns false.
## `glow` is how much the model lights itself: pickups in a dark room glow a little, as the
## boxes did; on the item screen the lamps light it, so it's 0 there and the shapes show.

const D := preload("res://scripts/dressing.gd")

static var _g := 0.0


## Builds `item` under `n`. False when this item hasn't been remade yet.
static func build(n: Node3D, item: String, kind: String, count := 0, glow := 0.0) -> bool:
	_g = glow
	var made := _build(n, item, kind, count)
	if made:
		n.set_meta("item_model", true)   # weld() only welds what was built here
	return made


static func _build(n: Node3D, item: String, kind: String, count: int) -> bool:
	match kind:
		"key":
			return _key(n, item)
		"lead":
			_pages(n)
		"melee":
			match item:
				"pipe": _pipe(n)
				"letter_opener": _letter_opener(n)
				"fire_axe": _fire_axe(n)
				"clock_hand": _clock_hand(n)
				"dracula_sword": _sabre(n)
				_: return false
		"gun":
			match item:
				"revolver": _revolver(n)
				"shotgun": _shotgun(n)
				_: return false
		"ammo":
			var have := count if count > 0 else int(GameState.ITEMS[item].amount)
			match item:
				"shells_box": _ammo_box(n, Color(0.50, 0.10, 0.09), 4, 2, 0.0105, true)
				"rounds_box": _ammo_box(n, Color(0.62, 0.50, 0.30), 5, 3, 0.0065, false)
				GameState.ROUNDS: _rounds(n, have)
				GameState.SHELLS: _shells(n, have)
				_: return false
		"heal":
			match item:
				"tonic": _tonic(n)
				"iodine": _iodine(n)
				"field_dressing": _field_dressing(n)
				GameState.BANDAGES: _bandages(n, clampi(count, 1, GameState.BANDAGE_PACK))
				_: return false
		"finisher":
			_lamp_oil(n)
		"mend":
			_tape(n)
		"flash":
			_flashgun(n)
		"pack":
			_satchel(n)
		"part":
			_spring(n)
		"worn":
			match item:
				"bandana": _bandana(n)
				"keepers_plate": _plate(n)
				_: return false
		"seal":
			_seal(n, item)
		"ribbon":
			_ribbon(n)
		"curio":
			if item != "observer_lenses":
				return false   # the wedding rings keep the model main.gd builds (tests/test_ring_look.gd)
			_lenses(n)
		"book":
			if item == "bellringer_note":
				_note(n)
			else:
				_hymnal(n)
		_:
			return false
	return true


## Welds every part under `n` into one mesh with a surface per colour. A model lying in a room
## then costs a draw call per colour, not per part (a revolver is 30 parts and 7 colours); the
## rooms' draw-call budget is in tests/test_speed.gd. It looks the same: same materials.
static func weld(n: Node3D) -> void:
	if not n.has_meta("item_model"):
		return   # not built here: the wedding rings are one band already (tests/test_ring_look.gd)
	var tools := {}   # Material -> SurfaceTool
	var order: Array[Material] = []
	_gather(n, Transform3D.IDENTITY, tools, order)
	if order.is_empty():
		return
	for ch in n.get_children():
		n.remove_child(ch)
		ch.free()
	var mesh := ArrayMesh.new()
	var all := []
	for m in order:
		all.append((tools[m] as SurfaceTool).commit_to_arrays())
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all[-1])
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	mesh.set_meta(D.ARRAYS, all)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	n.add_child(mi)


## Welds every part under `n` into one mesh with one surface, its colours painted on the
## corners: one draw call. For something carried in a hand (scripts/player.gd), where a draw
## call per colour would add up on every frame it is on screen.
static func weld_plain(n: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := _gather_plain(n, Transform3D.IDENTITY, st)
	for ch in n.get_children():
		n.remove_child(ch)
		ch.free()
	if not any:
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = D.commit(st)
	mi.material_override = mat
	n.add_child(mi)


static func _gather_plain(n: Node, xf: Transform3D, st: SurfaceTool) -> bool:
	var any := false
	for ch in n.get_children():
		var t := xf * (ch as Node3D).transform if ch is Node3D else xf
		var mi := ch as MeshInstance3D
		if mi != null and mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s) as BaseMaterial3D
				var col := m.albedo_color if m != null else Color.WHITE
				var arrays := D.arrays_of(mi.mesh, s)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var normals = arrays[Mesh.ARRAY_NORMAL]
				var index = arrays[Mesh.ARRAY_INDEX]
				var order: Array = []
				if index != null and (index as PackedInt32Array).size() > 0:
					order = Array(index as PackedInt32Array)
				else:
					order = range(verts.size())
				for i: int in order:
					st.set_color(col)
					if normals != null:
						st.set_normal((t.basis * (normals as PackedVector3Array)[i]).normalized())
					st.add_vertex(t * verts[i])
					any = true
		if _gather_plain(ch, t, st):
			any = true
	return any


static func _gather(n: Node, xf: Transform3D, tools: Dictionary, order: Array[Material]) -> void:
	for ch in n.get_children():
		var t := xf * (ch as Node3D).transform if ch is Node3D else xf
		var mi := ch as MeshInstance3D
		if mi != null and mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s)
				if not tools.has(m):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					tools[m] = st
					order.append(m)
				_append(tools[m], D.arrays_of(mi.mesh, s), t)
		_gather(ch, t, tools, order)


## SurfaceTool.append_from, from arrays at hand (it would read them back from the graphics card).
static func _append(st: SurfaceTool, a: Array, t: Transform3D) -> void:
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var index := PackedInt32Array(range(verts.size()))
	if a[Mesh.ARRAY_INDEX] != null and (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
		index = a[Mesh.ARRAY_INDEX]
	# Every corner says all of it, whether this part has it or not: one surface holds one kind
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var colours: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var ways: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	for i in index:
		st.set_normal(t.basis * normals[i] if i < normals.size() else Vector3.UP)
		st.set_uv(uvs[i] if i < uvs.size() else Vector2.ZERO)
		st.set_color(colours[i] if i < colours.size() else Color.WHITE)
		if i * 4 + 3 < ways.size():
			st.set_tangent(Plane(t.basis * Vector3(ways[i * 4], ways[i * 4 + 1], ways[i * 4 + 2]), ways[i * 4 + 3]))
		else:
			st.set_tangent(Plane(Vector3.RIGHT, 1.0))
		st.add_vertex(t * verts[i])


# ---------------------------------------------------------------- shapes

static func _c(col: Color, lift := 0.0) -> StandardMaterial3D:
	return D.flat(col, _g + lift if _g > 0.0 else 0.0)


## Collects flat-shaded triangles, each wound to face the way it's told to.
class _Mesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()

	func tri(a: Vector3, b: Vector3, c: Vector3, want: Vector3) -> void:
		var fn := (c - a).cross(b - a)
		if fn.dot(want) < 0.0:
			var t := b
			b = c
			c = t
			fn = -fn
		fn = fn.normalized()
		for p in [a, b, c]:
			v.append(p)
			nr.append(fn)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, want: Vector3) -> void:
		tri(a, b, c, want)
		tri(a, c, d, want)

	func put(parent: Node3D, pos: Vector3, m: Material, rot: Vector3) -> MeshInstance3D:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nr
		var mi := MeshInstance3D.new()
		mi.mesh = D.mesh_of(arr)
		mi.material_override = m
		mi.position = pos
		mi.rotation = rot
		parent.add_child(mi)
		return mi


## A flat shape with some thickness: the outline `pts` (x, z) lying on the floor, `h` thick,
## centred on `pos` in y. For silhouettes a box can't make: a blade, a gun's frame, a key's bit.
static func prism(parent: Node3D, pts: PackedVector2Array, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mb := _Mesh.new()
	var y := h / 2.0
	var idx := Geometry2D.triangulate_polygon(pts)
	for i in range(0, idx.size(), 3):
		var a := pts[idx[i]]
		var b := pts[idx[i + 1]]
		var c := pts[idx[i + 2]]
		mb.tri(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), Vector3.UP)
		mb.tri(Vector3(a.x, -y, a.y), Vector3(b.x, -y, b.y), Vector3(c.x, -y, c.y), Vector3.DOWN)
	var area := 0.0
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		area += p.x * q.y - q.x * p.y
	var turn := 1.0 if area > 0.0 else -1.0
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		var e := q - p
		var out := Vector3(e.y, 0, -e.x) * turn
		mb.quad(Vector3(p.x, y, p.y), Vector3(q.x, y, q.y), Vector3(q.x, -y, q.y), Vector3(p.x, -y, p.y), out)
	return mb.put(parent, pos, m, rot)


## A flat ring lying on the floor, like a washer.
static func ring(parent: Node3D, outer: float, inner: float, h: float, pos: Vector3, m: Material, sides := 10, rot := Vector3.ZERO) -> MeshInstance3D:
	var mb := _Mesh.new()
	var y := h / 2.0
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var up := Vector3.UP * y
		mb.quad(d0 * inner + up, d0 * outer + up, d1 * outer + up, d1 * inner + up, Vector3.UP)
		mb.quad(d0 * inner - up, d0 * outer - up, d1 * outer - up, d1 * inner - up, Vector3.DOWN)
		mb.quad(d0 * outer + up, d1 * outer + up, d1 * outer - up, d0 * outer - up, d0 + d1)
		mb.quad(d0 * inner + up, d1 * inner + up, d1 * inner - up, d0 * inner - up, -(d0 + d1))
	return mb.put(parent, pos, m, rot)


## A thin bar from `a` to `b` (both on the floor plane, at height `y`).
static func stick(parent: Node3D, a: Vector2, b: Vector2, y: float, thick: float, m: Material, tall := -1.0) -> MeshInstance3D:
	var d := b - a
	var mid := (a + b) / 2.0
	return D.box(parent, Vector3(d.length() + thick * 0.5, thick if tall < 0.0 else tall, thick), Vector3(mid.x, y, mid.y), m, Vector3(0, atan2(-d.y, d.x), 0))


static func _poly(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p)
	return out


## A disc with `sides` sides, as an outline.
static func _disc(c: Vector2, r: float, sides := 10, squash := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		var a := TAU * i / sides
		out.append(c + Vector2(cos(a) * r, sin(a) * r * squash))
	return out


# ---------------------------------------------------------------- keys

const BRASS := Color(0.82, 0.62, 0.24)
const BRASS_DARK := Color(0.48, 0.33, 0.12)
const BRASS_LIGHT := Color(0.98, 0.84, 0.46)
const PAPER := Color(0.88, 0.83, 0.68)
const INK := Color(0.16, 0.13, 0.12)

## How each key differs: its metal (base, shade, shine), the bow it's held by, how big it is and
## what hangs off it. The hour keys carry their hour on the bow, as their descriptions say.
const KEYS := {
	"key_east": {"metal": [BRASS, BRASS_DARK, BRASS_LIGHT], "bow": "ring", "tag": true},
	"key_infirmary": {"metal": [Color(0.60, 0.63, 0.68), Color(0.34, 0.36, 0.41), Color(0.88, 0.90, 0.94)], "bow": "plate", "cord": Color(0.70, 0.10, 0.09)},
	"key_crypt": {"metal": [Color(0.34, 0.32, 0.31), Color(0.18, 0.16, 0.16), Color(0.55, 0.50, 0.46)], "bow": "old", "big": 1.45, "tag": true},
	"key_vespers": {"metal": [Color(0.27, 0.30, 0.42), Color(0.14, 0.16, 0.24), Color(0.52, 0.56, 0.72)], "bow": "star", "tag": true},
	"key_compline": {"metal": [Color(0.44, 0.30, 0.22), Color(0.24, 0.15, 0.11), Color(0.70, 0.52, 0.38)], "bow": "eye", "tag": true},
	"key_matins": {"metal": [Color(0.78, 0.66, 0.40), Color(0.46, 0.37, 0.20), Color(0.96, 0.90, 0.66)], "bow": "bell", "tag": true},
	"key_lauds": {"metal": [Color(0.30, 0.28, 0.28), Color(0.16, 0.15, 0.15), Color(0.50, 0.48, 0.46)], "bow": "sun", "tag": true},
}


static func _key(n: Node3D, item: String) -> bool:
	if item == "key_keycard":
		_keycard(n)
		return true
	if item == "lift_fuse":
		_fuse(n)
		return true
	if not KEYS.has(item):
		return false
	var k: Dictionary = KEYS[item]
	var base := _c(k.metal[0])
	var shade := _c(k.metal[1])
	var shine := _c(k.metal[2])
	var s: float = k.get("big", 1.0)
	var t := 0.011 * s          # how thick the key is
	var y := t / 2.0
	var bow := Vector2(-0.058, 0.0) * s

	# The shaft, from the bow to the tip, with a line of light along it and two collars
	D.cyl(n, 0.0068 * s, 0.112 * s, Vector3(0.036 * s, y, 0), base, 6, -1.0, Vector3(0, 0, PI / 2))
	D.box(n, Vector3(0.10 * s, 0.002, 0.004 * s), Vector3(0.036 * s, y + 0.0062 * s, -0.001 * s), shine)
	D.box(n, Vector3(0.011 * s, t * 1.5, 0.024 * s), Vector3(-0.021 * s, y, 0), shade)
	D.box(n, Vector3(0.006 * s, t * 1.4, 0.018 * s), Vector3(0.044 * s, y, 0), shade)
	D.cyl(n, 0.0048 * s, 0.012 * s, Vector3(0.096 * s, y, 0), shade, 6, 0.003 * s, Vector3(0, 0, -PI / 2))
	# The bit: two wards cut into it, so it reads as a key from across the room
	var bit := [Vector2(0.050, 0.004), Vector2(0.086, 0.004), Vector2(0.086, 0.040), Vector2(0.077, 0.040),
		Vector2(0.077, 0.026), Vector2(0.069, 0.026), Vector2(0.069, 0.040), Vector2(0.059, 0.040),
		Vector2(0.059, 0.031), Vector2(0.050, 0.031)]
	if k.bow == "old":
		# The iron key's bit is one heavy flag with a cross cut out of its edge
		bit = [Vector2(0.046, 0.004), Vector2(0.088, 0.004), Vector2(0.088, 0.018), Vector2(0.080, 0.018),
			Vector2(0.080, 0.028), Vector2(0.088, 0.028), Vector2(0.088, 0.044), Vector2(0.046, 0.044),
			Vector2(0.046, 0.030), Vector2(0.056, 0.030), Vector2(0.056, 0.020), Vector2(0.046, 0.020)]
	var scaled := PackedVector2Array()
	for p: Vector2 in bit:
		scaled.append(p * s)
	prism(n, scaled, t * 0.8, Vector3(0, y, 0), base)

	match str(k.bow):
		"ring":
			ring(n, 0.034 * s, 0.019 * s, t, Vector3(bow.x, y, 0), base, 10)
			ring(n, 0.034 * s, 0.030 * s, t + 0.002, Vector3(bow.x, y, 0), shine, 10)
		"old":
			# A wide thin loop with a small one either side: a trefoil, the way old keys were
			ring(n, 0.030 * s, 0.019 * s, t, Vector3(bow.x, y, 0), base, 10)
			for z in [-1.0, 1.0]:
				ring(n, 0.015 * s, 0.007 * s, t, Vector3(bow.x + 0.012 * s, y, z * 0.036 * s), base, 8)
			ring(n, 0.015 * s, 0.007 * s, t, Vector3(bow.x - 0.038 * s, y, 0), base, 8)
		"plate":
			# A modern steel key: a rounded plate with a hole for the cord and a stamped line
			prism(n, _poly([Vector2(-0.092, -0.020), Vector2(-0.084, -0.030), Vector2(-0.040, -0.030), Vector2(-0.026, -0.016),
				Vector2(-0.026, 0.016), Vector2(-0.040, 0.030), Vector2(-0.084, 0.030), Vector2(-0.092, 0.020)]), t, Vector3(0, y, 0), base)
			D.cyl(n, 0.0085, t + 0.002, Vector3(-0.076, y, 0), _c(Color(0.05, 0.05, 0.06)), 8)
			D.box(n, Vector3(0.024, 0.002, 0.004), Vector3(-0.048, t + 0.001, -0.014), shade)
			D.box(n, Vector3(0.024, 0.002, 0.004), Vector3(-0.048, t + 0.001, 0.014), shine)
		"star":
			# Vespers: an evening star cut through the bow
			prism(n, _disc(bow, 0.036, 12), t, Vector3(0, y, 0), base)
			ring(n, 0.036, 0.031, t + 0.002, Vector3(bow.x, y, 0), shine, 12)
			var star := PackedVector2Array()
			for i in 8:
				var a := TAU * i / 8.0
				star.append(bow + Vector2(cos(a), sin(a)) * (0.026 if i % 2 == 0 else 0.008))
			prism(n, star, t + 0.003, Vector3(0, y, 0), _c(Color(0.03, 0.03, 0.05)))
		"eye":
			# Compline: the bow is a closed eye, lid down, lashes under it
			var lens := PackedVector2Array()
			for i in 12:
				var a := TAU * i / 12.0
				lens.append(bow + Vector2(-0.006, 0) + Vector2(cos(a) * 0.044, sin(a) * 0.026 * (0.75 + 0.25 * absf(sin(a)))))
			prism(n, lens, t, Vector3(0, y, 0), base)
			var dark := _c(Color(0.07, 0.04, 0.03))
			var lid := [Vector2(-0.094, 0.0), Vector2(-0.078, 0.010), Vector2(-0.064, 0.013), Vector2(-0.050, 0.010), Vector2(-0.034, 0.0)]
			for i in lid.size() - 1:
				stick(n, lid[i], lid[i + 1], t + 0.001, 0.0042, dark, 0.002)
			for x in [-0.078, -0.064, -0.050]:
				stick(n, Vector2(x, 0.013), Vector2(x + (x + 0.064) * 0.4, 0.022), t + 0.001, 0.0032, dark, 0.002)
			stick(n, Vector2(-0.090, -0.008), Vector2(-0.064, -0.016), t + 0.001, 0.003, shine, 0.002)
		"bell":
			# Matins: a bell stamped on a plate worn smooth
			prism(n, _disc(bow, 0.036, 8), t, Vector3(0, y, 0), base)
			ring(n, 0.036, 0.031, t + 0.002, Vector3(bow.x, y, 0), shine, 8)
			var b := bow
			prism(n, _poly([b + Vector2(-0.006, -0.020), b + Vector2(0.006, -0.020), b + Vector2(0.013, -0.008), b + Vector2(0.015, 0.008),
				b + Vector2(0.022, 0.014), b + Vector2(-0.022, 0.014), b + Vector2(-0.015, 0.008), b + Vector2(-0.013, -0.008)]),
				t + 0.003, Vector3(0, y, 0), shade)
			D.cyl(n, 0.005, t + 0.003, Vector3(b.x, y, 0.020), shade, 6)
		"sun":
			# Lauds: a rising sun, the only bright metal on it, over a dark horizon bar
			var sun := PackedVector2Array()
			var c := Vector2(-0.034, 0.0)
			sun.append(c + Vector2(0, -0.026))
			for i in 11:
				var a := PI / 2.0 + PI * (i + 0.5) / 11.0
				sun.append(c + Vector2(cos(a), -sin(a)) * (0.050 if i % 2 == 0 else 0.026))
			sun.append(c + Vector2(0, 0.026))
			prism(n, sun, t, Vector3(0, y, 0), _c(Color(0.98, 0.78, 0.22), 0.1))
			prism(n, _disc(c + Vector2(-0.008, 0), 0.015, 8), t + 0.003, Vector3(0, y, 0), _c(Color(1.0, 0.92, 0.55), 0.1))
			D.box(n, Vector3(0.010, t * 1.4, 0.074), Vector3(-0.030, y, 0), shade)

	# What hangs off the bow: a paper tag on a string, or the infirmary's red cord
	var from := bow + Vector2(-0.012, 0.030) * s
	if k.has("cord"):
		var cord := _c(k.cord)
		var loop := [Vector2(-0.076, 0.0), Vector2(-0.098, 0.030), Vector2(-0.082, 0.064), Vector2(-0.050, 0.072), Vector2(-0.030, 0.052), Vector2(-0.064, 0.030)]
		for i in loop.size() - 1:
			stick(n, loop[i], loop[i + 1], 0.004, 0.0065, cord)
		D.box(n, Vector3(0.014, 0.010, 0.014), Vector3(-0.064, 0.005, 0.030), _c((k.cord as Color).darkened(0.35)))
	elif k.get("tag", false):
		var at := from + Vector2(-0.014, 0.034)
		stick(n, from, at, 0.003, 0.003, _c(Color(0.55, 0.14, 0.10)))
		var tag := Node3D.new()
		tag.position = Vector3(at.x - 0.004, 0.002, at.y + 0.026)
		tag.rotation = Vector3(0, 0.35, 0)
		n.add_child(tag)
		prism(tag, _poly([Vector2(-0.012, -0.030), Vector2(0.012, -0.030), Vector2(0.020, -0.020), Vector2(0.020, 0.030), Vector2(-0.020, 0.030), Vector2(-0.020, -0.020)]),
			0.004, Vector3.ZERO, _c(PAPER))
		D.cyl(tag, 0.0045, 0.005, Vector3(0, 0, -0.020), _c(INK), 6)
		for i in 3:
			D.box(tag, Vector3(0.026 - i * 0.006, 0.001, 0.0035), Vector3(-0.003 * i, 0.0026, -0.004 + i * 0.010), _c(Color(0.30, 0.26, 0.24)))
	return true


## The trial keycard: white plastic, a dark stripe, a brass chip, on a blue lanyard.
## The lift's fuse: a china barrel between two brass caps with their blades, and a paper band.
static func _fuse(n: Node3D) -> void:
	var along := Vector3(0, 0, PI / 2)
	var china := _c(Color(0.90, 0.88, 0.80))
	D.cyl(n, 0.019, 0.070, Vector3(0, 0.02, 0), china, 8, -1.0, along)
	D.cyl(n, 0.0195, 0.020, Vector3(0.004, 0.02, 0), _c(PAPER.darkened(0.12)), 8, -1.0, along)
	D.box(n, Vector3(0.014, 0.0012, 0.016), Vector3(0.004, 0.0398, 0), _c(Color(0.66, 0.12, 0.09)))
	for s: float in [-1.0, 1.0]:
		D.cyl(n, 0.022, 0.020, Vector3(s * 0.043, 0.02, 0), _c(BRASS), 8, -1.0, along)
		D.cyl(n, 0.023, 0.004, Vector3(s * 0.034, 0.02, 0), _c(BRASS_DARK), 8, -1.0, along)
		D.box(n, Vector3(0.030, 0.004, 0.014), Vector3(s * 0.066, 0.02, 0), _c(BRASS_LIGHT))


static func _keycard(n: Node3D) -> void:
	var white := _c(Color(0.90, 0.91, 0.88))
	prism(n, _poly([Vector2(-0.050, -0.026), Vector2(0.046, -0.032), Vector2(0.052, -0.026), Vector2(0.052, 0.026),
		Vector2(0.046, 0.032), Vector2(-0.050, 0.032), Vector2(-0.056, 0.026), Vector2(-0.056, -0.026)]), 0.006, Vector3(0, 0.003, 0), white)
	D.box(n, Vector3(0.108, 0.002, 0.014), Vector3(-0.002, 0.0066, -0.014), _c(Color(0.10, 0.10, 0.12)))
	D.box(n, Vector3(0.022, 0.002, 0.018), Vector3(-0.030, 0.0066, 0.012), _c(BRASS))
	D.box(n, Vector3(0.040, 0.002, 0.005), Vector3(0.022, 0.0066, 0.008), _c(Color(0.22, 0.50, 0.30)))
	D.box(n, Vector3(0.028, 0.002, 0.004), Vector3(0.016, 0.0066, 0.018), _c(Color(0.45, 0.46, 0.46)))
	# The slot the lanyard clips through, and the lanyard looped back on itself
	D.box(n, Vector3(0.006, 0.008, 0.020), Vector3(-0.052, 0.003, 0.0), _c(Color(0.05, 0.05, 0.06)))
	var blue := _c(Color(0.16, 0.32, 0.62))
	var loop := [Vector2(-0.054, 0.0), Vector2(-0.086, -0.012), Vector2(-0.110, 0.012), Vector2(-0.096, 0.044), Vector2(-0.064, 0.050)]
	for i in loop.size() - 1:
		stick(n, loop[i], loop[i + 1], 0.003, 0.008, blue, 0.003)


# ---------------------------------------------------------------- weapons

## A length of lead pipe: a taped grip, rust where it's been wet, and the elbow joint still
## screwed to the end. The elbow is what makes it a pipe and not a stick.
static func _pipe(n: Node3D) -> void:
	var lead := _c(Color(0.44, 0.46, 0.50))
	var dark := _c(Color(0.24, 0.25, 0.28))
	var shine := _c(Color(0.74, 0.77, 0.82))
	var rust := _c(Color(0.46, 0.24, 0.12))
	var r := 0.027
	D.cyl(n, r, 0.62, Vector3(0, r, 0), lead, 8, -1.0, Vector3(0, 0, PI / 2))
	D.box(n, Vector3(0.36, 0.003, 0.012), Vector3(0.02, r * 2.0 - 0.001, -0.006), shine)
	for x in [-0.03, 0.17]:
		D.cyl(n, r + 0.002, 0.045, Vector3(x, r, 0), rust, 8, -1.0, Vector3(0, 0, PI / 2))
	# The grip: black cloth tape, wound on
	D.cyl(n, r + 0.004, 0.19, Vector3(-0.215, r, 0), _c(Color(0.10, 0.10, 0.11)), 8, -1.0, Vector3(0, 0, PI / 2))
	for i in 3:
		D.cyl(n, r + 0.0055, 0.012, Vector3(-0.275 + i * 0.06, r, 0), _c(Color(0.24, 0.23, 0.23)), 8, -1.0, Vector3(0, 0, PI / 2))
	D.cyl(n, r + 0.001, 0.014, Vector3(-0.316, r, 0), dark, 8, -1.0, Vector3(0, 0, PI / 2))
	# The joint: a hexagonal collar, then the elbow turning down, threaded at its mouth
	D.cyl(n, r + 0.012, 0.07, Vector3(0.30, r, 0), dark, 6, -1.0, Vector3(0, 0, PI / 2))
	D.box(n, Vector3(0.095, 0.085, 0.085), Vector3(0.37, r, 0.008), lead, Vector3(0, PI / 4, 0))
	D.cyl(n, r + 0.008, 0.11, Vector3(0.37, r, 0.085), lead, 8, -1.0, Vector3(PI / 2, 0, 0))
	D.cyl(n, r + 0.016, 0.03, Vector3(0.37, r, 0.135), dark, 6, -1.0, Vector3(PI / 2, 0, 0))
	D.cyl(n, r - 0.004, 0.012, Vector3(0.37, r, 0.152), _c(Color(0.04, 0.04, 0.05)), 8, -1.0, Vector3(PI / 2, 0, 0))


## The editor's letter opener: a brass blade like a small dagger, a dark wood handle.
static func _letter_opener(n: Node3D) -> void:
	var y := 0.008
	prism(n, _poly([Vector2(0.0, -0.014), Vector2(0.15, -0.011), Vector2(0.205, 0.0), Vector2(0.15, 0.011), Vector2(0.0, 0.014)]),
		0.006, Vector3(0, y, 0), _c(BRASS))
	# The blade's upper bevel catches the lamp
	prism(n, _poly([Vector2(0.004, -0.012), Vector2(0.15, -0.009), Vector2(0.197, 0.0), Vector2(0.004, 0.0)]), 0.002, Vector3(0, y + 0.004, 0), _c(BRASS_LIGHT))
	D.box(n, Vector3(0.014, 0.014, 0.052), Vector3(-0.004, y, 0), _c(BRASS_DARK))
	D.cyl(n, 0.012, 0.092, Vector3(-0.056, y, 0), _c(Color(0.26, 0.13, 0.07)), 6, 0.010, Vector3(0, 0, PI / 2))
	D.box(n, Vector3(0.07, 0.002, 0.005), Vector3(-0.056, y + 0.011, -0.003), _c(Color(0.44, 0.25, 0.14)))
	for x in [-0.03, -0.082]:
		D.cyl(n, 0.0135, 0.007, Vector3(x, y, 0), _c(BRASS), 6, -1.0, Vector3(0, 0, PI / 2))
	D.cyl(n, 0.015, 0.016, Vector3(-0.108, y, 0), _c(BRASS), 6, 0.010, Vector3(0, 0, PI / 2))


## The revolver, lying on its side: barrel, a fat fluted cylinder, the hammer, a walnut grip.
static func _revolver(n: Node3D) -> void:
	var steel := _c(Color(0.30, 0.33, 0.40))
	var dark := _c(Color(0.15, 0.16, 0.20))
	var shine := _c(Color(0.62, 0.67, 0.78))
	var wood := _c(Color(0.40, 0.21, 0.10))
	var y := 0.016
	# The frame: top strap, recoil shield, the bridge under the cylinder
	prism(n, _poly([Vector2(-0.050, -0.030), Vector2(0.050, -0.030), Vector2(0.050, -0.018), Vector2(0.060, -0.018),
		Vector2(0.060, 0.016), Vector2(0.030, 0.022), Vector2(-0.024, 0.024), Vector2(-0.056, 0.008), Vector2(-0.064, -0.014)]),
		0.022, Vector3(0, y, 0), steel)
	# The barrel, its rib and the rod housing under it, and the front sight
	D.cyl(n, 0.0125, 0.15, Vector3(0.135, y, -0.008), steel, 8, -1.0, Vector3(0, 0, PI / 2))
	D.box(n, Vector3(0.15, 0.010, 0.006), Vector3(0.135, y, -0.022), dark)
	D.box(n, Vector3(0.10, 0.012, 0.010), Vector3(0.112, y, 0.008), dark)
	D.box(n, Vector3(0.13, 0.002, 0.005), Vector3(0.135, y + 0.0125, -0.010), shine)
	prism(n, _poly([Vector2(0.192, -0.022), Vector2(0.204, -0.022), Vector2(0.204, -0.036), Vector2(0.198, -0.036)]), 0.006, Vector3(0, y, 0), dark)
	D.cyl(n, 0.0075, 0.004, Vector3(0.211, y, -0.008), _c(Color(0.03, 0.03, 0.04)), 8, -1.0, Vector3(0, 0, PI / 2))
	# The cylinder, prouder than the frame, with three flutes showing
	D.cyl(n, 0.0245, 0.062, Vector3(0.014, y, -0.005), _c(Color(0.46, 0.49, 0.57)), 8, -1.0, Vector3(0, 0, PI / 2))
	for z in [-0.017, -0.005, 0.007]:
		D.box(n, Vector3(0.040, 0.003, 0.0055), Vector3(0.022, y + 0.0235 - absf(z + 0.005) * 0.25, z), dark)
	D.box(n, Vector3(0.050, 0.002, 0.004), Vector3(0.014, y + 0.0245, -0.011), shine)
	# The hammer, cocked back, and the rear sight notch
	prism(n, _poly([Vector2(-0.064, -0.020), Vector2(-0.052, -0.034), Vector2(-0.070, -0.050), Vector2(-0.080, -0.044), Vector2(-0.068, -0.034)]), 0.010, Vector3(0, y, 0), dark)
	# Trigger guard and trigger
	var guard := [Vector2(0.034, 0.022), Vector2(0.030, 0.046), Vector2(0.006, 0.054), Vector2(-0.018, 0.046), Vector2(-0.024, 0.024)]
	for i in guard.size() - 1:
		stick(n, guard[i], guard[i + 1], y, 0.006, steel, 0.012)
	stick(n, Vector2(0.008, 0.024), Vector2(0.002, 0.040), y, 0.005, dark, 0.008)
	# The grip: walnut, swelling to the butt, a brass medallion and a lanyard ring
	prism(n, _poly([Vector2(-0.062, -0.012), Vector2(-0.026, 0.024), Vector2(-0.040, 0.070), Vector2(-0.046, 0.100),
		Vector2(-0.088, 0.104), Vector2(-0.098, 0.088), Vector2(-0.084, 0.040), Vector2(-0.080, 0.006)]), 0.030, Vector3(0, y, 0), wood)
	prism(n, _poly([Vector2(-0.066, 0.004), Vector2(-0.040, 0.026), Vector2(-0.052, 0.066), Vector2(-0.076, 0.050)]), 0.002, Vector3(0, y + 0.016, 0), _c(Color(0.56, 0.32, 0.16)))
	D.cyl(n, 0.0075, 0.034, Vector3(-0.064, y, 0.052), _c(BRASS), 6)
	D.box(n, Vector3(0.046, 0.032, 0.008), Vector3(-0.068, y, 0.104), dark, Vector3(0, 0.1, 0))


# ---------------------------------------------------------------- ammunition

## Loose revolver rounds, side by side on the brown paper they came in: as many as there are,
## up to six, and their box behind them when there are more.
static func _rounds(n: Node3D, have: int) -> void:
	var shown := clampi(have, 1, 6)
	var case_m := _c(Color(0.92, 0.70, 0.22))
	var rim := _c(Color(0.62, 0.44, 0.12))
	var nose := _c(Color(0.58, 0.44, 0.36))
	var shine := _c(Color(1.0, 0.92, 0.58))
	var wide := 0.046 * shown + 0.03
	prism(n, _poly([Vector2(-wide / 2, -0.062), Vector2(wide / 2 - 0.012, -0.066), Vector2(wide / 2, -0.050), Vector2(wide / 2 + 0.004, 0.064), Vector2(-wide / 2 + 0.006, 0.068), Vector2(-wide / 2 - 0.004, 0.050)]),
		0.004, Vector3(0, 0.002, 0), _c(Color(0.42, 0.30, 0.18)))
	for i in shown:
		var x := (i - (shown - 1) / 2.0) * 0.046
		var z := 0.008 * (1 if i % 2 == 0 else -1)
		D.cyl(n, 0.017, 0.058, Vector3(x, 0.021, z + 0.014), case_m, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.cyl(n, 0.020, 0.008, Vector3(x, 0.021, z + 0.046), rim, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.cyl(n, 0.016, 0.016, Vector3(x, 0.021, z - 0.022), nose, 8, 0.013, Vector3(-PI / 2, 0, 0))
		D.cyl(n, 0.013, 0.016, Vector3(x, 0.021, z - 0.038), nose, 8, 0.005, Vector3(-PI / 2, 0, 0))
		D.box(n, Vector3(0.005, 0.002, 0.044), Vector3(x - 0.005, 0.038, z + 0.014), shine)
	if have > 6:
		_card_box(n, Vector3(0, 0, -0.118), Vector3(0.17, 0.06, 0.075), Color(0.62, 0.50, 0.30))


static func _card_box(n: Node3D, at: Vector3, size: Vector3, col: Color) -> void:
	D.box(n, size, at + Vector3(0, size.y / 2, 0), _c(col))
	D.box(n, Vector3(size.x + 0.002, size.y * 0.42, size.z + 0.002), at + Vector3(0, size.y * 0.5, 0), _c(col.lightened(0.45)))
	D.box(n, Vector3(size.x * 0.5, size.y * 0.16, size.z + 0.004), at + Vector3(0, size.y * 0.5, 0), _c(col.darkened(0.55)))


## A full box of cartridges with its lid folded back: you look down on the brass heads in
## their rows. `shells` spills two red shotgun shells beside it; otherwise three loose rounds.
static func _ammo_box(n: Node3D, col: Color, cols: int, rows: int, r: float, shells: bool) -> void:
	var w := 0.150
	var d := 0.100
	var h := 0.055
	D.box(n, Vector3(w, h, d), Vector3(0, h / 2, 0), _c(col))
	# A paper band round it, with the maker's dark block of print
	D.box(n, Vector3(w + 0.003, h * 0.5, d + 0.003), Vector3(0, h * 0.42, 0), _c(Color(0.90, 0.84, 0.66)))
	D.box(n, Vector3(w * 0.42, h * 0.26, d + 0.006), Vector3(-0.016, h * 0.42, 0), _c(col.darkened(0.45)))
	# The open top: a dark tray and the heads of the cartridges standing in it
	D.box(n, Vector3(w - 0.014, 0.004, d - 0.014), Vector3(0, h, 0), _c(Color(0.05, 0.04, 0.04)))
	var head := _c(Color(0.95, 0.74, 0.24))
	var primer := _c(Color(0.52, 0.36, 0.10))
	for cx in cols:
		for rz in rows:
			var x := (cx - (cols - 1) / 2.0) * ((w - 0.03) / cols)
			var z := (rz - (rows - 1) / 2.0) * ((d - 0.03) / rows)
			D.cyl(n, r, 0.006, Vector3(x, h + 0.004, z), head, 8)
			D.cyl(n, r * 0.4, 0.004, Vector3(x, h + 0.008, z), primer, 6)
	# The lid, folded back
	D.box(n, Vector3(w, 0.006, d * 0.8), Vector3(0, h + 0.022, -d / 2 - 0.026), _c(col.lightened(0.12)), Vector3(0.75, 0, 0))
	if shells:
		for p: Vector2 in [Vector2(-0.118, 0.02), Vector2(0.118, -0.01)]:
			D.cyl(n, 0.019, 0.052, Vector3(p.x, 0.019, p.y), _c(Color(0.62, 0.13, 0.10)), 8, -1.0, Vector3(PI / 2, 0, 0))
			D.cyl(n, 0.020, 0.018, Vector3(p.x, 0.019, p.y + 0.034), head, 8, -1.0, Vector3(PI / 2, 0, 0))
	else:
		for i in 3:
			D.cyl(n, 0.0075, 0.03, Vector3(-0.105, 0.0075, -0.024 + i * 0.024), head, 6, -1.0, Vector3(PI / 2, 0.5, 0))


# ---------------------------------------------------------------- healing

## Rolls of gauze, each in a red paper band, its loose end trailing: one for each roll in the
## pack. A roll lies on its side so you see the wound end, which is what says "bandage".
static func _bandages(n: Node3D, rolls: int) -> void:
	var linen := _c(Color(0.93, 0.91, 0.84))
	var shade := _c(Color(0.66, 0.63, 0.56))
	var band := _c(Color(0.72, 0.12, 0.10))
	var r := 0.040
	for k in rolls:
		var x := (k - (rolls - 1) / 2.0) * 0.092
		D.cyl(n, r, 0.075, Vector3(x, r, 0), linen, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.cyl(n, r + 0.002, 0.026, Vector3(x, r, -0.004), band, 8, -1.0, Vector3(PI / 2, 0, 0))
		# The wound end, facing you: darker turns round a card core
		D.cyl(n, r * 0.72, 0.004, Vector3(x, r, 0.038), shade, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.cyl(n, r * 0.46, 0.004, Vector3(x, r, 0.040), linen, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.cyl(n, r * 0.22, 0.004, Vector3(x, r, 0.042), _c(Color(0.30, 0.24, 0.20)), 6, -1.0, Vector3(PI / 2, 0, 0))
	# The loose end of the last roll, trailing off across the floor
	var x1 := (rolls - 1) / 2.0 * 0.092
	D.box(n, Vector3(0.075, 0.004, 0.06), Vector3(x1 + 0.062, 0.002, 0.0), linen, Vector3(0, 0.12, 0))
	D.box(n, Vector3(0.05, 0.004, 0.058), Vector3(x1 + 0.118, 0.002, 0.012), shade, Vector3(0, -0.2, 0))


## The Fellowship's tonic: a green bottle with square shoulders, sealed in red wax that has
## run, and the cream label with the ring on it.
static func _tonic(n: Node3D) -> void:
	var glass := _c(Color(0.14, 0.46, 0.24), 0.12)
	var deep := _c(Color(0.07, 0.26, 0.14), 0.08)
	var wax := _c(Color(0.60, 0.09, 0.07))
	D.cyl(n, 0.030, 0.082, Vector3(0, 0.041, 0), glass, 8)
	D.cyl(n, 0.031, 0.010, Vector3(0, 0.005, 0), deep, 8)
	D.cyl(n, 0.030, 0.022, Vector3(0, 0.093, 0), glass, 8, 0.012)
	D.cyl(n, 0.012, 0.026, Vector3(0, 0.116, 0), deep, 8)
	# Wax over the cork, and two runs of it down the neck
	D.cyl(n, 0.017, 0.022, Vector3(0, 0.138, 0), wax, 8, 0.014)
	D.box(n, Vector3(0.008, 0.026, 0.006), Vector3(0.008, 0.118, 0.012), wax)
	D.box(n, Vector3(0.006, 0.016, 0.006), Vector3(-0.009, 0.124, 0.010), wax)
	# The label, wrapped half round, with the ring and two lines of print
	D.box(n, Vector3(0.046, 0.046, 0.004), Vector3(0, 0.042, 0.0285), _c(Color(0.90, 0.84, 0.64)))
	ring(n, 0.011, 0.006, 0.003, Vector3(0, 0.050, 0.031), _c(Color(0.12, 0.36, 0.20)), 8, Vector3(PI / 2, 0, 0))
	D.box(n, Vector3(0.030, 0.004, 0.002), Vector3(0, 0.030, 0.031), _c(Color(0.30, 0.24, 0.20)))
	# A line of light down the shoulder of the glass
	D.box(n, Vector3(0.005, 0.070, 0.003), Vector3(-0.020, 0.046, 0.022), _c(Color(0.50, 0.86, 0.58), 0.2), Vector3(0, -0.6, 0))


## The Fellowship's iodine: a squat brown bottle, corked, a poison-ridged shoulder and a label
## with one dark band. Brown and squat where the tonic is green and tall.
static func _iodine(n: Node3D) -> void:
	var glass := _c(Color(0.42, 0.20, 0.07), 0.1)
	var deep := _c(Color(0.24, 0.11, 0.04), 0.06)
	D.cyl(n, 0.034, 0.060, Vector3(0, 0.030, 0), glass, 8)
	D.cyl(n, 0.035, 0.008, Vector3(0, 0.004, 0), deep, 8)
	D.cyl(n, 0.034, 0.016, Vector3(0, 0.068, 0), glass, 8, 0.014)
	D.cyl(n, 0.014, 0.018, Vector3(0, 0.085, 0), deep, 8)
	D.cyl(n, 0.017, 0.006, Vector3(0, 0.094, 0), glass, 8)
	D.cyl(n, 0.012, 0.018, Vector3(0, 0.104, 0), _c(Color(0.66, 0.48, 0.28)), 6, 0.014)
	D.box(n, Vector3(0.050, 0.036, 0.004), Vector3(0, 0.032, 0.0325), _c(Color(0.90, 0.86, 0.72)))
	D.box(n, Vector3(0.050, 0.008, 0.005), Vector3(0, 0.042, 0.0328), _c(Color(0.24, 0.11, 0.04)))
	D.box(n, Vector3(0.030, 0.004, 0.005), Vector3(0, 0.026, 0.0328), _c(Color(0.30, 0.24, 0.20)))
	D.box(n, Vector3(0.005, 0.048, 0.003), Vector3(-0.024, 0.034, 0.024), _c(Color(0.80, 0.52, 0.26), 0.2), Vector3(0, -0.6, 0))


## The Stringer's flashgun, lying on its back: the battery case for a handle, a bright dished pan with
## the bulb in the middle of it, and a red button under the thumb.
static func _flashgun(n: Node3D) -> void:
	var dark := _c(Color(0.16, 0.16, 0.18))
	var steel := _c(Color(0.62, 0.64, 0.68))
	D.cyl(n, 0.020, 0.150, Vector3(-0.070, 0.022, 0), dark, 8, -1.0, Vector3(0, 0, PI / 2))
	D.cyl(n, 0.022, 0.014, Vector3(-0.146, 0.022, 0), steel, 8, -1.0, Vector3(0, 0, PI / 2))
	D.cyl(n, 0.022, 0.010, Vector3(0.002, 0.022, 0), steel, 8, -1.0, Vector3(0, 0, PI / 2))
	D.box(n, Vector3(0.050, 0.020, 0.030), Vector3(0.024, 0.018, 0), dark)
	D.cyl(n, 0.030, 0.016, Vector3(0.078, 0.014, 0), dark, 10, 0.064)
	D.cyl(n, 0.064, 0.010, Vector3(0.078, 0.026, 0), steel, 12)
	D.cyl(n, 0.054, 0.004, Vector3(0.078, 0.032, 0), _c(Color(0.86, 0.88, 0.92), 0.25), 12)
	D.cyl(n, 0.016, 0.026, Vector3(0.078, 0.044, 0), _c(Color(0.66, 0.80, 0.92), 0.35), 8, 0.010)
	D.box(n, Vector3(0.012, 0.006, 0.012), Vector3(-0.030, 0.044, 0), _c(Color(0.66, 0.10, 0.08)))


## A field dressing: a thick folded pad, the iodine soaked brown through the middle of it,
## tied both ways with strips of gauze and knotted on top.
static func _field_dressing(n: Node3D) -> void:
	var linen := _c(Color(0.92, 0.88, 0.76))
	var shade := _c(Color(0.68, 0.63, 0.52))
	D.box(n, Vector3(0.13, 0.034, 0.095), Vector3(0, 0.017, 0), linen)
	D.box(n, Vector3(0.132, 0.006, 0.097), Vector3(0, 0.012, 0), shade)
	prism(n, _poly([Vector2(-0.036, -0.028), Vector2(0.020, -0.034), Vector2(0.044, -0.008), Vector2(0.030, 0.030), Vector2(-0.020, 0.034), Vector2(-0.046, 0.006)]),
		0.003, Vector3(0, 0.0355, 0), _c(Color(0.52, 0.26, 0.08)))
	D.box(n, Vector3(0.020, 0.040, 0.099), Vector3(-0.030, 0.019, 0), shade)
	D.box(n, Vector3(0.134, 0.040, 0.018), Vector3(0, 0.019, 0.012), shade)
	D.box(n, Vector3(0.026, 0.012, 0.024), Vector3(-0.030, 0.043, 0.012), linen, Vector3(0, 0.5, 0))
	D.box(n, Vector3(0.040, 0.004, 0.012), Vector3(-0.056, 0.041, 0.030), linen, Vector3(0, 0.7, 0))


# ---------------------------------------------------------------- more weapons

## The fire axe: a long ash handle, the head painted red, its bit ground bright, a pick behind.
static func _fire_axe(n: Node3D) -> void:
	var wood := _c(Color(0.66, 0.50, 0.28))
	var y := 0.02
	prism(n, _poly([Vector2(-0.40, -0.026), Vector2(-0.34, -0.018), Vector2(0.36, -0.020), Vector2(0.36, 0.020),
		Vector2(-0.30, 0.018), Vector2(-0.36, 0.030), Vector2(-0.41, 0.022)]), 0.030, Vector3(0, y, 0), wood)
	D.box(n, Vector3(0.44, 0.002, 0.006), Vector3(0.02, y + 0.016, -0.004), _c(Color(0.84, 0.70, 0.46)))
	D.box(n, Vector3(0.10, 0.032, 0.040), Vector3(-0.30, y, 0.002), _c(Color(0.16, 0.14, 0.13)))
	# The head: red paint, the bit flaring down to a ground steel edge, a short pick behind
	var red := _c(Color(0.70, 0.11, 0.08))
	prism(n, _poly([Vector2(0.27, -0.034), Vector2(0.39, -0.034), Vector2(0.39, 0.030), Vector2(0.43, 0.150),
		Vector2(0.23, 0.150), Vector2(0.28, 0.030)]), 0.040, Vector3(0, y, 0), red)
	prism(n, _poly([Vector2(0.23, 0.150), Vector2(0.43, 0.150), Vector2(0.445, 0.186), Vector2(0.215, 0.186)]), 0.034, Vector3(0, y, 0), _c(Color(0.80, 0.83, 0.88)))
	prism(n, _poly([Vector2(0.30, -0.034), Vector2(0.36, -0.034), Vector2(0.345, -0.100), Vector2(0.315, -0.100)]), 0.034, Vector3(0, y, 0), _c(Color(0.46, 0.48, 0.53)))
	D.box(n, Vector3(0.10, 0.002, 0.012), Vector3(0.33, y + 0.021, 0.06), _c(Color(0.90, 0.30, 0.22)))


## Dracula's Sword: a cavalry sabre, the blade curving a little toward the point and blackened
## with age but for its edge, a brass knuckle-bow, a black grip bound in wire, a round pommel.
static func _sabre(n: Node3D) -> void:
	var y := 0.012
	var black := _c(Color(0.14, 0.14, 0.16))
	prism(n, _poly([Vector2(-0.12, -0.016), Vector2(0.20, -0.016), Vector2(0.40, -0.006), Vector2(0.50, 0.018),
		Vector2(0.38, 0.008), Vector2(0.18, 0.010), Vector2(-0.12, 0.010)]), 0.008, Vector3(0, y, 0), black)
	# The ground edge catches the light all the way to the point
	prism(n, _poly([Vector2(-0.10, -0.018), Vector2(0.20, -0.018), Vector2(0.40, -0.008), Vector2(0.50, 0.018),
		Vector2(0.40, -0.002), Vector2(0.20, -0.010), Vector2(-0.10, -0.010)]), 0.004, Vector3(0, y + 0.004, 0), _c(Color(0.82, 0.84, 0.88)))
	# A fuller down the flat, and the stamp on the guard
	D.box(n, Vector3(0.26, 0.002, 0.004), Vector3(0.05, y + 0.005, 0.0), _c(Color(0.30, 0.30, 0.34)))
	D.box(n, Vector3(0.016, 0.016, 0.075), Vector3(-0.128, y, -0.004), _c(BRASS))
	prism(n, _poly([Vector2(-0.136, 0.030), Vector2(-0.250, 0.040), Vector2(-0.262, 0.030), Vector2(-0.144, 0.020)]), 0.010, Vector3(0, y, 0), _c(BRASS_DARK))
	D.box(n, Vector3(0.006, 0.010, 0.020), Vector3(-0.128, y + 0.009, -0.016), _c(BRASS_LIGHT))
	D.cyl(n, 0.012, 0.11, Vector3(-0.190, y, 0), _c(Color(0.08, 0.07, 0.07)), 6, 0.010, Vector3(0, 0, PI / 2))
	for x in [-0.165, -0.19, -0.215]:
		D.cyl(n, 0.0125, 0.004, Vector3(x, y, 0), _c(BRASS_DARK), 6, -1.0, Vector3(0, 0, PI / 2))
	D.cyl(n, 0.016, 0.018, Vector3(-0.252, y, 0), _c(BRASS), 8, 0.012, Vector3(0, 0, PI / 2))


## The tower clock's minute hand: black iron longer than your arm, a pierced lozenge before
## the point, the brass boss it turned on, and the counterweight tail behind.
static func _clock_hand(n: Node3D) -> void:
	var iron := _c(Color(0.20, 0.20, 0.23))
	var edge := _c(Color(0.44, 0.45, 0.50))
	var y := 0.012
	prism(n, _poly([Vector2(-0.34, -0.026), Vector2(0.20, -0.012), Vector2(0.20, 0.012), Vector2(-0.34, 0.026)]), 0.018, Vector3(0, y, 0), iron)
	D.box(n, Vector3(0.50, 0.002, 0.005), Vector3(-0.07, y + 0.010, -0.006), edge)
	ring(n, 0.078, 0.040, 0.018, Vector3(0.27, y, 0), iron, 4)
	prism(n, _poly([Vector2(0.33, -0.022), Vector2(0.52, 0.0), Vector2(0.33, 0.022)]), 0.018, Vector3(0, y, 0), iron)
	prism(n, _poly([Vector2(0.34, -0.010), Vector2(0.49, 0.0), Vector2(0.34, 0.0)]), 0.002, Vector3(0, y + 0.010, 0), edge)
	ring(n, 0.062, 0.022, 0.026, Vector3(-0.39, 0.013, 0), _c(BRASS), 8)
	ring(n, 0.062, 0.052, 0.028, Vector3(-0.39, 0.014, 0), _c(BRASS_LIGHT), 8)
	prism(n, _poly([Vector2(-0.44, -0.030), Vector2(-0.57, -0.052), Vector2(-0.53, 0.0), Vector2(-0.57, 0.052), Vector2(-0.44, 0.030)]), 0.018, Vector3(0, y, 0), iron)


## The gatekeeper's shotgun on its side: two long barrels, the action and its two hammers, a
## plain walnut stock dropping to a brass butt plate.
static func _shotgun(n: Node3D) -> void:
	var blued := _c(Color(0.22, 0.25, 0.32))
	var dark := _c(Color(0.12, 0.13, 0.17))
	var shine := _c(Color(0.56, 0.62, 0.74))
	var wood := _c(Color(0.42, 0.23, 0.11))
	var grain := _c(Color(0.58, 0.34, 0.17))
	var y := 0.030
	for by in [0.014, 0.046]:
		D.cyl(n, 0.017, 0.50, Vector3(0.25, by, -0.012), blued, 8, -1.0, Vector3(0, 0, PI / 2))
		D.cyl(n, 0.011, 0.004, Vector3(0.501, by, -0.012), _c(Color(0.03, 0.03, 0.04)), 8, -1.0, Vector3(0, 0, PI / 2))
	D.box(n, Vector3(0.50, 0.012, 0.010), Vector3(0.25, y, -0.030), dark)
	D.box(n, Vector3(0.44, 0.002, 0.006), Vector3(0.25, 0.064, -0.014), shine)
	D.box(n, Vector3(0.010, 0.010, 0.012), Vector3(0.49, y, -0.040), _c(BRASS))
	# The fore-end under the barrels, and the action
	prism(n, _poly([Vector2(0.02, 0.002), Vector2(0.22, 0.002), Vector2(0.20, 0.030), Vector2(0.02, 0.036)]), 0.046, Vector3(0, y, 0), wood)
	prism(n, _poly([Vector2(-0.11, -0.036), Vector2(0.02, -0.036), Vector2(0.02, 0.038), Vector2(-0.06, 0.042), Vector2(-0.11, 0.030)]), 0.056, Vector3(0, y, 0), blued)
	D.box(n, Vector3(0.09, 0.002, 0.008), Vector3(-0.045, y + 0.029, -0.022), shine)
	for hy in [0.016, 0.044]:
		prism(n, _poly([Vector2(-0.100, -0.036), Vector2(-0.084, -0.036), Vector2(-0.098, -0.064), Vector2(-0.116, -0.058)]), 0.012, Vector3(0, hy, 0), dark)
	var guard := [Vector2(-0.02, 0.040), Vector2(-0.03, 0.066), Vector2(-0.07, 0.072), Vector2(-0.10, 0.050)]
	for i in guard.size() - 1:
		stick(n, guard[i], guard[i + 1], y, 0.006, dark, 0.014)
	stick(n, Vector2(-0.05, 0.042), Vector2(-0.058, 0.060), y, 0.005, dark, 0.008)
	# The stock
	prism(n, _poly([Vector2(-0.11, -0.030), Vector2(-0.11, 0.032), Vector2(-0.17, 0.052), Vector2(-0.40, 0.124),
		Vector2(-0.42, 0.040), Vector2(-0.20, -0.012)]), 0.044, Vector3(0, y, 0), wood)
	prism(n, _poly([Vector2(-0.16, 0.004), Vector2(-0.19, 0.040), Vector2(-0.37, 0.094), Vector2(-0.38, 0.056)]), 0.002, Vector3(0, y + 0.023, 0), grain)
	prism(n, _poly([Vector2(-0.40, 0.126), Vector2(-0.42, 0.038), Vector2(-0.434, 0.040), Vector2(-0.414, 0.130)]), 0.048, Vector3(0, y, 0), _c(BRASS))


## Loose shotgun shells: fat red paper hulls on brass heads, as many as there are up to six,
## and their box behind them when there are more.
static func _shells(n: Node3D, have: int) -> void:
	var shown := clampi(have, 1, 6)
	var hull := _c(Color(0.64, 0.12, 0.09))
	var crimp := _c(Color(0.40, 0.07, 0.06))
	var head := _c(Color(0.92, 0.72, 0.24))
	for i in shown:
		var x := (i - (shown - 1) / 2.0) * 0.046
		var z := 0.008 * (1 if i % 2 == 0 else -1)
		D.cyl(n, 0.019, 0.054, Vector3(x, 0.020, z), hull, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.cyl(n, 0.020, 0.018, Vector3(x, 0.020, z + 0.035), head, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.cyl(n, 0.014, 0.004, Vector3(x, 0.020, z - 0.028), crimp, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.box(n, Vector3(0.005, 0.002, 0.040), Vector3(x - 0.006, 0.039, z), _c(Color(0.92, 0.36, 0.28)))
	if have > 6:
		_card_box(n, Vector3(0, 0, -0.105), Vector3(0.15, 0.06, 0.08), Color(0.50, 0.10, 0.09))


# ---------------------------------------------------------------- tools and oddments

## A tin of lamp oil: a green can with a screw spout on one shoulder, a wire handle, and a
## label with a flame on it.
static func _lamp_oil(n: Node3D) -> void:
	var tin := _c(Color(0.24, 0.40, 0.24))
	var dark := _c(Color(0.13, 0.24, 0.14))
	D.box(n, Vector3(0.12, 0.15, 0.075), Vector3(0, 0.075, 0), tin)
	D.box(n, Vector3(0.124, 0.010, 0.079), Vector3(0, 0.005, 0), dark)
	D.box(n, Vector3(0.124, 0.010, 0.079), Vector3(0, 0.148, 0), dark)
	D.box(n, Vector3(0.084, 0.080, 0.004), Vector3(0, 0.074, 0.038), _c(Color(0.90, 0.84, 0.64)))
	prism(n, _poly([Vector2(0.0, -0.030), Vector2(0.018, -0.004), Vector2(0.012, 0.022), Vector2(-0.012, 0.022), Vector2(-0.018, -0.004)]),
		0.003, Vector3(0, 0.074, 0.041), _c(Color(0.92, 0.46, 0.10), 0.2), Vector3(PI / 2, 0, 0))
	D.box(n, Vector3(0.060, 0.006, 0.003), Vector3(0, 0.042, 0.041), _c(Color(0.30, 0.24, 0.20)))
	# The spout, cocked off one shoulder, with its brass cap, and the wire handle
	D.cyl(n, 0.016, 0.050, Vector3(0.040, 0.172, 0), _c(BRASS_DARK), 6, 0.009, Vector3(0, 0, -0.45))
	D.cyl(n, 0.011, 0.014, Vector3(0.054, 0.198, 0), _c(BRASS), 6, -1.0, Vector3(0, 0, -0.45))
	var wire := _c(Color(0.62, 0.64, 0.68))
	D.box(n, Vector3(0.006, 0.030, 0.006), Vector3(-0.050, 0.166, 0), wire)
	D.box(n, Vector3(0.006, 0.030, 0.006), Vector3(0.004, 0.166, 0), wire)
	D.box(n, Vector3(0.060, 0.006, 0.006), Vector3(-0.023, 0.182, 0), wire)
	D.box(n, Vector3(0.006, 0.110, 0.004), Vector3(-0.046, 0.076, 0.038), _c(Color(0.44, 0.66, 0.42)))


## Friction tape: a fat roll of black cloth tape on a card core, a loose end peeled off it.
static func _tape(n: Node3D) -> void:
	var black := _c(Color(0.09, 0.09, 0.10))
	ring(n, 0.050, 0.024, 0.030, Vector3(0, 0.015, 0), black, 10)
	ring(n, 0.050, 0.044, 0.032, Vector3(0, 0.016, 0), _c(Color(0.24, 0.24, 0.26)), 10)
	ring(n, 0.026, 0.019, 0.034, Vector3(0, 0.017, 0), _c(Color(0.70, 0.56, 0.36)), 10)
	prism(n, _poly([Vector2(0.030, 0.038), Vector2(0.092, 0.044), Vector2(0.098, 0.070), Vector2(0.040, 0.062)]), 0.003, Vector3(0, 0.0015, 0), black)
	prism(n, _poly([Vector2(0.092, 0.044), Vector2(0.104, 0.046), Vector2(0.108, 0.070), Vector2(0.098, 0.070)]), 0.004, Vector3(0, 0.002, 0), _c(Color(0.30, 0.30, 0.32)))


## The satchel, lying flat: canvas, the flap over it with the Perennial ring stencilled on,
## two buckled straps and the shoulder strap looped beside it.
static func _satchel(n: Node3D) -> void:
	var canvas := _c(Color(0.46, 0.42, 0.28))
	var flap := _c(Color(0.56, 0.52, 0.36))
	var leather := _c(Color(0.34, 0.19, 0.09))
	D.box(n, Vector3(0.25, 0.07, 0.17), Vector3(0, 0.035, 0), canvas)
	D.box(n, Vector3(0.254, 0.012, 0.174), Vector3(0, 0.006, 0), _c(Color(0.30, 0.27, 0.18)))
	prism(n, _poly([Vector2(-0.128, -0.088), Vector2(0.128, -0.088), Vector2(0.128, 0.030), Vector2(0.100, 0.052), Vector2(-0.100, 0.052), Vector2(-0.128, 0.030)]),
		0.014, Vector3(0, 0.076, 0), flap)
	ring(n, 0.028, 0.017, 0.004, Vector3(0, 0.085, -0.028), _c(Color(0.18, 0.40, 0.24)), 10)
	for x in [-0.075, 0.075]:
		D.box(n, Vector3(0.024, 0.016, 0.150), Vector3(x, 0.078, 0.004), leather)
		D.box(n, Vector3(0.034, 0.020, 0.018), Vector3(x, 0.080, 0.060), _c(BRASS))
		D.box(n, Vector3(0.014, 0.022, 0.008), Vector3(x, 0.080, 0.060), _c(BRASS_DARK))
	var loop := [Vector2(-0.125, -0.06), Vector2(-0.19, -0.10), Vector2(-0.23, -0.02), Vector2(-0.20, 0.08), Vector2(-0.13, 0.07)]
	for i in loop.size() - 1:
		stick(n, loop[i], loop[i + 1], 0.006, 0.026, leather, 0.010)


## The bandana (overturned.gd), lying where it was dropped: a red band folded over on itself, the
## knot, and two tails.
static func _bandana(n: Node3D) -> void:
	var red := _c(Color(0.74, 0.07, 0.06))
	var fold := _c(Color(0.52, 0.04, 0.05))
	prism(n, _poly([Vector2(-0.150, -0.030), Vector2(-0.060, -0.052), Vector2(0.050, -0.050), Vector2(0.130, -0.024), Vector2(0.126, 0.018), Vector2(0.040, -0.006), Vector2(-0.060, -0.008), Vector2(-0.146, 0.014)]),
		0.020, Vector3(0, 0.012, -0.01), red)
	prism(n, _poly([Vector2(-0.140, 0.004), Vector2(-0.050, -0.016), Vector2(0.040, -0.014), Vector2(0.122, 0.010), Vector2(0.120, 0.024), Vector2(0.040, 0.002), Vector2(-0.050, 0.000), Vector2(-0.138, 0.022)]),
		0.012, Vector3(0, 0.016, 0.0), fold)
	D.box(n, Vector3(0.034, 0.030, 0.040), Vector3(0.135, 0.018, -0.002), fold, Vector3(0, 0.3, 0))
	prism(n, _poly([Vector2(0.140, -0.014), Vector2(0.230, -0.075), Vector2(0.262, -0.060), Vector2(0.244, -0.040), Vector2(0.150, 0.006)]), 0.008, Vector3(0, 0.010, 0), red)
	prism(n, _poly([Vector2(0.138, 0.000), Vector2(0.220, 0.050), Vector2(0.206, 0.078), Vector2(0.186, 0.070), Vector2(0.126, 0.016)]), 0.008, Vector3(0, 0.014, 0), red)
	D.box(n, Vector3(0.030, 0.002, 0.012), Vector3(-0.110, 0.0235, -0.018), _c(Color(0.12, 0.05, 0.06)), Vector3(0, 0.2, 0))   # the number inked on it


## The Keeper's plate (keeper.gd), on its back, the way it falls: black iron,
## silver along every edge.
static func _plate(on: Node3D) -> void:
	var n := Node3D.new()
	on.add_child(n)
	n.rotation.x = -PI / 2
	n.position = Vector3(0, 0.078, 0.16)
	var black := _c(Color(0.17, 0.17, 0.21))
	var dark := _c(Color(0.09, 0.09, 0.12))
	var silver := _c(Color(0.80, 0.83, 0.90))
	var up := Vector3(PI / 2, 0, 0)   # prisms lie on the floor; this stands them up
	prism(n, _poly([Vector2(-0.105, -0.02), Vector2(0.105, -0.02), Vector2(0.150, -0.18), Vector2(0.135, -0.29), Vector2(0.060, -0.315), Vector2(0.040, -0.285), Vector2(-0.040, -0.285), Vector2(-0.060, -0.315), Vector2(-0.135, -0.29), Vector2(-0.150, -0.18)]),
		0.13, Vector3(0, 0, 0), black, up)
	prism(n, _poly([Vector2(-0.078, -0.05), Vector2(0.078, -0.05), Vector2(0.112, -0.18), Vector2(0.095, -0.26), Vector2(-0.095, -0.26), Vector2(-0.112, -0.18)]), 0.03, Vector3(0, 0, 0.075), black, up)
	D.box(n, Vector3(0.215, 0.018, 0.140), Vector3(0, 0.026, 0), silver)
	D.box(n, Vector3(0.016, 0.200, 0.014), Vector3(0, 0.155, 0.094), silver)
	for s: float in [-1.0, 1.0]:
		D.box(n, Vector3(0.090, 0.016, 0.012), Vector3(s * 0.045, 0.232, 0.092), silver, Vector3(0, 0, s * 0.45))
		for i in 3:
			D.box(n, Vector3(0.125 - i * 0.012, 0.050, 0.150 - i * 0.012), Vector3(s * (0.185 + i * 0.012), 0.285 - i * 0.050, 0), black if i % 2 == 0 else dark, Vector3(0, 0, -s * (0.22 + i * 0.10)))
			D.box(n, Vector3(0.130 - i * 0.012, 0.012, 0.156 - i * 0.012), Vector3(s * (0.182 + i * 0.012), 0.262 - i * 0.050, 0), silver, Vector3(0, 0, -s * (0.22 + i * 0.10)))
	D.cyl(n, 0.062, 0.045, Vector3(0, 0.318, 0), dark, 8, 0.052)


## The revolver's hammer spring: a stiff steel coil, oiled, on the scrap of rag it came in.
static func _spring(n: Node3D) -> void:
	prism(n, _poly([Vector2(-0.075, -0.050), Vector2(0.060, -0.058), Vector2(0.080, -0.020), Vector2(0.070, 0.052), Vector2(-0.050, 0.058), Vector2(-0.082, 0.020)]),
		0.004, Vector3(0, 0.002, 0), _c(Color(0.46, 0.40, 0.32)))
	prism(n, _poly([Vector2(-0.030, -0.020), Vector2(0.030, -0.026), Vector2(0.040, 0.018), Vector2(-0.020, 0.028)]), 0.002, Vector3(0, 0.0045, 0), _c(Color(0.26, 0.22, 0.17)))
	var steel := _c(Color(0.66, 0.69, 0.76))
	var dark := _c(Color(0.34, 0.36, 0.42))
	for i in 7:
		ring(n, 0.024, 0.016, 0.007, Vector3(-0.042 + i * 0.014, 0.028, 0), steel if i % 2 == 0 else dark, 8, Vector3(0, 0.22, PI / 2))
	D.box(n, Vector3(0.020, 0.006, 0.006), Vector3(-0.058, 0.010, 0.012), steel)
	D.box(n, Vector3(0.020, 0.006, 0.006), Vector3(0.056, 0.046, -0.010), steel)


## One of the three seals: a heavy disc with a raised rim and its sign sunk in the face. Brass
## for the Word (three lines of text), red wax for Blood (a drop), ivory for Bone (a bone).
static func _seal(n: Node3D, item: String) -> void:
	var face := Color(0.80, 0.60, 0.22)
	if item == "seal_blood":
		face = Color(0.62, 0.09, 0.07)
	elif item == "seal_bone":
		face = Color(0.88, 0.84, 0.70)
	var sunk := _c(face.darkened(0.72))
	D.cyl(n, 0.074, 0.018, Vector3(0, 0.009, 0), _c(face.darkened(0.25)), 10)
	D.cyl(n, 0.060, 0.004, Vector3(0, 0.020, 0), _c(face), 10)
	ring(n, 0.074, 0.060, 0.008, Vector3(0, 0.022, 0), _c(face.lightened(0.25)), 10)
	var y := 0.0235
	match item:
		"seal_blood":
			prism(n, _poly([Vector2(0.0, -0.040), Vector2(0.022, -0.004), Vector2(0.024, 0.016), Vector2(0.012, 0.032), Vector2(-0.012, 0.032), Vector2(-0.024, 0.016), Vector2(-0.022, -0.004)]),
				0.003, Vector3(0, y, 0), sunk)
		"seal_bone":
			stick(n, Vector2(-0.026, 0.020), Vector2(0.026, -0.020), y, 0.012, sunk, 0.003)
			for e: Vector2 in [Vector2(-0.034, 0.016), Vector2(-0.024, 0.030), Vector2(0.034, -0.016), Vector2(0.024, -0.030)]:
				D.cyl(n, 0.009, 0.003, Vector3(e.x, y, e.y), sunk, 6)
		_:
			for i in 3:
				D.box(n, Vector3(0.064 - absf(i - 1) * 0.016, 0.003, 0.008), Vector3(0, y, -0.020 + i * 0.020), sunk)


## A typewriter ribbon: a tin spool with its three holes, the ribbon wound on it, and a tail
## of it, black over red, run out to one side.
static func _ribbon(n: Node3D) -> void:
	var tin := _c(Color(0.62, 0.64, 0.70))
	D.cyl(n, 0.050, 0.004, Vector3(0, 0.002, 0), _c(Color(0.36, 0.38, 0.44)), 10)
	D.cyl(n, 0.042, 0.018, Vector3(0, 0.013, 0), _c(Color(0.07, 0.07, 0.09)), 10)
	ring(n, 0.050, 0.014, 0.004, Vector3(0, 0.024, 0), tin, 10)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		D.cyl(n, 0.011, 0.005, Vector3(cos(a) * 0.031, 0.0245, sin(a) * 0.031), _c(Color(0.05, 0.05, 0.07)), 6)
	D.cyl(n, 0.008, 0.008, Vector3(0, 0.026, 0), _c(BRASS), 6)
	prism(n, _poly([Vector2(0.030, 0.030), Vector2(0.110, 0.052), Vector2(0.106, 0.066), Vector2(0.024, 0.042)]), 0.003, Vector3(0, 0.0015, 0), _c(Color(0.07, 0.07, 0.09)))
	prism(n, _poly([Vector2(0.024, 0.042), Vector2(0.106, 0.066), Vector2(0.102, 0.080), Vector2(0.018, 0.054)]), 0.003, Vector3(0, 0.0015, 0), _c(Color(0.62, 0.10, 0.08)))


## The observer's lenses: round wire spectacles with amber glass, their arms folded behind.
static func _lenses(n: Node3D) -> void:
	var wire := _c(Color(0.56, 0.52, 0.44))
	var amber := _c(Color(0.95, 0.62, 0.16), 0.2)
	for x in [-0.040, 0.040]:
		D.cyl(n, 0.027, 0.004, Vector3(x, 0.006, 0), amber, 8)
		ring(n, 0.033, 0.026, 0.008, Vector3(x, 0.006, 0), wire, 8)
		D.box(n, Vector3(0.010, 0.002, 0.022), Vector3(x - 0.008, 0.0085, -0.004), _c(Color(1.0, 0.86, 0.50), 0.2), Vector3(0, 0.5, 0))
	stick(n, Vector2(-0.012, -0.010), Vector2(0.012, -0.010), 0.006, 0.006, wire)
	for sx in [-1.0, 1.0]:
		stick(n, Vector2(sx * 0.070, -0.006), Vector2(sx * 0.082, -0.016), 0.006, 0.006, wire)
		stick(n, Vector2(sx * 0.082, -0.016), Vector2(sx * 0.050, -0.090), 0.006, 0.006, wire)
		stick(n, Vector2(sx * 0.050, -0.090), Vector2(sx * 0.036, -0.100), 0.006, 0.007, _c(Color(0.24, 0.16, 0.10)))


## The pocket hymnal: a small red book, its pages yellowed, the ring in gold on the cover and
## a ribbon marking a page.
static func _hymnal(n: Node3D) -> void:
	var cover := _c(Color(0.44, 0.09, 0.08))
	D.box(n, Vector3(0.112, 0.006, 0.160), Vector3(0, 0.003, 0), cover)
	D.box(n, Vector3(0.100, 0.022, 0.150), Vector3(0.004, 0.017, 0), _c(Color(0.86, 0.80, 0.62)))
	D.box(n, Vector3(0.112, 0.006, 0.160), Vector3(0, 0.031, 0), cover)
	D.box(n, Vector3(0.014, 0.034, 0.160), Vector3(-0.052, 0.017, 0), _c(Color(0.28, 0.05, 0.05)))
	ring(n, 0.024, 0.015, 0.003, Vector3(0.006, 0.035, -0.024), _c(Color(0.92, 0.74, 0.28)), 10)
	D.box(n, Vector3(0.056, 0.003, 0.006), Vector3(0.006, 0.035, 0.026), _c(Color(0.92, 0.74, 0.28)))
	D.box(n, Vector3(0.040, 0.003, 0.005), Vector3(0.006, 0.035, 0.038), _c(Color(0.92, 0.74, 0.28)))
	D.box(n, Vector3(0.010, 0.002, 0.034), Vector3(0.024, 0.018, 0.094), _c(Color(0.16, 0.36, 0.22)))


## The bellringer's note: one sheet folded in four and opened again, a few lines in pencil.
static func _note(n: Node3D) -> void:
	_sheet(n, Vector3(0, 0.003, 0), 0.35, Vector2(0.11, 0.12), 4, Color(0.86, 0.80, 0.64))
	D.box(n, Vector3(0.11, 0.0015, 0.002), Vector3(0, 0.0062, 0), _c(Color(0.62, 0.56, 0.42)), Vector3(0, 0.35, 0))


## A lead: two typed pages held by a paper clip.
static func _pages(n: Node3D) -> void:
	_sheet(n, Vector3(0.012, 0.002, 0.010), 0.22, Vector2(0.20, 0.26), 0, Color(0.74, 0.70, 0.58))
	_sheet(n, Vector3(-0.008, 0.006, -0.006), 0.0, Vector2(0.20, 0.26), 8, Color(0.90, 0.86, 0.74))
	var clip := _c(Color(0.66, 0.68, 0.74))
	D.box(n, Vector3(0.012, 0.004, 0.050), Vector3(-0.070, 0.010, -0.116), clip)
	D.box(n, Vector3(0.012, 0.004, 0.036), Vector3(-0.054, 0.010, -0.122), clip)
	D.box(n, Vector3(0.028, 0.004, 0.008), Vector3(-0.062, 0.010, -0.138), clip)


static func _sheet(n: Node3D, at: Vector3, turn: float, size: Vector2, lines: int, col: Color) -> void:
	var page := Node3D.new()
	page.position = at
	page.rotation = Vector3(0, turn, 0)
	n.add_child(page)
	D.box(page, Vector3(size.x, 0.004, size.y), Vector3.ZERO, _c(col))
	for i in lines:
		var w := size.x * (0.72 if i % 3 != 2 else 0.46)
		D.box(page, Vector3(w, 0.001, size.y * 0.035), Vector3(-(size.x * 0.78 - w) / 2.0, 0.0026, -size.y * 0.36 + i * size.y * 0.72 / maxi(lines - 1, 1)), _c(Color(0.22, 0.19, 0.18)))

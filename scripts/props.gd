## Furniture and props, looks only. Each builder draws a thing inside the footprint its collision
## box in main.gd already has, so where you can walk and what the cameras see don't change.
## "front" is the unit vector pointing out of a thing's front.
extends RefCounted

const D := preload("res://scripts/dressing.gd")
const W := preload("res://scripts/lettering.gd")


static func _m(key: String, tile := Vector2(1, 1)) -> StandardMaterial3D:
	return D.mat(key, tile)


## The front of a thing as a yaw, for decals and rotated parts.
static func _yaw(front: Vector3) -> float:
	return D.yaw_to(front)


# ---------------------------------------------------------------- tables and chairs

## A table with its top at size.y. kind: wood, wood_dark, wood_light, steel, cloth.
static func table(p: Node3D, pos: Vector3, size: Vector3, kind := "wood") -> void:
	var steel := kind == "steel"
	var top_m := _m("steel") if steel else _m("wood_dark" if kind == "cloth" else kind)
	var leg_m := _m("steel_dark") if steel else top_m
	var t := 0.04 if steel else 0.07
	D.box(p, Vector3(size.x, t, size.z), pos + Vector3(0, size.y - t / 2, 0), top_m)
	var lx := size.x / 2 - 0.07
	var lz := size.z / 2 - 0.07
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var leg := Vector3(sx * lx, (size.y - t) / 2, sz * lz)
			if steel:
				D.box(p, Vector3(0.04, size.y - t, 0.04), pos + leg, leg_m)
			else:
				D.box(p, Vector3(0.07, size.y - t, 0.07), pos + leg, leg_m)
				D.box(p, Vector3(0.09, 0.12, 0.09), pos + Vector3(leg.x, size.y - t - 0.14, leg.z), leg_m)
	if steel:
		# a lower shelf
		D.box(p, Vector3(size.x - 0.1, 0.03, size.z - 0.1), pos + Vector3(0, 0.18, 0), leg_m)
	else:
		# the apron under the top
		D.box(p, Vector3(size.x - 0.12, 0.1, 0.03), pos + Vector3(0, size.y - t - 0.05, lz), top_m)
		D.box(p, Vector3(size.x - 0.12, 0.1, 0.03), pos + Vector3(0, size.y - t - 0.05, -lz), top_m)
		D.box(p, Vector3(0.03, 0.1, size.z - 0.12), pos + Vector3(lx, size.y - t - 0.05, 0), top_m)
		D.box(p, Vector3(0.03, 0.1, size.z - 0.12), pos + Vector3(-lx, size.y - t - 0.05, 0), top_m)
	if kind == "cloth":
		D.box(p, Vector3(size.x + 0.04, 0.3, size.z + 0.04), pos + Vector3(0, size.y - 0.13, 0), _m("linen"))


## A chair in its own space (main.gd already turned and tipped `c`): back at +z.
static func chair(c: Node3D, kind := "wood") -> void:
	var steel := kind == "steel"
	var frame := _m("steel_dark") if steel else _m("wood" if kind == "velvet" else kind)
	for sx: float in [-0.19, 0.19]:
		D.box(c, Vector3(0.045, 0.45, 0.045), Vector3(sx, 0.225, -0.19), frame)
		D.box(c, Vector3(0.045, 0.98, 0.045), Vector3(sx, 0.49, 0.19), frame)
	D.box(c, Vector3(0.44, 0.05, 0.44), Vector3(0, 0.45, 0), frame)
	if kind == "velvet":
		D.box(c, Vector3(0.4, 0.06, 0.4), Vector3(0, 0.5, -0.01), _m("velvet"))
		D.box(c, Vector3(0.36, 0.36, 0.04), Vector3(0, 0.74, 0.17), _m("velvet"))
	elif steel:
		D.box(c, Vector3(0.4, 0.28, 0.03), Vector3(0, 0.78, 0.19), frame)
	else:
		for sx: float in [-0.09, 0.0, 0.09]:
			D.box(c, Vector3(0.04, 0.34, 0.025), Vector3(sx, 0.68, 0.19), frame)
	D.box(c, Vector3(0.44, 0.07, 0.05), Vector3(0, 0.93, 0.19), frame)
	D.box(c, Vector3(0.38, 0.03, 0.03), Vector3(0, 0.16, -0.19), frame)
	D.box(c, Vector3(0.38, 0.03, 0.03), Vector3(0, 0.16, 0.19), frame)


## A bed, long side along z, pillow at -z. kind: iron (dorm), hospital, cot.
static func bed(p: Node3D, pos: Vector3, kind := "iron", bunk := false) -> void:
	var frame := _m("steel") if kind == "hospital" else _m("iron")
	var levels := [0.45, 1.55] if bunk else [0.45]
	var blanket := "sheet_lab" if kind == "hospital" else ("blanket_red" if kind == "cot" else "blanket")
	for y in levels:
		D.box(p, Vector3(0.95, 0.05, 2.0), pos + Vector3(0, y - 0.12, 0), frame)
		D.box(p, Vector3(0.88, 0.15, 1.9), pos + Vector3(0, y + 0.0, 0), _m("ticking"))
		D.box(p, Vector3(0.92, 0.06, 1.25), pos + Vector3(0, y + 0.1, 0.32), _m(blanket))
		D.box(p, Vector3(0.92, 0.22, 0.02), pos + Vector3(0, y, 0.95), _m(blanket))
		D.box(p, Vector3(0.6, 0.1, 0.32), pos + Vector3(0, y + 0.12, -0.75), _m("linen"))
	var top: float = levels[-1] + 0.35
	for sx: float in [-0.45, 0.45]:
		for sz: float in [-0.97, 0.97]:
			D.box(p, Vector3(0.05, top, 0.05), pos + Vector3(sx, top / 2, sz), frame)
	# head and foot rails, with bars
	for end in [[-0.97, top - 0.05], [0.97, levels[0] + 0.25]]:
		var z: float = end[0]
		var h: float = end[1]
		D.box(p, Vector3(0.9, 0.04, 0.04), pos + Vector3(0, h, z), frame)
		if kind != "hospital":
			for i in 5:
				D.box(p, Vector3(0.02, h - 0.4, 0.02), pos + Vector3(-0.3 + i * 0.15, 0.4 + (h - 0.4) / 2, z), frame)
		else:
			D.box(p, Vector3(0.86, h - 0.5, 0.02), pos + Vector3(0, 0.5 + (h - 0.5) / 2, z), _m("painted_cream"))
	if kind == "hospital":
		D.decal(p, Vector2(0.22, 0.3), pos + Vector3(0, 0.75, 0.995), _m("chart", Vector2(0.22, 0.3)))
	if bunk:
		for i in 4:
			D.box(p, Vector3(0.03, 0.03, 0.04), pos + Vector3(0.45, 0.55 + i * 0.28, 0.6), frame)


## A hospital gurney with its top at 0.85 m. Long side along z, or along x with `across`.
static func gurney(p: Node3D, pos: Vector3, across := false) -> void:
	var size := Vector3(1.9, 0.85, 0.7) if across else Vector3(0.7, 0.85, 1.9)
	var steel := _m("steel")
	D.box(p, Vector3(size.x, 0.05, size.z), pos + Vector3(0, 0.76, 0), steel)
	D.box(p, Vector3(size.x - 0.06, 0.08, size.z - 0.06), pos + Vector3(0, 0.82, 0), _m("sheet_lab"))
	var pillow := Vector3(0, 0.88, -size.z / 2 + 0.25) if not across else Vector3(-size.x / 2 + 0.25, 0.88, 0)
	D.box(p, Vector3(0.45, 0.06, 0.25) if not across else Vector3(0.25, 0.06, 0.45), pos + pillow, _m("linen"))
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var leg := Vector3(sx * (size.x / 2 - 0.06), 0.42, sz * (size.z / 2 - 0.06))
			D.box(p, Vector3(0.035, 0.68, 0.035), pos + leg, steel)
			D.cyl(p, 0.05, 0.04, pos + Vector3(leg.x, 0.05, leg.z), _m("plastic_black"), 6, -1.0, Vector3(0, 0, PI / 2))
	# side rails
	if across:
		for sz: int in [-1, 1]:
			D.box(p, Vector3(size.x * 0.6, 0.03, 0.03), pos + Vector3(0, 0.98, sz * (size.z / 2 - 0.02)), steel)
	else:
		for sx: int in [-1, 1]:
			D.box(p, Vector3(0.03, 0.03, size.z * 0.6), pos + Vector3(sx * (size.x / 2 - 0.02), 0.98, 0), steel)
	# straps
	for k: float in [-0.3, 0.35]:
		var o := Vector3(0, 0.865, k * size.z) if not across else Vector3(k * size.x, 0.865, 0)
		D.box(p, Vector3(size.x + 0.02, 0.02, 0.06) if not across else Vector3(0.06, 0.02, size.z + 0.02), pos + o, _m("leather"))


# ---------------------------------------------------------------- storage

## A writing desk or counter: solid front with drawers. `front` points at the chair side.
static func desk(p: Node3D, pos: Vector3, size: Vector3, wood := "wood", front := Vector3(0, 0, 1)) -> void:
	var w := _m(wood)
	D.box(p, Vector3(size.x, 0.06, size.z), pos + Vector3(0, size.y - 0.03, 0), w)
	D.box(p, Vector3(size.x - 0.04, size.y - 0.06, size.z - 0.04), pos + Vector3(0, (size.y - 0.06) / 2, 0), _m("wood_dark" if wood == "wood" else wood))
	var along := Vector3(front.z, 0, -front.x).abs()
	var width := size.x if along.x > 0.5 else size.z
	var depth := size.z if along.x > 0.5 else size.x
	var face := pos + front * (depth / 2 + 0.01)
	var rows := int(clampf((size.y - 0.2) / 0.25, 1, 4))
	var cols := int(clampf(width / 0.6, 1, 4))
	for i in cols:
		for j in rows:
			var off := along * ((i + 0.5) / cols - 0.5) * width
			var c := face + off + Vector3(0, size.y - 0.18 - j * (size.y - 0.15) / rows, 0)
			var dw := width / cols - 0.08
			var dsize := Vector3(dw, (size.y - 0.15) / rows - 0.05, 0.02) if along.x > 0.5 else Vector3(0.02, (size.y - 0.15) / rows - 0.05, dw)
			D.box(p, dsize, c, w)
			D.box(p, Vector3(0.08, 0.025, 0.03) if along.x > 0.5 else Vector3(0.03, 0.025, 0.08), c + front * 0.015, _m("brass"))


static func crate(p: Node3D, pos: Vector3, size: Vector3, kind := "crate") -> void:
	if kind == "crate":
		D.box(p, size, pos, D.mat("crate", Vector2(size.x, size.y)))
	else:
		D.box(p, size, pos, D.mat("crate_tonic", Vector2(size.x, size.y)))
		D.box(p, Vector3(size.x * 0.98, 0.02, 0.1), pos + Vector3(0, size.y / 2, 0), _m("cardboard"))


## Open shelving with something on every shelf. size is the whole unit; `front` the open side.
## fill: books, ledgers, tapes, newspapers.
static func shelves(p: Node3D, pos: Vector3, size: Vector3, front: Vector3, fill := "books", wood := "wood_dark") -> void:
	var w := _m(wood)
	var along := Vector3(front.z, 0, -front.x).abs()
	var width := size.x if along.x > 0.5 else size.z
	var depth := size.z if along.x > 0.5 else size.x
	var base := pos - Vector3(0, size.y / 2, 0)
	# back, sides, top
	D.box(p, Vector3(along.x * width + (1 - along.x) * 0.03, size.y, along.z * width + (1 - along.z) * 0.03), pos - front * (depth / 2 - 0.015), w)
	for s: int in [-1, 1]:
		D.box(p, Vector3(along.x * 0.04 + (1 - along.x) * depth, size.y, along.z * 0.04 + (1 - along.z) * depth), pos + along * s * (width / 2 - 0.02), w)
	var count := int(maxf(2.0, round(size.y / 0.42)))
	var gap := (size.y - 0.08) / count
	for i in count + 1:
		var y := 0.04 + i * gap
		D.box(p, Vector3(along.x * width + (1 - along.x) * depth, 0.03, along.z * width + (1 - along.z) * depth), base + Vector3(0, y, 0), w)
		if i < count and gap > 0.2:
			var rows := Vector2(width - 0.08, gap - 0.06)
			D.decal(p, rows, base + Vector3(0, y + 0.03 + rows.y / 2, 0) + front * (depth / 2 - 0.06), D.mat(fill, rows), Vector3(0, _yaw(front), 0))
			# the books have some depth
			D.box(p, Vector3(along.x * rows.x + (1 - along.x) * (depth - 0.12), rows.y * 0.85, along.z * rows.x + (1 - along.z) * (depth - 0.12)), base + Vector3(0, y + 0.03 + rows.y * 0.43, 0) - front * 0.02, D.flat(Color(0.08, 0.06, 0.05)))


## A filing cabinet, or a row of them.
static func filing(p: Node3D, pos: Vector3, size: Vector3, front: Vector3) -> void:
	D.box(p, size, pos, _m("painted_green"))
	var along := Vector3(front.z, 0, -front.x).abs()
	var width := size.x if along.x > 0.5 else size.z
	var depth := size.z if along.x > 0.5 else size.x
	var n := int(maxf(1.0, round(width / 0.5)))
	for i in n:
		var c := pos + along * ((i + 0.5) / n - 0.5) * width + front * (depth / 2 + 0.005)
		D.decal(p, Vector2(width / n - 0.02, size.y - 0.02), c, D.mat("drawers", Vector2(width / n - 0.02, size.y - 0.02)), Vector3(0, _yaw(front), 0))


static func locker(p: Node3D, pos: Vector3, size: Vector3, front: Vector3, kind := "locker") -> void:
	D.box(p, size, pos, _m("painted_green" if kind == "locker" else "steel"))
	var along := Vector3(front.z, 0, -front.x).abs()
	var width := size.x if along.x > 0.5 else size.z
	var depth := size.z if along.x > 0.5 else size.x
	D.decal(p, Vector2(width - 0.04, size.y - 0.04), pos + front * (depth / 2 + 0.005), D.mat(kind, Vector2(width - 0.04, size.y - 0.04)), Vector3(0, _yaw(front), 0))


## A tall wooden cabinet with two doors (the coat check).
static func cabinet(p: Node3D, pos: Vector3, size: Vector3, front: Vector3, wood := "wood_dark") -> void:
	D.box(p, size, pos, _m(wood))
	var along := Vector3(front.z, 0, -front.x).abs()
	var width := size.x if along.x > 0.5 else size.z
	var depth := size.z if along.x > 0.5 else size.x
	D.box(p, Vector3(along.x * (width + 0.06) + (1 - along.x) * (depth + 0.06), 0.06, along.z * (width + 0.06) + (1 - along.z) * (depth + 0.06)), pos + Vector3(0, size.y / 2, 0), _m(wood))
	for s: int in [-1, 1]:
		var c := pos + along * s * width / 4 + front * (depth / 2 + 0.005)
		D.decal(p, Vector2(width / 2 - 0.04, size.y - 0.1), c, D.mat("door_wood", Vector2(width / 2 - 0.04, size.y - 0.1)), Vector3(0, _yaw(front), 0))
		D.box(p, Vector3(0.03, 0.08, 0.03), c - along * s * (width / 4 - 0.06) + front * 0.02, _m("brass"))


# ---------------------------------------------------------------- seats

## A bench seat with legs, long side along x (or z). Its top is at size.y.
static func bench(p: Node3D, pos: Vector3, size: Vector3, wood := "wood") -> void:
	var w := _m(wood)
	D.box(p, Vector3(size.x, 0.06, size.z), pos + Vector3(0, size.y - 0.03, 0), w)
	var long_x := size.x > size.z
	for s: int in [-1, 1]:
		var o := Vector3(s * (size.x / 2 - 0.12), 0, 0) if long_x else Vector3(0, 0, s * (size.z / 2 - 0.12))
		var leg := Vector3(0.06, size.y - 0.06, size.z - 0.08) if long_x else Vector3(size.x - 0.08, size.y - 0.06, 0.06)
		D.box(p, leg, pos + o + Vector3(0, (size.y - 0.06) / 2, 0), w)
	D.box(p, Vector3(size.x - 0.3, 0.05, 0.05) if long_x else Vector3(0.05, 0.05, size.z - 0.3), pos + Vector3(0, 0.15, 0), w)


## A church pew. `back` is the side its back rest is on (+1 or -1 along z, or along x with `along_z`).
static func pew(p: Node3D, pos: Vector3, length: float, kind := "wood_dark", back := 1.0, along_z := false) -> void:
	var w := _m("wood_dark")
	var s := (func(l: float, h: float, d: float) -> Vector3: return Vector3(d, h, l) if along_z else Vector3(l, h, d))
	var o := (func(a: float, y: float, b: float) -> Vector3: return Vector3(b, y, a) if along_z else Vector3(a, y, b))
	D.box(p, s.call(length, 0.06, 0.45), pos + o.call(0, 0.45, 0), w)
	if kind == "velvet":
		D.box(p, s.call(length - 0.1, 0.06, 0.4), pos + o.call(0, 0.5, 0), _m("velvet"))
	D.box(p, s.call(length, 0.55, 0.05), pos + o.call(0, 0.85, back * 0.22), w)
	D.box(p, s.call(length + 0.02, 0.05, 0.1), pos + o.call(0, 1.14, back * 0.22), w)
	for e: int in [-1, 1]:
		D.box(p, s.call(0.06, 1.0, 0.55), pos + o.call(e * length / 2, 0.5, back * 0.02), w)
		D.box(p, s.call(0.07, 0.08, 0.5), pos + o.call(e * length / 2, 1.04, back * 0.02), w)
	# kneeler and hymnal shelf behind the back rest
	D.box(p, s.call(length - 0.1, 0.06, 0.12), pos + o.call(0, 0.12, back * 0.38), w)
	D.box(p, s.call(length - 0.1, 0.05, 0.08), pos + o.call(0, 0.8, back * 0.3), w)


## A deep leather club chair. `front` is where you'd sit facing.
static func armchair(p: Node3D, centre: Vector3, front: Vector3, leather := "leather") -> void:
	var l := _m(leather)
	var along := Vector3(front.z, 0, -front.x)
	D.box(p, Vector3(0.9, 0.38, 0.9), centre + Vector3(0, -0.26, 0), l)
	D.box(p, Vector3(0.62, 0.14, 0.7), centre + Vector3(0, -0.02, 0) + front * 0.08, l, Vector3(0, _yaw(front), 0))
	D.box(p, Vector3(0.9, 0.7, 0.22), centre + Vector3(0, 0.1, 0) - front * 0.34, l, Vector3(0, _yaw(front), 0))
	for s: int in [-1, 1]:
		D.box(p, Vector3(0.16, 0.5, 0.86), centre + Vector3(0, 0.0, 0) + along * s * 0.37, l, Vector3(0, _yaw(front), 0))
	for s: int in [-1, 1]:
		for t: int in [-1, 1]:
			D.box(p, Vector3(0.06, 0.08, 0.06), centre + Vector3(0, -0.41, 0) + along * s * 0.38 + front * t * 0.38, _m("wood_dark"))


## A sofa: base, three seat cushions, back and arms. size is its whole box.
static func sofa(p: Node3D, pos: Vector3, size: Vector3, front: Vector3, kind := "leather_green") -> void:
	var c := _m(kind)
	var along := Vector3(front.z, 0, -front.x).abs()
	var width := size.x if along.x > 0.5 else size.z
	var depth := size.z if along.x > 0.5 else size.x
	var rot := Vector3(0, _yaw(front), 0)
	var b := pos - Vector3(0, size.y / 2, 0)
	D.box(p, Vector3(width, 0.3, depth), b + Vector3(0, 0.2, 0), c, rot)
	for i in 3:
		D.box(p, Vector3(width / 3 - 0.06, 0.14, depth - 0.3), b + Vector3(0, 0.42, 0) + along * ((i - 1) * width / 3) + front * 0.1, c, rot)
	D.box(p, Vector3(width, size.y - 0.3, 0.22), b + Vector3(0, 0.3 + (size.y - 0.3) / 2, 0) - front * (depth / 2 - 0.11), c, rot)
	for s: int in [-1, 1]:
		D.box(p, Vector3(0.16, 0.6, depth), b + Vector3(0, 0.35, 0) + along * s * (width / 2 - 0.08), c, rot)


# ---------------------------------------------------------------- walls and fittings

## In the compound turned over the people in the pictures are on their heads (main.gd sets it for the night).
static var on_their_heads := false

## Every picture and paper put up tonight, for looks.gd: {"parent", "pos", "front", "key", "wall"}.
static var seen: Array[Dictionary] = []


## A framed picture on a wall. `front` points into the room.
static func picture(p: Node3D, pos: Vector3, size: Vector2, key: String, front: Vector3, frame := "gold") -> void:
	var rot := Vector3(0, _yaw(front), 0)
	D.box(p, Vector3(size.x + 0.12, size.y + 0.12, 0.05), pos, _m(frame), rot)
	seen.append({"parent": p, "pos": pos, "front": front, "key": key, "wall": true})
	var over := on_their_heads and (key.begins_with("portrait") or key.begins_with("painting"))
	D.decal(p, size, pos + front * 0.03, D.mat(key, size), rot + Vector3(0, 0, PI if over else 0.0))


## A picture that has come off its nail and stands on the floor against whatever is behind it. `at`
## is the floor under its middle, where the bottom edge rests less the lean; `lean` how far back it
## tips and `roll` how far it has slid over on one corner, in radians.
static func leaning_picture(p: Node3D, at: Vector3, size: Vector2, key: String, front: Vector3, lean: float, roll := 0.0) -> void:
	var n := Node3D.new()
	p.add_child(n)
	var half := Vector2(size.x + 0.12, size.y + 0.12) * 0.5
	# Its lowest corner is on the floor, its top edge back against the wall behind
	var low := half.y * cos(roll) + half.x * absf(sin(roll))
	n.basis = Basis(Vector3.UP, _yaw(front)) * Basis(Vector3.RIGHT, -lean) * Basis(Vector3.BACK, roll)
	n.position = at + Vector3(0, low * cos(lean) + 0.025 * sin(lean), 0) + front.normalized() * (low * sin(lean) + 0.03)
	picture(n, Vector3.ZERO, size, key, Vector3(0, 0, 1))


## A picture lying on its face: the back of it, its wire, and the glass that came out. Flat enough to
## walk over.
static func fallen_picture(p: Node3D, at: Vector3, size: Vector2, yaw: float) -> void:
	var n := Node3D.new()
	p.add_child(n)
	n.position = at
	n.rotation.y = yaw
	var w := Vector2(size.x + 0.12, size.y + 0.12)
	D.box(n, Vector3(w.x, 0.035, w.y), Vector3(0, 0.022, 0), _m("gold"))
	D.box(n, Vector3(w.x - 0.05, 0.01, w.y - 0.05), Vector3(0, 0.042, 0), D.flat(Color(0.42, 0.32, 0.20)))
	D.box(n, Vector3(w.x - 0.05, 0.012, 0.03), Vector3(0, 0.046, -w.y * 0.18), D.flat(Color(0.26, 0.18, 0.11)))
	D.box(n, Vector3(w.x - 0.10, 0.006, 0.008), Vector3(0, 0.052, -w.y * 0.26), _m("steel"), Vector3(0, 0.12, 0))
	for g: Array in [[Vector3(0.30, 0, 0.20), 0.09, 0.3], [Vector3(0.36, 0, -0.05), 0.06, 1.1], [Vector3(-0.31, 0, 0.27), 0.07, 2.0], [Vector3(0.12, 0, 0.40), 0.10, 0.8], [Vector3(0.24, 0, 0.36), 0.05, 2.6]]:
		D.box(n, Vector3(g[1], 0.006, g[1] * 0.45), g[0] + Vector3(0, 0.006, 0), D.flat(Color(0.62, 0.72, 0.74)), Vector3(0, g[2], 0))


## A wardrobe on its back edge across a room: its doors up the side you see, one of them hanging
## open on what was in it, its feet and its cornice at the ends. `size` is it lying down, long side x.
static func fallen_wardrobe(p: Node3D, pos: Vector3, size: Vector3) -> void:
	var wood := _m("wood_dark")
	var h := size.y
	var z := size.z / 2
	D.box(p, size, pos, wood)
	# The cornice at its head (east) and the plinth and two turned feet at its foot (west)
	D.box(p, Vector3(0.10, h + 0.10, size.z + 0.10), pos + Vector3(size.x / 2 - 0.05, 0.0, 0.0), wood)
	D.box(p, Vector3(0.05, h + 0.16, size.z + 0.16), pos + Vector3(size.x / 2 - 0.02, 0.0, 0.0), wood)
	D.box(p, Vector3(0.14, h + 0.05, size.z + 0.05), pos + Vector3(-size.x / 2 + 0.07, 0.0, 0.0), wood)
	for y: float in [-h / 2 + 0.10, h / 2 - 0.10]:
		D.box(p, Vector3(0.10, 0.09, 0.09), pos + Vector3(-size.x / 2 - 0.05, y, z - 0.08), wood)
	# Two tall doors, one above the other now that it lies on its side, each with a long panel
	var length := size.x - 0.34
	var each := h / 2 - 0.03
	var mid := Vector3(0.04, 0, z)
	D.box(p, Vector3(length, each, 0.025), pos + mid + Vector3(0, -h / 4, 0.012), wood)
	D.decal(p, Vector2(each - 0.06, length - 0.08), pos + mid + Vector3(0, -h / 4, 0.027), D.mat("door_wood", Vector2(each - 0.06, length - 0.08)), Vector3(0, 0, PI / 2))
	D.box(p, Vector3(0.12, 0.03, 0.03), pos + mid + Vector3(0.05, -0.06, 0.04), _m("brass"))
	# The upper one has dropped open: the dark inside, the rail, and the coats that slid down it
	D.box(p, Vector3(length, each, 0.01), pos + mid + Vector3(0, h / 4, 0.004), D.flat(Color(0.035, 0.025, 0.02)))
	for i in 3:
		var c: Color = [Color(0.72, 0.69, 0.60), Color(0.66, 0.63, 0.55), Color(0.30, 0.13, 0.11)][i]
		D.box(p, Vector3(0.40 - i * 0.05, 0.13 + i * 0.03, 0.05), pos + mid + Vector3(-0.42 + i * 0.36, h / 4 - each / 2 + 0.07, 0.02), D.flat(c), Vector3(0, 0, 0.10 * (i - 1)))
	var door := Node3D.new()
	p.add_child(door)
	door.position = pos + mid + Vector3(0, h / 2 - 0.01, 0.015)
	door.rotation.x = -0.42   # hinged along the top edge, resting out a little
	D.box(door, Vector3(length, each, 0.025), Vector3(0, -each / 2, 0), wood)
	D.decal(door, Vector2(each - 0.06, length - 0.08), Vector3(0, -each / 2, 0.015), D.mat("door_wood", Vector2(each - 0.06, length - 0.08)), Vector3(0, 0, PI / 2))
	D.box(door, Vector3(0.12, 0.03, 0.03), Vector3(0.05, -each + 0.05, 0.03), _m("brass"))


## A brass wall light with a frosted candle bulb. Looks only: it doesn't light anything.
static func sconce(p: Node3D, pos: Vector3, front: Vector3) -> void:
	var rot := Vector3(0, _yaw(front), 0)
	# Big enough to read as a lamp from across a room: a tall backplate, an arm, a cup and a cloth
	# shade. The first one was a 12 cm plate under a 20 cm shade and showed as a pale dot on the wall.
	D.box(p, Vector3(0.16, 0.38, 0.03), pos, _m("brass"), rot)
	D.box(p, Vector3(0.045, 0.045, 0.22), pos + front * 0.11 - Vector3(0, 0.12, 0), _m("brass"), rot)
	D.cyl(p, 0.065, 0.05, pos + front * 0.2 - Vector3(0, 0.08, 0), _m("brass"), 6)
	D.cyl(p, 0.03, 0.1, pos + front * 0.2 - Vector3(0, 0.0, 0), D.flat(Color(1.0, 0.86, 0.62), 1.4), 6)
	D.cyl(p, 0.14, 0.2, pos + front * 0.2 + Vector3(0, 0.08, 0), D.mat("shade", Vector2(0.88, 0.2), Color(0.95, 0.80, 0.56), 0.3), 8, 0.075)


## A column: plinth, eight-sided shaft, capital. size is its collision box.
static func column(p: Node3D, pos: Vector3, size: Vector3, stone := "stone") -> void:
	var s := _m(stone)
	var b := pos - Vector3(0, size.y / 2, 0)
	D.box(p, Vector3(size.x, 0.3, size.z), b + Vector3(0, 0.15, 0), s)
	D.box(p, Vector3(size.x * 0.85, 0.1, size.z * 0.85), b + Vector3(0, 0.35, 0), s)
	var r := size.x * 0.36
	D.cyl(p, r, size.y - 0.8, b + Vector3(0, 0.4 + (size.y - 0.8) / 2, 0), D.mat(stone, Vector2(1.0 / (TAU * r), 1.0 / (size.y - 0.8))), 8)
	D.box(p, Vector3(size.x * 0.85, 0.1, size.z * 0.85), b + Vector3(0, size.y - 0.35, 0), s)
	D.box(p, Vector3(size.x, 0.3, size.z), b + Vector3(0, size.y - 0.15, 0), s)


static var _rings := {}   # radius -> its mesh


## The Perennial sigil: a ring with the sprouting stem painted inside it. `front` into the room.
static func sigil(p: Node3D, pos: Vector3, radius: float, front: Vector3) -> void:
	var ring := MeshInstance3D.new()
	if not _rings.has(radius):
		var t := TorusMesh.new()
		t.inner_radius = radius * 0.8
		t.outer_radius = radius
		t.rings = 12
		t.ring_segments = 6
		_rings[radius] = t
	ring.mesh = _rings[radius]
	ring.material_override = _m("iron")
	p.add_child(ring)
	ring.position = pos
	ring.rotation = Vector3(PI / 2, 0, 0) if absf(front.z) > 0.5 else Vector3(0, 0, PI / 2)
	# No shadow: several lamps threw several hoop shadows across the mark and made a scribble of it.
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plate := D.decal(p, Vector2(radius * 1.9, radius * 1.9), pos - front * 0.02, D.cutout("sigil_plate"), Vector3(0, _yaw(front), 0))
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A candle, with a flame that glows. pos is its foot.
static func candle(p: Node3D, pos: Vector3, height := 0.3, wax := "wax_white") -> void:
	D.cyl(p, 0.035, height, pos + Vector3(0, height / 2, 0), _m(wax), 6).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f := D.cutout("flame", 2.5)
	for yaw in [0.0, PI / 2]:
		# A flame is light: it casts no shadow (and each shadow-casting lamp drew it again)
		D.decal(p, Vector2(0.05, 0.1), pos + Vector3(0, height + 0.05, 0), f, Vector3(0, yaw, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A wall-mounted loudspeaker.
static func speaker(p: Node3D, pos: Vector3, front: Vector3) -> void:
	var rot := Vector3(0, _yaw(front), 0)
	D.box(p, Vector3(0.3, 0.45, 0.3), pos, _m("plastic_black"), rot)
	D.decal(p, Vector2(0.26, 0.38), pos + front * 0.155, D.mat("grille", Vector2(0.26, 0.38)), rot)
	D.box(p, Vector3(0.04, 0.04, 0.2), pos + Vector3(0, 0.25, 0) - front * 0.1, _m("iron"), rot)


## A clock on the wall, stopped.
## `moved`: the minute that isn't in any other room. Once the story has run, the Sanctum's reads 11:53.
static func clock(p: Node3D, pos: Vector3, front: Vector3, moved := false) -> void:
	D.decal(p, Vector2(0.4, 0.4), pos, D.cutout("clock"), Vector3(0, _yaw(front), 0))
	if moved:
		# The painted hands go under a small face of its own, with the long hand one minute on
		var on := front.normalized()
		D.cyl(p, 0.145, 0.006, pos + on * 0.006, D.flat(Color(0.86, 0.82, 0.70)), 14, -1.0, Vector3(PI / 2, 0, 0) if absf(on.z) > 0.5 else Vector3(0, 0, PI / 2))
		for h in [[11.0 + 53.0 / 60.0, 12.0, 0.075, 0.018], [53.0, 60.0, 0.12, 0.012]]:
			var a: float = -TAU * h[0] / h[1]
			var up := Vector3(0, 1, 0).rotated(on, a)
			var hand := D.box(p, Vector3(h[3], h[2], 0.004), pos + on * 0.012 + up * float(h[2]) * 0.45, D.flat(Color(0.05, 0.05, 0.05)))
			hand.transform.basis = Basis(up.cross(on), up, on)
	# A mark where it hangs, for the members' line about the clocks (story_events, near_clock).
	# The decal itself is folded into the room's merged mesh.
	var mark := Marker3D.new()
	mark.name = "Clock"
	mark.position = pos
	mark.add_to_group("wall_clock")
	mark.set_meta("front", front)   # so its hands can go, the one time they do (last_walk.gd)
	p.add_child(mark)


## A long fluorescent light flush with the ceiling. Glows; doesn't light anything.
static func fluoro(p: Node3D, pos: Vector3, along_x := false) -> void:
	D.box(p, Vector3(1.2, 0.06, 0.25) if along_x else Vector3(0.25, 0.06, 1.2), pos, D.mat("fluoro", Vector2(1.2, 0.25) if along_x else Vector2(0.25, 1.2), Color.WHITE, 1.2))


# ---------------------------------------------------------------- machines and small things

## A typewriter on a desk; `front` is where the typist sits. pos is the desk top.
static func typewriter(p: Node3D, pos: Vector3, front: Vector3) -> void:
	var rot := Vector3(0, _yaw(front), 0)
	var body := _m("plastic_black")
	D.box(p, Vector3(0.46, 0.1, 0.36), pos + Vector3(0, 0.05, 0), body, rot)
	D.box(p, Vector3(0.46, 0.08, 0.16), pos + Vector3(0, 0.12, 0) - front * 0.1, body, rot)
	D.decal(p, Vector2(0.36, 0.14), pos + Vector3(0, 0.105, 0) + front * 0.08, D.mat("keys", Vector2(0.36, 0.14)), Vector3(-PI / 2 + 0.25, _yaw(front), 0))
	var along := Vector3(front.z, 0, -front.x)
	D.cyl(p, 0.035, 0.52, pos + Vector3(0, 0.19, 0) - front * 0.12, _m("plastic_black"), 6, -1.0, Vector3(0, _yaw(along), PI / 2) if absf(along.x) > 0.5 else Vector3(PI / 2, 0, 0))
	D.box(p, Vector3(0.28, 0.24, 0.01), pos + Vector3(0, 0.3, 0) - front * 0.15, _m("paper"), Vector3(-0.25, _yaw(front), 0))
	D.box(p, Vector3(0.05, 0.03, 0.03), pos + Vector3(0, 0.2, 0) - front * 0.12 + along * 0.3, _m("steel"), rot)


static func telex(p: Node3D, pos: Vector3, front: Vector3) -> void:
	var rot := Vector3(0, _yaw(front), 0)
	D.box(p, Vector3(0.6, 0.3, 0.45), pos + Vector3(0, 0.15, 0), _m("painted_green"), rot)
	D.box(p, Vector3(0.6, 0.08, 0.2), pos + Vector3(0, 0.34, 0) - front * 0.12, _m("painted_green"), rot)
	D.decal(p, Vector2(0.48, 0.16), pos + Vector3(0, 0.305, 0) + front * 0.1, D.mat("telex_keys", Vector2(0.48, 0.16)), Vector3(-PI / 2 + 0.2, _yaw(front), 0))
	D.box(p, Vector3(0.4, 0.26, 0.01), pos + Vector3(0, 0.5, 0) - front * 0.14, _m("paper"), Vector3(-0.15, _yaw(front), 0))
	var along := Vector3(front.z, 0, -front.x)
	D.cyl(p, 0.05, 0.42, pos + Vector3(0, 0.4, 0) - front * 0.18, _m("paper"), 6, -1.0, Vector3(0, _yaw(along), PI / 2) if absf(along.x) > 0.5 else Vector3(PI / 2, 0, 0))
	D.cyl(p, 0.02, 0.02, pos + Vector3(0, 0.31, 0) + front * 0.2 + along * 0.24, D.flat(Color(1.0, 0.5, 0.15), 2.0), 6)


## A bulky CRT on a shelf. `front` is the screen side. key: crt or crt_rec.
static func crt(p: Node3D, pos: Vector3, front: Vector3, key := "crt") -> void:
	var rot := Vector3(0, _yaw(front), 0)
	D.box(p, Vector3(0.48, 0.4, 0.42), pos, _m("plastic_beige"), rot)
	D.box(p, Vector3(0.36, 0.3, 0.2), pos - front * 0.28, _m("plastic_beige"), rot)
	D.decal(p, Vector2(0.38, 0.29), pos + front * 0.215 + Vector3(0, 0.02, 0), D.mat(key, Vector2(0.38, 0.29), Color.WHITE, 1.0), rot)


static func bottle(p: Node3D, pos: Vector3, glow := true) -> void:
	var m := D.mat("tonic", Vector2(0.16, 0.2), Color.WHITE, 0.6 if glow else 0.0)
	D.cyl(p, 0.04, 0.16, pos + Vector3(0, 0.08, 0), m, 6)
	D.cyl(p, 0.015, 0.06, pos + Vector3(0, 0.19, 0), m, 6)
	D.cyl(p, 0.018, 0.02, pos + Vector3(0, 0.225, 0), _m("cardboard"), 6)


static func mug(p: Node3D, pos: Vector3) -> void:
	D.cyl(p, 0.04, 0.09, pos + Vector3(0, 0.045, 0), D.flat(Color(0.78, 0.76, 0.70)), 6)
	D.cyl(p, 0.033, 0.005, pos + Vector3(0, 0.088, 0), D.flat(Color(0.12, 0.07, 0.04)), 6)


static func papers(p: Node3D, pos: Vector3, yaw := 0.0, key := "paper") -> void:
	seen.append({"parent": p, "pos": pos, "front": Vector3.UP, "key": key, "wall": false})
	D.box(p, Vector3(0.3, 0.02, 0.4), pos + Vector3(0, 0.01, 0), D.mat(key, Vector2(0.3, 0.4)), Vector3(0, yaw, 0))


static func book_open(p: Node3D, pos: Vector3, yaw := 0.0, tilt := 0.0) -> void:
	var up := Basis.from_euler(Vector3(tilt, yaw, 0)).y   # lying on a slope, it lies along it
	D.box(p, Vector3(0.42, 0.03, 0.3), pos + up * 0.015, _m("leather"), Vector3(tilt, yaw, 0))
	D.box(p, Vector3(0.4, 0.02, 0.28), pos + up * 0.04, D.mat("paper", Vector2(0.4, 0.28)), Vector3(tilt, yaw, 0))


## The sloped top of a lectern or a reading stand, and the ledge that stops the book sliding off it.
## `size` is across, thick and deep; `yaw` turns it so its +z is where the reader stands, and the
## top comes down toward them. (They all leaned away from whoever read at them until v0.9.68: a
## playtest, Dec 29, "minor pedestal is backwards".)
const READ_TILT := 0.35

static func reading_top(p: Node3D, pos: Vector3, size: Vector3, yaw: float, mat: Material, tilt := READ_TILT) -> void:
	var turn := Basis.from_euler(Vector3(tilt, yaw, 0))
	D.box(p, size, pos, mat, Vector3(tilt, yaw, 0))
	D.box(p, Vector3(size.x, 0.035, 0.03), pos + turn * Vector3(0, size.y * 0.5 + 0.0175, size.z * 0.5 - 0.015), mat, Vector3(tilt, yaw, 0))
	p.set_meta("reading_tops", p.get_meta("reading_tops", []) + [{"at": pos, "up": turn.y, "reader": Vector3(sin(yaw), 0, cos(yaw))}])


## A drip stand with a bag of tonic.
static func drip(p: Node3D, pos: Vector3) -> void:
	var s := _m("steel")
	D.cyl(p, 0.015, 1.8, pos + Vector3(0, 0.9, 0), s, 6)
	for a in 3:
		D.box(p, Vector3(0.3, 0.02, 0.03), pos + Vector3(0, 0.04, 0), s, Vector3(0, a * PI / 3, 0))
	D.box(p, Vector3(0.2, 0.02, 0.02), pos + Vector3(0, 1.78, 0), s)
	D.box(p, Vector3(0.1, 0.18, 0.04), pos + Vector3(0.08, 1.62, 0), D.flat(Color(0.30, 0.70, 0.40), 0.4))


## A trolley with two shelves of supplies.
static func cart(p: Node3D, pos: Vector3, size: Vector3) -> void:
	var s := _m("steel")
	for y in [0.2, size.y - 0.02]:
		D.box(p, Vector3(size.x, 0.03, size.z), pos + Vector3(0, y, 0), s)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			D.box(p, Vector3(0.03, size.y, 0.03), pos + Vector3(sx * (size.x / 2 - 0.02), size.y / 2, sz * (size.z / 2 - 0.02)), s)
	for i in 3:
		bottle(p, pos + Vector3(-0.15 + i * 0.12, size.y, -0.2 + i * 0.1), false)
	D.box(p, Vector3(0.25, 0.08, 0.2), pos + Vector3(0, size.y + 0.04, 0.2), _m("cardboard"))
	D.box(p, Vector3(0.4, 0.2, 0.3), pos + Vector3(0, 0.32, 0), D.mat("crate_tonic", Vector2(0.4, 0.2)))


## Steel shelving for crates (Cold Storage racks).
static func rack(p: Node3D, pos: Vector3, size: Vector3) -> void:
	var s := _m("steel_dark")
	var b := pos - Vector3(0, size.y / 2, 0)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			D.box(p, Vector3(0.05, size.y, 0.05), b + Vector3(sx * (size.x / 2 - 0.03), size.y / 2, sz * (size.z / 2 - 0.03)), s)
	for y in [0.1, size.y * 0.5, size.y - 0.03]:
		D.box(p, Vector3(size.x, 0.03, size.z), b + Vector3(0, y, 0), s)
	var long_z := size.z > size.x
	for i in 3:
		var o := Vector3(0, 0, (i - 1) * size.z / 3) if long_z else Vector3((i - 1) * size.x / 3, 0, 0)
		crate(p, b + o + Vector3(0, 0.3, 0), Vector3(minf(size.x, 0.5) * 0.9, 0.38, minf(size.z, 0.5) * 0.9) if long_z else Vector3(0.45, 0.38, size.z * 0.8), "tonic" if i % 2 else "crate")
		if i != 1:
			crate(p, b + o + Vector3(0, size.y * 0.5 + 0.2, 0), Vector3(0.42, 0.34, 0.42), "crate")


# ---------------------------------------------------------------- church and crypt

## The altar: a stone block under a white cloth, candles and a book.
static func altar(p: Node3D, pos: Vector3, size: Vector3) -> void:
	D.box(p, size, pos, _m("marble"))
	D.box(p, Vector3(size.x + 0.1, 0.1, size.z + 0.1), pos + Vector3(0, size.y / 2 - 0.05, 0), _m("marble"))
	D.box(p, Vector3(size.x * 0.96, 0.01, size.z * 0.9), pos + Vector3(0, size.y / 2 + 0.005, 0), _m("linen"))
	D.decal(p, Vector2(size.x * 0.96, size.y * 0.55), pos + Vector3(0, size.y * 0.22, size.z / 2 + 0.02), D.mat("altar_cloth", Vector2(size.x * 0.96, size.y * 0.55)))
	book_open(p, pos + Vector3(0, size.y / 2, 0.1), 0.0)


## A stone niche with skulls stacked in it. `front` into the room.
static func niche(p: Node3D, pos: Vector3, size: Vector3, front: Vector3) -> void:
	D.box(p, size, pos, _m("stone_dark"))
	var w := size.z if absf(front.x) > 0.5 else size.x
	var depth := size.x if absf(front.x) > 0.5 else size.z
	# The skulls are a picture lying on the niche's own face: nothing for it to shadow, so it
	# stays out of every lamp's shadow pass (the Ossuary has eight and sat at its draw-call budget)
	D.decal(p, Vector2(w * 0.85, size.y * 0.7), pos + front * (depth / 2 + 0.005), D.mat("skulls", Vector2(w * 0.85, size.y * 0.7)), Vector3(0, _yaw(front), 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func tomb(p: Node3D, pos: Vector3, size: Vector3) -> void:
	D.box(p, size - Vector3(0.06, 0.08, 0.06), pos - Vector3(0, 0.04, 0), _m("stone_dark"))
	D.box(p, Vector3(size.x, 0.1, size.z), pos + Vector3(0, size.y / 2 - 0.05, 0), _m("stone"))
	D.box(p, Vector3(size.x * 0.5, 0.04, size.z * 0.7), pos + Vector3(0, size.y / 2 + 0.02, 0), _m("stone"))


## The cornerstone: a block with the founding carved into its face. `front` to read it from.
static func cornerstone(p: Node3D, pos: Vector3, size: Vector3, front: Vector3) -> void:
	D.box(p, size, pos, _m("stone"))
	var w := size.z if absf(front.x) > 0.5 else size.x
	var depth := size.x if absf(front.x) > 0.5 else size.z
	D.decal(p, Vector2(w * 0.9, size.y * 0.75), pos + front * (depth / 2 + 0.005), D.mat("cornerstone", Vector2(w * 0.9, size.y * 0.75)), Vector3(0, _yaw(front), 0))


## Carved choir stalls along a wall, long side along z. `front` into the room.
static func stalls(p: Node3D, pos: Vector3, size: Vector3, front: Vector3) -> void:
	var w := _m("wood_dark")
	var rot := Vector3(0, _yaw(front), 0)
	var b := pos - Vector3(0, size.y / 2, 0)
	var depth := size.x
	D.box(p, Vector3(0.12, 1.7, size.z), b + Vector3(0, 0.85, 0) - front * (depth / 2 - 0.06), w)
	D.box(p, Vector3(depth * 0.55, 0.06, size.z), b + Vector3(0, 0.45, 0) - front * 0.1, w)
	D.box(p, Vector3(0.06, 0.9, size.z), b + Vector3(0, 0.45, 0) + front * (depth / 2 - 0.03), w)
	D.box(p, Vector3(0.2, 0.04, size.z), b + Vector3(0, 0.92, 0) + front * (depth / 2 - 0.08), w)
	var n := int(size.z / 0.8)
	for i in n + 1:
		var z := -size.z / 2 + i * size.z / n
		D.box(p, Vector3(depth - 0.1, 1.0, 0.05), b + Vector3(0, 0.5, z), w)
		D.box(p, Vector3(0.08, 0.3, 0.08), b + Vector3(0, 1.85, z) - front * (depth / 2 - 0.06), w)
	for i in n:
		D.box(p, Vector3(0.2, 0.03, 0.15), b + Vector3(0, 0.95, -size.z / 2 + (i + 0.5) * size.z / n) + front * (depth / 2 - 0.1), _m("leather"))


## A dry baptismal font: an eight-sided stone basin on a stem.
static func font(p: Node3D, pos: Vector3, size: Vector3) -> void:
	var s := _m("stone")
	var b := pos - Vector3(0, size.y / 2, 0)
	D.cyl(p, size.x * 0.5, 0.15, b + Vector3(0, 0.075, 0), s, 8)
	D.cyl(p, size.x * 0.22, 0.5, b + Vector3(0, 0.4, 0), s, 8)
	D.cyl(p, size.x * 0.48, 0.35, b + Vector3(0, size.y - 0.175, 0), s, 8, size.x * 0.5)
	D.cyl(p, size.x * 0.4, 0.02, b + Vector3(0, size.y + 0.001, 0), D.flat(Color(0.06, 0.05, 0.05)), 8)


## A tall iron candle stand with three red candles.
static func candelabra(p: Node3D, pos: Vector3) -> void:
	var i := _m("iron")
	D.cyl(p, 0.12, 0.04, pos + Vector3(0, 0.02, 0), i, 6)
	D.cyl(p, 0.02, 1.0, pos + Vector3(0, 0.5, 0), i, 6)
	D.box(p, Vector3(0.36, 0.03, 0.03), pos + Vector3(0, 1.0, 0), i)
	for x: float in [-0.16, 0.0, 0.16]:
		candle(p, pos + Vector3(x, 1.02, 0), 0.2 if x != 0.0 else 0.26, "wax_red")


# ---------------------------------------------------------------- lab

## A morgue: a steel wall of drawers. pos/size are its block; `front` into the room.
static func morgue(p: Node3D, pos: Vector3, size: Vector3, front: Vector3, cols: Array, rows: Array) -> void:
	D.box(p, size, pos, _m("steel"))
	var face := pos + front * (size.x / 2 + 0.005) if absf(front.x) > 0.5 else pos + front * (size.z / 2 + 0.005)
	for z in cols:
		for y in rows:
			var c := Vector3(face.x, y, pos.z + z) if absf(front.x) > 0.5 else Vector3(pos.x + z, y, face.z)
			D.decal(p, Vector2(1.2, 0.6), c, D.mat("morgue", Vector2(1.2, 0.6)), Vector3(0, _yaw(front), 0))


## A steel autopsy table with a raised lip, a drain and a tray of instruments.
static func autopsy(p: Node3D, pos: Vector3, size: Vector3) -> void:
	var s := _m("steel")
	D.box(p, Vector3(size.x, 0.06, size.z), pos + Vector3(0, size.y - 0.03, 0), s)
	for sx: int in [-1, 1]:
		D.box(p, Vector3(0.03, 0.06, size.z), pos + Vector3(sx * (size.x / 2 - 0.015), size.y + 0.03, 0), s)
	for sz: int in [-1, 1]:
		D.box(p, Vector3(size.x, 0.06, 0.03), pos + Vector3(0, size.y + 0.03, sz * (size.z / 2 - 0.015)), s)
	D.cyl(p, 0.16, size.y - 0.06, pos + Vector3(0, (size.y - 0.06) / 2, 0), s, 6)
	D.cyl(p, 0.3, 0.05, pos + Vector3(0, 0.025, 0), s, 6)
	D.decal(p, Vector2(0.12, 0.12), pos + Vector3(0, size.y + 0.002, size.z / 2 - 0.2), D.cutout("drain"), Vector3(-PI / 2, 0, 0))
	D.box(p, Vector3(0.3, 0.02, 0.2), pos + Vector3(size.x / 2 + 0.05, size.y + 0.1, -size.z / 2 + 0.3), s)
	for i in 3:
		D.box(p, Vector3(0.02, 0.01, 0.15), pos + Vector3(size.x / 2 - 0.03 + i * 0.06, size.y + 0.115, -size.z / 2 + 0.3), _m("steel_dark"))


## Words painted on a wall, big enough to read through the room's cameras: `letter` is one pixel of
## the letters, in metres (lettering.gd), so at 0.06 each is 0.3 m by 0.42 m.
const PAINTED := {
	"sign_staff": [["STAFF", "ONLY"], Color(0.86, 0.83, 0.72)],
	"sign_cold": [["COLD", "ROOM"], Color(0.04, 0.10, 0.26)],
	"sign_trial": [["TRIAL 7"], Color(0.03, 0.24, 0.10)],
}
const LETTER := 0.06

## A sign on the wall. `front` into the room. Words go through lettering.gd, sized by their letters:
## a small enamel plate can't be read at 320x240, whatever is written on it.
static func sign(p: Node3D, pos: Vector3, key: String, height: float, front: Vector3, letter := LETTER) -> void:
	if PAINTED.has(key):
		var words: Array = PAINTED[key][0]
		var half := W.measure(words, Vector2i.ONE).y * letter / 2.0
		# Low enough for the cameras, or right up over a door
		var y := pos.y if pos.y >= 3.25 else clampf(pos.y, 0.9 + half, 3.42 - half)
		W.paint(p, Vector3(pos.x, y, pos.z), front, words, letter, PAINTED[key][1], true)
		return
	if key == "label_tonic":
		W.plate(p, pos, front, ["TONIC"], maxf(0.036, height / 15.0), "tonic", Vector2.ZERO, Vector2i(4, 3), true)
		return
	if key == "poster":
		height = maxf(height, 1.4)   # LIVE ON has to carry across the room
	var t := D.sign_size(key)
	var size := Vector2(height * t.x / t.y, height)
	if key == "poster":
		D.decal(W.holder(p, pos, front, size, height * 0.0264, ["LIVE", "ON"], true), size, Vector3.ZERO, D.mat(key, size))
		return
	D.decal(p, size, pos, D.mat(key, size), Vector3(0, _yaw(front), 0))

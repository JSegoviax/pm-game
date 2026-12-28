## What a builder puts into a bare room: moldings and pilasters, tall windows with the moon in
## them, radiators, ducts and pipes, stone piers and the ribs they carry, posts and braces. And
## what the years put there: damp, mold, torn paper, cobwebs, leaves.
##
## It runs once every room stands, reads what already hangs on or stands against each wall, and
## only fills the gaps, so nothing is ever built over a door, a sign, a picture or a shelf. All
## looks, no collision, nothing deeper than people already keep from a wall. The choices come from
## the room's name and the night's layout, not from the night's own dice.
extends RefCounted

const D := preload("res://scripts/dressing.gd")
const P := preload("res://scripts/props.gd")
const AIR := preload("res://scripts/air.gd")
const WALL_H := 4.0
const DADO := 1.18                  # where the panelling painted on the estate's walls stops
const DEEP := 0.5                   # how far out from a wall something counts as against it

const HOUSE := ["wall_foyer", "wall_hall", "wall_records", "wall_welcome", "wall_dorm", "wall_lounge", "wall_sanctum"]
const LAB := ["wall_lab", "wall_infirmary", "wall_cold", "wall_bottling", "wall_monitor"]
const STONE := ["wall_crypt", "wall_rock", "wall_chapel", "wall_stairs"]

const MOON := Color(0.52, 0.66, 1.0)

var main: Node3D
var _meshes: Array = []             # [box in the world] of everything standing in the compound
var _later: Array = []
var _decay := 1.0                   # how far gone the room being fitted out is (regions.gd DECAY)


func _init(m: Node3D) -> void:
	main = m
	for node in m.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or m._lens_skip(mi) or (mi.get_parent() != null and mi.get_parent().has_meta("lens_shell")):
			continue
		var box: AABB = mi.global_transform * mi.mesh.get_aabb()
		if box.size.length() < 60.0:
			_meshes.append(box)


## One wall of a room: a node on its inner face, x along it, y up, z out into the room.
class Wall:
	var node: Node3D
	var long := 0.0
	var key := ""
	var taken: Array[Rect2] = []    # what hangs on it or stands against it, x along, y up

	func clear(x0: float, x1: float, y0: float, y1: float) -> bool:
		if x0 < -long / 2.0 or x1 > long / 2.0:
			return false
		var r := Rect2(x0, y0, x1 - x0, y1 - y0)
		for t in taken:
			if t.intersects(r):
				return false
		return true

	## The stretches of the wall that are clear between those two heights, as [from, to].
	func runs(y0: float, y1: float, least := 0.3) -> Array:
		var cuts: Array = []
		for t in taken:
			if t.position.y < y1 and t.end.y > y0:
				cuts.append([t.position.x, t.end.x])
		cuts.sort_custom(func(a, b) -> bool: return a[0] < b[0])
		var out := []
		var x := -long / 2.0
		for c in cuts:
			if c[0] - x >= least:
				out.append([x, c[0]])
			x = maxf(x, c[1])
		if long / 2.0 - x >= least:
			out.append([x, long / 2.0])
		return out

	func take(x0: float, x1: float, y0: float, y1: float) -> void:
		taken.append(Rect2(x0, y0, x1 - x0, y1 - y0))


func dress(room: Node3D) -> void:
	var half: Vector2 = room.get_meta("half")
	if room.get_meta("sunk", false) or not room.has_meta("wall_key"):
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([str(room.name), GameState.night_seed])
	var key: String = room.get_meta("wall_key")
	_decay = room.get_meta("decay", 1.0)
	var walls: Array[Wall] = _walls(room, half, key)
	if room.get_meta("open_air", false):
		for w in walls:
			_outside(w, r)
	elif key in HOUSE:
		_house(room, walls, half, key, r)
	elif key in LAB or (key == "wall_stairs" and str(room.get_meta("fixture")) == "fluoro"):
		_lab(room, walls, half, key, r)
	elif key in STONE:
		_stone(room, walls, half, key, r)
	elif key != "wall_hedge":
		_timber(room, walls, half, key, r)
	room.set_meta("walls", walls)   # and what is on them, for a sign that has to move (lettering.gd settle)
	_later.append([room, walls, half, key, r])


## The marks go on last, once the cameras know what stands in their way: a stain is flat against its
## wall, but the whole room's marks are one mesh, as big as the room.
## One room a call; false once there are none left.
func wear_one() -> bool:
	if _later.is_empty():
		return false
	var a: Array = _later.pop_front()
	_wear(a[0], a[1], a[2], a[3], a[4])
	return true


func _walls(room: Node3D, half: Vector2, key: String) -> Array[Wall]:
	var out: Array[Wall] = []
	var edges: Dictionary = room.get_meta("open_air_edges", {})
	for side: Array in [["-z", Vector3(0, 0, -half.y), 0.0, half.x], ["+z", Vector3(0, 0, half.y), PI, half.x],
			["-x", Vector3(-half.x, 0, 0), PI / 2, half.y], ["+x", Vector3(half.x, 0, 0), -PI / 2, half.y]]:
		var w := Wall.new()
		w.key = key
		w.long = side[3] * 2.0
		if edges.has(side[0]):
			var kind: String = edges[side[0]]
			if kind not in ["building", "wall"]:
				continue
			if kind == "building" and room.has_meta("building_wall"):
				w.key = room.get_meta("building_wall")
		w.node = Node3D.new()
		w.node.name = "Fittings" + side[0]
		w.node.position = side[1]
		w.node.rotation.y = side[2]
		w.node.set_meta("one_piece", true)
		room.add_child(w.node)
		var into := w.node.global_transform.affine_inverse()
		var zone := AABB(Vector3(-w.long / 2.0, 0.23, -0.05), Vector3(w.long, WALL_H, DEEP))
		for box: AABB in _meshes:
			var b: AABB = into * box
			if b.intersects(zone) and b.end.y > 0.25:
				w.taken.append(Rect2(b.position.x - 0.06, b.position.y - 0.05, b.size.x + 0.12, b.size.y + 0.1))
		for d in main.doors:
			var at: Vector3 = into * (d.pos as Vector3)
			if absf(at.z) < 0.6 and absf(at.x) <= w.long / 2.0 + 0.1:
				w.taken.append(Rect2(at.x - 0.95, 0.0, 1.9, 3.12))
		out.append(w)
	return out


## Somewhere along the wall for a thing that wide, clear between those heights, or NAN.
static func _place(w: Wall, wide: float, y0: float, y1: float, r: RandomNumberGenerator, near_middle := false) -> float:
	var room := (w.long - wide) / 2.0
	if room < 0.0:
		return NAN
	var spots := []
	var x := -room
	while x <= room:
		if w.clear(x - wide / 2.0, x + wide / 2.0, y0, y1):
			spots.append(x)
		x += 0.15
	if spots.is_empty():
		return NAN
	if near_middle:
		spots.sort_custom(func(a, b) -> bool: return absf(a) < absf(b))
		return spots[0]
	return spots[r.randi() % spots.size()]


static func _bar(w: Wall, y: float, tall: float, out: float, m: Material) -> void:
	for run in w.runs(y - tall / 2.0, y + tall / 2.0):
		var n: float = run[1] - run[0]
		D.box(w.node, Vector3(n, tall, out), Vector3((run[0] + run[1]) / 2.0, y, out / 2.0), m)


# ================================================================ the house

func _house(room: Node3D, walls: Array[Wall], half: Vector2, key: String, r: RandomNumberGenerator) -> void:
	var dark := key in ["wall_sanctum", "wall_lounge"]
	var wood := D.mat("wood_dark" if key != "wall_dorm" else "wood_old")
	var plaster := D.mat("marble", Vector2(1, 1), Color(0.78, 0.70, 0.55)) if not dark else wood
	var windows := 0
	var most := 1 if half.x * half.y < 20.0 else 2
	if key == "wall_sanctum":
		most = 0
	var order := walls.duplicate()
	order.sort_custom(func(a, b) -> bool: return a.long > b.long)
	for w: Wall in order:
		if windows < most and w.long >= 5.0:
			var x := _place(w, 1.9, 0.3, 3.05, r, true)
			if not is_nan(x):
				_window(room, w, x, r)
				windows += 1
	for w in walls:
		# Cornice: a deep crown, a bead under it, and a rail to hang pictures from
		_bar(w, 3.93, 0.14, 0.13, plaster)
		_bar(w, 3.81, 0.10, 0.075, plaster)
		_bar(w, 3.735, 0.035, 0.045, wood)
		if not dark:
			_bar(w, 3.34, 0.055, 0.04, wood)   # clear of the door lamps and the curtains, so it runs unbroken
		if key not in ["wall_dorm", "wall_lounge", "wall_sanctum"]:
			_bar(w, DADO, 0.05, 0.05, wood)
			_bar(w, 0.13, 0.26, 0.035, wood)
		# Pilasters, in pairs about the middle where the wall lets them
		if w.long >= 5.0 and key != "wall_dorm":
			var step := w.long / maxf(2.0, roundf(w.long / 2.6))
			var x := -w.long / 2.0 + step
			while x < w.long / 2.0 - 0.5:
				if w.clear(x - 0.24, x + 0.24, 0.3, 3.7):
					_pilaster(w, x, wood)
					w.take(x - 0.24, x + 0.24, 0.0, 3.7)
				x += step
		# A radiator, then a picture, wherever there's still a bare stretch
		if w.long >= 4.0 and r.randf() < 0.7:
			var x := _place(w, 1.2, 0.2, 1.3, r)
			if not is_nan(x):
				_radiator(w, x)
		if w.long >= 4.0 and key != "wall_dorm":
			var x := _place(w, 1.3, 1.35, 2.95, r)
			if not is_nan(x):
				var key_: String = ["portrait", "painting_a", "painting_b", "painting_c", "portrait"][r.randi() % 5]
				var size := Vector2(0.62, 0.84) if key_ == "portrait" or key_ == "painting_a" else Vector2(0.98, 0.7)
				# Further in, one in four has slipped on its nail
				var hang := Node3D.new()
				hang.position = Vector3(x, 2.12, 0.03)
				hang.rotation.z = r.randf_range(0.05, 0.14) * (1 if r.randf() < 0.5 else -1) if r.randf() < 0.25 and _decay > 0.4 else 0.0
				w.node.add_child(hang)
				P.picture(hang, Vector3.ZERO, size, key_, Vector3(0, 0, 1))
				w.take(x - 0.65, x + 0.65, 1.5, 2.7)


func _pilaster(w: Wall, x: float, m: Material) -> void:
	D.box(w.node, Vector3(0.26, 3.45, 0.06), Vector3(x, 1.95, 0.03), m)
	D.box(w.node, Vector3(0.13, 2.3, 0.025), Vector3(x, 2.25, 0.07), m)
	D.box(w.node, Vector3(0.34, 0.34, 0.09), Vector3(x, 0.17, 0.045), m)
	D.box(w.node, Vector3(0.34, 0.10, 0.10), Vector3(x, 3.56, 0.05), m)
	D.box(w.node, Vector3(0.40, 0.07, 0.13), Vector3(x, 3.645, 0.065), m)


## A tall sash window: the grounds and the moon outside, curtains, and light falling in.
func _window(room: Node3D, w: Wall, x: float, r: RandomNumberGenerator) -> void:
	const WIDE := 1.0
	const LOW := 0.92
	const HIGH := 2.86
	var tall := HIGH - LOW
	var mid := (LOW + HIGH) / 2.0
	var wood := D.mat("wood_dark")
	D.decal(w.node, Vector2(WIDE, tall), Vector3(x, mid, 0.012), D.self_lit("glass_night", Vector2(WIDE, tall), 1.5))
	for s in [-1.0, 1.0]:
		D.box(w.node, Vector3(0.12, tall + 0.2, 0.09), Vector3(x + s * (WIDE / 2 + 0.05), mid, 0.045), wood)
	D.box(w.node, Vector3(WIDE + 0.32, 0.12, 0.11), Vector3(x, HIGH + 0.05, 0.055), wood)
	D.box(w.node, Vector3(WIDE + 0.36, 0.07, 0.17), Vector3(x, LOW - 0.03, 0.085), wood)
	D.box(w.node, Vector3(WIDE, 0.06, 0.05), Vector3(x, mid, 0.03), wood)       # where the sashes meet
	# Curtains, in folds; further in, sometimes one has come off half its rings
	var cloth := D.mat("velvet", Vector2(1, 1), Color(0.55, 0.42, 0.42))
	var torn := r.randi() % 5 if _decay > 0.4 else 5
	for s in [-1.0, 1.0]:
		var drop := tall + 0.36
		for i in 4:
			var out := 0.10 if i % 2 == 0 else 0.055
			var short := 0.5 * i / 3.0 if (torn == 0 and s < 0) or (torn == 1 and s > 0) else 0.0
			D.box(w.node, Vector3(0.105, drop - short, 0.05), Vector3(x + s * (WIDE / 2 + 0.29 - i * 0.095), HIGH + 0.16 - (drop - short) / 2.0 - short, 0.07 + out), cloth)
	D.box(w.node, Vector3(WIDE + 0.8, 0.04, 0.04), Vector3(x, HIGH + 0.2, 0.15), D.mat("brass"))
	w.take(x - 0.95, x + 0.95, 0.75, 3.15)
	if w.clear(x - 0.55, x + 0.55, 0.2, 0.7):
		_radiator(w, x)
	# The moon comes in high and lands on the floor as the window's own shape, bars and all
	var slant := r.randf_range(-0.35, 0.35)
	main._moonbeams.append([w.node, x, Vector2(WIDE, tall), LOW, slant])


func _radiator(w: Wall, x: float) -> void:
	var iron := D.mat("painted_cream", Vector2(1, 1), Color(0.62, 0.58, 0.48))
	for i in 9:
		D.box(w.node, Vector3(0.075, 0.52, 0.12), Vector3(x + (i - 4) * 0.105, 0.37, 0.10), iron)
	D.box(w.node, Vector3(0.94, 0.05, 0.08), Vector3(x, 0.17, 0.10), iron)
	D.box(w.node, Vector3(0.94, 0.05, 0.08), Vector3(x, 0.57, 0.10), iron)
	D.box(w.node, Vector3(0.05, 0.2, 0.05), Vector3(x + 0.53, 0.1, 0.10), D.mat("brass"))
	w.take(x - 0.6, x + 0.6, 0.0, 0.7)


# ================================================================ the lab

func _lab(room: Node3D, walls: Array[Wall], half: Vector2, key: String, r: RandomNumberGenerator) -> void:
	var steel := D.mat("steel", Vector2(1, 1), Color(0.62, 0.66, 0.66))
	var dark := D.mat("steel_dark")
	var rust := D.mat("iron", Vector2(1, 1), Color(0.75, 0.42, 0.28))
	var order := walls.duplicate()
	order.sort_custom(func(a, b) -> bool: return a.long > b.long)
	# Along one long wall a duct, along the other the pipes
	var duct: Wall = order[0]
	if duct.clear(-duct.long / 2.0, duct.long / 2.0, 3.5, 3.98):
		D.box(duct.node, Vector3(duct.long, 0.36, 0.34), Vector3(0, 3.78, 0.2), steel)
		var x := -duct.long / 2.0 + 0.7
		while x < duct.long / 2.0:
			D.box(duct.node, Vector3(0.05, 0.40, 0.38), Vector3(x, 3.78, 0.2), dark)
			x += 1.4
		for i in maxi(1, int(duct.long / 5.0)):
			var gx := r.randf_range(-duct.long / 2.0 + 0.8, duct.long / 2.0 - 0.8)
			D.decal(duct.node, Vector2(0.62, 0.24), Vector3(gx, 3.78, 0.375), D.mat("grille", Vector2(0.62, 0.24)))
	var pipes: Wall = order[1]
	for p: Array in [[3.62, 0.055, 0.12, rust], [3.46, 0.035, 0.10, D.mat("painted_green")], [3.36, 0.022, 0.08, D.mat("brass")]]:
		for run in pipes.runs(p[0] - 0.08, p[0] + 0.08, 0.6):
			var n: float = run[1] - run[0]
			D.cyl(pipes.node, p[1], n, Vector3((run[0] + run[1]) / 2.0, p[0], p[2]), p[3], 6, -1.0, Vector3(0, 0, PI / 2))
	var bx := -pipes.long / 2.0 + 0.5
	while bx < pipes.long / 2.0:
		if pipes.clear(bx - 0.05, bx + 0.05, 3.3, 3.7):
			D.box(pipes.node, Vector3(0.05, 0.42, 0.05), Vector3(bx, 3.5, 0.025), dark)
		bx += 1.5
	# One pipe comes down to a valve
	for w: Wall in [pipes, order[2]]:
		var x := _place(w, 0.5, 0.2, 3.35, r)
		if is_nan(x):
			continue
		D.cyl(w.node, 0.05, 3.62, Vector3(x, 1.81, 0.12), rust, 6)
		D.cyl(w.node, 0.075, 0.12, Vector3(x, 1.25, 0.12), dark, 6)
		D.cyl(w.node, 0.13, 0.03, Vector3(x, 1.25, 0.24), D.mat("painted_green", Vector2(1, 1), Color(1.0, 0.45, 0.35)), 8, -1.0, Vector3(PI / 2, 0, 0))
		D.box(w.node, Vector3(0.03, 0.03, 0.12), Vector3(x, 1.25, 0.18), dark)
		w.take(x - 0.25, x + 0.25, 0.0, 3.7)
		break
	for w in walls:
		if key in ["wall_lab", "wall_infirmary", "wall_monitor"]:
			# The rail trolleys bump along, and a steel kick strip
			_bar(w, 0.92, 0.13, 0.045, D.mat("wood_light" if key == "wall_infirmary" else "plastic_beige"))
			_bar(w, 0.92, 0.03, 0.06, dark)
		var x := _place(w, 0.7, 1.2, 2.3, r)
		if w.long >= 4.0 and not is_nan(x) and r.randf() < 0.6:
			_breaker(w, x, r)
		var gx := _place(w, 0.8, 0.25, 0.75, r)
		if w.long >= 4.0 and not is_nan(gx) and r.randf() < 0.5:
			D.box(w.node, Vector3(0.66, 0.4, 0.03), Vector3(gx, 0.5, 0.015), dark)
			D.decal(w.node, Vector2(0.58, 0.32), Vector3(gx, 0.5, 0.034), D.mat("grille", Vector2(0.58, 0.32)))
			w.take(gx - 0.4, gx + 0.4, 0.2, 0.75)


## A fuse board with its conduit up to the ceiling, and one lamp still on.
func _breaker(w: Wall, x: float, r: RandomNumberGenerator) -> void:
	D.box(w.node, Vector3(0.46, 0.62, 0.11), Vector3(x, 1.75, 0.055), D.mat("steel", Vector2(1, 1), Color(0.50, 0.56, 0.52)))
	D.box(w.node, Vector3(0.38, 0.52, 0.02), Vector3(x, 1.76, 0.12), D.mat("locker_lab", Vector2(0.38, 0.52)))
	D.box(w.node, Vector3(0.05, 0.03, 0.02), Vector3(x - 0.12, 1.93, 0.135), D.flat(Color(0.35, 1.0, 0.45) if r.randf() < 0.6 else Color(1.0, 0.55, 0.2), 2.0))
	D.cyl(w.node, 0.025, 3.9 - 2.06, Vector3(x + 0.12, 2.98, 0.045), D.mat("steel_dark"), 5)
	w.take(x - 0.3, x + 0.3, 1.35, 3.95)


# ================================================================ below

func _stone(room: Node3D, walls: Array[Wall], half: Vector2, key: String, r: RandomNumberGenerator) -> void:
	var stone := D.mat("stone_dark" if key != "wall_chapel" else "stone")
	# Piers along the two long walls, each pair carrying a rib over the room
	var along_z := half.y >= half.x
	var a: Wall = walls[2] if along_z else walls[0]
	var b: Wall = walls[3] if along_z else walls[1]
	var long := a.long
	var span := half.x * 2.0 if along_z else half.y * 2.0
	var n := maxi(1, int(roundf(long / 2.8)) - 1)
	if key != "wall_rock":
		for i in n:
			var x := -long / 2.0 + long * (i + 1) / (n + 1)
			var both := 0
			for w: Wall in [a, b]:
				var at := x if w == a else -x
				if w.clear(at - 0.3, at + 0.3, 0.25, 3.6):
					_pier(w, at, stone)
					w.take(at - 0.3, at + 0.3, 0.0, 3.9)
					both += 1
			if both == 2:
				# The rib: flat over the middle, coming down at both ends to meet its piers
				var rib := Node3D.new()
				rib.set_meta("one_piece", true)
				room.add_child(rib)
				rib.global_transform = a.node.global_transform
				D.box(rib, Vector3(0.30, 0.16, span), Vector3(x, 3.93, span / 2.0), stone)
				for s in [0.0, 1.0]:
					var z: float = 0.42 if s == 0.0 else span - 0.42
					D.box(rib, Vector3(0.28, 0.22, 0.95), Vector3(x, 3.70, z), stone, Vector3(-0.62 if s == 0.0 else 0.62, 0, 0))
	else:
		# Raw rock: roots through the roof, thickest at the corners
		var bark := D.mat("wood_old", Vector2(1, 1), Color(0.55, 0.42, 0.32))
		for i in int(6 + half.x * half.y * 0.5):
			var p := Vector3(r.randf_range(-half.x, half.x), WALL_H, r.randf_range(-half.y, half.y))
			if r.randf() < 0.7:
				if r.randf() < 0.5:
					p.x = signf(p.x) * (half.x - r.randf_range(0.05, 0.3))
				else:
					p.z = signf(p.z) * (half.y - r.randf_range(0.05, 0.3))
			var near_wall := half.x - absf(p.x) < 0.35 or half.y - absf(p.z) < 0.35
			var n_long := r.randf_range(0.5, 1.7) if near_wall else r.randf_range(0.2, 0.5)
			D.cyl(room, 0.012, n_long, p - Vector3(0, n_long / 2.0, 0), bark, 4, r.randf_range(0.03, 0.07), Vector3(r.randf_range(-0.2, 0.2), r.randf() * TAU, r.randf_range(-0.2, 0.2)))
	# Rubble in the corners, where nobody walks
	for c in 4:
		if r.randf() < 0.35:
			continue
		var at := Vector3((half.x - 0.12) * (1 if c % 2 else -1), 0, (half.y - 0.12) * (1 if c > 1 else -1))
		if _near_door(room, at, 1.3):
			continue
		for i in r.randi_range(4, 8):
			var s := r.randf_range(0.07, 0.24)
			var off := Vector3(-signf(at.x) * absf(r.randfn(0.0, 0.22)), s * 0.35, -signf(at.z) * absf(r.randfn(0.0, 0.22)))
			D.box(room, Vector3(s, s * 0.8, s * 1.1), at + off, stone, Vector3(r.randf(), r.randf() * TAU, r.randf() * 0.6))


func _near_door(room: Node3D, at: Vector3, reach: float) -> bool:
	var p := room.global_position + at
	for d in main.doors:
		if Vector2(d.pos.x - p.x, d.pos.z - p.z).length() < reach:
			return true
	return false


func _pier(w: Wall, x: float, m: Material) -> void:
	D.box(w.node, Vector3(0.40, 3.3, 0.16), Vector3(x, 1.65, 0.08), m)
	D.box(w.node, Vector3(0.52, 0.42, 0.22), Vector3(x, 0.21, 0.11), m)
	D.box(w.node, Vector3(0.50, 0.14, 0.26), Vector3(x, 3.32, 0.13), m)


# ================================================================ sheds, and outside

func _timber(room: Node3D, walls: Array[Wall], half: Vector2, key: String, r: RandomNumberGenerator) -> void:
	var beam := D.mat("wood_old" if key == "wall_boards" else "wood_dark")
	for w in walls:
		_bar(w, 3.90, 0.2, 0.14, beam)
		_bar(w, 2.45, 0.14, 0.08, beam)
		_bar(w, 0.08, 0.16, 0.10, beam)
		var step := w.long / maxf(1.0, roundf(w.long / 2.0))
		var x := -w.long / 2.0 + step
		var last := NAN
		while x < w.long / 2.0 - 0.2:
			if w.clear(x - 0.1, x + 0.1, 0.2, 3.8):
				D.box(w.node, Vector3(0.15, 3.9, 0.11), Vector3(x, 1.95, 0.055), beam)
				if not is_nan(last) and x - last < 2.6 and w.clear(last + 0.1, x - 0.1, 0.4, 2.4) and r.randf() < 0.6:
					var up := atan2(1.9, x - last)
					D.box(w.node, Vector3(Vector2(x - last, 1.9).length(), 0.12, 0.05), Vector3((x + last) / 2.0, 1.42, 0.03), beam, Vector3(0, 0, up if r.randf() < 0.5 else -up))
				last = x
			x += step


func _outside(w: Wall, r: RandomNumberGenerator) -> void:
	if w.key not in ["wall_brick", "wall_stairs", "wall_boards"]:
		return
	if w.key == "wall_boards":
		return
	var stone := D.mat("stone_dark")
	D.box(w.node, Vector3(w.long, 0.14, 0.42), Vector3(0, WALL_H + 0.05, -0.05), stone)
	_bar(w, 0.22, 0.44, 0.07, stone)
	var n := maxi(1, int(w.long / 3.2))
	for i in n:
		var x := -w.long / 2.0 + w.long * (i + 0.5) / n
		if w.clear(x - 0.3, x + 0.3, 0.3, 3.9):
			D.box(w.node, Vector3(0.44, 3.95, 0.12), Vector3(x, 1.97, 0.06), D.mat(w.key, Vector2(2, WALL_H)))
			D.box(w.node, Vector3(0.54, 0.12, 0.2), Vector3(x, 3.4, 0.1), stone)
			w.take(x - 0.3, x + 0.3, 0.0, 4.0)


# ================================================================ what the years did

## Where each mark is on the sheet (tools/textures/library.py MARKS), 4 across and 3 down.
const MARKS := ["damp", "mold", "blood", "drag", "hands", "dust", "tear", "web", "scorch", "leaves", "ivy", "damp2"]

var _st: SurfaceTool
var _marked := 0


func _wear(room: Node3D, walls: Array[Wall], half: Vector2, key: String, r: RandomNumberGenerator) -> void:
	# As many marks as the room is worn: none in the front rooms, a stain or two behind them
	var decay: float = room.get_meta("decay", 1.0)
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_marked = 0
	var share := clampf((decay - 0.15) / 0.65, 0.0, 1.25)
	var open: bool = room.get_meta("open_air", false)
	var into := room.global_transform.affine_inverse()
	for w in walls:
		var xf := into * w.node.global_transform
		var bits := []
		if open:
			if w.key == "wall_brick" or w.key == "wall_stairs":
				bits = ["ivy", "ivy", "damp"]
		elif key in ["wall_foyer", "wall_hall", "wall_records", "wall_welcome"]:
			bits = ["tear", "damp", "damp2", "mold"]
		elif key in LAB or key == "wall_dorm":
			bits = ["damp", "damp2", "mold", "damp"]
		elif key in STONE:
			bits = ["damp", "mold", "scorch"]
		else:
			bits = ["damp", "mold"]
		if decay < 0.5 and not open:
			bits = ["damp", "damp2"]   # it starts with the damp
		for i in _some((1 + int(w.long / 4.0)) * share, r):
			if bits.is_empty():
				break
			var kind: String = bits[r.randi() % bits.size()]
			var size := Vector2.ONE * r.randf_range(1.1, 2.0)
			var y := WALL_H - 0.25 - size.y / 2.0
			match kind:
				"tear":
					size = Vector2(r.randf_range(0.8, 1.2), r.randf_range(1.0, 1.6))
					y = r.randf_range(2.0, 2.35)
				"mold":
					y = r.randf_range(0.8, 1.6) if r.randf() < 0.5 else r.randf_range(2.6, 3.2)
				"scorch":
					y = r.randf_range(1.6, 2.6)
				"ivy":
					size = Vector2(r.randf_range(2.0, 3.0), r.randf_range(2.6, 3.8))
					y = size.y / 2.0
			var x := r.randf_range(-w.long / 2.0 + size.x / 2.0, w.long / 2.0 - size.x / 2.0) if w.long > size.x else 0.0
			if kind == "tear" and not w.clear(x - size.x / 2.0, x + size.x / 2.0, y - size.y / 2.0, y + size.y / 2.0):
				continue
			_mark(kind, xf * Transform3D(Basis(), Vector3(x, y, 0.012 + 0.002 * i)), size, r.randf() < 0.5)
		if not open and r.randf() < 0.75 * share:
			var s := r.randf_range(0.7, 1.3)
			var left := r.randf() < 0.5
			_mark("web", xf * Transform3D(Basis(), Vector3((-1 if left else 1) * (w.long / 2.0 - s / 2.0), 3.72 - s / 2.0, 0.05)), Vector2(s, s), not left)
	# The floor
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	var floor_bits := ["dust", "damp", "mold"]
	if open:
		floor_bits = ["leaves", "leaves", "leaves"]
	elif key in LAB:
		floor_bits = ["damp", "blood", "drag", "mold"]
	elif key in STONE:
		floor_bits = ["damp", "mold", "drag"]
	if decay < 0.5 and not open:
		floor_bits = ["dust", "dust", "damp"]
	for i in (int(2 + half.x * half.y / 7.0) if open else _some((2 + half.x * half.y / 7.0) * share, r)):
		var kind: String = floor_bits[r.randi() % floor_bits.size()]
		if kind in ["blood", "drag"] and r.randf() < 0.6:
			kind = "damp"
		var s := r.randf_range(1.0, 2.2)
		var p := Vector3(r.randf_range(-half.x + s * 0.5, half.x - s * 0.5), 0.012 + 0.0015 * i, r.randf_range(-half.y + s * 0.5, half.y - s * 0.5))
		_mark(kind, Transform3D(Basis(Vector3.UP, r.randf() * TAU) * flat, p), Vector2(s, s), false)
	if _marked > 0:
		_st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = "Wear"
		mi.mesh = D.commit(_st)
		mi.material_override = _marks_mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(mi)
	# Standing water, where there's water about
	if (decay > 0.3 or open) and room.get_meta("floor_key", "") in ["floor_water", "floor_mud", "floor_crypt", "floor_stone", "floor_gravel", "floor_cold"]:
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in int(1 + half.x * half.y / 9.0):
			var s := r.randf_range(0.9, 2.2)
			var p := Vector3(r.randf_range(-half.x + s * 0.5, half.x - s * 0.5), 0.022 + 0.001 * i, r.randf_range(-half.y + s * 0.5, half.y - s * 0.5))
			_quad(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * flat, p), Vector2(s, s), Rect2(0, 0, 1, 1), false)
		var pool := MeshInstance3D.new()
		pool.name = "Puddles"
		pool.mesh = D.commit(_st)
		pool.material_override = _puddle_mat()
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(pool)


## A number of marks for a share that isn't whole: 1.3 is one, and three times in ten a second.
static func _some(n: float, r: RandomNumberGenerator) -> int:
	return int(n) + (1 if r.randf() < n - int(n) else 0)


func _mark(kind: String, xf: Transform3D, size: Vector2, flip: bool) -> void:
	_marked += 1
	var i := MARKS.find(kind)
	_quad(xf, size, Rect2((i % 4) / 4.0, (i / 4) / 3.0, 0.25, 1.0 / 3.0).grow(-0.002), flip)


func _quad(xf: Transform3D, size: Vector2, uv: Rect2, flip: bool) -> void:
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		_st.set_normal(xf.basis.z.normalized())
		_st.set_uv(uv.position + Vector2(1.0 - c.x if flip else c.x, c.y) * uv.size)
		_st.add_vertex(xf * Vector3((c.x - 0.5) * size.x, (0.5 - c.y) * size.y, 0))


static var _marks_m: StandardMaterial3D
static var _puddle_m: StandardMaterial3D


static func _see_through(key: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var info := D.about(key)
	m.albedo_texture = D.tex(key)
	m.texture_filter = D.FILTER
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.roughness = float(info.get("rough", 1.0))
	m.metallic_specular = float(info.get("spec", 0.3))
	return m


static func _marks_mat() -> Material:
	if _marks_m == null:
		_marks_m = _see_through("marks")
		_marks_m.render_priority = -2
	return _marks_m


static func _puddle_mat() -> Material:
	if _puddle_m == null:
		_puddle_m = _see_through("puddle")
		_puddle_m.render_priority = -1
	return _puddle_m

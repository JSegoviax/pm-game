extends RefCounted
## Random rooms of the Grounds: the gardens, yards and outbuildings around the compound, at night.
## The format is described in regions.gd. Keep furniture at least 1.6 m clear of every socket,
## used or not, so whichever doors tonight's plan opens can be walked through.
## Outdoor rooms have a night sky for a ceiling and no fixtures: cool moonlight and a warm lantern.
## The hedge, the brick or the boards are the edge of the world; you can't see past them.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/dressing.gd")
const PL := preload("res://scripts/plants.gd")

const MOON := Color(0.55, 0.62, 0.8)
const LAMP := Color(1.0, 0.72, 0.42)
const WARM := Color(1.0, 0.78, 0.5)
const TONIC := Color(0.5, 1.0, 0.45)
const GLASS := Color(0.22, 0.28, 0.40)

const TEMPLATES := [
	# ------------------------------------------------------------ paths
	{"id": "gravel_drive", "name": "Gravel Drive", "region": "grounds", "tags": ["corridor", "combat"],
		"size": Vector2(4, 12), "floor": "floor_gravel", "wall": "wall_hedge", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94), Vector3(-1.94, 0, 1.0)],
		"variants": ["raked", "rutted"], "build": "build_gravel_drive"},
	{"id": "hedge_walk", "name": "Hedge Walk", "region": "grounds", "tags": ["corridor", "combat"],
		"size": Vector2(4, 10), "floor": "floor_grass", "wall": "wall_hedge", "ceil": "ceil_night", "fixture": "none",   # any narrower and no camera can see the side door
		"sockets": [Vector3(0, 0, -4.94), Vector3(0, 0, 4.94), Vector3(1.94, 0, 0.0)],
		"variants": ["clipped", "overgrown"], "build": "build_hedge_walk"},
	{"id": "covered_walkway", "name": "Covered Walkway", "region": "grounds", "tags": ["corridor", "combat"],
		"size": Vector2(3, 12), "floor": "floor_boards_old", "wall": "wall_hedge", "ceil": "ceil_beams", "fixture": "none",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94), Vector3(-1.44, 0, 2.0)],
		"variants": ["lit", "dark"], "build": "build_covered_walkway"},
	{"id": "footbridge", "name": "Footbridge", "region": "grounds", "tags": ["corridor", "combat"],
		"size": Vector2(4, 12), "floor": "floor_boards_old", "wall": "wall_hedge", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94)],
		"variants": ["misty", "broken"], "edges": {"-x": "water", "+x": "water", "-z": "hedge", "+z": "hedge"},
		"build": "build_footbridge"},
	{"id": "service_lane", "name": "Service Lane", "region": "grounds", "tags": ["corridor", "combat"],
		"size": Vector2(4, 10), "floor": "floor_mud", "wall": "wall_brick", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(0, 0, -4.94), Vector3(0, 0, 4.94), Vector3(1.94, 0, 1.0)],
		"variants": ["stacked", "spilled"], "edges": {"-x": "building", "+x": "building", "-z": "fence", "+z": "fence"},
		"build": "build_service_lane"},
	# ------------------------------------------------------------ places
	{"id": "greenhouse", "name": "Greenhouse", "region": "grounds", "tags": ["garden"],
		"size": Vector2(8, 8), "floor": "floor_stone", "wall": "wall_brick", "ceil": "ceil_glass", "fixture": "none",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-3.94, 0, 0.5)],
		"variants": ["tended", "gone_wild"], "build": "build_greenhouse"},
	{"id": "herb_garden", "name": "Herb Garden", "region": "grounds", "tags": ["garden"],
		"size": Vector2(7, 7), "floor": "floor_grass", "wall": "wall_hedge", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(0, 0, -3.44), Vector3(3.44, 0, 0.8)],
		"variants": ["tended", "dug_up"], "build": "build_herb_garden"},
	{"id": "gardeners_shed", "name": "Gardener's Shed", "region": "grounds", "tags": ["storage", "dead_end"],
		"size": Vector2(4, 4), "floor": "floor_boards_old", "wall": "wall_boards", "ceil": "ceil_beams", "fixture": "none",
		"sockets": [Vector3(0, 0, 1.94)],
		"variants": ["orderly", "rummaged"], "build": "build_gardeners_shed"},
	{"id": "well_yard", "name": "Well Yard", "region": "grounds", "tags": ["dead_end"],
		"size": Vector2(6, 6), "floor": "floor_stone", "wall": "wall_brick", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(0, 0, 2.94)],
		"variants": ["bucket_up", "rope_cut"], "edges": {"-z": "building", "+z": "fence", "-x": "fence", "+x": "fence"},
		"build": "build_well_yard"},
	{"id": "graveyard", "name": "Graveyard", "region": "grounds", "tags": ["combat"],
		"size": Vector2(10, 10), "floor": "floor_grass", "wall": "wall_hedge", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(0, 0, 4.94), Vector3(-4.94, 0, -1.0), Vector3(4.94, 0, 2.0)],
		"variants": ["still", "dug"], "edges": {"-z": "fence", "+z": "fence", "-x": "fence", "+x": "fence"},
		"build": "build_graveyard"},
	{"id": "gatehouse", "name": "Gatehouse", "region": "grounds", "tags": ["safe"],
		"size": Vector2(5, 6), "floor": "floor_stone", "wall": "wall_brick", "ceil": "ceil_beams", "fixture": "pendant",
		"sockets": [Vector3(0, 0, -2.94), Vector3(0, 0, 2.94)],
		"variants": ["west_desk", "east_desk"], "build": "build_gatehouse"},
	{"id": "boathouse", "name": "Boathouse", "region": "grounds", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_boards_old", "wall": "wall_boards", "ceil": "ceil_beams", "fixture": "none",
		"sockets": [Vector3(0, 0, 3.94), Vector3(3.94, 0, 0.5)],
		"variants": ["moored", "sunk"], "build": "build_boathouse"},
	{"id": "pier", "name": "Pier", "region": "grounds", "tags": ["dead_end"],
		"size": Vector2(4, 10), "floor": "floor_boards_old", "wall": "wall_rock", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(0, 0, 4.94)],
		"variants": ["boat", "empty"], "edges": {"-z": "water", "-x": "water", "+x": "water", "+z": "building", "building_wall": "wall_boards"},
		"build": "build_pier"},
	{"id": "stables", "name": "Stables", "region": "grounds", "tags": ["combat"],
		"size": Vector2(10, 6), "floor": "floor_mud", "wall": "wall_boards", "ceil": "ceil_beams", "fixture": "none",
		"sockets": [Vector3(-4.94, 0, 0.5), Vector3(4.94, 0, 0.5), Vector3(2.5, 0, 2.94)],
		"variants": ["bedded", "empty"], "build": "build_stables"},
	{"id": "tack_room", "name": "Tack Room", "region": "grounds", "tags": ["storage"],
		"size": Vector2(4, 5), "floor": "floor_boards_old", "wall": "wall_boards", "ceil": "ceil_beams", "fixture": "none",
		"sockets": [Vector3(0, 0, 2.44), Vector3(1.94, 0, -1.0)],
		"variants": ["kept", "stripped"], "build": "build_tack_room"},
	{"id": "kennel", "name": "Kennel", "region": "grounds", "tags": ["combat"],
		"size": Vector2(8, 6), "floor": "floor_mud", "wall": "wall_brick", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(-3.94, 0, 0.5), Vector3(1.0, 0, 2.94)],
		"variants": ["shut", "open"], "edges": {"-x": "building", "-z": "fence", "+z": "fence", "+x": "fence"},
		"build": "build_kennel"},
	{"id": "water_tower_base", "name": "Water Tower Base", "region": "grounds", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_gravel", "wall": "wall_brick", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(0, 0, -3.94), Vector3(-3.94, 0, 1.0), Vector3(3.94, 0, 1.0)],
		"variants": ["dripping", "stained"], "edges": {"+z": "building", "-z": "fence", "-x": "fence", "+x": "fence"},
		"build": "build_water_tower_base"},
	{"id": "bottling_yard", "name": "Bottling Yard", "region": "grounds", "tags": ["combat"],
		"size": Vector2(10, 8), "floor": "floor_stone", "wall": "wall_brick", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(-4.94, 0, 0.0), Vector3(4.94, 0, -1.0), Vector3(0, 0, 3.94)],
		"variants": ["stacked", "toppled"], "edges": {"-z": "building", "+z": "fence", "-x": "fence", "+x": "fence"},
		"build": "build_bottling_yard"},
	{"id": "loading_dock", "name": "Loading Dock", "region": "grounds", "tags": ["storage", "combat"],
		"size": Vector2(10, 6), "floor": "floor_stone", "wall": "wall_brick", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(-4.94, 0, 1.0), Vector3(4.94, 0, 1.0), Vector3(0, 0, 2.94)],
		"variants": ["loaded", "cleared"], "edges": {"-z": "building", "+z": "fence", "-x": "fence", "+x": "fence"},
		"build": "build_loading_dock"},
	{"id": "orchard", "name": "Orchard", "region": "grounds", "tags": ["garden"],
		"size": Vector2(10, 10), "floor": "floor_grass", "wall": "wall_hedge", "ceil": "ceil_night", "fixture": "none",
		"sockets": [Vector3(0, 0, 4.94), Vector3(4.94, 0, -1.0)],
		"variants": ["bare", "felled"], "build": "build_orchard"},
	{"id": "bell_tower_foot", "name": "Bell Tower Foot", "region": "grounds", "tags": ["combat"],
		"size": Vector2(6, 6), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_beams", "fixture": "none",
		"sockets": [Vector3(0, 0, 2.94), Vector3(-2.94, 0, 0.0)],
		"variants": ["still", "fallen"], "build": "build_bell_tower_foot"},
	{"id": "groundskeepers_cottage", "name": "Groundskeeper's Cottage", "region": "grounds", "tags": ["safe"],
		"size": Vector2(6, 5), "floor": "floor_boards_old", "wall": "wall_boards", "ceil": "ceil_beams", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.44), Vector3(2.94, 0, -0.5)],
		"variants": ["kept", "packed"], "build": "build_groundskeepers_cottage"},
]


# ================================================================ shared pieces

## Moonlight from above (or through a window when pos is low). Draws nothing.
static func _moon(m: Node3D, room: Node3D, pos: Vector3, energy: float, range_: float) -> void:
	m._light(room, pos, MOON, energy, range_)


## A storm lantern: iron base and cap round a glass. pos is the glass's centre.
static func _lantern_body(room: Node3D, pos: Vector3, lit := true, rot := Vector3.ZERO) -> void:
	var iron := D.mat("iron")
	D.box(room, Vector3(0.2, 0.03, 0.2), pos - Vector3(0, 0.13, 0), iron, rot)
	D.box(room, Vector3(0.15, 0.22, 0.15), pos, D.flat(Color(1.0, 0.74, 0.4), 1.8) if lit else D.flat(Color(0.18, 0.16, 0.13)), rot)
	D.cyl(room, 0.11, 0.08, pos + Vector3(0, 0.15, 0), iron, 6, 0.03, rot)
	D.box(room, Vector3(0.02, 0.1, 0.02), pos + Vector3(0, 0.23, 0), iron, rot)


## A lantern on an iron bracket. pos is the glass, about 0.25 m out from the wall; `front` into the room.
static func _wall_lantern(m: Node3D, room: Node3D, pos: Vector3, front: Vector3, energy := 1.0, flicker := false) -> void:
	var iron := D.mat("iron")
	var plate := Vector3(0.03, 0.3, 0.12) if absf(front.x) > 0.5 else Vector3(0.12, 0.3, 0.03)
	D.box(room, plate, pos - front * 0.24 + Vector3(0, 0.2, 0), iron)
	var arm := Vector3(0.24, 0.03, 0.03) if absf(front.x) > 0.5 else Vector3(0.03, 0.03, 0.24)
	D.box(room, arm, pos - front * 0.12 + Vector3(0, 0.3, 0), iron)
	_lantern_body(room, pos)
	m._light(room, pos + front * 0.15, LAMP, energy, 7.0, flicker)


## A lantern hung on a chain from the roof (or from nothing, on a black night). pos is the glass.
static func _hang_lantern(m: Node3D, room: Node3D, pos: Vector3, energy := 1.0, flicker := false) -> void:
	var chain := 3.6 - pos.y - 0.25
	D.box(room, Vector3(0.015, chain, 0.015), Vector3(pos.x, pos.y + 0.25 + chain / 2, pos.z), D.mat("iron"))
	_lantern_body(room, pos)
	m._light(room, pos, LAMP, energy, 7.0, flicker)


## An iron lamp post with a lantern on top. foot on the ground; it stops you, thinly.
static func _post_lantern(m: Node3D, room: Node3D, foot: Vector3, energy := 1.0, flicker := false) -> void:
	m._solid(room, Vector3(0.2, 2.4, 0.2), foot + Vector3(0, 1.2, 0))
	D.box(room, Vector3(0.26, 0.14, 0.26), foot + Vector3(0, 0.07, 0), D.mat("stone_dark"))
	D.box(room, Vector3(0.07, 2.4, 0.07), foot + Vector3(0, 1.2, 0), D.mat("iron"))
	_lantern_body(room, foot + Vector3(0, 2.55, 0))
	m._light(room, foot + Vector3(0, 2.5, 0), LAMP, energy, 8.0, flicker)


## A lantern knocked over on the ground, still burning low.
static func _dropped_lantern(m: Node3D, room: Node3D, pos: Vector3, energy := 0.6) -> void:
	_lantern_body(room, Vector3(pos.x, 0.09, pos.z), true, Vector3(0, 0.4, 1.45))
	m._light(room, Vector3(pos.x, 0.35, pos.z), LAMP, energy, 5.0, true)


## A small window with moonlight in it. pos is its centre on the wall; `front` into the room.
static func _window(room: Node3D, pos: Vector3, front: Vector3, size: Vector2) -> void:
	var across_z := absf(front.x) > 0.5
	var frame := Vector3(0.05, size.y + 0.12, size.x + 0.12) if across_z else Vector3(size.x + 0.12, size.y + 0.12, 0.05)
	D.box(room, frame, pos - front * 0.005, D.mat("wood_dark"))
	var pane := Vector3(0.02, size.y, size.x) if across_z else Vector3(size.x, size.y, 0.02)
	D.box(room, pane, pos + front * 0.02, D.flat(Color(0.30, 0.36, 0.52), 0.6))
	D.box(room, Vector3(0.03, size.y, 0.04) if across_z else Vector3(0.04, size.y, 0.03), pos + front * 0.035, D.mat("wood_dark"))
	D.box(room, Vector3(0.03, 0.04, size.x) if across_z else Vector3(size.x, 0.04, 0.03), pos + front * 0.035, D.mat("wood_dark"))


## A solid block that looks like what it is made of.
static func _block(m: Node3D, room: Node3D, size: Vector3, pos: Vector3, key: String, yaw := 0.0) -> void:
	m._solid(room, size, pos, yaw)
	D.box(room, size, pos, D.mat(key), Vector3(0, yaw, 0))


## A headstone with a rounded top. foot on the grass; tilt leans it (looks only).
static func _headstone(m: Node3D, room: Node3D, foot: Vector3, tilt := 0.0) -> void:
	m._solid(room, Vector3(0.6, 1.05, 0.22), foot + Vector3(0, 0.525, 0))
	var s := D.mat("stone_dark")
	var rot := Vector3(tilt, 0, tilt * 0.4)
	D.box(room, Vector3(0.6, 0.75, 0.18), foot + Vector3(0, 0.375, 0), s, rot)
	D.cyl(room, 0.3, 0.18, foot + Vector3(0, 0.75, tilt * 0.6), s, 8, -1.0, Vector3(PI / 2, 0, 0) + rot)
	D.box(room, Vector3(0.7, 0.06, 0.3), foot + Vector3(0, 0.03, 0), D.mat("stone"))


## A dead fruit tree: grey trunk, bare branches, a few shrivelled fruit. foot on the grass.
static func _dead_tree(m: Node3D, room: Node3D, foot: Vector3, turn := 0.0, glow := false) -> void:
	m._solid(room, Vector3(0.4, 2.6, 0.4), foot + Vector3(0, 1.3, 0))
	var bark := D.mat("wood_old")
	D.cyl(room, 0.18, 2.2, foot + Vector3(0, 1.1, 0), bark, 6, 0.11)
	for i in 4:
		var a := turn + i * TAU / 4.0 + 0.3
		var dir := Vector3(sin(a), 0, cos(a))
		D.box(room, Vector3(0.07, 1.2, 0.07), foot + Vector3(0, 2.35, 0) + dir * 0.4, bark, Vector3(0.75 * cos(a), 0, -0.75 * sin(a)))
		var fruit := D.flat(Color(0.35, 0.7, 0.3), 0.8) if glow and i == 1 else D.flat(Color(0.18, 0.12, 0.08))
		D.box(room, Vector3(0.09, 0.09, 0.09), foot + Vector3(0, 2.1, 0) + dir * 0.75, fruit)


## A tonic crate with the label showing. pos is its centre.
static func _tonic_crate(room: Node3D, pos: Vector3, size := Vector3(1.1, 0.6, 1.1), yaw := 0.0) -> void:
	D.box(room, size, pos, D.mat("crate_tonic", Vector2(size.x, size.y)), Vector3(0, yaw, 0))
	D.box(room, Vector3(size.x * 0.98, 0.02, 0.1), pos + Vector3(0, size.y / 2, 0), D.mat("cardboard"), Vector3(0, yaw, 0))


## Broken glass and a green spill that still glows a little.
static func _spill(room: Node3D, pos: Vector3, radius := 0.5) -> void:
	PL.spill(room, pos, radius, int(pos.x * 13.0 + pos.z * 7.0))
	for i in 4:
		var a := i * 1.7
		D.box(room, Vector3(0.06, 0.02, 0.04), Vector3(pos.x + cos(a) * radius * 0.7, 0.02, pos.z + sin(a) * radius * 0.7), D.mat("tonic", Vector2.ONE, Color.WHITE, 0.5), Vector3(0, a, 0))


## A typewriter on a desk and what using it does (save), as in the Guest Writing Room.
## A gun rack on a side wall (x = `wall_x`, the room's inside face of it): a dark board with two
## pegs, where the shotgun hangs (main.gd puts it there, add_gun_rack). `z` is along the wall.
static func _gun_rack(m: Node3D, room: Node3D, c: Dictionary, wall_x: float, z: float, y := 1.35) -> void:
	var inward := -signf(wall_x)
	var face := wall_x + inward * 0.02
	D.box(room, Vector3(0.04, 0.34, 1.0), Vector3(wall_x, y - 0.02, z), D.mat("wood_dark"))
	for dz in [-0.28, 0.24]:
		# A peg with a lip, under the barrels and under the stock
		D.box(room, Vector3(0.1, 0.03, 0.04), Vector3(face + inward * 0.05, y - 0.06, z + dz), D.mat("wood_dark"))
		D.box(room, Vector3(0.02, 0.05, 0.04), Vector3(face + inward * 0.1, y - 0.04, z + dz), D.mat("wood_dark"))
	m.add_gun_rack(c, Vector3(face + inward * 0.01, y, z), Vector3(PI / 2, PI / 2 * inward, 0))


static func _typewriter_desk(m: Node3D, room: Node3D, c: Dictionary, desk: Vector3, size: Vector3, front: Vector3, wood := "wood") -> void:
	m._table(room, desk, size, wood)
	m._chair(room, desk + front * 0.75, D.yaw_to(-front))
	P.typewriter(room, desk + Vector3(0, size.y, 0), front)
	m._light(room, desk + Vector3(0, 2.0, 0) + front * 0.4, WARM, 1.5, 6.0)
	m.tpl_mark(c, "desk", desk + Vector3(0, size.y + 0.03, 0) - front * 0.25 + Vector3(front.z, 0, front.x) * 0.4)
	var at: Vector3 = (room.global_position as Vector3) + desk + front * 0.6
	m._add_interactable(
		func() -> Vector3: return at,
		1.3,
		func() -> String: return "Use typewriter",
		m._save_prompt)


# ================================================================ paths

## The drive up from the gate. Rake marks in the gravel, or ruts where something heavy went through.
static func build_gravel_drive(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	_moon(m, room, Vector3(0, 3.3, -2.0), 0.7, 12.0)
	_wall_lantern(m, room, Vector3(1.75, 2.3, 1.0), Vector3(-1, 0, 0), 1.0, v == "rutted")
	for s: int in [-1, 1]:
		D.box(room, Vector3(0.45, 0.02, 11.9), Vector3(s * 1.75, 0.01, 0), D.mat("floor_grass", Vector2(0.45, 11.9)))
	if v == "raked":
		for i in 14:
			D.box(room, Vector3(2.9, 0.01, 0.03), Vector3(0, 0.013, -5.2 + i * 0.8), D.flat(Color(0.30, 0.29, 0.27)))
		# A stone urn on a plinth by the verge
		m._solid(room, Vector3(0.7, 1.0, 0.7), Vector3(1.3, 0.5, -2.2))
		D.box(room, Vector3(0.7, 0.6, 0.7), Vector3(1.3, 0.3, -2.2), D.mat("stone"))
		D.cyl(room, 0.24, 0.4, Vector3(1.3, 0.8, -2.2), D.mat("stone"), 8, 0.34)
		D.box(room, Vector3(0.05, 1.5, 0.05), Vector3(1.75, 0.75, -3.4), D.mat("wood_old"), Vector3(0.25, 0, 0))
		m.tpl_mark(c, "urn", Vector3(1.3, 1.03, -2.2))
	else:
		for s: int in [-1, 1]:
			D.box(room, Vector3(0.35, 0.015, 11.9), Vector3(s * 0.6, 0.014, 0), D.mat("floor_mud", Vector2(0.35, 11.9)))
		# A handcart on its side, its bottles in the gravel
		m._solid(room, Vector3(0.9, 0.7, 1.4), Vector3(1.2, 0.35, 2.6))
		D.box(room, Vector3(0.85, 0.65, 1.35), Vector3(1.2, 0.35, 2.6), D.mat("wood_old"), Vector3(0, 0.15, 0.2))
		D.cyl(room, 0.3, 0.06, Vector3(0.75, 0.32, 2.2), D.mat("wood_dark"), 8, -1.0, Vector3(0, 0, PI / 2))
		for i in 4:
			P.bottle(room, Vector3(0.3 + i * 0.12, 0.0, 3.6 - i * 0.35), i % 2 == 0)
		# The urn is down too
		for i in 3:
			D.box(room, Vector3(0.3, 0.12, 0.25), Vector3(1.4 - i * 0.3, 0.06, -2.2 + i * 0.2), D.mat("stone"), Vector3(0, i * 0.9, 0))
		m.tpl_mark(c, "cart", Vector3(0.5, 0.06, 3.9))
	m.tpl_mark(c, "verge", Vector3(-1.5, 0.06, -3.6))
	m.tpl_stand(c, Vector3(0.0, 0, -1.0), PI)
	m.tpl_stand(c, Vector3(-0.6, 0, 3.6), 0.0)


## A narrow walk between tall hedges. Kept trim by someone, or let go.
static func build_hedge_walk(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	_moon(m, room, Vector3(0, 3.3, 0), 0.6, 10.0)
	if v == "clipped":
		# A topiary ball in a stone tub, and a stone bench in an alcove
		m._solid(room, Vector3(0.7, 1.6, 0.7), Vector3(-1.5, 0.8, -2.6))
		var tub := Vector3(-1.5, 0, -2.6)
		D.cyl(room, 0.3, 0.42, tub + Vector3(0, 0.21, 0), D.mat("stone"), 8, 0.35)
		D.cyl(room, 0.38, 0.08, tub + Vector3(0, 0.46, 0), D.mat("stone"), 8)
		D.cyl(room, 0.33, 0.02, tub + Vector3(0, 0.5, 0), PL.body_mat("soil"), 8)
		D.cyl(room, 0.04, 0.25, tub + Vector3(0, 0.6, 0), D.mat("wood_old"), 5)
		PL.topiary(room, tub + Vector3(0, 0.86, 0), 0.32, 1)
		PL.topiary(room, tub + Vector3(0, 1.36, 0), 0.2, 2)
		m._solid(room, Vector3(0.5, 0.45, 1.4), Vector3(-1.6, 0.225, 0.6))
		P.bench(room, Vector3(-1.6, 0, 0.6), Vector3(0.5, 0.45, 1.4), "stone")
		_post_lantern(m, room, Vector3(-1.55, 0, 2.6))
		m.tpl_mark(c, "bench", Vector3(-1.6, 0.48, 0.3))
	else:
		# The hedges have grown into the walk; the bench is in pieces under them
		m._solid(room, Vector3(0.8, 1.8, 1.4), Vector3(-1.55, 0.9, -1.8))
		PL.hedge_mass(room, Vector3(-1.55, 0.9, -1.8), Vector3(0.8, 1.8, 1.4), 3)
		m._solid(room, Vector3(0.8, 1.4, 1.0), Vector3(1.55, 0.7, 2.6))
		PL.hedge_mass(room, Vector3(1.55, 0.7, 2.6), Vector3(0.8, 1.4, 1.0), 4)
		for i in 3:
			D.box(room, Vector3(0.45, 0.08, 0.5), Vector3(-1.5, 0.04, 0.2 + i * 0.5), D.mat("stone"), Vector3(0, i * 0.5, 0.1))
		for i in 6:
			D.box(room, Vector3(0.12, 0.01, 0.08), Vector3(-0.6 + i * 0.25, 0.012, -0.4 + (i % 3) * 0.9), D.flat(Color(0.30, 0.22, 0.10)), Vector3(0, i, 0))
		_dropped_lantern(m, room, Vector3(-1.2, 0, 1.4))
		m.tpl_mark(c, "roots", Vector3(-1.55, 0.06, 0.6))
	m.tpl_mark(c, "hedge", Vector3(1.55, 0.06, -3.6))
	m.tpl_stand(c, Vector3(0.3, 0, -1.0), PI)
	m.tpl_stand(c, Vector3(-0.3, 0, 3.4), 0.0)


## A roofed walk on posts between two buildings. Lanterns on chains from the beams.
static func build_covered_walkway(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var wood := D.mat("wood_dark")
	var posts := [Vector3(1.25, 0, -3.5), Vector3(1.25, 0, 0.0), Vector3(1.25, 0, 3.0),
		Vector3(-1.25, 0, -3.5), Vector3(-1.25, 0, 0.0), Vector3(-1.25, 0, 4.0)]
	for p: Vector3 in posts:
		m._solid(room, Vector3(0.2, 3.6, 0.2), p + Vector3(0, 1.8, 0))
		D.box(room, Vector3(0.18, 3.6, 0.18), p + Vector3(0, 1.8, 0), wood)
	for z: float in [-3.5, 0.0, 3.5]:
		D.box(room, Vector3(2.9, 0.2, 0.18), Vector3(0, 3.42, z), wood)
	for x: float in [-1.25, 1.25]:
		D.box(room, Vector3(0.16, 0.16, 11.8), Vector3(x, 3.5, 0), wood)
	_moon(m, room, Vector3(0, 3.3, 0), 0.3 if v == "dark" else 0.4, 10.0)
	if v == "lit":
		_hang_lantern(m, room, Vector3(0, 2.5, -2.0))
		_hang_lantern(m, room, Vector3(0, 2.5, 2.5), 0.9)
		m._solid(room, Vector3(0.45, 0.45, 1.6), Vector3(1.1, 0.225, -1.75))
		P.bench(room, Vector3(1.1, 0, -1.75), Vector3(0.45, 0.45, 1.6), "wood_old")
		m.tpl_mark(c, "bench", Vector3(1.1, 0.48, -1.4))
		m.tpl_mark(c, "boards", Vector3(-0.9, 0.06, -4.2))
	else:
		# One lantern left, guttering; the other is on the boards in a puddle
		_hang_lantern(m, room, Vector3(0, 2.5, 2.5), 0.7, true)
		D.box(room, Vector3(0.015, 0.8, 0.015), Vector3(0, 3.2, -2.0), D.mat("iron"))
		_lantern_body(room, Vector3(-0.6, 0.09, -1.2), false, Vector3(0, 0.6, 1.45))
		D.box(room, Vector3(1.2, 0.01, 0.9), Vector3(-0.3, 0.012, -1.0), D.mat("floor_water", Vector2(1.2, 0.9)))
		D.box(room, Vector3(0.8, 0.01, 0.6), Vector3(0.5, 0.012, 1.6), D.mat("floor_water", Vector2(0.8, 0.6)))
		m.tpl_mark(c, "lantern", Vector3(-0.9, 0.06, -1.7))
		m.tpl_mark(c, "boards", Vector3(0.9, 0.06, -4.2))
	m.tpl_stand(c, Vector3(0.0, 0, -1.0), PI)
	m.tpl_stand(c, Vector3(0.1, 0, 3.6), 0.0)


## Boards over black water, a low rail each side. The water is still; something under it isn't.
static func build_footbridge(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var old := D.mat("wood_old")
	for s: int in [-1, 1]:
		# The water either side: you can't go in, the rail says so
		m._solid(room, Vector3(1.0, 1.0, 8.8), Vector3(s * 1.5, 0.5, 0))
		D.box(room, Vector3(1.0, 0.02, 8.8), Vector3(s * 1.5, 0.016, 0), D.mat("floor_water", Vector2(1.0, 8.8)))
		for e: int in [-1, 1]:
			D.box(room, Vector3(1.0, 0.02, 1.55), Vector3(s * 1.5, 0.014, e * 5.2), D.mat("floor_mud", Vector2(1.0, 1.55)))
		for i in 5:
			var z := -4.4 + i * 2.2
			if v == "broken" and s == 1 and i == 2:
				continue
			D.box(room, Vector3(0.1, 1.0, 0.1), Vector3(s * 1.0, 0.5, z), old)
		if v == "broken" and s == 1:
			D.box(room, Vector3(0.06, 0.06, 2.2), Vector3(1.0, 0.9, -3.3), old)
			D.box(room, Vector3(0.06, 0.06, 2.2), Vector3(1.0, 0.9, 3.3), old)
			D.box(room, Vector3(0.06, 0.06, 1.8), Vector3(1.2, 0.3, 0.2), old, Vector3(0.4, 0, 0.6))
		else:
			D.box(room, Vector3(0.06, 0.06, 8.8), Vector3(s * 1.0, 0.95, 0), old)
	for i in 5:
		D.cyl(room, 0.15, 0.01, Vector3(-1.5 + (i % 2) * 3.0, 0.03, -3.6 + i * 1.7), D.flat(Color(0.12, 0.22, 0.12)), 6)
	if v == "misty":
		_moon(m, room, Vector3(0, 3.3, 0), 0.7, 12.0)
		_lantern_body(room, Vector3(-0.98, 1.15, -4.4))
		m._light(room, Vector3(-0.8, 1.2, -4.4), LAMP, 0.9, 6.0)
		m.tpl_mark(c, "boards", Vector3(-0.6, 0.06, 3.0))
		m.tpl_mark(c, "bank", Vector3(1.4, 0.06, 5.3))
	else:
		# Boards missing in the middle and the lantern down at the far bank
		_moon(m, room, Vector3(0, 3.3, 0), 0.5, 12.0)
		for z: float in [0.6, 1.0]:
			D.box(room, Vector3(1.9, 0.012, 0.22), Vector3(0, 0.012, z), D.flat(Color(0.02, 0.03, 0.03)))
		_dropped_lantern(m, room, Vector3(-0.7, 0, 4.9), 0.7)
		m.tpl_mark(c, "boards", Vector3(0.6, 0.06, -2.0))
		m.tpl_mark(c, "bank", Vector3(-1.4, 0.06, -5.3))
	m.tpl_stand(c, Vector3(0.0, 0, -1.6), PI)
	m.tpl_stand(c, Vector3(0.3, 0, 2.4), 0.0)


## The back way in for deliveries: drums, empties, a lamp over a staff door.
static func build_service_lane(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	_moon(m, room, Vector3(0, 3.3, 0), 0.6, 10.0)
	_wall_lantern(m, room, Vector3(-1.75, 2.4, -0.9), Vector3(1, 0, 0), 1.0, v == "spilled")
	P.sign(room, Vector3(-1.85, 2.2, 0.9), "sign_staff", 0.4, Vector3(1, 0, 0))
	D.box(room, Vector3(0.3, 0.02, 9.9), Vector3(1.75, 0.012, 0), D.mat("floor_stone", Vector2(0.3, 9.9)))
	m._solid(room, Vector3(0.6, 0.9, 0.6), Vector3(-1.5, 0.45, -1.6))
	D.cyl(room, 0.28, 0.9, Vector3(-1.5, 0.45, -1.6), D.mat("steel_dark"), 8)
	if v == "stacked":
		m._solid(room, Vector3(0.6, 0.9, 0.6), Vector3(-1.5, 0.45, -0.9))
		D.cyl(room, 0.28, 0.9, Vector3(-1.5, 0.45, -0.9), D.mat("steel_dark"), 8)
		m._solid(room, Vector3(0.7, 1.2, 0.9), Vector3(-1.45, 0.6, 2.4))
		_tonic_crate(room, Vector3(-1.45, 0.3, 2.4), Vector3(0.7, 0.6, 0.9))
		_tonic_crate(room, Vector3(-1.45, 0.9, 2.4), Vector3(0.66, 0.6, 0.86), 0.08)
		m.tpl_mark(c, "crates", Vector3(-1.45, 1.23, 2.4))
		m.tpl_mark(c, "gutter", Vector3(1.5, 0.06, -3.0))
	else:
		# A drum rolled over, empties smashed, green running in the gutter
		m._solid(room, Vector3(0.9, 0.6, 0.6), Vector3(-0.9, 0.3, -0.5))
		D.cyl(room, 0.28, 0.9, Vector3(-0.9, 0.3, -0.5), D.mat("steel_dark"), 8, -1.0, Vector3(0, 0, PI / 2))
		for i in 3:
			D.box(room, Vector3(0.4, 0.15, 0.3), Vector3(-1.4 + i * 0.4, 0.075, 2.2 + i * 0.3), D.mat("crate_tonic"), Vector3(0.2, i * 0.8, 0))
		_spill(room, Vector3(0.3, 0, 2.6), 0.6)
		m._light(room, Vector3(0.3, 0.25, 2.6), TONIC, 0.5, 3.0)
		m.tpl_mark(c, "puddle", Vector3(0.3, 0.06, 2.0))
	m.tpl_mark(c, "drum", Vector3(-1.5, 0.93, -1.6))
	m.tpl_stand(c, Vector3(0.4, 0, -0.6), PI)
	m.tpl_stand(c, Vector3(0.2, 0, 3.4), 0.0)


# ================================================================ gardens

## A glass house on a brick base. Healing grows here: bandage moss and the tonic's bitter herb.
static func build_greenhouse(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var cream := D.mat("painted_cream")
	var wild := v == "gone_wild"
	# A lean-to glasshouse in the corner of two brick walls: glazing on the two walls without
	# doors, from a brick sill to the eaves, and a glass roof on rafters (the template's ceiling,
	# "ceil_glass"). Every pane is its own bit of night; none of it is see-through.
	var glass := D.self_lit("glass_night", Vector2(4.0, 2.85), 0.9)
	D.box(room, Vector3(8.0, 2.85, 0.02), Vector3(0, 2.525, -3.96), glass)
	D.box(room, Vector3(0.02, 2.85, 8.0), Vector3(3.96, 2.525, 0), glass)
	for i in 9:
		D.box(room, Vector3(0.06, 2.92, 0.06), Vector3(-4.0 + i, 2.51, -3.93), cream)
		D.box(room, Vector3(0.06, 2.92, 0.06), Vector3(3.93, 2.51, -4.0 + i), cream)
	D.box(room, Vector3(7.9, 0.08, 0.1), Vector3(0, 1.08, -3.91), cream)
	D.box(room, Vector3(0.1, 0.08, 7.9), Vector3(3.91, 1.08, 0), cream)
	for x: float in [-2.0, 0.0, 2.0]:
		D.box(room, Vector3(0.06, 0.1, 7.9), Vector3(x, 3.95, 0), cream)
	if wild:
		for p: Vector3 in [Vector3(-1.5, 2.0, -3.93), Vector3(3.93, 2.4, 1.0)]:
			D.box(room, Vector3(0.9, 1.0, 0.05) if p.z < -3.0 else Vector3(0.05, 1.0, 0.9), p, D.flat(Color(0.02, 0.02, 0.03)))
	# The potting bench and the troughs
	var bench := Vector3(0.6, 0, -0.4)
	m._table(room, bench, Vector3(3.0, 0.8, 1.0), "wood_light")
	m._solid(room, Vector3(5.0, 0.7, 0.8), Vector3(0, 0.35, -3.4))
	var north := PL.planter(room, Vector3(0, 0.35, -3.4), Vector3(5.0, 0.7, 0.8))
	m._solid(room, Vector3(0.8, 0.7, 4.0), Vector3(3.4, 0.35, 0.6))
	var east := PL.planter(room, Vector3(3.4, 0.35, 0.6), Vector3(0.8, 0.7, 4.0))
	# Pickups lie on the troughs, so nothing grows right where they go
	var clear := Vector3(3.4, 0, -0.5) if wild else Vector3(-1.0, 0, -3.4)
	var kinds := ["herb", "bitter", "lavender"]
	for i in 9:
		var at := Vector3(-2.2 + i * 0.55, north.y, north.z + (0.1 if i % 2 == 0 else -0.1))
		if Vector2(at.x - clear.x, at.z - clear.z).length() < 0.4:
			continue
		if wild:
			if i % 2 == 0:
				PL.shrub(room, at, 0.4, 1.1 + 0.25 * (i % 3), i, "broad")
		elif i % 3 == 1:
			PL.fern(room, at, 0.75, i, 6)
		else:
			PL.herb(room, at, 0.55, i, kinds[i % 3])
	for i in 7:
		var at := Vector3(east.x + (0.08 if i % 2 == 0 else -0.08), east.y, -1.0 + i * 0.55)
		if Vector2(at.x - clear.x, at.z - clear.z).length() < 0.4 or (wild and at.z > 1.2):
			continue
		if wild:
			if i % 2 == 1:
				PL.shrub(room, at, 0.36, 1.0, 10 + i, "broad")
		elif i % 3 == 2:
			PL.fern(room, at, 0.7, 10 + i, 6)
		else:
			PL.herb(room, at, 0.55, 10 + i, kinds[(i + 1) % 3])
	for i in 4:
		var pot := bench + Vector3(-1.2 + i * 0.5, 0.8, 0.25)
		if wild and i == 2:
			# Knocked off the bench
			PL.pot(room, bench + Vector3(-0.2, 0, 0.9), 0.12, 0.2, true)
			PL.herb(room, bench + Vector3(-0.05, 0, 0.95), 0.25, 20, "dead", true)
			continue
		var soil := PL.pot(room, pot, 0.12, 0.2)
		if i % 2 == 0:
			PL.fern(room, soil, 0.42, 20 + i, 6)
		else:
			PL.herb(room, soil, 0.32, 20 + i, "dead" if wild else "bitter")
	_moon(m, room, Vector3(0, 3.3, 0), 0.7 if wild else 0.9, 12.0)
	if wild:
		# Vines up the glazing bars and glass on the floor. One plant glows; it was fed tonic.
		for i in 4:
			PL.vine(room, Vector3(-2.0 + i * 1.3, 0.7, -3.86), 2.6, Vector3(0, 0, 1), 30 + i, 0.5)
		for i in 6:
			D.box(room, Vector3(0.12, 0.01, 0.08), Vector3(-1.8 + i * 0.3, 0.012, -2.4 + (i % 2) * 0.3), D.flat(Color(0.6, 0.7, 0.8), 0.3), Vector3(0, i, 0))
		PL.shrub(room, Vector3(east.x, east.y, 1.6), 0.3, 0.75, 40, "bitter", 0.6)
		m._light(room, Vector3(3.0, 1.0, 1.6), TONIC, 0.6, 4.0, true)
		_lantern_body(room, bench + Vector3(1.1, 0.91, -0.2), false)
		m.tpl_mark(c, "garden_trough", Vector3(3.4, 0.73, -0.5))
		m.tpl_mark(c, "garden_floor", Vector3(-2.0, 0.06, -1.6))
		m.tpl_mark(c, "bench", Vector3(0.0, 0.83, -0.4))
	else:
		_hang_lantern(m, room, bench + Vector3(0, 2.4, 0))
		D.cyl(room, 0.12, 0.25, Vector3(-2.2, 0.125, 2.0), D.mat("steel"), 6)
		D.box(room, Vector3(0.04, 0.04, 0.3), Vector3(-2.2, 0.2, 2.25), D.mat("steel"), Vector3(-0.5, 0, 0))
		m.tpl_mark(c, "garden_bench", Vector3(1.4, 0.83, -0.4))
		m.tpl_mark(c, "garden_trough", Vector3(-1.0, 0.73, -3.4))
		m.tpl_mark(c, "can", Vector3(-2.2, 0.06, 2.6))


## Raised beds of the herbs that go into the tonic, a sundial nobody reads, a gravel path.
static func build_herb_garden(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	_moon(m, room, Vector3(0, 3.3, 0), 0.7, 10.0)
	_post_lantern(m, room, Vector3(-2.9, 0, 2.6), 0.9, v == "dug_up")
	D.box(room, Vector3(0.8, 0.01, 6.9), Vector3(1.0, 0.012, 0), D.mat("floor_gravel", Vector2(0.8, 6.9)))
	var beds := [Vector3(-2.0, 0, -0.2), Vector3(-0.2, 0, 0.4)]
	for b: Vector3 in beds:
		m._solid(room, Vector3(1.2, 0.4, 2.2), b + Vector3(0, 0.2, 0))
		D.box(room, Vector3(1.2, 0.4, 2.2), b + Vector3(0, 0.2, 0), D.mat("wood_old"))
		D.box(room, Vector3(1.08, 0.02, 2.08), b + Vector3(0, 0.41, 0), D.mat("floor_mud", Vector2(1.08, 2.08)))
		for i in 6:
			var at := b + Vector3(-0.3 + (i % 2) * 0.6, 0.42, -0.75 + int(i / 2) * 0.75)
			var sd := i + (0 if b.x < -1.0 else 6)
			if v == "dug_up" and i % 3 != 0:
				# Pulled up and thrown down
				PL.herb(room, Vector3(b.x + 0.9 + (i % 2) * 0.2, 0.0, at.z), 0.28, sd, "bitter", true)
				PL.mound(room, at - Vector3(0, 0.02, 0), Vector3(0.34, 0.1, 0.3), sd)
			else:
				PL.herb(room, at, 0.42, sd, ["bitter", "herb", "lavender"][sd % 3])
				D.box(room, Vector3(0.02, 0.18, 0.06), at + Vector3(0.18, 0.09, 0), D.mat("paper"))
	# The sundial
	m._solid(room, Vector3(0.4, 0.9, 0.4), Vector3(1.6, 0.45, -1.9))
	D.cyl(room, 0.14, 0.85, Vector3(1.6, 0.425, -1.9), D.mat("stone"), 8)
	D.cyl(room, 0.24, 0.05, Vector3(1.6, 0.875, -1.9), D.mat("brass"), 8)
	D.box(room, Vector3(0.02, 0.14, 0.18), Vector3(1.6, 0.96, -1.9), D.mat("brass"), Vector3(0, 0, 0))
	if v == "dug_up":
		# Someone dug for something, with a spade, in a hurry
		D.box(room, Vector3(0.05, 1.0, 0.05), Vector3(-0.2, 0.9, 1.2), D.mat("wood_old"), Vector3(0.3, 0, 0.2))
		D.box(room, Vector3(0.22, 0.28, 0.03), Vector3(-0.2, 0.42, 1.08), D.mat("steel_dark"), Vector3(0.3, 0, 0.2))
		PL.mound(room, Vector3(-1.0, 0.0, 1.9), Vector3(0.9, 0.2, 0.7), 9)
		m.tpl_mark(c, "garden_bed", Vector3(-0.2, 0.43, 1.0))
		m.tpl_mark(c, "garden_spoil", Vector3(-1.0, 0.06, 2.8))
	else:
		m.tpl_mark(c, "garden_bed", Vector3(-2.0, 0.43, -0.6))
		m.tpl_mark(c, "garden_path", Vector3(1.2, 0.06, 2.4))


## A dead orchard: grey trees in rows, shrivelled fruit, a basket left under them.
static func build_orchard(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	_moon(m, room, Vector3(0, 3.3, 0), 0.9, 15.0)
	_post_lantern(m, room, Vector3(-4.0, 0, -1.0), 0.9, v == "felled")
	var trees := [Vector3(-3.0, 0, -3.0), Vector3(0.0, 0, -3.2), Vector3(3.0, 0, -3.0),
		Vector3(-3.2, 0, 0.4), Vector3(3.0, 0, 1.8), Vector3(-2.0, 0, 3.0)]
	for i in trees.size():
		_dead_tree(m, room, trees[i], i * 0.9, i == 4)
	for i in 8:
		D.box(room, Vector3(0.09, 0.07, 0.09), Vector3(-3.5 + i * 0.95, 0.035, -2.4 + (i % 3) * 1.6), D.flat(Color(0.16, 0.11, 0.07)))
	m._solid(room, Vector3(0.5, 0.4, 0.5), Vector3(-1.2, 0.2, -1.4))
	D.cyl(room, 0.25, 0.4, Vector3(-1.2, 0.2, -1.4), D.mat("wood_light"), 8, 0.28)
	if v == "bare":
		_dead_tree(m, room, Vector3(0.4, 0, 0.2), 2.0)
		# A picking ladder against the middle tree of the back row
		for s: int in [-1, 1]:
			D.box(room, Vector3(0.05, 2.4, 0.05), Vector3(s * 0.2, 1.15, -2.6), D.mat("wood_old"), Vector3(-0.25, 0, 0))
		for i in 5:
			D.box(room, Vector3(0.4, 0.04, 0.04), Vector3(0, 0.3 + i * 0.45, -2.68 + i * 0.11), D.mat("wood_old"))
		m.tpl_mark(c, "garden_tree", Vector3(1.2, 0.06, -0.6))
	else:
		# The middle tree is down, roots and all
		m._solid(room, Vector3(3.0, 0.5, 0.5), Vector3(0.9, 0.25, 0.4))
		D.cyl(room, 0.22, 3.0, Vector3(0.9, 0.25, 0.4), D.mat("wood_old"), 6, 0.12, Vector3(0, 0, PI / 2))
		D.box(room, Vector3(0.6, 0.6, 0.7), Vector3(-0.55, 0.3, 0.4), D.mat("floor_mud"), Vector3(0.3, 0, 0))
		for i in 3:
			D.box(room, Vector3(0.06, 0.9, 0.06), Vector3(1.4 + i * 0.4, 0.5, 0.4), D.mat("wood_old"), Vector3(0.8, i, 0))
		m.tpl_mark(c, "garden_log", Vector3(0.9, 0.53, 0.4))
	m.tpl_mark(c, "garden_basket", Vector3(-1.2, 0.43, -1.4))


# ================================================================ dead ends and stores

## The gardener's shed: a bench under a window, tools on the wall, sacks of soil.
static func build_gardeners_shed(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var rummaged := v == "rummaged"
	m._table(room, Vector3(0.2, 0, -1.55), Vector3(2.4, 0.9, 0.7), "wood")
	_window(room, Vector3(0.2, 2.1, -1.97), Vector3(0, 0, 1), Vector2(1.0, 0.6))
	_moon(m, room, Vector3(0.2, 2.1, -1.5), 0.4, 5.0)
	_hang_lantern(m, room, Vector3(0, 2.6, 0), 0.9, rummaged)
	m._solid(room, Vector3(0.5, 1.8, 1.6), Vector3(-1.7, 0.9, -0.3))
	P.shelves(room, Vector3(-1.7, 0.9, -0.3), Vector3(0.5, 1.8, 1.6), Vector3(1, 0, 0), "newspapers", "wood_old")
	var sack_h := 0.5 if rummaged else 0.7
	m._solid(room, Vector3(0.6, sack_h, 0.9), Vector3(1.6, sack_h / 2, -0.2))
	D.box(room, Vector3(0.58, sack_h, 0.42), Vector3(1.6, sack_h / 2, -0.43), D.mat("linen", Vector2.ONE, Color(0.62, 0.5, 0.36)))
	D.box(room, Vector3(0.58, sack_h * 0.9, 0.42), Vector3(1.6, sack_h * 0.45, 0.02), D.mat("linen", Vector2.ONE, Color(0.55, 0.45, 0.33)), Vector3(0, 0.15, 0))
	if rummaged:
		# Tools pulled off the wall, a drawer upended, soil everywhere
		for i in 3:
			D.box(room, Vector3(0.05, 0.05, 1.2), Vector3(-0.6 + i * 0.5, 0.03, 0.2 + i * 0.2), D.mat("wood_old"), Vector3(0, 0.4 + i * 0.6, 0))
		D.box(room, Vector3(0.9, 0.01, 0.7), Vector3(1.2, 0.012, 0.6), D.mat("floor_mud", Vector2(0.9, 0.7)))
		D.box(room, Vector3(0.4, 0.12, 0.3), Vector3(0.6, 0.06, -0.6), D.mat("wood_dark"), Vector3(0.3, 0.5, 0))
		P.papers(room, Vector3(-0.8, 0.0, 0.8), 0.6, "note")
		m.tpl_mark(c, "floor", Vector3(0.4, 0.06, 0.05))
		m.tpl_mark(c, "bench", Vector3(-0.6, 0.93, -1.55))
		m.tpl_mark(c, "sacks", Vector3(1.6, 0.53, -0.2))
	else:
		for i in 4:
			D.box(room, Vector3(0.05, 1.3, 0.05), Vector3(-0.7 + i * 0.25, 1.65, -1.95), D.mat("wood_old"))
			D.box(room, Vector3(0.2, 0.25, 0.03), Vector3(-0.7 + i * 0.25, 1.0, -1.95), D.mat("steel_dark"))
		for i in 3:
			D.cyl(room, 0.1, 0.15, Vector3(-0.4 + i * 0.25, 0.975, -1.6), D.flat(Color(0.55, 0.30, 0.18)), 6, 0.12)
		m.tpl_mark(c, "bench", Vector3(0.8, 0.93, -1.55))
		m.tpl_mark(c, "shelf", Vector3(-1.2, 0.06, -0.6))
		m.tpl_mark(c, "sacks", Vector3(1.6, 0.73, -0.2))


## A walled yard round an old well. The bucket comes up with something in it, sometimes.
static func build_well_yard(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var well := Vector3(0, 0, -0.8)
	var old := D.mat("wood_old")
	m._solid(room, Vector3(1.6, 0.9, 1.6), well + Vector3(0, 0.45, 0))
	D.cyl(room, 0.8, 0.9, well + Vector3(0, 0.45, 0), D.mat("stone"), 8)
	D.cyl(room, 0.62, 0.02, well + Vector3(0, 0.905, 0), D.flat(Color(0.01, 0.01, 0.015)), 8)
	for s: int in [-1, 1]:
		D.box(room, Vector3(0.12, 1.5, 0.12), well + Vector3(s * 0.72, 1.6, 0), old)
		D.box(room, Vector3(1.9, 0.05, 0.75), well + Vector3(0, 2.45, s * 0.3), old, Vector3(s * 0.55, 0, 0))
	D.cyl(room, 0.08, 1.5, well + Vector3(0, 2.1, 0), old, 6, -1.0, Vector3(0, 0, PI / 2))
	D.box(room, Vector3(0.05, 0.3, 0.05), well + Vector3(0.85, 2.0, 0), D.mat("iron"))
	m._solid(room, Vector3(0.6, 0.5, 1.6), Vector3(-2.4, 0.25, -1.0))
	D.box(room, Vector3(0.6, 0.5, 1.6), Vector3(-2.4, 0.25, -1.0), D.mat("stone_dark"))
	D.box(room, Vector3(0.46, 0.02, 1.46), Vector3(-2.4, 0.49, -1.0), D.mat("floor_water", Vector2(0.46, 1.46)))
	_moon(m, room, Vector3(0, 3.3, 0), 0.7, 10.0)
	_wall_lantern(m, room, Vector3(1.6, 2.3, -2.75), Vector3(0, 0, 1), 1.0 if v == "bucket_up" else 0.6, v == "rope_cut")
	if v == "bucket_up":
		D.box(room, Vector3(0.02, 1.05, 0.02), well + Vector3(0.35, 1.5, 0.45), D.mat("linen"))
		D.cyl(room, 0.13, 0.22, well + Vector3(0.35, 1.01, 0.45), old, 8, 0.15)
		# On the trough's edge, where the camera sees it (the well's rim hides it)
		m.tpl_mark(c, "key", Vector3(-2.4, 0.53, -0.6))
		m.tpl_mark(c, "trough", Vector3(-2.4, 0.53, -1.0))
	else:
		# The rope's been cut; the bucket's on its side by the trough, with a note under it
		D.box(room, Vector3(0.02, 0.4, 0.02), well + Vector3(0.0, 1.85, 0.08), D.mat("linen"))
		D.cyl(room, 0.13, 0.22, Vector3(-1.6, 0.13, 0.3), old, 8, 0.15, Vector3(PI / 2, 0.4, 0))
		P.papers(room, Vector3(-2.4, 0.5, -1.5), 0.3, "note")
		m.tpl_mark(c, "key", Vector3(-2.4, 0.53, -0.6))
		m.tpl_mark(c, "rim", Vector3(0.5, 0.93, -0.3))


## The end of a pier over the lake. Rock all round; the boards go out into the dark.
static func build_pier(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var old := D.mat("wood_old")
	for s: int in [-1, 1]:
		m._solid(room, Vector3(1.0, 1.0, 8.3), Vector3(s * 1.5, 0.5, -0.85))
		D.box(room, Vector3(1.0, 0.02, 8.3), Vector3(s * 1.5, 0.016, -0.85), D.mat("floor_water", Vector2(1.0, 8.3)))
		D.box(room, Vector3(1.0, 0.02, 1.6), Vector3(s * 1.5, 0.014, 4.15), D.mat("floor_mud", Vector2(1.0, 1.6)))
		for i in 4:
			D.cyl(room, 0.09, 1.2, Vector3(s * 1.02, 0.3, -4.5 + i * 2.4), old, 6)
	_moon(m, room, Vector3(0, 3.3, -1.0), 0.8, 12.0)
	m._solid(room, Vector3(0.3, 0.6, 0.3), Vector3(0.7, 0.3, -4.3))
	D.cyl(room, 0.14, 0.6, Vector3(0.7, 0.3, -4.3), D.mat("iron"), 8)
	if v == "boat":
		m._solid(room, Vector3(0.3, 0.6, 0.3), Vector3(-0.7, 0.3, -4.3))
		D.cyl(room, 0.14, 0.6, Vector3(-0.7, 0.3, -4.3), D.mat("iron"), 8)
		# A rowboat tied up, oars shipped
		D.box(room, Vector3(0.8, 0.3, 2.4), Vector3(1.5, 0.12, -3.0), old)
		D.box(room, Vector3(0.6, 0.06, 2.1), Vector3(1.5, 0.25, -3.0), D.flat(Color(0.05, 0.05, 0.05)))
		D.box(room, Vector3(0.8, 0.04, 0.2), Vector3(1.5, 0.22, -3.2), old)
		D.box(room, Vector3(0.03, 0.03, 1.2), Vector3(1.1, 0.42, -3.9), D.mat("linen"), Vector3(0.3, 0.8, 0))
		_post_lantern(m, room, Vector3(-0.7, 0, -4.7) + Vector3(0, 0, 0.0), 1.0)
		m.tpl_mark(c, "end", Vector3(0.0, 0.06, -4.5))
		m.tpl_mark(c, "bollard", Vector3(0.7, 0.63, -4.3))
	else:
		# No boat. A cut rope in the water, a coat on the boards, the lantern knocked down
		D.box(room, Vector3(0.03, 0.03, 1.4), Vector3(1.2, 0.03, -3.8), D.mat("linen"), Vector3(0, 0.9, 0))
		D.box(room, Vector3(0.6, 0.06, 0.9), Vector3(0.3, 0.03, -1.2), D.mat("leather"), Vector3(0, 0.4, 0))
		P.bottle(room, Vector3(-0.4, 0.0, -2.0), true)
		_dropped_lantern(m, room, Vector3(-0.4, 0, -4.4), 0.7)
		m.tpl_mark(c, "end", Vector3(-0.2, 0.06, -3.7))
		m.tpl_mark(c, "coat", Vector3(0.4, 0.06, -0.6))


## Where the horses were kept, when there were horses. Stalls along the back, a trough, hay.
static func build_stables(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var wood := D.mat("wood_dark")
	var empty := v == "empty"
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		m._solid(room, Vector3(0.15, 1.4, 1.8), Vector3(x, 0.7, -2.1))
		D.box(room, Vector3(0.12, 1.4, 1.8), Vector3(x, 0.7, -2.1), wood)
		D.box(room, Vector3(0.16, 0.16, 0.16), Vector3(x, 1.48, -1.25), wood)
	for x: float in [-2.0, 0.0, 2.0]:
		m._solid(room, Vector3(0.8, 1.2, 0.4), Vector3(x, 0.6, -2.8))
		D.box(room, Vector3(0.8, 0.4, 0.4), Vector3(x, 1.0, -2.8), D.mat("wood_old"))
		D.box(room, Vector3(0.7, 0.1, 0.3), Vector3(x, 1.22, -2.8), PL.body_mat("straw", Color.WHITE, 0.5))
		PL.tuft(room, Vector3(x - 0.15, 1.26, -2.8), 0.18, int(x * 3.0) + 5)
		PL.tuft(room, Vector3(x + 0.2, 1.26, -2.75), 0.14, int(x * 3.0) + 6)
		# Stall gate: shut on its latch, or swung out and hanging
		if empty:
			D.box(room, Vector3(0.06, 1.0, 1.0), Vector3(x + 0.95, 0.7, -0.7), wood, Vector3(0, 0.3, 0.1))
		else:
			D.box(room, Vector3(1.8, 1.0, 0.06), Vector3(x, 0.7, -1.2), wood)
		PL.straw(room, Vector3(x, 0, -2.1), Vector2(1.7, 1.6), 0.0, true)
	_window(room, Vector3(-4.0, 2.4, -2.97), Vector3(0, 0, 1), Vector2(0.8, 0.5))
	_moon(m, room, Vector3(-4.0, 2.4, -2.5), 0.35, 7.0)
	m._solid(room, Vector3(1.6, 0.6, 0.6), Vector3(-2.0, 0.3, 2.5))
	D.box(room, Vector3(1.6, 0.6, 0.6), Vector3(-2.0, 0.3, 2.5), D.mat("stone_dark"))
	D.box(room, Vector3(1.46, 0.02, 0.46), Vector3(-2.0, 0.59, 2.5), D.mat("floor_water", Vector2(1.46, 0.46)))
	if empty:
		_hang_lantern(m, room, Vector3(-2.5, 2.5, 0.2), 0.8, true)
		D.box(room, Vector3(1.4, 0.03, 1.0), Vector3(1.5, 0.016, 0.8), D.mat("blanket_red"), Vector3(0, 0.5, 0))
		for i in 5:
			PL.straw(room, Vector3(-0.5 + i * 0.4, 0, 1.2 - (i % 2) * 0.5), Vector2(0.7, 0.55), i * 1.3)
		m.tpl_mark(c, "stall", Vector3(2.0, 0.06, -2.2))
		m.tpl_mark(c, "trough", Vector3(-3.6, 0.06, 2.4))
	else:
		_hang_lantern(m, room, Vector3(0, 2.5, 0.2))
		m._solid(room, Vector3(1.0, 0.6, 0.6), Vector3(0.0, 0.3, 1.0))
		PL.bale(room, Vector3(0.0, 0.3, 1.0), Vector3(1.0, 0.6, 0.6), 0.0, 7)
		D.box(room, Vector3(0.5, 0.25, 0.6), Vector3(1.0, 1.4, -1.4), D.mat("leather"))
		m.tpl_mark(c, "stall", Vector3(-2.0, 0.06, -2.2))
		m.tpl_mark(c, "bale", Vector3(0.2, 0.63, 1.0))
	m.tpl_stand(c, Vector3(0.0, 0, -0.3), PI)
	m.tpl_stand(c, Vector3(3.6, 0, 1.4), -PI / 2)


## Saddles on racks, bridles on pegs and a chest of brushes. Smells of old leather.
static func build_tack_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var kept := v == "kept"
	m._solid(room, Vector3(0.6, 1.2, 2.4), Vector3(-1.65, 0.6, -0.8))
	for z: float in [-1.6, -0.8, 0.0]:
		D.box(room, Vector3(0.5, 0.08, 0.08), Vector3(-1.7, 1.0, z), D.mat("wood_dark"))
		D.box(room, Vector3(0.08, 1.0, 0.08), Vector3(-1.9, 0.5, z), D.mat("wood_dark"))
		if kept:
			D.box(room, Vector3(0.5, 0.25, 0.45), Vector3(-1.65, 1.15, z), D.mat("leather"), Vector3(0, 0, 0.15))
	m._solid(room, Vector3(1.0, 0.6, 0.5), Vector3(-0.3, 0.3, -2.1))
	D.box(room, Vector3(1.0, 0.6, 0.5), Vector3(-0.3, 0.3, -2.1), D.mat("wood_old"))
	_window(room, Vector3(1.97, 2.2, 1.4), Vector3(-1, 0, 0), Vector2(0.6, 0.5))
	_moon(m, room, Vector3(1.5, 2.2, 1.4), 0.3, 4.0)
	_hang_lantern(m, room, Vector3(0.3, 2.5, 0.0), 0.9, not kept)
	if kept:
		for i in 3:
			D.box(room, Vector3(0.06, 0.06, 0.06), Vector3(-0.8 + i * 0.5, 1.8, -2.47), D.mat("iron"))
			D.box(room, Vector3(0.12, 0.6, 0.03), Vector3(-0.8 + i * 0.5, 1.45, -2.46), D.mat("leather"))
		D.box(room, Vector3(1.0, 0.05, 0.5), Vector3(-0.3, 0.62, -2.1), D.mat("wood_dark"))
		m.tpl_mark(c, "chest", Vector3(-0.3, 0.63, -2.1))
		m.tpl_mark(c, "rack", Vector3(-1.0, 0.06, 1.0))
		m.tpl_mark(c, "hooks", Vector3(1.4, 0.06, 1.6))
	else:
		# Stripped: saddles thrown down, the chest's lid up, harness in a tangle
		D.box(room, Vector3(0.5, 0.22, 0.45), Vector3(-0.8, 0.11, 0.9), D.mat("leather"), Vector3(0, 0.6, 0.2))
		D.box(room, Vector3(1.0, 0.05, 0.5), Vector3(-0.3, 0.8, -2.33), D.mat("wood_dark"), Vector3(-1.2, 0, 0))
		for i in 4:
			D.box(room, Vector3(0.6, 0.02, 0.05), Vector3(0.6, 0.012, 0.2 + i * 0.15), D.mat("leather"), Vector3(0, i * 0.9, 0))
		m.tpl_mark(c, "chest", Vector3(-0.6, 0.63, -2.1))
		m.tpl_mark(c, "floor", Vector3(0.6, 0.06, 0.6))


## A row of pens with iron fronts. The dogs were kept for the night watch. The pens are quiet.
static func build_kennel(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var iron := D.mat("iron")
	var open := v == "open"
	m._solid(room, Vector3(5.0, 2.0, 1.8), Vector3(1.0, 1.0, -2.0))
	for x: float in [-1.5, 0.17, 1.83, 3.5]:
		D.box(room, Vector3(0.1, 2.0, 1.8), Vector3(x, 1.0, -2.0), D.mat("wall_boards"))
	for p in 3:
		var cx := -0.67 + p * 1.67
		D.box(room, Vector3(0.9, 0.7, 0.7), Vector3(cx, 0.35, -2.4), D.mat("wood_old"))
		D.box(room, Vector3(0.3, 0.4, 0.02), Vector3(cx, 0.2, -2.04), D.flat(Color(0.02, 0.02, 0.02)))
		D.box(room, Vector3(1.0, 0.04, 0.8), Vector3(cx, 0.8, -2.4), D.mat("wood_dark"), Vector3(0, 0, 0.3))
		D.cyl(room, 0.12, 0.06, Vector3(cx + 0.4, 0.03, -0.7), D.mat("steel"), 8)
		if open and p != 1:
			# The gate swung out, bars bent
			for i in 6:
				D.box(room, Vector3(0.04, 1.8, 0.04), Vector3(cx - 0.75, 0.9, -1.1 + 0.05 + i * 0.18), iron)
		else:
			for i in 7:
				D.box(room, Vector3(0.04, 1.8, 0.04), Vector3(cx - 0.65 + i * 0.22, 0.9, -1.12), iron)
	D.box(room, Vector3(5.0, 0.06, 0.06), Vector3(1.0, 1.82, -1.12), iron)
	m._solid(room, Vector3(0.8, 0.9, 1.0), Vector3(3.4, 0.45, 1.0))
	D.box(room, Vector3(0.8, 0.9, 1.0), Vector3(3.4, 0.45, 1.0), D.mat("steel_dark"))
	_moon(m, room, Vector3(0, 3.3, 0), 0.7, 10.0)
	_wall_lantern(m, room, Vector3(-3.75, 2.4, -2.0), Vector3(1, 0, 0), 0.9, open)
	if open:
		for i in 3:
			D.box(room, Vector3(0.25, 0.05, 0.05), Vector3(-1.0 + i * 0.6, 0.03, 0.8 - i * 0.3), D.mat("bone"), Vector3(0, i * 1.1, 0))
		D.box(room, Vector3(0.03, 0.03, 1.6), Vector3(-2.2, 0.02, 0.2), iron, Vector3(0, 0.7, 0))
		m.tpl_mark(c, "bowl", Vector3(-0.8, 0.06, -0.6))
	else:
		D.box(room, Vector3(0.03, 0.03, 0.9), Vector3(1.0, 1.0, -1.08), iron, Vector3(0, PI / 2, 0.2))
		m.tpl_mark(c, "straw", Vector3(-3.0, 0.06, -2.2))
	m.tpl_mark(c, "bin", Vector3(3.4, 0.93, 1.0))
	m.tpl_stand(c, Vector3(-1.5, 0, 1.0), 0.0)
	m.tpl_stand(c, Vector3(1.6, 0, 0.0), PI)


## Under the water tower: four legs, a pump, the tank's black belly overhead. The tonic's water.
static func build_water_tower_base(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var steel := D.mat("steel_dark")
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var leg := Vector3(sx * 1.6, 1.8, sz * 1.6)
			m._solid(room, Vector3(0.4, 3.6, 0.4), leg)
			D.box(room, Vector3(0.3, 3.6, 0.3), leg, steel)
			D.box(room, Vector3(0.5, 0.2, 0.5), Vector3(leg.x, 0.1, leg.z), D.mat("stone"))
	for s: int in [-1, 1]:
		D.box(room, Vector3(3.2, 0.1, 0.1), Vector3(0, 2.9, s * 1.6), steel)
		D.box(room, Vector3(0.1, 0.1, 3.2), Vector3(s * 1.6, 2.9, 0), steel)
	D.box(room, Vector3(4.4, 0.25, 4.4), Vector3(0, 3.45, 0), steel)
	for i in 7:
		D.box(room, Vector3(0.36, 0.04, 0.04), Vector3(1.6, 0.4 + i * 0.4, -1.32), steel)
	m._solid(room, Vector3(0.8, 1.2, 0.8), Vector3(0, 0.6, 0))
	D.box(room, Vector3(0.8, 1.2, 0.8), Vector3(0, 0.6, 0), D.mat("painted_green"))
	D.cyl(room, 0.12, 2.2, Vector3(0, 2.3, 0), steel, 6)
	D.cyl(room, 0.22, 0.04, Vector3(0, 0.8, 0.43), D.mat("iron"), 8, -1.0, Vector3(PI / 2, 0, 0))
	_moon(m, room, Vector3(-2.6, 3.3, -2.6), 0.8, 12.0)
	_wall_lantern(m, room, Vector3(0, 2.4, 3.75), Vector3(0, 0, -1), 0.9, v == "stained")
	if v == "stained":
		# What runs off here is green, and it glows
		_spill(room, Vector3(0.8, 0, 1.4), 0.7)
		_spill(room, Vector3(-0.6, 0, -1.0), 0.4)
		m._light(room, Vector3(0.8, 0.3, 1.4), TONIC, 0.6, 4.0, true)
		m._solid(room, Vector3(0.6, 0.9, 0.6), Vector3(-2.6, 0.45, -2.6))
		D.cyl(room, 0.28, 0.9, Vector3(-2.6, 0.45, -2.6), D.mat("painted_green"), 8)
		P.sign(room, Vector3(-2.6, 0.55, -2.29), "label_tonic", 0.25, Vector3(0, 0, 1))
		m.tpl_mark(c, "drum", Vector3(-2.6, 0.93, -2.6))
	else:
		for p: Vector3 in [Vector3(0.9, 0, 1.2), Vector3(-1.0, 0, -0.9), Vector3(1.2, 0, -1.1)]:
			D.box(room, Vector3(0.9, 0.01, 0.7), Vector3(p.x, 0.013, p.z), D.mat("floor_water", Vector2(0.9, 0.7)), Vector3(0, p.x, 0))
			D.box(room, Vector3(0.02, 0.4, 0.02), Vector3(p.x, 3.1, p.z), D.flat(Color(0.5, 0.6, 0.7), 0.4))
		m.tpl_mark(c, "leg", Vector3(2.6, 0.06, -2.6))
	m.tpl_mark(c, "pump", Vector3(0.0, 1.23, 0.0))
	m.tpl_stand(c, Vector3(-2.6, 0, 2.6), PI / 4)
	m.tpl_stand(c, Vector3(2.6, 0, -0.4), -PI / 2)


## The yard behind the bottling plant: crates of tonic waiting for the vans.
static func build_bottling_yard(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var toppled := v == "toppled"
	_moon(m, room, Vector3(0, 3.3, 0), 0.8, 13.0)
	_wall_lantern(m, room, Vector3(-3.6, 2.5, -3.75), Vector3(0, 0, 1), 1.0, toppled)
	P.sign(room, Vector3(1.0, 2.6, -3.97), "label_tonic", 0.6, Vector3(0, 0, 1))
	# Stacks of crates: [centre on the ground, how many high]
	var stacks := [[Vector3(0.0, 0, -2.6), 1], [Vector3(2.2, 0, 1.0), 1 if toppled else 2], [Vector3(2.6, 0, -2.4), 2]]
	if not toppled:
		stacks.append([Vector3(-2.0, 0, -2.2), 3])
	for st: Array in stacks:
		var at: Vector3 = st[0]
		var n: int = st[1]
		m._solid(room, Vector3(1.2, n * 0.6, 1.2), at + Vector3(0, n * 0.3, 0))
		for k in n:
			_tonic_crate(room, at + Vector3(0, 0.3 + k * 0.6, 0), Vector3(1.1, 0.6, 1.1), k * 0.07)
	for i in 3:
		P.bottle(room, Vector3(-0.3 + i * 0.25, 0.6, -2.5), not toppled)
	if toppled:
		# The tall stack came down: crates across the yard, bottles broken, green everywhere
		for cr: Array in [[Vector3(-2.6, 0.3, -2.4), 0.3], [Vector3(-1.5, 0.3, -1.2), -0.4], [Vector3(-2.2, 0.3, -0.2), 0.5]]:
			var p: Vector3 = cr[0]
			var yaw: float = cr[1]
			m._solid(room, Vector3(1.1, 0.6, 1.1), p, yaw)
			_tonic_crate(room, p, Vector3(1.1, 0.6, 1.1), yaw)
		_spill(room, Vector3(-0.5, 0, 0.3), 0.8)
		_spill(room, Vector3(-3.4, 0, -1.0), 0.5)
		m._light(room, Vector3(-0.5, 0.3, 0.3), TONIC, 0.7, 5.0, true)
		m.tpl_mark(c, "crate", Vector3(2.2, 0.63, 1.0))
		m.tpl_mark(c, "puddle", Vector3(-0.4, 0.06, 1.3))
	else:
		# A hand truck left by the stacks
		D.box(room, Vector3(0.05, 1.2, 0.05), Vector3(-0.6, 0.6, 1.5), D.mat("steel"), Vector3(0.2, 0, 0))
		D.box(room, Vector3(0.5, 0.04, 0.3), Vector3(-0.6, 0.03, 1.4), D.mat("steel"))
		m.tpl_mark(c, "crate", Vector3(0.0, 0.63, -2.6))
		m.tpl_mark(c, "yard", Vector3(-3.5, 0.06, 3.0))
	m.tpl_stand(c, Vector3(0.0, 0, 0.8), PI)
	m.tpl_stand(c, Vector3(-3.2, 0, 2.0), 0.0)


## Where the vans back up to the plant. The dock platform, crates and the night's manifest.
static func build_loading_dock(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var loaded := v == "loaded"
	var steel := D.mat("steel_dark")
	var yellow := D.flat(Color(0.62, 0.52, 0.18))
	# The dock itself: a metre of poured concrete along the back wall, a paler top with a steel
	# edge, warning stripes under the edge. Too high to step onto; lorries back up to it.
	m._solid(room, Vector3(10.0, 1.0, 1.6), Vector3(0, 0.5, -2.2))
	D.box(room, Vector3(10.0, 0.96, 1.6), Vector3(0, 0.48, -2.2), D.mat("dock_face", Vector2(2.0, 0.96)))
	D.box(room, Vector3(10.0, 0.04, 1.63), Vector3(0, 0.98, -2.185), D.mat("dock_top", Vector2(2, 2)))
	D.box(room, Vector3(10.0, 0.05, 0.05), Vector3(0, 0.985, -1.36), steel)
	D.box(room, Vector3(10.0, 0.18, 0.02), Vector3(0, 0.86, -1.39), D.mat("hazard", Vector2(1.0, 0.5)))
	# The bay: a roller shutter in the wall, rubber buffers either side of it on the dock's face,
	# a steel plate on the lip and the lorry's lines painted out across the yard
	var bay := 0.0
	D.box(room, Vector3(3.2, 2.5, 0.06), Vector3(bay, 2.25, -2.95), D.mat("shutter"))
	D.box(room, Vector3(3.2, 0.1, 0.1), Vector3(bay, 1.05, -2.93), D.mat("steel"))
	D.box(room, Vector3(3.56, 0.32, 0.2), Vector3(bay, 3.64, -2.88), steel)
	for s: float in [-1.0, 1.0]:
		D.box(room, Vector3(0.14, 2.5, 0.12), Vector3(bay + s * 1.67, 2.25, -2.92), steel)
		D.box(room, Vector3(0.44, 0.66, 0.03), Vector3(bay + s * 1.35, 0.58, -1.385), steel)
		D.box(room, Vector3(0.32, 0.54, 0.14), Vector3(bay + s * 1.35, 0.58, -1.31), D.mat("plastic_black"))
		D.box(room, Vector3(0.1, 0.012, 3.2), Vector3(bay + s * 1.55, 0.008, 0.26), yellow)
	D.box(room, Vector3(2.0, 0.012, 0.8), Vector3(bay, 1.004, -1.82), steel)
	P.W.paint(room, Vector3(bay, 2.35, -2.915), Vector3(0, 0, 1), ["KEEP", "CLEAR"], 0.06, Color(0.78, 0.60, 0.12))
	P.sign(room, Vector3(-2.0, 1.9, -2.97), "chart", 0.6, Vector3(0, 0, 1))
	_moon(m, room, Vector3(0, 3.3, 0.5), 0.7, 12.0)
	_wall_lantern(m, room, Vector3(2.6, 2.6, -2.75), Vector3(0, 0, 1), 1.0 if loaded else 0.7, not loaded)
	if loaded:
		for x: float in [-3.9, -2.9, 2.6, 3.6]:
			_tonic_crate(room, Vector3(x, 1.3, -2.3), Vector3(0.8, 0.6, 0.8))
		_tonic_crate(room, Vector3(-3.4, 1.9, -2.3), Vector3(0.8, 0.6, 0.8), 0.2)
		m._solid(room, Vector3(0.8, 0.8, 0.8), Vector3(2.2, 0.4, 0.8))
		_tonic_crate(room, Vector3(2.2, 0.4, 0.8), Vector3(0.8, 0.8, 0.8))
		# A sack truck leant on the crate: two rails, a toe plate, two wheels
		var truck := Node3D.new()
		room.add_child(truck)
		truck.position = Vector3(2.2, 0.1, 1.46)
		truck.rotation.x = -0.3
		for s: float in [-1.0, 1.0]:
			D.box(truck, Vector3(0.04, 1.2, 0.04), Vector3(s * 0.17, 0.6, 0), D.mat("steel"))
			D.cyl(truck, 0.1, 0.05, Vector3(s * 0.23, 0.0, 0.06), D.mat("plastic_black"), 8, -1.0, Vector3(0, 0, PI / 2))
		for y: float in [0.45, 0.85, 1.18]:
			D.box(truck, Vector3(0.38, 0.04, 0.03), Vector3(0, y, 0), D.mat("steel"))
		D.box(truck, Vector3(0.4, 0.02, 0.24), Vector3(0, 0.0, -0.13), D.mat("steel"))
		m.tpl_mark(c, "platform", Vector3(-1.9, 1.03, -1.8))
		m.tpl_mark(c, "crates", Vector3(2.2, 0.83, 0.8))
		m.tpl_mark(c, "bay", Vector3(-3.0, 0.06, 0.2))
	else:
		# Gone out tonight. One crate dropped on the dock and burst: tipped on a corner, a side
		# off it, bottles rolled out, the tonic run down the dock's face to the yard
		D.box(room, Vector3(0.8, 0.55, 0.8), Vector3(-2.6, 1.37, -2.25), D.mat("crate_tonic", Vector2(0.8, 0.55)), Vector3(0, 0.4, 0.24))
		D.box(room, Vector3(0.78, 0.03, 0.52), Vector3(-1.8, 1.02, -1.95), D.mat("wood_light"), Vector3(0, -0.5, 0))
		for i in 3:
			D.cyl(room, 0.05, 0.26, Vector3(-2.35 + i * 0.22, 1.05, -1.62 - (i % 2) * 0.14), D.mat("tonic", Vector2.ONE, Color.WHITE, 0.5), 6, 0.03, Vector3(0, 0.6 * i, PI / 2))
		D.box(room, Vector3(0.14, 0.9, 0.012), Vector3(-2.5, 0.5, -1.372), D.mat("tonic", Vector2.ONE, Color.WHITE, 0.4))
		_spill(room, Vector3(-2.5, 0, -0.9), 0.4)
		# A bare pallet left in the yard: three runners, four boards across them. Low enough to
		# walk over (main.gd, _is_low_flat).
		m._solid(room, Vector3(1.2, 0.15, 1.0), Vector3(2.2, 0.075, 0.8))
		for x: float in [-0.52, 0.0, 0.52]:
			D.box(room, Vector3(0.12, 0.1, 0.94), Vector3(2.2 + x, 0.05, 0.8), D.mat("wood_dark"))
		for i in 4:
			D.box(room, Vector3(1.2, 0.04, 0.19), Vector3(2.2, 0.12, 0.43 + i * 0.247), D.mat("wood_light" if i != 2 else "wood_old"))
		m.tpl_mark(c, "platform", Vector3(1.5, 1.03, -2.0))
		m.tpl_mark(c, "pallet", Vector3(2.2, 0.18, 0.8))
	m.tpl_stand(c, Vector3(0.0, 0, 0.3), 0.0)
	m.tpl_stand(c, Vector3(-3.0, 0, 1.4), PI / 2)


# ================================================================ combat places

## The compound's dead, under the hedge, and an older tomb at the back.
static func build_graveyard(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var dug := v == "dug"
	var i := 0
	for z: float in [-3.2, -1.2, 1.0]:
		for x: float in [-3.0, -1.6, 1.6, 3.0]:
			_headstone(m, room, Vector3(x, 0, z), (0.18 if i % 3 == 1 else -0.1) if dug else 0.0)
			i += 1
	m._solid(room, Vector3(1.8, 0.9, 1.0), Vector3(0, 0.45, -4.0))
	P.tomb(room, Vector3(0, 0.45, -4.0), Vector3(1.8, 0.9, 1.0))
	P.candle(room, Vector3(-0.6, 0.94, -4.0), 0.2, "wax_red")
	m.tpl_mark(c, "key", Vector3(0.4, 0.97, -4.0))
	if dug:
		# A grave opened tonight: the pit, the spoil heap, the spade left in it
		m._solid(room, Vector3(0.9, 0.2, 1.8), Vector3(-2.3, 0.1, 3.0))
		D.box(room, Vector3(0.9, 0.02, 1.8), Vector3(-2.3, 0.012, 3.0), D.flat(Color(0.02, 0.015, 0.01)))
		m._solid(room, Vector3(1.0, 0.5, 1.8), Vector3(-3.4, 0.25, 3.0))
		D.box(room, Vector3(1.0, 0.5, 1.8), Vector3(-3.4, 0.25, 3.0), D.mat("floor_mud"), Vector3(0, 0.1, 0))
		D.box(room, Vector3(0.05, 1.1, 0.05), Vector3(-3.4, 0.9, 3.0), D.mat("wood_old"), Vector3(0.2, 0, -0.3))
		_moon(m, room, Vector3(0, 3.3, 0), 0.7, 15.0)
		_dropped_lantern(m, room, Vector3(-1.5, 0, 3.3), 0.7)
		m.tpl_mark(c, "grave", Vector3(-1.5, 0.06, 2.0))
	else:
		for x: float in [-1.6, 3.0]:
			D.box(room, Vector3(0.3, 0.05, 0.12), Vector3(x, 0.025, -1.0), D.flat(Color(0.40, 0.30, 0.32)), Vector3(0, 0.5, 0))
		_moon(m, room, Vector3(0, 3.3, 0), 0.9, 15.0)
		_post_lantern(m, room, Vector3(-4.0, 0, -4.0))
		m.tpl_mark(c, "grave", Vector3(2.3, 0.06, -2.2))
	m.tpl_stand(c, Vector3(0.0, 0, 0.0), PI)
	m.tpl_stand(c, Vector3(2.3, 0, 2.8), -PI / 2)


## Inside the boathouse: a slip of black water to the lake doors, a hull on trestles.
static func build_boathouse(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var old := D.mat("wood_old")
	var sunk := v == "sunk"
	m._solid(room, Vector3(2.6, 1.0, 5.0), Vector3(-1.0, 0.5, -1.4))
	D.box(room, Vector3(2.6, 0.02, 5.0), Vector3(-1.0, 0.016, -1.4), D.mat("floor_water", Vector2(2.6, 5.0)))
	for s: int in [-1, 1]:
		D.box(room, Vector3(0.1, 0.15, 5.0), Vector3(-1.0 + s * 1.3, 0.075, -1.4), D.mat("wood_dark"))
	# The lake doors at the end of the slip, moonlight in the gap
	D.box(room, Vector3(2.6, 2.6, 0.06), Vector3(-1.0, 1.3, -3.96), D.mat("wall_boards"))
	D.box(room, Vector3(0.08, 2.4, 0.04), Vector3(-1.0, 1.3, -3.9), D.flat(Color(0.35, 0.40, 0.55), 0.8))
	_moon(m, room, Vector3(-1.0, 2.0, -3.4), 0.6, 7.0)
	_wall_lantern(m, room, Vector3(-3.75, 2.3, 2.2), Vector3(1, 0, 0), 1.0, sunk)
	# The hull rack
	m._solid(room, Vector3(1.2, 0.9, 2.4), Vector3(2.6, 0.45, -2.4))
	for z: float in [-3.3, -1.5]:
		D.box(room, Vector3(1.1, 0.5, 0.1), Vector3(2.6, 0.25, z), D.mat("wood_dark"))
	D.box(room, Vector3(1.0, 0.4, 2.3), Vector3(2.6, 0.7, -2.4), old)
	D.box(room, Vector3(0.08, 0.06, 2.3), Vector3(2.6, 0.93, -2.4), D.mat("wood_dark"))
	if sunk:
		# The boat's gone down at its moorings; only the bow shows. Nets everywhere.
		D.box(room, Vector3(0.9, 0.35, 1.2), Vector3(-1.0, 0.2, -0.6), old, Vector3(0.45, 0.2, 0))
		for i in 4:
			D.box(room, Vector3(0.9, 0.01, 0.6), Vector3(0.6 + (i % 2) * 0.6, 0.013, 1.6 + i * 0.4), D.flat(Color(0.20, 0.22, 0.18)), Vector3(0, i * 0.7, 0))
		m._solid(room, Vector3(0.8, 0.8, 0.8), Vector3(-3.3, 0.4, 2.6))
		D.box(room, Vector3(0.8, 0.8, 0.8), Vector3(-3.3, 0.4, 2.6), D.mat("crate"))
		m.tpl_mark(c, "nets", Vector3(1.2, 0.06, 2.2))
	else:
		D.box(room, Vector3(1.0, 0.35, 2.6), Vector3(-1.0, 0.2, -1.6), old)
		D.box(room, Vector3(0.8, 0.05, 2.3), Vector3(-1.0, 0.36, -1.6), D.flat(Color(0.05, 0.05, 0.05)))
		D.box(room, Vector3(1.0, 0.05, 0.25), Vector3(-1.0, 0.36, -1.4), old)
		for s: int in [-1, 1]:
			D.box(room, Vector3(0.05, 0.05, 2.0), Vector3(-1.0 + s * 0.35, 0.42, -1.6), D.mat("wood_light"))
		D.cyl(room, 0.3, 0.12, Vector3(1.0, 0.06, 1.8), D.mat("linen"), 8)
		m.tpl_mark(c, "dock", Vector3(1.0, 0.06, -3.4))
	m.tpl_mark(c, "hull", Vector3(2.6, 0.93, -2.0))
	m.tpl_stand(c, Vector3(1.2, 0, 1.6), PI)
	m.tpl_stand(c, Vector3(-2.0, 0, 2.6), 0.0)


## The foot of the bell tower: stairs winding up, the bell rope, the board of the hours.
static func build_bell_tower_foot(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var fallen := v == "fallen"
	var stair := Vector3(1.95, 0, -1.95)
	m._solid(room, Vector3(2.0, 3.6, 2.0), stair + Vector3(0, 1.8, 0))
	D.cyl(room, 0.12, 3.6, stair + Vector3(0, 1.8, 0), D.mat("stone"), 8)
	for i in 18:
		var a := i * 0.55
		var dir := Vector3(sin(a), 0, cos(a))
		D.box(room, Vector3(0.3, 0.18, 0.9), stair + dir * 0.5 + Vector3(0, 0.09 + i * 0.2, 0), D.mat("stone"), Vector3(0, a, 0))
	# The alms box
	m._solid(room, Vector3(0.8, 0.7, 0.6), Vector3(-2.0, 0.35, -2.2))
	D.box(room, Vector3(0.8, 0.7, 0.6), Vector3(-2.0, 0.35, -2.2), D.mat("wood_dark"))
	D.box(room, Vector3(0.2, 0.02, 0.04), Vector3(-2.0, 0.71, -2.2), D.flat(Color(0.02, 0.02, 0.02)))
	# Vespers, Compline, Matins, Lauds
	P.W.plate(room, Vector3(-0.7, 2.1, -2.97), Vector3(0, 0, 1), ["VESPERS", "COMPLINE", "MATINS", "LAUDS"], 0.026)
	# The tower book, on its shelf under them (room_finds.gd: there are two bells, and what became of each)
	D.box(room, Vector3(0.56, 0.05, 0.34), Vector3(-0.7, 1.0, -2.8), D.mat("wood_dark"))
	for x: float in [-0.9, -0.5]:
		D.box(room, Vector3(0.05, 0.2, 0.24), Vector3(x, 0.88, -2.85), D.mat("wood_dark"))
	P.book_open(room, Vector3(-0.7, 1.03, -2.78), PI)
	m.tpl_mark(c, "tower_book", Vector3(-0.7, 1.06, -2.78))
	_window(room, Vector3(-2.97, 2.4, -1.6), Vector3(1, 0, 0), Vector2(0.3, 0.9))
	_moon(m, room, Vector3(-2.5, 2.4, -1.6), 0.4, 6.0)
	var rope := Vector3(-0.6, 0, -0.6)
	if fallen:
		# The bell came through the floor above. The rope came with it.
		D.box(room, Vector3(1.6, 0.02, 1.6), Vector3(-0.3, 3.58, 0.0), D.flat(Color(0.02, 0.02, 0.02)))
		m._solid(room, Vector3(1.4, 1.2, 1.4), Vector3(-0.3, 0.6, 0.0))
		D.cyl(room, 0.68, 1.1, Vector3(-0.3, 0.55, 0.0), D.mat("brass"), 8, 0.42, Vector3(0.35, 0, 0.2))
		for k in 5:
			D.box(room, Vector3(0.9, 0.05, 0.15), Vector3(0.4 + (k % 2) * 0.5, 0.03, 1.0 - k * 0.35), D.mat("wood_old"), Vector3(0, k * 0.8, 0.05))
		D.cyl(room, 0.3, 0.1, Vector3(-1.4, 0.05, 1.4), D.mat("linen", Vector2.ONE, Color(0.7, 0.6, 0.45)), 8)
		_dropped_lantern(m, room, Vector3(1.2, 0, 1.6), 0.7)
		m.tpl_mark(c, "key", Vector3(0.55, 0.06, -0.4))
		m.tpl_mark(c, "box", Vector3(-2.0, 0.73, -2.2))
	else:
		D.box(room, Vector3(0.6, 0.02, 0.6), Vector3(rope.x, 3.58, rope.z), D.flat(Color(0.02, 0.02, 0.02)))
		# The rope hangs from the hole in the boards: it can swing (story event G03)
		var line := Node3D.new()
		line.set_meta("keep", true)
		line.add_to_group("bell_rope")
		room.add_child(line)
		line.position = rope + Vector3(0, 3.58, 0)
		D.cyl(line, 0.025, 2.6, Vector3(0, -1.28, 0), D.mat("linen", Vector2.ONE, Color(0.7, 0.6, 0.45)), 6)
		D.cyl(line, 0.06, 0.45, Vector3(0, -2.28, 0), D.flat(Color(0.5, 0.1, 0.1)), 6)
		_wall_lantern(m, room, Vector3(-1.8, 2.3, 2.75), Vector3(0, 0, -1), 1.0)
		m.tpl_mark(c, "key", Vector3(-2.0, 0.73, -2.2))
		m.tpl_mark(c, "floor", Vector3(0.6, 0.06, 0.4))
	m.tpl_stand(c, Vector3(0.6, 0, 1.4), PI)
	m.tpl_stand(c, Vector3(-1.2, 0, 1.2), PI)


# ================================================================ safe rooms

## The gatehouse: the warden's desk, the board of gate keys, the visitors' book. A typewriter.
static func build_gatehouse(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var west := v == "west_desk"
	var desk := Vector3(-1.9, 0, 0.2) if west else Vector3(1.9, 0, -0.2)
	var front := Vector3(1, 0, 0) if west else Vector3(-1, 0, 0)
	_typewriter_desk(m, room, c, desk, Vector3(0.8, 0.8, 1.4), front, "wood_dark")
	m.add_item_box(room, Vector3(-2.2, 0, 2.2) if west else Vector3(2.2, 0, -2.2), front)   # the item box
	P.book_open(room, desk + Vector3(0, 0.8, 0.45), D.yaw_to(front))
	# The gate's gun rack, on the desk's wall, nearer the drive door
	_gun_rack(m, room, c, -2.47 if west else 2.47, -1.9 if west else 1.9)
	# The key board on the wall across from the desk: one hook is empty
	var wall_x := 2.47 if west else -2.47
	var bx := Vector3(wall_x, 1.6, -0.6)
	D.box(room, Vector3(0.04, 0.6, 0.9), bx, D.mat("wood_dark"))
	for k in 6:
		if k == 4:
			continue
		D.box(room, Vector3(0.03, 0.1, 0.06), bx + Vector3(-signf(wall_x) * 0.03, 0.12 - int(k / 3) * 0.25, -0.3 + (k % 3) * 0.3), D.mat("key_tag"))
	_window(room, Vector3(wall_x, 2.0, 1.5), -front, Vector2(0.8, 0.6))
	_moon(m, room, Vector3(wall_x * 0.8, 2.0, 1.5), 0.3, 4.0)
	m._light(room, Vector3(0, 3.2, 0), WARM, 0.9, 7.0)
	P.clock(room, Vector3(-wall_x, 2.8, 1.6), front)


## The groundskeeper's cottage: a cot, a stove, a desk with a typewriter. Somebody lives here.
static func build_groundskeepers_cottage(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var kept := v == "kept"
	var desk := Vector3(-2.5, 0, -0.3) if kept else Vector3(-1.2, 0, -1.85)
	var front := Vector3(1, 0, 0) if kept else Vector3(0, 0, 1)
	var size := Vector3(0.8, 0.8, 1.4) if kept else Vector3(1.4, 0.8, 0.8)
	_typewriter_desk(m, room, c, desk, size, front, "wood")
	m.add_item_box(room, Vector3(1.7, 0, -2.2), Vector3(0, 0, 1))   # the item box, under the window
	m._bed(room, Vector3(0.6, 0, -1.4), "cot")
	var stove := Vector3(-1.4, 0.45, -1.95) if kept else Vector3(-2.55, 0.45, 0.6)
	m._solid(room, Vector3(0.7, 0.9, 0.7), stove)
	D.box(room, Vector3(0.7, 0.9, 0.7), stove, D.mat("iron"))
	D.cyl(room, 0.08, 2.25, stove + Vector3(0, 1.575, 0), D.mat("iron"), 6)
	_window(room, Vector3(2.0, 2.0, -2.47), Vector3(0, 0, 1), Vector2(0.8, 0.6))
	_moon(m, room, Vector3(2.0, 2.0, -2.0), 0.3, 4.0)
	m._light(room, Vector3(0.5, 3.2, 0.6), WARM, 0.9, 7.0)
	# A gun rack by the door, on the west wall
	_gun_rack(m, room, c, -2.97, 1.6)
	if kept:
		# Kettle on, a coat on the peg
		D.cyl(room, 0.1, 0.15, stove + Vector3(0.1, 0.525, 0), D.mat("steel_dark"), 6, 0.06)
		D.box(room, Vector3(0.12, 0.08, 0.02), stove + Vector3(0, 0.2, 0.36), D.flat(Color(1.0, 0.45, 0.15), 1.6))
		D.box(room, Vector3(0.4, 0.9, 0.12), Vector3(2.0, 1.4, 2.4), D.mat("leather"))
		m.tpl_mark(c, "bed", Vector3(0.6, 0.63, -1.0))
	else:
		# Packed to leave: a case on the bed, the stove cold, boxes by the door
		D.box(room, Vector3(0.6, 0.2, 0.4), Vector3(0.6, 0.7, -1.6), D.mat("leather"))
		m._solid(room, Vector3(0.6, 0.7, 0.5), Vector3(2.2, 0.35, 1.8))
		D.box(room, Vector3(0.6, 0.4, 0.5), Vector3(2.2, 0.2, 1.8), D.mat("cardboard"))
		D.box(room, Vector3(0.5, 0.3, 0.4), Vector3(2.2, 0.55, 1.8), D.mat("cardboard"), Vector3(0, 0.3, 0))
		m.tpl_mark(c, "case", Vector3(1.4, 0.06, 1.6))

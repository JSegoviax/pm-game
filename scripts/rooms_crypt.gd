extends RefCounted
## Random rooms of the Crypt: the catacombs under the compound, where the Quiet Hour buries its
## founders and the blind Kept wander between the candles.
## The format is described in regions.gd. Keep furniture at least 1.6 m clear of every socket,
## used or not, so whichever doors tonight's plan opens can be walked through.
## Nothing down here has a ceiling lamp but the Crypt Keeper's: the light is candles, warm and
## low, and a cold blue that comes from nowhere in particular.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/dressing.gd")
const PL := preload("res://scripts/plants.gd")

const CANDLE := Color(1.0, 0.68, 0.38)
const WARM := Color(1.0, 0.78, 0.5)
const BLUE := Color(0.5, 0.6, 0.85)
const PALE := Color(0.72, 0.9, 0.78)
const FUNGUS := Color(0.86, 0.84, 0.7)

const TEMPLATES := [
	# ------------------------------------------------------------ tunnels
	{"id": "catacomb_passage", "name": "Catacomb Passage", "region": "crypt", "tags": ["corridor", "combat"],
		"size": Vector2(3, 12), "floor": "floor_crypt", "wall": "wall_crypt", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94)],
		"variants": ["candled", "dark"], "build": "build_catacomb_passage"},
	{"id": "flooded_tunnel", "name": "Flooded Tunnel", "region": "crypt", "tags": ["corridor", "combat"],
		"size": Vector2(4, 11), "floor": "floor_water", "wall": "wall_rock", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, -5.44), Vector3(0, 0, 5.44), Vector3(1.94, 0, 1.0)],
		"variants": ["rubble", "drift"], "build": "build_flooded_tunnel"},
	{"id": "ossuary_stair", "name": "Ossuary Stair", "region": "crypt", "tags": ["corridor", "combat"],
		"size": Vector2(4, 10), "floor": "floor_crypt", "wall": "wall_stairs", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, -4.94), Vector3(0, 0, 4.94)],
		"variants": ["candled", "fallen"], "build": "build_ossuary_stair"},
	{"id": "narrow_crawl", "name": "Narrow Crawl", "region": "crypt", "tags": ["corridor", "combat"],
		"size": Vector2(3, 9), "floor": "floor_mud", "wall": "wall_rock", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, -4.44), Vector3(0, 0, 4.44)],
		"variants": ["shored", "collapsed"], "build": "build_narrow_crawl"},
	{"id": "root_tunnel", "name": "Root Tunnel", "region": "crypt", "tags": ["corridor", "combat"],
		"size": Vector2(4, 10), "floor": "floor_mud", "wall": "wall_rock", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, -4.94), Vector3(0, 0, 4.94), Vector3(-1.94, 0, 1.0)],
		"variants": ["dry", "weeping"], "build": "build_root_tunnel"},
	# ------------------------------------------------------------ rooms
	{"id": "burial_niche_gallery", "name": "Burial Niche Gallery", "region": "crypt", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_crypt", "wall": "wall_crypt", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, 3.94), Vector3(3.94, 0, -1.0)],
		"variants": ["sealed", "opened"], "build": "build_burial_niche_gallery"},
	{"id": "reliquary", "name": "Reliquary", "region": "crypt", "tags": ["combat"],
		"size": Vector2(6, 6), "floor": "floor_chapel", "wall": "wall_crypt", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, 2.94), Vector3(-2.94, 0, 0.5)],
		"variants": ["kept", "plundered"], "build": "build_reliquary"},
	{"id": "embalming_room", "name": "Embalming Room", "region": "crypt", "tags": ["combat"],
		"size": Vector2(7, 6), "floor": "floor_crypt", "wall": "wall_crypt", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(-3.44, 0, 0.0), Vector3(1.0, 0, -2.94)],
		"variants": ["cold", "in_use"], "build": "build_embalming_room"},
	{"id": "old_chapel", "name": "Old Chapel", "region": "crypt", "tags": ["combat"],
		"size": Vector2(8, 10), "floor": "floor_chapel", "wall": "wall_chapel", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, 4.94), Vector3(3.94, 0, -2.5)],
		"variants": ["vigil", "desecrated"], "build": "build_old_chapel"},
	{"id": "cistern", "name": "Cistern", "region": "crypt", "tags": ["dead_end"],
		"size": Vector2(6, 6), "floor": "floor_water", "wall": "wall_rock", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, 2.94)],
		"variants": ["still", "dripping"], "build": "build_cistern"},
	{"id": "bone_pit", "name": "Bone Pit", "region": "crypt", "tags": ["dead_end"],
		"size": Vector2(6, 6), "floor": "floor_crypt", "wall": "wall_rock", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, -2.94)],
		"variants": ["heaped", "picked"], "build": "build_bone_pit"},
	{"id": "mausoleum", "name": "Mausoleum", "region": "crypt", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_crypt", "wall": "wall_crypt", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, 3.94), Vector3(0, 0, -3.94)],
		"variants": ["sealed", "broken"], "build": "build_mausoleum"},
	{"id": "crypt_keepers_room", "name": "Crypt Keeper's Room", "region": "crypt", "tags": ["safe"],
		"size": Vector2(5, 5), "floor": "floor_chapel", "wall": "wall_crypt", "ceil": "ceil_stone", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.44), Vector3(2.44, 0, 1.0)],
		"variants": ["west_desk", "north_desk"], "build": "build_crypt_keepers_room"},
	{"id": "well_shaft", "name": "Well Shaft", "region": "crypt", "tags": ["dead_end", "wellhead"],
		"size": Vector2(4, 4), "floor": "floor_crypt", "wall": "wall_rock", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, 1.94)],
		"variants": ["rope", "grated"], "build": "build_well_shaft"},
	{"id": "candle_store", "name": "Candle Store", "region": "crypt", "tags": ["storage"],
		"size": Vector2(4, 5), "floor": "floor_crypt", "wall": "wall_stairs", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, 2.44), Vector3(-1.94, 0, -0.5)],
		"variants": ["stocked", "looted"], "build": "build_candle_store"},
	{"id": "confessional", "name": "Confessional", "region": "crypt", "tags": [],
		"size": Vector2(4, 8), "floor": "floor_chapel", "wall": "wall_chapel", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, -3.94), Vector3(0, 0, 3.94), Vector3(1.94, 0, 1.5)],
		"variants": ["curtained", "torn"], "build": "build_confessional"},
	{"id": "novices_cells", "name": "Novices' Cells", "region": "crypt", "tags": ["combat"],
		"size": Vector2(10, 6), "floor": "floor_crypt", "wall": "wall_stairs", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(-4.94, 0, 0.0), Vector3(4.94, 0, 0.0)],
		"variants": ["kept", "abandoned"], "build": "build_novices_cells"},
	{"id": "mushroom_grotto", "name": "Mushroom Grotto", "region": "crypt", "tags": ["garden"],
		"size": Vector2(7, 7), "floor": "floor_mud", "wall": "wall_rock", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, 3.44), Vector3(-3.44, 0, 0.0)],
		"variants": ["glowing", "sparse"], "build": "build_mushroom_grotto"},
	{"id": "hall_of_names", "name": "Hall of Names", "region": "crypt", "tags": ["combat"],
		"size": Vector2(6, 12), "floor": "floor_crypt", "wall": "wall_crypt", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94)],
		"variants": ["candled", "defaced"], "build": "build_hall_of_names"},
	{"id": "seal_chamber", "name": "Seal Chamber", "region": "crypt", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_crypt", "wall": "wall_crypt", "ceil": "ceil_stone", "fixture": "none",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-3.94, 0, 1.0), Vector3(3.94, 0, 1.0)],
		"variants": ["sealed", "broken"], "build": "build_seal_chamber"},
]


## A skull niche set into a wall: a stone block, collision and all. `front` into the room.
static func _niche(m: Node3D, room: Node3D, pos: Vector3, size: Vector3, front: Vector3) -> void:
	m._solid(room, size, pos)
	P.niche(room, pos, size, front)


## A low heap of loose bones on the floor. Looks only; you can kick through it.
static func _bones(room: Node3D, pos: Vector3, n: int) -> void:
	var b := D.mat("bone")
	for i in n:
		var a := i * 2.1
		D.box(room, Vector3(0.36, 0.05, 0.07), pos + Vector3(cos(a) * 0.25, 0.03 + (i % 2) * 0.03, sin(a) * 0.2), b, Vector3(0, a, 0))
	D.cyl(room, 0.09, 0.14, pos + Vector3(0.05, 0.07, -0.05), b, 6)


# ---------------------------------------------------------------- tunnels

static func build_catacomb_passage(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Skull niches on both long walls; the doors are only ever at the ends.
	for z: float in [-3.0, 0.0, 3.0]:
		_niche(m, room, Vector3(-1.32, 1.3, z), Vector3(0.36, 1.0, 1.3), Vector3(1, 0, 0))
		_niche(m, room, Vector3(1.32, 1.3, z + 1.4 if z < 2.0 else z), Vector3(0.36, 1.0, 1.3), Vector3(-1, 0, 0))
	if v == "candled":
		# Someone keeps these lit: a candle in front of every other niche.
		for z: float in [-3.0, 3.0]:
			P.candle(room, Vector3(-1.32, 1.8, z + 0.4), 0.22)
		P.candle(room, Vector3(1.32, 1.8, -1.6), 0.22, "wax_red")
		m._light(room, Vector3(-0.8, 2.0, -3.0), CANDLE, 0.9, 5.0, true)
		m._light(room, Vector3(-0.8, 2.0, 3.0), CANDLE, 0.8, 5.0, true)
		m._light(room, Vector3(0.8, 2.0, -1.6), CANDLE, 0.6, 4.0)
		m.tpl_mark(c, "niche", Vector3(-1.32, 1.83, 0.0))
		m.tpl_mark(c, "floor", Vector3(0.9, 0.06, 4.6))
	else:
		# Dark but for a cold seep of blue; skulls have rolled out onto the floor.
		m._light(room, Vector3(0, 3.1, 0.0), BLUE, 0.6, 8.0, true)
		_bones(room, Vector3(0.5, 0, -1.0), 5)
		_bones(room, Vector3(-0.6, 0, 2.2), 3)
		m.tpl_mark(c, "niche", Vector3(1.32, 1.83, -1.6))
		m.tpl_mark(c, "floor", Vector3(-0.9, 0.06, -4.6))
	m.tpl_stand(c, Vector3(0.0, 0, -1.5), PI)
	m.tpl_stand(c, Vector3(0.0, 0, 2.4), 0.0)


static func build_flooded_tunnel(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Black water to the ankles; something keeps it from draining.
	var block := Vector3(-1.2, 0.25, -2.0)
	m._solid(room, Vector3(0.8, 0.5, 0.8), block)
	D.box(room, Vector3(0.8, 0.5, 0.8), block, D.mat("stone_dark"), Vector3(0, 0.3, 0))
	if v == "rubble":
		var b2 := Vector3(-1.3, 0.3, 3.0)
		m._solid(room, Vector3(0.8, 0.6, 0.8), b2)
		D.box(room, Vector3(0.8, 0.6, 0.8), b2, D.mat("stone"), Vector3(0.1, -0.4, 0))
		D.box(room, Vector3(0.5, 0.2, 0.4), Vector3(0.6, 0.1, -0.6), D.mat("stone_dark"), Vector3(0, 0.8, 0.2))
		m._light(room, Vector3(0, 3.1, -1.0), BLUE, 0.8, 9.0)
		m.tpl_mark(c, "rubble", Vector3(-1.3, 0.63, 3.0))
	else:
		# A tonic crate floated down from somewhere and lodged against the stones.
		D.box(room, Vector3(0.6, 0.35, 0.6), Vector3(0.9, 0.12, -3.4), D.mat("crate_tonic", Vector2(0.6, 0.35)), Vector3(0.12, 0.5, 0))
		for i in 3:
			D.box(room, Vector3(1.0, 0.04, 0.16), Vector3(-0.6 + i * 0.4, 0.02, 2.0 + i * 0.6), D.mat("wood_old"), Vector3(0, 0.4 + i, 0))
		m._wall_candle(room, Vector3(-1.85, 1.7, 0.8), Vector3(1, 0, 0))
		m._light(room, Vector3(-1.2, 1.9, 0.8), CANDLE, 0.8, 5.0, true)
		m._light(room, Vector3(0, 3.1, -3.5), BLUE, 0.5, 6.0)
		m.tpl_mark(c, "crate", Vector3(0.6, 0.06, -2.6))
	m.tpl_mark(c, "block", Vector3(-1.2, 0.53, -2.0))
	m.tpl_stand(c, Vector3(0.6, 0, -1.0), PI)
	m.tpl_stand(c, Vector3(-0.4, 0, 2.0), 0.0)


static func build_ossuary_stair(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# A long worn stair down. The banisters are bones, stacked and mortared.
	for sx: int in [-1, 1]:
		var at := Vector3(sx * 1.78, 0.5, 0.0)
		m._solid(room, Vector3(0.44, 1.0, 6.0), at)
		D.box(room, Vector3(0.44, 1.0, 6.0), at, D.mat("bone", Vector2(0.44, 1.0)))
		D.box(room, Vector3(0.5, 0.08, 6.04), at + Vector3(0, 0.54, 0), D.mat("stone_dark"))
	# the worn edges of the steps
	for i in 7:
		D.box(room, Vector3(3.0, 0.03, 0.12), Vector3(0, 0.015, -3.0 + i * 1.0), D.mat("stone"))
	P.niche(room, Vector3(1.85, 2.2, 0.0), Vector3(0.3, 0.9, 1.4), Vector3(-1, 0, 0))
	if v == "candled":
		for z: float in [-2.0, 0.0, 2.0]:
			P.candle(room, Vector3(-1.78, 1.08, z), 0.25)
			P.candle(room, Vector3(1.78, 1.08, z + 1.0), 0.25)
		m._light(room, Vector3(0, 1.8, -1.0), CANDLE, 1.0, 6.0, true)
		m._light(room, Vector3(0, 1.8, 2.5), CANDLE, 0.8, 5.0, true)
		m.tpl_mark(c, "banister", Vector3(1.78, 1.11, -2.0))
	else:
		# Part of a banister has come down across the steps.
		_bones(room, Vector3(0.8, 0, 0.6), 6)
		_bones(room, Vector3(0.3, 0, -0.4), 4)
		m._light(room, Vector3(0, 3.1, 0.0), BLUE, 0.7, 9.0, true)
		m.tpl_mark(c, "banister", Vector3(-1.78, 1.11, 1.5))
	m.tpl_mark(c, "step", Vector3(-0.8, 0.06, 3.6))
	m.tpl_stand(c, Vector3(0.0, 0, -0.5), PI)


static func build_narrow_crawl(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Dug, not built. Pit props hold up a ceiling that wants to come down.
	for z: float in [-1.5, 1.5]:
		for sx: int in [-1, 1]:
			m._solid(room, Vector3(0.2, 3.6, 0.2), Vector3(sx * 1.32, 1.8, z))
			D.box(room, Vector3(0.2, 3.6, 0.2), Vector3(sx * 1.32, 1.8, z), D.mat("wood_old"))
		D.box(room, Vector3(2.84, 0.22, 0.24), Vector3(0, 3.3, z), D.mat("wood_old"))
	if v == "collapsed":
		# The west side has slumped in. You squeeze past it.
		var heap := Vector3(-0.85, 0.45, 0.0)
		m._solid(room, Vector3(1.1, 0.9, 1.6), heap)
		D.box(room, Vector3(1.1, 0.9, 1.6), heap, D.mat("stone_dark"), Vector3(0, 0.2, 0.15))
		D.box(room, Vector3(0.7, 0.4, 0.6), Vector3(-0.6, 1.0, 0.2), D.mat("stone"), Vector3(0.3, 0.6, 0))
		m._light(room, Vector3(0.6, 0.6, -3.4), CANDLE, 0.6, 4.0, true)
		P.candle(room, Vector3(0.6, 0.0, -3.4), 0.18)
		m._light(room, Vector3(0, 3.0, 2.8), BLUE, 0.4, 6.0)
		m.tpl_mark(c, "heap", Vector3(-0.85, 0.93, 0.0))
		m.tpl_stand(c, Vector3(0.65, 0, -2.6), PI)
	else:
		m._wall_candle(room, Vector3(1.38, 1.6, 0.0), Vector3(-1, 0, 0))
		m._light(room, Vector3(0.8, 1.8, 0.0), CANDLE, 0.8, 5.0, true)
		m.tpl_mark(c, "floor", Vector3(-0.9, 0.06, 3.4))
		m.tpl_stand(c, Vector3(0.0, 0, 0.0), PI)
	m.tpl_mark(c, "prop_foot", Vector3(0.9, 0.06, -1.15))


static func build_root_tunnel(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Something up in the grounds has its roots through the roof.
	var mass := Vector3(1.55, 0.4, -1.0)
	m._solid(room, Vector3(0.7, 0.8, 2.2), mass)
	PL.root_knot(room, mass, Vector3(0.7, 0.8, 2.2), 2)
	var root := D.mat("wood_old", Vector2.ONE, Color(0.9, 0.78, 0.66))
	var hang := [Vector3(-0.8, 0, -3.0), Vector3(0.5, 0, -2.2), Vector3(-0.3, 0, 0.4), Vector3(0.9, 0, 2.6), Vector3(-1.0, 0, 3.4)]
	for i in hang.size():
		var p: Vector3 = hang[i]
		var span := 0.9 + (i % 3) * 0.5
		# Thick where it comes through the roof, a thread at the tip
		D.cyl(room, 0.015, span, p + Vector3(0, 3.6 - span / 2, 0), root, 5, 0.06, Vector3(0.15 * (i % 2), i, 0.1))
		D.cyl(room, 0.008, span * 0.5, p + Vector3(0.12, 3.6 - span * 0.25, 0.05), root, 4, 0.03, Vector3(0.4, i, 0.3))
	for i in 3:
		D.cyl(room, 0.05, 2.6, Vector3(1.2 - i * 0.12, 0.7 + i * 0.6, -1.0), root, 5, 0.025, Vector3(PI / 2 + 0.2 * i, 0, 0.3))
	if v == "weeping":
		# The roots sweat green where they drink. The tonic's herb, gone wild.
		var green := D.flat(Color(0.35, 0.8, 0.4), 0.8)
		for p: Vector3 in [Vector3(0.5, 2.3, -2.2), Vector3(-0.3, 2.0, 0.4), Vector3(1.4, 0.82, -0.6)]:
			D.cyl(room, 0.045, 0.1, p, green, 6, 0.0, Vector3(PI, 0, 0))
			PL.spill(room, Vector3(p.x, 0, p.z), 0.18, int(p.x * 10.0), 0.6)
		PL.herb(room, Vector3(1.15, 0, 0.35), 0.32, 3, "bitter", false, 0.5)
		m._light(room, Vector3(0.4, 1.6, -1.0), Color(0.55, 1.0, 0.6), 0.7, 5.0, true)
		m._light(room, Vector3(0, 3.0, 3.0), BLUE, 0.4, 6.0)
		m.tpl_mark(c, "roots", Vector3(1.5, 0.83, -1.6))
	else:
		P.candle(room, Vector3(-1.6, 0.0, -2.6), 0.2)
		m._light(room, Vector3(-1.4, 0.7, -2.6), CANDLE, 0.7, 5.0, true)
		m._light(room, Vector3(0, 3.0, 2.0), BLUE, 0.5, 7.0)
		m.tpl_mark(c, "roots", Vector3(1.55, 0.83, -0.4))
	m.tpl_mark(c, "floor", Vector3(-1.4, 0.06, -4.2))
	m.tpl_stand(c, Vector3(0.0, 0, -0.8), PI)
	m.tpl_stand(c, Vector3(0.2, 0, 2.6), 0.0)


# ---------------------------------------------------------------- rooms

static func build_burial_niche_gallery(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Floor-to-head shelves of the dead on the two walls without doors, and a bier in the middle.
	for x: float in [-2.5, 0.0, 2.0]:
		_niche(m, room, Vector3(x, 1.1, -3.76), Vector3(1.4, 2.2, 0.4), Vector3(0, 0, 1))
	for z: float in [-1.5, 1.5]:
		_niche(m, room, Vector3(-3.76, 1.1, z), Vector3(0.4, 2.2, 1.4), Vector3(1, 0, 0))
	var bier := Vector3(0, 0.35, -0.5)
	m._solid(room, Vector3(1.0, 0.7, 2.0), bier)
	P.tomb(room, bier, Vector3(1.0, 0.7, 2.0))
	if v == "opened":
		# Someone has been through the niches: skulls on the floor, the bier's lid shoved off.
		_bones(room, Vector3(-2.5, 0, -3.0), 5)
		_bones(room, Vector3(-3.0, 0, 0.0), 4)
		D.box(room, Vector3(0.9, 0.08, 1.6), Vector3(1.1, 0.04, -0.2), D.mat("stone"), Vector3(0, 0.4, 0))
		m._light(room, Vector3(0, 3.1, 0), BLUE, 0.8, 10.0, true)
		m._light(room, Vector3(-2.4, 0.8, 2.8), CANDLE, 0.5, 4.0, true)
		P.candle(room, Vector3(-2.4, 0.0, 2.8), 0.16)
		m.tpl_mark(c, "floor", Vector3(2.6, 0.06, 2.6))
	else:
		for x: float in [-0.35, 0.35]:
			P.candle(room, Vector3(x, 0.7, -1.3), 0.3)
		m._light(room, Vector3(0, 1.6, -0.6), CANDLE, 1.1, 7.0, true)
		m._light(room, Vector3(2.6, 3.0, 2.6), BLUE, 0.4, 6.0)
		m.tpl_mark(c, "floor", Vector3(-2.5, 0.06, 3.2))
	m.tpl_mark(c, "bier", Vector3(0.2, 0.73, 0.0))
	m.tpl_stand(c, Vector3(2.0, 0, 1.5), PI / 2)
	m.tpl_stand(c, Vector3(-1.8, 0, 2.6), PI)


static func build_reliquary(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# The founders' things behind glass, and one thing on a plinth that matters more.
	var plinth := Vector3(0.8, 0.5, -1.4)
	m._solid(room, Vector3(0.6, 1.0, 0.6), plinth)
	D.box(room, Vector3(0.6, 1.0, 0.6), plinth, D.mat("marble"))
	D.box(room, Vector3(0.72, 0.08, 0.72), plinth + Vector3(0, 0.46, 0), D.mat("stone"))
	var cab := Vector3(2.65, 1.0, -0.5)
	m._solid(room, Vector3(0.5, 2.0, 2.0), cab)
	P.cabinet(room, cab, Vector3(0.5, 2.0, 2.0), Vector3(-1, 0, 0), "wood_dark")
	m._solid(room, Vector3(1.6, 1.8, 0.45), Vector3(-1.4, 0.9, -2.7))
	P.shelves(room, Vector3(-1.4, 0.9, -2.7), Vector3(1.6, 1.8, 0.45), Vector3(0, 0, 1), "books", "wood_old")
	P.sigil(room, Vector3(0.8, 2.6, -2.96), 0.5, Vector3(0, 0, 1))
	if v == "kept":
		D.box(room, Vector3(0.3, 0.2, 0.2), plinth + Vector3(0, 0.6, 0), D.mat("gold"))
		P.candelabra(room, Vector3(0.0, 0, -2.3))
		P.candle(room, plinth + Vector3(0.2, 0.5, 0.15), 0.18)
		m._light(room, Vector3(0.5, 2.0, -1.6), CANDLE, 1.1, 6.0, true)
		m._light(room, Vector3(-1.4, 3.0, 1.4), WARM, 0.4, 5.0)
		m.tpl_mark(c, "shelf", Vector3(-1.4, 1.83, -2.7))
	else:
		# The case is empty, the books are on the floor, and the candles are out.
		for i in 4:
			P.book_open(room, Vector3(-1.6 + i * 0.4, 0.02, -1.9 + (i % 2) * 0.4), i * 1.3)
		P.papers(room, Vector3(1.6, 0.02, 0.9), 0.6)
		m._light(room, Vector3(0, 3.1, 0), BLUE, 0.8, 8.0, true)
		m.tpl_mark(c, "floor", Vector3(-2.2, 0.06, 2.4))
	m.tpl_mark(c, "key", plinth + Vector3(-0.1, 0.53, 0.05))
	m.tpl_stand(c, Vector3(-0.6, 0, 0.8), PI)


static func build_embalming_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Where the founders were made ready. A stone slab with a gutter, jars along the wall.
	var slab := Vector3(0.8, 0.425, 0.6)
	m._solid(room, Vector3(2.0, 0.85, 0.9), slab)
	D.box(room, Vector3(2.0, 0.12, 0.9), slab + Vector3(0, 0.365, 0), D.mat("marble"))
	D.box(room, Vector3(1.6, 0.73, 0.6), slab - Vector3(0, 0.06, 0), D.mat("stone_dark"))
	m._floor_decal(room, Vector2(0.4, 0.4), Vector3(0.8, 0, 1.4), "drain")
	var shelf := Vector3(3.2, 0.9, 0.8)
	m._solid(room, Vector3(0.5, 1.8, 2.0), shelf)
	D.box(room, Vector3(0.5, 1.8, 2.0), shelf, D.mat("wood_old"))
	for i in 5:
		P.bottle(room, Vector3(3.2, 1.8, -0.05 + i * 0.4), v == "in_use")
	if v == "in_use":
		# Something long under a linen sheet. Fresh candles. Nobody has said who.
		D.box(room, Vector3(1.7, 0.22, 0.55), slab + Vector3(0, 0.54, 0), D.mat("linen"))
		D.box(room, Vector3(0.3, 0.18, 0.4), slab + Vector3(-0.7, 0.68, 0), D.mat("linen"))
		for x: float in [-0.9, 1.0]:
			P.candle(room, Vector3(x + 0.8, 0.0, -0.2), 0.4, "wax_red")
		m._light(room, Vector3(0.8, 1.4, -0.3), CANDLE, 1.0, 6.0, true)
		m._light(room, Vector3(-2.4, 3.0, 1.8), WARM, 0.3, 5.0)
		m.tpl_mark(c, "floor", Vector3(-2.6, 0.06, 2.4))
	else:
		P.papers(room, slab + Vector3(0.5, 0.43, 0.1), 0.3, "note")
		m._light(room, Vector3(0.6, 3.1, 0.4), BLUE, 0.9, 8.0)
		m.tpl_mark(c, "slab", slab + Vector3(-0.4, 0.455, 0.0))
	m.tpl_mark(c, "shelf", Vector3(3.2, 1.83, 1.5))
	m.tpl_stand(c, Vector3(-1.5, 0, -1.2), PI / 2)


static func build_old_chapel(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# The first chapel, before the one upstairs. Vespers was sung here when there were twelve of them.
	var altar := Vector3(0, 0.5, -4.0)
	m._solid(room, Vector3(2.0, 1.0, 0.9), altar)
	P.altar(room, altar, Vector3(2.0, 1.0, 0.9))
	P.sigil(room, Vector3(0, 2.6, -4.96), 0.8, Vector3(0, 0, 1))
	for sx: int in [-1, 1]:
		m._solid(room, Vector3(0.3, 1.3, 0.3), Vector3(sx * 1.4, 0.65, -4.0))
		P.candelabra(room, Vector3(sx * 1.4, 0, -4.0))
	var rows := [-1.0, 0.5, 2.0]
	for r in rows.size():
		var z: float = rows[r]
		for sx: int in [-1, 1]:
			if v == "desecrated" and r == 2 and sx == -1:
				continue
			var at := Vector3(sx * 1.6, 0, z)
			m._solid(room, Vector3(2.0, 1.15, 0.8), at + Vector3(0, 0.575, 0.15))
			P.pew(room, at, 2.0, "wood_dark", 1.0)
	if v == "desecrated":
		# A pew dragged to the wall and turned on its back; the altar candles knocked out.
		var lay := Vector3(-2.8, 0.3, 2.5)
		m._solid(room, Vector3(0.6, 0.6, 2.0), lay)
		D.box(room, Vector3(0.45, 0.06, 2.0), lay + Vector3(0.1, -0.2, 0), D.mat("wood_dark"))
		D.box(room, Vector3(0.06, 0.55, 2.0), lay + Vector3(-0.2, 0.0, 0), D.mat("wood_dark"))
		P.papers(room, Vector3(0.3, 0.02, -2.6), 1.1, "newspaper")
		m._light(room, Vector3(0, 3.1, -2.0), BLUE, 0.8, 10.0, true)
		m._light(room, Vector3(0, 3.1, 3.0), BLUE, 0.4, 6.0)
		m.tpl_mark(c, "floor", Vector3(2.8, 0.06, 4.2))
	else:
		m._light(room, Vector3(-1.4, 1.8, -3.6), CANDLE, 1.0, 7.0, true)
		m._light(room, Vector3(1.4, 1.8, -3.6), CANDLE, 1.0, 7.0, true)
		m._light(room, Vector3(0, 3.0, 2.5), WARM, 0.3, 6.0)
		m.tpl_mark(c, "floor", Vector3(-3.2, 0.06, -1.8))
	m.tpl_mark(c, "key", altar + Vector3(0.6, 0.53, 0.0))
	m.tpl_stand(c, Vector3(0.0, 0, 1.2), 0.0)
	m.tpl_stand(c, Vector3(2.8, 0, 3.6), PI / 2)


static func build_cistern(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# The water the compound drinks comes from here. Four columns stand in it.
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.2, 1.0]:
			m._solid(room, Vector3(0.5, 3.6, 0.5), Vector3(x, 1.8, z))
			P.column(room, Vector3(x, 1.8, z), Vector3(0.5, 3.6, 0.5), "stone_dark")
	var ledge := Vector3(0, 0.3, -2.7)
	m._solid(room, Vector3(3.0, 0.6, 0.6), ledge)
	D.box(room, Vector3(3.0, 0.6, 0.6), ledge, D.mat("stone"))
	if v == "dripping":
		P.candle(room, ledge + Vector3(-1.0, 0.3, 0), 0.25)
		for i in 4:
			D.cyl(room, 0.12 + i * 0.05, 0.005, Vector3(0.4 - i * 0.6, 0.02, 0.2 + i * 0.3), D.flat(Color(0.3, 0.4, 0.42), 0.2), 8)
		m._light(room, ledge + Vector3(-1.0, 0.9, 0.3), CANDLE, 0.8, 5.0, true)
		m._light(room, Vector3(0, 3.1, 0.8), BLUE, 0.6, 8.0, true)
		m.tpl_mark(c, "ledge", ledge + Vector3(0.9, 0.33, 0))
	else:
		m._light(room, Vector3(0, 3.1, -0.2), BLUE, 0.9, 9.0)
		m.tpl_mark(c, "ledge", ledge + Vector3(-0.6, 0.33, 0))
	m.tpl_mark(c, "water", Vector3(2.4, 0.06, 2.3))


static func build_bone_pit(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# A square stone rim around a dark drop, heaped with the ones who weren't founders.
	var rim := D.mat("stone_dark")
	var cz := 0.6
	for sx: int in [-1, 1]:
		m._solid(room, Vector3(0.3, 0.5, 2.8), Vector3(sx * 1.25, 0.25, cz))
		D.box(room, Vector3(0.3, 0.5, 2.8), Vector3(sx * 1.25, 0.25, cz), rim)
	for sz: int in [-1, 1]:
		m._solid(room, Vector3(2.2, 0.5, 0.3), Vector3(0, 0.25, cz + sz * 1.25))
		D.box(room, Vector3(2.2, 0.5, 0.3), Vector3(0, 0.25, cz + sz * 1.25), rim)
	D.box(room, Vector3(2.2, 0.02, 2.2), Vector3(0, 0.02, cz), D.flat(Color(0.02, 0.02, 0.02)))
	m._solid(room, Vector3(2.2, 0.4, 2.2), Vector3(0, 0.2, cz))
	if v == "heaped":
		D.box(room, Vector3(1.9, 0.42, 1.9), Vector3(0, 0.21, cz), D.mat("bone", Vector2(1.9, 0.42)))
		D.decal(room, Vector2(1.6, 0.6), Vector3(0, 0.43, cz), D.mat("skulls", Vector2(1.6, 0.6)), Vector3(-PI / 2, 0, 0))
		m._light(room, Vector3(0, 3.1, cz), BLUE, 0.8, 7.0)
		m.tpl_mark(c, "heap", Vector3(-0.3, 0.46, cz + 0.2))
	else:
		# Mostly cleared out. What was taken is scattered round the rim.
		D.box(room, Vector3(1.0, 0.25, 1.0), Vector3(0.3, 0.13, cz + 0.2), D.mat("bone", Vector2(1.0, 0.25)))
		_bones(room, Vector3(-2.0, 0, -1.4), 5)
		_bones(room, Vector3(2.1, 0, 2.0), 4)
		P.candle(room, Vector3(-2.4, 0.0, 2.4), 0.2, "wax_red")
		m._light(room, Vector3(-2.2, 0.8, 2.2), CANDLE, 0.8, 5.0, true)
		m._light(room, Vector3(0, 3.1, cz), BLUE, 0.4, 6.0)
		m.tpl_mark(c, "rim", Vector3(1.25, 0.53, cz + 0.8))
	m.tpl_mark(c, "corner", Vector3(2.4, 0.06, 2.4))


static func build_mausoleum(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Two founders lie here in state, either side of the aisle, under their plaques.
	for sx: int in [-1, 1]:
		var at := Vector3(sx * 2.0, 0.45, 0.0)
		m._solid(room, Vector3(1.2, 0.9, 2.2), at)
		if v == "broken" and sx == 1:
			# The lid of the east tomb is off and lying on the floor beside it.
			D.box(room, Vector3(1.14, 0.82, 2.14), at - Vector3(0, 0.04, 0), D.mat("stone_dark"))
			D.box(room, Vector3(1.0, 0.02, 2.0), at + Vector3(0, 0.41, 0), D.flat(Color(0.03, 0.03, 0.03)))
			D.box(room, Vector3(1.2, 0.1, 2.2), Vector3(3.0, 0.3, 0.2), D.mat("stone"), Vector3(0.2, 0.15, 0.5))
		else:
			P.tomb(room, at, Vector3(1.2, 0.9, 2.2))
		P.W.plate(room, Vector3(sx * 3.97, 1.8, 0.0), Vector3(-sx, 0, 0), ["ONE OF THE", "FIRST EIGHT"], 0.03)
	for sx: int in [-1, 1]:
		m._solid(room, Vector3(0.6, 3.6, 0.6), Vector3(sx * 3.3, 1.8, -3.3))
		P.column(room, Vector3(sx * 3.3, 1.8, -3.3), Vector3(0.6, 3.6, 0.6))
	if v == "broken":
		_bones(room, Vector3(2.6, 0, 1.6), 3)
		m._light(room, Vector3(0, 3.1, 0.0), BLUE, 0.9, 10.0, true)
		m.tpl_mark(c, "floor", Vector3(3.2, 0.06, 2.8))
	else:
		for sx: int in [-1, 1]:
			P.candle(room, Vector3(sx * 2.0, 0.9, -0.8), 0.3)
		m._light(room, Vector3(-2.0, 1.8, -0.8), CANDLE, 0.9, 6.0, true)
		m._light(room, Vector3(2.0, 1.8, -0.8), CANDLE, 0.9, 6.0, true)
		m._light(room, Vector3(0, 3.1, 2.8), BLUE, 0.3, 6.0)
		m.tpl_mark(c, "floor", Vector3(-3.2, 0.06, 2.8))
	m.tpl_mark(c, "key", Vector3(-2.0, 0.93, 0.5))
	m.tpl_stand(c, Vector3(0.0, 0, -1.0), PI)
	m.tpl_stand(c, Vector3(2.0, 0, 2.6), PI)


## The keeper's own room: a cot, a desk, a typewriter for the burial register. Warm and quiet.
static func build_crypt_keepers_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var west := v == "west_desk"
	var desk := Vector3(-1.6, 0, -0.6) if west else Vector3(-1.0, 0, -1.8)
	var front := Vector3(1, 0, 0) if west else Vector3(0, 0, 1)
	var size := Vector3(0.8, 0.8, 1.4) if west else Vector3(1.4, 0.8, 0.8)
	m._table(room, desk, size, "wood_old")
	m._chair(room, desk + front * 0.75, D.yaw_to(-front))
	P.typewriter(room, desk + Vector3(0, 0.8, 0), front)
	m._bed(room, Vector3(0.3, 0, -1.4) if west else Vector3(-1.8, 0, 0.3), "cot")
	P.clock(room, Vector3(1.4, 2.8, -2.47), Vector3(0, 0, 1))
	P.W.plate(room, Vector3(-2.47, 2.0, 1.4), Vector3(1, 0, 0), ["KEEPER"], 0.032)
	# The keeper's candles, a lot of them, on the desk and the floor.
	var side := Vector3(front.z, 0, front.x)
	for i in 3:
		P.candle(room, desk + Vector3(0, 0.8, 0) - front * 0.25 - side * (0.45 - i * 0.12), 0.12 + i * 0.05)
	P.candle(room, Vector3(1.9, 0.0, 1.9), 0.3, "wax_red")
	P.candle(room, Vector3(2.0, 0.0, 1.6), 0.2, "wax_red")
	m._light(room, desk + Vector3(0, 1.6, 0) + front * 0.4, WARM, 1.5, 6.0)
	m._light(room, Vector3(0.8, 3.2, 0.8), Color(1.0, 0.85, 0.65), 0.6, 5.0)
	m.tpl_mark(c, "desk", desk + Vector3(0, 0.83, 0) - front * 0.25 + side * 0.4)
	var at: Vector3 = (room.global_position as Vector3) + desk + front * 0.6
	m._add_interactable(
		func() -> Vector3: return at,
		1.3,
		func() -> String: return "Use typewriter",
		m._save_prompt)
	m.add_item_box(room, Vector3(1.6, 0, -2.2), Vector3(0, 0, 1))   # the item box, under the clock


static func build_well_shaft(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# An old well going further down than anyone has measured.
	var well := Vector3(0, 0.45, -0.6)
	m._solid(room, Vector3(1.4, 0.9, 1.4), well)
	D.cyl(room, 0.7, 0.9, well, D.mat("stone", Vector2(2, 1)), 8)
	D.cyl(room, 0.56, 0.02, well + Vector3(0, 0.46, 0), D.flat(Color(0.01, 0.01, 0.015)), 8)
	if v == "grated":
		# Someone has bolted an iron grate over it. From below, scratching.
		for i in 5:
			D.box(room, Vector3(0.05, 0.05, 1.3), well + Vector3(-0.5 + i * 0.25, 0.47, 0), D.mat("iron"))
		D.box(room, Vector3(1.3, 0.05, 0.05), well + Vector3(0, 0.5, 0), D.mat("iron"))
		m._light(room, Vector3(0, 0.6, -0.6), BLUE, 0.9, 5.0, true)
		m.tpl_mark(c, "floor", Vector3(1.5, 0.06, 0.9))   # off the rim: the water is for her
	else:
		D.box(room, Vector3(1.6, 0.1, 0.1), Vector3(0, 1.6, -0.6), D.mat("wood_old"))
		for sx: int in [-1, 1]:
			D.box(room, Vector3(0.1, 1.2, 0.1), Vector3(sx * 0.75, 1.05, -0.6), D.mat("wood_old"))
		D.box(room, Vector3(0.03, 0.9, 0.03), Vector3(0, 1.1, -0.6), D.mat("linen"))
		D.cyl(room, 0.12, 0.18, Vector3(0, 0.6, -0.6), D.mat("wood_dark"), 6)
		P.candle(room, Vector3(-1.5, 0.0, 1.2), 0.25)
		m._light(room, Vector3(-1.3, 0.8, 1.0), CANDLE, 0.8, 4.5, true)
		m._light(room, Vector3(0, 3.0, -0.6), BLUE, 0.4, 5.0)
		m.tpl_mark(c, "floor", Vector3(1.5, 0.06, 0.9))   # off the rim: the water is for her
	m.tpl_mark(c, "floor", Vector3(1.4, 0.06, -1.5))
	# The wellhead: the spring the founder drank from the night she died. A child's chair faces
	# the water, her shoes beside it, and cups set out on the rim for 63 years.
	var seat := Node3D.new()
	room.add_child(seat)
	var at := Vector3(-1.0, 0.0, 0.45)
	var to := (well - at) * Vector3(1, 0, 1)
	seat.position = at
	seat.rotation.y = atan2(-to.x, -to.z)
	seat.scale = Vector3.ONE * 0.62
	P.chair(seat, "wood_old")
	var shoe := D.flat(Color(0.16, 0.08, 0.05))
	for k in 2:
		D.box(room, Vector3(0.07, 0.05, 0.15), at + Vector3(0.32 + k * 0.09, 0.025, 0.1 + k * 0.02), shoe, Vector3(0, 0.2 - k * 0.15, 0))
	for k in 7:   # round the back of the rim, clear of the item spot at the front
		var a := -2.8 + k * 0.4
		P.mug(room, well + Vector3(cos(a) * 0.63, 0.45, sin(a) * 0.63))
	for k in 5:
		P.mug(room, Vector3(-1.5 + k * 0.17, 0.0, -1.45 - (k % 2) * 0.12))
	var mark := Marker3D.new()
	mark.name = "Wellhead"
	mark.position = well + Vector3(0, 0.47, 0)
	mark.set_meta("grated", v == "grated")
	mark.add_to_group("wellhead")
	room.add_child(mark)


static func build_candle_store(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Every candle in the crypt comes from these shelves. Wax, wick and the smell of both.
	var shelf := Vector3(1.6, 1.0, -0.6)
	m._solid(room, Vector3(0.6, 2.0, 2.4), shelf)
	var wood := D.mat("wood_old")
	D.box(room, Vector3(0.06, 2.0, 2.4), shelf + Vector3(0.27, 0, 0), wood)
	for y: float in [0.1, 0.75, 1.4, 1.97]:
		D.box(room, Vector3(0.6, 0.05, 2.4), Vector3(shelf.x, y, shelf.z), wood)
	var full := v == "stocked"
	for row in 3:
		var y: float = [0.13, 0.78, 1.43][row]
		for i in (6 if full else 2 + row):
			var col := "wax_white" if (i + row) % 3 else "wax_red"
			D.box(room, Vector3(0.36, 0.14, 0.3), Vector3(1.55, y + 0.07, -1.55 + i * 0.38), D.mat(col))
	var crate := Vector3(-0.2, 0.3, -2.1)
	m._solid(room, Vector3(0.6, 0.6, 0.6), crate)
	P.crate(room, crate, Vector3(0.6, 0.6, 0.6))
	if full:
		D.cyl(room, 0.22, 0.5, Vector3(-1.4, 0.25, -2.0), D.mat("iron"), 8)
		P.candle(room, crate + Vector3(0.1, 0.3, 0.1), 0.3)
		m._light(room, crate + Vector3(0.3, 1.0, 0.6), CANDLE, 1.0, 5.0, true)
		m.tpl_mark(c, "shelf", Vector3(1.6, 2.03, -0.2))
	else:
		# Picked over in a hurry: wax on the floor and the iron pot kicked over.
		for i in 6:
			D.cyl(room, 0.035, 0.3, Vector3(-0.8 + i * 0.25, 0.04, 0.2 + (i % 3) * 0.3), D.mat("wax_white"), 6, -1.0, Vector3(PI / 2, 0, i * 0.7))
		D.cyl(room, 0.22, 0.5, Vector3(-1.3, 0.22, -1.8), D.mat("iron"), 8, -1.0, Vector3(PI / 2, 0, 0.4))
		m._light(room, Vector3(0, 3.0, 0), BLUE, 0.6, 6.0, true)
		m.tpl_mark(c, "floor", Vector3(-1.4, 0.06, 1.8))
	m.tpl_mark(c, "crate", crate + Vector3(-0.1, 0.33, -0.1))
	m.tpl_mark(c, "shelf_low", Vector3(1.6, 0.06, 1.25))


static func build_confessional(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Stalls along the west wall with a grille between each pair. Members confessed at Compline.
	var stalls := Vector3(-1.6, 1.0, -1.0)
	m._solid(room, Vector3(0.8, 2.0, 3.2), stalls)
	P.stalls(room, stalls, Vector3(0.8, 2.0, 3.2), Vector3(1, 0, 0))
	D.box(room, Vector3(0.04, 0.6, 0.5), Vector3(-1.6, 1.4, -1.0), D.mat("iron"))
	P.W.plate(room, Vector3(-1.97, 2.72, -1.0), Vector3(1, 0, 0), ["CONFESS", "AT COMPLINE"], 0.026)   # over the stalls
	if v == "torn":
		D.box(room, Vector3(0.9, 0.05, 1.1), Vector3(-0.6, 0.03, -0.2), D.mat("velvet"), Vector3(0, 0.4, 0))
		P.papers(room, Vector3(0.6, 0.02, 1.8), 0.4, "note")
		m._light(room, Vector3(0, 3.1, 0.0), BLUE, 0.7, 8.0, true)
		m.tpl_mark(c, "floor", Vector3(-1.5, 0.06, 1.9))
	else:
		D.box(room, Vector3(0.04, 1.8, 1.4), Vector3(-1.16, 1.1, -1.8), D.mat("velvet"))
		m._wall_candle(room, Vector3(1.9, 1.6, -0.2), Vector3(-1, 0, 0))
		m._light(room, Vector3(1.3, 1.8, -0.2), CANDLE, 0.9, 6.0, true)
		m.tpl_mark(c, "floor", Vector3(1.2, 0.06, -2.8))
	m.tpl_mark(c, "stall", Vector3(-1.6, 2.03, -0.2))
	m.tpl_stand(c, Vector3(0.4, 0, 0.6), PI / 2)


static func build_novices_cells(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Three cells off a passage, one cot each. Novices sleep down here until they're Kept.
	for x: float in [-1.5, 1.5]:
		m._solid(room, Vector3(0.2, 3.6, 2.2), Vector3(x, 1.8, -1.9))
		D.box(room, Vector3(0.2, 3.6, 2.2), Vector3(x, 1.8, -1.9), D.mat("stone_dark"))
	var abandoned := v == "abandoned"
	for x: float in [-3.0, 0.0, 3.0]:
		if abandoned and x == 0.0:
			# The middle cot is gone; its mattress is out in the passage.
			D.box(room, Vector3(0.88, 0.15, 1.9), Vector3(0.6, 0.08, 1.4), D.mat("ticking"), Vector3(0, 1.2, 0))
			continue
		m._bed(room, Vector3(x, 0, -2.0), "cot")
		# The west cell is out of the cameras' sight past its partition, so its number is on the side wall
		var west := x < -1.0
		P.W.plate(room, Vector3(-3.97, 1.7, -1.4) if west else Vector3(x, 1.9, -2.97), Vector3(1, 0, 0) if west else Vector3(0, 0, 1), [{-3.0: "16", 0.0: "22", 3.0: "31"}[x]], 0.045, "card")
	if abandoned:
		m._chair(room, Vector3(-0.6, 0, 1.8), 0.8, "wood", true)
		m._light(room, Vector3(0, 3.1, 0.5), BLUE, 0.8, 10.0, true)
		m.tpl_mark(c, "cell", Vector3(0.0, 0.06, -2.4))
	else:
		for x: float in [-3.0, 3.0]:
			P.candle(room, Vector3(x + 0.6, 0.0, -2.8), 0.2)
		P.candle(room, Vector3(0.6, 0.0, -2.8), 0.2)
		m._light(room, Vector3(-3.0, 1.4, -1.2), CANDLE, 0.8, 5.0, true)
		m._light(room, Vector3(3.0, 1.4, -1.2), CANDLE, 0.7, 5.0, true)
		m._light(room, Vector3(0, 3.0, 1.5), BLUE, 0.3, 6.0)
		m.tpl_mark(c, "cot", Vector3(0.0, 0.63, -2.3))
	m.tpl_mark(c, "bed", Vector3(-3.0, 0.63, -1.6))
	m.tpl_stand(c, Vector3(-2.5, 0, 1.5), PI / 2)
	m.tpl_stand(c, Vector3(2.2, 0, 1.0), -PI / 2)


## The Crypt's healing room: pale fungus grows on banks of earth. The Kept come here to eat it.
static func build_mushroom_grotto(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var banks := [[Vector3(2.2, 0.25, -2.2), Vector3(1.4, 0.5, 1.4)], [Vector3(2.4, 0.2, 1.0), Vector3(1.0, 0.4, 1.2)],
		[Vector3(-1.8, 0.2, -2.4), Vector3(1.2, 0.4, 1.0)]]
	var glow := 0.9 if v == "glowing" else 0.15
	var cap := D.flat(FUNGUS, glow)
	for b: Array in banks:
		var p: Vector3 = b[0]
		var s: Vector3 = b[1]
		m._solid(room, s, p)
		D.box(room, s, p, D.flat(Color(0.2, 0.15, 0.1)))
		var n := 5 if v == "glowing" else 2
		for i in n:
			var o := Vector3(-s.x * 0.35 + i * s.x * 0.7 / maxf(n - 1, 1), 0, (i % 2 - 0.5) * s.z * 0.5)
			var h := 0.08 + (i % 3) * 0.06
			D.box(room, Vector3(0.05, h, 0.05), p + o + Vector3(0, s.y / 2 + h / 2, 0), D.flat(Color(0.8, 0.78, 0.68)))
			D.box(room, Vector3(0.16, 0.05, 0.16), p + o + Vector3(0, s.y / 2 + h, 0), cap)
	if v == "glowing":
		for p: Vector3 in [Vector3(0.6, 0, 1.6), Vector3(-0.8, 0, 2.6), Vector3(-2.8, 0, -0.9)]:
			D.box(room, Vector3(0.12, 0.06, 0.12), p + Vector3(0, 0.03, 0), cap)
		m._light(room, Vector3(2.2, 0.9, -2.2), PALE, 0.9, 6.0)
		m._light(room, Vector3(-1.8, 0.8, -2.4), PALE, 0.6, 5.0)
		m._light(room, Vector3(0, 3.0, 1.0), BLUE, 0.3, 6.0)
	else:
		# Mostly eaten back. Someone left a candle to see by.
		P.candle(room, Vector3(0.4, 0.0, -0.4), 0.25)
		m._light(room, Vector3(0.4, 0.8, -0.4), CANDLE, 0.9, 6.0, true)
		m._light(room, Vector3(2.2, 0.8, -2.2), PALE, 0.4, 4.0)
	m.tpl_mark(c, "garden_bank", Vector3(2.2, 0.53, -2.0))
	m.tpl_mark(c, "garden_floor", Vector3(0.8, 0.06, -1.2))
	m.tpl_mark(c, "garden_low", Vector3(-1.8, 0.43, -2.4))


static func build_hall_of_names(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Both long walls carry brass plates, one for each of the Kept: the first eight, the two the
	# roll adds from the Courier's own story, and room left for more (lore.gd, kept_roll).
	var defaced := v == "defaced"
	var names := ["J. PIKE", "A. ROWE", "E. MARSH", "R. CALLOW", "A. THORNE", "M. VANE", "C. DUNN", "H. GREY", "W. PENN", "T. GARROW", "J. HADLEY", ""]
	for sx: int in [-1, 1]:
		for row in 2:
			for i in 3:
				var k := i + row * 3 + (0 if sx < 0 else 6)
				var at := Vector3(sx * 2.97, 2.55 - row * 0.62, (i - 1) * 2.4 * -sx)
				if (defaced and k % 4 == 1) or names[k] == "":
					D.box(room, Vector3(0.04, 0.5, 2.2), at, D.flat(Color(0.05, 0.05, 0.05) if defaced and names[k] != "" else Color(0.48, 0.36, 0.15)))
				else:
					P.W.plate(room, at, Vector3(-sx, 0, 0), [names[k]], 0.042, "brass", Vector2(2.2, 0.5), Vector2i(2, 3))
	var book := Vector3(0, 0, 0)
	m._lectern(room, book, Vector3(0.6, 1.1, 0.5), Vector3(0, 0, 1))
	if defaced:
		P.papers(room, Vector3(-1.2, 0.02, 1.4), 0.5, "paper")
		P.papers(room, Vector3(1.4, 0.02, -2.0), 2.0, "paper")
		m._light(room, Vector3(0, 3.1, -2.0), BLUE, 0.8, 9.0, true)
		m._light(room, Vector3(0, 3.1, 3.5), BLUE, 0.5, 6.0)
		m.tpl_mark(c, "floor", Vector3(-2.4, 0.06, -4.8))
	else:
		for z: float in [-3.5, 0.0, 3.5]:
			P.candle(room, Vector3(-2.7, 0.0, z), 0.3)
			P.candle(room, Vector3(2.7, 0.0, z + 0.9), 0.3)
		m._light(room, Vector3(-2.0, 1.2, -1.8), CANDLE, 0.9, 6.0, true)
		m._light(room, Vector3(2.0, 1.2, 2.2), CANDLE, 0.9, 6.0, true)
		m.tpl_mark(c, "floor", Vector3(2.4, 0.06, 4.8))
	m.tpl_mark(c, "lectern", Vector3(0.1, 1.13, 0.0))
	m.tpl_stand(c, Vector3(-1.5, 0, -2.5), PI)
	m.tpl_stand(c, Vector3(1.5, 0, 3.0), 0.0)


static func build_seal_chamber(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# A round stone door in the north wall, the sigil cut into it. Whatever is behind it is sealed in.
	var stone := D.mat("stone_dark")
	D.decal(room, Vector2(2.6, 2.6), Vector3(0, 0.014, 0.2), D.cutout("sigil"), Vector3(-PI / 2, 0, 0))
	var ped := Vector3(0, 0.5, -2.2)
	m._solid(room, Vector3(0.6, 1.0, 0.6), ped)
	D.box(room, Vector3(0.6, 1.0, 0.6), ped, D.mat("stone"))
	if v == "broken":
		# The seal has been rolled aside. The dark behind it breathes green.
		m._solid(room, Vector3(2.6, 2.6, 0.4), Vector3(2.0, 1.3, -3.6))
		D.cyl(room, 1.3, 0.4, Vector3(2.0, 1.3, -3.6), stone, 10, -1.0, Vector3(PI / 2, 0, 0))
		P.sigil(room, Vector3(2.0, 1.3, -3.38), 0.9, Vector3(0, 0, 1))
		D.cyl(room, 1.2, 0.02, Vector3(0, 1.3, -3.95), D.flat(Color(0.01, 0.02, 0.01)), 10, -1.0, Vector3(PI / 2, 0, 0))
		_bones(room, Vector3(-1.4, 0, -2.8), 3)
		m._light(room, Vector3(0, 1.3, -3.4), Color(0.5, 1.0, 0.55), 0.8, 6.0, true)
		m._light(room, Vector3(0, 3.1, 2.0), BLUE, 0.5, 7.0)
		m.tpl_mark(c, "floor", Vector3(-3.2, 0.06, -3.2))
		# v0.9.36 (Jaime: "I can't go into that hole/vault"): the opening goes somewhere
		m.tpl_annex(c, room, Vector3(0, 0, -3.94), "wardens_cell")
	else:
		m._solid(room, Vector3(2.6, 2.6, 0.4), Vector3(0, 1.3, -3.76))
		D.cyl(room, 1.3, 0.4, Vector3(0, 1.3, -3.76), stone, 10, -1.0, Vector3(PI / 2, 0, 0))
		P.sigil(room, Vector3(0, 1.3, -3.54), 0.9, Vector3(0, 0, 1))
		# candles in a ring around the floor sigil
		for i in 6:
			var a := i * TAU / 6
			P.candle(room, Vector3(cos(a) * 1.5, 0.0, 0.2 + sin(a) * 1.5), 0.25, "wax_red")
		m._light(room, Vector3(0, 1.0, 0.2), CANDLE, 1.0, 7.0, true)
		m._light(room, Vector3(0, 3.1, -2.6), BLUE, 0.4, 6.0)
		m.tpl_mark(c, "floor", Vector3(3.2, 0.06, -3.2))
	m.tpl_mark(c, "key", ped + Vector3(0.0, 0.53, 0.05))
	m.tpl_stand(c, Vector3(-1.8, 0, -0.5), PI)
	m.tpl_stand(c, Vector3(1.8, 0, 1.6), 0.0)


## Behind the Seal Chamber's rolled-back stone: where the warden is kept when he isn't out on the
## floors. A stone cot, his habit folded on it, a rail of hooks with every key gone from it, the
## days scratched into the wall, and the spring running green along the floor. Nothing waits
## here. His note is on the cot (lore.gd "warden_cell"); a box of rounds he took off a guest is
## on the ledge. 4 x 5, the opening in the south wall.
static func build_wardens_cell(m: Node3D, room: Node3D, _v: String, _c: Dictionary) -> void:
	var stone := D.mat("stone")
	var dark := D.mat("stone_dark")
	# The opening he comes and goes by, as the Seal Chamber shows it from its side
	D.cyl(room, 1.2, 0.02, Vector3(0, 1.3, 2.49), D.flat(Color(0.01, 0.02, 0.01)), 10, -1.0, Vector3(PI / 2, 0, 0))
	D.box(room, Vector3(2.6, 0.12, 0.5), Vector3(0, 0.06, 2.2), dark)
	# A stone cot along the west wall, his habit folded at its head
	m._solid(room, Vector3(0.9, 0.45, 2.0), Vector3(-1.5, 0.225, -0.9))
	D.box(room, Vector3(0.9, 0.45, 2.0), Vector3(-1.5, 0.225, -0.9), stone)
	D.box(room, Vector3(0.55, 0.1, 0.42), Vector3(-1.5, 0.5, -1.6), D.flat(Color(0.36, 0.22, 0.14)))
	D.box(room, Vector3(0.5, 0.06, 0.36), Vector3(-1.5, 0.58, -1.6), D.flat(Color(0.30, 0.18, 0.11)))
	# The key rail on the north wall: thirty hooks, every one of them empty
	var iron := D.mat("iron")
	D.box(room, Vector3(2.6, 0.14, 0.08), Vector3(0.3, 1.95, -2.45), D.mat("wood_dark"))
	for i in 15:
		var x := -0.85 + i * 0.165
		for row in 2:
			D.box(room, Vector3(0.025, 0.1, 0.07), Vector3(x + row * 0.08, 1.86 - row * 0.3, -2.42), iron)
	D.box(room, Vector3(2.6, 0.1, 0.06), Vector3(0.3, 1.6, -2.46), D.mat("wood_dark"))
	# The days, scratched into the east wall in fives, more of them than there's wall for
	var scratch := D.flat(Color(0.82, 0.8, 0.72))
	for g in 18:
		var y := 0.7 + (g % 6) * 0.28
		var z := -2.0 + int(g / 6) * 0.55
		for k in 4:
			D.box(room, Vector3(0.01, 0.2, 0.015), Vector3(1.985, y, z + k * 0.06), scratch)
		D.box(room, Vector3(0.01, 0.02, 0.26), Vector3(1.985, y, z + 0.09), scratch, Vector3(0.6, 0, 0))
	# The spring, in a channel cut along the east side of the floor
	D.box(room, Vector3(0.34, 0.03, 4.6), Vector3(1.55, 0.012, -0.1), D.flat(Color(0.32, 0.82, 0.42), 1.2))
	D.box(room, Vector3(0.06, 0.06, 4.6), Vector3(1.35, 0.03, -0.1), dark)
	m._light(room, Vector3(1.4, 0.5, -0.6), Color(0.5, 1.0, 0.55), 0.7, 4.0, true)
	# A stone ledge in the north-east corner: a box of rounds he took off a guest
	m._solid(room, Vector3(0.7, 0.9, 0.4), Vector3(1.55, 0.45, -2.25))
	D.box(room, Vector3(0.7, 0.9, 0.4), Vector3(1.55, 0.45, -2.25), stone)
	m._annex_pickups.append(["rounds_box#wardens_cell", (room.global_position as Vector3) + Vector3(1.55, 0.93, -2.2)])
	# Candle stubs at the foot of the cot, burnt almost to nothing
	P.candle(room, Vector3(-1.5, 0.45, 0.0), 0.06, "wax_red")
	P.candle(room, Vector3(-0.9, 0.0, 0.3), 0.08, "wax_red")
	_bones(room, Vector3(0.4, 0, 0.8), 2)
	m._light(room, Vector3(-1.2, 1.4, -0.2), CANDLE, 0.6, 5.0, true)
	m._light(room, Vector3(0.0, 3.1, 1.0), BLUE, 0.3, 5.0)

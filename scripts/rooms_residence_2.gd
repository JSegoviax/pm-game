extends RefCounted
## More random rooms of the Residence: the upper floor, the attic, the service rooms and the cellar.
## The format is described in regions.gd. Keep furniture at least 1.6 m clear of every socket,
## used or not, so whichever doors tonight's plan opens can be walked through.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/dressing.gd")
const PL := preload("res://scripts/plants.gd")

const WARM := Color(1.0, 0.78, 0.5)
const DIM := Color(0.85, 0.7, 0.5)
const FIRE := Color(1.0, 0.55, 0.25)
const TONIC := Color(0.6, 1.0, 0.5)
const COOL := Color(0.85, 0.9, 1.0)

const TEMPLATES := [
	# ---------------------------------------------------------------- corridors
	{"id": "upstairs_landing", "name": "Upstairs Landing", "region": "residence", "tags": ["corridor", "combat"],
		"size": Vector2(4, 10), "floor": "floor_hall", "wall": "wall_hall", "fixture": "pendant",
		"sockets": [Vector3(0, 0, -4.94), Vector3(0, 0, 4.94), Vector3(1.94, 0, 0.0)],
		"variants": ["lit", "dark"], "build": "build_upstairs_landing"},
	{"id": "back_stairs", "name": "Back Stairs", "region": "residence", "tags": ["corridor", "combat"],
		"size": Vector2(4, 10), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_plaster_dark", "fixture": "pendant",
		"sockets": [Vector3(1.1, 0, -4.94), Vector3(1.1, 0, 4.94), Vector3(1.94, 0, 0.0)],
		"variants": ["swept", "cluttered"], "build": "build_back_stairs"},
	{"id": "attic_stairs", "name": "Attic Stairs", "region": "residence", "tags": ["corridor", "combat"],
		"size": Vector2(3, 8), "floor": "floor_hall", "wall": "wall_stairs", "ceil": "ceil_beams", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-1.44, 0, 1.0)],
		"variants": ["hatch_shut", "hatch_open"], "build": "build_attic_stairs"},
	# ---------------------------------------------------------------- bedrooms
	{"id": "guest_bedroom", "name": "Guest Bedroom", "region": "residence", "tags": ["combat"],
		"size": Vector2(6, 6), "floor": "floor_dorm", "wall": "wall_dorm", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.94), Vector3(2.94, 0, 0.5)],
		"variants": ["made", "slept_in"], "build": "build_guest_bedroom"},
	{"id": "master_bedroom", "name": "Master Bedroom", "region": "residence", "tags": ["combat"],
		"size": Vector2(8, 7), "floor": "floor_lounge", "wall": "wall_lounge", "fixture": "pendant",
		"sockets": [Vector3(-2.0, 0, 3.44), Vector3(-3.94, 0, 0.0), Vector3(3.94, 0, 1.5)],
		"variants": ["kept", "ransacked"], "build": "build_master_bedroom"},
	{"id": "nursery", "name": "Nursery", "region": "residence", "tags": ["combat"],
		"size": Vector2(5, 5), "floor": "floor_dorm", "wall": "wall_welcome", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.44), Vector3(2.44, 0, -0.5)],
		"variants": ["nightlight", "dark"], "build": "build_nursery"},
	{"id": "servants_quarters", "name": "Servants' Quarters", "region": "residence", "tags": ["combat"],
		"size": Vector2(7, 5), "floor": "floor_dorm", "wall": "wall_dorm", "ceil": "ceil_plaster_dark", "fixture": "pendant",
		"sockets": [Vector3(-3.44, 0, 0.0), Vector3(1.5, 0, 2.44)],
		"variants": ["cots", "bunks"], "build": "build_servants_quarters"},
	# ---------------------------------------------------------------- the gentlemen's rooms
	{"id": "library", "name": "Library", "region": "residence", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_records", "wall": "wall_records", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-3.94, 0, 1.5), Vector3(3.94, 0, 1.5)],
		"variants": ["lamplit", "toppled"], "build": "build_library"},
	{"id": "billiard_room", "name": "Billiard Room", "region": "residence", "tags": ["combat"],
		"size": Vector2(8, 6), "floor": "floor_lounge", "wall": "wall_lounge", "fixture": "pendant",
		"sockets": [Vector3(-3.94, 0, 0.0), Vector3(2.0, 0, 2.94)],
		"variants": ["racked", "mid_game"], "build": "build_billiard_room"},
	{"id": "music_room", "name": "Music Room", "region": "residence", "tags": ["combat"],
		"size": Vector2(7, 7), "floor": "floor_foyer", "wall": "wall_foyer", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 3.44), Vector3(-3.44, 0, -1.0)],
		"variants": ["recital", "abandoned"], "build": "build_music_room"},
	{"id": "smoking_room", "name": "Smoking Room", "region": "residence", "tags": ["combat"],
		"size": Vector2(6, 6), "floor": "floor_lounge", "wall": "wall_records", "fixture": "pendant",
		"sockets": [Vector3(-2.94, 0, 0.5), Vector3(0.5, 0, -2.94)],
		"variants": ["fire_lit", "cold_ash"], "build": "build_smoking_room"},
	{"id": "trophy_room", "name": "Trophy Room", "region": "residence", "tags": ["combat"],
		"size": Vector2(8, 6), "floor": "floor_foyer", "wall": "wall_hall", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.94), Vector3(3.94, 0, 0.0)],
		"variants": ["lit_case", "smashed"], "build": "build_trophy_room"},
	# ---------------------------------------------------------------- service rooms
	{"id": "laundry", "name": "Laundry", "region": "residence", "tags": ["storage"],
		"size": Vector2(5, 4), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_plaster_dark", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 1.94), Vector3(-2.44, 0, 0.0)],
		"variants": ["hung", "flooded"], "build": "build_laundry"},
	{"id": "bathroom", "name": "Bathroom", "region": "residence", "tags": ["dead_end"],
		"size": Vector2(4, 4), "floor": "floor_stone", "wall": "wall_welcome", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 1.94)],
		"variants": ["dry", "drawn"], "build": "build_bathroom"},
	{"id": "dressing_room", "name": "Dressing Room", "region": "residence", "tags": ["storage", "dead_end"],
		"size": Vector2(4, 5), "floor": "floor_lounge", "wall": "wall_lounge", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.44)],
		"variants": ["hung", "emptied"], "build": "build_dressing_room"},
	{"id": "sewing_room", "name": "Sewing Room", "region": "residence", "tags": ["storage"],
		"size": Vector2(5, 5), "floor": "floor_records", "wall": "wall_welcome", "fixture": "pendant",
		"sockets": [Vector3(2.44, 0, 0.5), Vector3(-0.8, 0, 2.44)],
		"variants": ["stitched", "unpicked"], "build": "build_sewing_room"},
	# ---------------------------------------------------------------- the attic
	{"id": "attic", "name": "Attic", "region": "residence", "tags": ["combat"],
		"size": Vector2(10, 8), "floor": "floor_hall", "wall": "wall_stairs", "ceil": "ceil_beams", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-4.94, 0, 1.0), Vector3(4.94, 0, -1.0)],
		"variants": ["sheeted", "disturbed"], "build": "build_attic"},
	{"id": "attic_storage", "name": "Attic Storage", "region": "residence", "tags": ["storage", "dead_end"],
		"size": Vector2(5, 4), "floor": "floor_hall", "wall": "wall_stairs", "ceil": "ceil_beams", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 1.94)],
		"variants": ["stacked", "rifled"], "build": "build_attic_storage"},
	# ---------------------------------------------------------------- below stairs
	{"id": "boiler_room", "name": "Boiler Room", "region": "residence", "tags": ["combat"],
		"size": Vector2(7, 7), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_plaster_dark", "fixture": "pendant",
		"sockets": [Vector3(-3.44, 0, 0.5), Vector3(1.0, 0, 3.44)],
		"variants": ["stoked", "cold"], "build": "build_boiler_room"},
	{"id": "wine_cellar", "name": "Wine Cellar", "region": "residence", "tags": ["storage"],
		"size": Vector2(6, 8), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_plaster_dark", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 3.94), Vector3(0, 0, -3.94)],
		"variants": ["racked", "broken"], "build": "build_wine_cellar"},
	# ---------------------------------------------------------------- connector and safe room
	{"id": "telephone_room", "name": "Telephone Room", "region": "residence", "tags": [],
		"size": Vector2(3, 4), "floor": "floor_foyer", "wall": "wall_foyer", "fixture": "pendant",
		"sockets": [Vector3(0, 0, -1.94), Vector3(0, 0, 1.94)],
		"variants": ["receiver_on", "receiver_off"], "build": "build_telephone_room"},
	{"id": "benefactors_parlor", "name": "Benefactors' Parlor", "region": "residence", "tags": ["safe"],
		"size": Vector2(6, 6), "floor": "floor_lounge", "wall": "wall_lounge", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.94), Vector3(-2.94, 0, 0.5)],
		"variants": ["east_desk", "north_desk"], "build": "build_benefactors_parlor"},
]


# ================================================================ corridors

## The landing at the top of the main stairs. A runner, the founder watching from the wall.
static func build_upstairs_landing(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._floor_decal(room, Vector2(1.2, 8.6), Vector3(0, 0, 0), "runner")
	P.picture(room, Vector3(-1.97, 2.1, -3.0), Vector2(0.8, 1.0), "portrait", Vector3(1, 0, 0))
	P.picture(room, Vector3(1.97, 2.1, 3.2), Vector2(1.0, 0.7), "painting_c", Vector3(-1, 0, 0))
	P.clock(room, Vector3(-1.97, 2.7, 1.5), Vector3(1, 0, 0))
	var t := Vector3(-1.6, 0, 0.0) if v == "lit" else Vector3(-1.6, 0, 2.5)
	m._table(room, t, Vector3(0.5, 0.8, 1.2), "wood_dark")
	if v == "lit":
		P.candle(room, t + Vector3(0, 0.8, -0.35), 0.3)
		P.bottle(room, t + Vector3(0, 0.8, 0.35), true)
		P.sconce(room, Vector3(-1.95, 2.5, -1.4), Vector3(1, 0, 0))
		m._light(room, Vector3(0, 3.3, -2.5), WARM, 1.0, 7.0)
		m._light(room, Vector3(0, 3.3, 2.5), WARM, 0.9, 7.0)
	else:
		# The console table dragged down the hall; its papers left where they fell.
		for i in 3:
			P.papers(room, Vector3(-0.8 + i * 0.4, 0.02, -0.6 - i * 0.5), i * 1.1)
		D.box(room, Vector3(0.9, 0.03, 0.6), Vector3(0.6, 0.015, -3.4), D.mat("linen"), Vector3(0, 0.4, 0))
		m._light(room, Vector3(0, 3.3, 0.0), DIM, 0.7, 7.0, true)
	m.tpl_mark(c, "table", t + Vector3(0, 0.83, 0.0))
	m.tpl_mark(c, "floor", Vector3(1.4, 0.06, -3.8))
	m.tpl_stand(c, Vector3(0.4, 0, -1.8), PI)
	m.tpl_stand(c, Vector3(0.2, 0, 2.0), 0.0)


## The servants' stair, climbing the west wall to the floor above. Bare stone, a rail.
static func build_back_stairs(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var w := D.mat("wood_old")
	var tread := D.mat("wood_dark")
	for i in 8:
		var h := 0.22 * (i + 1)
		var z := 3.6 - i * 0.9
		m._solid(room, Vector3(1.2, h, 0.9), Vector3(-1.3, h / 2, z))
		D.box(room, Vector3(1.2, h, 0.9), Vector3(-1.3, h / 2, z), D.mat("stone"))
		D.box(room, Vector3(1.22, 0.04, 0.92), Vector3(-1.3, h + 0.02, z), tread)
		D.box(room, Vector3(0.05, 0.9, 0.05), Vector3(-0.72, h + 0.45, z), w)
		D.box(room, Vector3(0.06, 0.05, 0.95), Vector3(-0.72, h + 0.92, z), w, Vector3(0.24, 0, 0))
	# the top landing, up against the north wall
	m._solid(room, Vector3(1.2, 1.98, 1.6), Vector3(-1.3, 0.99, -4.15))
	D.box(room, Vector3(1.2, 1.98, 1.6), Vector3(-1.3, 0.99, -4.15), D.mat("stone"))
	D.box(room, Vector3(1.22, 0.04, 1.62), Vector3(-1.3, 2.0, -4.15), tread)
	P.sign(room, Vector3(1.97, 1.8, -2.4), "sign_staff", 0.3, Vector3(-1, 0, 0))
	if v == "cluttered":
		# Crates set down on the steps by someone who meant to come back for them.
		m._solid(room, Vector3(0.6, 0.5, 0.6), Vector3(-1.4, 0.44 + 0.25, 2.7))
		P.crate(room, Vector3(-1.4, 0.44 + 0.25, 2.7), Vector3(0.6, 0.5, 0.6), "crate_tonic")
		m._solid(room, Vector3(0.5, 0.4, 0.5), Vector3(-1.4, 1.1 + 0.2, 0.0))
		P.crate(room, Vector3(-1.4, 1.1 + 0.2, 0.0), Vector3(0.5, 0.4, 0.5), "crate")
		for i in 2:
			P.papers(room, Vector3(0.9 - i * 0.5, 0.02, 1.2 + i * 0.8), i * 1.3, "newspaper")
		m._light(room, Vector3(0.6, 3.3, 0.5), DIM, 0.8, 8.0, true)
		m.tpl_mark(c, "step", Vector3(-1.1, 0.69, 1.8))
	else:
		m._light(room, Vector3(0.6, 3.3, -2.5), DIM, 0.9, 7.0)
		m._light(room, Vector3(0.6, 3.3, 2.8), DIM, 0.8, 7.0)
		m.tpl_mark(c, "step", Vector3(-1.3, 1.57, -1.8))
	m.tpl_mark(c, "floor", Vector3(1.5, 0.06, -2.5))
	m.tpl_stand(c, Vector3(0.6, 0, -1.5), PI)
	m.tpl_stand(c, Vector3(0.8, 0, 2.2), 0.0)


## A steep stair up to a hatch in the ceiling. The attic is above.
static func build_attic_stairs(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var tread := D.mat("wood_old")
	for i in 6:
		var h := 0.36 * (i + 1)
		var z := -1.0 - i * 0.5
		m._solid(room, Vector3(2.8, h, 0.5), Vector3(0, h / 2, z))
		D.box(room, Vector3(2.8, h, 0.5), Vector3(0, h / 2, z), D.mat("wood_dark"))
		D.box(room, Vector3(2.82, 0.04, 0.52), Vector3(0, h + 0.02, z), tread)
		D.box(room, Vector3(0.05, 0.9, 0.05), Vector3(1.32, h + 0.45, z), tread)
	# the hatch: a dark square in the ceiling over the top step
	D.box(room, Vector3(1.4, 0.02, 0.9), Vector3(0, 3.585, -3.4), D.flat(Color(0.02, 0.02, 0.02)))
	if v == "hatch_open":
		# The hatch is open. Something up there has a lamp lit.
		D.box(room, Vector3(1.4, 0.9, 0.04), Vector3(0, 3.15, -2.93), D.mat("wood_old"), Vector3(0.25, 0, 0))
		m._light(room, Vector3(0, 3.1, -3.3), Color(0.9, 0.75, 0.55), 0.8, 6.0, true)
		m._light(room, Vector3(0, 3.3, 2.0), DIM, 0.5, 5.0)
		P.papers(room, Vector3(0.5, 0.02, 1.0), 0.6, "note")
	else:
		m._light(room, Vector3(0, 3.3, 1.6), DIM, 0.8, 7.0)
		D.box(room, Vector3(0.04, 0.5, 0.04), Vector3(-1.2, 3.3, -3.2), D.mat("iron"))
	P.picture(room, Vector3(1.47, 1.9, 2.2), Vector2(0.6, 0.8), "painting_b", Vector3(-1, 0, 0))
	m.tpl_mark(c, "step", Vector3(0.6, 0.75, -1.5))
	m.tpl_mark(c, "floor", Vector3(0.9, 0.06, 3.3))
	m.tpl_stand(c, Vector3(0.6, 0, 2.2), PI)
	m.tpl_stand(c, Vector3(-0.4, 0, 0.0), 0.0)


# ================================================================ bedrooms

## A spare room kept for visiting benefactors. Iron bed, wardrobe, a little writing table.
static func build_guest_bedroom(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._bed(room, Vector3(-1.5, 0, -1.9), "iron")
	m._table(room, Vector3(-0.6, 0, -2.6), Vector3(0.5, 0.6, 0.5), "wood")
	m._solid(room, Vector3(0.6, 2.0, 1.2), Vector3(-2.65, 1.0, 1.2))
	P.cabinet(room, Vector3(-2.65, 1.0, 1.2), Vector3(0.6, 2.0, 1.2), Vector3(1, 0, 0), "wood")
	m._table(room, Vector3(1.5, 0, -2.65), Vector3(0.8, 0.75, 0.5), "wood_light")
	m._chair(room, Vector3(1.5, 0, -2.0), 0.0, "wood", v == "slept_in")
	P.picture(room, Vector3(-1.5, 2.2, -2.97), Vector2(0.9, 0.6), "painting_a", Vector3(0, 0, 1))
	if v == "made":
		m._floor_decal(room, Vector2(1.6, 1.0), Vector3(0.0, 0, -1.2), "rug")
		P.candle(room, Vector3(-0.6, 0.6, -2.6), 0.25)
		P.book_open(room, Vector3(1.5, 0.75, -2.65), 0.2)
		m._light(room, Vector3(0, 3.3, -0.5), WARM, 1.1, 7.0)
	else:
		# Someone slept here and left in a hurry: the blanket dragged off, the chair knocked over.
		D.box(room, Vector3(1.0, 0.05, 1.3), Vector3(-0.3, 0.025, -0.4), D.mat("blanket"), Vector3(0, 0.5, 0))
		P.mug(room, Vector3(-0.55, 0.6, -2.55))
		P.papers(room, Vector3(0.9, 0.02, 0.4), 0.8, "note")
		m._light(room, Vector3(0, 3.3, -0.5), DIM, 0.7, 7.0, true)
	m.tpl_mark(c, "nightstand", Vector3(-0.6, 0.63, -2.6))
	m.tpl_mark(c, "desk", Vector3(1.7, 0.78, -2.65))
	m.tpl_stand(c, Vector3(1.0, 0, 0.8), PI)
	m.tpl_stand(c, Vector3(0.3, 0, -0.3), 0.0)


## The founder's own room. A double bed, a vanity with a locked jewellery box on it.
static func build_master_bedroom(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var bed := Vector3(1.2, 0, -2.3)
	m._solid(room, Vector3(1.9, 0.6, 2.1), bed + Vector3(0, 0.3, 0))
	D.box(room, Vector3(1.9, 0.3, 2.1), bed + Vector3(0, 0.15, 0), D.mat("wood_dark"))
	D.box(room, Vector3(1.8, 0.2, 2.0), bed + Vector3(0, 0.4, 0), D.mat("ticking"))
	D.box(room, Vector3(1.86, 0.08, 1.4), bed + Vector3(0, 0.54, 0.35), D.mat("blanket_red"))
	D.box(room, Vector3(1.9, 1.3, 0.1), bed + Vector3(0, 0.65, -1.0), D.mat("wood_dark"))
	for s: int in [-1, 1]:
		D.box(room, Vector3(0.7, 0.12, 0.4), bed + Vector3(s * 0.45, 0.56, -0.7), D.mat("linen"))
	m._table(room, Vector3(2.55, 0, -3.0), Vector3(0.45, 0.6, 0.45), "wood_dark")
	D.cyl(room, 0.05, 0.25, Vector3(2.55, 0.72, -3.0), D.mat("brass"), 6)
	D.cyl(room, 0.16, 0.16, Vector3(2.55, 0.9, -3.0), D.mat("shade", Vector2(1.0, 0.16), Color.WHITE, 0.6), 6, 0.1)
	var vanity := Vector3(-2.5, 0, -2.9)
	m._table(room, vanity, Vector3(1.2, 0.8, 0.6), "wood_dark")
	D.box(room, Vector3(0.8, 0.9, 0.04), Vector3(-2.5, 1.75, -3.46), D.flat(Color(0.55, 0.6, 0.62), 0.15))
	# The mirror's gilt frame (bare, it read as a grey patch on the wall)
	for s: float in [-1.0, 1.0]:
		D.box(room, Vector3(0.96, 0.08, 0.07), Vector3(-2.5, 1.75 + s * 0.49, -3.45), D.mat("gold"))
		D.box(room, Vector3(0.08, 1.06, 0.07), Vector3(-2.5 + s * 0.44, 1.75, -3.45), D.mat("gold"))
	D.box(room, Vector3(0.9, 1.0, 0.03), Vector3(-2.5, 1.75, -3.48), D.mat("gold"))
	D.box(room, Vector3(0.24, 0.12, 0.16), vanity + Vector3(-0.3, 0.86, 0.0), D.mat("brass"))
	m._solid(room, Vector3(0.6, 2.2, 1.4), Vector3(3.65, 1.1, -1.6))
	P.cabinet(room, Vector3(3.65, 1.1, -1.6), Vector3(0.6, 2.2, 1.4), Vector3(-1, 0, 0))
	P.picture(room, Vector3(-3.97, 2.2, -2.0), Vector2(0.8, 1.0), "portrait", Vector3(1, 0, 0))
	m._chair(room, Vector3(-2.5, 0, -2.1), 0.0, "velvet", v == "ransacked")
	if v == "kept":
		m._floor_decal(room, Vector2(2.6, 1.8), Vector3(0.2, 0, -0.2), "rug")
		P.bottle(room, vanity + Vector3(0.35, 0.8, 0.05), true)
		m._light(room, Vector3(0, 3.3, 0.0), WARM, 1.1, 8.0)
		m._light(room, Vector3(2.55, 1.0, -3.0), WARM, 0.6, 4.0)
	else:
		# Turned over by someone looking for the same thing you are.
		for i in 3:
			D.box(room, Vector3(0.5, 0.18, 0.4), Vector3(-1.4 + i * 0.7, 0.09, -1.2 + i * 0.25), D.mat("wood_dark"), Vector3(0, i * 0.6, 0))
		for i in 4:
			P.papers(room, Vector3(-0.6 + i * 0.5, 0.02, 0.6 - i * 0.3), i * 0.9, "note" if i == 2 else "paper")
		D.box(room, Vector3(0.04, 2.0, 0.65), Vector3(3.0, 1.0, -0.6), D.mat("wood_dark"), Vector3(0, 0.7, 0))
		m._light(room, Vector3(0, 3.3, 0.0), DIM, 0.8, 8.0, true)
	# On the bed: the vanity is a speck in the far corner from the room's camera
	m.tpl_mark(c, "key", bed + Vector3(-0.5, 0.63, 0.75))
	m.tpl_mark(c, "bed", bed + Vector3(0, 0.63, 0.5))
	m.tpl_mark(c, "floor", Vector3(0.0, 0.06, 2.6))
	m.tpl_stand(c, Vector3(0.0, 0, 0.8), PI)
	m.tpl_stand(c, Vector3(-1.2, 0, -0.6), PI / 2)


## A nursery nobody has used in years. Or so the dust would have you think.
static func build_nursery(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var crib := Vector3(-1.7, 0, -1.5)
	m._solid(room, Vector3(0.7, 0.9, 1.3), crib + Vector3(0, 0.45, 0))
	var w := D.mat("painted_cream")
	D.box(room, Vector3(0.66, 0.12, 1.26), crib + Vector3(0, 0.35, 0), D.mat("linen"))
	for sx: int in [-1, 1]:
		D.box(room, Vector3(0.04, 0.04, 1.3), crib + Vector3(sx * 0.33, 0.88, 0), w)
		for i in 6:
			D.box(room, Vector3(0.03, 0.6, 0.03), crib + Vector3(sx * 0.33, 0.58, -0.55 + i * 0.22), w)
	for sz: int in [-1, 1]:
		D.box(room, Vector3(0.7, 0.9, 0.04), crib + Vector3(0, 0.45, sz * 0.63), w)
	# the mobile over the crib
	D.box(room, Vector3(0.02, 1.2, 0.02), crib + Vector3(0, 2.9, 0), D.mat("iron"))
	for i in 4:
		var a := i * TAU / 4
		D.box(room, Vector3(0.1, 0.1, 0.1), crib + Vector3(cos(a) * 0.25, 2.2, sin(a) * 0.25), D.flat(Color(0.7, 0.62, 0.45)), Vector3(0, a, 0.7))
	m._solid(room, Vector3(0.7, 0.5, 0.5), Vector3(-1.9, 0.25, 1.0))
	P.crate(room, Vector3(-1.9, 0.25, 1.0), Vector3(0.7, 0.5, 0.5), "crate")
	m._chair(room, Vector3(0.4, 0, -1.6), 0.0, "wood", v == "dark")
	P.picture(room, Vector3(0.6, 2.0, -2.47), Vector2(0.7, 0.5), "painting_b", Vector3(0, 0, 1), "wood_light")
	if v == "nightlight":
		m._floor_decal(room, Vector2(1.4, 1.0), Vector3(-0.3, 0, 0.2), "rug")
		D.cyl(room, 0.08, 0.2, Vector3(-1.9, 0.6, 1.0), D.flat(Color(1.0, 0.8, 0.6), 1.2), 6)
		m._light(room, Vector3(-1.9, 0.8, 1.0), Color(1.0, 0.75, 0.6), 0.7, 5.0)
		m._light(room, Vector3(0, 3.2, 0), WARM, 0.5, 6.0)
	else:
		# Toys out of the chest and in a ring on the floor, as if someone was playing.
		for i in 5:
			var a := i * TAU / 5
			D.box(room, Vector3(0.14, 0.14, 0.14), Vector3(0.0 + cos(a) * 0.6, 0.07, 0.9 + sin(a) * 0.6), D.flat(Color(0.55, 0.3 + i * 0.05, 0.25)), Vector3(0, a, 0))
		m._light(room, Vector3(0, 3.2, 0), DIM, 0.6, 6.0, true)
	m.tpl_mark(c, "chest", Vector3(-1.9, 0.53, 1.0))
	m.tpl_mark(c, "floor", Vector3(1.4, 0.06, 1.4))
	m.tpl_stand(c, Vector3(0.6, 0, 0.0), PI)


## Where the house staff slept, three to a room, the canonical hours on the wall.
static func build_servants_quarters(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var bunk := v == "bunks"
	for x in [-0.9, 0.5, 1.9]:
		m._bed(room, Vector3(x, 0, -1.4), "iron" if bunk else "cot", bunk)
	m._solid(room, Vector3(0.7, 0.4, 0.4), Vector3(-0.9, 0.2, -0.1))
	P.crate(room, Vector3(-0.9, 0.2, -0.1), Vector3(0.7, 0.4, 0.4), "crate")
	m._table(room, Vector3(3.15, 0, 1.2), Vector3(0.5, 0.85, 0.8), "wood")
	D.cyl(room, 0.2, 0.1, Vector3(3.15, 0.9, 1.1), D.mat("painted_cream"), 8)
	P.sigil(room, Vector3(0.5, 2.7, -2.46), 0.3, Vector3(0, 0, 1))
	P.sign(room, Vector3(-3.47, 1.7, -1.4), "poster", 0.6, Vector3(1, 0, 0))
	if bunk:
		# Packed in: bunks, blankets pulled to the floor, one lamp guttering.
		D.box(room, Vector3(0.9, 0.05, 1.1), Vector3(0.2, 0.025, 0.8), D.mat("blanket"), Vector3(0, 0.4, 0))
		P.papers(room, Vector3(-2.2, 0.02, 1.0), 0.5, "note")
		m._light(room, Vector3(0.5, 3.3, 0.3), DIM, 0.7, 7.0, true)
	else:
		P.candle(room, Vector3(3.15, 0.85, 1.45), 0.25)
		m._light(room, Vector3(-1.0, 3.3, 0.3), DIM, 0.8, 6.0)
		m._light(room, Vector3(2.0, 3.3, 0.3), DIM, 0.7, 6.0)
	m.tpl_mark(c, "washstand", Vector3(3.15, 0.88, 1.45))
	m.tpl_mark(c, "bed", Vector3(0.5, 0.63, -1.0))
	m.tpl_mark(c, "floor", Vector3(-2.6, 0.06, 1.6))
	m.tpl_stand(c, Vector3(-1.8, 0, 1.2), PI / 2)
	m.tpl_stand(c, Vector3(0.8, 0, 1.3), PI)


# ================================================================ the gentlemen's rooms

## Floor-to-ceiling shelves and a lectern with the house's own scripture open on it.
static func build_library(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._solid(room, Vector3(7.0, 2.4, 0.5), Vector3(0, 1.2, -3.7))
	P.shelves(room, Vector3(0, 1.2, -3.7), Vector3(7.0, 2.4, 0.5), Vector3(0, 0, 1), "books")
	m._solid(room, Vector3(0.5, 2.0, 2.0), Vector3(-1.8, 1.0, -1.0))
	P.shelves(room, Vector3(-1.8, 1.0, -1.0), Vector3(0.5, 2.0, 2.0), Vector3(1, 0, 0), "ledgers")
	m._lectern(room, Vector3(0, 0, -2.6), Vector3(0.6, 1.1, 0.5), Vector3(0, 0, 1))
	var t := Vector3(0, 0, 0.8)
	m._table(room, t, Vector3(1.6, 0.8, 0.9), "wood_dark")
	m._chair(room, t + Vector3(-1.1, 0, 0), PI / 2, "wood")
	m._chair(room, t + Vector3(1.1, 0, 0), -PI / 2, "wood")
	if v == "lamplit":
		m._solid(room, Vector3(0.5, 2.0, 2.0), Vector3(1.8, 1.0, -1.0))
		P.shelves(room, Vector3(1.8, 1.0, -1.0), Vector3(0.5, 2.0, 2.0), Vector3(-1, 0, 0), "books")
		m._desk_lamp(room, t + Vector3(0.45, 0.8, -0.1))
		P.book_open(room, t + Vector3(-0.2, 0.8, 0.0), 0.3)
		m._floor_decal(room, Vector2(2.4, 1.6), t, "rug")
		m._light(room, Vector3(0, 3.3, -1.0), WARM, 1.1, 9.0)
		m._light(room, t + Vector3(0.45, 1.3, 0.0), Color(0.8, 1.0, 0.75), 0.6, 4.0)
	else:
		# The east stack has come down across the floor, books everywhere.
		m._solid(room, Vector3(0.6, 0.5, 2.0), Vector3(2.3, 0.25, -1.2))
		D.box(room, Vector3(0.6, 0.5, 2.0), Vector3(2.3, 0.25, -1.2), D.mat("wood_dark"), Vector3(0, 0, 0))
		D.decal(room, Vector2(1.9, 0.4), Vector3(2.3, 0.51, -1.2), D.mat("books", Vector2(1.9, 0.4)), Vector3(-PI / 2, PI / 2, 0))
		for i in 5:
			P.book_open(room, Vector3(1.3 - i * 0.2, 0.0, 0.1 - i * 0.5), i * 0.8)
		m._light(room, Vector3(0, 3.3, -0.5), DIM, 0.8, 9.0, true)
	m.tpl_mark(c, "key", Vector3(0, 1.13, -2.6))
	m.tpl_mark(c, "table", t + Vector3(-0.5, 0.83, 0.2))
	m.tpl_mark(c, "floor", Vector3(-2.8, 0.06, -2.6))
	m.tpl_stand(c, Vector3(-2.6, 0, 0.6), PI / 2)
	m.tpl_stand(c, Vector3(2.8, 0, 2.6), PI)


## Green baize, a cue rack, a cabinet of decanters. The benefactors' after-dinner room.
static func build_billiard_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var t := Vector3(0.5, 0, -0.4)
	m._table(room, t, Vector3(2.6, 0.85, 1.4), "wood_dark")
	D.box(room, Vector3(2.4, 0.02, 1.2), t + Vector3(0, 0.86, 0), D.flat(Color(0.12, 0.32, 0.18)))
	for sx: int in [-1, 0, 1]:
		for sz: int in [-1, 1]:
			D.cyl(room, 0.05, 0.02, t + Vector3(sx * 1.17, 0.865, sz * 0.57), D.flat(Color(0.02, 0.02, 0.02)), 6)
	for i in 5:
		D.box(room, Vector3(0.03, 1.5, 0.03), Vector3(-1.4 + i * 0.14, 1.3, -2.94), D.mat("wood_light"))
	D.box(room, Vector3(0.9, 0.08, 0.06), Vector3(-1.12, 0.6, -2.95), D.mat("wood_dark"))
	m._solid(room, Vector3(0.6, 1.0, 1.6), Vector3(3.65, 0.5, -1.6))
	P.cabinet(room, Vector3(3.65, 0.5, -1.6), Vector3(0.6, 1.0, 1.6), Vector3(-1, 0, 0))
	P.picture(room, Vector3(-3.97, 2.1, -1.8), Vector2(1.0, 0.7), "painting_a", Vector3(1, 0, 0))
	var cols := [Color(0.8, 0.1, 0.1), Color(0.9, 0.8, 0.2), Color(0.1, 0.2, 0.6), Color(0.1, 0.1, 0.1), Color(0.9, 0.9, 0.85)]
	if v == "racked":
		for i in 5:
			var row := 0 if i < 1 else (1 if i < 3 else 2)
			var k: int = [0, 0, 1, 0, 1][i]
			D.cyl(room, 0.04, 0.08, t + Vector3(-0.6 - row * 0.07, 0.91, (k - row * 0.5) * 0.09), D.flat(cols[i]), 6)
		P.bottle(room, Vector3(3.65, 1.0, -2.0), true)
		m._light(room, Vector3(-0.3, 3.2, -0.4), WARM, 1.0, 7.0)
		m._light(room, Vector3(1.3, 3.2, -0.4), WARM, 1.0, 7.0)
	else:
		# A game left mid-shot: balls scattered, a cue on the floor, a chair kicked over.
		for i in 5:
			D.cyl(room, 0.04, 0.08, t + Vector3(-0.9 + i * 0.45, 0.91, -0.4 + (i % 3) * 0.3), D.flat(cols[i]), 6)
		D.box(room, Vector3(0.03, 0.03, 1.4), Vector3(-0.6, 0.02, 1.2), D.mat("wood_light"), Vector3(0, 0.9, 0))
		m._chair(room, Vector3(-2.4, 0, -2.0), 0.0, "velvet", true)
		m._light(room, Vector3(-0.3, 3.2, -0.4), WARM, 0.9, 7.0, true)
		m._light(room, Vector3(1.3, 3.2, -0.4), DIM, 0.5, 7.0)
	m.tpl_mark(c, "cabinet", Vector3(3.65, 1.03, -1.3))
	m.tpl_mark(c, "table", t + Vector3(1.1, 0.88, -0.5))
	m.tpl_mark(c, "floor", Vector3(-3.0, 0.06, 2.3))
	m.tpl_stand(c, Vector3(-2.2, 0, 1.5), PI / 2)
	m.tpl_stand(c, Vector3(2.4, 0, 1.0), -PI / 2)


## An upright piano and chairs set out for a recital. The hymns of the canonical hours on the stand.
static func build_music_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var piano := Vector3(1.2, 0, -3.1)
	m._solid(room, Vector3(1.6, 1.2, 0.6), piano + Vector3(0, 0.6, 0))
	D.box(room, Vector3(1.6, 1.2, 0.6), piano + Vector3(0, 0.6, 0), D.mat("wood_dark"))
	D.box(room, Vector3(1.5, 0.04, 0.2), piano + Vector3(0, 0.74, 0.38), D.flat(Color(0.9, 0.88, 0.8)))
	for i in 12:
		D.box(room, Vector3(0.04, 0.03, 0.12), piano + Vector3(-0.7 + i * 0.125, 0.77, 0.34), D.flat(Color(0.05, 0.05, 0.05)))
	D.box(room, Vector3(0.5, 0.35, 0.02), piano + Vector3(0, 1.0, 0.32), D.mat("paper"), Vector3(-0.2, 0, 0))
	m._solid(room, Vector3(1.0, 0.45, 0.4), piano + Vector3(0, 0.225, 0.75))
	P.bench(room, piano + Vector3(0, 0, 0.75), Vector3(1.0, 0.45, 0.4), "wood_dark")
	m._table(room, Vector3(2.9, 0, 1.0), Vector3(0.6, 0.8, 0.6), "wood_dark")
	D.box(room, Vector3(0.4, 0.15, 0.4), Vector3(2.9, 0.88, 1.1), D.mat("wood"))
	D.cyl(room, 0.04, 0.4, Vector3(2.9, 1.1, 1.05), D.mat("brass"), 6, 0.25, Vector3(0.5, 0, 0))
	P.picture(room, Vector3(-1.0, 2.2, -3.47), Vector2(1.2, 0.8), "painting_c", Vector3(0, 0, 1))
	if v == "recital":
		for x in [-1.5, -0.5, 0.5]:
			m._chair(room, Vector3(x, 0, 1.2), 0.0, "velvet")
		P.candle(room, piano + Vector3(0.6, 1.2, 0), 0.3)
		P.candle(room, piano + Vector3(-0.6, 1.2, 0), 0.3)
		m._light(room, Vector3(0, 3.3, 0.0), WARM, 1.1, 8.0)
		m._light(room, piano + Vector3(0, 1.7, 0.4), WARM, 0.5, 3.5)
	else:
		# Chairs scattered, sheet music across the floor, the lid of the piano left up.
		m._chair(room, Vector3(-1.6, 0, 0.2), PI, "velvet", true)
		m._chair(room, Vector3(0.6, 0, 1.2), 0.7, "velvet")
		m._chair(room, Vector3(1.9, 0, 1.5), -0.5, "velvet")
		for i in 4:
			P.papers(room, Vector3(-0.4 + i * 0.6, 0.02, -1.2 + i * 0.3), i * 0.7)
		m._light(room, Vector3(0, 3.3, -0.5), DIM, 0.7, 8.0, true)
	m.tpl_mark(c, "piano", piano + Vector3(-0.4, 1.23, 0))
	m.tpl_mark(c, "gramophone", Vector3(2.9, 0.83, 0.8))
	m.tpl_mark(c, "floor", Vector3(-2.6, 0.06, 2.6))
	m.tpl_stand(c, Vector3(-1.0, 0, -1.8), PI)
	m.tpl_stand(c, Vector3(1.6, 0, 0.2), PI / 2)


## Two club chairs by a fire, a humidor, the smell still in the curtains.
static func build_smoking_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var fp := Vector3(2.7, 0, 0.2)
	m._solid(room, Vector3(0.5, 1.2, 1.6), fp + Vector3(0, 0.6, 0))
	D.box(room, Vector3(0.5, 1.2, 1.6), fp + Vector3(0, 0.6, 0), D.mat("stone_dark"))
	D.box(room, Vector3(0.6, 0.08, 1.8), fp + Vector3(-0.05, 1.24, 0), D.mat("marble"))
	D.box(room, Vector3(0.02, 0.6, 0.8), fp + Vector3(-0.26, 0.35, 0), D.flat(Color(0.03, 0.02, 0.02)))
	P.clock(room, Vector3(2.4, 1.7, 0.2), Vector3(-1, 0, 0))
	P.picture(room, Vector3(2.97, 2.4, 0.2), Vector2(0.7, 0.8), "portrait", Vector3(-1, 0, 0))
	for ch in [[Vector3(1.5, 0.45, 1.25), Vector3(0, 0, -1)], [Vector3(1.5, 0.45, -0.85), Vector3(0, 0, 1)]]:
		var at: Vector3 = ch[0]
		m._solid(room, Vector3(0.9, 0.8, 0.9), Vector3(at.x, 0.4, at.z))
		P.armchair(room, at, ch[1], "leather")
	m._table(room, Vector3(1.5, 0, 0.2), Vector3(0.45, 0.55, 0.45), "wood_dark")
	D.cyl(room, 0.08, 0.03, Vector3(1.45, 0.565, 0.15), D.mat("brass"), 8)
	m._solid(room, Vector3(1.2, 1.0, 0.6), Vector3(-1.5, 0.5, 2.65))
	P.cabinet(room, Vector3(-1.5, 0.5, 2.65), Vector3(1.2, 1.0, 0.6), Vector3(0, 0, -1))
	if v == "fire_lit":
		m._floor_decal(room, Vector2(2.0, 2.6), Vector3(1.4, 0, 0.2), "rug")
		D.box(room, Vector3(0.3, 0.2, 0.6), fp + Vector3(-0.1, 0.12, 0), D.flat(Color(1.0, 0.45, 0.12), 1.8))
		m._light(room, fp + Vector3(-0.5, 0.5, 0), FIRE, 1.4, 6.0, true)
		m._light(room, Vector3(-0.5, 3.3, 0.0), WARM, 0.5, 7.0)
	else:
		# The fire long out, a sheet thrown over one chair, ash trodden into the rug.
		D.box(room, Vector3(1.0, 0.9, 1.0), Vector3(1.5, 0.45, -0.85), D.mat("linen"))
		m._floor_decal(room, Vector2(1.2, 0.8), Vector3(2.0, 0, 0.2), "drain")
		P.papers(room, Vector3(0.3, 0.02, 0.9), 0.4, "newspaper")
		m._light(room, Vector3(-0.5, 3.3, 0.0), DIM, 0.7, 7.0, true)
	m.tpl_mark(c, "side_table", Vector3(1.5, 0.58, 0.3))
	m.tpl_mark(c, "humidor", Vector3(-1.5, 1.03, 2.65))
	m.tpl_stand(c, Vector3(-0.8, 0, -0.6), PI / 2)


## The founder's prizes: a glass case on a plinth, cups in a cabinet, antlers on the wall.
static func build_trophy_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var plinth := Vector3(-0.5, 0, -0.4)
	m._solid(room, Vector3(0.8, 1.0, 0.8), plinth + Vector3(0, 0.5, 0))
	D.box(room, Vector3(0.8, 1.0, 0.8), plinth + Vector3(0, 0.5, 0), D.mat("marble"))
	m._solid(room, Vector3(0.6, 2.0, 2.4), Vector3(-3.65, 1.0, -0.6))
	P.shelves(room, Vector3(-3.65, 1.0, -0.6), Vector3(0.6, 2.0, 2.4), Vector3(1, 0, 0), "ledgers")
	for i in 3:
		for j in 2:
			D.cyl(room, 0.08, 0.22, Vector3(-3.5, 0.56 + j * 0.65, -1.3 + i * 0.7), D.mat("gold"), 6, 0.12)
	var disp := Vector3(2.0, 0, -1.8)
	m._table(room, disp, Vector3(1.4, 0.9, 0.7), "wood_dark")
	for x: float in [-2.0, 0.5, 2.6]:
		D.box(room, Vector3(0.4, 0.5, 0.06), Vector3(x, 2.3, -2.96), D.mat("wood_dark"))
		for s: int in [-1, 1]:
			D.box(room, Vector3(0.05, 0.5, 0.05), Vector3(x + s * 0.18, 2.7, -2.9), D.mat("bone"), Vector3(0, 0, s * 0.5))
	P.W.plate(room, Vector3(-0.75, 2.45, -2.97), Vector3(0, 0, 1), ["FOUNDER'S", "PRIZES"], 0.028, "brass", Vector2.ZERO, Vector2i(3, 2), true)
	if v == "lit_case":
		var glass := D.flat(Color(0.7, 0.8, 0.85), 0.2)
		for sx: int in [-1, 1]:
			for sz: int in [-1, 1]:
				D.box(room, Vector3(0.03, 0.6, 0.03), plinth + Vector3(sx * 0.3, 1.3, sz * 0.3), D.mat("brass"))
		D.box(room, Vector3(0.63, 0.03, 0.63), plinth + Vector3(0, 1.6, 0), glass)
		D.box(room, Vector3(0.5, 0.02, 0.6), disp + Vector3(0, 0.91, 0), glass)
		m._light(room, Vector3(-0.5, 3.3, -0.4), WARM, 1.2, 7.0)
		m._light(room, Vector3(2.0, 3.3, -0.4), WARM, 0.8, 7.0)
	else:
		# The case smashed. Glass on the floor, the cabinet's cups knocked down.
		for i in 8:
			D.box(room, Vector3(0.12, 0.01, 0.08), plinth + Vector3(cos(i * 0.8) * (0.7 + i * 0.08), 0.01, sin(i * 0.8) * (0.7 + i * 0.08)), D.flat(Color(0.7, 0.8, 0.85), 0.3), Vector3(0, i, 0))
		for i in 2:
			D.cyl(room, 0.08, 0.22, Vector3(-2.6 + i * 0.4, 0.08, 1.2 - i * 0.3), D.mat("gold"), 6, 0.12, Vector3(0, 0, PI / 2))
		m._light(room, Vector3(-0.5, 3.3, -0.4), DIM, 0.8, 8.0, true)
	m.tpl_mark(c, "key", plinth + Vector3(0, 1.03, 0))
	m.tpl_mark(c, "display", disp + Vector3(0.4, 0.93, 0))
	m.tpl_mark(c, "floor", Vector3(-2.6, 0.06, 2.3))
	m.tpl_stand(c, Vector3(2.0, 0, 1.2), PI)
	m.tpl_stand(c, Vector3(-2.0, 0, 1.6), PI / 2)


# ================================================================ service rooms

## Copper tubs, a mangle, lines strung across the ceiling. Everything here smells of the tonic.
static func build_laundry(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var tub := Vector3(0.6, 0, -1.6)
	m._solid(room, Vector3(2.4, 0.9, 0.7), tub + Vector3(0, 0.45, 0))
	# A double stone sink: a base, rims round two basins, water in each, a brass tap over each.
	var stone := D.mat("stone")
	D.box(room, Vector3(2.4, 0.72, 0.7), tub + Vector3(0, 0.36, 0), stone)
	for z in [-0.31, 0.31]:
		D.box(room, Vector3(2.4, 0.18, 0.08), tub + Vector3(0, 0.81, z), stone)
	for x in [-1.16, 0.0, 1.16]:
		D.box(room, Vector3(0.08, 0.18, 0.7), tub + Vector3(x, 0.81, 0), stone)
	var water := D.flat(Color(0.22, 0.27, 0.25), 0.05) if v == "hung" else D.flat(Color(0.20, 0.30, 0.20), 0.1)
	for sx: int in [-1, 1]:
		D.box(room, Vector3(1.04, 0.02, 0.54), tub + Vector3(sx * 0.58, 0.84 if v == "hung" else 0.88, 0), water)
		var tap := tub + Vector3(sx * 0.58, 0.9, -0.31)
		D.cyl(room, 0.02, 0.3, tap + Vector3(0, 0.15, 0), D.mat("brass"), 6)
		D.cyl(room, 0.018, 0.16, tap + Vector3(0, 0.28, 0.08), D.mat("brass"), 6, -1.0, Vector3(PI / 2, 0, 0))
		D.box(room, Vector3(0.1, 0.02, 0.02), tap + Vector3(0, 0.33, 0), D.mat("brass"))
	# A washboard left in the right-hand basin.
	D.box(room, Vector3(0.36, 0.5, 0.03), tub + Vector3(0.95, 1.0, 0.1), D.mat("wood_light"), Vector3(-0.35, 0, 0))
	for i in 6:
		D.box(room, Vector3(0.3, 0.018, 0.02), tub + Vector3(0.95, 0.85 + i * 0.05, 0.08 + i * 0.018), D.mat("steel_dark"), Vector3(-0.35, 0, 0))
	var mangle := Vector3(2.1, 0, 0.6)
	m._solid(room, Vector3(0.6, 1.0, 0.8), mangle + Vector3(0, 0.5, 0))
	D.box(room, Vector3(0.6, 0.7, 0.8), mangle + Vector3(0, 0.35, 0), D.mat("iron"))
	for i in 2:
		D.cyl(room, 0.08, 0.7, mangle + Vector3(0, 0.8 + i * 0.16, 0), D.mat("wood_light"), 6, -1.0, Vector3(PI / 2, 0, 0))
	m._solid(room, Vector3(0.5, 0.4, 0.5), Vector3(-1.0, 0.2, -1.55))
	P.crate(room, Vector3(-1.0, 0.2, -1.55), Vector3(0.5, 0.4, 0.5), "crate")
	for z in [-0.5, 0.5]:
		D.box(room, Vector3(4.8, 0.015, 0.015), Vector3(0, 2.8, z), D.flat(Color(0.55, 0.52, 0.46)))
	var basket := PL.body_mat("straw", Color(0.62, 0.5, 0.36))
	if v == "hung":
		var cloths := [D.mat("linen"), D.mat("ticking"), D.mat("linen", Vector2.ONE, Color(0.9, 0.88, 0.8)), D.mat("blanket")]
		for i in 4:
			PL.hung_cloth(room, Vector3(-1.6 + i * 1.05, 2.8, -0.5 if i % 2 else 0.5), 0.9 - (i % 2) * 0.25, 1.0 - (i % 3) * 0.2, cloths[i], i)
		D.cyl(room, 0.3, 0.35, Vector3(1.4, 0.175, 1.55), basket, 8, 0.36)
		D.box(room, Vector3(0.5, 0.06, 0.5), Vector3(1.4, 0.36, 1.55), D.mat("linen"), Vector3(0, 0.4, 0.15))
		m._light(room, Vector3(0, 3.2, 0), DIM, 0.9, 6.0)
	else:
		# A tub has overflowed. Green water across the flags, the basket tipped.
		PL.spill(room, Vector3(0.4, 0, -0.5), 1.1, 21, 0.0, Color(0.32, 0.4, 0.3))
		PL.spill(room, Vector3(-0.5, 0, 0.4), 0.6, 22, 0.0, Color(0.32, 0.4, 0.3))
		D.cyl(room, 0.3, 0.35, Vector3(-1.1, 0.3, 0.6), basket, 8, 0.36, Vector3(0, 0.6, PI / 2))
		D.box(room, Vector3(0.9, 0.04, 0.7), Vector3(-0.6, 0.03, 0.7), D.mat("linen"), Vector3(0, 0.6, 0))
		D.box(room, Vector3(0.5, 0.05, 0.4), Vector3(-0.15, 0.05, 0.5), D.mat("ticking"), Vector3(0.08, 1.1, 0))
		PL.hung_cloth(room, Vector3(0.6, 2.8, 0.5), 0.7, 0.8, D.mat("linen"), 3)
		m._light(room, Vector3(0, 3.2, 0), DIM, 0.7, 6.0, true)
	m.tpl_mark(c, "tub", tub + Vector3(-0.6, 0.93, 0))
	m.tpl_mark(c, "mangle", mangle + Vector3(0, 1.03, 0))
	m.tpl_mark(c, "floor", Vector3(-1.6, 0.06, 1.4))


## A bathroom off the bedrooms. Claw-foot tub, a sink, a mirror you don't look into for long.
static func build_bathroom(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var tub := Vector3(-0.6, 0, -1.5)
	m._solid(room, Vector3(1.7, 0.6, 0.8), tub + Vector3(0, 0.3, 0))
	# A claw-foot tub: a body with rounded ends, a rolled rim, feet and taps.
	var enamel := D.mat("painted_cream", Vector2.ONE, Color(1.05, 1.05, 1.02))
	D.box(room, Vector3(0.9, 0.45, 0.76), tub + Vector3(0, 0.37, 0), enamel)
	for sx: int in [-1, 1]:
		D.cyl(room, 0.38, 0.45, tub + Vector3(sx * 0.45, 0.37, 0), enamel, 10)
		D.cyl(room, 0.4, 0.06, tub + Vector3(sx * 0.45, 0.6, 0), enamel, 10)
		for sz: int in [-1, 1]:
			D.cyl(room, 0.04, 0.16, tub + Vector3(sx * 0.62, 0.08, sz * 0.26), D.mat("brass"), 6, 0.06)
	for sz: int in [-1, 1]:
		D.box(room, Vector3(0.9, 0.06, 0.06), tub + Vector3(0, 0.6, sz * 0.37), enamel)
	var drawn := v == "drawn"
	# Seen from above, the inside: water when drawn, the dull enamel and the plughole when not.
	var water := D.mat("tonic", Vector2.ONE, Color(0.8, 0.95, 0.8), 0.35) if drawn else D.flat(Color(0.46, 0.45, 0.42))
	D.box(room, Vector3(0.9, 0.01, 0.62), tub + Vector3(0, 0.632, 0), water)
	for sx: int in [-1, 1]:
		D.cyl(room, 0.3, 0.01, tub + Vector3(sx * 0.45, 0.632, 0), water, 10)
	if not drawn:
		D.cyl(room, 0.04, 0.01, tub + Vector3(-0.6, 0.64, 0), D.flat(Color(0.12, 0.11, 0.1)), 6)
	D.cyl(room, 0.02, 0.25, tub + Vector3(-0.85, 0.75, 0), D.mat("brass"), 6)
	D.cyl(room, 0.018, 0.18, tub + Vector3(-0.78, 0.85, 0), D.mat("brass"), 6, -1.0, Vector3(0, 0, PI / 2))
	for sz in [-0.1, 0.1]:
		D.box(room, Vector3(0.04, 0.06, 0.04), tub + Vector3(-0.85, 0.9, sz), D.mat("brass"))
	var sink := Vector3(1.65, 0, -0.4)
	m._solid(room, Vector3(0.5, 0.9, 0.6), sink + Vector3(0, 0.45, 0))
	D.cyl(room, 0.09, 0.78, sink + Vector3(0.05, 0.39, 0), enamel, 8, 0.06)
	D.cyl(room, 0.2, 0.14, sink + Vector3(0, 0.84, 0), enamel, 10, 0.27)
	D.cyl(room, 0.22, 0.01, sink + Vector3(0, 0.88, 0), D.flat(Color(0.55, 0.55, 0.52)), 10)
	D.cyl(room, 0.015, 0.14, sink + Vector3(0.22, 0.95, 0), D.mat("brass"), 6, -1.0, Vector3(0, 0, PI / 2))
	D.box(room, Vector3(0.03, 0.7, 0.5), Vector3(1.97, 1.6, -0.4), D.flat(Color(0.5, 0.55, 0.58), 0.15))
	D.box(room, Vector3(0.04, 0.76, 0.56), Vector3(1.985, 1.6, -0.4), D.mat("wood_dark"))
	# The water closet: a bowl on a foot, a seat, and the cistern up the wall with its chain.
	var wc := Vector3(1.65, 0, -1.5)
	m._solid(room, Vector3(0.45, 0.45, 0.6), wc + Vector3(0, 0.225, 0))
	D.cyl(room, 0.13, 0.3, wc + Vector3(0, 0.15, 0), enamel, 8, 0.2)
	D.cyl(room, 0.22, 0.08, wc + Vector3(-0.02, 0.36, 0), D.mat("wood"), 10)
	D.cyl(room, 0.04, 1.2, wc + Vector3(0.18, 1.0, 0), enamel, 6)
	D.box(room, Vector3(0.2, 0.3, 0.4), Vector3(1.85, 1.9, -1.5), D.mat("wood_dark"))
	D.box(room, Vector3(0.01, 0.6, 0.01), Vector3(1.75, 1.45, -1.32), D.mat("iron"))
	if drawn:
		# A bath drawn and still warm, the water green. Nobody in it.
		P.bottle(room, tub + Vector3(0.95, 0.6, 0.3), true)
		m._light(room, tub + Vector3(0, 1.0, 0), TONIC, 0.6, 4.0, true)
		m._light(room, Vector3(0, 3.2, 0), DIM, 0.5, 6.0)
	else:
		D.box(room, Vector3(0.5, 0.02, 0.8), Vector3(-0.3, 0.01, 0.2), D.mat("linen"), Vector3(0, 0.3, 0))
		m._light(room, Vector3(0, 3.2, 0), COOL, 0.9, 6.0)
	m.tpl_mark(c, "sink", sink + Vector3(0, 0.93, 0))
	m.tpl_mark(c, "floor", Vector3(-1.3, 0.06, 0.6))


## Two wardrobes, a dressing table and a mirror. The good robes for Vespers hang here.
static func build_dressing_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	for sx: int in [-1, 1]:
		m._solid(room, Vector3(0.6, 2.2, 1.6), Vector3(sx * 1.65, 1.1, -0.8))
		P.cabinet(room, Vector3(sx * 1.65, 1.1, -0.8), Vector3(0.6, 2.2, 1.6), Vector3(-sx, 0, 0))
	m._table(room, Vector3(0, 0, -2.1), Vector3(1.2, 0.75, 0.5), "wood_dark")
	D.box(room, Vector3(0.8, 1.0, 0.03), Vector3(0, 1.55, -2.47), D.flat(Color(0.5, 0.55, 0.58), 0.15))
	D.box(room, Vector3(0.9, 1.1, 0.02), Vector3(0, 1.55, -2.485), D.mat("gold"))
	m._chair(room, Vector3(0, 0, -1.4), 0.0, "velvet")
	if v == "hung":
		for sx: int in [-1, 1]:
			D.box(room, Vector3(0.5, 0.3, 0.5), Vector3(sx * 1.65, 2.37, -0.8), D.mat("cardboard"))
		P.candle(room, Vector3(-0.4, 0.75, -2.15), 0.25)
		m._light(room, Vector3(0, 3.2, -0.3), WARM, 0.9, 6.0)
	else:
		# Wardrobes standing open, robes pulled out and heaped on the floor.
		for sx: int in [-1, 1]:
			D.box(room, Vector3(0.75, 2.0, 0.03), Vector3(sx * 1.05, 1.1, -0.2), D.mat("wood_dark"), Vector3(0, sx * 0.9, 0))
		for i in 3:
			D.box(room, Vector3(0.8, 0.12, 0.5), Vector3(-0.5 + i * 0.5, 0.06 + i * 0.05, 0.6), D.mat("velvet" if i != 1 else "linen"), Vector3(0, i * 0.7, 0))
		m._light(room, Vector3(0, 3.2, -0.3), DIM, 0.6, 6.0, true)
	m.tpl_mark(c, "dressing_table", Vector3(0.35, 0.78, -2.1))
	m.tpl_mark(c, "floor", Vector3(0.0, 0.06, 1.3))
	m.tpl_mark(c, "corner", Vector3(-1.5, 0.06, 1.8))


## A sewing machine, a dress form, bolts of cloth for the members' plain grey habits.
static func build_sewing_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var t := Vector3(-1.2, 0, -1.8)
	m._table(room, t, Vector3(1.4, 0.8, 0.7), "wood")
	D.box(room, Vector3(0.45, 0.25, 0.22), t + Vector3(-0.3, 0.925, 0), D.mat("plastic_black"))
	D.cyl(room, 0.09, 0.03, t + Vector3(-0.08, 0.95, 0.12), D.mat("steel"), 8, -1.0, Vector3(PI / 2, 0, 0))
	m._chair(room, t + Vector3(0, 0, 0.7), 0.0, "wood")
	var form := Vector3(1.0, 0, -1.6)
	m._solid(room, Vector3(0.5, 1.6, 0.5), form + Vector3(0, 0.8, 0))
	# A dressmaker's form: a turned foot, a pole, hips, a waist, shoulders and a wooden neck cap.
	# (It was a hair-thin pole under one linen drum, and read as a white cylinder in mid-air.)
	D.cyl(room, 0.22, 0.05, form + Vector3(0, 0.025, 0), D.mat("wood_dark"), 8, 0.1)
	D.cyl(room, 0.035, 0.9, form + Vector3(0, 0.5, 0), D.mat("wood_dark"), 6)
	D.cyl(room, 0.19, 0.22, form + Vector3(0, 1.0, 0), D.mat("linen"), 8, 0.13)
	D.cyl(room, 0.13, 0.36, form + Vector3(0, 1.29, 0), D.mat("linen"), 8, 0.21)
	D.cyl(room, 0.21, 0.06, form + Vector3(0, 1.5, 0), D.mat("linen"), 8, 0.08)
	D.cyl(room, 0.06, 0.08, form + Vector3(0, 1.57, 0), D.mat("wood_dark"), 6)
	var sh := Vector3(-2.2, 1.0, 0.3)
	m._solid(room, Vector3(0.5, 2.0, 1.4), sh)
	D.box(room, Vector3(0.05, 2.0, 1.4), sh + Vector3(-0.22, 0, 0), D.mat("wood_dark"))
	var cloth := ["linen", "velvet", "blanket", "ticking"]
	for j in 3:
		D.box(room, Vector3(0.5, 0.03, 1.4), sh + Vector3(0, -0.6 + j * 0.65, 0), D.mat("wood_dark"))
		for i in 4:
			D.cyl(room, 0.09, 0.45, sh + Vector3(0, -0.5 + j * 0.65, -0.5 + i * 0.33), D.mat(cloth[(i + j) % 4]), 6, -1.0, Vector3(0, 0, PI / 2))
	if v == "stitched":
		D.box(room, Vector3(0.6, 0.02, 0.4), t + Vector3(0.3, 0.81, 0), D.mat("linen"))
		m._light(room, Vector3(-0.6, 3.2, -0.8), WARM, 1.0, 6.0)
	else:
		# The work torn out and thrown down; pins and grey cloth across the floor.
		for i in 3:
			D.box(room, Vector3(0.9, 0.03, 0.6), Vector3(0.2 + i * 0.4, 0.015, 0.6 - i * 0.4), D.mat("linen" if i % 2 else "ticking"), Vector3(0, i * 0.9, 0))
		D.box(room, Vector3(0.36, 0.5, 0.02), form + Vector3(0, 1.2, 0.19), D.flat(Color(0.2, 0.2, 0.2)))
		m._light(room, Vector3(-0.6, 3.2, -0.8), DIM, 0.6, 6.0, true)
	m.tpl_mark(c, "table", t + Vector3(0.4, 0.83, 0))
	m.tpl_mark(c, "shelf", Vector3(-1.6, 0.06, 0.3))
	m.tpl_mark(c, "floor", Vector3(1.6, 0.06, -0.4))


# ================================================================ the attic

## Under the roof: rafters, a chimney stack, trunks and furniture under dust sheets.
static func build_attic(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	for i in 5:
		D.box(room, Vector3(0.2, 0.25, 8.0), Vector3(-4.0 + i * 2.0, 3.45, 0), D.mat("wood_old"))
	D.box(room, Vector3(10.0, 0.25, 0.2), Vector3(0, 3.2, -1.5), D.mat("wood_old"))
	D.decal(room, Vector2(0.7, 0.7), Vector3(0, 2.4, -3.96), D.flat(Color(0.25, 0.3, 0.45), 0.4))
	var chimney := Vector3(3.0, 0, -2.5)
	m._solid(room, Vector3(0.8, 3.6, 0.8), chimney + Vector3(0, 1.8, 0))
	D.box(room, Vector3(0.8, 3.6, 0.8), chimney + Vector3(0, 1.8, 0), D.mat("stone_dark"))
	var trunk := Vector3(-2.5, 0, -3.4)
	m._solid(room, Vector3(1.0, 0.7, 0.6), trunk + Vector3(0, 0.35, 0))
	D.box(room, Vector3(1.0, 0.7, 0.6), trunk + Vector3(0, 0.35, 0), D.mat("wood_old"))
	for sx: int in [-1, 1]:
		D.box(room, Vector3(0.05, 0.72, 0.62), trunk + Vector3(sx * 0.3, 0.35, 0), D.mat("brass"))
	m._solid(room, Vector3(1.2, 0.6, 0.7), Vector3(0.0, 0.3, -3.4))
	P.crate(room, Vector3(0.0, 0.3, -3.4), Vector3(1.2, 0.6, 0.7), "crate")
	m._solid(room, Vector3(0.8, 1.8, 0.4), Vector3(-3.8, 0.9, -2.6))
	D.box(room, Vector3(0.85, 1.85, 0.45), Vector3(-3.8, 0.9, -2.6), D.mat("linen"))
	var rh := Vector3(2.5, 0, 1.2)
	m._solid(room, Vector3(0.4, 0.8, 1.0), rh + Vector3(0, 0.4, 0))
	D.box(room, Vector3(0.25, 0.3, 0.7), rh + Vector3(0, 0.55, 0), D.mat("painted_cream"))
	D.box(room, Vector3(0.2, 0.35, 0.2), rh + Vector3(0, 0.8, -0.4), D.mat("painted_cream"), Vector3(0.4, 0, 0))
	D.box(room, Vector3(0.06, 0.06, 1.0), rh + Vector3(0, 0.05, 0), D.mat("wood_dark"))
	var sheeted := Vector3(-1.0, 0, -1.0)
	m._solid(room, Vector3(1.4, 1.0, 0.9), sheeted + Vector3(0, 0.5, 0))
	if v == "sheeted":
		D.box(room, Vector3(1.45, 1.0, 0.95), sheeted + Vector3(0, 0.5, 0), D.mat("linen"))
		m._light(room, Vector3(-1.0, 3.1, 0.0), DIM, 0.7, 8.0)
		m._light(room, Vector3(2.0, 3.1, 1.5), DIM, 0.5, 6.0, true)
	else:
		# The sheet pulled off a sofa, the trunk lid up, a candle burning on the boards.
		P.sofa(room, sheeted + Vector3(0, 0.5, 0), Vector3(1.4, 1.0, 0.9), Vector3(0, 0, 1), "velvet")
		D.box(room, Vector3(1.2, 0.03, 0.9), Vector3(-0.6, 0.015, 0.2), D.mat("linen"), Vector3(0, 0.3, 0))
		D.box(room, Vector3(1.0, 0.05, 0.6), trunk + Vector3(0, 0.95, -0.2), D.mat("wood_old"), Vector3(-1.1, 0, 0))
		P.candle(room, Vector3(0.8, 0.0, -0.4), 0.2)
		P.papers(room, Vector3(1.1, 0.02, -0.1), 0.6, "note")
		m._light(room, Vector3(0.8, 0.4, -0.4), WARM, 0.8, 5.0, true)
		m._light(room, Vector3(-1.0, 3.1, 0.0), DIM, 0.4, 8.0)
	m.tpl_mark(c, "trunk", trunk + Vector3(0.2, 0.73, 0))
	m.tpl_mark(c, "sheeted", sheeted + Vector3(0.3, 1.03, 0))
	m.tpl_mark(c, "floor", Vector3(3.8, 0.06, 2.8))
	m.tpl_stand(c, Vector3(0.5, 0, 1.0), PI)
	m.tpl_stand(c, Vector3(-3.0, 0, 1.8), PI / 2)


## A low room under the eaves: crates of tonic waiting to go down, racks of the house's old things.
static func build_attic_storage(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	D.box(room, Vector3(0.2, 0.25, 4.0), Vector3(-1.2, 3.45, 0), D.mat("wood_old"))
	D.box(room, Vector3(0.2, 0.25, 4.0), Vector3(1.2, 3.45, 0), D.mat("wood_old"))
	var crates := Vector3(-1.4, 0, -1.4)
	m._solid(room, Vector3(1.2, 0.7, 0.8), crates + Vector3(0, 0.35, 0))
	P.crate(room, crates + Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 0.8), "crate_tonic")
	var rack := Vector3(1.3, 0, -1.6)
	m._solid(room, Vector3(1.6, 1.5, 0.6), rack + Vector3(0, 0.75, 0))
	P.rack(room, rack + Vector3(0, 0.75, 0), Vector3(1.6, 1.5, 0.6))
	if v == "stacked":
		m._solid(room, Vector3(0.6, 0.5, 0.6), Vector3(-1.75, 0.95, -1.4))
		P.crate(room, Vector3(-1.75, 0.95, -1.4), Vector3(0.6, 0.5, 0.6), "crate")
		m._light(room, Vector3(0, 3.1, -0.3), DIM, 0.8, 6.0)
	else:
		# Prised open: lids on the floor, straw everywhere, the bottles gone.
		D.box(room, Vector3(1.2, 0.04, 0.8), Vector3(-0.6, 0.03, 0.2), D.mat("crate"), Vector3(0, 0.5, 0))
		D.decal(room, Vector2(1.8, 1.2), Vector3(-0.4, 0.014, -0.2), D.flat(Color(0.55, 0.45, 0.22)), Vector3(-PI / 2, 0.3, 0))
		P.bottle(room, Vector3(0.4, 0.0, 0.5), false)
		m._light(room, Vector3(0, 3.1, -0.3), DIM, 0.6, 6.0, true)
	m.tpl_mark(c, "crate", crates + Vector3(0.4, 0.73, 0))
	m.tpl_mark(c, "rack", rack + Vector3(0, 1.53, 0))
	m.tpl_mark(c, "floor", Vector3(1.6, 0.06, 0.4))


# ================================================================ below stairs

## The house's iron heart. A boiler, a coal heap, pipes running off into the walls.
static func build_boiler_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var b := Vector3(1.5, 0, -1.6)
	m._solid(room, Vector3(1.8, 2.4, 1.8), b + Vector3(0, 1.2, 0))
	D.box(room, Vector3(1.8, 0.3, 1.8), b + Vector3(0, 0.15, 0), D.mat("stone_dark"))
	D.cyl(room, 0.85, 2.1, b + Vector3(0, 1.35, 0), D.mat("iron"), 8)
	D.box(room, Vector3(0.5, 0.4, 0.04), b + Vector3(0, 0.6, 0.86), D.mat("steel_dark"))
	D.cyl(room, 0.12, 0.04, b + Vector3(-0.4, 1.6, 0.85), D.flat(Color(0.85, 0.82, 0.7), 0.3), 8, -1.0, Vector3(PI / 2, 0, 0))
	D.box(room, Vector3(0.18, 1.2, 0.18), b + Vector3(0, 3.0, 0), D.mat("steel_dark"))
	D.box(room, Vector3(5.0, 0.14, 0.14), Vector3(-1.0, 3.3, -1.6), D.mat("steel_dark"))
	D.box(room, Vector3(0.14, 0.14, 4.0), Vector3(-3.3, 3.1, 1.0), D.mat("steel_dark"))
	var coal := Vector3(-2.4, 0, -2.5)
	m._solid(room, Vector3(1.4, 0.6, 1.2), coal + Vector3(0, 0.3, 0))
	PL.coal_heap(room, coal, Vector3(1.4, 0.65, 1.2), 3)
	D.box(room, Vector3(0.06, 1.1, 0.04), coal + Vector3(0.75, 0.55, 0.7), D.mat("wood_old"), Vector3(0, 0, 0.3))
	m._table(room, Vector3(2.8, 0, 2.0), Vector3(0.6, 0.9, 1.2), "wood")
	P.sign(room, Vector3(-3.47, 1.8, -1.6), "sign_staff", 0.3, Vector3(1, 0, 0))
	if v == "stoked":
		D.box(room, Vector3(0.4, 0.3, 0.02), b + Vector3(0, 0.6, 0.885), D.flat(Color(1.0, 0.45, 0.12), 2.0))
		m._light(room, b + Vector3(0, 0.6, 1.3), FIRE, 1.4, 6.0, true)
		m._light(room, Vector3(-1.0, 3.1, 1.0), DIM, 0.5, 7.0)
	else:
		# Gone cold. A pipe drips into a black puddle.
		D.decal(room, Vector2(1.4, 1.0), Vector3(-1.0, 0.014, 1.4), D.flat(Color(0.05, 0.06, 0.06)), Vector3(-PI / 2, 0.4, 0))
		D.box(room, Vector3(0.6, 0.02, 0.4), Vector3(2.7, 0.92, 1.8), D.mat("paper"))
		m._light(room, Vector3(-0.5, 3.1, 0.5), DIM, 0.7, 7.0, true)
	m.tpl_mark(c, "coal", Vector3(-1.3, 0.06, -2.6))
	m.tpl_mark(c, "bench", Vector3(2.8, 0.93, 2.2))
	m.tpl_stand(c, Vector3(-1.0, 0, 1.0), PI)
	m.tpl_stand(c, Vector3(0.0, 0, -0.2), PI / 2)


## Racks along both walls. Half the bottles are wine. The other half glow.
static func build_wine_cellar(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var wine := D.mat("tonic", Vector2.ONE, Color(0.30, 0.26, 0.24))
	var tonic := D.mat("tonic", Vector2.ONE, Color.WHITE, 0.35)
	var foil := [D.mat("wax_red"), D.mat("brass"), D.flat(Color(0.12, 0.10, 0.09))]
	for sx: int in [-1, 1]:
		var r := Vector3(sx * 2.65, 1.1, 0.0)
		m._solid(room, Vector3(0.6, 2.2, 4.0), r)
		D.box(room, Vector3(0.05, 2.2, 4.0), r + Vector3(sx * 0.27, 0, 0), D.mat("wood_dark"))
		# Uprights and a cornice, so it reads as a rack and not a wall.
		for z in [-2.0, -1.0, 0.0, 1.0, 2.0]:
			D.box(room, Vector3(0.6, 2.2, 0.06), r + Vector3(0, 0, z), D.mat("wood_dark"))
		D.box(room, Vector3(0.68, 0.08, 4.1), r + Vector3(0, 1.12, 0), D.mat("wood_dark"))
		for j in 5:
			D.box(room, Vector3(0.6, 0.04, 4.0), r + Vector3(0, -1.0 + j * 0.48, 0), D.mat("wood_dark"))
			for i in 8:
				if v == "broken" and sx == 1 and j > 1 and i > 2 and i < 6:
					continue
				var glow := (i * 3 + j + sx) % 7 == 0
				var base := r + Vector3(sx * 0.06, -0.94 + j * 0.48, -1.75 + i * 0.5)
				for k in 2:
					PL.bottle_lying(room, base + Vector3(0, k * 0.085, (k - 0.5) * 0.1), Vector3(-sx, 0, 0), tonic if glow and k == 0 else wine, foil[(i + j * 2 + k) % 3])
	var cradle := Vector3(0, 0, -0.6)
	m._solid(room, Vector3(1.0, 0.9, 2.2), cradle + Vector3(0, 0.45, 0))
	D.box(room, Vector3(1.0, 0.12, 2.2), cradle + Vector3(0, 0.06, 0), D.mat("wood_old"))
	for z in [-0.55, 0.55]:
		for sx2 in [-1, 1]:
			D.box(room, Vector3(0.18, 0.2, 0.9), cradle + Vector3(sx2 * 0.34, 0.2, z), D.mat("wood_old"), Vector3(0, 0, sx2 * 0.5))
		PL.barrel(room, cradle + Vector3(0, 0.55, z), 0.42, 1.0, z > 0)
	if v == "racked":
		m._light(room, Vector3(0, 3.2, -1.5), DIM, 0.8, 7.0)
		m._light(room, Vector3(0, 3.2, 2.2), DIM, 0.7, 7.0)
	else:
		# Smashed: bottles off the east rack, glass everywhere and a stain spreading under it.
		PL.spill(room, Vector3(1.55, 0, 0.1), 0.75, 11, 0.4)
		PL.spill(room, Vector3(1.2, 0, 1.1), 0.4, 12, 0.3)
		var glass := D.mat("tonic", Vector2.ONE, Color(0.45, 0.5, 0.45), 0.2)
		for i in 9:
			D.box(room, Vector3(0.07, 0.012, 0.05), Vector3(1.3 + cos(i * 2.3) * 0.6, 0.02, 0.2 + sin(i * 1.7) * 0.9), glass, Vector3(0.2, i, 0.1))
		for i in 3:
			PL.bottle_lying(room, Vector3(1.6 - i * 0.35, 0.04, -0.5 + i * 0.6), Vector3(cos(i * 2.1), 0, sin(i * 2.1)), wine, foil[i])
		m._light(room, Vector3(0, 3.2, 0.5), DIM, 0.6, 8.0, true)
		m._light(room, Vector3(1.5, 0.3, 0.2), TONIC, 0.4, 3.0)
	m.tpl_mark(c, "barrel", cradle + Vector3(0, 0.93, 0.3))
	m.tpl_mark(c, "floor", Vector3(1.6, 0.06, -3.0))
	m.tpl_mark(c, "doorway", Vector3(-1.6, 0.06, 2.8))


# ================================================================ connector and safe room

## A cupboard of a room with the house's only outside line. A list of benefactors' numbers on the wall.
static func build_telephone_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var t := Vector3(1.15, 0, 0.0)
	m._table(room, t, Vector3(0.5, 0.8, 0.5), "wood_dark")
	var black := D.mat("plastic_black")
	D.box(room, Vector3(0.22, 0.1, 0.18), t + Vector3(0, 0.85, -0.05), black)
	D.cyl(room, 0.05, 0.02, t + Vector3(0, 0.91, -0.02), D.flat(Color(0.85, 0.82, 0.7)), 8)
	m._chair(room, Vector3(-1.0, 0, 0.0), PI / 2, "wood")
	P.picture(room, Vector3(1.47, 1.7, 0.0), Vector2(0.5, 0.7), "note", Vector3(-1, 0, 0), "wood_dark")
	P.W.plate(room, Vector3(-1.47, 2.0, -1.0), Vector3(1, 0, 0), ["OUTSIDE", "LINE"], 0.03, "brass", Vector2.ZERO, Vector2i(2, 2), true)
	if v == "receiver_on":
		D.box(room, Vector3(0.24, 0.05, 0.06), t + Vector3(0, 0.94, -0.1), black)
		P.papers(room, t + Vector3(0, 0.8, 0.14), 0.2)
		m._light(room, Vector3(0, 3.2, 0), WARM, 0.9, 5.0)
	else:
		# Off the hook, the receiver swinging on its cord. Something on the line, very faint.
		D.box(room, Vector3(0.06, 0.24, 0.05), t + Vector3(-0.3, 0.45, 0.1), black, Vector3(0, 0, 0.2))
		D.box(room, Vector3(0.01, 0.35, 0.01), t + Vector3(-0.27, 0.68, 0.05), black)
		m._light(room, Vector3(0, 3.2, 0), DIM, 0.6, 5.0, true)
	m.tpl_mark(c, "table", t + Vector3(0, 0.83, 0.14))
	m.tpl_mark(c, "floor", Vector3(-0.9, 0.06, 1.2))


## Where benefactors are received: armchairs, a decanter of tonic, a typewriter for their letters.
## A safe room: the typewriter works.
static func build_benefactors_parlor(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var east := v == "east_desk"
	var desk := Vector3(2.2, 0, -0.5) if east else Vector3(1.2, 0, -2.2)
	var front := Vector3(-1, 0, 0) if east else Vector3(0, 0, 1)
	var size := Vector3(0.8, 0.8, 1.4) if east else Vector3(1.4, 0.8, 0.8)
	m._table(room, desk, size, "wood_dark")
	m._chair(room, desk + front * 0.75, D.yaw_to(-front), "velvet")
	P.typewriter(room, desk + Vector3(0, 0.8, 0), front)
	m._desk_lamp(room, desk + Vector3(0, 0.8, 0) - front * 0.2 + Vector3(front.z, 0, -front.x) * 0.45)
	m._floor_decal(room, Vector2(2.4, 1.8), Vector3(-0.8, 0, -1.0), "rug")
	for ac: Vector3 in [Vector3(-1.4, 0.45, -1.6), Vector3(-0.2, 0.45, -1.9)]:
		m._solid(room, Vector3(0.9, 0.8, 0.9), Vector3(ac.x, 0.4, ac.z))
		P.armchair(room, ac, Vector3(0, 0, 1), "leather_green")
	var low := Vector3(-0.8, 0, -0.7)
	m._table(room, low, Vector3(0.6, 0.45, 0.6), "wood_dark")
	P.bottle(room, low + Vector3(0.15, 0.45, 0.1), true)
	P.mug(room, low + Vector3(-0.15, 0.45, -0.1))
	P.picture(room, Vector3(-1.0, 2.2, -2.97), Vector2(0.8, 1.0), "portrait", Vector3(0, 0, 1))
	P.picture(room, Vector3(2.97, 2.2, 1.6), Vector2(0.9, 0.6), "painting_b", Vector3(-1, 0, 0))
	P.clock(room, Vector3(-2.97, 2.8, -1.6), Vector3(1, 0, 0))
	m._light(room, desk + Vector3(0, 2.0, 0) + front * 0.4, WARM, 1.5, 6.0)
	m._light(room, Vector3(-1.0, 3.2, 0.2), Color(1.0, 0.82, 0.6), 0.6, 7.0)
	m.tpl_mark(c, "desk", desk + Vector3(0, 0.83, 0) - front * 0.25 - Vector3(front.z, 0, -front.x) * 0.4)
	m.tpl_mark(c, "low_table", low + Vector3(0, 0.48, 0))
	var at: Vector3 = (room.global_position as Vector3) + desk + front * 0.6
	m._add_interactable(
		func() -> Vector3: return at,
		1.3,
		func() -> String: return "Use typewriter",
		m._save_prompt)
	# The item box against the east wall: in the corner past the desk, or beside it
	m.add_item_box(room, Vector3(2.7, 0, -2.2) if east else Vector3(2.7, 0, -0.9), Vector3(-1, 0, 0))

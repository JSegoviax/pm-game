extends RefCounted
## Random rooms of the Lab's lower level, where the Quiet Hour tests its tonic on sleeping subjects.
## The format is described in regions.gd. Keep furniture at least 1.6 m clear of every socket,
## used or not, so whichever doors tonight's plan opens can be walked through.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/dressing.gd")

const FLUO := Color(0.82, 0.92, 0.9)
const COLD := Color(0.62, 0.75, 0.95)
const TONIC := Color(0.55, 1.0, 0.6)
const WARM := Color(1.0, 0.8, 0.55)
const RED := Color(1.0, 0.25, 0.18)

const TEMPLATES := [
	{"id": "observation_cells", "name": "Observation Cells", "region": "lab", "tags": ["combat"],
		"size": Vector2(10, 6), "floor": "floor_lab", "wall": "wall_lab", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(-4.94, 0, 1.0), Vector3(4.94, 0, 1.0), Vector3(0, 0, 2.94)],
		"variants": ["glass", "bars"], "build": "build_observation_cells"},
	{"id": "sleep_lab", "name": "Sleep Lab", "region": "lab", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_infirmary", "wall": "wall_infirmary", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, -3.94), Vector3(0, 0, 3.94), Vector3(-3.94, 0, 0.0)],
		"variants": ["dosing", "emptied"], "build": "build_sleep_lab"},
	{"id": "records_vault", "name": "Records Vault", "region": "lab", "tags": ["storage"],
		"size": Vector2(6, 6), "floor": "floor_monitor", "wall": "wall_monitor", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 2.94), Vector3(2.94, 0, 0.8)],
		"variants": ["filed", "rifled"], "build": "build_records_vault"},
	{"id": "pharmacy", "name": "Pharmacy", "region": "lab", "tags": ["garden"],
		"size": Vector2(7, 6), "floor": "floor_infirmary", "wall": "wall_infirmary", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 2.94), Vector3(-3.44, 0, 0.5)],
		"variants": ["stocked", "looted"], "build": "build_pharmacy"},
	{"id": "scrub_room", "name": "Scrub Room", "region": "lab", "tags": [],
		"size": Vector2(4, 6), "floor": "floor_lab", "wall": "wall_infirmary", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, -2.94), Vector3(0, 0, 2.94)],
		"variants": ["clean", "flooded"], "build": "build_scrub_room"},
	{"id": "operating_theater", "name": "Operating Theater", "region": "lab", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_lab", "wall": "wall_lab", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-3.94, 0, 1.5), Vector3(3.94, 0, 1.5)],
		"variants": ["prepared", "abandoned"], "build": "build_operating_theater"},
	{"id": "recovery_ward", "name": "Recovery Ward", "region": "lab", "tags": ["combat"],
		"size": Vector2(10, 6), "floor": "floor_infirmary", "wall": "wall_infirmary", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(-4.94, 0, 1.2), Vector3(4.94, 0, 1.2), Vector3(0, 0, 2.94)],
		"variants": ["curtained", "stripped"], "build": "build_recovery_ward"},
	{"id": "generator_room", "name": "Generator Room", "region": "lab", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-3.94, 0, 1.0), Vector3(3.94, 0, -1.5)],
		"variants": ["running", "failed"], "build": "build_generator_room"},
	{"id": "pump_room", "name": "Pump Room", "region": "lab", "tags": ["combat"],
		"size": Vector2(6, 9), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, -4.44), Vector3(0, 0, 4.44), Vector3(2.94, 0, 0.0)],
		"variants": ["flowing", "drained"], "build": "build_pump_room"},
	{"id": "incinerator", "name": "Incinerator", "region": "lab", "tags": ["dead_end"],
		"size": Vector2(5, 5), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 2.44)],
		"variants": ["burning", "cold"], "build": "build_incinerator"},
	{"id": "specimen_store", "name": "Specimen Store", "region": "lab", "tags": ["storage", "dead_end"],
		"size": Vector2(5, 6), "floor": "floor_cold", "wall": "wall_cold", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 2.94)],
		"variants": ["catalogued", "smashed"], "build": "build_specimen_store"},
	{"id": "security_office", "name": "Security Office", "region": "lab", "tags": ["safe"],
		"size": Vector2(5, 5), "floor": "floor_monitor", "wall": "wall_monitor", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 2.44), Vector3(2.44, 0, 0.0)],
		"variants": ["monitor_wall", "night_shift"], "build": "build_security_office"},
	{"id": "isolation_cell", "name": "Isolation Cell", "region": "lab", "tags": ["dead_end"],
		"size": Vector2(4, 4), "floor": "floor_infirmary", "wall": "wall_infirmary", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 1.94)],
		"variants": ["restrained", "empty"], "build": "build_isolation_cell"},
	{"id": "files_annex", "name": "Files Annex", "region": "lab", "tags": ["storage"],
		"size": Vector2(4, 8), "floor": "floor_monitor", "wall": "wall_lab", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, -3.94), Vector3(-1.94, 0, 2.0)],
		"variants": ["archived", "purged"], "build": "build_files_annex"},
]


## Observation glass: see-through, a little green.
static func _glass() -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.6, 0.78, 0.72, 0.22)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.3
	g.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	g.set_meta("base_color", Color(0.6, 0.78, 0.72))
	return g


## Three cells along the north wall, watched from a clipboard desk. The subjects are asleep.
static func build_observation_cells(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# The cell front is one wall you can't pass; the cells themselves are only looked into.
	m._solid(room, Vector3(10.0, 2.6, 0.12), Vector3(0, 1.3, -1.5))
	D.box(room, Vector3(10.0, 1.0, 0.14), Vector3(0, 3.1, -1.5), D.mat("steel_dark"))
	for x: float in [-1.667, 1.667]:
		D.box(room, Vector3(0.1, 3.6, 1.5), Vector3(x, 1.8, -2.25), D.mat("wall_lab"))
	for i in 3:
		var cx := -3.33 + i * 3.33
		P.bench(room, Vector3(cx, 0, -2.6), Vector3(1.8, 0.45, 0.6), "steel")
		D.box(room, Vector3(1.6, 0.08, 0.5), Vector3(cx, 0.49, -2.6), D.mat("sheet_lab"))
		P.sign(room, Vector3(cx, 3.1, -1.42), "sign_trial", 0.3, Vector3(0, 0, 1))
	if v == "glass":
		D.box(room, Vector3(10.0, 2.6, 0.04), Vector3(0, 1.3, -1.5), _glass())
		for x: float in [-4.95, -1.667, 1.667, 4.95]:
			D.box(room, Vector3(0.1, 2.6, 0.14), Vector3(x, 1.3, -1.5), D.mat("steel"))
		# a subject lies on the middle bench under a drip
		D.box(room, Vector3(1.3, 0.2, 0.4), Vector3(0, 0.63, -2.6), D.mat("blanket"))
		P.drip(room, Vector3(0.9, 0, -2.2))
		m._light(room, Vector3(0, 2.4, -2.4), TONIC, 0.5, 4.0)
		m._light(room, Vector3(0, 3.2, 1.0), FLUO, 1.1, 9.0)
	else:
		for i in 40:
			D.box(room, Vector3(0.04, 2.6, 0.04), Vector3(-4.88 + i * 0.25, 1.3, -1.5), D.mat("iron"))
		D.box(room, Vector3(10.0, 0.06, 0.06), Vector3(0, 1.1, -1.5), D.mat("iron"))
		m._light(room, Vector3(-2.5, 3.2, 0.8), FLUO, 0.8, 7.0, true)
		m._light(room, Vector3(3.3, 2.3, -2.4), TONIC, 0.3, 3.0, true)
	var desk := Vector3(-2.6, 0, 1.8)
	m._table(room, desk, Vector3(1.4, 0.8, 0.6), "steel")
	m._chair(room, desk + Vector3(0, 0, 0.7), D.yaw_to(Vector3(0, 0, -1)), "steel", v == "bars")
	P.papers(room, desk + Vector3(-0.3, 0.8, 0), 0.2, "chart")
	P.clock(room, Vector3(0, 2.6, 2.97), Vector3(0, 0, -1))
	m.tpl_mark(c, "desk", desk + Vector3(0.35, 0.83, 0.0))
	m.tpl_mark(c, "floor", Vector3(3.2, 0.06, 2.1))
	m.tpl_stand(c, Vector3(1.4, 0, 0.0), PI)
	m.tpl_stand(c, Vector3(-1.0, 0, -0.6), 0.0)


## Hospital beds in rows, a bag of tonic dripping into every arm. Nobody here wakes up.
static func build_sleep_lab(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var beds := [Vector3(2.8, 0, -2.4), Vector3(2.8, 0, 0.0), Vector3(2.8, 0, 2.4)]
	if v == "dosing":
		beds.append_array([Vector3(-2.8, 0, -2.6), Vector3(-2.8, 0, 2.6)])
	for b: Vector3 in beds:
		m._bed(room, b, "hospital")
		var side := -0.7 if b.x > 0 else 0.7
		if v == "dosing":
			P.drip(room, b + Vector3(side, 0, -0.75))
			D.box(room, Vector3(0.5, 0.18, 1.1), b + Vector3(0, 0.68, 0.15), D.mat("blanket"))
		else:
			# the stand knocked over, the bag split on the floor
			D.box(room, Vector3(0.03, 0.03, 1.8), b + Vector3(side, 0.03, 0.2), D.mat("steel"), Vector3(0, 0.4, 0))
			m._floor_decal(room, Vector2(0.5, 0.4), b + Vector3(side, 0, 1.1), "tonic")
	P.sign(room, Vector3(3.97, 2.5, -1.2), "sign_trial", 0.4, Vector3(-1, 0, 0))
	P.speaker(room, Vector3(-3.8, 2.9, -1.4), Vector3(1, 0, 0))
	if v == "dosing":
		m._light(room, Vector3(0, 3.2, -2.0), FLUO.lerp(TONIC, 0.4), 0.8, 8.0)
		m._light(room, Vector3(0, 3.2, 2.0), FLUO.lerp(TONIC, 0.4), 0.7, 8.0)
		m.tpl_mark(c, "bed", Vector3(2.8, 0.63, -0.5))
	else:
		m._light(room, Vector3(0, 3.2, 0.0), FLUO, 1.0, 9.0, true)
		m._chair(room, Vector3(-2.0, 0, -1.8), 0.6, "steel", true)
		for i in 4:
			P.papers(room, Vector3(-1.6 + i * 0.4, 0.0, 1.6 - i * 0.5), i * 0.8, "chart")
		m.tpl_mark(c, "bed", Vector3(2.8, 0.63, 2.2))
	m.tpl_mark(c, "floor", Vector3(-1.0, 0.06, -3.0))
	m.tpl_stand(c, Vector3(0.0, 0, 0.0), PI / 2)
	m.tpl_stand(c, Vector3(-1.4, 0, 1.6), 0.0)


## Green filing cabinets along two walls: every subject's file, by date of first dose.
static func build_records_vault(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._solid(room, Vector3(4.0, 1.3, 0.6), Vector3(-0.5, 0.65, -2.7))
	P.filing(room, Vector3(-0.5, 0.65, -2.7), Vector3(4.0, 1.3, 0.6), Vector3(0, 0, 1))
	m._solid(room, Vector3(0.6, 1.3, 3.0), Vector3(-2.7, 0.65, 0.2))
	P.filing(room, Vector3(-2.7, 0.65, 0.2), Vector3(0.6, 1.3, 3.0), Vector3(1, 0, 0))
	var t := Vector3(0.4, 0, 0.2)
	m._table(room, t, Vector3(1.2, 0.8, 0.7), "steel")
	m._desk_lamp(room, t + Vector3(-0.4, 0.8, -0.15))
	if v == "rifled":
		# drawers hanging open, files across the floor
		for x: float in [-2.25, -0.75, 0.75]:
			D.box(room, Vector3(0.42, 0.26, 0.4), Vector3(x, 0.95, -2.2), D.mat("painted_green"))
		D.box(room, Vector3(0.4, 0.26, 0.42), Vector3(-2.2, 0.4, -0.6), D.mat("painted_green"))
		for i in 5:
			P.papers(room, Vector3(-1.6 + i * 0.55, 0.0, -1.5 + (i % 2) * 0.6), i * 1.1)
		m._light(room, Vector3(0, 3.2, 0), FLUO, 0.8, 7.0, true)
	else:
		P.papers(room, t + Vector3(0.0, 0.8, 0.1), 0.1, "ledgers")
		m._light(room, Vector3(0, 3.2, 0), FLUO, 1.0, 7.0)
	P.sign(room, Vector3(2.97, 2.3, -1.6), "sign_staff", 0.3, Vector3(-1, 0, 0))
	m.tpl_mark(c, "key", t + Vector3(0.3, 0.83, 0.05))
	m.tpl_mark(c, "drawer", Vector3(-2.0, 1.33, -2.7))
	m.tpl_mark(c, "floor", Vector3(1.9, 0.06, -1.8))


## The Lab's dispensary: bandages, salts and sealed tonic behind a steel counter.
## Healing is kept here.
static func build_pharmacy(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# open steel shelving on the north wall, bottles on every board
	var sp := Vector3(0.5, 1.0, -2.775)
	m._solid(room, Vector3(5.0, 2.0, 0.45), sp)
	D.box(room, Vector3(5.0, 2.0, 0.03), sp + Vector3(0, 0, -0.21), D.mat("steel_dark"))
	for y: float in [0.3, 0.9, 1.5, 1.98]:
		D.box(room, Vector3(5.0, 0.03, 0.45), Vector3(sp.x, y, sp.z), D.mat("steel"))
	for x: float in [-1.98, 2.98]:
		D.box(room, Vector3(0.04, 2.0, 0.45), Vector3(x, 1.0, sp.z), D.mat("steel_dark"))
	var per := 7 if v == "stocked" else 3
	for y: float in [0.315, 0.915, 1.515]:
		for i in per:
			P.bottle(room, Vector3(-1.7 + i * (4.4 / per) + (0.3 if v != "stocked" and y > 1.0 else 0.0), y, sp.z + 0.05), v == "stocked")
	m._solid(room, Vector3(0.6, 2.0, 2.0), Vector3(3.2, 1.0, 0.3))
	P.cabinet(room, Vector3(3.2, 1.0, 0.3), Vector3(0.6, 2.0, 2.0), Vector3(-1, 0, 0), "painted_cream")
	var counter := Vector3(-0.5, 0, -0.6)
	m._table(room, counter, Vector3(2.0, 0.9, 0.6), "steel")
	P.sign(room, Vector3(-3.47, 2.4, -1.6), "label_tonic", 0.35, Vector3(1, 0, 0))
	if v == "stocked":
		D.box(room, Vector3(0.4, 0.12, 0.3), counter + Vector3(0.5, 0.96, 0.0), D.mat("sheet_lab"))
		P.bottle(room, counter + Vector3(-0.2, 0.9, 0.05))
		m._light(room, Vector3(0, 3.2, -0.5), FLUO, 1.2, 8.0)
		m.tpl_mark(c, "garden_counter", counter + Vector3(-0.6, 0.93, 0.0))
		m.tpl_mark(c, "garden_floor", Vector3(1.6, 0.06, 1.8))
	else:
		# swept off the shelves: broken glass and a green stain
		for i in 4:
			P.bottle(room, Vector3(-1.2 + i * 0.6, 0.0, -2.1 + (i % 2) * 0.3), false)
		m._floor_decal(room, Vector2(1.2, 0.8), Vector3(0.6, 0, -1.9), "tonic", 0.4)
		m._solid(room, Vector3(0.5, 0.9, 0.8), Vector3(1.6, 0.45, 1.4))
		P.cart(room, Vector3(1.6, 0, 1.4), Vector3(0.5, 0.9, 0.8))
		m._light(room, Vector3(0, 3.2, -0.5), FLUO, 0.9, 8.0, true)
		m.tpl_mark(c, "garden_cart", Vector3(1.6, 0.93, 1.6))
		m.tpl_mark(c, "garden_counter", counter + Vector3(0.6, 0.93, 0.0))
	m.tpl_mark(c, "cabinet", Vector3(2.5, 0.06, -0.4))


## Where the staff wash before a procedure: a long trough of taps and gowns on hooks.
static func build_scrub_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var sink := Vector3(-1.7, 0.45, 0.0)
	m._solid(room, Vector3(0.6, 0.9, 1.8), sink)
	D.box(room, Vector3(0.6, 0.9, 1.8), sink, D.mat("steel"))
	D.box(room, Vector3(0.45, 0.04, 1.6), sink + Vector3(0.0, 0.44, 0), D.flat(Color(0.18, 0.2, 0.2)))
	for z: float in [-0.5, 0.5]:
		D.box(room, Vector3(0.25, 0.04, 0.04), Vector3(-1.85, 1.1, z), D.mat("brass"))
		D.box(room, Vector3(0.04, 0.2, 0.04), Vector3(-1.75, 1.0, z), D.mat("brass"))
	D.box(room, Vector3(0.03, 0.7, 1.6), Vector3(-1.98, 1.65, 0), D.flat(Color(0.5, 0.56, 0.58), 0.1))
	P.sign(room, Vector3(-1.97, 2.62, 0), "sign_staff", 0.25, Vector3(1, 0, 0))
	var gowns := 3 if v == "clean" else 1
	for i in gowns:
		D.box(room, Vector3(0.05, 0.05, 0.05), Vector3(1.96, 1.9, -0.8 + i * 0.8), D.mat("steel"))
		D.box(room, Vector3(0.06, 1.0, 0.5), Vector3(1.92, 1.4, -0.8 + i * 0.8), D.mat("sheet_lab"))
	if v == "flooded":
		# a tap left running all night
		m._floor_decal(room, Vector2(2.6, 3.4), Vector3(-0.4, 0, 0.3), "floor_water")
		for i in 2:
			D.box(room, Vector3(0.5, 0.03, 0.9), Vector3(0.6 + i * 0.5, 0.015, -1.2 + i * 1.6), D.mat("sheet_lab"), Vector3(0, i * 0.9, 0))
		m._light(room, Vector3(0, 3.2, 0), FLUO, 0.8, 6.0, true)
	else:
		m._floor_decal(room, Vector2(0.4, 0.4), Vector3(0, 0, 0), "drain")
		m._light(room, Vector3(0, 3.2, 0), FLUO, 1.0, 6.0)
	m.tpl_mark(c, "sink", sink + Vector3(0.0, 0.48, 0.6))
	m.tpl_mark(c, "floor", Vector3(1.2, 0.06, -1.7))


## A steel table under a great round lamp; tiered benches above for the benefactors who watch.
static func build_operating_theater(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# viewing tiers along the north wall
	m._solid(room, Vector3(7.6, 0.45, 0.9), Vector3(0, 0.225, -3.0))
	D.box(room, Vector3(7.6, 0.45, 0.9), Vector3(0, 0.225, -3.0), D.mat("wood_dark"))
	m._solid(room, Vector3(7.6, 0.9, 0.5), Vector3(0, 0.45, -3.75))
	D.box(room, Vector3(7.6, 0.9, 0.5), Vector3(0, 0.45, -3.75), D.mat("wood_dark"))
	for x: float in [-3.6, -1.2, 1.2, 3.6]:
		D.box(room, Vector3(0.05, 0.9, 0.05), Vector3(x, 0.9, -2.58), D.mat("brass"))
	D.box(room, Vector3(7.4, 0.05, 0.06), Vector3(0, 1.35, -2.58), D.mat("brass"))
	var tbl := Vector3(0, 0, -0.4)
	m._solid(room, Vector3(0.9, 0.9, 2.0), tbl + Vector3(0, 0.45, 0))
	P.autopsy(room, tbl, Vector3(0.9, 0.9, 2.0))
	m._floor_decal(room, Vector2(0.4, 0.4), Vector3(0, 0, 1.0), "drain")
	var cart := Vector3(1.4, 0, -0.6)
	m._solid(room, Vector3(0.5, 0.9, 0.8), cart + Vector3(0, 0.45, 0))
	P.cart(room, cart, Vector3(0.5, 0.9, 0.8))
	# the lamp's dish
	D.cyl(room, 0.55, 0.18, Vector3(0, 3.05, -0.4), D.mat("steel"), 8, 0.3)
	D.box(room, Vector3(0.05, 0.4, 0.05), Vector3(0, 3.4, -0.4), D.mat("steel_dark"))
	if v == "prepared":
		D.box(room, Vector3(0.8, 0.04, 1.8), tbl + Vector3(0, 0.93, 0), D.mat("sheet_lab"))
		D.cyl(room, 0.45, 0.02, Vector3(0, 2.95, -0.4), D.flat(Color(1.0, 0.98, 0.9), 2.0), 8)
		m._light(room, Vector3(0, 2.9, -0.4), Color(1.0, 0.97, 0.9), 1.6, 6.0)
		m._light(room, Vector3(0, 3.2, 2.2), FLUO, 0.6, 7.0)
		P.bottle(room, cart + Vector3(0.0, 0.9, -0.25))
	else:
		m._light(room, Vector3(-2.0, 3.2, 1.5), FLUO, 0.7, 8.0, true)
		m._floor_decal(room, Vector2(0.9, 0.6), Vector3(-1.2, 0, 0.6), "tonic", 0.8)
		for i in 3:
			P.papers(room, Vector3(-2.5 + i * 0.9, 0.45, -3.0), i * 0.7, "chart")
	m.tpl_mark(c, "key", cart + Vector3(0.0, 0.93, 0.15))
	m.tpl_mark(c, "table", tbl + Vector3(0.15, 0.93, 0.6))
	m.tpl_stand(c, Vector3(-2.0, 0, 0.8), PI / 2)
	m.tpl_stand(c, Vector3(2.2, 0, 1.4), -PI / 2)


## Where subjects are brought after a dose, to sleep it off. A row of curtained beds.
static func build_recovery_ward(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var xs := [-3.4, -1.7, 0.0, 1.7, 3.4] if v == "curtained" else [-3.4, 0.0, 3.4]
	for x: float in xs:
		m._bed(room, Vector3(x, 0, -1.9), "hospital")
	# curtain rails between the beds
	D.box(room, Vector3(9.8, 0.04, 0.04), Vector3(0, 2.6, -0.8), D.mat("steel"))
	if v == "curtained":
		for x: float in [-2.55, -0.85, 0.85, 2.55]:
			D.box(room, Vector3(0.04, 0.04, 2.1), Vector3(x, 2.6, -1.95), D.mat("steel"))
			D.box(room, Vector3(0.03, 1.9, 1.9), Vector3(x, 1.6, -2.0), D.mat("linen"))
		D.box(room, Vector3(1.4, 1.9, 0.03), Vector3(-1.7, 1.6, -0.8), D.mat("linen"))
		D.box(room, Vector3(1.4, 1.9, 0.03), Vector3(1.7, 1.6, -0.8), D.mat("linen"))
		m._light(room, Vector3(-2.5, 3.2, -1.0), FLUO.lerp(WARM, 0.3), 0.8, 7.0)
		m._light(room, Vector3(2.5, 3.2, -1.0), FLUO.lerp(WARM, 0.3), 0.7, 7.0)
		m.tpl_mark(c, "bed", Vector3(1.7, 0.63, -1.5))
	else:
		m._solid(room, Vector3(1.9, 0.85, 0.7), Vector3(-2.0, 0.425, 0.6))
		P.gurney(room, Vector3(-2.0, 0, 0.6), true)
		for x: float in [-1.7, 1.7]:
			D.box(room, Vector3(0.88, 0.15, 1.9), Vector3(x, 0.08, -2.0), D.mat("ticking"), Vector3(0, 0.15, 0))
		m._light(room, Vector3(0, 3.2, -1.0), FLUO, 0.9, 9.0, true)
		m.tpl_mark(c, "gurney", Vector3(-2.4, 0.88, 0.6))
	P.clock(room, Vector3(0, 2.9, -2.97), Vector3(0, 0, 1))
	m.tpl_mark(c, "floor", Vector3(4.2, 0.06, -0.4))
	m.tpl_stand(c, Vector3(2.5, 0, 0.8), PI)
	m.tpl_stand(c, Vector3(-0.4, 0, 1.5), PI)


## The compound's own power, under the floor of the Lab. It hums through the hours.
static func build_generator_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var g := Vector3(0, 0.9, -1.8)
	m._solid(room, Vector3(3.0, 1.8, 1.6), g)
	D.box(room, Vector3(3.0, 0.2, 1.6), g + Vector3(0, -0.8, 0), D.mat("steel_dark"))
	D.box(room, Vector3(2.2, 1.3, 1.3), g + Vector3(-0.3, 0.05, 0), D.mat("painted_green"))
	D.cyl(room, 0.7, 0.25, g + Vector3(1.25, 0.0, 0), D.mat("steel"), 8, -1.0, Vector3(0, 0, PI / 2))
	D.cyl(room, 0.12, 2.0, g + Vector3(-0.8, 1.6, 0), D.mat("steel_dark"), 6)
	D.box(room, Vector3(0.4, 0.3, 0.02), g + Vector3(-0.3, 0.3, 0.66), D.flat(Color(0.9, 0.88, 0.8)))
	# conduit to a panel on the north wall
	D.box(room, Vector3(1.2, 1.4, 0.2), Vector3(2.6, 1.6, -3.88), D.mat("steel_dark"))
	D.box(room, Vector3(0.08, 1.4, 0.08), Vector3(2.6, 3.0, -3.88), D.mat("steel"))
	P.sign(room, Vector3(2.6, 1.6, -3.77), "sign_staff", 0.4, Vector3(0, 0, 1), 0.034)
	for d: Vector3 in [Vector3(-3.2, 0, -3.2), Vector3(-2.5, 0, -3.4)]:
		m._solid(room, Vector3(0.6, 0.9, 0.6), d + Vector3(0, 0.45, 0))
		D.cyl(room, 0.3, 0.9, d + Vector3(0, 0.45, 0), D.mat("painted_green" if d.x < -3.0 else "steel_dark"), 8)
	var bench := Vector3(2.4, 0, 2.6)
	m._table(room, bench, Vector3(1.4, 0.85, 0.7), "wood_old")
	if v == "running":
		D.box(room, Vector3(0.12, 0.12, 0.02), g + Vector3(0.6, 0.4, 0.66), D.flat(Color(1.0, 0.6, 0.2), 2.0))
		m._light(room, Vector3(0, 3.2, 1.0), FLUO, 1.0, 9.0)
		m._light(room, Vector3(0.6, 1.4, -0.7), Color(1.0, 0.7, 0.35), 0.6, 4.0)
	else:
		D.box(room, Vector3(0.12, 0.12, 0.02), g + Vector3(0.6, 0.4, 0.66), D.flat(RED, 2.0))
		m._light(room, Vector3(0, 3.2, 1.0), RED, 0.6, 9.0, true)
		P.papers(room, bench + Vector3(0.3, 0.85, 0.0), 0.4)
		D.box(room, Vector3(0.3, 0.2, 0.2), Vector3(1.2, 0.1, 1.2), D.mat("steel_dark"), Vector3(0, 0.6, 0))
	m.tpl_mark(c, "bench", bench + Vector3(-0.3, 0.88, 0.0))
	m.tpl_mark(c, "floor", Vector3(-3.0, 0.06, -2.2))
	m.tpl_stand(c, Vector3(-2.0, 0, 1.5), 0.0)
	m.tpl_stand(c, Vector3(2.0, 0, 0.5), PI)


## Pumps that move the tonic from the vats upstairs to the bottling line. The pipes are warm.
static func build_pump_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var flowing := v == "flowing"
	for z: float in [-1.8, 1.8]:
		var p := Vector3(-2.2, 0.6, z)
		m._solid(room, Vector3(1.2, 1.2, 1.2), p)
		D.box(room, Vector3(1.2, 1.2, 1.2), p, D.mat("painted_green"))
		D.cyl(room, 0.35, 0.5, p + Vector3(0.0, 0.85, 0), D.mat("steel"), 8)
		D.cyl(room, 0.1, 1.3, p + Vector3(-0.3, 1.9, 0), D.mat("steel_dark"), 6)
		# a sight glass showing what's in the pipe
		D.box(room, Vector3(0.02, 0.4, 0.15), p + Vector3(0.61, 0.1, 0), D.mat("tonic", Vector2.ONE, Color.WHITE, 0.8) if flowing else D.flat(Color(0.15, 0.17, 0.16)))
	D.cyl(room, 0.14, 8.6, Vector3(-2.75, 2.6, 0), D.mat("steel_dark"), 6, -1.0, Vector3(PI / 2, 0, 0))
	D.cyl(room, 0.22, 0.05, Vector3(-2.5, 1.5, 0.0), D.mat("iron"), 8, -1.0, Vector3(0, 0, PI / 2))
	m._floor_decal(room, Vector2(0.5, 0.5), Vector3(0.4, 0, 0.0), "drain")
	P.sign(room, Vector3(2.97, 2.3, -2.4), "label_tonic", 0.35, Vector3(-1, 0, 0))
	if flowing:
		m._floor_decal(room, Vector2(1.8, 1.2), Vector3(-0.6, 0, -1.6), "floor_water", 0.3)
		m._floor_decal(room, Vector2(0.8, 0.6), Vector3(-0.9, 0, 2.6), "tonic", 1.1)
		m._light(room, Vector3(0, 3.2, -2.0), FLUO, 0.9, 8.0)
		m._light(room, Vector3(-1.4, 1.0, 0.0), TONIC, 0.4, 3.0)
	else:
		m._solid(room, Vector3(0.6, 0.6, 0.6), Vector3(1.9, 0.3, 3.4))
		P.crate(room, Vector3(1.9, 0.3, 3.4), Vector3(0.6, 0.6, 0.6), "crate")
		m._light(room, Vector3(0, 3.2, 2.0), FLUO, 0.7, 8.0, true)
	m.tpl_mark(c, "pump", Vector3(-2.2, 1.23, 1.4))
	m.tpl_mark(c, "floor", Vector3(1.8, 0.06, -3.0))
	m.tpl_stand(c, Vector3(0.5, 0, -1.0), PI / 2)
	m.tpl_stand(c, Vector3(0.8, 0, 2.2), PI / 2)


## A brick furnace for what the Lab can't keep: records, sheets, and whatever else.
static func build_incinerator(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var f := Vector3(0, 1.2, -1.9)
	m._solid(room, Vector3(2.4, 2.4, 1.2), f)
	D.box(room, Vector3(2.4, 2.4, 1.2), f, D.mat("wall_stairs"))
	D.box(room, Vector3(0.5, 1.2, 0.5), Vector3(0, 3.0, -2.2), D.mat("steel_dark"))
	D.box(room, Vector3(1.0, 0.8, 0.04), f + Vector3(0, -0.4, 0.61), D.mat("iron"))
	var burning := v == "burning"
	D.box(room, Vector3(0.7, 0.3, 0.02), f + Vector3(0, -0.35, 0.64), D.flat(Color(1.0, 0.45, 0.1), 3.0) if burning else D.flat(Color(0.06, 0.05, 0.05)))
	var cart := Vector3(1.6, 0, 0.0)
	m._solid(room, Vector3(0.6, 0.8, 1.0), cart + Vector3(0, 0.4, 0))
	D.box(room, Vector3(0.6, 0.5, 1.0), cart + Vector3(0, 0.55, 0), D.mat("steel_dark"))
	D.box(room, Vector3(0.55, 0.08, 0.95), cart + Vector3(0, 0.78, 0), D.mat("newspapers") if burning else D.flat(Color(0.2, 0.19, 0.18)))
	for sz: int in [-1, 1]:
		D.cyl(room, 0.1, 0.05, cart + Vector3(0, 0.12, sz * 0.4), D.mat("plastic_black"), 6, -1.0, Vector3(0, 0, PI / 2))
	m._floor_decal(room, Vector2(1.8, 0.9), Vector3(0, 0, -0.9), "floor_mud")
	if burning:
		m._light(room, Vector3(0, 0.9, -1.0), Color(1.0, 0.55, 0.2), 1.2, 5.0, true)
		m._light(room, Vector3(0, 3.2, 1.0), FLUO, 0.5, 6.0)
		m.tpl_mark(c, "cart", cart + Vector3(0.0, 0.85, 0.2))
	else:
		m._light(room, Vector3(0, 3.2, 0.6), FLUO, 0.7, 6.0, true)
		for i in 3:
			P.papers(room, Vector3(-1.4 + i * 0.5, 0.0, -0.4 + i * 0.3), i * 1.2, "newspapers")
		m.tpl_mark(c, "ash", Vector3(-0.6, 0.06, -1.0))
	m.tpl_mark(c, "corner", Vector3(-2.0, 0.06, 1.8))


## Jars on steel shelves and a wall of cold drawers. Every jar has a date and a canonical hour.
static func build_specimen_store(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var shelves := [[Vector3(-2.2, 1.0, -0.5), Vector3(0.6, 2.0, 4.0)], [Vector3(2.2, 1.0, -1.0), Vector3(0.6, 2.0, 3.0)]]
	var smashed := v == "smashed"
	for s: Array in shelves:
		var pos: Vector3 = s[0]
		var size: Vector3 = s[1]
		m._solid(room, size, pos)
		for y: float in [0.3, 0.95, 1.6]:
			D.box(room, Vector3(size.x, 0.03, size.z), Vector3(pos.x, y, pos.z), D.mat("steel_dark"))
		for e: int in [-1, 1]:
			D.box(room, Vector3(size.x, 2.0, 0.04), pos + Vector3(0, 0, e * (size.z / 2 - 0.02)), D.mat("steel_dark"))
		var n := int(size.z / 0.5)
		for y: float in [0.315, 0.965, 1.615]:
			for i in n:
				if smashed and (i + int(y * 3)) % 3 == 0:
					continue
				D.cyl(room, 0.12, 0.3, Vector3(pos.x, y + 0.15, pos.z - size.z / 2 + 0.25 + i * 0.5), D.mat("tonic", Vector2(0.3, 0.3), Color(0.8, 1.0, 0.85), 0.5 if not smashed else 0.2), 6)
	m._solid(room, Vector3(3.6, 2.0, 0.6), Vector3(0, 1.0, -2.7))
	P.morgue(room, Vector3(0, 1.0, -2.7), Vector3(3.6, 2.0, 0.6), Vector3(0, 0, 1), [-1.2, 0.0, 1.2], [0.5, 1.15, 1.8])
	P.sign(room, Vector3(0, 2.85, -2.97), "sign_cold", 0.3, Vector3(0, 0, 1))
	if smashed:
		# one drawer pulled out, empty; glass and green on the floor
		m._solid(room, Vector3(0.7, 0.35, 1.2), Vector3(0, 0.5, -1.8))
		D.box(room, Vector3(0.7, 0.35, 1.2), Vector3(0, 0.5, -1.8), D.mat("steel"))
		m._floor_decal(room, Vector2(1.0, 0.8), Vector3(-1.2, 0, 0.6), "tonic", 0.5)
		m._floor_decal(room, Vector2(0.7, 0.6), Vector3(1.4, 0, 1.0), "tonic", 2.1)
		m._light(room, Vector3(0, 3.2, 0.0), COLD, 0.7, 7.0, true)
		m.tpl_mark(c, "key", Vector3(0.1, 0.71, -1.6))
	else:
		m._light(room, Vector3(0, 3.2, 0.0), COLD, 1.0, 7.0)
		m.tpl_mark(c, "key", Vector3(0.0, 0.06, -1.9))
	m.tpl_mark(c, "jar", Vector3(-1.5, 0.06, 0.8))
	m.tpl_mark(c, "floor", Vector3(1.4, 0.06, 1.9))


## The night watch's office: monitors on every door, a typewriter for the log. Safe, for now.
static func build_security_office(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var wall_desk := v == "monitor_wall"
	var desk := Vector3(-1.6, 0, -0.6) if wall_desk else Vector3(0.4, 0, -2.0)
	var front := Vector3(1, 0, 0) if wall_desk else Vector3(0, 0, 1)
	var size := Vector3(0.8, 0.8, 1.4) if wall_desk else Vector3(1.4, 0.8, 0.8)
	m._table(room, desk, size, "wood")
	m._chair(room, desk + front * 0.75, D.yaw_to(-front))
	P.typewriter(room, desk + Vector3(0, 0.8, 0), front)
	if wall_desk:
		# a bank of monitors along the north wall
		var con := Vector3(0, 0.5, -2.2)
		m._solid(room, Vector3(2.4, 1.0, 0.6), con)
		D.box(room, Vector3(2.4, 1.0, 0.6), con, D.mat("steel_dark"))
		D.box(room, Vector3(1.8, 0.5, 0.4), con + Vector3(-0.2, 0.75, -0.08), D.mat("steel_dark"))
		for x: float in [-0.7, 0.1]:
			P.crt(room, Vector3(x, 1.2, -2.15), Vector3(0, 0, 1), "crt_rec" if x < 0 else "crt")
			P.crt(room, Vector3(x, 1.62, -2.3), Vector3(0, 0, 1), "crt")
		m.tpl_mark(c, "key", Vector3(0.85, 1.03, -2.1))
	else:
		var con := Vector3(-2.2, 0.5, -0.4)
		m._solid(room, Vector3(0.6, 1.0, 2.4), con)
		D.box(room, Vector3(0.6, 1.0, 2.4), con, D.mat("steel_dark"))
		for z: float in [-1.2, -0.4, 0.4]:
			P.crt(room, Vector3(-2.2, 1.2, z), Vector3(1, 0, 0), "crt_rec" if z > 0 else "crt")
		# On the desk, by the typewriter: the console is out of sight of the room's camera
		m.tpl_mark(c, "key", desk + Vector3(-0.45, 0.83, 0.15))
		P.mug(room, desk + Vector3(0.5, 0.8, 0.1))
	# key tags on a board by the door
	P.W.plate(room, Vector3(1.75, 1.7, 2.47), Vector3(0, 0, -1), ["KEYS"], 0.03, "enamel")
	P.clock(room, Vector3(2.47, 2.9, -1.4), Vector3(-1, 0, 0))
	m._light(room, desk + Vector3(0, 2.0, 0) + front * 0.4, WARM, 1.5, 6.0)
	m._light(room, Vector3(1.0, 3.2, 1.0), Color(1.0, 0.85, 0.65), 0.5, 5.0)
	m.tpl_mark(c, "desk", desk + Vector3(0, 0.83, 0) - front * 0.25 + Vector3(front.z, 0, front.x) * 0.4)
	var at: Vector3 = (room.global_position as Vector3) + desk + front * 0.6
	m._add_interactable(
		func() -> Vector3: return at,
		1.3,
		func() -> String: return "Use typewriter",
		m._save_prompt)
	m.add_item_box(room, Vector3(-2.2, 0, 1.6), Vector3(1, 0, 0))   # the item box, by the door


## A padded room with one bulb and a speaker that recites the hours. Someone kept count on the wall.
static func build_isolation_cell(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# quilted padding on three walls (the door wall is bare)
	for i in 4:
		var x := -1.5 + i
		D.box(room, Vector3(0.94, 2.6, 0.08), Vector3(x, 1.4, -1.95), D.mat("ticking"))
		D.box(room, Vector3(0.08, 2.6, 0.94), Vector3(-1.95, 1.4, x), D.mat("ticking"))
		D.box(room, Vector3(0.08, 2.6, 0.94), Vector3(1.95, 1.4, x), D.mat("ticking"))
	P.speaker(room, Vector3(0, 3.1, -1.75), Vector3(0, 0, 1))
	if v == "restrained":
		m._bed(room, Vector3(-1.3, 0, -0.6), "hospital")
		for z: float in [-0.9, 0.0]:
			D.box(room, Vector3(1.0, 0.03, 0.08), Vector3(-1.3, 0.67, z), D.mat("leather"))
		P.drip(room, Vector3(-0.6, 0, -1.4))
		m._light(room, Vector3(0, 3.0, 0), FLUO.lerp(TONIC, 0.3), 0.6, 5.0)
		m.tpl_mark(c, "bed", Vector3(-1.3, 0.63, 0.2))
		m.tpl_mark(c, "floor", Vector3(0.9, 0.06, -1.2))
	else:
		# a bare mattress on the floor, a chair facing the wall, tally marks
		D.box(room, Vector3(0.9, 0.12, 1.9), Vector3(-1.2, 0.06, -0.6), D.mat("ticking"))
		m._chair(room, Vector3(0.6, 0, -1.0), PI)
		for i in 7:
			D.box(room, Vector3(0.02, 0.3, 0.01), Vector3(0.6 + i * 0.07, 1.4, -1.9), D.flat(Color(0.25, 0.22, 0.2)), Vector3(0, 0, 0.5 if i == 6 else 0.0))
		m._light(room, Vector3(0, 3.0, 0), FLUO, 0.5, 5.0, true)
		m.tpl_mark(c, "mattress", Vector3(-1.2, 0.15, -0.2))
		m.tpl_mark(c, "corner", Vector3(1.5, 0.06, 1.4))


## The Lab's overflow files: boxed, labelled by night, carried down when the vault filled up.
static func build_files_annex(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var purged := v == "purged"
	var fill := "newspapers" if purged else "ledgers"
	m._solid(room, Vector3(0.5, 2.2, 5.0), Vector3(1.75, 1.1, 0.5))
	P.shelves(room, Vector3(1.75, 1.1, 0.5), Vector3(0.5, 2.2, 5.0), Vector3(-1, 0, 0), fill, "steel_dark")
	m._solid(room, Vector3(0.5, 2.2, 2.8), Vector3(-1.75, 1.1, -1.1))
	P.shelves(room, Vector3(-1.75, 1.1, -1.1), Vector3(0.5, 2.2, 2.8), Vector3(1, 0, 0), fill, "steel_dark")
	var box := Vector3(0.6, 0.25, 3.2)
	m._solid(room, Vector3(0.5, 0.5, 0.5), box)
	P.crate(room, box, Vector3(0.5, 0.5, 0.5), "crate")
	if purged:
		# boxes torn open, files dumped, the shelves half-cleared
		for i in 6:
			P.papers(room, Vector3(-0.8 + (i % 3) * 0.6, 0.0, -2.6 + i * 0.9), i * 0.9)
		D.box(room, Vector3(0.5, 0.35, 0.5), Vector3(-0.6, 0.175, 3.3), D.mat("cardboard"), Vector3(0, 0.5, 0))
		m._light(room, Vector3(0, 3.2, 0.0), FLUO, 0.7, 8.0, true)
		m.tpl_mark(c, "papers", Vector3(-0.4, 0.06, 0.4))
	else:
		D.box(room, Vector3(0.48, 0.02, 0.48), box + Vector3(0, 0.26, 0), D.mat("paper"))
		m._light(room, Vector3(0, 3.2, -1.5), FLUO, 0.9, 7.0)
		m._light(room, Vector3(0, 3.2, 2.0), FLUO, 0.7, 7.0)
		m.tpl_mark(c, "end", Vector3(-0.9, 0.06, -3.4))
	m.tpl_mark(c, "box", box + Vector3(0.0, 0.28, 0.0))
	m.tpl_mark(c, "shelf", Vector3(1.1, 0.06, -1.2))

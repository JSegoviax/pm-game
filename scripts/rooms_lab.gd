extends RefCounted
## Random rooms of the Lab's upper level: the bottling works, where the Quiet Hour makes its green
## tonic, labels it and ships it out to the benefactors. The format is described in regions.gd.
## Keep furniture at least 1.6 m clear of every socket, used or not, so whichever doors tonight's
## plan opens can be walked through.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/dressing.gd")
const PL := preload("res://scripts/plants.gd")

const FLUORO := Color(0.86, 0.95, 0.9)
const COLD := Color(0.7, 0.85, 1.0)
const GREEN := Color(0.5, 1.0, 0.55)
const DIM := Color(0.8, 0.82, 0.7)
const WARM := Color(1.0, 0.8, 0.55)

const TEMPLATES := [
	# ---------------------------------------------------------------- the bottling works
	{"id": "bottling_floor", "name": "Bottling Floor", "region": "lab", "tags": ["combat"],
		"size": Vector2(10, 8), "floor": "floor_stone", "wall": "wall_bottling", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(-4.94, 0, 1.5), Vector3(4.94, 0, 1.5), Vector3(0, 0, 3.94)],
		"variants": ["running", "jammed"], "build": "build_bottling_floor"},
	{"id": "mixing_vats", "name": "Mixing Vats", "region": "lab", "tags": ["combat"],
		"size": Vector2(10, 10), "floor": "floor_stone", "wall": "wall_bottling", "ceil": "ceil_plaster_dark", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 4.94), Vector3(-4.94, 0, 2.5), Vector3(4.94, 0, 2.5)],
		"variants": ["brewing", "drained"], "build": "build_mixing_vats"},
	{"id": "label_room", "name": "Label Room", "region": "lab", "tags": ["storage"],
		"size": Vector2(6, 6), "floor": "floor_lab", "wall": "wall_bottling", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 2.94), Vector3(2.94, 0, -0.5)],
		"variants": ["stacked", "torn"], "build": "build_label_room"},
	{"id": "crate_store", "name": "Crate Store", "region": "lab", "tags": ["storage"],
		"size": Vector2(8, 8), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_plaster_dark", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-3.94, 0, 2.0)],
		"variants": ["racked", "toppled"], "build": "build_crate_store"},
	{"id": "cold_press", "name": "Cold Press", "region": "lab", "tags": ["combat"],
		"size": Vector2(8, 6), "floor": "floor_cold", "wall": "wall_cold", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(-3.94, 0, 0.5), Vector3(3.94, 0, 0.5), Vector3(0, 0, 2.94)],
		"variants": ["pressing", "idle"], "build": "build_cold_press"},
	{"id": "tonic_lab", "name": "Tonic Lab", "region": "lab", "tags": ["combat"],
		"size": Vector2(8, 8), "floor": "floor_lab", "wall": "wall_lab", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-3.94, 0, 1.5), Vector3(3.94, 0, -1.5)],
		"variants": ["working", "abandoned"], "build": "build_tonic_lab"},
	{"id": "quality_office", "name": "Quality Office", "region": "lab", "tags": ["combat"],
		"size": Vector2(6, 6), "floor": "floor_lab", "wall": "wall_lab", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 2.94), Vector3(2.94, 0, 0.8)],
		"variants": ["audit", "ransacked"], "build": "build_quality_office"},
	{"id": "shipping_office", "name": "Shipping Office", "region": "lab", "tags": [],
		"size": Vector2(5, 5), "floor": "floor_lab", "wall": "wall_bottling", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, -2.44), Vector3(0, 0, 2.44), Vector3(2.44, 0, 0.0)],
		"variants": ["manifests", "cleared"], "build": "build_shipping_office"},
	{"id": "freight_lift_lobby", "name": "Freight Lift Lobby", "region": "lab", "tags": ["corridor"],
		"size": Vector2(4, 8), "floor": "floor_stone", "wall": "wall_bottling", "ceil": "ceil_plaster_dark", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-1.94, 0, 0.5), Vector3(1.94, 0, 1.5)],
		"variants": ["waiting", "out_of_order"], "build": "build_freight_lift_lobby"},
	# ---------------------------------------------------------------- corridors
	{"id": "service_tunnel", "name": "Service Tunnel", "region": "lab", "tags": ["corridor", "combat"],
		"size": Vector2(3, 12), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_plaster_dark", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94), Vector3(1.44, 0, 1.0)],
		"variants": ["carts", "dark"], "build": "build_service_tunnel"},
	{"id": "pipe_gallery", "name": "Pipe Gallery", "region": "lab", "tags": ["corridor", "combat"],
		"size": Vector2(4, 12), "floor": "floor_stone", "wall": "wall_bottling", "ceil": "ceil_plaster_dark", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94), Vector3(-1.94, 0, 2.0)],
		"variants": ["steaming", "cold"], "build": "build_pipe_gallery"},
	{"id": "decontamination_corridor", "name": "Decontamination Corridor", "region": "lab", "tags": ["corridor", "combat"],
		"size": Vector2(3, 10), "floor": "floor_lab", "wall": "wall_lab", "ceil": "ceil_lab", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, -4.94), Vector3(0, 0, 4.94), Vector3(-1.44, 0, 1.5)],
		"variants": ["sluiced", "sealed"], "build": "build_decontamination_corridor"},
	{"id": "catwalk", "name": "Catwalk", "region": "lab", "tags": ["corridor", "combat"],
		"size": Vector2(4, 12), "floor": "floor_cold", "wall": "wall_bottling", "ceil": "ceil_plaster_dark", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94)],
		"variants": ["lit", "dark"], "build": "build_catwalk"},
	{"id": "works_stairwell", "name": "Works Stairwell", "region": "lab", "tags": ["corridor", "combat"],
		"size": Vector2(4, 8), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_plaster_dark", "fixture": "fluoro",
		"sockets": [Vector3(0, 0, 3.94), Vector3(-1.94, 0, 1.0), Vector3(-1.94, 0, -2.0)],
		"variants": ["chained", "dark"], "build": "build_works_stairwell"},
]


## A long conveyor down the north side, bottles riding it toward the capper.
static func build_bottling_floor(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var belt := Vector3(0, 0, -2.6)
	m._solid(room, Vector3(7.0, 0.9, 0.8), belt + Vector3(0, 0.45, 0))
	D.box(room, Vector3(7.0, 0.15, 0.8), belt + Vector3(0, 0.72, 0), D.mat("steel"))
	D.box(room, Vector3(6.9, 0.06, 0.6), belt + Vector3(0, 0.84, 0), D.mat("plastic_black"))
	for i in 6:
		D.box(room, Vector3(0.08, 0.65, 0.7), belt + Vector3(-3.3 + i * 1.32, 0.32, 0), D.mat("steel_dark"))
	# The capper at the east end: a steel head over the belt
	D.box(room, Vector3(0.7, 0.9, 0.7), belt + Vector3(3.0, 1.6, 0), D.mat("painted_green"))
	D.box(room, Vector3(0.1, 0.5, 0.1), belt + Vector3(3.0, 1.0, 0), D.mat("steel"))
	P.sign(room, Vector3(0, 2.3, -3.97), "label_tonic", 0.7, Vector3(0, 0, 1))
	P.clock(room, Vector3(-3.5, 2.8, -3.97), Vector3(0, 0, 1))
	if v == "running":
		for i in 9:
			P.bottle(room, belt + Vector3(-3.0 + i * 0.7, 0.87, 0.0), true)
		m._light(room, Vector3(-2.5, 3.3, -1.5), FLUORO, 1.0, 8.0)
		m._light(room, Vector3(2.5, 3.3, -1.5), FLUORO, 1.0, 8.0)
		m._light(room, belt + Vector3(0, 1.3, 0.6), GREEN, 0.5, 4.0)
		m.tpl_mark(c, "belt", belt + Vector3(-2.65, 0.9, 0.2))
	else:
		# The line stopped mid-shift: bottles knocked over, a crate dropped in the aisle
		for i in 4:
			P.bottle(room, belt + Vector3(-3.0 + i * 0.5, 0.87, 0.0), false)
		for i in 5:
			D.cyl(room, 0.04, 0.16, Vector3(-1.0 + i * 0.6, 0.04, -1.6 + (i % 2) * 0.4), D.mat("tonic", Vector2(0.16, 0.2)), 6, -1.0, Vector3(PI / 2, i * 0.8, 0))
		m._solid(room, Vector3(0.6, 0.6, 0.6), Vector3(2.5, 0.3, 0.0))
		P.crate(room, Vector3(2.5, 0.3, 0.0), Vector3(0.6, 0.6, 0.6), "crate_tonic")
		m._light(room, Vector3(-2.5, 3.3, -1.5), FLUORO, 0.8, 8.0, true)
		m.tpl_mark(c, "crate", Vector3(2.5, 0.63, 0.0))
	m.tpl_mark(c, "corner", Vector3(4.3, 0.06, -3.4))
	m.tpl_stand(c, Vector3(0.0, 0, 0.6), PI)
	m.tpl_stand(c, Vector3(-2.6, 0, 1.0), PI / 2)


## Two steel vats of tonic, a step between them for the stirrer.
static func build_mixing_vats(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	for x in [-2.5, 2.5]:
		var at := Vector3(x, 0, -2.5)
		m._solid(room, Vector3(2.0, 2.6, 2.0), at + Vector3(0, 1.3, 0))
		D.cyl(room, 1.0, 2.4, at + Vector3(0, 1.4, 0), D.mat("steel"), 10)
		D.cyl(room, 1.05, 0.1, at + Vector3(0, 2.6, 0), D.mat("steel_dark"), 10)
		for a in 4:
			D.box(room, Vector3(0.1, 0.25, 0.1), at + Vector3(cos(a * PI / 2 + PI / 4) * 0.8, 0.12, sin(a * PI / 2 + PI / 4) * 0.8), D.mat("steel_dark"))
		if v == "brewing":
			D.cyl(room, 0.95, 0.02, at + Vector3(0, 2.62, 0), D.mat("tonic", Vector2.ONE, Color.WHITE, 0.8), 10)
		# A pipe up into the ceiling
		D.cyl(room, 0.08, 1.0, at + Vector3(0, 3.1, 0), D.mat("steel_dark"), 6)
	m._solid(room, Vector3(1.2, 0.6, 1.0), Vector3(0, 0.3, -2.5))
	D.box(room, Vector3(1.2, 0.6, 1.0), Vector3(0, 0.3, -2.5), D.mat("steel_dark"))
	P.sign(room, Vector3(0, 2.9, -4.97), "sign_staff", 0.4, Vector3(0, 0, 1))
	if v == "brewing":
		m._light(room, Vector3(0, 2.7, -2.5), GREEN, 1.1, 7.0)
		m._light(room, Vector3(0, 3.3, 1.5), FLUORO, 0.8, 8.0)
		m.tpl_mark(c, "step", Vector3(0.2, 0.63, -2.5))
	else:
		# Drained for cleaning: hoses on the floor, a pallet of empties waiting
		for i in 3:
			D.cyl(room, 0.05, 2.0, Vector3(-1.5 + i * 1.4, 0.05, -0.8 + i * 0.3), D.mat("plastic_black"), 6, -1.0, Vector3(0, i * 0.6, PI / 2))
		m._solid(room, Vector3(1.2, 0.6, 0.8), Vector3(0, 0.3, 0.5))
		P.crate(room, Vector3(-0.3, 0.3, 0.5), Vector3(0.58, 0.6, 0.78), "crate")
		P.crate(room, Vector3(0.3, 0.3, 0.5), Vector3(0.58, 0.6, 0.78), "crate")
		m._light(room, Vector3(0, 3.3, -0.5), DIM, 0.8, 8.0, true)
		m.tpl_mark(c, "pallet", Vector3(0.3, 0.63, 0.5))
	m.tpl_mark(c, "floor", Vector3(3.8, 0.06, 0.4))
	m.tpl_stand(c, Vector3(0.0, 0, 2.0), PI)
	m.tpl_stand(c, Vector3(-2.5, 0, 0.6), PI / 2)


## Where the labels are printed and glued on: a long bench and a rack of label rolls.
static func build_label_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var bench := Vector3(-0.8, 0, -2.1)
	m._table(room, bench, Vector3(2.4, 0.85, 0.9), "wood_light")
	m._solid(room, Vector3(0.5, 2.0, 2.0), Vector3(-2.65, 1.0, 0.8))
	P.shelves(room, Vector3(-2.65, 1.0, 0.8), Vector3(0.5, 2.0, 2.0), Vector3(1, 0, 0), "ledgers")
	P.sign(room, Vector3(1.6, 2.0, -2.97), "label_tonic", 0.6, Vector3(0, 0, 1))
	if v == "stacked":
		for i in 4:
			P.papers(room, bench + Vector3(-0.9 + i * 0.45, 0.85, 0.0), 0.0, "label_tonic")
		# a stack of label rolls
		for i in 3:
			D.cyl(room, 0.12, 0.2, bench + Vector3(0.6, 0.95 + i * 0.2, -0.15), D.mat("paper"), 8)
		m._light(room, Vector3(-0.5, 3.3, -1.0), FLUORO, 1.0, 7.0)
		m.tpl_mark(c, "bench", bench + Vector3(0.9, 0.88, 0.15))
	else:
		# Someone tore through the stock looking for something
		for i in 6:
			P.papers(room, Vector3(-1.2 + i * 0.5, 0.0, -0.6 + (i % 3) * 0.6), i * 0.7, "label_tonic")
		m._chair(room, Vector3(0.6, 0, -1.0), 0.4, "steel", true)
		m._light(room, Vector3(-0.5, 3.3, -1.0), DIM, 0.8, 7.0, true)
		m.tpl_mark(c, "bench", bench + Vector3(-0.6, 0.88, 0.1))
	m.tpl_mark(c, "shelf", Vector3(-2.0, 0.06, 1.4))
	m.tpl_mark(c, "corner", Vector3(2.4, 0.06, -2.4))


## Racks of tonic crates waiting for the lift.
static func build_crate_store(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._solid(room, Vector3(4.0, 2.0, 0.8), Vector3(-1.0, 1.0, -3.3))
	P.rack(room, Vector3(-1.0, 1.0, -3.3), Vector3(4.0, 2.0, 0.8))
	m._solid(room, Vector3(1.0, 0.7, 1.0), Vector3(-1.0, 0.35, 0.2))
	P.crate(room, Vector3(-1.0, 0.35, 0.2), Vector3(1.0, 0.7, 1.0), "crate_tonic")
	P.sign(room, Vector3(3.97, 2.4, -2.5), "sign_staff", 0.4, Vector3(-1, 0, 0))
	if v == "racked":
		m._solid(room, Vector3(0.8, 2.0, 4.0), Vector3(3.3, 1.0, 0.5))
		P.rack(room, Vector3(3.3, 1.0, 0.5), Vector3(0.8, 2.0, 4.0))
		m._light(room, Vector3(-1.0, 3.3, -1.5), FLUORO, 1.0, 8.0)
		m._light(room, Vector3(2.0, 3.3, 1.0), FLUORO, 0.8, 7.0)
		m.tpl_mark(c, "aisle", Vector3(0.5, 0.06, -2.2))
	else:
		# The east rack came down: crates across the floor, the frame on its side
		m._solid(room, Vector3(3.0, 0.6, 0.8), Vector3(2.2, 0.3, 1.6))
		D.box(room, Vector3(3.0, 0.05, 0.8), Vector3(2.2, 0.58, 1.6), D.mat("steel_dark"))
		D.box(room, Vector3(3.0, 0.05, 0.8), Vector3(2.2, 0.03, 1.6), D.mat("steel_dark"))
		for i in 4:
			D.box(room, Vector3(0.05, 0.6, 0.05), Vector3(0.75 + i * 0.95, 0.3, 1.22), D.mat("steel_dark"))
		for p: Vector3 in [Vector3(2.6, 0.25, 0.2), Vector3(3.2, 0.25, -0.6), Vector3(1.8, 0.25, -0.8)]:
			m._solid(room, Vector3(0.5, 0.5, 0.5), p)
			P.crate(room, p, Vector3(0.5, 0.5, 0.5), "crate_tonic" if p.x > 2.0 else "crate")
		m._light(room, Vector3(-1.0, 3.3, -1.5), DIM, 0.8, 8.0, true)
		m.tpl_mark(c, "fallen", Vector3(2.6, 0.53, 0.2))
	m.tpl_mark(c, "crate", Vector3(-1.0, 0.73, 0.2))
	m.tpl_mark(c, "corner", Vector3(3.4, 0.06, -3.4))


## A hydraulic press squeezing the bitter herb; the pulp drums beside it.
static func build_cold_press(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var press := Vector3(0, 0, -1.9)
	m._solid(room, Vector3(2.0, 2.4, 1.4), press + Vector3(0, 1.2, 0))
	D.box(room, Vector3(2.0, 0.8, 1.4), press + Vector3(0, 0.4, 0), D.mat("steel_dark"))
	D.box(room, Vector3(1.6, 0.04, 1.0), press + Vector3(0, 0.82, 0), D.mat("tonic", Vector2.ONE, Color.WHITE, 0.4 if v == "pressing" else 0.0))
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			D.cyl(room, 0.07, 1.6, press + Vector3(sx * 0.85, 1.6, sz * 0.55), D.mat("steel"), 6)
	D.box(room, Vector3(2.0, 0.2, 1.4), press + Vector3(0, 2.3, 0), D.mat("painted_green"))
	var head_y := 1.1 if v == "pressing" else 1.9
	D.box(room, Vector3(1.5, 0.3, 0.9), press + Vector3(0, head_y, 0), D.mat("steel"))
	D.cyl(room, 0.12, 2.2 - head_y, press + Vector3(0, (2.2 + head_y) / 2, 0), D.mat("steel"), 6)
	var drum := Vector3(-2.6, 0, -2.2)
	m._solid(room, Vector3(0.8, 0.9, 0.8), drum + Vector3(0, 0.45, 0))
	D.cyl(room, 0.4, 0.9, drum + Vector3(0, 0.45, 0), D.mat("painted_green"), 8)
	P.sign(room, Vector3(-3.97, 2.6, -1.75), "sign_cold", 0.4, Vector3(1, 0, 0))
	if v == "pressing":
		m._light(room, Vector3(0, 3.3, 0.0), COLD, 1.1, 8.0)
		m._light(room, press + Vector3(0, 1.0, 1.1), GREEN, 0.6, 4.0)
		m.tpl_mark(c, "drum", drum + Vector3(0.1, 0.93, 0))
	else:
		# Idle: sacks of pulp slumped on the floor, one tube still lit
		for i in 3:
			PL.sack(room, Vector3(2.2 + (i % 2) * 0.5 + (i / 2) * 0.25, (i / 2) * 0.3, -2.3), Vector3(0.55, 0.42, 0.45), Color(0.62, 0.68, 0.46), i * 0.4, i)
		m._light(room, Vector3(0, 3.3, 0.0), COLD, 0.7, 8.0, true)
		m.tpl_mark(c, "drum", drum + Vector3(-0.1, 0.93, 0.1))
	m.tpl_mark(c, "floor", Vector3(1.6, 0.06, 1.8))
	m.tpl_stand(c, Vector3(0.0, 0, 0.8), PI)
	m.tpl_stand(c, Vector3(-2.0, 0, 1.4), PI / 2)


## Where the tonic is tested: glass on the benches, a burner, the trial chart.
static func build_tonic_lab(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var mid := Vector3(0, 0, -0.6)
	m._table(room, mid, Vector3(3.0, 0.9, 1.0), "steel")
	var wall := Vector3(0, 0, -3.4)
	m._table(room, wall, Vector3(4.0, 0.9, 0.8), "steel")
	P.sign(room, Vector3(-3.97, 2.0, -1.5), "chart", 0.7, Vector3(1, 0, 0))
	P.sign(room, Vector3(1.2, 2.2, -3.97), "sign_trial", 0.4, Vector3(0, 0, 1))
	P.clock(room, Vector3(-1.4, 2.6, -3.97), Vector3(0, 0, 1))
	if v == "working":
		for i in 5:
			P.bottle(room, wall + Vector3(-1.6 + i * 0.5, 0.9, 0.0), true)
		for i in 3:
			P.bottle(room, mid + Vector3(-1.0 + i * 0.35, 0.9, -0.2), i != 1)
		D.cyl(room, 0.1, 0.12, mid + Vector3(0.6, 0.96, -0.1), D.mat("brass"), 6)
		D.cyl(room, 0.04, 0.08, mid + Vector3(0.6, 1.06, -0.1), D.flat(Color(0.4, 1.0, 0.5), 2.0), 6)
		m._chair(room, Vector3(-0.8, 0, 0.4), 0.0, "steel")
		m._chair(room, Vector3(0.8, 0, 0.4), 0.0, "steel")
		m._light(room, Vector3(0, 3.3, -1.5), FLUORO, 1.1, 8.0)
		m._light(room, mid + Vector3(0.6, 1.4, 0.0), GREEN, 0.5, 3.5)
		m.tpl_mark(c, "key", mid + Vector3(-0.2, 0.93, 0.2))
	else:
		# Left in a hurry: stools over, notes on the floor, one tube buzzing
		P.bottle(room, wall + Vector3(-1.2, 0.9, 0.0), false)
		D.cyl(room, 0.04, 0.16, mid + Vector3(0.4, 0.94, 0.1), D.mat("tonic", Vector2(0.16, 0.2)), 6, -1.0, Vector3(PI / 2, 0.5, 0))
		m._chair(room, Vector3(-0.8, 0, 0.5), 0.6, "steel", true)
		m._chair(room, Vector3(1.6, 0, 0.9), -0.4, "steel", true)
		for i in 4:
			P.papers(room, Vector3(-1.6 + i * 0.7, 0.0, 1.4 + (i % 2) * 0.4), i * 1.1, "note" if i % 2 else "paper")
		m._light(room, Vector3(0, 3.3, -1.5), DIM, 0.8, 8.0, true)
		m.tpl_mark(c, "key", mid + Vector3(0.9, 0.93, 0.15))   # the back bench is too far from the camera
	m.tpl_mark(c, "bench", wall + Vector3(-1.5, 0.93, 0.1))
	m.tpl_stand(c, Vector3(2.4, 0, 2.2), PI)
	m.tpl_stand(c, Vector3(-2.4, 0, -1.8), PI / 2)


## The inspector's office: rejected bottles, the batch book, a desk with a lamp.
static func build_quality_office(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var desk := Vector3(-1.0, 0, -1.9)
	m._table(room, desk, Vector3(1.8, 0.8, 0.9), "wood_dark")
	P.sign(room, Vector3(1.2, 2.0, -2.97), "chart", 0.6, Vector3(0, 0, 1))
	P.clock(room, Vector3(-2.97, 2.6, -1.6), Vector3(1, 0, 0))
	if v == "audit":
		m._chair(room, desk + Vector3(0, 0, -0.65), PI, "wood")
		m._solid(room, Vector3(0.6, 1.3, 1.4), Vector3(-2.6, 0.65, 0.6))
		P.filing(room, Vector3(-2.6, 0.65, 0.6), Vector3(0.6, 1.3, 1.4), Vector3(1, 0, 0))
		for i in 4:
			P.bottle(room, Vector3(-2.6, 1.3, 0.1 + i * 0.3), i == 2)
		P.papers(room, desk + Vector3(0.4, 0.8, 0.0), 0.2)
		P.book_open(room, desk + Vector3(-0.3, 0.8, 0.05), 0.1)
		m._desk_lamp(room, desk + Vector3(0.65, 0.8, -0.2))
		m._light(room, desk + Vector3(0.6, 1.4, 0.3), WARM, 0.9, 4.0)
		m._light(room, Vector3(0.5, 3.3, 0.5), FLUORO, 0.8, 7.0)
		m.tpl_mark(c, "key", desk + Vector3(-0.1, 0.83, 0.25))
		m.tpl_mark(c, "cabinet", Vector3(-2.6, 1.33, 1.1))
	else:
		# Turned over: the cabinet on its side, the batch reports everywhere
		m._chair(room, desk + Vector3(0.9, 0, 0.6), 1.2, "wood", true)
		m._solid(room, Vector3(1.4, 0.6, 0.6), Vector3(-2.2, 0.3, 0.4))
		D.box(room, Vector3(1.4, 0.6, 0.6), Vector3(-2.2, 0.3, 0.4), D.mat("painted_green"))
		D.decal(room, Vector2(1.3, 0.5), Vector3(-2.2, 0.62, 0.4), D.mat("drawers", Vector2(1.3, 0.5)), Vector3(-PI / 2, PI / 2, 0))
		for i in 6:
			P.papers(room, Vector3(-0.6 + i * 0.45, 0.0, -0.4 + (i % 3) * 0.5), i * 0.8, "paper")
		m._light(room, Vector3(0.5, 3.3, 0.5), DIM, 0.8, 7.0, true)
		m.tpl_mark(c, "key", desk + Vector3(0.5, 0.83, -0.1))
		m.tpl_mark(c, "floor", Vector3(0.9, 0.06, 1.6))
	m.tpl_stand(c, Vector3(0.6, 0, 0.0), PI)


## A small office the manifests go through: a desk and the telex to the benefactors.
static func build_shipping_office(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var desk := Vector3(-1.6, 0, 0.0)
	m._table(room, desk, Vector3(0.8, 0.8, 1.4), "wood")
	P.sign(room, Vector3(-2.47, 2.1, 0.0), "poster", 0.5, Vector3(1, 0, 0))
	if v == "manifests":
		m._chair(room, desk + Vector3(0.75, 0, 0), D.yaw_to(Vector3(-1, 0, 0)), "wood")
		P.telex(room, desk + Vector3(0, 0.8, -0.25), Vector3(1, 0, 0))
		P.papers(room, desk + Vector3(0.05, 0.8, 0.4), 0.3)
		m._light(room, Vector3(0.0, 3.3, 0.0), FLUORO, 1.0, 6.0)
		m.tpl_mark(c, "desk", desk + Vector3(0.1, 0.83, 0.45))
	else:
		m._chair(room, desk + Vector3(0.85, 0, 0.3), 0.9, "wood", true)
		for i in 4:
			P.papers(room, Vector3(-0.4 + i * 0.35, 0.0, -0.9 + i * 0.55), i * 1.3)
		m._light(room, Vector3(0.0, 3.3, 0.0), DIM, 0.7, 6.0, true)
		m.tpl_mark(c, "desk", desk + Vector3(0.0, 0.83, -0.3))
	m.tpl_mark(c, "floor", Vector3(1.9, 0.06, -1.9))


## The lift down to the lower lab. Its doors are shut; the call button is dead or barely lit.
static func build_freight_lift_lobby(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Lift doors on the north wall (no socket there): a steel panel in a frame
	D.box(room, Vector3(2.2, 2.8, 0.05), Vector3(0, 1.4, -3.975), D.mat("steel_dark"))
	D.box(room, Vector3(1.9, 2.5, 0.05), Vector3(0, 1.25, -3.95), D.mat("steel"))
	D.box(room, Vector3(0.03, 2.5, 0.06), Vector3(0, 1.25, -3.93), D.mat("steel_dark"))
	D.box(room, Vector3(1.9, 0.12, 0.3), Vector3(0, 0.006, -3.85), D.mat("steel_dark"))
	D.box(room, Vector3(0.12, 0.2, 0.04), Vector3(1.2, 1.3, -3.96), D.mat("brass"))
	m._solid(room, Vector3(0.5, 0.45, 1.2), Vector3(1.6, 0.22, -2.4))
	P.bench(room, Vector3(1.6, 0, -2.4), Vector3(0.5, 0.45, 1.2), "wood_dark")
	if v == "waiting":
		D.cyl(room, 0.03, 0.02, Vector3(1.2, 1.3, -3.93), D.flat(Color(0.4, 1.0, 0.5), 2.0), 6, -1.0, Vector3(PI / 2, 0, 0))
		m._solid(room, Vector3(0.6, 0.6, 0.6), Vector3(-1.2, 0.3, -3.1))
		P.crate(room, Vector3(-1.2, 0.3, -3.1), Vector3(0.6, 0.6, 0.6), "crate_tonic")
		m._light(room, Vector3(0, 3.3, -2.0), FLUORO, 1.0, 7.0)
		m._light(room, Vector3(0, 3.3, 2.0), FLUORO, 0.8, 7.0)
		m.tpl_mark(c, "crate", Vector3(-1.2, 0.63, -3.1))
	else:
		D.cyl(room, 0.03, 0.02, Vector3(1.2, 1.3, -3.93), D.flat(Color(0.5, 0.1, 0.08)), 6, -1.0, Vector3(PI / 2, 0, 0))
		P.sign(room, Vector3(-0.5, 1.6, -3.92), "sign_staff", 0.35, Vector3(0, 0, 1))
		m._light(room, Vector3(0, 3.3, -2.0), DIM, 0.7, 7.0, true)
		m.tpl_mark(c, "lift", Vector3(-0.6, 0.06, -3.6))
	m.tpl_mark(c, "bench", Vector3(1.6, 0.48, -2.2))
	m.tpl_stand(c, Vector3(0.0, 0, 1.0), PI)


static func build_service_tunnel(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Cable trays along the ceiling
	D.box(room, Vector3(0.3, 0.05, 11.6), Vector3(-1.2, 3.2, 0), D.mat("steel_dark"))
	D.cyl(room, 0.05, 11.6, Vector3(-1.2, 3.27, 0), D.mat("plastic_black"), 6, -1.0, Vector3(PI / 2, 0, 0))
	P.sign(room, Vector3(-1.47, 2.0, 3.0), "sign_staff", 0.4, Vector3(1, 0, 0))
	if v == "carts":
		m._solid(room, Vector3(0.6, 0.9, 1.0), Vector3(-0.95, 0.45, -2.5))
		P.cart(room, Vector3(-0.95, 0, -2.5), Vector3(0.6, 0.9, 1.0))
		m._light(room, Vector3(0, 3.3, -3.0), FLUORO, 0.9, 7.0)
		m._light(room, Vector3(0, 3.3, 3.0), FLUORO, 0.8, 7.0)
		m.tpl_mark(c, "cart", Vector3(-0.95, 0.93, -2.5))
	else:
		# Dark: a cable hanging loose, water on the floor
		D.cyl(room, 0.03, 1.4, Vector3(-0.9, 2.5, 0.5), D.mat("plastic_black"), 4, -1.0, Vector3(0, 0, 0.3))
		m._floor_decal(room, Vector2(1.4, 1.0), Vector3(0.2, 0, -1.5), "drain")
		m._light(room, Vector3(0, 3.3, -1.0), DIM, 0.7, 7.0, true)
		m.tpl_mark(c, "puddle", Vector3(0.6, 0.06, -1.2))
	m.tpl_mark(c, "floor", Vector3(0.9, 0.06, -4.2))
	m.tpl_stand(c, Vector3(0.3, 0, 0.0), PI)
	m.tpl_stand(c, Vector3(-0.3, 0, 3.6), 0.0)


static func build_pipe_gallery(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Pipes run the length of the ceiling and down the east wall
	for x in [-1.45, -1.05, 1.5]:
		D.cyl(room, 0.12 if x < 0 else 0.09, 11.8, Vector3(x, 3.2 if x < 0 else 2.6, 0), D.mat("steel_dark" if x < -1.2 else "painted_green"), 8, -1.0, Vector3(PI / 2, 0, 0))
	for z in [-4.0, -0.5, 3.5]:
		D.cyl(room, 0.07, 2.6, Vector3(1.88, 1.3, z), D.mat("steel"), 6)
	m._solid(room, Vector3(0.6, 1.2, 0.6), Vector3(1.6, 0.6, -2.0))
	D.box(room, Vector3(0.6, 1.2, 0.6), Vector3(1.6, 0.6, -2.0), D.mat("steel_dark"))
	D.cyl(room, 0.18, 0.04, Vector3(1.28, 0.9, -2.0), D.mat("iron"), 8, -1.0, Vector3(0, 0, PI / 2))
	if v == "steaming":
		# A leak in the green line, dripping tonic
		D.cyl(room, 0.22, 0.1, Vector3(1.5, 2.6, 1.5), D.flat(Color(0.4, 0.9, 0.5), 0.8), 8, -1.0, Vector3(PI / 2, 0, 0))
		m._floor_decal(room, Vector2(1.0, 0.8), Vector3(1.2, 0, 1.5), "drain")
		m._light(room, Vector3(0, 3.3, -3.0), FLUORO, 0.9, 7.0)
		m._light(room, Vector3(1.2, 1.2, 1.5), GREEN, 0.6, 4.0, true)
		m.tpl_mark(c, "leak", Vector3(0.9, 0.06, 1.0))
	else:
		m._light(room, Vector3(0, 3.3, 0.0), COLD, 0.7, 7.0, true)
		m.tpl_mark(c, "valve", Vector3(1.6, 1.23, -2.0))
	m.tpl_mark(c, "floor", Vector3(-1.4, 0.06, -4.6))
	m.tpl_stand(c, Vector3(0.0, 0, -0.5), PI)
	m.tpl_stand(c, Vector3(-0.4, 0, 3.8), 0.0)


static func build_decontamination_corridor(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	# Shower heads overhead, drains below
	for z in [-2.5, 2.5]:
		D.cyl(room, 0.02, 0.4, Vector3(0, 3.4, z), D.mat("steel"), 4)
		D.cyl(room, 0.12, 0.05, Vector3(0, 3.18, z), D.mat("steel"), 8)
		m._floor_decal(room, Vector2(0.5, 0.5), Vector3(0, 0, z), "drain")
	m._solid(room, Vector3(0.5, 2.0, 1.2), Vector3(1.2, 1.0, -0.5))
	P.locker(room, Vector3(1.2, 1.0, -0.5), Vector3(0.5, 2.0, 1.2), Vector3(-1, 0, 0), "locker_lab")
	if v == "sluiced":
		m._light(room, Vector3(0, 3.3, -2.5), FLUORO, 1.1, 7.0)
		m._light(room, Vector3(0, 3.3, 2.5), Color(0.75, 1.0, 0.85), 0.9, 7.0)
		P.sign(room, Vector3(0, 3.3, -4.97), "sign_trial", 0.4, Vector3(0, 0, 1))
		m.tpl_mark(c, "locker", Vector3(0.7, 0.06, 0.4))
	else:
		# Sealed: a sheet over the floor, the far tube dead
		D.box(room, Vector3(1.6, 0.02, 1.8), Vector3(-0.2, 0.01, 2.2), D.mat("sheet_lab"), Vector3(0, 0.2, 0))
		P.W.paint(room, Vector3(0, 3.36, -4.97), Vector3(0, 0, 1), ["COLD ROOM"], 0.045, Color(0.04, 0.10, 0.26))
		m._light(room, Vector3(0, 3.3, -2.5), DIM, 0.8, 7.0, true)
		m.tpl_mark(c, "sheet", Vector3(-0.3, 0.06, 2.4))
	m.tpl_mark(c, "floor", Vector3(-0.9, 0.06, -4.2))
	m.tpl_stand(c, Vector3(0.0, 0, 2.0), PI)
	m.tpl_stand(c, Vector3(-0.4, 0, -2.4), 0.0)


## A grated walk over the vat hall. The drop is past the railings on both sides.
static func build_catwalk(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	for sx: int in [-1, 1]:
		m._solid(room, Vector3(0.1, 1.1, 7.6), Vector3(sx * 1.2, 0.55, 0))
		D.box(room, Vector3(0.06, 0.06, 7.6), Vector3(sx * 1.2, 1.08, 0), D.mat("steel"))
		D.box(room, Vector3(0.04, 0.04, 7.6), Vector3(sx * 1.2, 0.55, 0), D.mat("steel"))
		for i in 6:
			D.box(room, Vector3(0.05, 1.1, 0.05), Vector3(sx * 1.2, 0.55, -3.75 + i * 1.5), D.mat("steel_dark"))
		# The drop: darkness past the rail
		D.box(room, Vector3(0.7, 0.02, 7.6), Vector3(sx * 1.6, 0.015, 0), D.flat(Color(0.02, 0.03, 0.02)))
	if v == "lit":
		m._light(room, Vector3(0, 3.3, -3.0), FLUORO, 0.9, 7.0)
		m._light(room, Vector3(0, 3.3, 3.0), FLUORO, 0.8, 7.0)
		m._light(room, Vector3(1.6, 0.2, 0.0), GREEN, 0.7, 4.0)
		m.tpl_mark(c, "walk", Vector3(0.7, 0.06, 3.0))
	else:
		# One tube left, and a bucket someone set down halfway
		D.cyl(room, 0.15, 0.3, Vector3(-0.8, 0.15, 1.5), D.mat("steel_dark"), 8)
		m._light(room, Vector3(0, 3.3, 0.0), DIM, 0.7, 7.0, true)
		m._light(room, Vector3(-1.6, 0.2, -2.0), GREEN, 0.4, 3.5, true)
		m.tpl_mark(c, "bucket", Vector3(-0.8, 0.06, 2.0))
	m.tpl_mark(c, "end", Vector3(-0.8, 0.06, -4.8))
	m.tpl_stand(c, Vector3(0.0, 0, -1.0), PI)
	m.tpl_stand(c, Vector3(0.3, 0, 2.5), 0.0)


## Concrete stairs up the east wall to a gated landing. The gate is chained.
static func build_works_stairwell(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	for i in 6:
		var h := 0.25 + i * 0.25
		var z := -0.75 - i * 0.5
		m._solid(room, Vector3(1.1, h, 0.5), Vector3(1.35, h / 2, z))
		D.box(room, Vector3(1.1, h, 0.5), Vector3(1.35, h / 2, z), D.mat("stone_dark"))
	m._solid(room, Vector3(0.05, 1.0, 3.0), Vector3(0.78, 1.5, -2.0))
	D.box(room, Vector3(0.05, 0.05, 3.2), Vector3(0.78, 1.6, -2.0), D.mat("iron"), Vector3(0.45, 0, 0))
	# The gate at the top of the flight
	for i in 5:
		D.box(room, Vector3(0.04, 1.6, 0.04), Vector3(0.9 + i * 0.22, 2.3, -3.6), D.mat("iron"))
	D.box(room, Vector3(1.1, 0.05, 0.05), Vector3(1.35, 3.05, -3.6), D.mat("iron"))
	P.sign(room, Vector3(-1.97, 3.05, -0.5), "sign_staff", 0.4, Vector3(1, 0, 0))
	if v == "chained":
		D.box(room, Vector3(0.9, 0.06, 0.06), Vector3(1.35, 2.0, -3.55), D.mat("steel"), Vector3(0, 0, 0.3))
		D.box(room, Vector3(0.12, 0.16, 0.06), Vector3(1.35, 1.95, -3.52), D.mat("brass"))
		m._light(room, Vector3(-0.6, 3.3, -2.0), FLUORO, 0.9, 7.0)
		m._light(room, Vector3(-0.6, 3.3, 2.0), FLUORO, 0.8, 7.0)
		m.tpl_mark(c, "step", Vector3(1.35, 1.03, -2.25))
	else:
		m._solid(room, Vector3(0.6, 0.6, 0.6), Vector3(0.0, 0.3, -3.4))
		P.crate(room, Vector3(0.0, 0.3, -3.4), Vector3(0.6, 0.6, 0.6), "crate")
		m._light(room, Vector3(-0.6, 3.3, 0.0), DIM, 0.7, 7.0, true)
		m.tpl_mark(c, "crate", Vector3(0.0, 0.63, -3.4))
	m.tpl_mark(c, "foot", Vector3(0.9, 0.06, 0.9))
	m.tpl_stand(c, Vector3(-0.4, 0, -0.5), PI / 2)
	m.tpl_stand(c, Vector3(0.0, 0, 2.4), PI)

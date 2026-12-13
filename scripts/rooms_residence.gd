extends RefCounted
## Random rooms of the Residence: the house upstairs, around the story rooms.
## The format is described in regions.gd. Keep furniture at least 1.6 m clear of every socket,
## used or not, so whichever doors tonight's plan opens can be walked through.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/dressing.gd")
const PL := preload("res://scripts/plants.gd")

const WARM := Color(1.0, 0.78, 0.5)
const DIM := Color(0.85, 0.7, 0.5)

const TEMPLATES := [
	{"id": "servants_passage", "name": "Servants' Passage", "region": "residence", "tags": ["corridor", "combat"],
		"size": Vector2(3, 12), "floor": "floor_hall", "wall": "wall_dorm", "ceil": "ceil_plaster_dark", "fixture": "pendant",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94), Vector3(-1.44, 0, 0.0)],
		"variants": ["bare", "carts"], "build": "build_servants_passage"},
	{"id": "portrait_gallery", "name": "Portrait Gallery", "region": "residence", "tags": ["corridor", "combat"],
		"size": Vector2(4, 12), "floor": "floor_foyer", "wall": "wall_foyer", "fixture": "pendant",
		"sockets": [Vector3(0, 0, -5.94), Vector3(0, 0, 5.94), Vector3(1.94, 0, -2.5), Vector3(-1.94, 0, 2.5)],
		"variants": ["lit", "sheeted"], "build": "build_portrait_gallery"},
	{"id": "linen_corridor", "name": "Linen Corridor", "region": "residence", "tags": ["corridor"],
		"size": Vector2(3, 10), "floor": "floor_dorm", "wall": "wall_dorm", "fixture": "pendant",
		"sockets": [Vector3(0, 0, -4.94), Vector3(0, 0, 4.94), Vector3(1.44, 0, 0.0)],
		"variants": ["folded", "spilled"], "build": "build_linen_corridor"},
	{"id": "study", "name": "The Study", "region": "residence", "tags": ["combat"],
		"size": Vector2(6, 6), "floor": "floor_records", "wall": "wall_records", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.94), Vector3(-2.94, 0, -1.0), Vector3(2.94, 0, -1.0)],
		"variants": ["tidy", "searched"], "build": "build_study"},
	{"id": "dining_room", "name": "Dining Room", "region": "residence", "tags": ["combat"],
		"size": Vector2(10, 6), "floor": "floor_welcome", "wall": "wall_welcome", "fixture": "pendant",
		"sockets": [Vector3(-4.94, 0, 0.0), Vector3(4.94, 0, 0.0), Vector3(0, 0, 2.94)],
		"variants": ["laid", "cleared"], "build": "build_dining_room"},
	{"id": "kitchen", "name": "Kitchen", "region": "residence", "tags": ["combat"],
		"size": Vector2(8, 6), "floor": "floor_infirmary", "wall": "wall_infirmary", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.94), Vector3(3.94, 0, 0.0), Vector3(0, 0, -2.94)],
		"variants": ["cold", "stewing"], "build": "build_kitchen"},
	{"id": "pantry", "name": "Pantry", "region": "residence", "tags": ["storage"],
		"size": Vector2(4, 4), "floor": "floor_stone", "wall": "wall_stairs", "ceil": "ceil_plaster_dark", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 1.94), Vector3(1.94, 0, 0.0)],
		"variants": ["stocked", "picked_over"], "build": "build_pantry"},
	{"id": "linen_closet", "name": "Linen Closet", "region": "residence", "tags": ["storage", "dead_end"],
		"size": Vector2(3, 3), "floor": "floor_dorm", "wall": "wall_dorm", "ceil": "ceil_plaster_dark", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 1.44)],
		"variants": ["shelved"], "build": "build_linen_closet"},
	{"id": "conservatory", "name": "Conservatory", "region": "residence", "tags": ["garden"],
		"size": Vector2(7, 7), "floor": "floor_stone", "wall": "wall_welcome", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 3.44), Vector3(-3.44, 0, 0.0)],
		"variants": ["overgrown", "potted"], "build": "build_conservatory"},
	{"id": "guest_writing_room", "name": "Guest Writing Room", "region": "residence", "tags": ["safe"],
		"size": Vector2(5, 5), "floor": "floor_records", "wall": "wall_records", "fixture": "pendant",
		"sockets": [Vector3(0, 0, 2.44), Vector3(2.44, 0, 0.0)],
		"variants": ["west_desk", "north_desk"], "build": "build_guest_writing_room"},
]


static func build_servants_passage(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._light(room, Vector3(0, 3.3, -3.0), DIM, 0.9, 7.0)
	m._light(room, Vector3(0, 3.3, 3.5), DIM, 0.7, 6.0, true)
	P.sign(room, Vector3(1.47, 2.0, -3.0), "poster", 0.5, Vector3(-1, 0, 0))
	if v == "carts":
		m._solid(room, Vector3(0.6, 0.9, 1.0), Vector3(1.05, 0.45, 2.4))
		P.cart(room, Vector3(1.05, 0, 2.4), Vector3(0.6, 0.9, 1.0))
		m.tpl_mark(c, "cart", Vector3(1.05, 0.93, 2.4))
		m.tpl_mark(c, "floor", Vector3(-0.9, 0.06, -3.6))
	else:
		m._solid(room, Vector3(0.5, 1.8, 1.4), Vector3(1.2, 0.9, -2.6))
		P.shelves(room, Vector3(1.2, 0.9, -2.6), Vector3(0.5, 1.8, 1.4), Vector3(-1, 0, 0), "books")
		m.tpl_mark(c, "shelf", Vector3(0.9, 0.06, -1.6))
		m.tpl_mark(c, "floor", Vector3(-0.9, 0.06, 3.4))
	m.tpl_stand(c, Vector3(0.3, 0, -1.5), PI)
	m.tpl_stand(c, Vector3(-0.3, 0, 2.0), 0.0)


static func build_portrait_gallery(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	for z in [-4.5, 0.5, 4.2]:
		P.picture(room, Vector3(-1.97, 2.1, z), Vector2(0.8, 1.0), "portrait", Vector3(1, 0, 0))
	for z in [-0.6, 4.2]:
		P.picture(room, Vector3(1.97, 2.1, z), Vector2(0.8, 1.0), "painting_a" if z < 0 else "painting_c", Vector3(-1, 0, 0))
	P.sconce(room, Vector3(-1.95, 2.6, -2.0), Vector3(1, 0, 0))
	if v == "sheeted":
		# Dust sheets over the frames and a bench. Only one lamp works.
		m._solid(room, Vector3(0.5, 0.5, 1.4), Vector3(-1.5, 0.25, -0.9))
		D.box(room, Vector3(0.55, 0.5, 1.45), Vector3(-1.5, 0.25, -0.9), D.mat("linen"))
		m._light(room, Vector3(0, 3.3, -3.0), DIM, 0.7, 7.0, true)
		m.tpl_mark(c, "bench", Vector3(-1.5, 0.53, -0.9))
	else:
		m._solid(room, Vector3(0.5, 0.45, 1.4), Vector3(-1.5, 0.22, -0.9))
		P.bench(room, Vector3(-1.5, 0, -0.9), Vector3(0.5, 0.45, 1.4), "wood_dark")
		m._light(room, Vector3(0, 3.3, -3.0), WARM, 1.0, 7.0)
		m._light(room, Vector3(0, 3.3, 3.0), WARM, 0.8, 7.0)
		m.tpl_mark(c, "bench", Vector3(-1.5, 0.48, -0.9))
	m.tpl_mark(c, "floor", Vector3(1.3, 0.06, 1.6))
	m.tpl_stand(c, Vector3(0.0, 0, 0.0), PI)


static func build_linen_corridor(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._light(room, Vector3(0, 3.3, 0.0), DIM, 0.9, 7.0, v == "spilled")
	m._solid(room, Vector3(0.6, 2.0, 1.4), Vector3(-1.15, 1.0, -2.6))
	P.shelves(room, Vector3(-1.15, 1.0, -2.6), Vector3(0.6, 2.0, 1.4), Vector3(1, 0, 0), "books")
	if v == "spilled":
		for i in 3:
			D.box(room, Vector3(0.7, 0.06, 0.5), Vector3(-0.4 + i * 0.35, 0.03, 2.0 - i * 0.5), D.mat("linen"), Vector3(0, i * 0.7, 0))
	m.tpl_mark(c, "shelf", Vector3(-0.7, 0.06, -2.6))
	m.tpl_mark(c, "floor", Vector3(0.9, 0.06, -3.4))
	m.tpl_stand(c, Vector3(0.2, 0, 2.4), PI)


static func build_study(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var desk := Vector3(0.0, 0, -2.0)
	m._table(room, desk, Vector3(1.6, 0.8, 0.8), "wood_dark")
	m._chair(room, desk + Vector3(0, 0, -0.7), PI, "wood", v == "searched")
	P.papers(room, desk + Vector3(0.4, 0.8, 0.0), 0.3)
	m._solid(room, Vector3(1.3, 2.2, 0.5), Vector3(-2.3, 1.1, 2.6))
	P.shelves(room, Vector3(-2.3, 1.1, 2.6), Vector3(1.3, 2.2, 0.5), Vector3(0, 0, -1), "books")
	P.armchair(room, Vector3(1.9, 0, 1.6), Vector3(-1, 0, -1))
	if v == "searched":
		for i in 4:
			P.papers(room, Vector3(-0.8 + i * 0.5, 0.02, 0.6 - i * 0.3), i * 0.9)
	m._light(room, Vector3(0.0, 3.2, -1.0), WARM, 1.2, 7.0)
	m.tpl_mark(c, "desk", desk + Vector3(-0.4, 0.83, 0.1))
	m.tpl_mark(c, "chair", Vector3(1.9, 0.45, 1.6))
	m.tpl_stand(c, Vector3(0.0, 0, 0.4), PI)


static func build_dining_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var t := Vector3(0, 0, -0.6)
	m._table(room, t, Vector3(5.0, 0.8, 1.2), "wood_dark")
	for i in 4:
		var x := -1.8 + i * 1.2
		m._chair(room, t + Vector3(x, 0, -0.9), 0.0, "wood")
		m._chair(room, t + Vector3(x, 0, 0.9), PI, "wood", v == "cleared" and i == 2)
	if v == "laid":
		for i in 5:
			P.mug(room, t + Vector3(-2.0 + i, 0.8, 0.2))
		P.candle(room, t + Vector3(0, 0.8, 0), 0.35)
	m._light(room, Vector3(-2.0, 3.3, -0.6), WARM, 1.0, 7.0)
	m._light(room, Vector3(2.0, 3.3, -0.6), WARM, 0.9, 7.0, true)
	P.picture(room, Vector3(0, 2.2, -2.97), Vector2(1.6, 1.0), "painting_b", Vector3(0, 0, 1))
	m.tpl_mark(c, "table", t + Vector3(1.6, 0.83, -0.2))
	m.tpl_mark(c, "corner", Vector3(3.9, 0.06, -2.3))
	m.tpl_stand(c, Vector3(-3.0, 0, 1.6), PI / 2)
	m.tpl_stand(c, Vector3(3.0, 0, 1.6), -PI / 2)


static func build_kitchen(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._solid(room, Vector3(0.7, 0.9, 3.6), Vector3(-3.6, 0.45, 0.0))
	P.cabinet(room, Vector3(-3.6, 0.45, 0.0), Vector3(0.7, 0.9, 3.6), Vector3(1, 0, 0), "painted_cream")
	m._table(room, Vector3(-0.8, 0, -0.2), Vector3(2.2, 0.85, 1.0), "wood_light")
	if v == "stewing":
		# Something green on the stove, still warm
		D.cyl(room, 0.25, 0.35, Vector3(-3.6, 1.07, -1.0), D.mat("steel_dark"), 8)
		D.cyl(room, 0.22, 0.02, Vector3(-3.6, 1.25, -1.0), D.mat("tonic", Vector2.ONE, Color.WHITE, 0.6), 8)
		m._light(room, Vector3(-3.0, 1.6, -1.0), Color(0.6, 1.0, 0.5), 0.6, 4.0, true)
	for i in 3:
		P.bottle(room, Vector3(-3.6, 0.9, 0.6 + i * 0.3), v == "stewing")
	m._light(room, Vector3(0, 3.3, 0), Color(0.95, 0.9, 0.8), 1.1, 8.0)
	m.tpl_mark(c, "counter", Vector3(-3.6, 0.93, 1.4))
	m.tpl_mark(c, "table", Vector3(-0.4, 0.88, -0.2))
	m.tpl_stand(c, Vector3(1.6, 0, -1.4), PI / 2)


static func build_pantry(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._solid(room, Vector3(0.5, 2.0, 2.6), Vector3(-1.7, 1.0, -0.2))
	P.shelves(room, Vector3(-1.7, 1.0, -0.2), Vector3(0.5, 2.0, 2.6), Vector3(1, 0, 0), "ledgers")
	m._solid(room, Vector3(0.6, 0.6, 0.6), Vector3(0.6, 0.3, -1.6))
	P.crate(room, Vector3(0.6, 0.3, -1.6), Vector3(0.6, 0.6, 0.6), "crate_tonic" if v == "stocked" else "crate")
	m._light(room, Vector3(0, 3.2, 0), DIM, 0.8, 5.0, v == "picked_over")
	m.tpl_mark(c, "crate", Vector3(0.6, 0.63, -1.6))
	m.tpl_mark(c, "shelf", Vector3(-1.2, 0.06, -1.0))


static func build_linen_closet(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	m._solid(room, Vector3(2.4, 2.0, 0.5), Vector3(0, 1.0, -1.2))
	P.shelves(room, Vector3(0, 1.0, -1.2), Vector3(2.4, 2.0, 0.5), Vector3(0, 0, 1), "books")
	m._light(room, Vector3(0, 3.0, 0), DIM, 0.6, 4.0, true)
	m.tpl_mark(c, "shelf", Vector3(0.6, 0.06, -0.6))
	m.tpl_mark(c, "corner", Vector3(-1.0, 0.06, -0.6))


## A glass room off the house. Healing grows here: bandages and the tonic's bitter herb.
static func build_conservatory(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var planters := [Vector3(2.4, 0.35, -2.4), Vector3(-2.2, 0.35, -2.4), Vector3(2.4, 0.35, 1.0)]
	for i in planters.size():
		var p: Vector3 = planters[i]
		m._solid(room, Vector3(1.2, 0.7, 1.2), p)
		var soil := PL.planter(room, p, Vector3(1.2, 0.7, 1.2))
		# The planter by the far wall holds a pickup: its plants keep to the back corners
		var spots := [Vector3(-0.4, 0, -0.4), Vector3(0.4, 0, -0.38)] if i == 1 \
			else [Vector3(-0.25, 0, -0.2), Vector3(0.28, 0, 0.05), Vector3(-0.1, 0, 0.3)]
		for k in spots.size():
			var at: Vector3 = soil + spots[k]
			var sd := i * 10 + k
			if v == "overgrown" and i == 1:
				PL.herb(room, at, 0.45, sd, "broad")
			elif v == "overgrown":
				PL.shrub(room, at, 0.34, 0.75 + 0.2 * (k % 2), sd, "broad")
			elif k == 0:
				PL.fern(room, PL.pot(room, at, 0.15, 0.26), 0.8, sd)
			else:
				PL.herb(room, at, 0.46, sd, "bitter" if k == 1 else "herb")
		if v == "overgrown":
			# Ivy has come off the planters and up the glass
			if i < 2:
				PL.vine(room, p + Vector3(0.4, -0.35, -1.1), 2.6, Vector3(0, 0, 1), i, 0.5)
			else:
				PL.vine(room, p + Vector3(1.1, -0.35, -0.3), 2.6, Vector3(-1, 0, 0), i, 0.5)
	m._table(room, Vector3(0.0, 0, -0.4), Vector3(1.4, 0.8, 0.7), "wood_light")
	m._light(room, Vector3(0, 3.3, -0.5), Color(0.8, 0.95, 1.0), 1.1, 8.0)
	m.tpl_mark(c, "garden_table", Vector3(0.2, 0.83, -0.4))
	m.tpl_mark(c, "garden_planter", Vector3(-2.2, 0.73, -2.4))
	m.tpl_mark(c, "garden_floor", Vector3(1.2, 0.06, 2.4))


## A small room for guests to write letters home in. The typewriter still works.
static func build_guest_writing_room(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void:
	var desk := Vector3(-1.6, 0, -0.6) if v == "west_desk" else Vector3(-0.4, 0, -1.8)
	var front := Vector3(1, 0, 0) if v == "west_desk" else Vector3(0, 0, 1)
	var size := Vector3(0.8, 0.8, 1.4) if v == "west_desk" else Vector3(1.4, 0.8, 0.8)
	m._table(room, desk, size, "wood")
	m._chair(room, desk + front * 0.75, D.yaw_to(-front))
	P.typewriter(room, desk + Vector3(0, 0.8, 0), front)
	P.clock(room, Vector3(0, 3.0, -2.47), Vector3(0, 0, 1))
	m._light(room, desk + Vector3(0, 2.0, 0) + front * 0.4, WARM, 1.6, 6.0)
	m._light(room, Vector3(1.0, 3.2, 1.0), Color(1.0, 0.85, 0.65), 0.5, 5.0)
	m.tpl_mark(c, "desk", desk + Vector3(0, 0.83, 0) - front * 0.25 + Vector3(front.z, 0, front.x) * 0.4)
	var at: Vector3 = (room.global_position as Vector3) + desk + front * 0.6
	m._add_interactable(
		func() -> Vector3: return at,
		1.3,
		func() -> String: return "Use typewriter",
		m._save_prompt)
	# The item box against the north wall, clear of the desk
	if v == "west_desk":
		m.add_item_box(room, Vector3(-0.6, 0, -2.2), Vector3(0, 0, 1))
	else:
		m.add_item_box(room, Vector3(-2.2, 0, -1.6), Vector3(1, 0, 0))

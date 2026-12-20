extends RefCounted
## What an open-air room has in place of a ceiling. The compound's yards, lanes and gardens are
## built like its rooms (four walls, fixed cameras up in the corners), so the top of every
## picture shows what is over the walls. Resident Evil 2 and 3 never leave that to bare sky:
## their street cameras look down, and what closes the top of the frame is more of the town,
## shop fronts, upper floors with a lit window, fences, trees, with the sky only in the gaps.
## So here: a stone coping on the wall, then the house's upper floors, outbuilding roofs and
## trees standing a few metres beyond it, and a dim sky far behind them, lighter at the
## horizon so the roofs and trees read dark against it.
##
## Random rooms stand 30 m apart (regions.gd STEP), so nothing here reaches more than 14 m from
## the room's middle. All of it is looks only, drawn at its own brightness (D.backdrop).

const D := preload("res://scripts/dressing.gd")

const WALL_H := 4.0
const WALL_T := 0.3
const REACH := 14.0     # the sky's four sides stand this far from the room's middle
const SKY_H := 18.0


## Dec 2026 (Jaime on the Pier: "It's within a building, there are walls. This should be an
## open area ... If it's an outdoor space there can be no walls"): each side of an open-air room
## says what stands at its edge (the template's "edges", keyed "-z", "+z", "-x", "+x"):
## "hedge": the hedge itself, the room's edge as before;
## "building": the side of a building you're standing outside, brick up past the picture, its
##   upper floors and windows right above the wall;
## "fence": iron railings on a low plinth, the ground running on beyond them into the dark;
## "water": nothing at all, open water out to the far bank.
## The player is held in by an invisible wall on the open sides (main._room_shell).
const SIDE_KEYS := ["-z", "-x", "+z", "+x"]   # side i faces into the room along n = (sin, 0, cos)(i * PI / 2)

static func kinds(wall_key: String, edges: Dictionary) -> Dictionary:
	var out := {}
	for k: String in SIDE_KEYS:
		out[k] = str(edges.get(k, "hedge" if wall_key == "wall_hedge" else "wall"))
	return out


static func is_open(kind: String) -> bool:
	return kind == "fence" or kind == "water"


static func build(room: Node3D, size_x: float, size_z: float, wall_key: String, edges := {}) -> void:
	var out := Node3D.new()
	out.name = "Outside"
	out.set_meta("lens_shell", true)   # scenery: no camera plans around it
	out.set_meta("one_piece", true)    # and merged into one mesh per material (dressing.merge)
	room.add_child(out)
	var hx := size_x / 2.0
	var hz := size_z / 2.0
	var r := RandomNumberGenerator.new()
	r.seed = hash("outside|%s|%.1f|%.1f" % [room.name, size_x, size_z])   # the same every night
	var garden := wall_key == "wall_hedge"
	var kind := kinds(wall_key, edges)
	var any_open: bool = kind.values().any(func(k) -> bool: return is_open(k))
	_wall_tops(room, hx, hz, wall_key, r, kind)
	# The sky: four sides and a lid
	var sky := D.backdrop("sky_night", Vector2.ZERO, false)
	for i in 4:
		var yaw := i * PI / 2.0
		var n := Vector3(sin(yaw), 0, cos(yaw))   # the way this side faces: into the room
		D.decal(out, Vector2(REACH * 2.0, SKY_H), -n * REACH + Vector3(0, SKY_H / 2.0 - 1.0, 0), sky, Vector3(0, yaw, 0))
	D.decal(out, Vector2(REACH * 2.0, REACH * 2.0), Vector3(0, SKY_H - 1.0, 0), D.backdrop("sky_top", Vector2(8, 8), false), Vector3(PI / 2.0, 0, 0))
	# What stands beyond each wall, in stretches of five to seven metres
	var house_side := r.randi_range(0, 3)
	for side in 4:
		var along := hx if side % 2 == 0 else hz     # half the wall's length
		var away := hz if side % 2 == 0 else hx      # how far the wall is from the middle
		var yaw := side * PI / 2.0
		var n := Vector3(sin(yaw), 0, cos(yaw))      # into the room
		var t := Vector3(cos(yaw), 0, -sin(yaw))     # along the wall
		var k: String = kind[SIDE_KEYS[side]]
		if k == "building":
			if str(edges.get("building_wall", "")) == "wall_boards":
				# A boathouse's plank end under its eave (the roof itself is over the cameras' heads)
				var roof := D.backdrop("roof_night", Vector2(1, 1))
				D.box(out, Vector3(along * 2.0 + 1.0, 0.2, 0.4), -n * (away + WALL_T) + Vector3(0, WALL_H + 0.08, 0), roof, Vector3(0, yaw, 0))
				_trees(out, -n * (away + 5.5), t, n, along * 2.0 + 6.0, r, 3)
				continue
			# The building whose side this is: its wall is the room's wall, its upper floors over it
			_house(out, -n * (away + WALL_T), yaw, along * 2.0 + 1.2, r.randf_range(9.0, 11.0), r, false)
			continue
		if k == "water":
			_water(out, n, t, away, along, r)
			continue
		var back := 0.0
		if k == "fence":
			_ground(out, n, away, along)
			back = 4.0   # what stands beyond stands back across the ground
		var from := -along - 3.0
		var first := true
		while from < along + 3.0:
			var w := r.randf_range(5.0, 7.0)
			var mid := from + w / 2.0
			var base := -n * (away + WALL_T + back) + t * mid
			var roll := r.randf()
			var house := (side == house_side and first) or roll < (0.12 if garden else 0.42)
			if house:
				_house(out, base - n * r.randf_range(2.2, 3.6), yaw, w + 0.4, r.randf_range(8.5, 11.0), r, garden)
			elif roll < 0.62 and not garden and not any_open:   # seen over open ground, a shed's roof fills the picture
				_shed(out, base - n * r.randf_range(1.6, 2.6), yaw, w - 0.8, r.randf_range(5.2, 6.2), r)
				_trees(out, base - n * 4.5, t, n, w, r, 2)
			else:
				_trees(out, base - n * r.randf_range(1.4, 2.4), t, n, w, r, 4 if garden else 3)
			first = false
			from += w
	# Scenery is drawn at its own brightness and stands outside the room's lamps: it casts no
	# shadow, so no lamp's shadow pass draws it a second time (the Deck's draw-call budget).
	for mi in out.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The top of the walls: a stone coping on brick, tufts standing up out of a hedge.
static func _wall_tops(room: Node3D, hx: float, hz: float, wall_key: String, r: RandomNumberGenerator, kind: Dictionary) -> void:
	if wall_key == "wall_hedge":
		var leaf := D.mat("wall_hedge", Vector2(2, 4))
		for side in 4:
			if kind[SIDE_KEYS[side]] != "hedge":
				continue
			var along := hx if side % 2 == 0 else hz
			var away := (hz if side % 2 == 0 else hx) + WALL_T / 2.0
			var x := -along
			while x < along:
				var w := r.randf_range(0.7, 1.5)
				var h := r.randf_range(0.12, 0.42)
				var at := Vector3(x + w / 2.0, WALL_H + h / 2.0, -away) if side % 2 == 0 else Vector3(-away, WALL_H + h / 2.0, x + w / 2.0)
				if side >= 2:
					at = Vector3(-at.x, at.y, -at.z)
				D.box(room, Vector3(w, h, WALL_T + 0.1) if side % 2 == 0 else Vector3(WALL_T + 0.1, h, w), at, leaf)
				x += w
		return
	if wall_key == "wall_rock":
		return
	var stone := D.mat("floor_stone", Vector2(2, 2), Color(0.8, 0.8, 0.84))
	var over := WALL_T + 0.16
	if kind["-z"] == "wall":
		D.box(room, Vector3(hx * 2 + over * 2, 0.14, over), Vector3(0, WALL_H + 0.07, -hz - WALL_T / 2.0), stone)
	if kind["+z"] == "wall":
		D.box(room, Vector3(hx * 2 + over * 2, 0.14, over), Vector3(0, WALL_H + 0.07, hz + WALL_T / 2.0), stone)
	if kind["-x"] == "wall":
		D.box(room, Vector3(over, 0.14, hz * 2), Vector3(-hx - WALL_T / 2.0, WALL_H + 0.07, 0), stone)
	if kind["+x"] == "wall":
		D.box(room, Vector3(over, 0.14, hz * 2), Vector3(hx + WALL_T / 2.0, WALL_H + 0.07, 0), stone)


## A stretch of the house: brick up past the top of the picture, two rows of windows (most
## dark, one or two with a lamp on), eaves, sometimes a chimney.
static func _house(out: Node3D, base: Vector3, yaw: float, w: float, h: float, r: RandomNumberGenerator, far: bool) -> void:
	var n := Vector3(sin(yaw), 0, cos(yaw))
	var t := Vector3(cos(yaw), 0, -sin(yaw))
	if far:
		base -= n * 3.0   # across the garden
	var brick := D.backdrop("facade_night", Vector2(4, 4))
	var body := D.box(out, Vector3(w, h, 1.0), base + Vector3(0, h / 2.0, 0) - n * 0.5, brick, Vector3(0, yaw, 0))
	body.set_meta("backdrop", "house")
	var roof := D.backdrop("roof_night", Vector2(1, 1))
	D.box(out, Vector3(w + 0.5, 0.3, 1.5), base + Vector3(0, h + 0.15, 0) - n * 0.4, roof, Vector3(0, yaw, 0))
	if r.randf() < 0.6:
		D.box(out, Vector3(0.8, 1.6, 0.7), base + Vector3(0, h + 0.9, 0) + t * r.randf_range(-w * 0.3, w * 0.3) - n * 0.6, brick, Vector3(0, yaw, 0))
	var cols := int(w / 2.2)
	var lit_one := r.randi_range(0, cols * 2)
	for row in 2:
		for c in cols:
			var x := (c - (cols - 1) / 2.0) * 2.2
			var lit := row * cols + c == lit_one or r.randf() < 0.1
			var key := "window_lit" if lit else "window_dark"
			D.decal(out, Vector2(1.0, 1.5), base + t * x + Vector3(0, 5.5 + row * 2.6, 0) + n * 0.02, D.backdrop(key), Vector3(0, yaw, 0))


## A low outbuilding: a blank brick end and a pitched slate roof.
static func _shed(out: Node3D, base: Vector3, yaw: float, w: float, h: float, r: RandomNumberGenerator) -> void:
	var n := Vector3(sin(yaw), 0, cos(yaw))
	var brick := D.backdrop("facade_night", Vector2(4, 4))
	var roof := D.backdrop("roof_night", Vector2(1, 1))
	D.box(out, Vector3(w, h, 1.0), base + Vector3(0, h / 2.0, 0) - n * 0.5, brick, Vector3(0, yaw, 0))
	# The roof slopes up and away from the room
	D.box(out, Vector3(w + 0.4, 0.16, 2.6), base + Vector3(0, h + 0.75, 0) - n * 1.2, roof, Vector3(-0.62, yaw, 0))
	D.box(out, Vector3(w + 0.4, 0.2, 0.3), base + Vector3(0, h + 0.05, 0) + n * 0.05, roof, Vector3(0, yaw, 0))


## Trees along a stretch: crowns and cypresses, some nearer than others.
static func _trees(out: Node3D, base: Vector3, t: Vector3, n: Vector3, w: float, r: RandomNumberGenerator, count: int) -> void:
	var yaw := atan2(n.x, n.z)
	for i in count:
		var tall := r.randf() < 0.4
		var h := r.randf_range(7.0, 9.5) if tall else r.randf_range(6.5, 9.0)
		var size := Vector2(h * 0.33, h) if tall else Vector2(h * 0.83, h)
		var at := base + t * ((i + 0.5) / count - 0.5) * w + t * r.randf_range(-0.5, 0.5) - n * r.randf_range(0.0, 2.4)
		D.decal(out, size, at + Vector3(0, h / 2.0 - 0.3, 0), D.backdrop("cypress_night" if tall else "tree_night", Vector2.ZERO, true, true), Vector3(0, yaw, 0))


## Beyond an open side: the ground running on past the fence, lit near it like the room's own
## floor and fading into dark grass further out.
static func _ground(out: Node3D, n: Vector3, away: float, along: float) -> void:
	var yaw := atan2(n.x, n.z)
	var floor_mat: Material = D.mat("floor_grass", Vector2(2, 2))
	var near := 3.0
	var wide := along * 2.0 + 6.0
	D.box(out, Vector3(wide, 0.2, near), -n * (away + near / 2.0) + Vector3(0, -0.1, 0), floor_mat, Vector3(0, yaw, 0))
	var far := REACH - away - near
	if far > 0.5:
		D.box(out, Vector3(REACH * 2.0, 0.2, far), -n * (away + near + far / 2.0) + Vector3(0, -0.12, 0), D.backdrop("ground_night", Vector2(2, 2)), Vector3(0, yaw, 0))


## Beyond a water side: open water out to the sky, a mud bank and a line of trees far across.
static func _water(out: Node3D, n: Vector3, t: Vector3, away: float, along: float, r: RandomNumberGenerator) -> void:
	var yaw := atan2(n.x, n.z)
	var depth := REACH - away
	D.box(out, Vector3(REACH * 2.0, 0.1, depth), -n * (away + depth / 2.0) + Vector3(0, -0.07, 0), D.backdrop("water_night", Vector2(4, 4)), Vector3(0, yaw, 0))
	# The far bank: a strip of mud and the trees on it, low against the sky
	D.box(out, Vector3(REACH * 2.0, 0.3, 1.2), -n * (REACH - 1.0) + Vector3(0, 0.0, 0), D.backdrop("ground_night", Vector2(2, 2)), Vector3(0, yaw, 0))
	_trees(out, -n * (REACH - 1.2), t, n, REACH * 2.0, r, 6)


## Iron railings on a low brick plinth along every "fence" side, with a stone post every few
## metres, broken only where a gate (a door) stands. `gaps` are the doors' places in the room.
static func fences(room: Node3D, size_x: float, size_z: float, kind: Dictionary, gaps: Array) -> void:
	var f := Node3D.new()
	f.name = "Fences"
	f.set_meta("lens_shell", true)   # low and see-through: no camera plans around it
	room.add_child(f)
	var hx := size_x / 2.0
	var hz := size_z / 2.0
	var iron := D.mat("iron")
	var plinth := D.mat("wall_brick", Vector2(2, WALL_H))
	var cap := D.mat("stone")
	for side in 4:
		if kind[SIDE_KEYS[side]] != "fence":
			continue
		var along := hx if side % 2 == 0 else hz
		var away := (hz if side % 2 == 0 else hx) + WALL_T / 2.0
		var yaw := side * PI / 2.0
		var n := Vector3(sin(yaw), 0, cos(yaw))
		var t := Vector3(cos(yaw), 0, -sin(yaw))
		# Where the railings stop: the doors on this side, and the corners
		var cuts: Array = []
		for g: Vector3 in gaps:
			var gn := Vector3(g.x, 0, g.z)
			if absf(gn.dot(-n) - (away - WALL_T / 2.0)) < 0.3:
				cuts.append(gn.dot(t))
		var x := -along - WALL_T
		var end := along + WALL_T
		var bar_x := x
		while bar_x <= end + 0.001:
			var blocked := cuts.any(func(c: float) -> bool: return absf(bar_x - c) < 0.95)
			if not blocked:
				var at := -n * away + t * bar_x
				D.box(f, Vector3(0.035, 1.5, 0.035), at + Vector3(0, 1.1, 0), iron)
			bar_x += 0.16
		# Plinth, rails and posts, in runs between the cuts
		var runs: Array = [[x, end]]
		for c: float in cuts:
			var next: Array = []
			for run: Array in runs:
				if c - 0.95 > run[0] + 0.05:
					next.append([run[0], c - 0.95])
				if c + 0.95 < run[1] - 0.05:
					next.append([c + 0.95, run[1]])
			runs = next
		for run: Array in runs:
			var a: float = run[0]
			var b: float = run[1]
			var mid := -n * away + t * ((a + b) / 2.0)
			var len := b - a
			var size := Vector3(len, 0.4, 0.34) if side % 2 == 0 else Vector3(0.34, 0.4, len)
			D.box(f, size, mid + Vector3(0, 0.2, 0), plinth)
			D.box(f, Vector3(size.x + (0.04 if side % 2 == 0 else 0.06), 0.06, size.z + (0.06 if side % 2 == 0 else 0.04)), mid + Vector3(0, 0.43, 0), cap)
			for y in [0.95, 1.75]:
				D.box(f, Vector3(len, 0.04, 0.05) if side % 2 == 0 else Vector3(0.05, 0.04, len), mid + Vector3(0, y, 0), iron)
			var posts := maxi(1, int(round(len / 2.6)))
			for i in posts + 1:
				var p := -n * away + t * lerpf(a, b, float(i) / posts)
				D.box(f, Vector3(0.3, 1.9, 0.3), p + Vector3(0, 0.95, 0), cap)
				D.box(f, Vector3(0.36, 0.08, 0.36), p + Vector3(0, 1.94, 0), D.mat("stone_dark"))
	for mi in f.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

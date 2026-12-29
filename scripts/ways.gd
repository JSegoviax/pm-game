extends RefCounted
## The ways round a room's furniture, for whoever is after the reporter (a playtest, Dec 29: "Zombie
## never moves due to obtacles"; Jaime: "the enemy needs to get around obstacles, cant just get
## stuck"). Until then they felt their way along what was in front of them, which gets round a table
## and not out from between two beds and a wall.
##
## One map a room and body width: Godot's own navigation mesh, baked from what's solid in there when
## somebody first needs it (`ready_room`, in the dark of a door, so the pause doesn't show). It
## costs about 20 ms, so it's kept, and made again only when something in the room has moved.
## `find()` gives the corners to walk by. resident.gd `_way_round` does the walking.

const CELL := 0.05
const STEP_UP := 0.2       # they walk up this much: a low flat thing's sloped side, a step's ramp
const SLOPE := 46.0
const TIPPED := 0.69       # a box standing less upright than this (46 degrees) has been knocked over
const ROOM_TO_SPARE := 0.05
const NEAR_ENOUGH := 0.25
const KEEP := 8            # maps kept at once: the last few rooms you were in
const LOOK_AGAIN := 1.0    # seconds before asking whether anything has moved

static var _maps := {}     # "room box:radius" -> {map, region, mesh, sig, used, looked}


## Where to walk to get from `from` to `to` in the room `box`: the corners, the last one `to` or the
## nearest place to it that can be got to. Empty when the room can't be read.
## It keeps a few centimetres off the furniture where there's room to, since a shoulder can catch on
## a corner it only just clears, and squeezes by where there isn't.
static func find(world: World3D, box: AABB, radius: float, from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for wide: float in [ROOM_TO_SPARE, 0.0]:
		var m := _map_of(world, box, radius + wide)
		if m.is_empty():
			return out
		var way := NavigationServer3D.map_get_path(m.map, from, to, true)
		if way.is_empty():
			continue
		var short := _flat(way[-1] - to)
		if out.is_empty() or short < _flat(out[-1] - to) - 0.1:
			out = way
		# Good enough, unless it starts from somewhere the wide way doesn't go
		if short < NEAR_ENOUGH and _flat(way[0] - from) < NEAR_ENOUGH:
			return way
	return out


## Once in a long while the floor itself takes hold of a body: standing within a hair of it, Godot's
## slide spends all its tries on the floor and moves nobody, whichever way they turn, for good. (It
## happened on 4 of the 5,388 walks in tests/test_ways_round.gd.) A centimetre up and they walk on.
## Call it after a move_and_slide that should have gone somewhere, or before the next one.
static func free_feet(b: CharacterBody3D) -> bool:
	if b.get_last_motion().length_squared() > 1e-8 or b.get_slide_collision_count() < 3:
		return false
	for i in b.get_slide_collision_count():
		if b.get_slide_collision(i).get_normal().y < 0.99:
			return false
	b.global_position.y += 0.01
	return true


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## Makes the room's map now if there isn't one, or if something in there has moved.
static func ready_room(world: World3D, box: AABB, radius: float) -> void:
	doubt(box, radius)
	_map_of(world, box, radius + ROOM_TO_SPARE)


## Something doesn't fit what the map says: look at the room again the next time it's asked.
static func doubt(box: AABB, radius: float) -> void:
	for r: float in [radius, radius + ROOM_TO_SPARE]:
		if _maps.has(_key(box, r)):
			_maps[_key(box, r)].looked = -INF


## The compound is going: so are its maps.
static func clear() -> void:
	for k in _maps:
		_drop(_maps[k])
	_maps = {}


static func _drop(m: Dictionary) -> void:
	NavigationServer3D.free_rid(m.region)
	NavigationServer3D.free_rid(m.map)


static func _key(box: AABB, radius: float) -> String:
	return "%s:%.2f" % [box, radius]


static func _map_of(world: World3D, box: AABB, radius: float) -> Dictionary:
	if world == null or box.size == Vector3.ZERO:
		return {}
	var key := _key(box, radius)
	var now := Time.get_ticks_msec() / 1000.0
	var m: Dictionary = _maps.get(key, {})
	if not m.is_empty() and now - float(m.looked) < LOOK_AGAIN:
		m.used = now
		return m
	var solids := _solids(world, box)
	var sig := hash(solids)
	if not m.is_empty() and m.sig == sig:
		m.used = now
		m.looked = now
		return m
	if solids.is_empty():
		return {}
	if m.is_empty():
		if _maps.size() >= KEEP:
			var oldest = null
			for k in _maps:
				if oldest == null or float(_maps[k].used) < float(_maps[oldest].used):
					oldest = k
			_drop(_maps[oldest])
			_maps.erase(oldest)
		m = {"map": NavigationServer3D.map_create(), "region": NavigationServer3D.region_create()}
		NavigationServer3D.map_set_cell_size(m.map, CELL)
		NavigationServer3D.map_set_cell_height(m.map, CELL)
		NavigationServer3D.map_set_use_async_iterations(m.map, false)
		NavigationServer3D.region_set_use_async_iterations(m.region, false)
		NavigationServer3D.map_set_active(m.map, true)
		NavigationServer3D.region_set_map(m.region, m.map)
		_maps[key] = m
	m.sig = sig
	m.used = now
	m.looked = now
	m.mesh = _bake(solids, box, radius)
	NavigationServer3D.region_set_navigation_mesh(m.region, m.mesh)
	NavigationServer3D.map_force_update(m.map)
	return m


## Everything solid that stands still in the room: [[shape, where], ...], always in the same order.
static func _solids(world: World3D, box: AABB) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = box.size + Vector3(0.6, 0.0, 0.6)
	q.shape = b
	q.transform = Transform3D(Basis(), box.get_center())
	q.collision_mask = 1
	var out := []
	for hit: Dictionary in world.direct_space_state.intersect_shape(q, 1024):
		var body := hit.collider as StaticBody3D
		if body == null:
			continue   # people get out of the way, or are gone round
		var owner_ := body.shape_find_owner(hit.shape)
		var shape := body.shape_owner_get_shape(owner_, 0)
		out.append([body.get_instance_id(), int(hit.shape), shape, body.global_transform * body.shape_owner_get_transform(owner_)])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	return out


static func _bake(solids: Array, box: AABB, radius: float) -> NavigationMesh:
	var src := NavigationMeshSourceGeometryData3D.new()
	for s: Array in solids:
		var shape: Shape3D = s[2]
		var at: Transform3D = s[3]
		if shape is BoxShape3D and at.basis.y.normalized().y < TIPPED:
			# Knocked over: nobody climbs it, however low its edge lies. The ground under it is shut off.
			var h := (shape as BoxShape3D).size * 0.5
			var under := PackedVector2Array()
			var low := INF
			var high := -INF
			for i in 8:
				var c := at * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)
				under.append(Vector2(c.x, c.z))
				low = minf(low, c.y)
				high = maxf(high, c.y)
			var foot := PackedVector3Array()
			for c in Geometry2D.convex_hull(under):
				foot.append(Vector3(c.x, 0, c.y))
			foot.resize(foot.size() - 1)   # it ends where it began
			src.add_projected_obstruction(foot, low - 0.2, high - low + 0.4, false)
		elif shape is BoxShape3D:
			src.add_faces(_box_faces((shape as BoxShape3D).size), at)
		elif shape is ConvexPolygonShape3D or shape is ConcavePolygonShape3D:
			src.add_faces(_hull_faces(shape), at)
		elif shape is CylinderShape3D or shape is CapsuleShape3D or shape is SphereShape3D:
			var r: float = shape.radius
			var tall: float = shape.height if not shape is SphereShape3D else r * 2.0
			var ring := PackedVector3Array()
			for i in 8:
				ring.append(at.origin + Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)) * r)
			src.add_projected_obstruction(ring, at.origin.y - tall * 0.5 - 0.1, tall + 0.3, false)
	var nm := NavigationMesh.new()
	nm.cell_size = CELL
	nm.cell_height = CELL
	nm.agent_radius = floorf(radius / CELL + 0.01) * CELL   # whole cells, or it warns
	nm.agent_height = 1.6
	nm.agent_max_climb = STEP_UP
	nm.agent_max_slope = SLOPE
	nm.region_min_size = 2.0
	nm.filter_baking_aabb = box
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	return _floor_only(nm)


## The mesh without its islands: the top of every bed and table is flat enough to stand on, and so is
## the floor shut in under a cupboard. Only what joins up with the most floor is kept (a platform with
## steps up to it does).
static func _floor_only(nm: NavigationMesh) -> NavigationMesh:
	var v := nm.get_vertices()
	var n := nm.get_polygon_count()
	var root := range(n)
	var find_root := func(i: int) -> int:
		while root[i] != i:
			root[i] = root[root[i]]
			i = root[i]
		return i
	var edges := {}
	var area := []
	for i in n:
		var p := nm.get_polygon(i)
		var a := 0.0
		for k in p.size():
			var x := Vector3i((v[p[k]] / 0.02).round())
			var y := Vector3i((v[p[(k + 1) % p.size()]] / 0.02).round())
			var e := [x, y] if x < y else [y, x]
			if edges.has(e):
				root[find_root.call(i)] = find_root.call(edges[e])
			else:
				edges[e] = i
			if k >= 2:
				a += (v[p[k - 1]] - v[p[0]]).cross(v[p[k]] - v[p[0]]).length() * 0.5
		area.append(a)
	var whole := {}
	for i in n:
		var r: int = find_root.call(i)
		whole[r] = float(whole.get(r, 0.0)) + float(area[i])
	var most := -1
	for r: int in whole:
		if most < 0 or whole[r] > whole[most]:
			most = r
	var keep := range(n).filter(func(i: int) -> bool: return find_root.call(i) == most).map(func(i: int) -> PackedInt32Array: return nm.get_polygon(i))
	nm.clear_polygons()
	for p in keep:
		nm.add_polygon(p)
	return nm


static func _box_faces(size: Vector3) -> PackedVector3Array:
	var h := size * 0.5
	var p := []
	for i in 8:
		p.append(Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	var out := PackedVector3Array()
	for f: Array in [[2, 3, 7, 6], [0, 4, 5, 1], [0, 1, 3, 2], [4, 6, 7, 5], [0, 2, 6, 4], [1, 5, 7, 3]]:
		out.append_array([p[f[0]], p[f[1]], p[f[2]], p[f[0]], p[f[2]], p[f[3]]])
	return out


static func _hull_faces(shape: Shape3D) -> PackedVector3Array:
	if shape is ConcavePolygonShape3D:
		return (shape as ConcavePolygonShape3D).get_faces()
	var pts := (shape as ConvexPolygonShape3D).points
	if pts.size() == 8:   # main.gd _shape_for: the top, then the foot of its sloped sides
		var out := PackedVector3Array()
		for f: Array in [[0, 1, 2, 3], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]:
			out.append_array([pts[f[0]], pts[f[1]], pts[f[2]], pts[f[0]], pts[f[2]], pts[f[3]]])
		return out
	return shape.get_debug_mesh().get_faces()

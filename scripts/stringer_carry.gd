extends Node
## Two of the members come for the man in the raincoat, and take him down to the lab (Jaime, Dec 28:
## "i think this scene should include the Kept coming and taking the body down to the lab").
## stringer.gd starts it: when he has been asked about and looked at, when the reporter waits too long,
## or when they try to leave, so nobody misses it. It's the last thing before the house wakes.
##
## They come in by the door that leads to the lab the shortest way, go round to his head and his feet,
## lift, and carry him out by the same door, one of them walking backwards. The two are only here for
## this: bodies without a resident behind them, so nothing they do can be shot at or go wrong in a
## room full of furniture. What drips from him stays on the floor, there and in the Lab Corridor, as
## far as the door he went in by.

const MODEL := preload("res://scripts/character_model.gd")
const FITTINGS := preload("res://scripts/fittings.gd")

const HEAD_END := -0.98       # where the two of them stand, along him (stringer.gd _in)
const FEET_END := 1.06
const PACE := 1.25            # metres a second, coming in
const LADEN := 0.82           # and with him between them
const UP := 0.46              # how high he hangs
const GRID := 0.3
const KEEP_OFF := 1.0         # how far the reporter stands from where they walk
const GOAL := "Lab Corridor"

var main: Node3D
var s: Node                   # stringer.gd
var on := false
var men: Array = []           # [{m, phase}]: at his head, at his feet
var _door := {}
var _free := {}
var _trail: MultiMeshInstance3D
var _lens: Camera3D           # the room's camera they are being shown from
var _shot := 0.0              # for how long


# ---------------------------------------------------------------- the way

## The room door `d` is in.
func _room_of(d: Dictionary) -> String:
	return main._room_at((d.pos as Vector3) + (d._inward as Vector3) * 0.8)


## The door of his room that gets to the lab in the fewest rooms, not back through this one. The
## lift only if it has its fuse.
func way_out(room: String) -> Dictionary:
	var next := {"Basement Stairs": ["Cold Storage"]}   # the gate, which isn't a door like the rest
	var here := []
	for d in main.door_dicts:
		if str(d.get("flag", "")) == "never_open" or (d.has("ride") and not GameState.world(str(d.get("flag", "")))):
			continue
		var from := _room_of(d)
		if not next.has(from):
			next[from] = []
		next[from].append(str(d.room))
		if from == room:
			here.append(d)
	var best := {}
	var least := 1000
	for d in here:
		var n := _rooms_between(next, str(d.room), room)
		if n < least or (n == least and _far(d.pos) > _far(best.pos)):
			least = n
			best = d
	return best


func _far(p: Vector3) -> float:
	return main.player.global_position.distance_to(p)


func _rooms_between(next: Dictionary, from: String, but: String) -> int:
	var seen := {from: 0, but: -1}
	var todo := [from]
	while not todo.is_empty():
		var r: String = todo.pop_front()
		if r == GOAL:
			return seen[r]
		for n: String in next.get(r, []):
			if not seen.has(n):
				seen[n] = int(seen[r]) + 1
				todo.append(n)
	return 999


## A way on foot from `a` to `b` round the furniture and, `round_him`, round the man on the floor.
## Empty if there's none.
func _walk_way(a: Vector3, b: Vector3, round_him: bool) -> PackedVector3Array:
	var cell := func(p: Vector3) -> Vector2i: return Vector2i(roundi((p.x - b.x) / GRID), roundi((p.z - b.z) / GRID))
	var at := func(c: Vector2i) -> Vector3: return Vector3(b.x + c.x * GRID, s._at.y, b.z + c.y * GRID)
	var start: Vector2i = cell.call(a)
	var goal := Vector2i.ZERO
	var from := {goal: goal}
	var todo: Array[Vector2i] = [goal]
	var i := 0
	while i < todo.size() and not from.has(start):
		var c := todo[i]
		i += 1
		for x in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var n: Vector2i = c + x
			if from.has(n) or (n != start and not _clear(at.call(n), round_him)):
				continue
			from[n] = c
			todo.append(n)
	if not from.has(start):
		return PackedVector3Array()
	var steps := PackedVector3Array([a])
	var c := start
	while c != goal:
		c = from[c]
		steps.append(at.call(c))
	# Straight wherever the floor is clear between two of them
	var out := PackedVector3Array([steps[0]])
	var k := 0
	while k < steps.size() - 1:
		var far := k + 1
		for j in range(steps.size() - 1, k + 1, -1):
			if _straight(steps[k], steps[j], round_him):
				far = j
				break
		out.append(steps[far])
		k = far
	return out


func _straight(a: Vector3, b: Vector3, round_him: bool) -> bool:
	var n := ceili(a.distance_to(b) / 0.2)
	for i in range(1, n):
		if not _clear(a.lerp(b, float(i) / n), round_him):
			return false
	return true


func _clear(p: Vector3, round_him: bool) -> bool:
	if round_him:
		var l: Vector3 = (p - s._at).rotated(Vector3.UP, -s._yaw)
		if absf(l.x) < 0.42 and absf(l.z) < 0.85:
			return false
	var k := Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0))
	if not _free.has(k):
		var box: AABB = main._bounds[s._room]
		_free[k] = box.grow(-0.25).has_point(Vector3(p.x, box.get_center().y, p.z)) and main._free_spot(Vector3(p.x, s._at.y, p.z))
	return _free[k]


static func length(way: PackedVector3Array) -> float:
	var n := 0.0
	for i in range(1, way.size()):
		n += way[i - 1].distance_to(way[i])
	return n


## `d` metres along `way`.
static func _along(way: PackedVector3Array, d: float) -> Vector3:
	for i in range(1, way.size()):
		var n := way[i - 1].distance_to(way[i])
		if d <= n:
			return way[i - 1].lerp(way[i], clampf(d / maxf(n, 0.001), 0.0, 1.0))
		d -= n
	return way[-1]


## Everything it takes, worked out before anyone moves. {} if it can't be done in this room.
func plan(again := false) -> Dictionary:
	if not again:
		_free = {}
	var d := way_out(s._room)
	if d.is_empty():
		return {}
	var step: Vector3 = (d.pos as Vector3) + (d._inward as Vector3) * 0.62
	step.y = s._at.y
	var ends := [s._in(Vector3(0, 0, HEAD_END)), s._in(Vector3(0, 0, FEET_END))]
	var ins := []
	var out := PackedVector3Array()
	var lead := 0
	for i in 2:
		var way := _walk_way(ends[i], step, true)
		if way.is_empty():
			return {}
		if out.is_empty() or length(way) < length(out):
			out = way
			lead = i
		var back := way.duplicate()
		back.reverse()
		ins.append(back)
	return {"door": d, "ends": ends, "ins": ins, "out": out, "lead": lead, "step": step}


# ---------------------------------------------------------------- the carry

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## They come, and they take him. False if there was no way to do it (then he's only gone, later).
func play() -> bool:
	var p := plan()
	if p.is_empty():
		GameState.log_event("stringer", {"what": "no way to carry him out"})
		return false
	on = true
	_door = p.door
	var pl: Node3D = main.player
	var beats: Node = main.story.beats
	pl.frozen = true
	main.hud.show_message("")
	GameState.log_event("stringer", {"what": "they come for him", "door": str(_door.room)})
	Sfx.play_at("door_open", _door.pos, 0.0)
	var ames: Node3D = s.ames
	ames.occupied = true
	ames.held_until = INF
	ames.eyes_to = (p.step as Vector3) + Vector3(0, 1.5, 0)
	# Ames looks round at the door. The reporter gets out of the way while he does
	beats.cut(s._lens, ames.global_position + Vector3(0, 1.25, 0), 6.0, 42.0)
	_stand_aside(p)
	for i in 2:
		var m := MODEL.new()
		m.name = "Bearer%d" % i
		main.add_child(m)
		m.build_kind("member", ["bearer_5", "bearer_3"][i])   # neither of them looks like Ames
		m.gait = m.GAIT.duplicate()
		m.idle_life = true
		beats._share_layers(m)
		m.global_position = p.step
		m.visible = false
		men.append({"m": m, "phase": 0.0, "step": 0.0})
	await _wait(1.1)
	_film([p.step, s._at])
	await _come_in(p)
	_close_shot()
	await _lift()
	await s._say("stringer.taken.1")
	await s._say("stringer.taken.2")
	await _take_him(p)
	for b in men:
		b.m.queue_free()
	men = []
	on = false
	return true


## The room's camera that sees most of `points`, and no other for a second and a half.
func _film(points: Array, delta := 0.0) -> void:
	_shot += delta
	if _shot < 1.5 and delta > 0.0:
		return
	var best: Camera3D = null
	var most := -1.0
	for z in main.zones:
		if z.room != s._room:
			continue
		var c: Camera3D = z.camera
		var seen := 0.4 if c == _lens else 0.0   # it takes something to change it
		for q: Vector3 in points:
			var at := q + Vector3(0, 1.2, 0)
			if c.is_position_in_frustum(at) and c.is_position_in_frustum(q + Vector3(0, 0.3, 0)) and s._sees(c.global_position, at, AABB()):
				seen += 1.0
		if seen > most:
			most = seen
			best = c
	if best != null and (best != _lens or _shot > 4.0 or delta == 0.0):
		_lens = best
		_shot = 0.0
		main.story.beats.cut(best.global_position, best.global_position - best.global_basis.z * 4.0, 6.0, best.fov)


## The lift from close by: from the side Ames isn't on, with neither of the two in the way.
func _close_shot() -> void:
	var box: AABB = main._bounds[s._room]
	for l: Vector3 in [Vector3(1.95, 0.95, 0.0), Vector3(1.75, 1.05, 0.25), Vector3(1.75, 1.05, -0.25), Vector3(1.5, 1.45, 0.4), Vector3(1.5, 1.45, -0.4)]:
		if s._sees(s._in(l), s._in(Vector3(0, 0.3, 0)), box) and main.player.global_position.distance_to(s._in(l)) > 0.6:
			main.story.beats.cut(s._in(l), s._in(Vector3(0.0, 0.62, 0.0)), 6.0, 62.0)
			return


## The nearest bit of floor that isn't in their way.
func _stand_aside(p: Dictionary) -> void:
	var pl: Node3D = main.player
	var road := PackedVector3Array()
	for way: PackedVector3Array in [p.out, p.ins[0], p.ins[1]]:
		var n := length(way)
		for i in ceili(n / 0.3) + 1:
			road.append(_along(way, i * 0.3))
	for z in [HEAD_END - 0.2, -0.5, 0.0, 0.5, FEET_END + 0.2]:
		road.append(s._in(Vector3(0, 0, z)))
	road.append(s.ames.global_position)
	var gap := func(q: Vector3) -> float:
		var least := INF
		for r in road:
			least = minf(least, Vector2(q.x - r.x, q.z - r.z).length())
		return least
	var best := pl.global_position
	if gap.call(best) < KEEP_OFF:
		var cost := INF
		for q: Vector3 in main._floor_points(s._room, AABB(), 0.4):
			if absf(q.y - s._at.y) > 0.3 or not main._free_spot(q):
				continue
			var c: float = q.distance_to(pl.global_position) + 6.0 * maxf(0.0, KEEP_OFF - gap.call(q))
			if c < cost:
				cost = c
				best = q
		pl.global_position = Vector3(best.x, pl.global_position.y, best.z)
		pl.velocity = Vector3.ZERO
	pl.face_point(s._at)


## One step of the walk for bearer `b`: to `to`, facing `face`, `walking` or stood.
func _put(b: Dictionary, to: Vector3, face: Vector3, delta: float, walking: bool) -> void:
	var m: Node3D = b.m
	var gone := Vector2(to.x - m.global_position.x, to.z - m.global_position.z).length()
	m.global_position = Vector3(to.x, s._at.y, to.z)
	if face.length() > 0.01:
		m.rotation.y = lerp_angle(m.rotation.y, atan2(-face.x, -face.z), 1.0 - exp(-9.0 * delta))
	b.phase += gone * m.stride_rate(0.0)
	b.step += gone
	if b.step > 0.62:
		b.step = 0.0
		Sfx.play_at("step_" + ("stone" if s._outside() else "tile" if s._room == "Infirmary" else "wood"), to, -7.0)
	m.animate(b.phase, walking and gone > 0.0001, false, delta)


func _come_in(p: Dictionary) -> void:
	var t := 0.0
	var done := false
	while not done:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		t += delta
		_film([men[0].m.global_position, men[1].m.global_position, s._at], delta)
		done = true
		for i in 2:
			var way: PackedVector3Array = p.ins[i]
			# Whoever has further to go is first through the door
			var first: bool = length(way) > length(p.ins[1 - i]) or (length(way) == length(p.ins[1 - i]) and i == 0)
			var d := (t - (0.0 if first else 0.8)) * PACE
			men[i].m.visible = d > 0.0
			var all := length(way)
			if d < all:
				var here := _along(way, maxf(d, 0.0))
				_put(men[i], here, _along(way, d + 0.25) - here, delta, true)
				done = false
			else:
				var to_him: Vector3 = s._at - way[-1]
				_put(men[i], way[-1], to_him, delta, false)
				if absf(angle_difference(men[i].m.rotation.y, atan2(-to_him.x, -to_him.z))) > 0.05:
					done = false


## Down together, a grip, and up.
func _lift() -> void:
	main.interactables.erase(s._entry)
	for b in men:
		b.m.play("haul_lift", {"fade": 0.2, "out": 0.3})
	var t := 0.0
	var wet := false
	while t < 3.0:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		t += delta
		var u := smoothstep(1.45, 2.6, t)
		if is_instance_valid(s.body):
			s.body.hang(u, UP * u)
		if t > 2.0:
			for b in men:
				b.m.carry = {"idle": "haul_hold"}
		if t > 1.6 and not wet:
			wet = true
			Sfx.play_at("well_splash", s._at, -8.0)
		for b in men:
			_put(b, b.m.global_position, Vector3.ZERO, delta, false)


## Out with him: the one in front goes backwards, and he comes after.
func _take_him(p: Dictionary) -> void:
	var lead: int = p.lead
	var way: PackedVector3Array = p.out
	var apart := FEET_END - HEAD_END
	var all := length(way)
	var was: Transform3D = Transform3D(Basis(Vector3.UP, s._yaw), s._at).affine_inverse() * (s.body as Node3D).global_transform
	var tail: Vector3 = p.ends[1 - lead]
	men[lead].m.backing = true
	s.ames.eyes_to = Vector3.INF
	var drops := PackedVector3Array()
	var d := 0.0
	var dark := false
	_film([s._at, p.ends[0], p.ends[1], p.step])
	while d < all + 0.1:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		_film([men[0].m.global_position, men[1].m.global_position, s._at.lerp(p.step, 0.5) if d < 1.0 else p.step], delta)
		d += LADEN * delta * smoothstep(0.0, 0.5, d + 0.05)
		var front := _along(way, d)
		# The one behind is pulled along after, at arm's length and a man apart
		var pull := (tail - front) * Vector3(1, 0, 1)
		tail = front + pull.normalized() * apart
		_put(men[lead], front, tail - front, delta, true)
		_put(men[1 - lead], tail, front - tail, delta, true)
		var head := front if lead == 0 else tail
		var feet := tail if lead == 0 else front
		var line := (feet - head) * Vector3(1, 0, 1)
		var mid := head + line * (-HEAD_END / apart)
		var sway := 0.05 * sin(float(men[lead].phase))
		s.body.global_transform = Transform3D(Basis(Vector3.UP, atan2(line.x, line.z)), Vector3(mid.x, s._at.y, mid.z)) * was
		s.body.hang(1.0, UP + 0.012 * sin(float(men[lead].phase) * 2.0), sway)
		if drops.is_empty() or drops[-1].distance_to(Vector3(mid.x, s._at.y, mid.z)) > 0.5:
			drops.append(Vector3(mid.x, s._at.y, mid.z))
			drip(drops)
		# The picture goes dark as the one in front has his back to the door
		if not dark and d > all - LADEN * 0.35:
			dark = true
			main.hud.fade(1.0, 0.45)
	if not dark:
		main.hud.fade(1.0, 0.45)
	await _wait(0.5)
	Sfx.play_at("door_close", _door.pos, 0.0)
	drops.append(p.step)
	drip(drops)
	GameState.flags["stringer_trail"] = Array(drops).map(func(q: Vector3) -> Array: return [snappedf(q.x, 0.01), snappedf(q.y, 0.01), snappedf(q.z, 0.01)])
	GameState.flags["stringer_way"] = str(_door.room)


# ---------------------------------------------------------------- what he leaves

## Drops along `points`: one draw, however many. Outdoors the rain has them at once.
func drip(points: PackedVector3Array) -> void:
	if points.is_empty() or s._outside():
		return
	if _trail == null:
		_trail = _puddles("StringerTrail", 64)
	_lay(_trail, points)


func _puddles(name_: String, n: int) -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.orientation = PlaneMesh.FACE_Y
	var mat: StandardMaterial3D = (FITTINGS._puddle_mat() as StandardMaterial3D).duplicate()
	mat.albedo_color = Color(0.42, 0.40, 0.34)
	q.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = n
	mm.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.name = name_
	i.multimesh = mm
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(i)
	return i


## Two or three drops to a point, the same ones every time the night is loaded.
func _lay(to: MultiMeshInstance3D, points: PackedVector3Array) -> void:
	var mm := to.multimesh
	var n := 0
	for i in points.size():
		var h := absi(hash("pm-drip:%d" % i))
		for k in 2 + h % 2:
			if n >= mm.instance_count:
				break
			var a := float((h >> (k * 5)) % 63) * 0.1
			var out := 0.05 + 0.055 * float((h >> (k * 3 + 2)) % 5)
			var size := 0.14 + 0.05 * float((h >> (k * 4 + 1)) % 5)
			mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, a).scaled(Vector3(size, 1.0, size * 1.3)), points[i] + Vector3(cos(a) * out, 0.026 + 0.0006 * n, sin(a) * out)))
			n += 1
	mm.visible_instance_count = n


## The same water below: from the way they came in to the door marked OUT OF SERVICE.
func lab_trail() -> void:
	if not GameState.flags.has("stringer_way") or main.has_node("StringerTrailLab"):
		return
	var sealed := {}
	for d in main.door_dicts:
		if str(d.get("flag", "")) == "never_open" and _room_of(d) == GOAL:
			sealed = d
	if sealed.is_empty():
		return
	var hall: Vector3 = main.LAB_HALL
	var came := hall + Vector3(0, 0, -9.3)          # from Cold Storage, by the gate in the basement
	if s._room == "Infirmary" and GameState.world(main.LOCK_LIFT):
		came = hall + Vector3(0, 0, 9.3)            # the lift
	elif s._outside():
		came = hall + Vector3(1.4, 0, 0)            # the works' service door
	var at: Vector3 = sealed.pos
	var inward: Vector3 = sealed._inward
	var turn := Vector3(hall.x, 0, at.z - 0.9 * signf(at.z - came.z))
	var way := PackedVector3Array([came, turn, at + inward * 0.35])
	var points := PackedVector3Array()
	for i in int(length(way) / 0.55) + 1:
		var p := _along(way, i * 0.55)
		points.append(Vector3(p.x, hall.y, p.z))
	_lay(_puddles("StringerTrailLab", 128), points)
	sealed["text"] = main.story.line("stringer.sealed_door")

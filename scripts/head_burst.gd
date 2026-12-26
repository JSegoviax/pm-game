extends Node3D
## A head bursting on the floor: the shotgun put to a downed body (main.gd _finish_body).
## Skull, skin and red thrown out in a ring, blood sprayed across the floor away from the gun,
## and a pool that spreads under the neck. Chunky and flat-shaded, and all of it one MultiMesh,
## so however much is thrown it costs the Deck one draw call, there for the rest of the night.
## Where everything lands comes from the night's seeded "gore" stream.

const GIBS := 16
const STREAKS := 8
const MIST := 5
const LIFE := 3.2   # seconds until the last of it has settled and this stops running

var pieces: Array = []     # {kind, from, peak, land, size, spin, dur, yaw}
var settled := false
var _mm: MultiMesh
var _t := 0.0


## `at`: where the head is. `away`: the way the blast was going, along the floor. `bounds`: the
## room, so nothing lands inside a wall (zero size: don't care).
## `much`: how much of it, 1 for a head; less for an arm or a leg (main.gd _dismember).
func setup(at: Vector3, away: Vector3, floor_y: float, bounds: AABB, r: RandomNumberGenerator, much := 1.0) -> void:
	var gibs := roundi(GIBS * much)
	var streaks := maxi(2, roundi(STREAKS * much))
	name = "HeadBurst"
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	var base := atan2(away.x, away.z)
	var cols := [Color(0.46, 0.04, 0.04), Color(0.30, 0.02, 0.02), Color(0.58, 0.08, 0.06), Color(0.86, 0.80, 0.68),
		Color(0.38, 0.03, 0.03), Color(0.74, 0.52, 0.44)]
	var colors: Array[Color] = []
	for i in gibs:
		# All round, but most of it the way the barrels pointed
		var yaw := base + r.randf_range(-PI, PI) * (0.35 if i % 3 != 0 else 1.0)
		var dir := Vector3(sin(yaw), 0, cos(yaw))
		var sz := r.randf_range(0.035, 0.10)
		var land := _inside(at + dir * r.randf_range(0.35, 2.1), bounds)
		land.y = floor_y + sz * 0.3
		var peak := (at + land) * 0.5
		peak.y = floor_y + r.randf_range(0.35, 1.05)
		pieces.append({"kind": "gib", "from": at, "peak": peak, "land": land, "size": Vector3(sz, sz * r.randf_range(0.45, 1.0), sz * r.randf_range(0.7, 1.3)),
			"spin": Vector3(r.randf_range(5, 14), r.randf_range(4, 10), r.randf_range(5, 12)), "dur": r.randf_range(0.30, 0.62), "yaw": yaw})
		colors.append(cols[i % cols.size()])
	for i in streaks:
		# Long thin splashes on the floor, fanned out from the neck
		var yaw := base + lerpf(-1.25, 1.25, float(i) / float(streaks - 1)) + r.randf_range(-0.12, 0.12)
		var dir := Vector3(sin(yaw), 0, cos(yaw))
		var length := r.randf_range(0.45, 1.35) * (1.0 - 0.35 * absf(float(i) / float(streaks - 1) - 0.5) * 2.0)
		var far := _inside(at + dir * (0.15 + length), bounds)
		var near := _inside(Vector3(at.x, floor_y, at.z) + dir * 0.12, bounds)   # a head past the wall: the splash starts at it
		far.y = floor_y
		length = maxf(0.1, near.distance_to(far))
		pieces.append({"kind": "streak", "from": near, "peak": near, "land": (near + far) * 0.5 + Vector3(0, 0.006 + 0.0004 * i, 0),
			"size": Vector3(r.randf_range(0.035, 0.085), 0.008, length), "spin": Vector3.ZERO, "dur": r.randf_range(0.10, 0.20), "yaw": yaw})
		colors.append(cols[i % 3].darkened(0.1))
	for i in roundi(MIST * much):
		# Red in the air for a moment
		var yaw := base + r.randf_range(-0.9, 0.9)
		var dir := Vector3(sin(yaw), 0, cos(yaw))
		var to := at + dir * r.randf_range(0.25, 0.7) + Vector3(0, r.randf_range(0.15, 0.55), 0)
		var sz := r.randf_range(0.10, 0.18)
		pieces.append({"kind": "mist", "from": at, "peak": to, "land": to, "size": Vector3(sz, sz, sz), "spin": Vector3(3, 4, 2), "dur": r.randf_range(0.22, 0.34), "yaw": yaw})
		colors.append(Color(0.40, 0.03, 0.03))
	# The pool: it starts small under the neck and spreads
	var mid := _inside(Vector3(at.x, floor_y, at.z) + away * 0.18, bounds)
	mid.y = floor_y + 0.004
	pieces.append({"kind": "pool", "from": mid, "peak": mid, "land": mid, "size": Vector3(r.randf_range(0.75, 0.95), 0.008, r.randf_range(0.6, 0.8)),
		"spin": Vector3.ZERO, "dur": 2.6, "yaw": base + r.randf_range(-0.4, 0.4)})
	colors.append(Color(0.24, 0.02, 0.02))

	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_mm.mesh = box
	_mm.instance_count = pieces.size()
	for i in pieces.size():
		_mm.set_instance_color(i, colors[i])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Pieces"
	mmi.multimesh = _mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # still or moving, it never makes the room's shadows redraw
	mmi.top_level = true
	add_child(mmi)
	mmi.global_transform = Transform3D.IDENTITY
	_place(0.0)


func _inside(p: Vector3, b: AABB) -> Vector3:
	if b.size != Vector3.ZERO:
		p.x = clampf(p.x, b.position.x + 0.2, b.end.x - 0.2)
		p.z = clampf(p.z, b.position.z + 0.2, b.end.z - 0.2)
	return p


func _process(delta: float) -> void:
	if settled:
		return
	_t += delta
	_place(_t)
	if _t >= LIFE:
		settled = true
		set_process(false)


## Runs it straight to the end (a test, or a night picked up again).
func settle() -> void:
	_t = LIFE
	_place(_t)
	settled = true
	set_process(false)


## Where every piece is `t` seconds in.
func _place(t: float) -> void:
	for i in pieces.size():
		_mm.set_instance_transform(i, piece_at(i, t))


func piece_at(i: int, t: float) -> Transform3D:
	var p: Dictionary = pieces[i]
	var k := clampf(t / float(p.dur), 0.0, 1.0)
	var size: Vector3 = p.size
	var basis := Basis.from_euler(Vector3(0, float(p.yaw), 0))
	var at: Vector3 = p.land
	match p.kind:
		"gib":
			at = (p.from as Vector3).lerp(p.peak, k).lerp((p.peak as Vector3).lerp(p.land, k), k)
			basis = Basis.from_euler((p.spin as Vector3) * k + Vector3(0, float(p.yaw), 0))
		"streak":
			# Thrown out along its own line from the neck
			size.z *= k
			at = (p.from as Vector3).lerp(p.land, k)
			at.y = (p.land as Vector3).y
		"mist":
			at = (p.from as Vector3).lerp(p.land, sqrt(k))
			size *= sin(k * PI) * (1.0 if k < 1.0 else 0.0)
			basis = Basis.from_euler((p.spin as Vector3) * k)
		"pool":
			var grow := 0.25 + 0.75 * (1.0 - pow(1.0 - k, 2.0))
			size.x *= grow
			size.z *= grow
	return Transform3D(basis.scaled_local(size.max(Vector3(0.0001, 0.0001, 0.0001))), at)

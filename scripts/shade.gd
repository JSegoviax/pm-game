## The shading merge() lays into a room as it folds its pieces together: corners where walls
## meet go dark, floors darken under and beside furniture, and things darken toward their feet.
## It is worked out once, when the night is built, and stored in the mesh's own colours, the way
## PlayStation games did it, so it costs nothing to draw.
extends RefCounted

const ROOM_H := 4.0
const CORNER := 0.55        # metres a corner's shade reaches
const DEEP := 0.52          # how dark the darkest corner gets (1 is no shade)

var _half := Vector2.ZERO
var _solids: Array[AABB] = []
var _open := false
var _sunk := false          # a stairwell: its floor drops away and its ends aren't at `half`
var _noise := FastNoiseLite.new()
var _seed := Vector3.ZERO


func _init(root: Node3D) -> void:
	_half = root.get_meta("half", Vector2.ZERO)
	_open = root.get_meta("open_air", false)
	_sunk = root.get_meta("sunk", false)
	_noise.frequency = 0.23
	_noise.seed = 1931
	_seed = root.position
	if _half == Vector2.ZERO:
		return
	var inv := root.global_transform.affine_inverse()
	for node in root.find_children("*", "CollisionShape3D", true, false):
		var cs := node as CollisionShape3D
		if cs.shape == null:
			continue
		var box: AABB = inv * cs.global_transform * cs.shape.get_debug_mesh().get_aabb() if not cs.shape is BoxShape3D \
			else (inv * cs.global_transform) * AABB((cs.shape as BoxShape3D).size * -0.5, (cs.shape as BoxShape3D).size)
		# The room's own walls and floor are the shell, not things standing in it
		if box.size.x > _half.x * 1.8 or box.size.z > _half.y * 1.8 or box.position.y > 0.6:
			continue
		if absf(box.get_center().x) > _half.x or absf(box.get_center().z) > _half.y:
			continue
		_solids.append(box)


## Lit surfaces take shade; anything drawn at its own brightness (the sky, a lamp) doesn't.
func wants(m: Material) -> bool:
	var b := m as BaseMaterial3D
	return _half != Vector2.ZERO and b != null and b.vertex_color_use_as_albedo \
		and b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and not b.emission_enabled


## A thing in the room, as against the room itself.
func small(box: AABB) -> bool:
	return maxf(box.size.x, box.size.z) < 3.0 or box.size.y < 0.02


func at(p: Vector3, n: Vector3, thing: bool) -> Color:
	var s := 1.0
	if thing and not (_sunk and p.y < 0.0):
		# Down at the floor, and underneath
		s = lerpf(0.55, 1.0, smoothstep(0.0, 0.55, p.y))
		if n.y < -0.5:
			s *= 0.55
		return Color(s, s, s)
	# Each surface of the room that this one faces across a corner
	var near := 1.0
	if absf(n.x) < 0.5:
		near *= _corner(_half.x - absf(p.x))
	if absf(n.z) < 0.5 and not _sunk:
		near *= _corner(_half.y - absf(p.z))
	if absf(n.y) < 0.5 and not _sunk:
		near *= _corner(p.y)
		if not _open:
			near *= _corner(ROOM_H - p.y)
	s = near
	for box in _solids:
		var d := Vector3(maxf(maxf(box.position.x - p.x, p.x - box.end.x), 0.0),
			maxf(maxf(box.position.y - p.y, p.y - box.end.y), 0.0),
			maxf(maxf(box.position.z - p.z, p.z - box.end.z), 0.0)).length()
		if d < 0.8:
			s *= lerpf(0.48, 1.0, smoothstep(0.0, 0.8, d))
	s = maxf(s, 0.30)
	# Slow drifts of light and dark across a big surface, so a repeat never shows
	var w := _noise.get_noise_3dv(p + _seed)
	s *= 1.0 + w * 0.22
	return Color(s * (1.0 + w * 0.03), s, s * (1.0 - w * 0.04))


func _corner(d: float) -> float:
	return lerpf(DEEP, 1.0, smoothstep(-0.05, CORNER, d)) if d < CORNER else 1.0

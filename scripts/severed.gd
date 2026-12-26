extends MeshInstance3D
## An arm, a leg or a head that Dracula's Sword has taken off (main.gd _dismember, character_model.gd
## sever). It turns over in the air away from the blow, hits the floor, bounces once and lies there
## for the rest of the night. One mesh, no shadow and nothing running once it's still, so it costs
## the Deck one draw call. Where it lands comes from the night's seeded "gore" stream.

const FLIGHT := 0.55
const BOUNCE := 0.22

var settled := false
var _t := 0.0
var _from := Transform3D.IDENTITY
var _land := Vector3.ZERO
var _rest := Basis.IDENTITY
var _spin := Vector3.ZERO
var _peak := 1.0
var _off := Vector3.ZERO     # the middle of the piece, in its own space: what it turns about


## `away`: the way the blow went. `floor_y`: what it comes down on. `bounds`: the room it stays in.
func throw(away: Vector3, floor_y: float, bounds: AABB, what: String, r: RandomNumberGenerator) -> void:
	_from = global_transform
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	away = away.rotated(Vector3.UP, r.randf_range(-0.9, 0.9))
	var box := get_aabb()
	_off = box.get_center()
	var thick := minf(box.size.x, box.size.z) * 0.5
	_land = _from * _off + away * r.randf_range(0.7, 1.5)
	if bounds.size != Vector3.ZERO:
		_land.x = clampf(_land.x, bounds.position.x + 0.45, bounds.end.x - 0.45)
		_land.z = clampf(_land.z, bounds.position.z + 0.45, bounds.end.z - 0.45)
	_land.y = floor_y + maxf(thick, 0.03)
	# An arm or a leg lies along the floor; a head comes to rest on its side
	var yaw := r.randf() * TAU
	_rest = Basis.from_euler(Vector3(0, yaw, 0)) * Basis.from_euler(Vector3(0.25, 0, PI * 0.5) if what == "head" else Vector3(PI * 0.5, 0, 0))
	_spin = Vector3(r.randf_range(5, 9), r.randf_range(-3, 3), r.randf_range(-4, 4))
	_peak = r.randf_range(0.35, 0.7)
	set_process(true)


func _process(delta: float) -> void:
	if settled:
		return
	_t += delta
	_place(_t)
	if _t >= FLIGHT + BOUNCE:
		settled = true
		set_process(false)


## Straight to the end (tests).
func settle() -> void:
	_t = FLIGHT + BOUNCE
	_place(_t)
	settled = true
	set_process(false)


func _place(t: float) -> void:
	var k := clampf(t / FLIGHT, 0.0, 1.0)
	var mid := (_from * _off).lerp(_land, k)
	mid.y = lerpf((_from * _off).y, _land.y, k * k) + sin(k * PI) * _peak
	var turned := _from.basis.orthonormalized().slerp(_rest, smoothstep(0.35, 1.0, k))
	turned = Basis.from_euler(_spin * sin(k * PI) * 0.6) * turned
	if t > FLIGHT:
		var b := clampf((t - FLIGHT) / BOUNCE, 0.0, 1.0)
		mid.y = _land.y + sin(b * PI) * 0.09
		turned = Basis.from_euler(Vector3(0.0, 0.0, sin(b * PI) * 0.25)) * _rest
	global_transform = Transform3D(turned, mid - turned * _off)

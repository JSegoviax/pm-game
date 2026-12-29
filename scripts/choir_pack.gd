extends "res://scripts/resident.gd"
## The loose choir (endgame): once the story runs, the choir stops waiting for Father's word.
## They hunt together and hum while they do it. Each one is quicker with the others near it.
## When the pack gets close, the humming stops: that second of silence is the tell, and then
## they all charge at once. Split them up, or be through a door before the silence ends.

const PACK_RANGE := 4.0
const PACK_BONUS := 0.2      # faster for each packmate this close
const CHARGE_RANGE := 6.0
const HUSH_TIME := 1.0
const CHARGE_TIME := 1.5
const CHARGE_SPEED := 2.3
const CHARGE_GAP := 7.0      # seconds before the pack can do it again
const HUM_GAP := 4.0

var _hush := 0.0
var _charge := 0.0
var _cd := 2.0
var _hum_t := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("choir_pack")


func mates() -> Array:
	return get_tree().get_nodes_in_group("choir_pack").filter(func(m) -> bool:
		return m != self and is_instance_valid(m) and m.bounds == bounds and m.is_hostile())


func hushed() -> bool:
	return _hush > 0.0


## The whole pack falls quiet together, then charges.
func hush() -> void:
	if _hush > 0.0 or _charge > 0.0:
		return
	_hush = HUSH_TIME
	_cd = CHARGE_GAP


func _physics_process(delta: float) -> void:
	_cd -= delta
	if target == null or state != State.STALKING:
		if state in [State.DOWN, State.DEAD, State.RISING]:
			_hush = 0.0
			_charge = 0.0
		super._physics_process(delta)
		return
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity.x = 0.0
	velocity.z = 0.0
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var here := bounds.has_point(target.global_position + Vector3(0, 0.5, 0))
	if not here:
		_hush = 0.0
		_charge = 0.0
		move_and_slide()
		return
	var way := _way_round(to_target.normalized(), dist, delta)
	_face(to_target if _open and _steer_side == 0 else way, delta)
	var near := mates().filter(func(m) -> bool: return m.global_position.distance_to(global_position) < PACK_RANGE)
	if _hush > 0.0:
		_hush -= delta
		if _hush <= 0.0:
			_charge = CHARGE_TIME
	elif _charge > 0.0:
		_charge -= delta
		var dash := way * CHARGE_SPEED * fury
		velocity.x = dash.x
		velocity.z = dash.z
	else:
		var step := way * STALK_SPEED * fury * (1.0 + PACK_BONUS * near.size())
		velocity.x = step.x
		velocity.z = step.z
		_hum_t -= delta
		if _hum_t <= 0.0:
			_hum_t = HUM_GAP
			Sfx.play("hum", -14.0 + near.size() * 2.0)
		if dist < CHARGE_RANGE and _cd <= 0.0 and not near.is_empty():
			hush()
			for m in mates():
				m.hush()
			spoke.emit("The humming stops.", 1.2)
	_bob += delta * 5.0
	if dist < LUNGE_TRIGGER and _can_strike(dist) and _hush <= 0.0 and not held_off():
		_charge = 0.0
		state = State.WINDUP
		_timer = WINDUP_TIME / fury
	move_and_slide()

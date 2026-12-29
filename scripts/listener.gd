extends "res://scripts/resident.gd"
## One of the Kept below the gate, eyes bound with linen. It can't see you; it hears you.
## Walking slowly gets you past. Running, shooting or brushing against it brings it to where
## the sound came from, not to you: go quiet and it loses you, searches, and stands still again.

const HEAR_WALK := 2.0      # walking this close is heard
const HEAR_RUN := 7.5       # running is heard across most of a room
const TOUCH := 1.1          # it can feel you this close, sound or no sound
const HUNT_SPEED := 1.35    # a little faster than the others: it has to be, it can lose you
const SEARCH_TIME := 3.0    # at the spot it heard you, it waits and listens
const TELL_GAP := 6.0       # seconds between "it turns toward the sound" messages

var _heard := Vector3.ZERO
var _home := Vector3.ZERO
var _home_yaw := 0.0
var _searching := 0.0
var _tell_t := 0.0
var _met := false


func _ready() -> void:
	# Dressed as a trial subject, in the gown they were given
	var k := kind
	kind = "subject"
	super._ready()
	kind = k
	# The trial's linen, over the eyes: on top of whatever the model wears
	var band := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.204, 0.056, 0.242)
	band.mesh = box
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.78, 0.74, 0.64)
	m.roughness = 1.0
	band.material_override = m
	_body.wear_on_head(band, _body._head + Vector3(0, 0.018, 0.0))   # over the eyes, wherever the head goes
	var tail := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.04, 0.12, 0.02)
	tail.mesh = tb
	tail.material_override = m
	tail.rotation.z = 0.2
	_body.wear_on_head(tail, _body._head + Vector3(0.03, -0.035, 0.125))
	_home = global_position
	_home_yaw = rotation.y
	_set_gait(true)   # long past itself: it stands and walks the way the turned do


func can_talk() -> bool:
	return false


func wants_you() -> bool:
	return true


## A gunshot (or anything loud) anywhere in its room: it goes to the sound.
func hear(from: Vector3) -> void:
	if bounds.has_point(from + Vector3(0, 0.5, 0)):
		_hunt(from)


func start_hostile() -> void:
	provoked = true
	_hunt(global_position)


func _hunt(where: Vector3) -> void:
	if state in [State.DOWN, State.RISING, State.DEAD, State.WINDUP, State.LUNGE, State.STUNNED]:
		_heard = where
		return
	if _home == Vector3.ZERO:
		_home = global_position
	_heard = where
	_searching = 0.0
	_at_end = false
	if state != State.STALKING and state != State.RECOVER:
		state = State.STALKING
		turned_hostile.emit()
		if _tell_t <= 0.0 and target and bounds.has_point(target.global_position + Vector3(0, 0.5, 0)):
			_tell_t = TELL_GAP
			spoke.emit(words("{His} head snaps toward the sound."), 2.0)


## It has no eyes to follow you with. Standing, it turns an ear slowly one way and then the other;
## hunting, it faces the place it heard you, not you.
func _eyes_on() -> Vector3:
	if state == State.STALKING and _searching <= 0.0:
		return _heard + Vector3(0, 1.2, 0)
	if state in [State.WINDUP, State.LUNGE]:
		return target.global_position + Vector3(0, 1.4, 0)
	var t := _searching * 2.2 if state == State.STALKING else Time.get_ticks_msec() / 1400.0
	# Held at each side a moment, not swung like a fan
	var yaw := clampf(sin(t) * 1.6, -1.0, 1.0) * (0.9 if state == State.STALKING else 0.7)
	return to_global(Vector3(-sin(yaw) * 3.0, 1.35, -cos(yaw) * 3.0))


## How far away the reporter can be heard right now.
func _loudness() -> float:
	var v: Vector3 = target.get("velocity") if target else Vector3.ZERO
	var speed := Vector2(v.x, v.z).length()
	if speed < 0.2:
		return 0.0
	var running: bool = target.get("running") == true
	# The Penitent's chain drags loud enough to cover a walking step (endgame)
	for p in get_tree().get_nodes_in_group("penitents"):
		if is_instance_valid(p) and p.bounds == bounds and p.is_hostile():
			return HEAR_RUN * fury * 0.5 if running else 0.0
	return (HEAR_RUN if running else HEAR_WALK) * fury


func _physics_process(delta: float) -> void:
	_tell_t -= delta
	if target == null or state not in [State.IDLE, State.STALKING]:
		super._physics_process(delta)
		return
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity.x = 0.0
	velocity.z = 0.0
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var here := bounds.has_point(target.global_position + Vector3(0, 0.5, 0))

	if here and not _met:
		_met = true
		var first: bool = not GameState.meta.get("hint_listener", false)
		GameState.meta["hint_listener"] = true
		spoke.emit(words("Someone stands among the bones, eyes bound with linen. {His} head tilts as you come in.") \
			+ ("\nWalk. Don't run." if first else ""), 4.5)

	if here and (dist < TOUCH or dist < _loudness()):
		_hunt(target.global_position)

	match state:
		State.IDLE:
			pass   # listening: the head turns slowly, the body doesn't (_eyes_on)
		State.STALKING:
			_body.rotation.y = 0.0
			var to := _heard - global_position
			to.y = 0.0
			if here and dist < LUNGE_TRIGGER and (dist < TOUCH or (dist < _loudness() and not _solid_between(target.global_position))) and not held_off():
				# It knows exactly where you are
				_face(to_target, delta * 2.0)
				state = State.WINDUP
				_timer = WINDUP_TIME / fury
			elif to.length() > 0.5 and not (_at_end and to.length() < 1.5) and _searching <= 0.0:
				var way := _way_round(to.normalized(), to.length(), delta)
				_face(to if _open and _steer_side == 0 else way, delta)
				var step := way * HUNT_SPEED * (1.0 + (fury - 1.0) * 0.5)
				velocity.x = step.x
				velocity.z = step.z
				_bob += delta * 5.0
			else:
				# At the spot it heard you. It listens; if nothing comes, it goes back.
				_searching += delta
				if _searching > SEARCH_TIME * fury:
					if _heard.distance_to(_home) < 0.5:
						state = State.IDLE
						rotation.y = lerp_angle(rotation.y, _home_yaw, 0.5)
					else:
						_heard = _home
						_searching = 0.0
						_at_end = false
	move_and_slide()

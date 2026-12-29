extends "res://scripts/resident.gd"
## The Shepherd (endgame): a trial nurse who carries a lantern of the green tonic. The Kept in its
## light are quicker and get back up sooner. She keeps her distance and lets her flock do the
## work; corner her and she shoves. Put her down and the light goes out: her flock reels for a
## moment, lost. She only works the lab, and never on a night the Penitent walks.

const LIGHT_RANGE := 4.5
const LIT_FURY := 1.25
const LIT_DOWN := 0.6        # the lit get up this much sooner
const KEEP_AWAY := 4.0
const COME_CLOSER := 6.5
const LOST_TIME := 2.5
const SPEED := 1.2

var _lantern: OmniLight3D
var _lit: Array = []
var _scan := 0.0


func _ready() -> void:
	var k := kind
	kind = "nurse"
	super._ready()
	kind = k
	she = true
	_lantern = OmniLight3D.new()
	_lantern.light_color = Color(0.55, 1.0, 0.45)
	_lantern.light_energy = 1.2
	_lantern.omni_range = LIGHT_RANGE
	# The lantern hangs from her, so it goes down with her and comes up with her
	var hold := Node3D.new()
	hold.name = "Lantern"
	_body.wear(hold, Vector3(0.35, 1.1, -0.2))
	hold.add_child(_lantern)
	var glass := D.flat(Color(0.5, 1.0, 0.4), 1.5)
	D.box(hold, Vector3(0.12, 0.16, 0.12), Vector3(0, -0.1, 0), glass)
	D.box(hold, Vector3(0.14, 0.02, 0.14), Vector3(0, -0.01, 0), D.flat(Color(0.2, 0.18, 0.15)))
	went_down.connect(_lights_out)


const D := preload("res://scripts/dressing.gd")


func words(text: String) -> String:
	return text.replace("{He}", "She").replace("{His}", "Her").replace("{he}", "she") \
		.replace("{him}", "her").replace("{his}", "her")


func lit() -> Array:
	return _lit.filter(func(r) -> bool: return is_instance_valid(r))


func _shine() -> void:
	var still := []
	if state not in [State.DOWN, State.RISING, State.DEAD]:
		for r in get_tree().get_nodes_in_group("residents"):
			if r == self or not is_instance_valid(r) or r.bounds != bounds or r.is_dead():
				continue
			if r.kind in ["penitent", "shepherd", "founder", "observer", "benefactor"]:
				continue
			if r.global_position.distance_to(global_position) < LIGHT_RANGE:
				still.append(r)
	for r in lit():
		if not still.has(r):
			_unlight(r)
	for r in still:
		if not r.has_meta("lit"):
			r.set_meta("lit", [r.fury, r.down_time])
			r.fury *= LIT_FURY
			r.down_time *= LIT_DOWN
	_lit = still


func _unlight(r: Node) -> void:
	if not r.has_meta("lit"):
		return
	var was: Array = r.get_meta("lit")
	r.fury = was[0]
	r.down_time = was[1]
	r.remove_meta("lit")


func _lights_out() -> void:
	_lantern.light_energy = 0.0
	var flock := lit()
	for r in flock:
		_unlight(r)
		if r.is_hostile():
			r.stagger(global_position, LOST_TIME * r.fury)
	_lit = []
	if not flock.is_empty():
		spoke.emit("The lantern goes out. Her flock stops, lost.", 2.5)


func _physics_process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.25
		_shine()
	if state == State.RISING and _timer <= delta:
		_lantern.light_energy = 1.2
	if target == null or state != State.STALKING:
		super._physics_process(delta)
		return
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity.x = 0.0
	velocity.z = 0.0
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var here := bounds.has_point(target.global_position + Vector3(0, 0.5, 0))
	if here:
		_face(to_target, delta)
		var dir := Vector3.ZERO
		if dist < KEEP_AWAY:
			dir = -to_target.normalized()
		elif dist > COME_CLOSER:
			dir = _way_round(to_target.normalized(), dist, delta)
			if not _open:
				_face(dir, delta)
		var step := dir * SPEED * fury
		velocity.x = step.x
		velocity.z = step.z
		# Backed into a wall with you on her: she shoves
		if dist < LUNGE_TRIGGER and (get_slide_collision_count() > 0 or dist < HIT_RANGE + 0.3) and not held_off():
			state = State.WINDUP
			_timer = WINDUP_TIME / fury
	move_and_slide()

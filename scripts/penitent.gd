extends "res://scripts/resident.gd"
## The Penitent (endgame, after the story runs). The old bell-ringer, who wound the tower clock
## to hear midnight, once. Father Ashgrove stopped it again at 11:52, and had its iron face bolted
## over his chest and head, and the brass pendulum chained to his ankles, to carry the minute.
##
## He's slow, and he turns slowly. The clock face in front turns aside every blow, so fight him
## from behind. Linger behind him and he swings the pendulum around. Stand in front and the
## clock chimes, then he brings his arms down: two hits, and he's stuck for a moment after.
## Every wound that doesn't put him down is a mark of penance: he gets faster, and at three
## marks he only sweeps. Burn him, take an axe to him, or put a round in him, once he's down.
## See /mnt/project-files design docs and README ("The endgame").

const D := preload("res://scripts/dressing.gd")
const P_HP := 11            # about three blows of the axe from behind, or three rounds
const P_RISE_HP := 7
const P_SPEED := 0.8
const P_TURN := 0.32        # he turns slowly: that's the way around him
const FRONT_DOT := 0.25     # hits from this far in front land on the clock face
const SLAM_TRIGGER := 2.0
const SLAM_WINDUP := 0.9
const SLAM_REACH := 2.4
const SLAM_CONE := 0.45
const STUCK_TIME := 1.5     # the pendulum bites into the floor; he has to pull it free
const BEHIND_TIME := 1.6    # this long behind him and he sweeps
const BEHIND_RANGE := 3.0
const SWEEP_WINDUP := 0.6
const SWEEP_REACH := 2.6
const SWEEP_RECOVER := 0.8
const MAX_MARKS := 3
const KNEEL_WAKE := 4.5

var marks := 0
var cracked := false        # the Clock Hand cracked his face: it no longer turns blows aside
var kneeling := false       # first seen: kneeling in the Choir Nave, facing away
var last_hit := ""          # "deflect", "back", "front" (after the crack)
var _move := ""             # what the windup is for: "slam" or "sweep"
var _behind_t := 0.0
var _tick_t := 0.0
var _scrape_t := 0.0
var _struck := false
var _face_disc: Node3D
var _bob_node: Node3D


func _ready() -> void:
	kind = "member"
	super._ready()
	kind = "penitent"
	hp = P_HP
	threshold = 0
	add_to_group("penitents")
	rose.connect(func() -> void: hp = P_RISE_HP + marks)
	_dress()


func words(text: String) -> String:
	return text.replace("{He}", "He").replace("{His}", "His").replace("{he}", "he") \
		.replace("{him}", "him").replace("{his}", "his")


## The clock face over his chest and head, the hands at 11:52, the pendulum and its chain.
func _dress() -> void:
	var iron := D.mat("iron", Vector2(1, 1), Color(1.3, 1.3, 1.3), 0.25)
	var brass := D.mat("brass", Vector2(1, 1), Color.WHITE, 0.3)
	var face := D.flat(Color(0.86, 0.82, 0.70), 0.2)
	var dark := D.flat(Color(0.08, 0.07, 0.06))
	_face_disc = Node3D.new()
	_face_disc.name = "ClockFace"
	_body.wear(_face_disc, Vector3(0, 1.32, -0.2))   # bolted to his chest: it bends with him
	D.cyl(_face_disc, 0.36, 0.06, Vector3.ZERO, iron, 12, -1.0, Vector3(PI / 2, 0, 0))
	D.cyl(_face_disc, 0.3, 0.02, Vector3(0, 0, -0.035), face, 12, -1.0, Vector3(PI / 2, 0, 0))
	for i in 12:
		var a := TAU * i / 12.0
		D.box(_face_disc, Vector3(0.025, 0.05, 0.01), Vector3(sin(a) * 0.25, cos(a) * 0.25, -0.048), dark, Vector3(0, 0, -a))
	# Eight minutes to midnight: the hour hand nearly up, the minute hand at 52
	var hour := -TAU * (11.0 + 52.0 / 60.0) / 12.0
	var minute := -TAU * 52.0 / 60.0
	D.box(_face_disc, Vector3(0.03, 0.16, 0.01), Vector3(sin(-hour) * 0.08, cos(-hour) * 0.08, -0.055), dark, Vector3(0, 0, hour))
	D.box(_face_disc, Vector3(0.02, 0.24, 0.01), Vector3(sin(-minute) * 0.12, cos(-minute) * 0.12, -0.06), dark, Vector3(0, 0, minute))
	for x in [-0.3, 0.3]:
		for y in [-0.3, 0.3]:
			D.box(_face_disc, Vector3(0.04, 0.04, 0.04), Vector3(x * 0.8, y * 0.8, -0.03), brass)   # the bolts
	_bob_node = Node3D.new()
	_bob_node.name = "Pendulum"
	_body.add_child(_bob_node)
	D.cyl(_bob_node, 0.26, 0.06, Vector3(0, 0.26, 0.95), brass, 10, -1.0, Vector3(PI / 2, 0, 0))
	D.box(_bob_node, Vector3(0.03, 0.03, 0.8), Vector3(0, 0.08, 0.5), iron)   # the chain to his ankles


func is_target() -> bool:
	return state not in [State.DOWN, State.RISING, State.DEAD]


## Whether a blow from `from` lands on the clock face.
func faces(from: Vector3) -> bool:
	var to := from - global_position
	to.y = 0.0
	if to.length() < 0.01:
		return false
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized().dot(to.normalized()) > FRONT_DOT


func damage(amount: int, from: Vector3) -> bool:
	return damage_with(amount, from, "")


## Takes a blow. `weapon` is the item that struck him: only the Clock Hand cracks the face.
func damage_with(amount: int, from: Vector3, weapon: String) -> bool:
	if not is_target():
		return false
	provoked = true
	var front := faces(from)
	if front and not cracked:
		if weapon == "clock_hand":
			cracked = true
			last_hit = "crack"
			_face_disc.rotation.z = 0.2
		else:
			last_hit = "deflect"
			Sfx.play_at("impact", global_position, -2.0, 1.6)
			_rouse()
			return false
	else:
		last_hit = "front" if front else "back"
	if not front:
		amount += 1   # the back is only rags and the chain
	hp -= amount
	if hp <= 0:
		_go_down()
		return true
	marks = mini(MAX_MARKS, marks + 1)
	_rouse()
	if marks == MAX_MARKS:
		spoke.emit("The ticking inside the clock is racing now.", 2.0)
	return false


## A line for the HUD after a blow that didn't put him down.
func hit_line() -> String:
	match last_hit:
		"deflect":
			return "It rings off the clock face. Get behind him."
		"crack":
			return "The clock face cracks across."
	return "He lurches. The ticking speeds up."


## He doesn't reel from a shove: he's too heavy. He only turns.
func stagger(_from: Vector3, _seconds := STUN_TIME) -> void:
	pass


func start_kneeling() -> void:
	kneeling = true
	state = State.IDLE
	_body.stance = "pray"   # on both knees, the hands together


## The whole clock brought down two-handed, or the chain swung round level.
func _next_blow() -> Dictionary:
	return {"clip": "slam_two" if _move == "slam" else "swing_two", "free": true}


func _strike_after() -> float:
	return 0.08


func _rouse() -> void:
	if kneeling:
		kneeling = false
		_body.stance = ""
		spoke.emit("The kneeling figure stands. Something heavy drags behind him.", 3.0)
	if not is_hostile():
		_turn()


func _speed() -> float:
	return P_SPEED * fury * (1.0 + 0.18 * marks)


func _physics_process(delta: float) -> void:
	if target == null or state in [State.DEAD, State.DOWN, State.RISING, State.STUNNED, State.ASLEEP, State.STIRRING, State.TALKING]:
		super._physics_process(delta)
		return
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity.x = 0.0
	velocity.z = 0.0
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var here := bounds.has_point(target.global_position + Vector3(0, 0.5, 0))
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	var ahead := fwd.normalized().dot(to_target.normalized()) if dist > 0.01 else 1.0
	_timer -= delta
	_tick_t -= delta
	if here and _tick_t <= 0.0:
		_tick_t = 1.0 / (1.0 + 0.6 * marks)   # the cage ticks faster with every wound
		Sfx.play("tick", -16.0 + marks * 2.0)
	match state:
		State.IDLE:
			if kneeling:
				if here and dist < KNEEL_WAKE:
					_rouse()
			elif here and wants_you():
				_rouse()
		State.STALKING:
			if here:
				var way := _way_round(to_target.normalized(), dist, delta)
				var going := to_target.normalized() if _open and _steer_side == 0 else way
				_face(going, delta * P_TURN / TURN_RATE * 4.0)
				# He only walks the way he faces, and slows for the turn
				var step := fwd.normalized() * _speed() * clampf(fwd.normalized().dot(going) + 0.3, 0.0, 1.0)
				velocity.x = step.x
				velocity.z = step.z
				_scrape_t -= delta
				if _scrape_t <= 0.0:
					_scrape_t = 1.1
					Sfx.play_at("scrape", global_position, -10.0)
				if ahead < -0.2 and dist < BEHIND_RANGE:
					_behind_t += delta
				else:
					_behind_t = maxf(0.0, _behind_t - delta * 0.5)
				if marks >= MAX_MARKS and dist < SWEEP_REACH - 0.2:
					_wind("sweep")
				elif _behind_t >= BEHIND_TIME:
					_wind("sweep")
				elif marks < MAX_MARKS and dist < SLAM_TRIGGER and ahead > 0.6:
					_wind("slam")
		State.WINDUP:
			if _move == "slam":
				_face(to_target, delta * 0.15)
			if _timer <= 0.0:
				_strike(dist, ahead)
		State.LUNGE:
			if _timer <= 0.0:
				state = State.RECOVER
				_timer = (STUCK_TIME if _move == "slam" else SWEEP_RECOVER) * (1.0 - 0.1 * marks)
				if _move == "slam":
					spoke.emit("The pendulum bites into the floor. He tugs at the chain.", 1.5)
		State.RECOVER:
			if _timer <= 0.0:
				_body.position.y = 0.0
				_body.rotation.y = 0.0
				state = State.STALKING
	move_and_slide()


func _wind(move: String) -> void:
	if held_off():
		return   # a grace moment (resident.gd held_off)
	_move = move
	_behind_t = 0.0
	state = State.WINDUP
	_timer = (SLAM_WINDUP if move == "slam" else SWEEP_WINDUP) * (1.0 - 0.12 * marks) / maxf(1.0, fury * 0.8)
	if move == "slam":
		Sfx.play("chime", -6.0)
		spoke.emit("A chime, inside the clock.", 1.0)
	else:
		Sfx.play_at("chain", global_position, -6.0)
		spoke.emit("The chain goes taut behind him.", 1.0)


func _strike(dist: float, ahead: float) -> void:
	state = State.LUNGE
	_timer = 0.2
	_struck = false
	_body.position.y = 0.0
	if _move == "slam":
		Sfx.play_at("slam", global_position, -2.0)
		if dist < SLAM_REACH and ahead > SLAM_CONE:
			_struck = true
			blow = 2   # the whole clock comes down: two hits
			hit_player.emit()
	else:
		Sfx.play_at("swing", global_position, 0.0, 0.6)
		if dist < SWEEP_REACH:
			_struck = true
			blow = 1
			hit_player.emit()


## Cleared by the level once he's finished: what he leaves behind.
func leaves() -> Array:
	return ["clock_hand", "bellringer_note"]

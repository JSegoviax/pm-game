extends "res://scripts/resident.gd"
## The Tireless. Perennial ran an endurance trial: a tonic so you'd never tire. It worked.
## It runs on all fours, faster than you can walk and almost as fast as you can run, and it
## weaves as it comes so it's hard to hold in your sights.
##
## The danger is the leap. A few metres out it drops flat and shrieks (that's your warning),
## then springs straight at where you were. The leap is locked in when it shrieks: step out
## of the line and it sails past and skids, open for a moment. If it lands, it takes two
## pieces out of you. Up close it slashes instead: quicker, but only one.
##
## It can be put down, and burned, axed or shot on the floor like the Kept. It stays in its room.

const CREATURE := preload("res://scripts/creature_model.gd")

const T_HP := 8
const SEE := 7.0             # notices you this far away in its room
const HEAR_RUN := 10.0       # hears you running anywhere nearby
const RUN_SPEED := 2.85      # you run at 3.2: you can outrun it, just
const WEAVE := 0.55          # how hard it swerves from side to side as it comes
const LEAP_MIN := 2.0
const LEAP_MAX := 5.0
const LEAP_WINDUP := 0.62    # the shriek: time to step aside
const LEAP_SPEED := 10.5
const LEAP_TIME := 0.42
const LEAP_HIT := 1.0
const LEAP_COOL := 2.4       # it won't leap again straight away
const MISS_RECOVER := 1.25   # skidding after a miss: shoot it, or run
const SLASH_RANGE := 1.25
const SLASH_WINDUP := 0.36
const SLASH_TIME := 0.18

## How many pieces of health a landed leap takes.
var leap_blow := 2

var _leap_dir := Vector3.ZERO
var _leap_cd := 0.0
var _slash := false
var _weave_t := 0.0
var _seen := false
var _click_t := 0.0


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.3
	cs.shape = cap
	cs.position.y = 0.65
	add_child(cs)
	_body = CREATURE.new()
	_body.name = "Model"
	add_child(_body)
	_body.build_tireless(resident_id)
	_floor_style = "beast"   # it rolls over and it's on all fours again (character_model.gd _from_lie)
	if hp == MAX_HP:
		hp = T_HP
	if fury > 1.0:
		hp = int(round(T_HP * fury))
	_weave_t = float(hash(resident_id) % 100) * 0.1


func _process(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var moving := state == State.STALKING and speed > 0.1
	var run := clampf((speed - 1.0) / 0.8, 0.0, 1.0) if moving else 0.0
	if moving:
		_walk += delta * speed * _body.stride_rate(run)
	_beast_tick()
	_body.animate(_walk, moving, false, delta, run)


## Plays the clip that goes with what it's doing: flat to the floor before the leap, stretched out in
## it, the skid after a miss, the long arm in a slash.
func _beast_tick() -> void:
	var here := target != null and is_instance_valid(target) and bounds.has_point(target.global_position + Vector3(0, 0.5, 0))
	_body.idle_fps = IDLE_FPS if here else 0.0
	_body.look_at_point = target.global_position + Vector3(0, 1.2, 0) if here and _watches() and state != State.LUNGE else Vector3.INF
	if state == _anim_state:
		return
	var was := _anim_state
	_anim_state = state
	match state:
		State.WINDUP:
			if _slash:
				_blow_n += 1
				_body.slash(_timer + SLASH_TIME * 0.3, _blow_n % 2 == 1)
			else:
				_body.drop_flat(0.16)
		State.LUNGE:
			if not _slash:
				_body.spring()
		State.RECOVER:
			if not _slash:
				_body.land_from_leap(not _hit_this_lunge)
		State.STALKING:
			if was == State.WINDUP:
				_body.stop()
		State.STUNNED:
			_reel()


## Struck: it goes down on its hands, and shakes it off.
func _reel() -> void:
	_body.play("beast_shake", {"from": 0.5, "to": 2.0, "speed": 1.4, "fade": 0.07, "out": 0.3})


func _pick_fall() -> String:
	return "beast"


var _fell_short := Vector3.INF     # where you stood when its last leap missed


func _width() -> float:
	return 0.32


## Room to leap: nothing between it and you, high or low. A corner that would only brush its shoulder
## doesn't stop it (it glances off): among Cold Storage's racks there's nearly always one.
func _can_leap() -> bool:
	var at := target.global_position
	if _fell_short.distance_to(at) < 0.2 and not (_open and _wary <= 0.0):
		return false   # it has leapt at you where you stand and something stopped it: it comes round instead
	return _clear_line(at) and _clear_line(at + Vector3(0, 0.4, 0))


func can_talk() -> bool:
	return false


func wants_you() -> bool:
	return true


func is_hostile() -> bool:
	return state in [State.STALKING, State.WINDUP, State.LUNGE, State.RECOVER, State.STUNNED]


func words(text: String) -> String:
	return text.replace("{He}", "It").replace("{he}", "it").replace("{him}", "it").replace("{his}", "its")


## A gunshot in its room: it comes.
func hear(from: Vector3) -> void:
	if state == State.IDLE and bounds.has_point(from + Vector3(0, 0.5, 0)):
		_hunt()


func start_hostile() -> void:
	provoked = true
	_hunt()


func start_asleep() -> void:
	pass   # it doesn't sleep


func _hunt() -> void:
	if state != State.IDLE:
		return
	state = State.STALKING
	_seen = true
	turned_hostile.emit()
	Sfx.play_at("hiss", global_position, -2.0)
	GameState.log_event("tireless_hunting", {"who": resident_id})


func _go_down() -> void:
	_down_y = 0.2   # it lies lower than the Kept do
	super._go_down()


# ---------------------------------------------------------------- behavior

func _physics_process(delta: float) -> void:
	# The floor, the dead, the rising and the staggered behave like any of the Kept
	if target == null or state in [State.DEAD, State.DOWN, State.RISING, State.STUNNED]:
		super._physics_process(delta)
		return
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity.x = 0.0
	velocity.z = 0.0
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var here := bounds.has_point(target.global_position + Vector3(0, 0.5, 0))
	_timer -= delta
	_leap_cd -= delta
	_click_t -= delta
	var speed := RUN_SPEED * (1.0 + (fury - 1.0) * 0.6)

	match state:
		State.IDLE, State.TALKING:
			state = State.IDLE
			if not here:
				pass
			else:
				var running: bool = target.get("running") == true
				if dist < SEE or (running and dist < HEAR_RUN) or provoked:
					_hunt()
				elif _click_t <= 0.0 and dist < 12.0:
					# It's in here with you, and it isn't still: claws on the tile, somewhere
					_click_t = 4.0
					Sfx.play_at("claws", global_position, -10.0)
		State.STALKING:
			if not here:
				# You left. It prowls back and forth by the door you used, then settles.
				_face(to_target, delta * 0.5)
				return_to_idle_later(delta)
			else:
				_lost = 0.0
				var way := _way_round(to_target.normalized(), dist, delta)
				var straight := _open and _steer_side == 0
				_face(to_target if straight else way, delta * 1.6)
				_weave_t += delta
				# It swerves as it comes across open floor; round the furniture it keeps to the way
				var side := Vector3(-to_target.z, 0, to_target.x).normalized() * sin(_weave_t * 2.3) * WEAVE * clampf((dist - 1.5) / 3.0, 0.0, 1.0) if straight else Vector3.ZERO
				var step := (way + side).normalized() * speed
				velocity.x = step.x
				velocity.z = step.z
				if _click_t <= 0.0:
					_click_t = 0.35
					Sfx.play_at("claws", global_position, clampf(-dist * 1.5, -14.0, -3.0))
				if held_off():
					pass   # a grace moment (resident.gd held_off)
				elif dist < SLASH_RANGE and _can_strike(dist):
					_slash = true
					state = State.WINDUP
					_timer = SLASH_WINDUP / fury
				elif dist >= LEAP_MIN and dist <= LEAP_MAX and _leap_cd <= 0.0 and _can_leap():
					_slash = false
					state = State.WINDUP
					_timer = LEAP_WINDUP / maxf(1.0, fury * 0.9)
					_tried_at = Vector3.INF
					_leap_dir = to_target.normalized()   # locked in now: step out of the line
					Sfx.play_at("screech", global_position, 0.0)
					GameState.log_event("tireless_leap", {"who": resident_id})
					if not GameState.meta.get("hint_tireless", false):
						GameState.meta["hint_tireless"] = true
						GameState.save_meta()
						spoke.emit("It drops flat and shrieks. Get out of its line.", 2.5)
		State.WINDUP:
			if _slash:
				_face(to_target, delta * 3.0)
			else:
				_face(_leap_dir, delta * 6.0)
			if _timer <= 0.0:
				state = State.LUNGE
				_hit_this_lunge = false
				_timer = SLASH_TIME if _slash else LEAP_TIME
				Sfx.play_at("lunge", global_position, -2.0, 1.3)
		State.LUNGE:
			if _slash:
				if not _hit_this_lunge and dist < SLASH_RANGE + 0.2:
					_hit_this_lunge = true
					blow = 1
					hit_player.emit()
			else:
				var fwd := _leap_dir * LEAP_SPEED
				velocity.x = fwd.x
				velocity.z = fwd.z
				if not _hit_this_lunge and dist < LEAP_HIT:
					_hit_this_lunge = true
					blow = leap_blow
					hit_player.emit()
			if _timer <= 0.0:
				state = State.RECOVER
				_leap_cd = LEAP_COOL
				_timer = (0.5 if _hit_this_lunge or _slash else MISS_RECOVER) / fury
				if not _slash:
					_fell_short = Vector3.INF if _hit_this_lunge else target.global_position
				if not _slash and not _hit_this_lunge:
					Sfx.play_at("claws", global_position, -4.0, 0.8)   # skidding on the tile
		State.RECOVER:
			if not _slash and _timer > 0.3:
				# Still skidding the way it jumped
				var slide := _leap_dir * 2.0 * clampf(_timer, 0.0, 1.0)
				velocity.x = slide.x
				velocity.z = slide.z
			if _timer <= 0.0:
				state = State.STALKING
	move_and_slide()


var _lost := 0.0

func return_to_idle_later(delta: float) -> void:
	_lost += delta
	if _lost > 6.0:
		_lost = 0.0
		state = State.IDLE


## Nothing solid between it and you at chest height (so it doesn't leap into a rack).
func _clear_line(to: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), to + Vector3(0, 0.6, 0))
	q.exclude = [get_rid(), (target as CollisionObject3D).get_rid()]
	return space.intersect_ray(q).is_empty()

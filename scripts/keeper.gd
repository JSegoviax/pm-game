extends "res://scripts/resident.gd"
## The Keeper. The compound's oldest Kept, from before there was a lab: Ashgrove's first
## congregation kept the doors, and he still does. He has a key to every one of them.
##
## He follows you. Leave a room and, a little later, he comes through the same door. You hear
## him first: keys, a lot of keys, then footsteps that shake the floor. He walks; walk and he
## keeps pace, run and you gain on him. Up close he lifts the key ring and brings it down:
## a slow swing, easy to read, and it takes two pieces out of you.
##
## You can't kill him. Enough damage drops him to one knee for a while, that's all. What you
## can do is lose him: he won't set foot in a safe room (he waits outside, then gives up),
## the lift won't take his weight, and he won't follow you into Ashgrove's Sanctum. Keep
## ahead of him long enough and he gives up for a while, too.
##
## He comes up the night after someone has been below. Each time he catches up with you in a
## night, he's quicker to follow and a little faster. Once the story has run (fury), more so.

const CREATURE := preload("res://scripts/creature_model.gd")

const K_HP := 24
const PARK := Vector3(0, -60, 0)     # where he waits, out of the world, when he's not near you
const WALK := 1.38                   # you walk at 1.6 and run at 3.2
const WALK_MAX := 1.75
const FIRST_DELAY := 16.0            # from the first keys to the first door
const FOLLOW_DELAY := 11.0           # after you leave his room, before he's through the door
const FOLLOW_MIN := 4.5
const ARRIVE_PAUSE := 1.3            # he stands in the doorway first: your cue to move
const SWING_RANGE := 1.9
const SWING_WINDUP := 0.95
const SWING_TIME := 0.28
const SWING_HIT := 1.55
const SWING_RECOVER := 1.4
const KNEEL_TIME := 16.0             # down on one knee
const SAFE_WAIT := 25.0              # outside a safe room's door, before he gives up
const GIVE_UP := 75.0                # following you this long without catching up: he rests
const REST := 70.0                   # then he's gone this long before he comes again
const REST_MIN := 35.0

enum Where { DORMANT, AWAY, COMING, HERE, WAITING }

var main: Node                       # set by main.gd before it's added
var where := Where.DORMANT
var eta := 0.0                       # seconds until he comes through the door (COMING), or rests (AWAY/WAITING)
var room := ""                       # the room he's standing in, when he's in one
var chases := 0                      # how many times he's caught up with you tonight
var _arrive_at := Vector3.ZERO
var _arrive_yaw := 0.0
var _arrive_room := ""               # the room _arrive_at is in
var _pursuit := 0.0
var _track_room := ""
var _last_pos := Vector3.ZERO
var _cue_t := 0.0
var _step_t := 0.0
var _raise := 0.0
var _released := false

const SAFE := ["Records Room", "Staff Lounge"]
const SANCTUM := "Ashgrove's Sanctum"
const BELOW := ["Lab Corridor", "Trial Ward", "Monitor Room", "Staff Lounge", "Cold Storage", "Ossuary", "Choir Nave", "Ashgrove's Sanctum"]
const ARRIVE_LINES := [
	"The door behind you opens. Keys.",
	"Keys, right behind you. He's here.",
	"The door bangs open. He has to stoop to come through it.",
	"He's found you again.",
]


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 2.25
	cs.shape = cap
	cs.position.y = 1.12
	add_child(cs)
	_body = CREATURE.new()
	_body.name = "Model"
	add_child(_body)
	_body.build_keeper()
	hp = max_hp()
	down_time = KNEEL_TIME
	blow = 2
	chases = int(GameState.flags.get("keeper_chases", 0))
	_park()


func max_hp() -> int:
	return int(round(K_HP * fury))


func _process(delta: float) -> void:
	if where != Where.HERE and where != Where.WAITING:
		return
	var moving := state == State.STALKING and Vector2(velocity.x, velocity.z).length() > 0.1
	if moving:
		_walk += delta * 3.2
	_raise = move_toward(_raise, 1.0 if state == State.WINDUP else 0.0, delta * (1.6 if state == State.WINDUP else 4.0))
	if state in [State.DOWN, State.RISING]:
		return
	_body.lumber(_walk, moving, _raise, delta)


# ---------------------------------------------------------------- what the level sees

func can_talk() -> bool:
	return false


func wants_you() -> bool:
	return true


func can_finish() -> bool:
	return false


## What you see when you try to finish him.
func rest_line() -> String:
	return "He's breathing, slow and steady, through the wire. He isn't hurt. He's resting."


func words(text: String) -> String:
	return text.replace("{He}", "The Keeper").replace("{he}", "the Keeper").replace("{him}", "the Keeper").replace("{his}", "the Keeper's")


func is_target() -> bool:
	return where == Where.HERE and state not in [State.DOWN, State.RISING, State.DEAD]


## A gunshot carries. If he's on his way, he hurries.
func hear(_from: Vector3) -> void:
	if where == Where.COMING:
		eta = minf(eta, 3.5)
	elif where == Where.AWAY and _released:
		eta = minf(eta, 6.0)   # it brings him back sooner


func start_hostile() -> void:
	pass   # where he is depends on the night, not on a save


func start_asleep() -> void:
	pass


func start_dead(_how: String) -> void:
	pass   # he can't be finished


## Being shoved or shot only rocks him.
func stagger(from: Vector3, seconds := STUN_TIME) -> void:
	if not is_hostile() or state == State.WINDUP:
		return   # a swing on its way down doesn't stop
	state = State.STUNNED
	_timer = minf(seconds, STUN_TIME) * 0.3
	var away := global_position - from
	away.y = 0.0
	_knock = away.normalized() * 1.2 if away.length() > 0.01 else Vector3.ZERO


func _go_down() -> void:
	state = State.DOWN
	_timer = down_time / fury
	_warned = false
	_knock = Vector3.ZERO
	_body.rotation = Vector3(-0.5, 0, 0)    # down on one knee, head bowed
	_body.position = Vector3(0, -0.45, 0)
	went_down.emit()
	GameState.log_event("keeper_down", {"room": room})


## How strongly you're being hunted by him right now, 0..1, for the music and the tests.
func pressure() -> float:
	match where:
		Where.HERE:
			return 0.5 if is_down() else 1.0
		Where.COMING:
			return 0.35 if eta < 8.0 else 0.15
		Where.WAITING:
			return 0.25
	return 0.0


## Sends him now (the debug menu, and the tests).
func release_now(delay := 4.0) -> void:
	_released = true
	_start_coming(delay)


# ---------------------------------------------------------------- moving through the building

func _park() -> void:
	where = Where.DORMANT if not _released else Where.AWAY
	room = ""
	global_position = PARK
	visible = false
	collision_layer = 0
	velocity = Vector3.ZERO


func _start_coming(delay: float) -> void:
	where = Where.COMING
	eta = delay
	_cue_t = 0.0
	GameState.log_event("keeper_coming", {"eta": snappedf(delay, 0.1)})


func _rest(how: String, line := "") -> void:
	if line != "":
		spoke.emit(line, 3.0)
	GameState.log_event("keeper_lost", {"how": how})
	_park()
	where = Where.AWAY
	eta = maxf(REST_MIN, REST - chases * 8.0) / fury
	_pursuit = 0.0


## He steps into `to_room` at `pos`, facing `yaw`.
func _appear(to_room: String, pos: Vector3, yaw: float) -> void:
	room = to_room
	bounds = main._bounds.get(to_room, AABB())
	global_position = pos
	rotation.y = yaw
	visible = true
	collision_layer = 1
	_body.rotation = Vector3.ZERO
	_body.position = Vector3.ZERO
	if is_down() or hp <= 0:
		hp = max_hp()
	state = State.RECOVER
	_timer = ARRIVE_PAUSE


func _arrive() -> void:
	var to_room: String = main._room
	if _arrive_room != to_room:
		_pick_entry(to_room)
	_appear(to_room, _arrive_at, _arrive_yaw)
	where = Where.HERE
	chases += 1
	GameState.flags["keeper_chases"] = chases
	Sfx.play("door_bang", 0.0)
	Sfx.play("keys", -2.0)
	spoke.emit(ARRIVE_LINES[(chases - 1) % ARRIVE_LINES.size()] if chases > 1 else "The door opens. He has to stoop to come through it. Keys, a ring of them, in one huge hand.", 3.0)
	GameState.log_event("keeper_arrived", {"room": to_room})
	turned_hostile.emit()


## Called every frame: notices when the reporter goes through a door.
func _track() -> void:
	var p: Node3D = main.player
	if main._room != _track_room:
		var from := _track_room
		_track_room = main._room
		if from != "":
			_player_moved(from, _last_pos, main._room, p.global_position, p.rotation.y)
	_last_pos = p.global_position


func _player_moved(from: String, exit_pos: Vector3, to: String, arrive_pos: Vector3, yaw: float) -> void:
	if not GameState.world("been_below") and to in BELOW:
		GameState.remember("been_below")
	# The door you came through: that's where he'll come in, a step inside it
	_arrive_room = to
	var d := _door_near(arrive_pos)
	if d.is_empty():
		_arrive_at = arrive_pos
		_arrive_yaw = yaw
	else:
		var inward: Vector3 = d.inward
		_arrive_at = Vector3(d.pos.x, arrive_pos.y, d.pos.z) + inward * 0.7
		_arrive_yaw = atan2(-inward.x, -inward.z)
	var lift: bool = main.has_method("door_style_at") and main.door_style_at(exit_pos) == "lift"
	match where:
		Where.HERE, Where.WAITING:
			if lift:
				_rest("lift", "Above you, the keys stop. The lift won't take his weight.")
			elif to in SAFE or to == SANCTUM:
				_wait_outside(from, exit_pos)
			else:
				var down_left := maxf(0.0, _timer) if is_down() else 0.0
				_park()
				where = Where.COMING
				eta = _follow_delay() + down_left
				_cue_t = 0.0
				GameState.log_event("keeper_coming", {"eta": snappedf(eta, 0.1)})
		Where.COMING:
			if lift:
				_rest("lift", "The lift won't take his weight. Somewhere above, the keys stop.")
			elif to in SAFE or to == SANCTUM:
				_wait_outside(from, exit_pos)
			# Otherwise he just keeps coming: one more door between you
			else:
				eta += 1.5


## He stands outside the door you went through and waits for you to come back out.
func _wait_outside(from: String, exit_pos: Vector3) -> void:
	_park()
	where = Where.WAITING
	eta = SAFE_WAIT
	# Just inside the room you left, a step back from the door, facing it
	var d := _door_near(exit_pos)
	var inward: Vector3 = d.inward if not d.is_empty() else Vector3.BACK
	var at: Vector3 = d.pos if not d.is_empty() else exit_pos
	var spot := Vector3(at.x, exit_pos.y, at.z) + inward * 1.5
	_appear(from, spot, atan2(inward.x, inward.z))
	state = State.IDLE
	await get_tree().create_timer(2.5, false).timeout
	if where == Where.WAITING and main._room in SAFE:
		Sfx.play("keys", -12.0)
		spoke.emit("Outside the door, the keys stop.", 3.0)


## When he didn't follow you in (he came looking), he comes through the door of your room
## that's furthest from you, so there's time to see him and go.
func _pick_entry(to_room: String) -> void:
	var b: AABB = main._bounds.get(to_room, AABB())
	var p: Vector3 = main.player.global_position
	var best := {}
	var best_d := -1.0
	for d in main.doors:
		var inside: Vector3 = d.pos + d.inward * 0.7 + Vector3(0, 0.5, 0)
		if not b.has_point(inside) or d.get("hidden", false):
			continue
		var dd: float = inside.distance_to(p)
		if dd > best_d:
			best_d = dd
			best = d
	if best.is_empty():
		_arrive_at = p + Vector3(0, 0, 3.0)
		_arrive_yaw = 0.0
	else:
		var inward: Vector3 = best.inward
		_arrive_at = Vector3(best.pos.x, p.y, best.pos.z) + inward * 0.7
		_arrive_yaw = atan2(-inward.x, -inward.z)
	_arrive_room = to_room


## The door nearest `p` (within a few metres), from the level's list of doors.
func _door_near(p: Vector3) -> Dictionary:
	var best := {}
	var best_d := 3.0
	for d in main.doors:
		var dd: float = Vector2(p.x - d.pos.x, p.z - d.pos.z).length()
		if dd < best_d and absf(p.y - d.pos.y) < 3.0:
			best_d = dd
			best = d
	return best


func _follow_delay() -> float:
	return maxf(FOLLOW_MIN, FOLLOW_DELAY - chases * 1.8) / fury


func _speed() -> float:
	return minf(WALK_MAX, WALK + chases * 0.09) * (1.0 + (fury - 1.0) * 0.5)


# ---------------------------------------------------------------- the night

func _physics_process(delta: float) -> void:
	if main == null or not main._started or target == null:
		return
	_track()
	if main._busy or main._dead:
		if where == Where.HERE:
			velocity = Vector3.ZERO
		return
	var in_safe: bool = main._room in SAFE

	match where:
		Where.DORMANT:
			# He comes up once someone has been below and the compound is roused. The first
			# time ever, he waits until you're back upstairs.
			if GameState.world("been_below") and GameState.alert() >= 2:
				var first := not GameState.world("keeper_met")
				if first and main._room in BELOW:
					return
				_released = true
				if first:
					GameState.remember("keeper_met")
				Sfx.play("keys", -10.0)
				spoke.emit("Far off, a door you've never opened slams. Then keys. A lot of keys, coming closer." if first else "Somewhere in the building: keys.", 4.0)
				_start_coming(FIRST_DELAY / fury)
		Where.AWAY:
			eta -= delta
			if eta <= 0.0:
				Sfx.play("keys", -12.0)
				_start_coming(_follow_delay() + 6.0)
		Where.COMING:
			if in_safe or main._room == SANCTUM:
				return   # he waits; there's nowhere for him to come in
			eta -= delta
			_pursuit += delta
			# The warning: keys first, then footsteps, louder as he gets close
			_cue_t -= delta
			if eta < 7.0 and _cue_t <= 0.0:
				_cue_t = 1.4 if eta > 3.0 else 0.7
				Sfx.play("keys", lerpf(-6.0, -16.0, clampf(eta / 7.0, 0.0, 1.0)))
				if eta < 3.5:
					Sfx.play("keeper_step", -6.0)
					GameState.rumble(0.1, 0.25, 0.12)
			if _pursuit > GIVE_UP and eta > 2.0:
				_rest("outran", "The keys stop. Then they move away, slowly.")
			elif eta <= 0.0:
				_arrive()
		Where.WAITING:
			if main._room == room:
				where = Where.HERE   # you came back out, and he's right there
				state = State.RECOVER
				_timer = 0.6
				Sfx.play("keys", -2.0)
				spoke.emit("He was waiting.", 2.0)
				turned_hostile.emit()
			else:
				eta -= delta
				if eta <= 0.0:
					_rest("safe room", "The keys move off down the hall." if in_safe else "")
		Where.HERE:
			_pursuit = 0.0
			_here(delta)


func _here(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity.x = 0.0
	velocity.z = 0.0
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	_timer -= delta
	match state:
		State.IDLE, State.TALKING:
			state = State.STALKING
		State.STALKING:
			_face(to_target, delta * 0.9)
			var step := to_target.normalized() * _speed()
			velocity.x = step.x
			velocity.z = step.z
			_step_t -= delta
			if _step_t <= 0.0:
				_step_t = 0.75 / (_speed() / WALK)
				Sfx.play("keeper_step", clampf(-dist * 1.4, -16.0, -4.0))
				if dist < 6.0:
					GameState.rumble(0.05, 0.18, 0.08)
			if dist < SWING_RANGE:
				state = State.WINDUP
				_timer = SWING_WINDUP / maxf(1.0, fury * 0.85)
				Sfx.play("keys", -1.0)
				Sfx.play("keeper_breath", -4.0)
		State.WINDUP:
			_face(to_target, delta * 0.6)   # slow to turn with the ring over his head
			if _timer <= 0.0:
				state = State.LUNGE
				_timer = SWING_TIME
				_hit_this_lunge = false
				Sfx.play("keeper_swing", 0.0)
		State.LUNGE:
			var fwd := -global_transform.basis.z * 2.4
			velocity.x = fwd.x
			velocity.z = fwd.z
			var ahead := -global_transform.basis.z
			ahead.y = 0.0
			var facing := ahead.normalized().dot(to_target.normalized()) if dist > 0.01 else 1.0
			if not _hit_this_lunge and dist < SWING_HIT and facing > 0.35:
				_hit_this_lunge = true
				hit_player.emit()
				GameState.rumble(0.6, 1.0, 0.4)
			if _timer <= 0.0:
				state = State.RECOVER
				_timer = SWING_RECOVER / fury
		State.RECOVER:
			_face(to_target, delta * 0.4)
			if _timer <= 0.0:
				state = State.STALKING
		State.STUNNED:
			_knock = _knock.move_toward(Vector3.ZERO, delta * 6.0)
			velocity.x = _knock.x
			velocity.z = _knock.z
			if _timer <= 0.0:
				state = State.STALKING
		State.DOWN:
			if _timer <= 3.0 and not _warned:
				_warned = true
				Sfx.play("keeper_breath", -3.0)
				spoke.emit("The Keeper puts a hand on the floor and starts to stand.", 2.5)
			if _timer <= 0.0:
				state = State.RISING
				_timer = RISE_TIME
		State.RISING:
			var k := clampf(_timer / RISE_TIME, 0.0, 1.0)
			_body.rotation = Vector3(-0.5 * k, 0, 0)
			_body.position = Vector3(0, -0.45 * k, 0)
			if _timer <= 0.0:
				_body.rotation = Vector3.ZERO
				_body.position = Vector3.ZERO
				hp = max_hp()
				rose.emit()
				state = State.STALKING
	move_and_slide()

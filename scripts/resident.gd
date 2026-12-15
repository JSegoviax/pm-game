extends CharacterBody3D
## A resident who is no longer themselves.
## Idle until you talk to them or get too close. Says something almost normal, then follows you.
## Slow on purpose: you can always walk away. Get too close and it lunges. A shove stuns it.

signal spoke(text: String, seconds: float)
signal hit_player
signal turned_hostile
signal went_down
signal rose
signal stirred   # a sleeper turns over because you came close (R08 hangs on it)

enum State { IDLE, TALKING, STALKING, WINDUP, LUNGE, RECOVER, STUNNED, ASLEEP, STIRRING, DOWN, RISING, DEAD }

## What kind of resident this is. "member": talks, then follows you. "sleeper": asleep in the
## dormitory until you get close or make noise. "benefactor": one of the wealthy members, kept
## lucid; talks but only turns on you if you attack him. "worshipper" and "nurse": like members.
## Below: "subject" (asleep on a trial gurney, like a sleeper), "observer" (the trial's scientist;
## only turns if attacked), "reporter" (one who came before you), "choir" (only turns when the
## founder says so), "founder" (Father Ashgrove: he talks, and can't be hurt).
@export var kind := "member"
@export var resident_id := "hall"
## How roused the compound must be before this resident turns on you: 1 Uneasy, 2 Roused,
## 99 never (only if attacked). Below it, they talk, watch you, and let you pass.
@export var threshold := 1
## Said when the compound's alert reaches this resident's threshold and they turn.
@export var turn_line := "He stops smiling."
## Uses she/her in messages about this resident.
@export var she := false
## Said when a sleeping resident starts to wake because you came too close.
@export var stir_line := "In the bunk beside you, someone stirs."

const MODEL := preload("res://scripts/character_model.gd")

const MAX_HP := 6
const RISE_HP := 4          # they come back weaker, but they come back
const DOWN_TIME := 40.0     # seconds on the floor before getting back up
const RISE_WARNING := 8.0   # twitching starts this long before rising
const RISE_TIME := 1.6
const WAKE_WALK := 1.3      # sleepers stir if you walk this close
const WAKE_RUN := 2.6       # or run this close
const STIR_TIME := 1.5      # back away while he stirs and he settles again
const WAKE_RISE := 2.2      # a woken sleeper takes this long to get up

const NOTICE_RANGE := 2.4   # walks up on you without talking first
const TALK_RANGE := 3.2     # how far away you can start a conversation
const STALK_SPEED := 1.05
const LUNGE_TRIGGER := 1.8
const LUNGE_SPEED := 5.0
const LUNGE_TIME := 0.32
const WINDUP_TIME := 0.7
const RECOVER_TIME := 1.3
const STUN_TIME := 2.6
const HIT_RANGE := 0.95
const TURN_RATE := 4.0
const GRAVITY := 9.8
const LINE_TIME := 3.0
const FALL_TIME := 0.45     # how long a body takes to hit the floor
const STEER_LOOK := 0.7     # metres ahead it feels for furniture
const STEER_THINK := 0.12   # seconds between feeling ahead
const STEER_KEEP := 1.4     # seconds it keeps to the side it chose
const STEER_ANGLES := [0.6, 1.1, 1.57, 2.1]   # how far off the straight line it will turn, in radians

## Said when he notices you first.
@export var lines: PackedStringArray = [
	"\"Visiting hours ended at eleven. Everyone's downstairs for the meeting.\"",
	"He keeps smiling. He hasn't blinked once.",
]
## Said when you start the conversation.
@export var talk_lines: PackedStringArray = [
	"\"Excuse me. I'm with the Courier. I'm looking for whoever's in charge.\"",
	"He turns around slowly. \"Everyone is in charge. Everyone is downstairs.\"",
	"\"You should be downstairs too.\" He hasn't blinked once.",
]

var target: Node3D
var bounds: AABB  # the room it can't leave
var _steer_side := 0      # going round something: 1 one way, -1 the other, 0 straight at you
var _steer_angle := 0.0
var _steer_t := 0.0
var _steer_think := 0.0
var state := State.IDLE
var hp := MAX_HP
var finished_by := ""   # "burned", "axe" or "shot" once the body is finished
var down_time := DOWN_TIME
## How much faster and meaner than usual. 1.0 is a normal night; after the story runs, the Kept
## are awake and it goes up (see main.gd, "the Kept are awake").
var fury := 1.0
## How many pieces of health one of its blows takes. The Kept take one; the Tireless and the
## Keeper hit harder (see tireless.gd and keeper.gd).
var blow := 1
var _warned := false
var provoked := false     # attacked or shot at: hostile whatever the alert
var _talked := false      # said his piece; won't start talking on his own again
var talks := 0            # how many times the reporter has started a conversation with him
## The room this resident belongs to (the talk lines can depend on it).
var home_room := ""
var ripple: Callable   # set by the level: (room) -> whether the Roused ripple has reached it
var _rise_from := RISE_TIME
var _timer := 0.0
var _hit_this_lunge := false
var headless := false     # the shotgun took the head: it goes down and never gets up
var _pose := ""           # how the last hit threw it: "blunt", "blade", "shot" or "blast" (hit_pose)
var _pose_side := 1.0     # which way: +1 hit from its right, -1 from its left
var _stun_len := 1.0
var _knock := Vector3.ZERO
var _fall := 0.0            # counts down while the body is falling
var _fall_from := 0.0
var _down_y := 0.32         # how high off the floor the model's middle lies once down
var _body: Node3D
var _bob := 0.0
var _walk := 0.0
## Held by a scripted event (scripts/story_beats.gd): until GameState.night_time passes this, a
## calm resident does nothing of their own. With `hold_face` they keep their eyes on you.
var held_until := -1.0
var hold_face := false
var strolling := false   # an event is walking them somewhere: the legs move
var carrying := false    # holding something out in front (a tray of cups)
var reaching := false    # arms up toward you, whatever the state (an event's turn)


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)

	_body = MODEL.new()
	_body.name = "Model"
	add_child(_body)
	if kind == "reporter":
		# One who came before you: the last reporter, wearing what they wore, and the smile
		_body.build_reporter(maxi(1, int(GameState.meta.reporter) - 1), true)
	else:
		_body.build_kind(kind, resident_id, she)


func _process(delta: float) -> void:
	var moving := (state == State.STALKING and Vector2(velocity.x, velocity.z).length() > 0.1) or strolling
	if moving:
		_walk += delta * 4.5
	if strolling:
		_walk += delta * 4.5
	var reach := state in [State.STALKING, State.WINDUP, State.LUNGE, State.RECOVER] or carrying or reaching
	_body.animate(_walk, moving, reach, delta)


# ---------------------------------------------------------------- public

## Pronouns for messages about this resident: {he}/{him}/{He}/{his} become she/her for women.
func words(text: String) -> String:
	if kind == "reporter":
		# We don't know who they were, only that they were one of us
		return text.replace("{He}", "The reporter").replace("{His}", "The reporter's").replace("{he}", "the reporter") \
			.replace("{him}", "the reporter").replace("{his}", "the reporter's")
	var f := she or kind in ["worshipper", "nurse"]
	return text.replace("{He}", "She" if f else "He").replace("{His}", "Her" if f else "His").replace("{he}", "she" if f else "he") \
		.replace("{him}", "her" if f else "him").replace("{his}", "her" if f else "his")


func can_talk() -> bool:
	return state == State.IDLE and not story_held()


## Whether a scripted event has this resident for now.
func story_held() -> bool:
	return GameState.night_time < held_until


## Whether this resident is willing to attack you right now.
## A resident who waits for Roused turns only once the news has spread to their room
## (main.gd's ripple).
func wants_you() -> bool:
	if provoked:
		return true
	if GameState.alert() < threshold:
		return false
	if threshold == 2 and home_room != "" and ripple.is_valid():
		return ripple.call(home_room)
	return true


func _turn() -> void:
	state = State.STALKING
	turned_hostile.emit()


## A grace moment (GameState.hold_attacks): just through a door, or just done reading a line.
## Nobody starts a blow until it's over, and main.gd drops any blow that lands during it.
func held_off() -> bool:
	return GameState.attacks_held()


func is_hostile() -> bool:
	return state in [State.STALKING, State.WINDUP, State.LUNGE, State.RECOVER, State.STUNNED]


## Can be hit: awake, standing, and not already on the floor.
func is_target() -> bool:
	return kind != "founder" and state not in [State.DOWN, State.RISING, State.DEAD]


func is_down() -> bool:
	return state == State.DOWN or state == State.RISING


func is_dead() -> bool:
	return state == State.DEAD


func state_name() -> String:
	return (State.keys()[state] as String).to_lower()


## Takes damage. `heavy` hits on a stunned resident count double. Returns true if it went down.
func damage(amount: int, from: Vector3) -> bool:
	if not is_target():
		return false
	if state == State.STUNNED:
		amount *= 2
	hp -= amount
	provoked = true
	if hp <= 0:
		_go_down()
		if state == State.DOWN and _fall > 0.0:
			# The blow that drops them carries them a little way
			var away := global_position - from
			away.y = 0.0
			_knock = away.normalized() * 2.2 if away.length() > 0.01 else Vector3.ZERO
		return true
	# Any hit wakes a sleeper (he still has to get up) or ends the small talk
	if state in [State.ASLEEP, State.STIRRING]:
		_wake()
		return false
	if not is_hostile():
		_turn()
	stagger(from, 0.9)
	return false


## Each weapon throws a body its own way (main.gd calls this after a hit that didn't drop it):
## a pipe or a bat snaps the head and shoulders sideways, the axe doubles them over, a round
## spins them at the shoulder, and the shotgun bends them back and throws them furthest.
const POSES := {"pipe": "blunt", "clock_hand": "blunt", "fire_axe": "blade", "letter_opener": "blade",
	"revolver": "shot", "shotgun": "blast"}
const POSE_KNOCK := {"blunt": 0.7, "blade": 0.3, "shot": 0.85, "blast": 1.0}

func hit_pose(weapon: String, from: Vector3) -> void:
	if state != State.STUNNED:
		return
	_pose = str(POSES.get(weapon, "blunt"))
	var local := to_local(from)
	_pose_side = 1.0 if local.x >= 0.0 else -1.0
	_knock *= float(POSE_KNOCK[_pose])
	if _pose == "blunt":
		# A swing from the side pushes them sideways as well as back
		_knock = _knock.rotated(Vector3.UP, -0.6 * _pose_side)
	_body.rotation.y = 0.0


func _hit_pose_tick() -> void:
	var k := clampf(_timer / _stun_len, 0.0, 1.0)
	match _pose:
		"blunt":
			_body.rotation = Vector3(0.12 * k, 0.0, -0.5 * _pose_side * k)
		"blade":
			_body.rotation = Vector3(-0.5 * k, 0.0, 0.0)   # doubled over the blade
			_body.position.y = -0.12 * k
		"shot":
			_body.rotation = Vector3(0.3 * k, 0.75 * _pose_side * k, 0.0)   # spun at the shoulder
		"blast":
			_body.rotation = Vector3(0.8 * k, 0.0, 0.1 * _pose_side * k)   # bent right back
		_:
			_body.rotation.x = 0.35 * clampf(_timer * fury / STUN_TIME, 0.0, 1.0)  # reeling back


## The shotgun took the head (main.gd _blow_head_off). It falls the way the blast throws it and
## never gets up.
func lose_head(from: Vector3) -> void:
	if not _body.lose_head():
		return
	headless = true
	finished_by = "headless"
	provoked = true
	hp = 0
	_go_down()
	var away := global_position - from
	away.y = 0.0
	_knock = away.normalized() * 3.6 if away.length() > 0.01 else Vector3.ZERO


## Whether the shotgun can take this one's head: not the Keeper, the Founder or the Penitent
## (his head is under the clock's iron face), and not one already on the floor.
func can_lose_head() -> bool:
	return is_target() and kind not in ["keeper", "founder", "penitent"] and _body.has_method("lose_head") and _body.has_head()


## A gunshot nearby. Sleepers in the same room wake up.
func hear(from: Vector3) -> void:
	if state in [State.ASLEEP, State.STIRRING] and bounds.has_point(from + Vector3(0, 0.5, 0)):
		provoked = true
		_wake()


## Whether a body on the floor can be finished for good. The Keeper can't.
func can_finish() -> bool:
	return true


## Ends it for the night. `how`: "burned", "axe" or "shot".
func finish(how: String) -> void:
	if not is_down():
		return
	finished_by = how
	state = State.DEAD
	if how == "headless":
		headless = true
		_body.lose_head()
	_fall = 0.0
	_body.rotation.x = -PI / 2
	_body.position.y = _down_y
	if how == "burned":
		_body.scorch()
		var fire := OmniLight3D.new()
		fire.light_color = Color(1.0, 0.5, 0.15)
		fire.light_energy = 2.0
		fire.omni_range = 4.0
		fire.position.y = 0.5
		add_child(fire)
		create_tween().tween_property(fire, "light_energy", 0.0, 8.0)


## Puts the resident straight onto the floor as an already-finished body (resuming a paused night).
func start_dead(how: String) -> void:
	_go_down()
	lie_down()
	finish(how)


## Already on the floor when the night is picked up, with this long left before getting up.
func start_down(seconds: float) -> void:
	provoked = true
	hp = 0
	state = State.DOWN
	_timer = maxf(seconds, 0.1)
	_warned = _timer <= RISE_WARNING
	_knock = Vector3.ZERO
	collision_layer = 0
	lie_down()


## How long a body on the floor has before it gets up (0 when it isn't one).
func down_left() -> float:
	return maxf(_timer, 0.1) if state == State.DOWN else 0.0


func start_asleep() -> void:
	state = State.ASLEEP
	_body.rotation.x = -PI / 2
	_body.position = Vector3(0, 0.85, 0)


func _wake() -> void:
	state = State.RISING
	_timer = WAKE_RISE
	_rise_from = WAKE_RISE


## Down on the floor. They fall over FALL_TIME rather than snapping flat (see the DOWN state);
## `lie_down` puts a body straight on the floor, for one that was already there.
func _go_down() -> void:
	state = State.DOWN
	_timer = down_time
	_warned = false
	_knock = Vector3.ZERO
	_fall = FALL_TIME
	_fall_from = _body.rotation.x
	_body.rotation.y = 0.0
	_body.rotation.z = 0.0
	collision_layer = 0
	went_down.emit()


func lie_down() -> void:
	_fall = 0.0
	_knock = Vector3.ZERO
	_body.rotation = Vector3(-PI / 2, 0, 0)
	_body.position = Vector3(0, _down_y, 0)


func engage(by_player: bool) -> void:
	if state != State.IDLE:
		return
	state = State.TALKING
	# The talk lines in data/story/lines.json: a question and an answer the first time, something
	# shorter after, and never the same words twice running (story_events.gd, chat())
	var say: PackedStringArray = chat.call(self, "talk" if by_player else "notice") if chat.is_valid() else PackedStringArray()
	if say.is_empty():
		say = talk_lines if by_player else lines
		# A line from the story's table for what the reporter has done (story spec, the reactive lines)
		var extra := str(react.call(self, "talk" if by_player else "notice")) if react.is_valid() else ""
		if extra != "":
			if by_player and not say.is_empty():
				say = PackedStringArray([say[0], extra]) + say.slice(1)   # after the opener
			else:
				say = PackedStringArray([extra])   # said in passing: the one line
	if by_player:
		talks += 1
	_talk(say)


## Used when loading a save after he has already turned.
func start_hostile() -> void:
	provoked = true
	state = State.STALKING


func stagger(from: Vector3, seconds := STUN_TIME) -> void:
	if not is_hostile():
		return
	state = State.STUNNED
	_timer = seconds / fury
	_stun_len = maxf(_timer, 0.05)
	_pose = ""
	var away := global_position - from
	away.y = 0.0
	_knock = away.normalized() * 4.0 if away.length() > 0.01 else Vector3.ZERO
	_body.position.y = 0.0


# ---------------------------------------------------------------- behavior

func _physics_process(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity.x = 0.0
	velocity.z = 0.0
	if state == State.DOWN and _fall > 0.0:
		# Falling: slow at first, then all at once, sliding a little from the blow
		_fall = maxf(0.0, _fall - delta)
		var k := 1.0 - _fall / FALL_TIME
		k *= k
		_body.rotation.x = lerpf(_fall_from, -PI / 2, k)
		_body.position = Vector3(0, _down_y * k, 0)
		_knock = _knock.move_toward(Vector3.ZERO, delta * 7.0)
		velocity.x = _knock.x
		velocity.z = _knock.z
	if headless and state == State.DOWN and _fall <= 0.0:
		state = State.DEAD   # the shotgun took the head: on the floor for good
	if target == null:
		if state not in [State.ASLEEP, State.STIRRING]:
			move_and_slide()
		return

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var target_here := bounds.has_point(target.global_position + Vector3(0, 0.5, 0))
	_timer -= delta

	match state:
		State.DEAD:
			pass
		State.ASLEEP:
			var running: bool = target.get("running") == true
			if target_here and dist < (WAKE_RUN if running else WAKE_WALK) * fury:
				state = State.STIRRING
				_timer = STIR_TIME
				spoke.emit(stir_line, 2.0)
				stirred.emit()
		State.STIRRING:
			_body.rotation.z = sin(_timer * 18.0) * 0.08  # turning over
			var running: bool = target.get("running") == true
			var too_close := target_here and dist < (WAKE_RUN if running else WAKE_WALK) * fury + 0.4
			if not too_close:
				state = State.ASLEEP  # you backed off; he settles
				_body.rotation.z = 0.0
			elif _timer <= 0.0:
				_wake()
		State.DOWN when headless:
			pass
		State.DOWN:
			if _timer <= RISE_WARNING and not _warned:
				_warned = true
				if target_here:
					spoke.emit("On the floor, a hand closes. Then opens.", 3.0)
			if _timer <= RISE_WARNING:
				_body.rotation.z = sin(_timer * 30.0) * 0.05  # twitching
			if _timer <= 0.0:
				state = State.RISING
				_timer = RISE_TIME
				_rise_from = RISE_TIME
		State.RISING:
			var k := clampf(_timer / _rise_from, 0.0, 1.0)
			_body.rotation = Vector3(-PI / 2 * k, 0, 0)
			_body.position = Vector3(0, _down_y * k, 0)
			if _timer <= 0.0:
				_body.rotation = Vector3.ZERO
				_body.position = Vector3.ZERO
				collision_layer = 1
				var was_down := hp <= 0
				hp = (RISE_HP + int(round((fury - 1.0) * 5.0))) if was_down else hp
				rose.emit()
				if was_down or wants_you():
					_turn()
				else:
					# Woken, but the compound is calm: he stands and stares.
					state = State.IDLE
					_talked = true
					spoke.emit(words("{He} sits up and watches you. {He} doesn't lie back down."), 3.0)
		State.IDLE when story_held():
			if hold_face and target_here:
				_face(to_target, delta * 0.8)
		State.IDLE:
			# Once he's spoken (or if he never does), he watches you go by.
			if (_talked or lines.is_empty()) and target_here and dist < TALK_RANGE * 1.5:
				_face(to_target, delta * 0.3)
			# Once the compound is awake, nobody stops to talk first.
			if target_here and dist < NOTICE_RANGE and not _talked and not lines.is_empty() and fury <= 1.0:
				engage(false)
			elif target_here and dist < TALK_RANGE * 2.0 * fury and wants_you():
				spoke.emit(_turn_words(), 2.5)
				_turn()
		State.TALKING:
			_face(to_target, delta * 0.6)
		State.STALKING:
			if target_here:
				var way := _way_round(to_target.normalized(), dist, delta)
				_face(to_target if _steer_side == 0 else way, delta)
				var step := way * STALK_SPEED * fury
				if held_off() and dist < LUNGE_TRIGGER + 0.6:
					step = Vector3.ZERO   # a grace moment: it waits, just out of reach
				velocity.x = step.x
				velocity.z = step.z
				_bob += delta * 5.0
				if dist < LUNGE_TRIGGER and not held_off():
					state = State.WINDUP
					_timer = WINDUP_TIME / fury
		State.WINDUP when held_off():
			# A line came up or you came through a door mid-crouch: it straightens and waits
			_body.position.y = 0.0
			state = State.STALKING
		State.WINDUP:
			_face(to_target, delta * 2.0)
			_body.position.y = -0.08  # crouch before it springs
			if _timer <= 0.0:
				state = State.LUNGE
				_timer = LUNGE_TIME
				_hit_this_lunge = false
				_body.position.y = 0.0
		State.LUNGE:
			var fwd := -global_transform.basis.z * LUNGE_SPEED * (1.0 + (fury - 1.0) * 0.5)
			velocity.x = fwd.x
			velocity.z = fwd.z
			if not _hit_this_lunge and dist < HIT_RANGE:
				_hit_this_lunge = true
				hit_player.emit()
			if _timer <= 0.0:
				state = State.RECOVER
				_timer = RECOVER_TIME / fury
		State.RECOVER:
			if _timer <= 0.0:
				state = State.STALKING
		State.STUNNED:
			_knock = _knock.move_toward(Vector3.ZERO, delta * 6.0)
			velocity.x = _knock.x
			velocity.z = _knock.z
			_hit_pose_tick()
			if _timer <= 0.0:
				_body.rotation = Vector3.ZERO
				_body.position.y = 0.0
				_pose = ""
				state = State.STALKING

	if state == State.STALKING:
		_body.rotation.z = sin(_bob) * 0.06  # an uneven, wrong walk
	elif state not in [State.DOWN, State.DEAD, State.ASLEEP, State.STIRRING, State.RISING] and not (state == State.STUNNED and _pose != ""):
		_body.rotation.z = 0.0
	# Lying on a bed or gurney: stay put. Its collision box would push the sleeper off it.
	if state not in [State.ASLEEP, State.STIRRING]:
		move_and_slide()


## Walking at you with a table in the way: feels a little ahead and, when something that
## isn't you is there, goes round it by the first clear side, and keeps to that side until
## it is past. Only inside its own room; it never plans a route, it just doesn't stand
## pushing at a desk any more.
func _way_round(dir: Vector3, dist: float, delta: float) -> Vector3:
	_steer_t -= delta
	_steer_think -= delta
	if dist < LUNGE_TRIGGER + 0.2:
		_steer_side = 0
		return dir
	if _steer_think > 0.0:
		return dir.rotated(Vector3.UP, _steer_angle) if _steer_side != 0 else dir
	_steer_think = STEER_THINK
	if not _blocked(dir, minf(STEER_LOOK, dist - 0.4)):
		if _steer_t <= 0.0:
			_steer_side = 0
			_steer_angle = 0.0
		if _steer_side == 0:
			return dir
		# Just past the corner: ease back toward you, but not yet straight at you
		_steer_angle = move_toward(_steer_angle, 0.0, 0.35)
		if not _blocked(dir.rotated(Vector3.UP, _steer_angle), STEER_LOOK):
			return dir.rotated(Vector3.UP, _steer_angle)
	var sides: Array = [_steer_side] if _steer_side != 0 else [1, -1]
	for a: float in STEER_ANGLES:
		var open: Array = []
		for side: int in sides:
			if not _blocked(dir.rotated(Vector3.UP, a * side), STEER_LOOK):
				open.append(side)
		if open.is_empty():
			continue
		var pick: int = open[0]
		if open.size() == 2 and _blocked(dir.rotated(Vector3.UP, a), STEER_LOOK * 2.2) and not _blocked(dir.rotated(Vector3.UP, -a), STEER_LOOK * 2.2):
			pick = -1   # both open here, but only one stays open
		_steer_side = pick
		_steer_angle = a * pick
		_steer_t = STEER_KEEP
		return dir.rotated(Vector3.UP, _steer_angle)
	return dir   # boxed in: push on as before


## Whether something other than its target is in the way of a step in this direction.
func _blocked(dir: Vector3, reach: float) -> bool:
	if reach <= 0.05:
		return false
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, dir * reach, hit):
		return false
	for i in hit.get_collision_count():
		if hit.get_collider(i) != target and hit.get_normal(i).y < 0.7:
			return true
	return false


func _face(dir: Vector3, weight: float) -> void:
	if dir.length() < 0.01:
		return
	var want := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, want, clampf(weight * TURN_RATE, 0.0, 1.0))


## Set by the level: shows a line and waits for the player to press the action button.
var say_line: Callable
var react: Callable   # (resident, "talk" | "notice" | "turn") -> a reactive line, or ""
var chat: Callable    # (resident, "talk" | "notice") -> the lines to say, or none for their own


## What he says as he turns: a reactive line if one fits, or his own. An event that blanked his
## turn line (R06's cut says it) keeps it blank.
func _turn_words() -> String:
	if turn_line == "" or not react.is_valid():
		return turn_line
	var extra := str(react.call(self, "turn"))
	return extra if extra != "" else turn_line

func _talk(say: PackedStringArray) -> void:
	for line_ in say:
		var line := words(line_)
		if say_line.is_valid():
			await say_line.call(line)
		else:
			spoke.emit(line, LINE_TIME)
			await get_tree().create_timer(LINE_TIME, false).timeout
		if not is_inside_tree():
			return
	if state != State.TALKING:
		return
	_talked = true
	if wants_you():
		_turn()
	else:
		state = State.IDLE  # he has said his piece; he'll watch you, and say it again if asked

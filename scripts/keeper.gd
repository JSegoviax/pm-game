extends "res://scripts/resident.gd"
## The Keeper. The compound's oldest Kept, from before there was a lab: Ashgrove's first
## congregation kept the doors, and he still does. He has a key to every one of them.
##
## He finds you. In Hardcore he follows: leave a room and, a little later, he comes through the
## same door. Outside Hardcore (v0.9.33, Jaime's call) he doesn't: he stays in the room you left
## him in, gives up after a few seconds, and comes looking again later in the stretch. You hear
## him first: keys, a lot of keys, then footsteps that shake the floor. He walks; walk and he
## keeps pace, run and you gain on him. Up close he lifts the key ring and brings it down:
## a slow swing, easy to read, and it takes two pieces out of you.
##
## You can't kill him, except in the compound turned over with the Observer's bandana on
## (overturned.gd; Jaime, 26 Dec: "The power up should enable to player to kill the keeper for
## good"): there, on his knee, he can be finished. He stays dead for every later night in there,
## and leaves his plate behind. Everywhere else, enough damage drops him to one knee for about a minute, and each time
## he goes down in a night something falls out of his habit: rounds, then bandages, then a
## heavy hammer spring for the revolver, then a whole box of rounds (KEEPER_DROPS). Then, as
## in RE3 (v0.9.33, Jaime's pick), he's done with you for that stretch: he gets up and goes,
## or doesn't follow if you leave first, and only the next stretch brings him back. What you
## can do is lose him: he won't set foot in a safe room (he waits outside, then gives up),
## the lift won't take his weight, and he won't follow you into Ashgrove's Sanctum. Keep
## ahead of him long enough and he gives up for a while, too.
##
## He doesn't hunt you all night. He hunts in stretches (HUNTS), each opened by something you
## do and closed by reaching the next part of the compound, and between them he's gone:
##   1. The house: once you've been below tonight and come back up. That's his rule, older than
##      the lab: nothing that has been below comes back up. The first time each night, Ashgrove
##      says so on the speakers (story event R11) and the keys start when he's done. Ends when you
##      go back down to the lab (the lift, or the gate in the basement). On nights the Kept are
##      awake, the house is his as soon as the compound is roused, as before.
##   2. The lab: once you have the Trial Keycard, reach the Monitor Room, or have been down
##      there a while. Ends when you go down into the crypt.
##   3. The crypt: once you reach the Choir Nave, or have been down there a while. Ends at
##      the Sanctum's door.
##   4. The way out: once you come back out of the Sanctum, or the story runs tonight. It
##      lasts the rest of the night.
## None of it happens until someone has been below at least once (the first time ever, he
## comes up after them once they're back upstairs). Each time he catches up with you in a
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
const KNEEL_TIME := 55.0             # down on one knee: about a minute
const SAFE_WAIT := 25.0              # outside a safe room's door, before he gives up
const STAY_WAIT := 12.0              # outside Hardcore: in the room you left him in, before he gives up
const GIVE_UP := 75.0                # following you this long without catching up: he rests
const REST := 70.0                   # then he's gone this long before he comes again
const REST_MIN := 35.0

enum Where { DORMANT, AWAY, COMING, HERE, WAITING }

## The stretches of the night he hunts in. `opens` and `closes` are milestones (see _reached).
## A stretch closes for good once its milestone comes, and a later one can only open after it.
const HUNTS := [
	{"id": "house", "opens": "roused_above", "closes": "went_to_lab",
		"line": "Somewhere in the building: keys.",
		"gone": "Above you, far off, a door slams. The keys go quiet."},
	{"id": "lab", "opens": "deep_in_lab", "closes": "went_to_crypt",
		"line": "From the stairwell: keys, coming down. He's found the way into the lab.",
		"gone": "Behind you, up in the lab, the keys stop. He doesn't come down here."},
	{"id": "crypt", "opens": "deep_in_crypt", "closes": "went_to_sanctum",
		"line": "Keys on the steps above the bones. He's come down after you.",
		"gone": "Outside, the keys stop at the threshold. He won't come in here."},
	{"id": "way_out", "opens": "on_the_way_out", "closes": "",
		"line": "Keys. Closer than before, and moving faster. He knows you're leaving.",
		"gone": ""},
]
## The story event that tells you why he's coming, the first time each night you come back up.
const RULE_EVENT := "R11_nothing_comes_back_up"
## If that event can't play by then (seconds of play), he comes anyway.
const BEAT_WAIT := 45.0
const LAB_TIME := 100.0              # this long in the lab and he comes down anyway
const CRYPT_TIME := 70.0
## What falls from his habit each time he goes down in a night, in order. Then nothing.
const KEEPER_DROPS := ["rounds", "bandages", "hammer_spring", "rounds_box"]

var _kneel_lift := 0.0   # on the steps, how far up he kneels (_kneel_on)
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
var _released := false
var hunt := -1                       # the stretch he's hunting in now (HUNTS), or -1
var _last_hunt := -1                 # the latest stretch that has opened tonight
var _printed_start := false
var _beat_t := -1.0                  # seconds spent waiting for R11 to finish, or -1
## The endgame's modes (scripts/endgame.gd). In a Long Night he waits until Compline (`held`);
## in Unbroken he staggers when hurt but never goes down on one knee.
var held := false
var never_kneels := false

## Safe rooms are main.is_safe_room(): the Records Room, the Staff Lounge and every typewriter room.
const SANCTUM := "Ashgrove's Sanctum"
var _hush := 0.0   # what's left of a quiet he doesn't come in
const LAB := ["Lab Corridor", "Trial Ward", "Monitor Room", "Staff Lounge", "Cold Storage", "Bath Hall"]
const CRYPT := ["Ossuary", "Choir Nave", "Ashgrove's Sanctum"]
const BELOW := ["Lab Corridor", "Trial Ward", "Monitor Room", "Staff Lounge", "Cold Storage", "Bath Hall", "Ossuary", "Choir Nave", "Ashgrove's Sanctum"]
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
	_body.gait.walk = "walk_large"   # slow and heavy, his weight going from foot to foot
	_body.gait.stretch = 1.0
	hp = max_hp()
	down_time = KNEEL_TIME
	blow = 2
	chases = int(GameState.flags.get("keeper_chases", 0))
	_last_hunt = int(GameState.flags.get("keeper_last_hunt", -1))
	_printed_start = GameState.world("story_printed") and not GameState.flags.get("keeper_printed_tonight", false)
	hunt = _hunt_kept()
	_park()
	if hunt >= 0:
		_released = true
		_start_coming(FIRST_DELAY / fury)


## A night picked up from an autosave in the middle of one of his stretches: he's still hunting in it,
## and starts from the first keys. (A typewriter's room is safe, and pausing there has always ended
## the stretch.)
func _hunt_kept() -> int:
	var h := int(GameState.saved_as.get("hunt", -1))
	return h if h >= 0 and h < HUNTS.size() and h == _last_hunt and not slain() else -1


func max_hp() -> int:
	return int(round(K_HP * fury))


func _process(delta: float) -> void:
	if where != Where.HERE and where != Where.WAITING:
		return
	var moving := state == State.STALKING and Vector2(velocity.x, velocity.z).length() > 0.1
	if moving:
		_walk += delta * Vector2(velocity.x, velocity.z).length() * _body.stride_rate()
	_body.idle_fps = IDLE_FPS
	_body.look_at_point = target.global_position + Vector3(0, 1.4, 0) if target != null and is_instance_valid(target) and state not in [State.DOWN, State.RISING, State.DEAD] else Vector3.INF
	if state != _anim_state:
		_anim_state = state
		if state == State.WINDUP:
			_body.bring_down(_timer + 0.08, 0.9 * fury)
		elif state == State.STUNNED:
			_reel()
	if state in [State.DOWN, State.RISING, State.DEAD]:
		_body.animate(_walk, false, false, delta)   # on one knee, or getting off it (the kneel clip)
		return
	_body.lumber(_walk, moving, delta)


## A blow rocks him. It doesn't stop his feet.
func _reel() -> void:
	_body.play("hit_chest", {"parts": "upper", "speed": 0.6, "fade": 0.1, "out": 0.4})


# ---------------------------------------------------------------- what the level sees

func _width() -> float:
	return 0.42


func can_talk() -> bool:
	return false


func wants_you() -> bool:
	return true


func can_finish() -> bool:
	return GameState.mode == "overturned" and GameState.worn("bandana")


## Killed, tonight or on an earlier night in the compound turned over: he never comes again.
static func slain() -> bool:
	return GameState.mode == "overturned" and GameState.world("keeper_slain")


## On his knee, and then not. He goes over onto his face, and what he wore under the habit all
## these years comes off him.
func finish(how: String) -> void:
	if not is_down() or not can_finish():
		return
	finished_by = how
	state = State.DEAD
	hunt = -1
	velocity = Vector3.ZERO
	collision_layer = 0
	GameState.remember("keeper_slain")
	GameState.flags["keeper_fell"] = {"room": room, "x": snappedf(global_position.x, 0.01), "y": snappedf(global_position.y, 0.01),
		"z": snappedf(global_position.z, 0.01), "yaw": snappedf(rotation.y, 0.001)}
	_body.position = Vector3.ZERO
	_body.play("fall_kneel", {"hold": true, "fade": 0.35, "from": 2.6, "to": 3.95})
	GameState.log_event("keeper_slain", {"room": room, "how": how})
	Sfx.play_at("keys", global_position, 2.0, 0.7)
	Sfx.play_at("impact", global_position, 0.0, 0.6)
	await get_tree().create_timer(1.7, false).timeout
	_body.lie_as("fall_kneel", 3.95)   # at rest: nothing of him moves again


## Where he fell earlier tonight (a paused night picked up again).
func start_dead(how: String) -> void:
	var at: Dictionary = GameState.flags.get("keeper_fell", {})
	if at.is_empty():
		return
	_appear(str(at.room), Vector3(at.x, at.y, at.z), at.yaw)
	finished_by = how
	state = State.DEAD
	where = Where.HERE
	collision_layer = 0
	_body.lie_as("fall_kneel", 3.95)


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


## Being shoved or shot only rocks him.
func stagger(from: Vector3, seconds := STUN_TIME) -> void:
	if not is_hostile() or state == State.WINDUP:
		return   # a swing on its way down doesn't stop
	state = State.STUNNED
	_timer = minf(seconds, STUN_TIME) * 0.3
	var away := global_position - from
	away.y = 0.0
	_knock = away.normalized() * 1.2 if away.length() > 0.01 else Vector3.ZERO
	_body.flinch(from, 0.7)


func damage(amount: int, from: Vector3) -> bool:
	var down := super(amount, from)
	return down and not never_kneels


func _go_down() -> void:
	if never_kneels:
		hp = max_hp()
		state = State.STUNNED
		_timer = STUN_TIME * 0.5
		spoke.emit("He staggers, finds his feet, and keeps coming.", 2.5)
		GameState.log_event("keeper_staggered", {"room": room})
		return
	state = State.DOWN
	_timer = down_time / fury
	_warned = false
	_knock = Vector3.ZERO
	_body.play("kneel", {"hold": true, "fade": 0.25, "speed": 1.6})   # down on one knee, head bowed
	_body.rotation = Vector3.ZERO
	_kneel_lift = _kneel_on()
	_body.position = Vector3(0, _kneel_lift, 0)
	went_down.emit()
	GameState.log_event("keeper_down", {"room": room})
	_drop()


## How far above his feet the floor he kneels on is drawn: on the Basement Stairs the steps stand
## proud of the ramp he walks on, and he sank into them (Jaime, v0.9.34 on the Deck: "The stalker
## clips through the ground when he goes down"). He kneels on the highest step under him.
func _kneel_on() -> float:
	var ahead := -global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
	var top := -INF
	for d in [-0.4, 0.0, 0.3, 0.6, 0.9]:
		top = maxf(top, surface_at(global_position + ahead * float(d)))
	return maxf(0.0, top - global_position.y) if top > -INF else 0.0


## Where it comes to rest: in front of him, or behind him when he can be finished, so the button is
## for that and not for this. Never in a doorway: he mostly goes down just inside the door he came in by.
func drop_spot() -> Vector3:
	var ahead := -global_transform.basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var across := global_basis.x
	var ways := [ahead * 0.9, across * 1.1, across * -1.1, ahead * -0.9]
	if can_finish():
		ways = [ahead * -0.9, ahead * -1.4, across * 1.6, across * -1.6]
	var at: Vector3 = main.rest_spot(room, global_position, ways)
	at.y = (global_position.y if at.distance_to(global_position) < 2.0 else at.y - 0.05) + 0.02
	return at


## Something falls out of his habit as he goes down: the next thing in KEEPER_DROPS.
func _drop() -> void:
	var n := int(GameState.flags.get("keeper_drops", 0))
	if n >= KEEPER_DROPS.size() or main == null or not main.has_method("_pickup"):
		return
	GameState.flags["keeper_drops"] = n + 1
	var at := drop_spot()
	var slot := "%s#keeper%d" % [KEEPER_DROPS[n], n + 1]
	main._pickup(slot, at)
	GameState.flags["keeper_dropped_" + slot] = [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)]
	Sfx.play("keys", -4.0, 1.2)
	GameState.log_event("keeper_dropped", {"item": KEEPER_DROPS[n]})
	await get_tree().create_timer(1.2, false).timeout
	spoke.emit("Something falls out of his habit and hits the floor." if n == 0 else "Something else falls from his habit.", 2.5)


## How strongly you're being hunted by him right now, 0..1, for the music and the tests.
func pressure() -> float:
	if is_dead():
		return 0.0
	match where:
		Where.HERE:
			return 0.5 if is_down() else 1.0
		Where.COMING:
			return 0.35 if eta < 8.0 else 0.15
		Where.WAITING:
			return 0.25
	return 0.0


## The stretch that ends only at the gate, whatever came before it (the bell ending's run).
func last_stretch() -> void:
	hunt = HUNTS.size() - 1
	_last_hunt = hunt
	GameState.flags["keeper_last_hunt"] = hunt


## Sends him now (the bell ending, the debug menu, and the tests).
func release_now(delay := 4.0) -> void:
	if slain():
		return
	_released = true
	if hunt < 0:
		hunt = maxi(0, _last_hunt)
		_last_hunt = hunt
		GameState.flags["keeper_last_hunt"] = _last_hunt
	_start_coming(delay)


# ---------------------------------------------------------------- moving through the building

func _park() -> void:
	where = Where.AWAY if hunt >= 0 else Where.DORMANT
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
	_body.stop(0.0)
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
	Sfx.play_at("door_bang", _arrive_at, 0.0)
	Sfx.play_at("keys", _arrive_at, -2.0)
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
	if to in BELOW:
		GameState.flags["below_tonight"] = true
	var lift: bool = main.has_method("door_style_at") and main.door_style_at(exit_pos) == "lift"
	# Reaching the next part of the compound: the milestones that end his stretches
	if to in LAB and not from in LAB:
		GameState.flags["keeper_went_to_lab"] = true
	if to in CRYPT and not from in CRYPT:
		GameState.flags["keeper_went_to_crypt"] = true
	if to == SANCTUM:
		GameState.flags["keeper_went_to_sanctum"] = true
	if slain():
		return
	if hunt >= 0 and str(HUNTS[hunt].closes) != "" and GameState.flags.get("keeper_" + str(HUNTS[hunt].closes), false):
		_end_hunt("Above you, the keys stop. The lift won't take his weight." if lift and where != Where.DORMANT else "")
		return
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
	if where == Where.HERE and is_down():
		_beaten(true)
		return
	match where:
		Where.HERE, Where.WAITING:
			if lift:
				_rest("lift", "Above you, the keys stop. The lift won't take his weight.")
			elif _safe(to) or to == SANCTUM:
				_wait_outside(from, exit_pos)
			elif not follows():
				# Outside Hardcore he doesn't come through the door after you: he stays where you
				# left him a little while, then gives up until he comes looking again
				_stay_behind()
				spoke.emit("Behind you, the keys stop at the door. He doesn't follow.", 2.5)
				GameState.log_event("keeper_stayed", {"room": from})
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
			elif _safe(to) or to == SANCTUM:
				_wait_outside(from, exit_pos)
			# Otherwise he just keeps coming: one more door between you
			else:
				eta += 1.5


## Whether he comes through the door after you. Only in Hardcore (Jaime, 13 Dec 2026: "I think
## this should be used in hard core mode"). In the story and the other modes he hunts his
## stretches the same, but each time he finds you, leaving the room loses him for a while.
func follows() -> bool:
	return GameState.mode == "hardcore"


## He stands outside the door you went through and waits for you to come back out.
func _safe(room: String) -> bool:
	if room == "Bath Hall":
		return true   # not into the water, and not in on that fight (bath_hall.gd)
	if room == "Monitor Room":
		return true   # "He never comes in here," the Observer says of him (observer.keeper.met), and it's one way in and out
	return main.is_safe_room(room) if main.has_method("is_safe_room") else room in ["Records Room", "Staff Lounge"]


## Outside Hardcore: he stops where he stands, in the room you left, and waits a little.
func _stay_behind() -> void:
	where = Where.WAITING
	eta = STAY_WAIT
	velocity = Vector3.ZERO
	if not is_down():
		state = State.IDLE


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
	if where == Where.WAITING and _safe(main._room):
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
	if slain():
		return   # for good: he lies where he fell tonight, and on later nights he isn't there
	if main._busy or main._dead:
		if where == Where.HERE:
			velocity = Vector3.ZERO
		return
	var in_safe: bool = _safe(main._room)

	_stretches(delta)
	match where:
		Where.DORMANT:
			pass   # between stretches: gone
		Where.AWAY:
			eta -= delta
			if eta <= 0.0 and hunt >= 0:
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
				# From the door he'll come through, if that's settled, and through the door
				if _arrive_room == main._room:
					Sfx.play_at("keys", _arrive_at, lerpf(-6.0, -16.0, clampf(eta / 7.0, 0.0, 1.0)) + 4.0, 1.0, true)
				else:
					Sfx.play("keys", lerpf(-6.0, -16.0, clampf(eta / 7.0, 0.0, 1.0)))
				if eta < 3.5 and _arrive_room == main._room:
					Sfx.play_at("keeper_step", _arrive_at, -2.0, 1.0, true)
				elif eta < 3.5:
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


# ---------------------------------------------------------------- the stretches he hunts in

## Opens and closes the stretches of the night as you reach them (HUNTS).
func _stretches(delta: float) -> void:
	var room_now: String = main._room
	# Count time spent down there, for the stretches that open after a while
	if room_now in LAB:
		GameState.flags["keeper_lab_t"] = float(GameState.flags.get("keeper_lab_t", 0.0)) + delta
	elif room_now in CRYPT:
		GameState.flags["keeper_crypt_t"] = float(GameState.flags.get("keeper_crypt_t", 0.0)) + delta
	if room_now == SANCTUM:
		GameState.flags["keeper_sanctum"] = true
	elif GameState.flags.get("keeper_sanctum", false):
		GameState.flags["keeper_left_sanctum"] = true
	if GameState.world("story_printed") and not _printed_start:
		GameState.flags["keeper_printed_tonight"] = true
	if held or (not GameState.world("been_below") and not _released):
		return
	# The stretch he's in ends when you reach the next part of the compound
	if hunt >= 0:
		var close: String = HUNTS[hunt].closes
		if close != "" and GameState.flags.get("keeper_" + close, false):
			_end_hunt()
		return
	var bath: Object = main.get("bath")
	if bath != null and bath.fighting:
		_hush = 20.0   # (one thing at a time: his door waits till the Stringer's down, and a breath more)
	if _hush > 0.0:
		_hush -= delta
		return
	for i in range(_last_hunt + 1, HUNTS.size()):
		var h: Dictionary = HUNTS[i]
		if _reached(h.opens):
			if i == 0 and _rule_first(delta):
				return
			_open_hunt(i)
			return


## The first time each night he's let loose in the house, Ashgrove explains his rule first (R11).
## True while that's still to come or still playing: he waits for it, then comes.
func _rule_first(delta: float) -> bool:
	if GameState.flags.get("keeper_loose", false) or _awake():
		return false
	var story = main.get("story") if main else null
	if story == null or story.muted or story.event(RULE_EVENT).is_empty():
		return false
	if _beat_t < 0.0:
		_beat_t = 0.0
		if not story.fired_tonight(RULE_EVENT):
			story.trigger("moment", {"room": str(main._room), "name": "back_up"})
		return true
	_beat_t += delta
	return _beat_t < BEAT_WAIT


func _awake() -> bool:
	return main != null and main.has_method("awake") and main.awake()


## Has the night reached milestone `m`?
func _reached(m: String) -> bool:
	var room_now: String = main._room
	match m:
		"roused_above":
			return GameState.alert() >= 2 and not room_now in BELOW and room_now != "" \
				and (GameState.flags.get("below_tonight", false) or _awake())
		"deep_in_lab":
			return room_now in LAB and (GameState.has_item("key_keycard") or room_now == "Monitor Room" \
				or float(GameState.flags.get("keeper_lab_t", 0.0)) > LAB_TIME / fury)
		"deep_in_crypt":
			return room_now in CRYPT and room_now != SANCTUM and (room_now == "Choir Nave" \
				or float(GameState.flags.get("keeper_crypt_t", 0.0)) > CRYPT_TIME / fury)
		"on_the_way_out":
			return room_now != SANCTUM and (GameState.flags.get("keeper_left_sanctum", false) \
				or GameState.flags.get("keeper_printed_tonight", false))
	return false


func _open_hunt(i: int) -> void:
	hunt = i
	_last_hunt = i
	GameState.flags["keeper_last_hunt"] = i
	if str(HUNTS[i].closes) != "":
		GameState.flags["keeper_" + str(HUNTS[i].closes)] = false   # it has to happen from here on
	_released = true
	var first := not GameState.world("keeper_met")
	if first:
		GameState.remember("keeper_met")
	Sfx.play("keys", -10.0)
	spoke.emit("Far off, a door you've never opened slams. Then keys. A lot of keys, coming closer." if first else str(HUNTS[i].line), 4.0)
	GameState.log_event("keeper_hunt", {"stretch": HUNTS[i].id})
	_start_coming(FIRST_DELAY / fury)
	if main and main.get("story"):
		main.story.trigger("moment", {"room": str(main._room), "name": "keeper_hunts"})   # L03


## You've reached the next part of the compound: this stretch is over, and he goes.
## Put down, he's done with you for this stretch, as in the old games: he gets up and goes, and
## only the next stretch brings him back (the way out has no next one, so that's him gone for the
## night). Leaving the room while he's down counts too: he doesn't follow. What he dropped stays.
func _beaten(left: bool) -> void:
	if hunt < 0:
		return
	var id := str(HUNTS[hunt].id)
	GameState.flags["keeper_beaten_" + id] = true
	GameState.log_event("keeper_beaten", {"stretch": id, "left": left})
	var line: String
	if left:
		line = "Behind you, the keys don't follow."
	elif id == "way_out":
		line = "The Keeper gets to his feet, turns his back on you and goes. He won't come for you again tonight."
	else:
		line = "The Keeper gets to his feet, turns his back on you and goes. He won't come for you again until something wakes him."
	_end_hunt(line)


func _end_hunt(line := "") -> void:
	var h: Dictionary = HUNTS[hunt]
	GameState.log_event("keeper_hunt_over", {"stretch": h.id})
	hunt = -1
	var was := where
	if line != "":
		spoke.emit(line, 3.0)
	elif was == Where.HERE and main._room == room:
		# He's in the room with you: he stops, and goes back the way he came
		spoke.emit("He stops. He listens to something you can't hear, then turns and goes.", 3.0)
	elif was != Where.DORMANT and str(h.gone) != "":
		spoke.emit(str(h.gone), 3.0)
	_park()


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
			var way := _way_round(to_target.normalized(), dist, delta)
			_face(to_target if _open and _steer_side == 0 else way, delta * 0.9)
			var step := way * _speed()
			velocity.x = step.x
			velocity.z = step.z
			_step_t -= delta
			if _step_t <= 0.0:
				_step_t = 0.75 / (_speed() / WALK)
				Sfx.play_at("keeper_step", global_position, clampf(-dist * 1.4, -16.0, -4.0))
				if dist < 6.0:
					GameState.rumble(0.05, 0.18, 0.08)
			if dist < SWING_RANGE and _can_strike(dist) and not held_off():
				state = State.WINDUP
				_timer = SWING_WINDUP / maxf(1.0, fury * 0.85)
				Sfx.play_at("keys", global_position, -1.0)
				Sfx.play_at("keeper_breath", global_position, -4.0)
		State.WINDUP:
			_face(to_target, delta * 0.6)   # slow to turn with the ring over his head
			if _timer <= 0.0:
				state = State.LUNGE
				_timer = SWING_TIME
				_hit_this_lunge = false
				Sfx.play_at("keeper_swing", global_position, 0.0)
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
				Sfx.play_at("keeper_breath", global_position, -3.0)
				spoke.emit("The Keeper puts a hand on the floor and starts to stand.", 2.5)
			if _timer <= 0.0:
				state = State.RISING
				_timer = RISE_TIME
				_body.stop(RISE_TIME)   # off the knee and up, over the time he takes to stand
		State.RISING:
			var k := clampf(_timer / RISE_TIME, 0.0, 1.0)
			_body.position = Vector3(0, _kneel_lift * k, 0)
			if _timer <= 0.0:
				_body.rotation = Vector3.ZERO
				_body.position = Vector3.ZERO
				hp = max_hp()
				rose.emit()
				if hunt >= 0 and not never_kneels:
					_beaten(false)
					return
				state = State.STALKING
	move_and_slide()

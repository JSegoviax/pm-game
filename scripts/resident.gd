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
const Voices := preload("res://scripts/voices.gd")
const Tells := preload("res://scripts/tells.gd")
## Blocks a body on the floor lies on top of, where they stand above what the feet walk on: the
## basement steps, drawn on a smooth ramp (main.gd _build_stairs). Each has meta "lie_half", its
## half size. Anywhere else a body lies on the floor it fell on.
const SURFACE_GROUP := "lie_surface"
const LIE_LENGTH := 1.75    # feet to the top of the head, lying down
const LIE_REACH := 0.7      # and how far out to each side the arms lie
const LIE_MARGIN := 0.05

const MAX_HP := 6
const RISE_HP := 4          # they come back weaker, but they come back
const DOWN_TIME := 40.0     # seconds on the floor before getting back up
const RISE_WARNING := 8.0   # twitching starts this long before rising
const RISE_TIME := 1.6
const WAKE_WALK := 1.3      # sleepers stir if you walk this close
const WAKE_RUN := 2.6       # or run this close
const STIR_TIME := 1.5      # back away while he stirs and he settles again
const WAKE_RISE := 2.8      # a woken sleeper takes this long to get out of bed
## Who sleeps on what: the top of the mattress (or the gurney's sheet) above the floor, and half
## its width. Every bed and gurney a sleeper or subject lies on is long along z, pillow at -z.
const BED := {"sleeper": [0.6, 0.475], "subject": [0.86, 0.35], "june": [0.86, 0.35]}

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
## How each kind gets back up. Most push up onto hands and knees and bring a foot under; the
## ones from the infirmary fold up from the hips, head last; the devout come up through kneeling.
const FLOOR_STYLE := {"nurse": "pike", "sleeper": "pike", "subject": "pike", "june": "pike", "observer": "pike",
	"worshipper": "kneel", "choir": "kneel", "benefactor": "kneel"}
const STEER_LOOK := 0.7     # metres ahead it feels for anyone in the way (furniture: ways.gd)
const STEER_THINK := 0.12   # seconds between feeling ahead
const STEER_KEEP := 1.4     # seconds it keeps to the side it chose
const STEER_ANGLES := [0.6, 1.1, 1.57, 2.1]   # how far off the straight line it will turn, in radians

## Said when he notices you first.
@export var lines: PackedStringArray = [
	"\"Visiting hours ended when the clocks did. Everyone's downstairs for the meeting.\"",
	"He keeps smiling. He hasn't blinked once.",
]
## Said when you start the conversation.
@export var talk_lines: PackedStringArray = [
	"You: \"Excuse me. I'm with the Courier. I'm looking for whoever's in charge.\"",
	"He turns around slowly. \"Everyone is in charge. Everyone is downstairs.\"",
	"\"You should be downstairs too.\" He hasn't blinked once.",
]

var target: Node3D
var bounds: AABB  # the room it can't leave
var _steer_side := 0      # going round someone: 1 one way, -1 the other, 0 straight at you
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
const JOLT_TIME := 0.45
var _jolt := 0.0          # (jolt) how much longer the body on the floor kicks
var headless := false     # the shotgun took the head: it goes down and never gets up
var _pose := ""           # how the last hit threw it: "blunt", "blade", "shot" or "blast" (hit_pose)
var _pose_side := 1.0     # which way: +1 hit from its right, -1 from its left
var _stun_len := 1.0
var _knock := Vector3.ZERO
var _fall := 0.0            # counts down while the body is falling
var _fall_from := 0.0
var _down_y := 0.32         # (bodies that can't pose, see _floor) how high the model's middle lies once down
## How this one gets up off the floor (character_model.gd FLOOR_STYLES). Empty for a body that
## can't pose itself: that one tips over and back up in one piece, the old way.
var _floor_style := ""
var _slab := false          # asleep laid out flat on something (start_asleep, not in a bed)
var _ground_lift := 0.0     # on the steps: how far a body on the floor rides above where it fell
var _ground_pitch := 0.0    # and how far it tips, head up the stairs (floor_fit)
var _ground_roll := 0.0     # and to one side, lying across the steps
var _in_bed := false        # a sleeper or subject lying in bed (start_asleep)
var _bed_rise := false      # getting out of it: sits up, swings the legs off, stands (_bed_pose)
var _bed_down := false      # knocked down where they lay: they stay lying on the bed
var _bed: Transform3D       # the bed: its middle on the floor, the pillow toward -z
var _bed_side := 1.0        # which side of it they get out on, along the bed's x
var _body: Node3D
var _bob := 0.0
var _walk := 0.0
## Held by a scripted event (scripts/story_beats.gd): until GameState.night_time passes this, a
## calm resident does nothing of their own. With `hold_face` they keep their eyes on you.
var held_until := -1.0
var hold_face := false
var truce := false       # the alarm isn't for them yet (stringer.gd): only a blow turns them
var occupied := false    # has something of his own to do tonight: the passing events leave him to it
var eyes_off := false    # hasn't looked at you yet, or won't
var eyes_to := Vector3.INF   # an event has them looking at something
var strolling := false   # an event is walking them somewhere: the legs move
var stroll_speed := 1.1  # and how fast it is moving them, so the stride keeps pace
var carrying := false    # holding something out in front (a tray of cups)
var reaching := false    # arms up toward you, whatever the state (an event's turn)


func _init() -> void:
	# Straight into the corner of a table, a body stops dead by default. Theirs slides off it.
	wall_min_slide_angle = 0.0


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
	_body.jointed = BED.has(kind)   # they sit up and swing their legs off the bed: knees bend
	add_child(_body)
	if kind == "reporter":
		# One who came before you: the last reporter, wearing what they wore, and the smile
		_body.build_reporter(maxi(1, int(GameState.meta.reporter) - 1), true)
	elif kind == "observer" and GameState.mode == "overturned":
		# Turned over with the rest, and the bandana still on him until he gives it away
		_body.build_kind("observer_inverted" if GameState.worn("bandana") else "observer_bandana", resident_id)
	else:
		_body.build_kind(kind, resident_id, she)
	if _body.has_method("floor_pose"):
		_floor_style = str(FLOOR_STYLE.get(kind, "push"))
	_set_gait(false)


func _process(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var moving := (state == State.STALKING and speed > 0.1) or strolling
	_anim_tick()
	# Faster than a walk (the choir's charge, a Listener's rush), the shamble opens into a run
	var run := clampf((speed - RUN_FROM) / 1.2, 0.0, 1.0) if moving and not strolling else 0.0
	if moving:
		# The stride keeps pace with the floor (an event walking them somewhere moves them itself)
		_walk += delta * (stroll_speed if strolling else maxf(speed, 0.3)) * _body.stride_rate(run)
	if state == State.ASLEEP and _in_bed:
		# Asleep, and breathing, while you're in there to see it: a few times a second is enough
		_breath += delta * 1.5
		if _breath - _breath_shown > 0.15 and target != null and bounds.has_point(target.global_position + Vector3(0, 0.5, 0)):
			_breath_shown = _breath
			_bed_pose(0.0)
	if not in_bed_pose():
		_body.animate(_walk, moving, carrying or reaching, delta, run)


## Still breathing, and talking with their hands, while the game waits on a line (main.gd _live_on).
## Whoever is after you doesn't get this: the game is held, and so are they.
func live_on(delta: float) -> void:
	if state not in [State.IDLE, State.TALKING] or in_bed_pose() or not _body.has_method("play"):
		return
	if state == State.TALKING and not praying and target != null and is_instance_valid(target):
		_face((target.global_position - global_position) * Vector3(1, 0, 1), delta)   # round to whoever is talking to them
	_anim_tick()
	_body.animate(_walk, false, carrying or reaching, delta)


## Says `line` out loud: the mouth goes with the words, and the hands (main.gd _voice). With "",
## they stop.
func speak(line: String) -> void:
	if not _body.has_method("speak"):
		return
	if line == "" or is_down() or is_dead():
		_body.hush()
	else:
		_body.speak(line)
		if not _things.is_empty() and Voices.spoken(line):
			# Hands full: the free one makes the point
			var left := _things.has("rake")
			_body.play("offer", {"parts": "left" if left else "right", "mirror": left, "fade": 0.3, "out": 0.4, "speed": 1.25})


# ---------------------------------------------------------------- what the lines say they do (tells.gd)

var praying := false        # down on their knees with their back to you, till they get up
var home_yaw := 0.0         # the way they were facing before you came in
var _things := {}           # what they have in their hands: name -> node
var _holds := {}            # and how the arms hold it (character_model.gd carry)
var _pose_for := ""
var _pose_end := 0.0
var _glance_end := 0.0


## Puts something in their hands: "ledger" (and its pen), "rake" or "candle".
func give(what: String) -> void:
	if not _body.has_method("play") or _things.has(what):
		return
	match what:
		"ledger":
			_things["ledger"] = Tells.thing("ledger")
			_body.hand_l.add_child(_things.ledger)
			_things["pen"] = Tells.thing("pen")
			_body.hand_r.add_child(_things.pen)
			_holds = {"idle": "book_hold", "parts": "arms"}
		"rake":
			_things["rake"] = Tells.thing("rake")
			_body.hand_r.add_child(_things.rake)
			_holds = {"idle": "pole_hold", "parts": "right"}
		"paper":
			_things["paper"] = Tells.thing("paper")
			_body.hand_l.add_child(_things.paper)
			_holds = {"idle": "book_hold", "parts": "arms"}
			eyes_to = global_position + Vector3(-sin(rotation.y) * 0.45, 1.0, -cos(rotation.y) * 0.45)
		"candle":
			_things["candle"] = Tells.thing("candle")
			_body.hand_r.add_child(_things.candle)
	_body._still = false


## Whatever was in their hands is on the floor: they've turned, or gone down.
func _drop_things(gone := false) -> void:
	for k in _things:
		var n: Node3D = _things[k]
		if not is_instance_valid(n):
			continue
		if k in ["ledger", "rake"] and not gone and is_inside_tree() and get_parent() != null:
			var at := n.global_position
			n.get_parent().remove_child(n)
			get_parent().add_child(n)
			n.rotation = Vector3(0, rotation.y + 0.6, PI / 2 if k == "ledger" else 0.0)
			n.global_position = Vector3(at.x, global_position.y + 0.025, at.z)
			for v in n.find_children("*", "VisualInstance3D", true, false):
				(v as VisualInstance3D).layers = _body_layers()
		else:
			n.queue_free()
	_things = {}
	_holds = {}


## Father Ashgrove folds the Courier away, and looks up.
func put_paper_down() -> void:
	if not _things.has("paper"):
		return
	_body.play("page_turn", {"parts": "right", "fade": 0.2, "out": 0.4})
	glance(eyes_to, 1.6)
	await get_tree().create_timer(1.2).timeout
	if _things.has("paper"):
		_body.ease_next(0.6)
		_drop_things(true)


func _body_layers() -> int:
	for v in _body.find_children("*", "VisualInstance3D", true, false):
		return (v as VisualInstance3D).layers
	return 1


## Eyes on something for a moment, and back to you.
func glance(at: Vector3, seconds: float) -> void:
	eyes_to = at
	_glance_end = _body._clock + seconds


func pose_for(clip: String, seconds: float) -> void:
	if not _things.is_empty():
		return
	_pose_for = clip
	_pose_end = _body._clock + seconds
	_body.ease_next(0.4)


## On their knees, their back to the room.
func start_praying() -> void:
	if not _body.has_method("play"):
		return
	praying = true
	eyes_off = true
	_body.gait.idle = "pray"


func stand_up() -> void:
	if not praying:
		return
	praying = false
	eyes_off = false
	_body.ease_next(1.3)
	_set_gait(false)


## Raking the same patch, until you stop talking to them.
func rake_on() -> void:
	if _things.has("rake") and _body.gait.idle != "pole_work":
		_body.ease_next(0.5)
		_body.gait.idle = "pole_work"
		_holds = {}


# ---------------------------------------------------------------- how they move

const RUN_FROM := 1.9      # metres a second: above this the walk starts to become a run
const IDLE_FPS := 30.0      # how often someone standing in the room you're in shifts and breathes
## How the ones who are still themselves stand and walk: [idle, walk] pairs, one picked per
## resident (by their id, so the same person stands the same way every night).
const CALM := [["idle", "walk"], ["idle_subtle", "walk_formal"], ["idle_listen", "walk_relaxed"], ["idle_fold", "walk"], ["idle_subtle", "walk"]]
## And the turned: a hunched shamble, arms reaching, a drunk's stagger, bent
## double, a limp.
const SHAMBLES := [["zombie_idle_2", "zombie_walk"], ["zombie_idle_2", "zombie_walk_3"], ["zombie_idle_2", "drunk_walk"],
	["zombie_idle_2", "zombie_walk_2"], ["zombie_idle_2", "walk_injured"]]
## The clip of a blow taken, by what it was taken from (hit_pose).
const HIT_CLIPS := {"": "hit_chest", "blunt": "hit_head", "blade": "hit_chest", "shot": "hit_chest", "blast": "hit_head"}
## And how they stand while it wears off: swaying on their feet, or bent over a hole in them.
const REELS := {"": "dizzy", "blunt": "dizzy", "blade": "idle_hurt", "shot": "idle_hurt", "blast": "dizzy"}
var _anim_state := -1
var _shambling := false
var _gesturing := false


## Picks this resident's own way of standing and walking, calm or turned.
func _set_gait(turned: bool) -> void:
	if not _body.has_method("play"):
		return
	if turned:
		praying = false
		_drop_things()
	# The members don't blink, and nobody does once they've turned
	_body.face.blinks = not turned and kind != "member"
	_shambling = turned
	if turned and kind not in ["keeper"]:
		_body.look_reach = 1.0
	var pick := absi(hash("pm-gait:%s:%s" % [kind, resident_id]))
	var pair: Array = SHAMBLES[pick % SHAMBLES.size()] if turned else CALM[pick % CALM.size()]
	_body.gait = _body.GAIT.duplicate()
	_body.gait.idle = pair[0]
	_body.gait.walk = "walk_female" if she and not turned and pair[1] == "walk" else pair[1]
	_body.gait.stretch = 1.0 if turned else 1.2
	if turned:
		_body.gait.run = "zombie_run"
		_body.gait.mirror = (pick / 7) % 2 == 1   # a limp in the one leg or the other


## The blows each kind has, taken by turns: a clip, when it lands (0: the bake's own mark), the
## part of it to play, and whether it can come from the other side too. "free": the hand that holds
## something (the nurse's syringe, the choir's hymnal) is the one that strikes.
const BLOWS := {
	"": [{"clip": "zombie_scratch", "both": true}, {"clip": "hook", "both": true, "speed": 0.6}],
	"nurse": [{"clip": "knife_thrust", "free": true, "speed": 0.8}, {"clip": "zombie_scratch", "free": true}],
	"worshipper": [{"clip": "pound", "land": 0.78, "to": 1.15}, {"clip": "zombie_scratch", "both": true}],
	"choir": [{"clip": "pound", "land": 0.78, "to": 1.15, "free": true}, {"clip": "hook", "both": true, "speed": 0.6, "free": true}],
	"benefactor": [{"clip": "hook", "both": true, "speed": 0.6}, {"clip": "pound", "land": 0.78, "to": 1.15}],
	"observer": [{"clip": "zombie_scratch"}, {"clip": "knife_thrust", "speed": 0.7}],
}
var _blow_n := 0


## This blow: one of the kind's own, never the same one twice running.
func _next_blow() -> Dictionary:
	var set_: Array = BLOWS.get(kind, BLOWS[""])
	_blow_n += 1
	var n := absi(hash(resident_id)) + _blow_n
	var b: Dictionary = (set_[n % set_.size()] as Dictionary).duplicate()
	b.mirror = b.get("both", false) and (n / set_.size()) % 2 == 1
	return b


## How long after the wind-up ends the blow lands.
func _strike_after() -> float:
	return LUNGE_TIME * 0.5


func _play_blow(b: Dictionary, wind: float) -> void:
	var clip := str(b.clip)
	var land := float(b.get("land", _body.CLIPS.mark(clip, "hit")))
	_body.play(clip, {"land": [land, maxf(0.1, wind) + _strike_after()], "speed": float(b.get("speed", 1.0)) * fury,
		"to": float(b.get("to", _body.CLIPS.length(clip))), "mirror": b.get("mirror", false), "free": b.get("free", false),
		"fade": 0.14, "out": 0.4})


func kneels() -> bool:
	return get("kneeling") == true


## What they look at while you're in the room: your face.
func _eyes_on() -> Vector3:
	return target.global_position + Vector3(0, 1.5, 0)


## Whether this one has eyes on you just now.
func _watches() -> bool:
	return state not in [State.ASLEEP, State.STIRRING, State.DOWN, State.DEAD, State.STUNNED]


## The moment they turn: whatever is in there takes hold of the body, in jerks, and the way they
## stood goes out of them.
const TURN_JERKS := [0.0, 0.17, 0.42, 0.8]
var _turned_t := -1.0
var _jerk_n := 0

func _turning_tick() -> void:
	if _turned_t < 0.0:
		return
	_turned_t += get_process_delta_time()
	while _jerk_n < TURN_JERKS.size() and _turned_t >= float(TURN_JERKS[_jerk_n]):
		var side := 1.0 if (_jerk_n + absi(hash(resident_id))) % 2 == 0 else -1.0
		_body.flinch(to_global(Vector3(side, 0, 0.6 if _jerk_n % 2 == 0 else -0.8)), 1.5 - 0.25 * _jerk_n, side * 0.8)
		_jerk_n += 1
	if _jerk_n >= TURN_JERKS.size():
		_turned_t = -1.0


## Follows what the resident is doing and plays the clip that goes with it: the shamble once
## they've turned, the claw coming down as they lunge, the reel of a blow taken.
func _anim_tick() -> void:
	if not _body.has_method("play"):
		return
	if not _shambling and (is_hostile() or (state == State.RISING and hp <= 0)):
		_set_gait(true)
		if state == State.STALKING:
			_turned_t = 0.0
			_jerk_n = 0
	# In the room you're in, the ones standing about shift their weight and breathe, a few times
	# a second (character_model.gd idle_fps). Anywhere else they hold still and cost nothing.
	var here := target != null and is_instance_valid(target) and bounds.has_point(target.global_position + Vector3(0, 0.5, 0))
	_body.idle_fps = IDLE_FPS if here else 0.0
	# Their eyes are on you. The calm ones too, long before anyone says anything.
	if eyes_off and is_hostile():
		eyes_off = false
	_body.look_at_point = _eyes_on() if here and _watches() and not eyes_off else Vector3.INF
	if eyes_to != Vector3.INF and here:
		_body.look_at_point = eyes_to
	# Hands go with what they're saying, and come down when it's said
	var talks_now: bool = _body.speaking() and not kneels() and not praying and not carrying
	if talks_now != _gesturing:
		_gesturing = talks_now
		_body.ease_next(0.45)
	if _pose_for != "" and _body._clock > _pose_end:
		_pose_for = ""
		_body.ease_next(0.4)
	if _glance_end > 0.0 and _body._clock > _glance_end:
		_glance_end = 0.0
		eyes_to = Vector3.INF
	if _things.is_empty() or _shambling:
		_body.carry = {"idle": "idle_talk", "parts": "arms"} if _gesturing else {}
	else:
		_body.carry = _holds
	if _pose_for != "":
		_body.carry = {"idle": _pose_for, "parts": "arms"}
	_body.face.singing = kind == "choir" and here and state in [State.IDLE, State.TALKING]
	_turning_tick()
	if state == _anim_state:
		return
	var was := _anim_state
	_anim_state = state
	match state:
		State.WINDUP:
			# The whole blow is one clip: its wind-up while they gather, and the claw coming
			# down as the lunge reaches you
			_play_blow(_next_blow(), _timer)
		State.STUNNED:
			_reel()
		State.STALKING:
			if was == State.WINDUP:
				_body.stop()   # held off mid-crouch: it straightens
		_:
			pass
	if state != State.STUNNED and _body.stance in REELS.values():
		_body.stance = ""


# ---------------------------------------------------------------- public

## Pronouns for messages about this resident: {he}/{him}/{He}/{his} become she/her for women.
func words(text: String) -> String:
	if kind == "reporter":
		# We don't know who they were, only that they were one of us
		return text.replace("{He}", "The reporter").replace("{His}", "The reporter's").replace("{he}", "the reporter") \
			.replace("{him}", "the reporter").replace("{his}", "the reporter's")
	var f := she or kind in ["worshipper", "nurse", "june"]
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
	if truce:
		return false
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
	if kind == "observer" and GameState.mode == "overturned":
		return false   # he has something for you (overturned.gd observer_talk)
	return (kind != "founder" or takeable) and state not in [State.DOWN, State.RISING, State.DEAD]


## The founder can be struck only in the compound turned over, once he is the last body Subject
## Zero has (scripts/overturned.gd).
var takeable := false


## Dracula's Sword (the compound turned over): one blow and the body goes down, however much it had
## left. main.gd finishes it once it has fallen. Returns true if it went down.
func cut_down(from: Vector3) -> bool:
	if not is_target():
		return false
	provoked = true
	hp = 0
	_struck_from = from
	struck_by = "dracula_sword"
	_go_down()
	if state == State.DOWN and _fall > 0.0:
		var away := global_position - from
		away.y = 0.0
		_knock = away.normalized() * 2.6 if away.length() > 0.01 else Vector3.ZERO
	return is_down()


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
	_struck_from = from
	if hp <= 0:
		_go_down()
		if state == State.DOWN and _fall > 0.0:
			# The blow that drops them carries them a little way
			var away := global_position - from
			away.y = 0.0
			_knock = away.normalized() * (3.4 if struck_by == "shotgun" else 2.2) if away.length() > 0.01 else Vector3.ZERO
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
const POSES := {"pipe": "blunt", "clock_hand": "blunt", "fire_axe": "blade", "letter_opener": "blade", "dracula_sword": "blade",
	"revolver": "shot", "shotgun": "blast"}
const POSE_KNOCK := {"blunt": 0.7, "blade": 0.3, "shot": 0.85, "blast": 1.0}
## How hard the trunk gives (character_model.gd flinch), and how far it spins at the shoulders.
const POSE_GIVE := {"blunt": Vector2(1.5, 1.5), "blade": Vector2(-2.6, 0.3), "shot": Vector2(1.1, 2.0), "blast": Vector2(2.7, 0.4)}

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
	if not _body.has_method("play"):
		return
	_reel()
	# The trunk takes it: thrown the way the blow goes, or folded over the blade, the shoulders
	# spun by a round. The feet stay under them, and step to keep up (character_model.gd _feet).
	var give: Vector2 = POSE_GIVE[_pose]
	var at := from
	if _pose == "blunt":
		at = to_global(Vector3(_pose_side * 1.2, 0.0, local.z))
	if give.x < 0.0:
		at = global_position * 2.0 - from
	_body.still_give()
	_body.flinch(at, absf(give.x), give.y * _pose_side)


## Struck: the clip of it, and the sway or the crouch it leaves them in.
func _reel() -> void:
	if state == State.STUNNED:
		_body.stance = REELS.get(_pose, "dizzy")
		_body.stance_mirror = _pose_side < 0.0
	_body.play(str(HIT_CLIPS.get(_pose, "hit_chest")), {"parts": "upper", "speed": 0.8, "fade": 0.06, "out": 0.35, "mirror": _pose_side < 0.0})


## The shotgun took the head (main.gd _blow_head_off). It falls the way the blast throws it and
## never gets up.
func lose_head(from: Vector3) -> void:
	if not _body.lose_head():
		return
	headless = true
	finished_by = "headless"
	provoked = true
	hp = 0
	_struck_from = from
	struck_by = "head"
	_go_down()
	var away := global_position - from
	away.y = 0.0
	_knock = away.normalized() * 3.6 if away.length() > 0.01 else Vector3.ZERO


## Whether the shotgun can take this one's head: not the Keeper, the Founder or the Penitent
## (his head is under the clock's iron face), and not one already on the floor.
## Whether a shotgun put to this body where it lies bursts the head (main.gd _finish_body).
func can_burst_head() -> bool:
	return is_down() and not is_dead() and kind not in ["keeper", "founder", "penitent"] \
		and _body.has_method("lose_head") and _body.has_head()


## The body kicks once under a blast (the head burst): arms and a leg jerk, then nothing.
func jolt() -> void:
	if _floor_style != "" and not _bed_down:
		_jolt = JOLT_TIME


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
	if _bed_down:
		_fall = 0.0
		_bed_pose(0.0)
	elif _fall > 0.0 and _fall_way != "front":
		pass   # finished before it has landed: it lands first
	else:
		_fall = 0.0
		floor_fit()
		_floor(0.0)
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
	if not BED.has(kind):
		_slab = true
		_body.rotation.x = -PI / 2
		_body.position = Vector3(0, 0.85, 0)
		return
	# On their back, head on the pillow. Where they stand is the middle of the bed.
	_in_bed = true
	_bed = Transform3D(Basis(Vector3.UP, global_rotation.y), global_position)
	_bed_pose(0.0)


func _wake() -> void:
	state = State.RISING
	_timer = WAKE_RISE
	_rise_from = WAKE_RISE
	if _in_bed and is_inside_tree():
		_out_of_bed()


## Up from the bed: limbs back to the walk's control.
func _bed_pose_clear() -> void:
	if _body.has_method("take_over"):
		_body.take_over(0.35)   # out of the pose it stood up in, not out of a blank one
		return
	for n in [_body.leg_l, _body.leg_r, _body.shin_l, _body.shin_r, _body.arm_l, _body.arm_r]:
		if n != null:
			(n as Node3D).rotation = Vector3.ZERO


## Whether the model is posed by _bed_pose and not by the walk (animate).
func in_bed_pose() -> bool:
	return (_in_bed and state in [State.ASLEEP, State.STIRRING]) or (_bed_rise and state == State.RISING) \
		or (_bed_down and state in [State.DOWN, State.DEAD])


## Getting out of bed: they'll stand beside it, on the side toward you if there's room there,
## facing away from it. The body stays on the bed and gets up from there (_bed_pose).
func _out_of_bed() -> void:
	_bed_rise = true
	_bed_down = false
	var half: float = BED[kind][1]
	var toward := 1.0
	if target != null and is_instance_valid(target):
		toward = 1.0 if (_bed.affine_inverse() * target.global_position).x >= 0.0 else -1.0
	var space := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [get_rid()]
	_bed_side = toward
	for side in [toward, -toward]:
		var at: Vector3 = _bed * Vector3(side * (half + 0.45), 0.0, 0.0)
		q.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.95, 0))
		if space.intersect_shape(q, 1).is_empty():
			_bed_side = side
			break
	global_position = _bed * Vector3(_bed_side * (half + 0.45), 0.0, 0.0)
	global_rotation = Vector3(0, _bed.basis.get_euler().y - _bed_side * PI / 2, 0)
	_bed_pose(0.0)


## The body on a bed, `t` of the way from lying on its back (0) to standing beside it (1):
## sits up (legs out along the bed), swings round with the legs over the side and the knees
## bent, then leans forward and stands, hips and knees straightening. `roll` turns them over in
## their sleep. Jaime, v0.9.34: "When cult members get up from the beds they stand up without bending".
func _bed_pose(t: float, roll := 0.0) -> void:
	var top: float = BED[kind][0]
	var half: float = BED[kind][1]
	var s := _bed_side
	var hip_y: float = _body._hip_y
	# Keyframes in the bed's frame: where the hips are, how the body is turned (pitch, yaw), the
	# thighs (positive swings them forward) and the knees (negative bends them)
	var lie := [Vector3(0, top + 0.1, 0.1), Vector2(PI / 2, PI), 0.0, 0.0]
	var sit := [Vector3(0, top + 0.06, 0.1), Vector2(-0.15, PI), PI / 2, 0.0]
	var edge := [Vector3(s * (half - 0.1), top + 0.06, 0.05), Vector2(-0.1, -s * PI / 2), PI / 2, -PI / 2]
	var stand := [Vector3(s * (half + 0.45), hip_y, 0.0), Vector2(0.0, -s * PI / 2), 0.0, 0.0]
	var a: Array = lie
	var b: Array = sit
	var u := 0.0
	var lean := 0.0
	if t <= 0.0:
		u = 0.0
	elif t < 0.4:
		u = t / 0.4
	elif t < 0.65:
		a = sit
		b = edge
		u = (t - 0.4) / 0.25
	else:
		a = edge
		b = stand
		u = (t - 0.65) / 0.35
		lean = -0.5 * sin(PI * clampf(u * 1.2, 0.0, 1.0))   # forward over the knees to get up
	u = smoothstep(0.0, 1.0, u)
	var hip: Vector3 = (a[0] as Vector3).lerp(b[0], u)
	var turn_a: Vector2 = a[1]
	var turn_b: Vector2 = b[1]
	var turn := Basis.from_euler(Vector3(lerpf(turn_a.x, turn_b.x, u) + lean, lerp_angle(turn_a.y, turn_b.y, u), roll))
	var pose := Transform3D(turn, hip - turn * Vector3(0, hip_y, 0))
	_body.transform = global_transform.affine_inverse() * _bed * pose
	var thigh := lerpf(a[2], b[2], u)
	var knee := lerpf(a[3], b[3], u)
	for leg: Node3D in [_body.leg_l, _body.leg_r]:
		leg.rotation = Vector3(thigh, 0, 0)
	for shin in [_body.shin_l, _body.shin_r]:
		if shin != null:
			(shin as Node3D).rotation = Vector3(knee, 0, 0)
	if not _body.has_method("take_over"):
		for arm: Node3D in [_body.arm_l, _body.arm_r]:
			arm.rotation = Vector3.ZERO
		return
	# The rest of them: asleep with a hand on the chest and the head to one side; then propped on
	# both arms; then bowed on the edge of the bed, hands on the knees; then up
	var key := {lie: 0, sit: 1, edge: 2, stand: 3}
	var side := 1.0 if absi(hash(resident_id)) % 2 == 0 else -1.0
	for limb: String in BED_KEYS:
		var ways: Array = BED_KEYS[limb]
		var turned: Vector3 = (ways[key[a]] as Vector3).lerp(ways[key[b]], u)
		# The hand on the chest is the right for some and the left for others
		var name_ := limb
		if side < 0.0:
			turned = Vector3(turned.x, -turned.y, -turned.z)
			name_ = limb.replace("_l", "_#").replace("_r", "_l").replace("_#", "_r")
		(_body.get(name_) as Node3D).rotation = turned
	if t <= 0.0:
		_body.chest.rotation.x += 0.035 * sin(_breath)
		_body.head_node.rotation.x -= 0.02 * sin(_breath)


## Arms, head and chest through _bed_pose: asleep, sitting up, on the edge, standing.
const BED_KEYS := {
	"chest": [Vector3(0.03, 0, 0), Vector3(-0.30, 0, 0), Vector3(-0.28, 0, 0), Vector3(-0.05, 0, 0)],
	"head_node": [Vector3(-0.10, 0.55, 0), Vector3(-0.25, 0.1, 0), Vector3(-0.45, 0.0, 0), Vector3(-0.15, 0, 0)],
	"arm_l": [Vector3(0.06, 0, -0.16), Vector3(-0.32, 0, -0.22), Vector3(0.30, 0, -0.16), Vector3(0.10, 0, -0.08)],
	"fore_l": [Vector3(0.20, 0, 0), Vector3(0.15, 0, 0), Vector3(0.75, 0, 0), Vector3(0.25, 0, 0)],
	"arm_r": [Vector3(0.20, 0, 0.12), Vector3(-0.32, 0, 0.22), Vector3(0.35, 0, 0.16), Vector3(0.10, 0, 0.08)],
	"fore_r": [Vector3(1.45, 1.30, 0), Vector3(0.15, 0, 0), Vector3(0.70, 0, 0), Vector3(0.25, 0, 0)]}
var _breath := 0.0
var _breath_shown := 0.0


## The top of whatever is drawn under `p` and marked as something a body lies on (the steps of the
## Basement Stairs, main.gd _build_stairs), or -INF where nothing is. Feet walk on a smooth ramp
## there that the drawn steps stand up to 0.3 m proud of, so a body laid on the ramp sank into them.
func surface_at(p: Vector3) -> float:
	var best := -INF
	if not is_inside_tree():
		return best
	for n in get_tree().get_nodes_in_group(SURFACE_GROUP):
		var box := n as Node3D
		if box == null or not box.has_meta("lie_half"):
			continue
		var half: Vector3 = box.get_meta("lie_half")
		var local := box.global_transform.affine_inverse() * p
		if absf(local.x) > half.x or absf(local.z) > half.z:
			continue
		var top := box.global_position.y + half.y
		if top > p.y - 2.0 and top < p.y + 1.6 and top > best:
			best = top
	return best


## How a body lying here rests on what's drawn under it: `_ground_lift` (how far above where it
## fell its feet lie), `_ground_pitch` (head up or down the slope) and `_ground_roll` (one arm
## higher than the other, lying across the steps). All 0 on a flat floor. It looks under the whole
## body, arms included, close enough together that no step's edge is missed.
func floor_fit() -> void:
	_ground_lift = 0.0
	_ground_pitch = 0.0
	_ground_roll = 0.0
	if not is_inside_tree():
		return
	var at := global_position
	var head := -global_basis.z
	head.y = 0.0
	if head.length() < 0.01:
		return
	head = head.normalized()
	# From the feet to the top of the head, along the way the body faces (less than 0: behind it)
	var span := Vector2(0.0, LIE_LENGTH)
	if _floor_style != "" and _body.has_method("lie_span"):
		span = -(_body.lie_span() as Vector2)
	var near := minf(span.x, span.y)
	var far := maxf(span.x, span.y)
	if surface_at(at) == -INF and surface_at(at + head * near) == -INF and surface_at(at + head * far) == -INF and surface_at(at + head * (near + far) * 0.5) == -INF:
		return
	var side := Vector3(-head.z, 0.0, head.x)   # the model's own +x, flat on the ground
	const N := 13
	const LANES := 11
	var lanes: Array[float] = [0.0]
	if _floor_style != "":
		lanes = []
		for i in LANES:
			lanes.append(lerpf(-LIE_REACH, LIE_REACH, float(i) / float(LANES - 1)))
	var rows := []
	for lane in lanes:
		var h := []
		for i in N:
			var top := surface_at(at + side * lane + head * lerpf(near, far, float(i) / float(N - 1)))
			h.append(top if top > -INF else at.y)
		rows.append(h)
	var mid: Array = rows[rows.size() / 2]
	var h0: float = mid[0]
	var h1: float = mid[N - 1]
	_ground_pitch = atan2(h1 - h0, far - near)
	var tilt := 0.0
	if rows.size() > 1:
		# The slope from one hand to the other: the straight line that fits the lanes' heights best
		var sum_xy := 0.0
		var sum_xx := 0.0
		var mean := 0.0
		var avg := []
		for r in rows.size():
			var a := 0.0
			for i in N:
				a += float(rows[r][i])
			avg.append(a / float(N))
			mean += a / float(N) / float(rows.size())
		for r in rows.size():
			sum_xy += lanes[r] * (float(avg[r]) - mean)
			sum_xx += lanes[r] * lanes[r]
		tilt = sum_xy / sum_xx
		_ground_roll = atan(tilt)
	var lift := 0.0
	for r in rows.size():
		for i in N:
			var plane := lerpf(h0, h1, float(i) / float(N - 1)) + tilt * lanes[r]
			lift = maxf(lift, float(rows[r][i]) - plane)
	_ground_lift = h0 - (h1 - h0) * near / (far - near) - at.y + lift + LIE_MARGIN   # a step's edge can fall between two looks


## How a body goes down: the clip, the part of it (seconds), and how long that takes. "front" is the
## hand-keyed one, knees, hands, face (character_model.gd floor_pose "fall").
const FALLS := {
	"front": ["", Vector2.ZERO, FALL_TIME],
	"back": ["fall_back", Vector2(0.80, 2.10), 0.85],      # the legs go and it sits down hard, then flat
	"spin": ["fall_spin", Vector2(0.14, 1.60), 0.85],      # turned right round, and down on its face
	"kneel": ["fall_kneel", Vector2(1.60, 3.95), 0.95],    # onto the knees, holds there, and over
	"blown": ["fall_blown", Vector2(0.03, 0.50), 0.95],    # off its feet, and slack once it lands
	"beast": ["beast_death", Vector2(0.10, 1.30), 0.75],   # the Tireless: over itself and onto its back
}
## What each weapon does to someone it finishes, from in front: one of these, by turns.
const FALL_BY := {"revolver": ["back", "spin"], "shotgun": ["blown"], "pipe": ["spin", "back"], "clock_hand": ["spin"],
	"fire_axe": ["kneel", "back"], "letter_opener": ["kneel"], "dracula_sword": ["kneel"], "head": ["kneel"], "": ["back", "kneel", "spin"]}
const FALL_ROOM := 1.75     # how much floor a body falling full length needs
var struck_by := ""         # the weapon that last struck this one (main.gd _strike)
var _struck_from := Vector3.INF
var _fall_way := "front"
var _fall_len := FALL_TIME
var _falls := 0


## Down on the floor. They fall over a moment rather than snapping flat (see the DOWN state);
## `lie_down` puts a body straight on the floor, for one that was already there.
func _go_down() -> void:
	var in_bed := _in_bed and state in [State.ASLEEP, State.STIRRING]
	state = State.DOWN
	_timer = down_time
	_warned = false
	_knock = Vector3.ZERO
	if in_bed:
		# Struck where they lay: they stay lying there
		_bed_down = true
		_fall = 0.0
		_bed_pose(0.0)
		collision_layer = 0
		went_down.emit()
		return
	_fall_from = _body.rotation.x
	_body.rotation.y = 0.0
	_body.rotation.z = 0.0
	_begin_fall(_pick_fall())
	collision_layer = 0
	went_down.emit()


## Which way this one goes down: by what struck it and from where, and whether there's floor for it.
func _pick_fall() -> String:
	if _floor_style == "" or _struck_from == Vector3.INF or not is_inside_tree() or not _body.has_method("start_fall"):
		return "front"
	_falls += 1
	var local := to_local(_struck_from)
	var ways: Array = FALL_BY.get(struck_by, FALL_BY[""])
	var way: String = ways[(absi(hash(resident_id)) + _falls) % ways.size()]
	if local.z > 0.15:
		way = "kneel" if struck_by != "shotgun" else "front"   # from behind: over onto the face
	var back := global_basis.z
	if way in ["back", "spin", "blown"] and _wall_within(back, FALL_ROOM):
		way = "kneel"
	if way == "kneel" and _wall_within(-back, FALL_ROOM) and not _wall_within(back, FALL_ROOM):
		way = "back"
	return way


func _wall_within(dir: Vector3, reach: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.45, 0), global_position + Vector3(0, 0.45, 0) + dir.normalized() * reach, 1)
	q.exclude = [get_rid()] + ([(target as CollisionObject3D).get_rid()] if target is CollisionObject3D else [])
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _begin_fall(way: String) -> void:
	_fall_way = way
	_fall_len = float(FALLS[way][2])
	_fall = _fall_len
	if way != "front":
		_body.start_fall(FALLS[way][0], FALLS[way][1], way in ["spin", "beast"] and _pose_side < 0.0)


## How far the body lies from where it would for the root it hangs from to be the place it gets up.
func _lie_off() -> Vector3:
	var hip: Vector3 = _body._lie.hip
	if _floor_style == "beast":
		return Vector3(hip.x, 0, hip.z - _body.hips_of(_body.gait.idle).z)
	return Vector3(hip.x, 0, hip.z - (-float(_body._hip_y) if _body._lie.front else 0.19))


## Landed: the body stays where it is, and the place it gets up from moves under it, so that it
## rises where it lies. One that was spun round lies the other way from the way it faced.
func _settle() -> void:
	if _fall_way == "front" or not _body.has_method("lie_span"):
		return
	var span: Vector2 = _body.lie_span()
	var front: bool = _body._lie.front and _floor_style != "beast"
	var on_steps := surface_at(global_position) > -INF
	if front and span.y > span.x:
		rotation.y += PI
		_body.shift_lie(Vector3.ZERO, true)
	var by := _lie_off()
	if on_steps or by.length() < 0.02:
		floor_fit()
		_floor(0.0)
		return
	var to := global_transform * by
	var room := bounds.size == Vector3.ZERO or bounds.grow(-0.25).has_point(Vector3(to.x, bounds.get_center().y, to.z))
	if room and not _wall_within(global_basis * by, by.length() + 0.3):
		global_position = to
		_body.shift_lie(-by)
	_floor(0.0)


func lie_down() -> void:
	_fall = 0.0
	_knock = Vector3.ZERO
	_fall_way = "front"
	if _floor_style != "" and _floor_style != "beast" and _body.has_method("lie_as"):
		# On its face or on its back, whichever this one ended up: the same every night
		var how: Array = LIES[absi(hash("lie:" + resident_id)) % LIES.size()]
		if not how.is_empty():
			_body.lie_as(how[0], how[1], how[2])
			_body.shift_lie(-_lie_off())
	floor_fit()
	_floor(0.0)


## The ways a body that was there before you came in lies: how a fall leaves them (clip, its last
## moment, left for right), or face down with the arms up by the head ([]).
const LIES := [[], ["fall_back", 2.10, false], ["fall_kneel", 3.95, false], ["fall_back", 2.10, true], ["fall_kneel", 3.95, true]]


## Poses the body somewhere between lying face down on the floor (`t` 0) and on its feet (1),
## resting on whatever is drawn under it (floor_fit). The model does the posing, stage by stage
## (character_model.gd floor_pose): `style` picks which way, this kind's own way up if left empty.
## `twitch` shakes a hand and the head. A body that can't pose tips over in one piece.
func _floor(t: float, style := "", twitch := 0.0) -> void:
	if _floor_style == "":
		var k := 1.0 - t
		_body.rotation = Vector3((-PI / 2 + _ground_pitch) * k, 0, twitch)
		_body.position = Vector3(0, (_down_y + _ground_lift) * k, 0)
		return
	_body.floor_pose(t, style if style != "" else _floor_style, twitch)
	var down: float = _body.floor_amount()
	_body.rotation = Vector3(_ground_pitch * down, 0, _ground_roll * down)
	_body.position = Vector3(0, _ground_lift * down, 0)


## 0 on its feet .. 1 flat on the floor.
func lying() -> float:
	if _floor_style == "":
		return clampf(-_body.rotation.x / (PI / 2), 0.0, 1.0)
	return _body.floor_amount() if _body._posed else 0.0


func engage(by_player: bool) -> void:
	if state != State.IDLE:
		return
	state = State.TALKING
	if _body.has_method("play") and _body.gait.idle == "pole_work":   # leaves off raking to talk
		_body.ease_next(0.5)
		_set_gait(false)
		_holds = {"idle": "pole_hold", "parts": "right"}
	if not praying or by_player:
		eyes_off = false   # they know you're there now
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
	if _body.has_method("flinch"):
		_pose_side = 1.0 if to_local(from).x >= 0.0 else -1.0
		_body.flinch(from, 1.6)
		if _anim_state == State.STUNNED:
			_reel()   # struck again while still reeling


# ---------------------------------------------------------------- behavior

func _physics_process(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity.x = 0.0
	velocity.z = 0.0
	if state in [State.DOWN, State.DEAD] and _fall > 0.0:
		# Falling: slow at first, then all at once, sliding a little from the blow
		_fall = maxf(0.0, _fall - delta)
		var k := 1.0 - _fall / _fall_len
		floor_fit()
		if _fall_way != "front":
			_body.fall_at(k)
			var down: float = _body.floor_amount() * smoothstep(0.2, 1.0, k)
			_body.rotation = Vector3(_ground_pitch * down, 0, _ground_roll * down)
			_body.position = Vector3(0, _ground_lift * down, 0)
			if _fall <= 0.0:
				_settle()
		else:
			k *= k
			_floor(1.0 - k, "fall")
			if _floor_style == "":
				_body.rotation.x = lerpf(_fall_from, -PI / 2 + _ground_pitch, k)
			else:
				_body.rotation.x += _fall_from * (1.0 - k)   # out of whatever the blow bent it into
		_knock = _knock.move_toward(Vector3.ZERO, delta * 7.0)
		velocity.x = _knock.x
		velocity.z = _knock.z
	if _jolt > 0.0:
		_jolt = maxf(0.0, _jolt - delta)
		var k := _jolt / JOLT_TIME
		_floor(0.0, "", sin(_jolt * 42.0) * k * k * 1.5)
	if headless and state == State.DOWN and _fall <= 0.0:
		state = State.DEAD   # the shotgun took the head: on the floor for good
	if target == null:
		if state not in [State.ASLEEP, State.STIRRING] and not (_bed_down and state in [State.DOWN, State.DEAD]):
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
			if _in_bed:
				_bed_pose(0.0, sin(_timer * 18.0) * 0.08)   # turning over
			else:
				_body.rotation.z = sin(_timer * 18.0) * 0.08
			var running: bool = target.get("running") == true
			var too_close := target_here and dist < (WAKE_RUN if running else WAKE_WALK) * fury + 0.4
			if not too_close:
				state = State.ASLEEP  # you backed off; he settles
				if _in_bed:
					_bed_pose(0.0)
				else:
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
			if _timer <= RISE_WARNING and _fall <= 0.0:
				if _bed_down:
					_bed_pose(0.0, sin(_timer * 30.0) * 0.05)
				else:
					# Twitching: in fits, and harder as the time runs out
					var fit := pow(maxf(0.0, sin(_timer * 2.3)), 3.0) * lerpf(1.0, 0.45, clampf(_timer / RISE_WARNING, 0.0, 1.0))
					if _body.has_method("stir"):
						_body.stir(1.0 - clampf(_timer / 2.4, 0.0, 1.0))   # on its back, an arm goes up for something to hold
					_floor(0.0, "", sin(_timer * 30.0) * (0.05 if _floor_style == "" else 0.16 * fit))
			if _timer <= 0.0 and _bed_down:
				_wake()   # gets out of the bed they were struck down in
			elif _timer <= 0.0:
				state = State.RISING
				_timer = RISE_TIME
				_rise_from = RISE_TIME
		State.RISING:
			var k := clampf(_timer / _rise_from, 0.0, 1.0)
			if _bed_rise:
				_bed_pose(1.0 - k)
			elif _slab:
				_body.rotation = Vector3(-PI / 2 * k, 0, 0)
				_body.position = Vector3(0, 0.85 * k, 0)
			else:
				_floor(1.0 - k)
			if _timer <= 0.0:
				_slab = false
				if _body.has_method("stand_clear"):
					_body.stand_clear()
				if _bed_rise:
					_bed_rise = false
					_in_bed = false
					_bed_pose_clear()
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
			if (_talked or lines.is_empty()) and target_here and dist < TALK_RANGE * 1.5 and not praying:
				_face(to_target, delta * 0.3)
			# Once the compound is awake, nobody stops to talk first.
			if target_here and dist < NOTICE_RANGE and not _talked and not lines.is_empty() and fury <= 1.0:
				engage(false)
			elif target_here and dist < TALK_RANGE * 2.0 * fury and wants_you():
				spoke.emit(_turn_words(), 2.5)
				_turn()
		State.TALKING:
			if not praying:
				_face(to_target, delta * 0.6)
		State.STALKING:
			if target_here:
				var way := _way_round(to_target.normalized(), dist, delta)
				_face(to_target if _open and _steer_side == 0 else way, delta)
				var step := way * STALK_SPEED * fury
				if held_off() and dist < LUNGE_TRIGGER + 0.6:
					step = Vector3.ZERO   # a grace moment: it waits, just out of reach
				velocity.x = step.x
				velocity.z = step.z
				_bob += delta * 5.0
				if dist < LUNGE_TRIGGER and _can_strike(dist) and not held_off():
					state = State.WINDUP
					_timer = WINDUP_TIME / fury
		State.WINDUP when held_off():
			# A line came up or you came through a door mid-crouch: it straightens and waits
			_body.position.y = 0.0
			state = State.STALKING
		State.WINDUP:
			_face(to_target, delta * 2.0)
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
			if _timer <= 0.0:
				_body.rotation = Vector3.ZERO
				_body.position.y = 0.0
				_pose = ""
				state = State.STALKING

	if state not in [State.DOWN, State.DEAD, State.ASLEEP, State.STIRRING, State.RISING] and not (state == State.STUNNED and _pose != ""):
		_body.rotation.z = 0.0
	# Lying on a bed or gurney: stay put. Its collision box would push the sleeper off it.
	if state not in [State.ASLEEP, State.STIRRING] and not (_bed_down and state in [State.DOWN, State.DEAD]):
		move_and_slide()


## Which way to walk to get to something `dist` metres off in direction `dir`: straight at it while
## nothing solid is between, and by the ways round the room's furniture when something is (ways.gd).
## Only inside its own room. Anyone else in the way is stepped round (_step_round).
func _way_round(dir: Vector3, dist: float, delta: float) -> Vector3:
	var to := global_position + dir * dist
	_think_t -= delta
	_path_age += delta
	_watch_feet(delta)
	if _think_t <= 0.0:
		_think_t = THINK
		_open = _wary <= 0.0 and not _solid_between(to)
		if _open:
			_path = PackedVector3Array()
			_at_end = false
		elif _path.is_empty() or _path_age > PATH_AGE or _path_to.distance_to(to) > PATH_STRAY:
			_path = WAYS.find(get_world_3d(), bounds, _width(), global_position, to)
			_path_i = 0
			_path_to = to
			_path_age = 0.0
			_at_end = false
	var way := dir
	while _path_i < _path.size():
		var leg := (_path[_path_i] - global_position) * Vector3(1, 0, 1)
		# At the corner, or past it: on to the next
		if leg.length() > CORNER and (_path_i == 0 or leg.dot((_path[_path_i] - _path[_path_i - 1]) * Vector3(1, 0, 1)) > 0.0):
			way = leg.normalized()
			break
		_path_i += 1
	_at_end = not _path.is_empty() and _path_i >= _path.size()
	return _step_round(way, dist, delta)


const WAYS := preload("res://scripts/ways.gd")
const THINK := 0.12         # seconds between looking whether the way is open
const PATH_AGE := 1.0       # and between asking for the ways round again
const PATH_STRAY := 0.35    # or when what it's after has moved this far
const CORNER := 0.04        # this near a corner it has turned it
const STALL_TIME := 0.8    # walking this long and getting nowhere...
const STALL_STEP := 0.12    # ...which is less than this far
const SHAKE_TIME := 0.45    # it backs out another way, for this long
const WARY_TIME := 3.0      # and for this long it goes by the ways round, however open it looks
var _wary := 0.0
var _think_t := 0.0
var _open := true           # nothing solid between it and what it's after
var _path := PackedVector3Array()
var _path_i := 0
var _path_to := Vector3.INF
var _path_age := 0.0
var _feeler: PhysicsShapeQueryParameters3D
var _at_end := false        # as near as the furniture lets it get
var _feet_at := Vector3.INF
var _feet_t := 0.0
var _shake := 0.0
var _shakes := 0
var _tried_at := Vector3.INF     # where its last blow was started...
var _tried_to := Vector3.INF     # ...and at whom, standing where


## How wide it is: what it can get through.
func _width() -> float:
	return 0.3


## Forgets where it was going (put down somewhere else, or started again).
func lost_the_way() -> void:
	_path = PackedVector3Array()
	_think_t = 0.0
	_open = true
	_at_end = false
	_feet_at = Vector3.INF
	_feet_t = 0.0
	_shake = 0.0
	_wary = 0.0
	_tried_at = Vector3.INF
	_steer_side = 0
	_steer_t = 0.0
	_steer_think = 0.0


## Whether a blow started here could land: nothing solid between, or right up against it, or as near
## as it can get. With a bed between, it goes on walking round and doesn't lunge at the bed.
func _can_strike(dist: float) -> bool:
	if _missed_from_here(0.45):
		_go_round()
	if _at_end or dist < HIT_RANGE - 0.1:
		return _try()
	if _wary > 0.0:
		return false
	if dist < HIT_RANGE + 0.1:
		return _try()
	_open = not _solid_between(target.global_position)   # as it is now, not as it was a step ago
	return _open and _try()


## Notes where this blow is started, and at whom.
func _try() -> bool:
	_tried_at = global_position
	_tried_to = target.global_position
	return true


## The last blow was started within `near` of here, at someone who hasn't moved since, and fell short:
## something it couldn't feel (a low mound, the edge of a bin) is in the way, and will be again.
func _missed_from_here(near: float) -> bool:
	return not _hit_this_lunge and _tried_at.distance_to(global_position) < near and _tried_to.distance_to(target.global_position) < 0.2


## Stops trusting its eyes for a while and goes by the ways round the furniture.
func _go_round() -> void:
	_tried_at = Vector3.INF
	_wary = WARY_TIME
	_open = false
	_at_end = false
	_think_t = 0.0


## Something solid (furniture, a wall) between it and `to`, for a body this wide.
func _solid_between(to: Vector3) -> bool:
	var by := (to - global_position) * Vector3(1, 0, 1)
	var reach := by.length() - 0.55
	if reach <= 0.05:
		return false
	# Twice: as wide as it is, and then a little narrower, because a cast overlooks what it starts out
	# touching, and it may well be standing with a shoulder against the thing
	if _feeler == null:
		var cap := CapsuleShape3D.new()
		cap.height = 1.4
		_feeler = PhysicsShapeQueryParameters3D.new()
		_feeler.shape = cap
		_feeler.collision_mask = 1
	_feeler.transform = Transform3D(Basis(), global_position + Vector3(0, WAYS.STEP_UP + 0.12 + 0.7, 0))   # over what it can walk over
	_feeler.motion = by.normalized() * reach
	var skip: Array[RID] = [get_rid()]
	if target is CollisionObject3D:
		skip.append((target as CollisionObject3D).get_rid())
	for r in get_tree().get_nodes_in_group("residents"):
		if r != self and r is CollisionObject3D:
			skip.append((r as CollisionObject3D).get_rid())
	_feeler.exclude = skip
	for wide: float in [_width() + 0.01, _width() - 0.03]:
		(_feeler.shape as CapsuleShape3D).radius = wide
		if get_world_3d().direct_space_state.cast_motion(_feeler)[1] < 1.0:
			return true
	return false


## Meant to be walking and isn't getting anywhere: the map may be out of date, or a corner has hold
## of a shoulder. It looks at the room again and shakes itself loose, one way and then another.
func _watch_feet(delta: float) -> void:
	WAYS.free_feet(self)
	_shake -= delta
	_wary -= delta
	if _feet_at == Vector3.INF or global_position.distance_to(_feet_at) > STALL_STEP:
		_feet_at = global_position
		_feet_t = 0.0
		return
	_feet_t += delta
	if _feet_t >= STALL_TIME:
		_feet_t = 0.0
		_feet_at = global_position
		WAYS.doubt(bounds, _width())
		_path = PackedVector3Array()
		_think_t = 0.0
		_shake = SHAKE_TIME
		_wary = WARY_TIME
		_shakes += 1


## Feels a little ahead for anyone standing in the way and steps round them by the first clear side,
## and keeps to that side until they're past.
func _step_round(dir: Vector3, dist: float, delta: float) -> Vector3:
	if _shake > 0.0:
		for k in 4:
			var out := dir.rotated(Vector3.UP, [1.3, -1.3, 2.3, -2.3][(k + _shakes) % 4])
			if not _blocked(out, 0.3):
				return out
	_steer_t -= delta
	_steer_think -= delta
	if dist < LUNGE_TRIGGER + 0.2 and _open:
		_steer_side = 0
		return dir
	if _steer_think > 0.0:
		return dir.rotated(Vector3.UP, _steer_angle) if _steer_side != 0 else dir
	_steer_think = STEER_THINK
	if not _someone_ahead(dir, minf(STEER_LOOK, dist - 0.4)):
		if _steer_t <= 0.0:
			_steer_side = 0
			_steer_angle = 0.0
		if _steer_side == 0:
			return dir
		# Just past them: ease back toward the way it was going, but not yet straight along it
		_steer_angle = move_toward(_steer_angle, 0.0, 0.35)
		if not _blocked(dir.rotated(Vector3.UP, _steer_angle), STEER_LOOK):
			return dir.rotated(Vector3.UP, _steer_angle)
		_steer_side = 0
		return dir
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
	return dir   # boxed in: push on


## Someone (not its target) within a step in this direction.
func _someone_ahead(dir: Vector3, reach: float) -> bool:
	if reach <= 0.05:
		return false
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, dir * reach, hit):
		return false
	for i in hit.get_collision_count():
		if hit.get_collider(i) is CharacterBody3D and hit.get_collider(i) != target:
			return true
	return false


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
	if absf(angle_difference(rotation.y, want)) < 0.01:
		return   # there: turning that never quite ends has the room's shadows drawn again every frame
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
		var who: Variant = self
		if line.begins_with(Voices.YOU):   # the reporter's own words
			line = line.trim_prefix(Voices.YOU)
			who = "reporter"
		if say_line.is_valid():
			await say_line.call(line, who)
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

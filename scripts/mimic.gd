extends "res://scripts/resident.gd"
## A Mimic (endgame): one of the Kept lying among the bodies, playing dead. Walk past and it gets
## up behind you; stand over it too long and it gets up in your face. The tell: close to a body
## that's only pretending, you hear a breath, and then it stops. Real bodies don't hold their breath.
## Stomp a body you don't trust, or burn it. Some of them really are only bodies (`real` false),
## and oil spent on those is oil gone.

const BREATH_RANGE := 3.0
const PASS_IN := 2.2        # came this close...
const PASS_OUT := 2.6       # ...then walked on: it gets up behind you
const LINGER_RANGE := 1.2
const LINGER_TIME := 1.5
const REVEAL_RISE := 0.8
const STOMP := 2

## A Mimic, or only a body laid out with them.
var real := true
## What it looks like: one of the compound's kinds.
var look := "member"
var feigning := true
var _near := false
var _linger := 0.0
var _breathed := false


func _ready() -> void:
	var k := kind
	kind = look
	super._ready()
	kind = k
	if not real:
		threshold = 99
	_lie()


func _lie() -> void:
	feigning = true
	state = State.IDLE
	lie_down()   # lying exactly the way the dead ones do
	collision_layer = 0


func words(text: String) -> String:
	var f := she or look in ["worshipper", "nurse"]
	return text.replace("{He}", "She" if f else "He").replace("{His}", "Her" if f else "His").replace("{he}", "she" if f else "he") \
		.replace("{him}", "her" if f else "him").replace("{his}", "her" if f else "his")


func can_talk() -> bool:
	return false


func is_target() -> bool:
	return not feigning and super.is_target()


## The level asks this first: while it lies there, a Mimic has its own prompt.
func custom_active() -> bool:
	return feigning and state != State.DEAD


func custom_prompt(dist: float) -> String:
	if dist > 1.7:
		return ""
	return {"burned": "Burn the body", "axe": "Finish with the axe", "shotgun": "Shoot the body", "shot": "Shoot the body"}.get(GameState.finish_how(), "Stomp the body")


func custom_action(level: Node) -> void:
	level.player.face_point(global_position)
	var how: String = level.finish_how()
	if how == "shot":
		level.shot_effects(self)
		shot_on_floor(level)
		return
	if how == "shotgun":
		level.shotgun_point_blank(self)
		shot_on_floor(level, "shotgun")
		return
	if how == "burned":
		level.player.finish_motion("pour", global_position)
		GameState.remove_item("lamp_oil")
		_end("burned")
		level.hud.show_message(words("It screams while it burns. It was never dead.") if real \
			else "It burns. It was only ever a body. That oil is gone.", 4.0)
	elif how == "axe":
		level.player.finish_motion("blow", global_position + Vector3(0, 0.15, 0))
		level._wear("fire_axe")
		_end("axe")
		level.hud.show_message("One blow. It tries to get up, and then it doesn't." if real else "One blow. It was only a body.", 3.0)
	else:
		Sfx.play_at("impact", global_position, -2.0, 0.8)
		if not real:
			level.hud.show_message("You stamp down. Nothing. It's just a body.", 2.5)
			return
		hp -= STOMP
		level.hud.show_message(words("You stamp down, and the body grabs your ankle."), 2.5)
		_reveal()
		return
	GameState.flags["dead_" + resident_id] = finished_by
	GameState.log_event("finished", {"who": resident_id, "how": finished_by})
	if real and level.awake():
		level._check_room_cleared(self)


## A round fired into it where it lies (standing over it, or aimed from close by).
## `how`: "shot" (a revolver round) or "shotgun" (a shell).
func shot_on_floor(level: Node, how := "shot") -> void:
	if not feigning and not is_down():
		return
	_end(how)
	level.hud.show_message(words("You fire into it. It was never dead, and now it is.") if real \
		else "You fire into it. It was only ever a body. That %s is gone." % ("shell" if how == "shotgun" else "round"), 3.5)
	GameState.flags["dead_" + resident_id] = finished_by
	GameState.log_event("finished", {"who": resident_id, "how": finished_by})
	if real and level.awake():
		level._check_room_cleared(self)


func _end(how: String) -> void:
	feigning = false
	state = State.DOWN
	finish(how)


## Puts it straight back on the floor as a finished body (resuming a paused night).
func start_dead(how: String) -> void:
	feigning = false
	super.start_dead(how)


## Once it has shown itself it's one of the Kept like any other.
func start_hostile() -> void:
	feigning = false
	_body.stand_clear()
	_body.rotation = Vector3.ZERO
	_body.position = Vector3.ZERO
	collision_layer = 1
	super.start_hostile()


func _reveal() -> void:
	if not feigning:
		return
	feigning = false
	provoked = true
	state = State.RISING
	_timer = REVEAL_RISE
	_rise_from = REVEAL_RISE
	Sfx.play_at("rise", global_position, -2.0)
	spoke.emit(words("The body gets up."), 2.0)


func _physics_process(delta: float) -> void:
	if not feigning or target == null:
		super._physics_process(delta)
		return
	velocity = Vector3.ZERO
	if not real:
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var here := bounds.has_point(target.global_position + Vector3(0, 0.5, 0))
	if not here:
		_near = false
		_linger = 0.0
		return
	if dist < BREATH_RANGE and not _breathed:
		_breathed = true
		spoke.emit("Close by, someone takes a breath. Then holds it.", 2.5)
	if dist < PASS_IN:
		_near = true
	elif _near and dist > PASS_OUT:
		_reveal()
		return
	if dist < LINGER_RANGE:
		_linger += delta
		if _linger >= LINGER_TIME:
			_reveal()
	else:
		_linger = 0.0

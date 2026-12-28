extends "res://scripts/resident.gd"
## June Hadley, Subject 13, in the Trial Ward (story spec, L05; Jaime's counter, 12 Dec: 0 to 3,
## starting at 2). She wrote the diary in the East Hallway and posted Tom Garrow's letter, and she
## is the one person down here who can still be held on to.
##
## She lies awake with the straps done up, and a reporter can call her two ways:
##   by number   "Thirteen. Yes, Father." and she is one of the Kept from then on: she gets up.
##   by name     only once the office has a page of her diary. She's herself for a minute, and
##               gives a statement: evidence, and a night she isn't lost (GameState.june_named).
## A night a reporter reaches the lab and doesn't say her name costs her one (GameState.end_night).
## At 0 she sings with the choir, for good, and the bed is empty (main.gd CAST choir_june).
##
## She can't be hurt, woken or carried off while she's in the bed. Lines: june.* in lines.json.

const TITLE := "Subject 13"
## Any one of these at the office, and the reporter knows her name.
const DIARY := ["june_1", "june_2", "june_3", "june_4"]

var _talking := false


func called() -> String:
	return str(GameState.flags.get("june_called", ""))


func kept() -> bool:
	return called() == "number"


## The office has read a page of her diary, so the reporter has been told who she is.
static func name_known() -> bool:
	var sent: Array = GameState.meta.get("files", [])
	return DIARY.any(func(id) -> bool: return sent.has(id))


## The reporter has read a page tonight that the office hasn't seen.
static func name_unsent() -> bool:
	var read: Array = GameState.flags.get("files", [])
	return not name_known() and DIARY.any(func(id) -> bool: return read.has(id))


func can_talk() -> bool:
	return false


func wants_you() -> bool:
	return kept()


func is_target() -> bool:
	return kept() and super.is_target()


func hear(from: Vector3) -> void:
	if kept():
		super.hear(from)


## In the bed, and still nobody's: the level asks her what the button does.
func custom_active() -> bool:
	return not kept() and state in [State.ASLEEP, State.STIRRING]


func custom_prompt(dist: float) -> String:
	if dist > 1.9 or _talking:
		return ""
	return "Speak to her" if called() == "" else "Listen"


func custom_action(level: Node) -> void:
	if _talking:
		return
	_talking = true
	level.player.face_point(global_position)
	if called() == "name":
		await level._say(level.story.line("june.quiet"), false, self)
		_talking = false
		return
	level._busy = true
	level.get_tree().paused = true
	var known := name_known()
	var options := ["\"Subject 13?\""]
	if known:
		options.append("\"June Hadley?\"")
	options.append("Leave her be")
	var body: String = level.story.line("june.bed")
	if name_unsent():
		body += "\n\n" + level.story.line("june.bed_unsent")
	var i: int = await level.hud.choose(TITLE, options, true, body)
	if i == 0:
		await _by_number(level)
	elif i == 1 and known:
		await _by_name(level)
	level.get_tree().paused = false
	level._busy = false
	level._ui_cd = 0.3
	GameState.hold_attacks(level.text_grace())
	_talking = false
	if kept():
		_gets_up(level)


## Where the talk is seen from: over the bed, on the reporter's side of it (talk_camera.gd).
func face_shot(to: Node3D) -> Vector3:
	if not _in_bed or not state in [State.ASLEEP, State.STIRRING]:
		return Vector3.INF
	var head: Vector3 = _body.head_point()
	var side := (to.global_position - head) * Vector3(1, 0, 1)
	side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
	return head + side * 0.30 + _bed.basis.z.normalized() * 0.42 + Vector3(0, 0.92, 0)


func _by_number(level: Node) -> void:
	GameState.flags["june_called_subject"] = true
	GameState.log_event("talk", {"who": "june", "called": "number"})
	await level.hud.choose(TITLE, ["Go on"], false, level.story.line("june.subject"))
	GameState.flags["june_called"] = "number"


func _by_name(level: Node) -> void:
	GameState.flags["june_called_name"] = true
	GameState.log_event("talk", {"who": "june", "called": "name"})
	var again := GameState.world("june_named_before")
	await level.hud.choose(TITLE, ["\"I'm writing it down.\""], false, level.story.line("june.named"))
	for part in ["june.tells.trial", "june.tells.tom", "june.tells.last"]:
		var line: String = level.story.line(part)
		if line != "":
			await level.hud.choose(TITLE, ["Go on" if part != "june.tells.last" else "\"I will.\""], false, line)
	GameState.flags["june_called"] = "name"
	GameState.june_named()
	GameState.log_event("june_named", {"june": GameState.june(), "again": again})
	GameState.add_lead("lead_june")


## Called by number: she is one of the Kept now. The straps first, so you hear it before you see it,
## and she takes as long to get up as anyone does.
func _gets_up(level: Node) -> void:
	provoked = true
	Sfx.play_at("strap", global_position, -2.0)
	level.hud.show_message(level.story.line("june.gets_up"), 3.5)
	await level.get_tree().create_timer(1.4, false).timeout
	if is_inside_tree() and state == State.ASLEEP:
		_wake()


func _process(delta: float) -> void:
	super(delta)
	# She says it under her breath, over and over, with nobody to hear it
	if custom_active() and not _talking and _body.face != null:
		_mouthing += delta
		if _mouthing > 0.42:
			_mouthing = 0.0
			_mouth = (_mouth + 1) % MOUTHS.size()
			_body.face._show(MOUTHS[_mouth], 0, 0)


const MOUTHS := ["", "round", "part", "", "wide", "part", "open", "", ""]
var _mouthing := 0.0
var _mouth := 0


func _physics_process(delta: float) -> void:
	if custom_active():
		velocity = Vector3.ZERO
		return
	super(delta)


## The game waits on her words, and she goes on lying there: only her face moves.
func live_on(delta: float) -> void:
	if not custom_active():
		super(delta)
	elif _body.face != null:
		_body.face.tick(delta)
		_body._put_jaw()

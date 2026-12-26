extends Node
## The man in the raincoat (East Hallway, reporter 1 only): the stringer the other paper in
## town sent, the Gazette, face down on the runner, and Brother Ames down on one knee over him. He
## can't be the Courier's: reporter 1 is the first it sends (docs/story-events.md, "The first reporter").
##
## What the words say is what the picture shows. Coming in, Ames has his hands in the man's coat; he
## stops, turns his head slowly, and gets up (story event S01, beat_stringer). The reporter says what
## anyone would. After that Ames can be asked about him, once before the press badge has been read
## and once after, and gives nothing away. Leave the hall and come back, and the man is gone: the
## runner is wet where he lay, and Ames says there was never anybody.
##
## Tonight's flags (they go into the save): "stringer" is "" (not seen yet), "here" (seen, still
## there) or "gone"; "stringer_asked", "stringer_read" and "stringer_missed" are what's been said.
## The lines are stringer.* in data/story/lines.json.

const D := preload("res://scripts/dressing.gd")
const MODEL := preload("res://scripts/character_model.gd")
const FITTINGS := preload("res://scripts/fittings.gd")
const STORY := preload("res://scripts/story_events.gd")
const Tells := preload("res://scripts/tells.gd")
const Voices := preload("res://scripts/voices.gd")

## Ames down on his knee and the man in front of him, from the middle of the hall: on the runner,
## where the camera at the far end has them side on, clear of the furniture in either layout.
const OVER := Vector3(-0.62, 0.05, -2.6)
const HIM := Vector3(0.06, 0.0, -2.6)
const BACK := 0.72             # how far Ames steps back from him once he's up
const EXAMINE := 1.0           # how close you stand to look at him (nearer than that, Ames is "Talk")
const LENS := Vector3(0.92, 0.80, -0.98)

var main: Node3D
var ames: Node3D
var body: Node3D
var _entry := {}
var _ledger: Node3D


func build() -> void:
	if int(GameState.meta.reporter) != 1:
		return
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == "hall":
			ames = r
	if ames == null:
		return
	GameState.flags["seen_east_hallway"] = true   # the usual first look is about a man alone
	if str(GameState.flags.get("stringer", "")) == "" and STORY.muted:
		GameState.flags["stringer"] = "here"   # no events tonight: past the walking in, with him still there
	var state := str(GameState.flags.get("stringer", ""))
	_wet()
	if state != "gone":
		_lay_him_out()
	var calm: bool = ames.state == ames.State.IDLE and not ames.provoked
	if not calm:
		return
	ames.rotation.y = -PI / 2   # side on to the hall, over him
	ames.global_position = main.HALL + OVER + (Vector3.ZERO if state == "" else Vector3(-BACK, 0, 0))
	ames._talked = true         # what there is to say, the reporter asks
	ames.occupied = not GameState.flags.get("stringer_told", false)   # no tray of cups (R02) till all this is over
	if state != "gone":
		# He has put his ledger down on the runner: his hands are full of the man's coat
		ames._drop_things(true)
		_ledger = Tells.thing("ledger")
		main.add_child(_ledger)
		_ledger.global_position = main.HALL + OVER + Vector3(-0.35, -0.02, 0.85)
		_ledger.rotation = Vector3(0, 0.5, PI / 2)
	ames.chat = _chat
	if state == "":
		ames.held_until = INF
		ames.eyes_off = true
		ames._body.gait.idle = "crouch_over"


## The man himself: a yellow slicker, the hood down, a hat that has rolled off, face down across
## the runner with his feet toward the door he came in by.
func _lay_him_out() -> void:
	body = MODEL.new()
	body.name = "Stringer"
	main.add_child(body)
	body.build_reporter(0, false, {"coat": "yellow rain slicker", "coat_color": Color(0.74, 0.60, 0.14), "long_coat": true,
		"belt": false, "hood": true, "hat": "none", "hair": "short", "facial_hair": "stubble", "scarf": false, "camera": false})
	body.show_part("Book", false)
	body.rotation.y = 0.0
	body.lie_as("fall_kneel", 4.4)
	var mid: Vector3 = (body.hips.global_position + body.head_point()) * 0.5
	body.global_position += (main.HALL + HIM - mid) * Vector3(1, 0, 1)
	_entry = main._add_interactable(func() -> Vector3: return main.HALL + HIM + Vector3(0.28, 0, 0), EXAMINE,
		func() -> String: return "" if body == null or str(GameState.flags.get("stringer", "")) != "here" else "Examine the body",
		_examine)
	main.eggs.entries["stringer"] = _entry


## The wet he leaves on the runner. It's under him while he's there.
func _wet() -> void:
	var pool := MeshInstance3D.new()
	pool.name = "WetPatch"
	var q := QuadMesh.new()
	q.size = Vector2(1.15, 1.75)
	q.orientation = PlaneMesh.FACE_Y
	pool.mesh = q
	var m: StandardMaterial3D = (FITTINGS._puddle_mat() as StandardMaterial3D).duplicate()
	m.albedo_color = Color(0.42, 0.36, 0.34)
	pool.material_override = m
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(pool)
	pool.global_position = main.HALL + HIM + Vector3(0, 0.024, 0)


func _examine() -> void:
	GameState.flags["stringer_read"] = true
	main.player.face_point(main.HALL + HIM)
	main.eggs.find("first_turn")
	await main.eggs._read("stringer")


# ---------------------------------------------------------------- walking in on them

func _calm() -> bool:
	return is_instance_valid(ames) and ames.state == ames.State.IDLE and not ames.provoked and main._room == "East Hallway" and not main._dead


func _say(key: String) -> void:
	var line: String = main.story.line(key)
	if line != "":
		await main._say(ames.words(line), false, ames if main.story.last_speaker == "ames" else main.story.last_speaker)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## Story event S01. Every step checks that he's still calm: shot at or run at, he's up at once.
func play() -> void:
	if ames == null or body == null or str(GameState.flags.get("stringer", "")) != "":
		return
	var p: Node3D = main.player
	await _wait(1.3)
	if _calm():
		p.frozen = true
		main._partner = ames
		main.hud.show_message("")
		GameState.log_event("stringer", {"what": "walked in"})
		main.story.beats.cut(main.HALL + LENS, main.HALL + OVER + Vector3(0.42, 0.52, 0.0), 6.0, 42.0)
		main.hud.show_message(main.story.line("stringer.over_him"), 2.8)
		await _wait(2.7)
	if _calm():
		# He stops. Then only the head moves, all the way round, till it's on you
		ames._body.ease_next(0.35)
		ames._body.gait.idle = "crouch_still"
		main.hud.show_message(main.story.line("stringer.turns_head"), 3.2)
		await _wait(0.7)
		await _turn_head(1.9)
	if _calm():
		await _wait(0.6)
	main.story.beats.end_cut()
	if _calm():
		await _say("stringer.reporter.breathing")
	if _calm():
		await _say("stringer.ames.breathing")
	p.frozen = false
	GameState.flags["stringer"] = "here"
	if _calm():
		await _get_up()
	_let_go()


## The head comes round from the man on the floor to the reporter in the doorway, over `seconds`.
func _turn_head(seconds: float) -> void:
	var from: Vector3 = main.HALL + HIM + Vector3(0, 0.2, 0)
	var t := 0.0
	ames.eyes_off = false
	while t < seconds and _calm():
		await get_tree().process_frame
		t += get_process_delta_time()
		var head: Vector3 = ames._body.head_point()
		var to: Vector3 = ames._eyes_on()
		var u := smoothstep(0.0, 1.0, t / seconds)
		var dir := (from - head).normalized().slerp((to - head).normalized(), u)
		ames.eyes_to = head + dir * 3.0
	ames.eyes_to = Vector3.INF


func _get_up() -> void:
	var b: Node3D = ames._body
	b.play("crouch_rise", {"fade": 0.15, "out": 0.5})
	ames._set_gait(false)
	main.hud.show_message(ames.words(main.story.line("stringer.stands")), 3.4)
	await _wait(2.4)
	if not _calm():
		return
	# A step back from him, and round to face you
	b.stop(0.4)
	b.backing = true
	ames.strolling = true
	ames.stroll_speed = 0.6
	var t := ames.create_tween()
	t.tween_property(ames, "global_position:x", main.HALL.x + OVER.x - BACK, BACK / 0.6)
	await t.finished
	if is_instance_valid(ames):
		b.backing = false
		ames.strolling = false


func _let_go() -> void:
	if not is_instance_valid(ames):
		return
	ames.eyes_off = false
	ames.eyes_to = Vector3.INF
	ames.held_until = 0.0
	if ames._body.gait.idle in ["crouch_over", "crouch_still"]:
		ames._body.ease_next(0.25)
		ames._set_gait(ames.is_hostile())


# ---------------------------------------------------------------- asking about him

## What Ames has to say tonight (resident.gd chat): about the man first, and about anything else
## only when that's done.
func _chat(r: Node, how: String) -> PackedStringArray:
	var story: Node = main.story
	if story == null:
		return PackedStringArray()
	var f: Dictionary = GameState.flags
	if how != "talk":
		return story.chat(r, how)
	var part := ""
	if str(f.get("stringer", "")) == "here":
		if f.get("stringer_read", false) and str(f.get("stringer_asked", "")) != "badge":
			part = "badge"
			f["stringer_asked"] = "badge"
		elif str(f.get("stringer_asked", "")) == "":
			part = "who"
			f["stringer_asked"] = "who"
		else:
			part = "again"
	elif str(f.get("stringer", "")) == "gone" and not f.get("stringer_missed", false):
		part = "gone"
		f["stringer_missed"] = true
	if part == "":
		return story.chat(r, how)
	GameState.log_event("stringer", {"what": "asked: " + part})
	var out := PackedStringArray()
	for i in range(1, 9):
		var line: String = story.line("stringer.%s.%d" % [part, i])
		if line == "":
			break
		out.append((Voices.YOU if story.last_speaker == "reporter" else "") + line)
	return out


# ---------------------------------------------------------------- and then he isn't there

## Called when the reporter walks into a room (easter_eggs.gd on_room).
func on_room(room: String) -> void:
	if ames == null and body == null:
		return
	var state := str(GameState.flags.get("stringer", ""))
	if room != "East Hallway":
		if state == "here":
			GameState.flags["stringer"] = "gone"
			_take_away()
		return
	if state == "gone" and not GameState.flags.get("stringer_told", false):
		await _wait(1.4)
		# Not in the middle of something else: after it, if the reporter's still here
		while main._room == room and (main.hostile_here() or main._busy or main.story == null or main.story._running != ""):
			await _wait(0.5)
		if main._room == room and not GameState.flags.get("stringer_told", false):
			GameState.flags["stringer_told"] = true
			main.hud.show_message(main.story.line("stringer.not_there"), 4.5)
			if is_instance_valid(ames):
				ames.occupied = false


func _take_away() -> void:
	if body != null:
		main.interactables.erase(_entry)
		main.eggs.entries.erase("stringer")
		body.queue_free()
		body = null
	if _ledger != null:
		_ledger.queue_free()
		_ledger = null
	if is_instance_valid(ames) and not ames.is_hostile():
		ames.give("ledger")

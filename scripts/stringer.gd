extends Node
## The man in the raincoat (reporter 1 only): the stringer the other paper in town sent, the Gazette,
## face down on the floor, and Brother Ames down on one knee over him. He can't be the Courier's:
## reporter 1 is the first it sends (docs/story-events.md, "The first reporter").
##
## It's the last thing that happens before the Kept turn (Jaime, Dec 28: "it should be as close to the
## point where the kept become hostile. it should be one of the last scripted events"). What wakes the
## house is the first of its doors to be opened with a key, and there are three ways that can go: the
## Records Room, the Infirmary, or out to the Grounds. So he lies behind whichever comes first. The
## alarm that turning the key raises (main.gd _rouse) waits until he has been found and two of the
## members have carried him out (stringer_carry.gd). In the Records Room, Ames is then the one waiting
## outside (R06, he stops smiling).
##
## What the words say is what the picture shows. Coming in, Ames has his hands in the man's coat; he
## stops, turns his head slowly, and gets up (story event S01, beat_stringer). The reporter says what
## anyone would. After that Ames can be asked about him, once before the press badge has been read
## and once after, and gives nothing away. If Ames has been fought before then, the man
## lies there alone, nobody comes, and he's gone when the reporter comes back.
##
## Tonight's flags (they go into the save): "stringer" is "" (not found yet), "here" (found, still
## there) or "gone"; "stringer_at" is where he lies; "stringer_alarm" the alarm that is waiting;
## "stringer_asked", "stringer_read" and "stringer_told" are what's been said.
## The lines are stringer.* in data/story/lines.json.

const D := preload("res://scripts/dressing.gd")
const MODEL := preload("res://scripts/character_model.gd")
const FITTINGS := preload("res://scripts/fittings.gd")
const CARRY := preload("res://scripts/stringer_carry.gd")
const STORY := preload("res://scripts/story_events.gd")
const Tells := preload("res://scripts/tells.gd")
const Voices := preload("res://scripts/voices.gd")

## Everything is placed from the middle of the man on the floor (_at), turned by _yaw: he lies along
## z with his feet toward +z, and Ames is on his -x side, facing him.
const OVER := Vector3(-0.68, 0.05, 0.0)
const BACK := 0.72             # how far Ames steps back from him once he's up
const EXAMINE := 1.0           # how close you stand to look at him (nearer than that, Ames is "Talk")
const LOOK := Vector3(-0.26, 0.57, 0.0)
## Where the picture can be taken from, best first: low, past the man's feet or his head.
const LENSES := [Vector3(0.86, 0.80, 1.62), Vector3(0.86, 0.80, -1.62), Vector3(1.35, 0.95, 1.05), Vector3(1.35, 0.95, -1.05),
	Vector3(1.75, 1.05, 0.2), Vector3(0.45, 1.15, 1.85), Vector3(0.45, 1.15, -1.85)]

## The rooms behind the first locked doors. "grounds" is whichever room comes first out there.
const ROOMS := ["Records Room", "Infirmary"]
const PATIENCE := 40.0        # how long after Ames is up they come for him, if nobody asks anything
const SOON := 2.0             # and once there's nothing left to ask
const HOME := "East Hallway"
const KEY := "key_east"        # with this in the reporter's hand, the next door is the Records Room's

var main: Node3D
var ames: Node3D
var body: Node3D
var _entry := {}
var _ledger: Node3D
var _room := ""                # where he lies tonight
var _at := Vector3.ZERO
var _yaw := 0.0
var _lens := Vector3.ZERO
var _home := []                # where Ames stands on any other night: [position, yaw]
var _away := false             # Ames is out of the house: on his way there, or to the Records Room's door
var _chat_was: Callable
var _letting := false
var carry: Node                # the two who come for him (stringer_carry.gd)
var _stood := -1.0             # seconds since Ames got up, -1 before


func build() -> void:
	set_process(false)
	if int(GameState.meta.reporter) != 1:
		return
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == "hall":
			ames = r
			_home = [r.global_position, r.rotation.y]
	carry = CARRY.new()
	carry.name = "Carry"
	carry.main = main
	carry.s = self
	add_child(carry)
	var f: Dictionary = GameState.flags
	var state := str(f.get("stringer", ""))
	if state != "" and not f.has("stringer_at"):
		# A night from before v0.9.60, when he lay in the East Hallway: that's been and gone
		f["stringer"] = "gone"
		f["stringer_told"] = true
		return
	if state == "":
		if GameState.alert() > 0:
			f["stringer"] = "gone"   # the house is already awake, from an older night: too late for him
			f["stringer_told"] = true
			return
		set_process(pending())
		return
	var at: Dictionary = f.stringer_at
	_room = str(at.room)
	_at = Vector3(float(at.x), float(at.y), float(at.z))
	_yaw = float(at.yaw)
	_wet()
	if state == "here":
		_lay_him_out()
		if _free():
			_bring_ames(false)
			_stood = 0.0
		set_process(true)
	elif f.has("stringer_trail"):
		carry.drip(PackedVector3Array((f.stringer_trail as Array).map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2]))))
		carry.lab_trail()


## Whether the reporter has still to find him tonight. Until then the house stays asleep.
func pending() -> bool:
	return int(GameState.meta.reporter) == 1 and GameState.mode == "story" and not STORY.muted and not main.awake() \
		and str(GameState.flags.get("stringer", "")) == ""


## main.gd _rouse asks first. True: the alarm waits until the reporter has walked in on them.
func hold(level: int, why: String) -> bool:
	if _letting or not (pending() or str(GameState.flags.get("stringer", "")) == "here"):
		return false
	var was: Array = GameState.flags.get("stringer_alarm", [0, ""])
	if level > int(was[0]):
		GameState.flags["stringer_alarm"] = [level, why]
	return true


## Between two things a save couldn't put back (autosave.gd): he's been laid out and not found yet, or
## he has been taken and the house is about to wake.
func busy() -> bool:
	var state := str(GameState.flags.get("stringer", ""))
	return (state == "" and body != null) or (state == "gone" and GameState.flags.has("stringer_alarm"))


## Whether he's on the floor of `room` now.
func lies_in(room: String) -> bool:
	return body != null and is_instance_valid(body) and room == _room


## Tonight without him: the house wakes the moment a key is turned (tests of other things use this).
func skip() -> void:
	GameState.flags["stringer"] = "gone"
	GameState.flags["stringer_told"] = true
	_sound_alarm()


func _sound_alarm() -> void:
	if not GameState.flags.has("stringer_alarm"):
		return
	var a: Array = GameState.flags.stringer_alarm
	GameState.flags.erase("stringer_alarm")
	_letting = true
	main._rouse(int(a[0]), str(a[1]), _room)
	_letting = false


## Whether Ames is still himself: nobody has fought him, and he isn't on the floor.
func _free() -> bool:
	return is_instance_valid(ames) and ames.state == ames.State.IDLE and not ames.provoked


func _in(local: Vector3) -> Vector3:
	return _at + local.rotated(Vector3.UP, _yaw)


func _process(delta: float) -> void:
	var state := str(GameState.flags.get("stringer", ""))
	if state == "here":
		if is_instance_valid(ames) and ames.truce and (ames.provoked or ames.is_down() or ames.is_dead()):
			ames.truce = false
			_sound_alarm()   # struck, or shot at: that wakes the house too
		elif _stood >= 0.0 and _can_come():
			_stood += delta
			if GameState.flags.get("stringer_read", false) and str(GameState.flags.get("stringer_asked", "")) == "badge":
				_stood = maxf(_stood, PATIENCE - SOON)   # everything there is to ask has been asked
			if _stood >= PATIENCE:
				they_come()
	elif state == "":
		# The Brass Key is in the reporter's hand: Ames is needed behind that door, and leaves his
		# place in the hall while nobody is looking (once he has been by with the tray, R02)
		if not _away and GameState.has_item(KEY) and _free() and main.story != null and main.story.fired_tonight("R02_nobodys_in_a_hurry") \
				and main.story._running == "" and not _on_screen(ames):
			_leave()
	else:
		set_process(false)


## Nothing else is going on in here, and Ames is still calm.
func _can_come() -> bool:
	return body != null and not carry.on and _calm() and not main.hud.talking and not main._busy and not main.player.frozen \
		and main.story != null and main.story._running == ""


## The reporter has a hand on one of the room's doors (easter_eggs.gd door_override). True: they
## don't leave yet, because the door opens from the other side.
func at_the_door() -> bool:
	if carry != null and carry.on:
		return true
	if str(GameState.flags.get("stringer", "")) != "here" or _stood < 0.0 or not _can_come():
		return false
	they_come()
	return true


## Two of the members carry him out, and then the house wakes.
func they_come() -> void:
	_stood = -1.0
	if not await carry.play():
		return   # no way through this room for them: he's only gone when the reporter comes back
	GameState.flags["stringer"] = "gone"
	GameState.flags["stringer_told"] = true
	_take_away("")
	main.bath.he_is_below()
	carry.lab_trail()
	main.story.beats.end_cut()
	main._update_camera(true)
	await _wait(0.5)
	main.hud.fade(0.0, 0.5)
	main.player.frozen = false
	GameState.log_event("stringer", {"what": "they took him"})
	await _wait(1.3)
	_sound_alarm()


func _on_screen(n: Node3D) -> bool:
	if main._room != main._room_at(n.global_position):
		return false
	var cam: Camera3D = get_viewport().get_camera_3d()
	return cam == null or cam.is_position_in_frustum(n.global_position + Vector3(0, 1.0, 0)) or cam.is_position_in_frustum(n.global_position + Vector3(0, 1.7, 0))


## Out of the house, where nothing sees or hears him.
func _leave() -> void:
	_away = true
	ames.held_until = INF
	ames.visible = false
	ames.process_mode = Node.PROCESS_MODE_DISABLED
	ames.global_position = _home[0] + Vector3(0, -40.0, 0)


## Back into it, wherever he's put next (story_beats.gd does it for R06).
func back(r: Node) -> void:
	if r != ames or not _away:
		return
	_away = false
	ames.visible = true
	ames.process_mode = Node.PROCESS_MODE_INHERIT
	ames.held_until = 0.0
	ames.velocity = Vector3.ZERO


func _go_home() -> void:
	back(ames)
	if not is_instance_valid(ames):
		return
	ames.truce = false
	ames.occupied = false
	if ames.state != ames.State.IDLE or ames.provoked:
		return
	ames.global_position = _home[0]
	ames.rotation.y = _home[1]
	ames.bounds = main._bounds[HOME]
	ames.give("ledger")


# ---------------------------------------------------------------- the room he lies in

func _is_the_place(room: String) -> bool:
	if room in ROOMS:
		return true
	return main.random_rooms.has(room) and str(main.random_rooms[room].region) == "grounds" and not main.is_safe_room(room)


## The reporter has just come through the door, in the dark: puts the two of them where there is room.
func _stage(room: String) -> bool:
	var spot := _find_spot(room, main.player.global_position)
	if spot.is_empty():
		return false
	_room = room
	_at = spot.at
	_yaw = spot.yaw
	_lens = spot.lens
	GameState.flags["stringer_at"] = {"room": room, "x": _at.x, "y": _at.y, "z": _at.z, "yaw": _yaw}
	_wet()
	_lay_him_out()
	if _free():
		_bring_ames(true)
	# Nobody else in here stops the reporter for a word till they've seen it
	for r in main.residents:
		if is_instance_valid(r) and r != ames and r.state == r.State.IDLE and main._room_at(r.global_position) == room:
			r.held_until = maxf(r.held_until, GameState.night_time + 16.0)
	return true


## A clear piece of floor for a man lying down and one beside him, a few steps in from `from`, with
## somewhere to take the picture from. {} if this room has none.
func _find_spot(room: String, from: Vector3) -> Dictionary:
	var found := []
	var box: AABB = main._bounds[room]
	var cam: Camera3D = null
	if main._current_zone >= 0 and main._current_zone < main.zones.size():
		cam = main.zones[main._current_zone].camera
	var things := []
	for e in main.interactables:
		var p: Vector3 = e.pos.call()
		if box.has_point(p + Vector3(0, 0.3, 0)):
			things.append(p)
	var doors := []
	for d in main.doors:
		if box.grow(0.4).has_point(d.pos + Vector3(0, 0.3, 0)):
			doors.append(d.pos)
	var free := {}   # a spot is looked at from many sides
	var clear := func(p: Vector3) -> bool:
		var k := Vector2i(roundi(p.x * 20.0), roundi(p.z * 20.0))
		if not free.has(k):
			free[k] = box.grow(-0.35).has_point(Vector3(p.x, box.get_center().y, p.z)) and main._free_spot(p)
		return free[k]
	for q: Vector3 in main._floor_points(room, AABB(), 0.4):
		var way := Vector3(from.x - q.x, 0, from.z - q.z)
		var far := way.length()
		if far < 1.7 or far > 5.5 or absf(q.y - from.y) > 0.4 or not clear.call(q):
			continue
		for turn in 8:
			var yaw := turn * PI / 4.0
			var to := func(v: Vector3) -> Vector3: return q + v.rotated(Vector3.UP, yaw)
			var side := way.normalized().rotated(Vector3.UP, -yaw)   # where the reporter is, seen from him
			var who: Vector3 = to.call(OVER)
			var stood: Vector3 = to.call(OVER - Vector3(BACK, 0, 0))
			if side.x < -0.45 or not clear.call(who) or not clear.call(stood):
				continue
			if not [-0.9, -0.45, 0.45, 0.9].all(func(z: float) -> bool: return clear.call(to.call(Vector3(0, 0, z)))):
				continue
			var near := func(p: Vector3) -> float: return minf(Vector2(p.x - stood.x, p.z - stood.z).length(), Vector2(p.x - who.x, p.z - who.z).length())
			if doors.any(func(p: Vector3) -> bool: return near.call(p) < 1.2) or things.any(func(p: Vector3) -> bool: return near.call(p) < 0.9):
				continue
			var lens := Vector3.INF
			for i in LENSES.size():
				var l: Vector3 = to.call(LENSES[i])
				if _sees(l, to.call(OVER + Vector3(0, 0.85, 0)), box) and _sees(l, to.call(Vector3(0, 0.25, 0)), box):
					lens = l
					break
			if lens == Vector3.INF:
				continue
			var score := -absf(far - 2.9) + side.z * 0.8 - (0.4 if turn % 2 == 1 else 0.0)
			if things.any(func(p: Vector3) -> bool: return Vector2(p.x - q.x, p.z - q.z).length() < 1.0):
				score -= 1.0   # over something to pick up or look at
			if cam != null and cam.is_position_in_frustum(who + Vector3(0, 0.9, 0)) and cam.is_position_in_frustum(q) \
					and _sees(cam.global_position, who + Vector3(0, 0.9, 0), AABB()) and _sees(cam.global_position, q + Vector3(0, 0.25, 0), AABB()):
				score += 2.5
			if clear.call(to.call(Vector3(0, 0, CARRY.HEAD_END))) and clear.call(to.call(Vector3(0, 0, CARRY.FEET_END))):
				score += 1.5   # room for whoever comes for him
			found.append({"at": Vector3(q.x, q.y - 0.05, q.z), "yaw": yaw, "lens": lens, "score": score})
	if found.is_empty():
		return {}
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	# The best of them that he can be carried out from
	_room = room
	var near := {}
	for i in mini(found.size(), 40):
		_at = found[i].at
		_yaw = found[i].yaw
		var p: Dictionary = carry.plan(i > 0)
		if not p.is_empty() and CARRY.length(p.out) > 2.0:
			return found[i]
		if not p.is_empty() and near.is_empty():
			near = found[i]   # a step or two from the door: better than not at all
	return near if not near.is_empty() else found[0]


## Nothing in the way between `a` and `b` (people don't count); with a `box`, `a` is in it and clear.
func _sees(a: Vector3, b: Vector3, box: AABB) -> bool:
	if box.size != Vector3.ZERO and not box.grow(-0.25).has_point(Vector3(a.x, box.get_center().y, a.z)):
		return false
	var space := main.get_world_3d().direct_space_state
	var skip: Array[RID] = [main.player.get_rid()]
	for r in main.residents:
		if is_instance_valid(r) and r is CollisionObject3D:
			skip.append(r.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(a, b)
	ray.exclude = skip
	if not space.intersect_ray(ray).is_empty():
		return false
	if box.size == Vector3.ZERO:
		return true
	var ball := SphereShape3D.new()
	ball.radius = 0.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, a)
	q.exclude = skip
	return space.intersect_shape(q, 1).is_empty()


## Ames beside him: down on his knee with his hands in the man's coat, or (`down` false) stood back
## from him, as he is once he has got up.
func _bring_ames(down: bool) -> void:
	back(ames)
	ames._drop_things(true)     # his hands are full of the man's coat, and he has put his ledger down
	var cups: Node = ames.get_node_or_null("Tray")
	if cups != null:
		cups.free()
		ames.carrying = false
	ames.strolling = false
	ames.bounds = main._bounds[_room]
	ames.rotation.y = _yaw - PI / 2
	ames.global_position = _in(OVER - (Vector3.ZERO if down else Vector3(BACK, 0, 0)))
	main.story.beats._share_layers(ames)
	ames._talked = true         # what there is to say, the reporter asks
	ames.occupied = true        # no tray of cups (R02) till all this is over
	ames.truce = true           # and the alarm isn't for him while the man is still here
	_ledger = Tells.thing("ledger")
	main.add_child(_ledger)
	_ledger.global_position = _in(OVER + Vector3(-0.35, -0.02, 0.85))
	_ledger.rotation = Vector3(0, _yaw + 0.5, PI / 2)
	_chat_was = ames.chat
	ames.chat = _chat
	if down:
		ames.held_until = INF
		ames.eyes_off = true
		ames._body.gait.idle = "crouch_over"
	else:
		ames.held_until = 0.0


## The man himself: a yellow slicker, the hood down, a hat that has rolled off, face down with
## his feet toward the door he came in by.
func _lay_him_out() -> void:
	body = MODEL.new()
	body.name = "Stringer"
	main.add_child(body)
	body.build_reporter(0, false, {"coat": "yellow rain slicker", "coat_color": Color(0.74, 0.60, 0.14), "long_coat": true,
		"belt": false, "hood": true, "hat": "none", "hair": "short", "facial_hair": "stubble", "scarf": false, "camera": false})
	body.show_part("Book", false)
	body.rotation.y = _yaw
	body.lie_as("fall_kneel", 4.4)
	var mid: Vector3 = (body.hips.global_position + body.head_point()) * 0.5
	body.global_position += (_at - mid) * Vector3(1, 0, 1)
	body.global_position.y += _at.y
	_entry = main._add_interactable(func() -> Vector3: return _in(Vector3(0.28, 0, 0)), EXAMINE,
		func() -> String: return "" if body == null or str(GameState.flags.get("stringer", "")) != "here" else "Examine the body",
		_examine)
	main.eggs.entries["stringer"] = _entry


## The wet he leaves on the floor. It's under him while he's there. Outdoors it's all wet.
func _wet() -> void:
	if _outside():
		return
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
	pool.rotation.y = _yaw
	pool.global_position = _at + Vector3(0, 0.024, 0)


func _examine() -> void:
	GameState.flags["stringer_read"] = true
	main.player.face_point(_at)
	main.eggs.find("first_turn")
	await main.eggs._read("stringer")


# ---------------------------------------------------------------- walking in on them

func _calm() -> bool:
	return is_instance_valid(ames) and ames.state == ames.State.IDLE and not ames.provoked and main._room == _room and not main._dead


func _say(key: String) -> void:
	var line: String = main.story.line(key)
	if line != "":
		await main._say(ames.words(line), false, ames if main.story.last_speaker == "ames" else main.story.last_speaker)


func _outside() -> bool:
	return main.random_rooms.has(_room)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## Story event S01. Every step checks that he's still calm: shot at or run at, he's up at once.
func play() -> void:
	if body == null or not pending():
		return
	var p: Node3D = main.player
	await _wait(1.3)
	GameState.flags["man_found"] = true   # the calm events are over for the night (events.json)
	if not _calm():
		# Nobody is with him: Ames has been fought already
		GameState.log_event("stringer", {"what": "found alone"})
		main.hud.show_message(main.story.line("stringer.alone"), 4.0)
		_found()
		return
	if _calm():
		p.frozen = true
		main._partner = ames
		main.hud.show_message("")
		GameState.log_event("stringer", {"what": "walked in"})
		main.story.beats.cut(_lens, _in(LOOK), 6.0, 42.0)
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
	_found()
	if _calm():
		await _get_up()
	_let_go()
	if _calm():
		_stood = 0.0


## He has been seen. The house stays asleep until they've come for him. With nobody left to come with
## (Ames has been fought) it wakes now in a safe room, and anywhere else as the reporter walks out.
func _found() -> void:
	GameState.flags["stringer"] = "here"
	if (main.is_safe_room(_room) and not _calm()) or main._room != _room or (is_instance_valid(ames) and ames.provoked):
		_sound_alarm()


## The head comes round from the man on the floor to the reporter in the doorway, over `seconds`.
func _turn_head(seconds: float) -> void:
	var from: Vector3 = _at + Vector3(0, 0.2, 0)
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
	var to := _in(OVER - Vector3(BACK, 0, 0))
	to.y = ames.global_position.y
	t.tween_property(ames, "global_position", to, BACK / 0.6)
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
		if str(f.get("stringer_asked", "")) == "":
			part = "who"      # always first: it's where he says his name
			f["stringer_asked"] = "who"
		elif f.get("stringer_read", false) and str(f.get("stringer_asked", "")) != "badge":
			part = "badge"
			f["stringer_asked"] = "badge"
		else:
			part = "again"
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

## Called when the reporter walks into a room (easter_eggs.gd on_room), before the room's own events.
func on_room(room: String) -> void:
	if int(GameState.meta.reporter) != 1:
		return
	var f: Dictionary = GameState.flags
	var state := str(f.get("stringer", ""))
	if state == "" and pending():
		if body != null and room != _room:
			return   # they turned round and left in the first second: he's still there
		if body == null and _is_the_place(room) and not _stage(room):
			# No room for him here (none of the rooms is like that): the house wakes without him
			f["stringer"] = "gone"
			f["stringer_told"] = true
			_sound_alarm()
			return
		if body != null:
			main.story.trigger("moment", {"room": room, "name": "first_door"})
		return
	if state == "here" and room != _room:
		f["stringer"] = "gone"
		main.bath.he_is_below()
		_take_away(room)
		_sound_alarm()
		return
	if state == "gone" and _away and room != _room:
		_go_home()   # nobody wanted him at the Records Room's door (R06)
	if state == "gone" and room == _room and _room != "" and not f.get("stringer_told", false):
		await _wait(1.4)
		# Not in the middle of something else: after it, if the reporter's still here
		while main._room == room and (main.hostile_here() or main._busy or main.story == null or main.story._running != ""):
			await _wait(0.5)
		if main._room == room and not f.get("stringer_told", false):
			f["stringer_told"] = true
			main.hud.show_message(main.story.line("stringer.not_there_outside" if _outside() else "stringer.not_there"), 4.5)


func _take_away(_to: String) -> void:
	if body != null:
		main.interactables.erase(_entry)
		main.eggs.entries.erase("stringer")
		body.queue_free()
		body = null
	if _ledger != null:
		_ledger.queue_free()
		_ledger = null
	if not is_instance_valid(ames):
		return
	ames.truce = false
	ames.occupied = false
	if _chat_was.is_valid():
		ames.chat = _chat_was
	if not _free():
		return
	if _room == "Records Room" and not main.story.fired_tonight("R06_he_stops_smiling"):
		# He's at the door before you are: R06 takes him from here
		if str(GameState.flags.get("story_tray_member", "")) == "":
			GameState.flags["story_tray_member"] = "hall"
		_leave()
	else:
		_go_home()

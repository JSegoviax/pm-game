extends SceneTree
## Headless test: the man in the raincoat, S01_the_man_in_the_raincoat (scripts/stringer.gd). He lies
## behind the first locked door the reporter opens (the Records Room, the Infirmary or the Grounds),
## the last thing before the Kept turn: the house doesn't wake till he's been found, and does then.
## What the text says is on the screen, Ames can be asked about him, what he says changes once the
## badge has been read, and the man is gone when the reporter comes back.
## Run: godot --headless --path . -s tests/test_stringer.gd
var fails := 0
var _keep := {}
var gs
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func night(reporter: int, keep := {}) -> Node:
	gs.reset_all()
	gs.meta.reporter = reporter - 1
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.tutorial_seen = true
	gs.force_seed = 7100
	gs.pending = "night"
	_keep = keep
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		for k in _keep: if not gs.flags.has(k): gs.flags[k] = _keep[k]   # (the night clears its flags as it starts)
		if main._started: break
		await process_frame
	main.story.events = main.story.events.filter(func(e) -> bool: return str(e.id).begins_with("S01") or str(e.id).begins_with("R06") or str(e.id).begins_with("R04"))
	return main

func gone(main: Node) -> void:
	paused = false
	main.queue_free()
	await process_frame
	await process_frame

const WAYS := {"door_records_open": "key_east", "door_infirmary_open": "key_infirmary", "door_vespers_grounds": "key_vespers"}

## Turns the key in the door with `flag` and walks through it, on to the room the man lies in.
func through(main: Node, flag: String) -> String:
	var d: Dictionary = main.door_dicts.filter(func(x) -> bool: return str(x.get("flag", "")) == flag and str(x.get("_from", "")) in ["East Hallway", "Chapel", "Welcome Hall"])[0]
	main._travel(d.pos + d._inward * 0.9, 0.0, d._from)
	await settled(main)
	gs.add_item(WAYS[flag])
	main._use_door(d)
	check(gs.world(flag) and gs.alert() == 0, "%s: the key turns, and the house sleeps on" % flag)
	for i in 4:
		main._travel(d.to, d.yaw, d.room)
		await settled(main)
		if main.eggs.stringer.body != null: break
		var on: Array = main.door_dicts.filter(func(x) -> bool: return str(x.get("_from", "")) == main._room and x._inward != Vector3.ZERO and (x.pos as Vector3).distance_to(main.player.global_position) > 1.6 and str(x.get("room", "")) in ["Records Room", "Infirmary"])
		if on.is_empty(): break
		d = on[0]
	return main._room

func settled(main: Node) -> void:
	for i in 900:
		await physics_frame
		if not main._busy: break

## Lets the scene play, pressing past what is said. Returns every line with its speaker.
func watch(main: Node) -> Dictionary:
	var words := []
	var eyes := []
	var woke := -1   # how many lines had gone by when the house woke
	var ames = main.eggs.stringer.ames
	for i in 60 * 40:
		await process_frame
		var t: String = main.hud._message.text
		if t != "" and (words.is_empty() or words[-1][1] != t): words.append([main.hud.speaker_text(), t])
		if is_instance_valid(ames) and ames.eyes_to != Vector3.INF: eyes.append(ames.eyes_to)
		if woke < 0 and gs.alert() > 0: woke = words.size()
		if main.hud.talking: await tap()
		if str(gs.flags.get("stringer", "")) == "here" and main.story._running == "": break
	return {"words": words, "eyes": eyes, "woke": woke, "all": "\n".join(words.map(func(w) -> String: return w[0] + ": " + w[1]))}

func tap() -> void:
	Input.action_press("interact")
	for i in 3: await process_frame
	Input.action_release("interact")
	for i in 3: await process_frame

func ask(main: Node, ames: Node) -> Array:
	var said := []
	main._resident_action(ames)
	for i in 900:
		await process_frame
		if main.hud.talking:
			said.append([main.hud.speaker_text(), main.hud._message.text])
			await tap()
		elif i > 5: break
	return said


func _initialize() -> void:
	gs = root.get_node("GameState")
	var parts := OS.get_cmdline_user_args()   # one of the parts, or all of them
	for part in ["door_records_open", "door_infirmary_open", "door_vespers_grounds", "leaving", "fought", "shot", "saves", "modern"]:
		if parts.is_empty() or part in parts:
			if WAYS.has(part): await way(part)
			else: await call(part)
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)


func way(flag: String) -> void:
	var main = await night(1)
	var s = main.eggs.stringer
	var ames = s.ames
	check(s.body == null and ames != null and ames.can_talk() and ames._things.has("ledger"), "at the start of the night Ames stands in the hall with his ledger, and nobody is on the floor")
	check(main._bounds["East Hallway"].has_point(ames.global_position + Vector3(0, 0.5, 0)), "in the East Hallway")
	var room := await through(main, flag)
	print("-- %s: he lies in %s" % [flag, room])
	check(s.body != null and s._room == room and s._is_the_place(room), "he lies behind it (%s)" % room)
	if s.body == null:
		await gone(main)
		return
	check(ames._body.gait.idle == "crouch_over" and main._bounds[room].has_point(ames.global_position + Vector3(0, 0.5, 0)), "with Ames down on one knee over him")
	check(Vector2(ames.global_position.x - s._at.x, ames.global_position.z - s._at.z).length() < 1.0 \
		and Vector2(((s.body.hips.global_position + s.body.head_point()) * 0.5).x - s._at.x, ((s.body.hips.global_position + s.body.head_point()) * 0.5).z - s._at.z).length() < 0.3, "close enough to have his hands in his coat")
	check(not ames.can_talk() and gs.alert() == 0, "he can't be spoken to before he's seen you, and the house still sleeps")
	var w := await watch(main)
	check(w.all.contains("crouched over a man in a raincoat") and w.all.contains("Slowly, he turns his head") and w.all.contains("Is he breathing?") and w.all.contains("Not for some time"),
		"the scene says what it shows:\n%s" % w.all)
	check(not w.all.contains("it's quiet"), "and nothing says how quiet it is over him")
	check(w.eyes.size() > 20 and (w.eyes[0] as Vector3).distance_to(w.eyes[-1]) > 1.0, "his head really comes round (%d frames)" % w.eyes.size())
	check(not main.player.frozen and ames._body.gait.idle != "crouch_over" and ames.can_talk() and not ames.is_hostile(), "then he's on his feet and the reporter has the stick back")
	var safe: bool = main.is_safe_room(room)
	var level := 2 if flag == "door_infirmary_open" else 1
	check(gs.alert() == 0, "and the house sleeps on, with the man still there%s" % (", safe room or not" if safe else ""))
	check(not main.hostile_here() and s.body != null, "nobody in here is after the reporter, and the man is still there")

	# Which of them the button is for
	var p = main.player
	await stand(main, ames.global_position, s._at)
	check(main.hud._prompt.text.contains("Talk"), "beside Ames the button is for Ames (%s)" % main.hud._prompt.text)
	await stand(main, s._in(Vector3(0.75, 0, 0)), s._at)
	check(main.hud._prompt.text.contains("Examine the body"), "beside the man it's for him (%s)" % main.hud._prompt.text)
	var first := await ask(main, ames)
	check(first.size() == 4 and str(first[0]).contains("Who is he?") and str(first[1]).contains("Friday"), "asked about him, Ames answers about him %s" % [first])
	check(first.size() == 4 and first[0][0] == gs.reporter_name() and first[1][0] == "Man in a robe", "each under their own name")
	var again := await ask(main, ames)
	check(again.size() == 1 and again[0][1].contains("I'll see to him") and again[0][0] == "Brother Ames", "asked again, he has no more to say, and he has a name now %s" % [again])
	gs.flags["stringer_read"] = true
	var badge := await ask(main, ames)
	check(badge.size() == 5 and str(badge[0]).contains("stringer") and str(badge[-1]).contains("Father hopes you will"), "with the badge read it's another conversation %s" % [badge])

	# There's nothing left to ask. Two of the members come in, and carry him out
	var seen := await carried(main)
	check(seen.men == 2 and seen.held, "then two of the members come for him, and the reporter stands back")
	check(seen.up > 0.35 and seen.moved > 0.7, "they lift him (%.2f m) and carry him to the door (%.1f m)" % [seen.up, seen.moved])
	check(seen.asleep, "the house sleeps till he's out of the room")
	check(str(seen.said).contains("Where are you taking him?") and str(seen.said).contains("bath drawn for him"), "the reporter asks where, and Ames says %s" % [seen.said])
	check(gs.alert() == level, "and right after it, the house is awake (%d)" % gs.alert())
	check(gs.flags.stringer == "gone" and s.body == null and s.carry.men.is_empty() and not main.player.frozen and root.get_camera_3d().name != "StoryCut", "he's gone, they're gone, and the reporter has the stick back")
	check(main.has_node("WetPatch") == not s._outside() and main.has_node("StringerTrail") == not s._outside(), "what dripped from him is on the floor%s" % (", or would be without the rain" if s._outside() else ""))
	check(main.has_node("StringerTrailLab"), "and in the Lab Corridor, as far as the door nobody uses")
	var to: String = {"door_records_open": "Basement Stairs"}.get(flag, str(gs.flags.stringer_way))
	check(str(gs.flags.stringer_way) == to and to != "", "out by the way to the lab (%s)" % gs.flags.stringer_way)

	# Out of the room: Ames is one of the Kept again
	var out: Dictionary = main.door_dicts.filter(func(x) -> bool: return str(x.get("_from", "")) == room and str(x.room) != room and (not x.has("flag") or gs.world(x.flag)))[0]
	main._travel(out.to, out.yaw, out.room)
	await settled(main)
	await frames(6)
	if room == "Records Room":
		for i in 60 * 12:
			await process_frame
			if ames.is_hostile(): break
		check(gs.flags.get("waiting_member", "") == "hall" and ames.visible, "Ames is the one waiting outside")
	else:
		check(main._bounds["East Hallway"].has_point(ames.global_position + Vector3(0, 0.5, 0)) and ames._things.has("ledger"), "Ames is back in the hall with his ledger")
	check(ames.wants_you() or ames.is_hostile(), "and he's after the reporter now")
	await gone(main)


## Watches them come and take him, pressing past what is said.
func carried(main: Node) -> Dictionary:
	var s = main.eggs.stringer
	var from: Vector3 = s._at
	var out := {"men": 0, "held": true, "up": 0.0, "moved": 0.0, "asleep": true, "said": []}
	var began := false
	for i in 60 * 60:
		await process_frame
		if s.carry.on:
			began = true
			out.men = maxi(out.men, s.carry.men.filter(func(b) -> bool: return b.m.visible).size())
			out.held = out.held and main.player.frozen
			out.asleep = out.asleep and gs.alert() == 0
			if s.body != null:
				out.up = maxf(out.up, s.body.hips.global_position.y - from.y - 0.1)
				out.moved = maxf(out.moved, Vector2(s.body.hips.global_position.x - from.x, s.body.hips.global_position.z - from.z).length())
		if main.hud.talking:
			out.said.append(main.hud._message.text)
			await tap()
		if gs.alert() > 0 and (began or i > 60 * 50): break
	return out


## Trying to leave brings them in, and so does standing about. Ames fought first, or no way through the
## room, and he's only gone when you come back.
func leaving() -> void:
	var main = await night(1)
	var s = main.eggs.stringer
	var room := await through(main, "door_records_open")
	await watch(main)
	await frames(10)
	var d: Dictionary = main.door_dicts.filter(func(x) -> bool: return s.carry._room_of(x) == room)[0]
	main._use_door(d)
	await frames(4)
	check(main._room == room and s.carry.on, "a hand on the door, and they're on the other side of it")
	var seen := await carried(main)
	check(seen.moved > 1.0 and gs.alert() == 1, "they carry him out all the same")
	main._use_door(d)
	await frames(4)
	check(main._busy, "and then the door is only a door")
	await settled(main)
	await gone(main)

	main = await night(1)
	s = main.eggs.stringer
	await through(main, "door_records_open")
	await watch(main)
	s._stood = s.PATIENCE - 1.0
	seen = await carried(main)
	check(seen.moved > 1.0, "wait long enough, and they come")
	await gone(main)

	main = await night(1)
	s = main.eggs.stringer
	room = await through(main, "door_infirmary_open")
	await watch(main)
	s.ames.damage(1, main.player.global_position)
	await frames(10)
	check(gs.alert() == 2 and not s.at_the_door() and s.body != null, "strike Ames now, and the house wakes and nobody comes for the man")
	var ames = s.ames
	var out: Dictionary = main.door_dicts.filter(func(x) -> bool: return str(x.get("_from", "")) == room and str(x.room) != room and (not x.has("flag") or gs.world(x.flag)))[0]
	main._travel(out.to, out.yaw, out.room)
	await settled(main)
	await frames(6)
	check(gs.flags.stringer == "gone" and s.body == null, "but he's not there once the reporter has left")
	for r in main.residents:
		if r != ames and r.kind != "keeper": r.global_position.y -= 60.0   # nobody else comes into this
	ames.start_dead("shot") if ames.has_method("start_dead") else null
	main._travel(s._at + Vector3(0, 0.05, 0), 0.0, room)
	await settled(main)
	var told := false
	for i in 60 * 25:
		if told: break
		await process_frame
		told = told or main.hud._message.text.contains("The man in the raincoat is gone")
	check(told, "coming back, the text says he's gone")
	await gone(main)


## Beside `at`, on open floor, looking at `look`.
func stand(main: Node, at: Vector3, look: Vector3) -> void:
	var p = main.player
	for i in 16:
		var q := at + Vector3(0.8, 0, 0).rotated(Vector3.UP, i * TAU / 16.0)
		if main._free_spot(q) and q.distance_to(look) > (at.distance_to(look) if at.distance_to(look) > 0.7 else 0.0) - 0.05:
			p.global_position = Vector3(q.x, p.global_position.y, q.z)
			break
	if at.distance_to(look) < 0.9 and main._free_spot(at):
		p.global_position = Vector3(at.x, p.global_position.y, at.z)
	p.face_point(look if at.distance_to(look) < 0.9 else at)
	await frames(4)


## Ames has been fought before: the man lies there alone.
func fought() -> void:
	var main = await night(1)
	var s = main.eggs.stringer
	s.ames.start_hostile()
	var room := await through(main, "door_records_open")
	check(s.body != null and not main._bounds[room].has_point(s.ames.global_position + Vector3(0, 0.5, 0)), "with Ames fought already, the man lies there alone")
	var w := await watch(main)
	check(w.all.contains("face down on the floor") and not w.all.contains("crouched"), "and the text says that (%s)" % w.all)
	check(gs.alert() == 1 and not main.player.frozen, "and the house wakes")
	await gone(main)


## Struck while he's down there.
func shot() -> void:
	var main = await night(1)
	var s = main.eggs.stringer
	var ames = s.ames
	await through(main, "door_infirmary_open")
	await create_timer(2.6).timeout
	ames.damage(1, main.player.global_position)
	await create_timer(6.0).timeout
	check(ames.provoked and not ames._body.gait.idle.begins_with("crouch"), "shot at on his knee, he's up and after you (%s)" % ames._body.gait.idle)
	check(not main.player.frozen and root.get_camera_3d().name != "StoryCut" and gs.alert() == 2, "the reporter isn't left standing there, and the house is awake")
	await gone(main)

	main = await night(2)
	await through2(main)
	check(int(gs.meta.reporter) == 2 and main.eggs.stringer.body == null and gs.alert() == 1, "after reporter 1 there's nobody on the floor, and a key wakes the house at once")
	await gone(main)

func through2(main: Node) -> void:
	var d: Dictionary = main.door_dicts.filter(func(x) -> bool: return str(x.get("flag", "")) == "door_records_open" and str(x.get("_from", "")) == "East Hallway")[0]
	gs.add_item("key_east")
	main._use_door(d)
	await frames(3)


## Nights put down before, during and after, and nights from when he lay in the East Hallway.
func saves() -> void:
	for old in [{"stringer": "gone"}, {"stringer": "here", "stringer_read": true}, {"stringer": "gone", "stringer_told": true}, {"alert": 1}]:
		var main = await night(1, old)
		var s = main.eggs.stringer
		check(s.body == null and s.ames.can_talk() == (not old.has("alert") or true) and not s.pending() and not main.has_node("WetPatch"), "an older night %s loads without him" % [old])
		await through2(main)
		check(gs.alert() >= 1, "and wakes as it did")
		await gone(main)
	var main = await night(1, {"stringer": "here", "man_found": true, "stringer_at": {"room": "Records Room", "x": 80.0, "y": 0.0, "z": -0.4, "yaw": 0.0}, "alert": 1})
	var s = main.eggs.stringer
	check(s.body != null and s.ames.can_talk() and s.ames.truce and main._bounds["Records Room"].has_point(s.ames.global_position + Vector3(0, 0.5, 0)), "typed up in the Records Room with him still there, they're both there again")
	await gone(main)
	main = await night(1, {"stringer": "gone", "stringer_told": true, "man_found": true, "stringer_at": {"room": "Records Room", "x": 80.0, "y": 0.0, "z": -0.4, "yaw": 0.0}, "alert": 1, "stringer_trail": [[80.0, 0.0, -0.4], [79.0, 0.0, 0.0]], "stringer_way": "Basement Stairs"})
	check(main.eggs.stringer.body == null and main.has_node("StringerTrail") and main.has_node("StringerTrailLab"), "typed up after they took him, the water is still on the floor")
	await gone(main)


## Modern saves by itself (autosave.gd). Close the game anywhere round the scene, and the night that
## comes back still has it, and still wakes after it.
func modern() -> void:
	var was: bool = gs.settings.autosave
	gs.settings.autosave = true
	var main = await night(1)
	await through(main, "door_records_open")
	await watch(main)
	await frames(20)
	check(gs.has_save() and str(gs.saved_as.get("room", "")) == "Records Room" and str(gs.flags.get("stringer", "")) == "here", "Modern: the night is saved once he's been found")
	await gone(main)
	main = await picked_up()
	var s = main.eggs.stringer
	check(s.body != null and s.ames.can_talk() and gs.alert() == 0 and main._room == "Records Room", "picked up there, he's on the floor, Ames is by him and the house sleeps")
	s._stood = s.PATIENCE - 1.0
	var saves_: int = main.autosave.saves
	var seen := await carried(main)
	check(seen.moved > 0.7 and gs.alert() >= 1, "they come for him, and the house wakes")
	await frames(30)
	check(str(gs.flags.get("stringer", "")) == "gone" and not gs.flags.has("stringer_alarm"), "and it's not left waiting")
	main.autosave.due = "room"
	for i in 1800:   # the bell from below first (R04): a save waits for that
		if main.autosave.saves > saves_ or not main.autosave.due == "room": break
		await physics_frame
	check(main.autosave.saves > saves_, "after which it's saved again")
	await gone(main)
	main = await picked_up()
	check(main.eggs.stringer.body == null and gs.alert() >= 1, "picked up after it, he's gone and the house is awake")
	await gone(main)
	gs.settings.autosave = was


func picked_up() -> Node:
	paused = false
	gs.pending = "continue"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	for i in 200: await physics_frame
	return main

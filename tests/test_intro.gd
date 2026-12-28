extends SceneTree
## Headless test: the intro (scripts/intro.gd).
## Run: godot --headless --path . -s tests/test_intro.gd
##
##   The first reporter gets the whole opening: Nell's letter, Frank Dunleavy in the newsroom, the
##   Atlas City road and the gate, all of it moved on with the action button (A on the Deck).
##   A later reporter gets the short one: Frank, what the others sent, the gate.
##   Menu (Start) skips the rest at any point, and the night still opens at the front doors at 11:52.
##   The Fellowship's lines say numbers, never names; the Courier's say the name.
##   Nights a test starts, loaded nights and the endgame modes never get an intro, and Settings >
##   Intro can turn it off.
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

var INTRO   # loaded once the autoloads are up (the script uses GameState)
var gs


func main_for_typing() -> CanvasLayer:
	var h: CanvasLayer = load("res://scripts/hud.gd").new()
	root.add_child(h)
	return h


func said(text: String) -> bool:
	return gs.events.any(func(e) -> bool: return e.type == "message" and str(e.get("text", "")).contains(text))


func tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	await physics_frame
	Input.action_release(action)
	await physics_frame


## Starts a night as a post-mortem's "Send the next reporter" would, and plays it through: taps A
## every few frames (or Menu once, at `skip_at` frames) until the night is running.
func night(reporter_before: int, history: Array, skip_at := -1, dispatches := [], watched := false) -> Node:
	gs.reset_all()
	gs.tutorial_seen = true
	gs.meta.reporter = reporter_before
	gs.meta.history = history
	gs.meta.dispatches = dispatches
	gs.force_seed = 4242
	gs.pending = "night"
	gs.intro_due = true
	paused = false
	var main = load("res://scenes/main.tscn").instantiate()
	main._intro_watched = watched
	root.add_child(main)
	for i in 60 * 400:
		await physics_frame
		if main._started:
			break
		if i == skip_at:
			await tap("pause")
		elif i % 20 == 0 and skip_at < 0:
			await tap("interact")
	return main


func _initialize() -> void:
	gs = root.get_node("GameState")
	INTRO = load("res://scripts/intro.gd")
	INTRO.forced = true

	# ---- the lines: every intro line is in the table, and the Fellowship never says a name
	var table: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/lines.json")).lines
	var intro_lines := table.filter(func(l) -> bool: return str(l.id).begins_with("intro."))
	check(intro_lines.size() >= 38, "the intro's lines are in the line table (%d)" % intro_lines.size())
	var fellowship := intro_lines.filter(func(l) -> bool: return str(l.speaker) in ["gatekeeper", "radio"])
	check(fellowship.all(func(l) -> bool: return not str(l.text).contains("{name}") and not str(l.text).contains("{prev_name}")),
		"the gate and the radio never say a reporter's name")
	check(fellowship.any(func(l) -> bool: return str(l.text).contains("{n}")), "the gate gives the reporter a number")
	var lore = load("res://scripts/lore.gd")
	var letter: String = lore.FILES.nell_letter.text
	check(INTRO.LETTER.all(func(t) -> bool: return letter.contains(t)), "every line the opening reads is in Nell's letter")

	# ---- who gets which version
	gs.reset_all()
	gs.meta.reporter = 1
	check(INTRO.version_for(true, false, false, false) == "full", "the first reporter gets the whole intro")
	gs.meta.reporter = 3
	check(INTRO.version_for(true, false, false, false) == "short", "a later reporter gets the short one")
	gs.settings.intro = 2
	check(INTRO.version_for(true, false, false, false) == "full", "Settings > Intro: Full gives everyone the whole one")
	gs.settings.intro = 0
	check(INTRO.version_for(true, false, false, false) == "", "Settings > Intro: Off turns it off")
	gs.settings.intro = 1
	check(INTRO.version_for(true, true, false, false) == "", "a loaded night gets none")
	check(INTRO.version_for(true, false, true, false) == "", "The last edition gets none")
	check(INTRO.version_for(true, false, false, true) == "", "a night after the story ran gets none")
	gs.mode = "long_night"
	check(INTRO.version_for(true, false, false, false) == "", "an endgame mode gets none")
	gs.mode = "story"
	INTRO.forced = false
	check(INTRO.version_for(true, false, false, false) == "", "a night a test starts gets none")
	INTRO.forced = true

	# ---- the whole intro, moved on with A
	var main = await night(0, [])
	check(main._started, "after the whole intro, the night starts")
	var intro_shots: Array = _last_shots
	for s in ["letter", "newsroom_wide", "frank", "reporter", "corkboard", "wire_room", "road_follow", "guardrail", "road_sign", "gate_wide", "member", "gate_book", "gate_walk"]:
		check(intro_shots.has(s), "the whole intro shows the %s shot" % s)
	check(said("Someone who will look in the cellars."), "Nell's letter is read out")
	check(_keys.keys() == ["newsroom_wide"] and int(_keys.newsroom_wide) > 0, "typing is heard while the whole newsroom shows and in no other shot (%s)" % str(_keys))
	check(said("%s. Sit. You've read it?" % gs.reporter_name()), "Frank calls the reporter by name")
	check(said("Find Tom Garrow. Find out what Perennial is doing."), "Frank gives the mission")
	check(said("THE COURIER  PRESS"), "the press pass comes up in the newsroom")
	check(said("Quiet Hour Tonic. One spoonful before bed."), "the radio sells the tonic on the road")
	check(said("VISITORS AT THE GATE.") and said("W. Penn, Atlas City Courier"), "the gate book opens on Walter Penn")
	check(said("\"Thank you. Number 1.\""), "the gate gives the number, not the name")
	check(main.get_viewport().get_camera_3d() != null and not main.has_node("Intro"), "the intro is gone and a room's camera has the screen")
	check(gs.clock_time() == "11:52 P.M.", "the night opens at 11:52 (%s)" % gs.clock_time())
	check(main._room == "Foyer", "the night opens in the Foyer (%s)" % main._room)
	check(_drive_frames > 10 and _worst_skid < 3.0, "the car points where it's going (%.1f degrees off at worst, over %d frames)" % [_worst_skid, _drive_frames])
	check(_lantern_near > 0.45, "the gate's lantern hangs clear of the member's head (%.2f m)" % _lantern_near)
	main.queue_free()
	await physics_frame

	# ---- every line types itself out, however long a frame takes, and a press finishes it first
	var hud = main_for_typing()
	await physics_frame
	hud.show_message("Find Tom Garrow. Find out what Perennial is doing. Come back.", 0.0, "editor")
	hud.type_out()
	hud._process(2.0)
	check(hud._message.visible_characters >= 0 and hud._message.visible_characters < 10, "a frame of two seconds doesn't put the whole line up (%d letters)" % hud._message.visible_characters)
	for i in 200:
		hud._process(0.016)
	check(hud._message.visible_characters == -1, "it types to the end by itself")
	hud.type_out()
	hud._process(0.016)
	check(hud.finish_typing() and hud._message.visible_characters == -1, "a press puts the rest of it up")
	check(not hud.finish_typing(), "and the next one moves on")
	hud.queue_free()

	# ---- the short one, for the third reporter
	var hist := [{"reporter": 1, "cause": "caught", "rooms": ["Chapel"]}, {"reporter": 2, "cause": "caught", "rooms": ["Infirmary"]}]
	main = await night(2, hist, -1, [{"reporter": 2, "text": "THE CHAPEL BELL RINGS ON ITS OWN."}])
	check(main._started, "after the short intro, the night starts")
	check(not _last_shots.has("letter") and not _last_shots.has("road_follow"), "the short intro skips the letter and the road")
	check(_last_shots.has("frank") and _last_shots.has("gate_book"), "the short intro has Frank and the gate")
	check(said("%s didn't come back." % gs.reporter_name(2)), "Frank names the last reporter")
	check(said("Neither did the others."), "from the third reporter, Frank says the others didn't either")
	check(said("Good evening. Number 3."), "the gate knows the number")
	check(main._intro_briefed, "what the others sent was read in the newsroom")
	main.queue_free()
	await physics_frame

	# ---- Menu skips it
	var t0 := Time.get_ticks_msec()
	main = await night(0, [], 30)
	check(main._started and main.intro_skipped, "Menu skips the intro and the night starts")
	check(not said("Find Tom Garrow."), "a skipped intro says no more")
	check(main._room == "Foyer", "a skipped intro still opens in the Foyer")
	print("skipped night started in %d ms" % (Time.get_ticks_msec() - t0))
	main.queue_free()
	await physics_frame

	# ---- just watched from the title (Watch the intro, then New Game): not again
	_last_shots = []
	main = await night(0, [], 30, [], true)
	check(main._started and _last_shots.is_empty(), "New Game after Watch the intro goes straight to the front door (%s)" % str(_last_shots))
	main.queue_free()
	await physics_frame

	INTRO.forced = false
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


# The intro frees itself; what it showed is kept here as it goes
var _last_shots: Array = []
var _last_skipped := false
var _keys := {}
# How far the car's nose was off the way it moved, at worst, and how near the lantern came to the
# member's head
var _worst_skid := 0.0
var _drive_frames := 0
var _car_was := Vector3.INF
var _lantern_near := INF

func _process(_delta: float) -> bool:
	var intro = root.find_child("Intro", true, false)
	if intro:
		_last_shots = intro.shots.duplicate()
		_last_skipped = intro.skipped
		_keys = intro.keys_heard.duplicate()
		if is_instance_valid(intro._car):
			var went: Vector3 = intro._car.global_position - _car_was
			# A jump of more than a metre is a cut to another stretch of road
			if _car_was != Vector3.INF and went.length() > 0.005 and went.length() < 1.0:
				_drive_frames += 1
				_worst_skid = maxf(_worst_skid, rad_to_deg((-intro._car.global_basis.z).angle_to(went)))
			_car_was = intro._car.global_position
		var lamp: Node3D = intro.find_child("Lantern", true, false)
		if lamp and is_instance_valid(intro._member):
			_lantern_near = minf(_lantern_near, lamp.global_position.distance_to(intro._member.head_node.global_position))
	return false

extends Node3D
## The opening (story spec "cold open", and the intro Jaime asked for in December 2026): Nell
## Garrow's letter, the Courier's newsroom, the Lisle road and the gate. It plays before the night
## is built, on its own sets far from the compound, with its own camera.
##
## Two versions. The first reporter gets the whole of it (about two and a half minutes): the
## letter, Frank Dunleavy's briefing, the drive and the gate. Every reporter after gets the short
## one (about thirty seconds): Frank, what the others sent, the gate. Settings > Intro can make it
## always the whole one, or turn it off. The endgame modes, The last edition, nights after the
## story ran and loaded nights never get one.
##
## Controls: the action button (A) moves the talk on, and cuts a timed shot short. Menu (Start, Esc)
## skips the rest. Every word comes from the line table (data/story/lines.json, intro.*), but for
## the letter, which is Nell's own (lore.gd, nell_letter), and the press pass and gate book, which
## main.gd and lore.gd already write. The Fellowship says numbers, never names.

const D := preload("res://scripts/dressing.gd")
const P := preload("res://scripts/props.gd")
const MODEL := preload("res://scripts/character_model.gd")
const LORE := preload("res://scripts/lore.gd")
const STORY := preload("res://scripts/story_events.gd")

## Where the sets stand: far from the compound, so none of it is ever in a room's shot.
const ORIGIN := Vector3(-400, 0, -400)
const ROAD := Vector3(60, 0, 0)     # from ORIGIN
const GATE := Vector3(140, 0, 0)    # from ORIGIN
const LANE := 1.25                  # the middle of the right-hand lane

## The lines of Nell's letter the opening reads out, in order. Each is part of the letter itself.
const LETTER := [
	"My brother Tom went up to the Fellowship of the Quiet Hour in August.",
	"The last letter came on September 5. Since then, nothing.",
	"I have heard the Courier sent someone up there years ago and never ran the story.",
	"I am asking you to send someone again. Please. Someone who will look in the cellars.",
	"Nell Garrow, Lisle",
]

## Tests start nights from code; the intro stays out of their way unless a test asks for it.
static var forced := false

var main: Node3D
var hud: CanvasLayer
var version := "full"   # "full" or "short"
var skipped := false
var briefed := false    # the short version showed what the earlier reporters sent
var shots: Array = []   # the name of every shot shown, in order (tests and the stills tool read it)
var n := 1              # tonight's reporter

var _cam: Camera3D
var _story: Node
var _reporter: Node3D
var _frank: Node3D
var _member: Node3D
var _car: Node3D
var _gate_l: Node3D
var _gate_r: Node3D
var _walk := 0.0
var _stepping: Array = []   # [model, from, to, seconds, t]
var _driving := {}          # {"from": Vector3, "to": Vector3, "seconds": float, "t": float}


## Which version tonight gets: "full", "short" or "" for none. `asked` is false when the night
## didn't start from the title or a post-mortem (a test, say).
static func version_for(asked: bool, loaded: bool, last: bool, awake: bool) -> String:
	if not forced and (not asked or Engine.get_main_loop().get_script() != null):
		return ""
	if loaded or last or awake or GameState.mode != "story":
		return ""
	var setting := int(GameState.settings.get("intro", 1))
	if setting <= 0:
		return ""
	if setting >= 2 or int(GameState.meta.reporter) <= 1:
		return "full"
	return "short"


## Plays the intro and frees it. Ends on a black screen.
func play() -> void:
	n = maxi(1, int(GameState.meta.reporter))
	_a_down = Input.is_action_pressed("interact")   # the press that started the night isn't one
	_menu_down = Input.is_action_pressed("pause")
	_story = STORY.new()
	_story.load_data()
	_build()
	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.far = 160.0
	add_child(_cam)
	_cam.make_current()
	PlayLog.note("Intro: %s version" % version)
	if version == "full":
		await _letter()
		await _newsroom_full()
		await _road()
		await _gate_full()
	else:
		await _newsroom_short()
		await _gate_short()
	hud.show_message("")
	hud.set_prompt("")
	hud.hide_card(0.0, 0.01)
	hud.set_black(true)
	if skipped:
		PlayLog.note("Intro: skipped")
	_cam.current = false
	_story.free()


# ---------------------------------------------------------------- the beats

func _letter() -> void:
	if skipped:
		return
	hud.set_black(true)
	_shot("letter", Vector3(0.15, 1.45, -1.25), Vector3(0.15, 0.76, -1.52))
	Sfx.play("typewriter", -6.0)
	await _wait(1.2)
	hud.fade(0.0, 1.4)
	Sfx.play("tick", -4.0)   # the lamp's switch
	for line in LETTER:
		await _say(line, true)
		if skipped:
			return
	hud.fade(1.0, 0.8)
	await _wait(0.9)
	hud.show_card("P.M.")
	await _wait(2.4)
	hud.hide_card(0.0, 0.6)
	await _wait(0.7)


func _newsroom_full() -> void:
	if skipped:
		return
	_shot("newsroom_wide", Vector3(1.6, 2.4, 3.2), Vector3(-0.2, 1.0, -1.6))
	hud.fade(0.0, 1.0)
	hud.show_caption(_line("intro.newsroom.caption"), 3.5)
	_step(_reporter, ORIGIN + Vector3(-0.6, 0, 1.6), ORIGIN + Vector3(0.1, 0, -0.55), 3.0)
	await _wait(3.6)
	_finish_steps()
	_reporter.rotation.y = 0.0
	_on_frank()
	await _say(_line("intro.newsroom.sit"))
	_on_reporter()
	await _say(_line("intro.newsroom.letter"))
	_on_frank()
	await _say(_line("intro.newsroom.job"))
	await _say(_line("intro.newsroom.fellowship"))
	await _say(_line("intro.newsroom.founder"))
	await _say(_line("intro.newsroom.perennial"))
	_shot("corkboard", Vector3(2.35, 1.62, -2.2), Vector3(2.86, 1.58, -3.95))
	await _say(_line("intro.newsroom.penn"))
	await _say(_line("intro.newsroom.river"))
	_on_reporter()
	await _say(_line("intro.newsroom.why_now"))
	_on_frank()
	await _say(_line("intro.newsroom.open_evening"))
	await _say(_line("intro.newsroom.called"))
	_shot("wire_room", Vector3(-1.6, 1.6, -0.8), Vector3(-4.0, 1.0, -3.0))
	await _say(_line("intro.newsroom.wire"))
	await _say(_line("intro.newsroom.type"))
	await _say(_line("intro.newsroom.carrying"))
	_on_frank()
	await _say(_line("intro.newsroom.mission"))
	await _press_pass()
	await _say(_line("intro.newsroom.files"))
	_shot("frank_close", Vector3(0.05, 1.62, -1.35), Vector3(0.0, 1.62, -2.3))
	await _say(_line("intro.newsroom.come_back"))
	await _fade_out()


func _newsroom_short() -> void:
	if skipped:
		return
	_reporter.global_position = ORIGIN + Vector3(0.1, 0, -0.55)
	_shot("newsroom_wide", Vector3(1.6, 2.4, 3.2), Vector3(-0.2, 1.0, -1.6))
	hud.set_black(true)
	hud.fade(0.0, 0.8)
	hud.show_caption(_line("intro.newsroom.caption"), 3.0)
	await _wait(2.0)
	_on_frank()
	await _say(_line("intro.newsroom.short.gone"))
	var others := _line("intro.newsroom.short.others")
	if others != "":
		await _say(others)
	await _say(_line("intro.newsroom.short.read"))
	if not skipped and main and main.has_method("briefing_choice") and not GameState.briefing().is_empty():
		hud.show_message("")
		hud.set_prompt("")
		await main.briefing_choice("Go on")
		briefed = true
	_on_frank()
	await _say(_line("intro.newsroom.short.wire"))
	_shot("frank_close", Vector3(0.05, 1.62, -1.35), Vector3(0.0, 1.62, -2.3))
	await _say(_line("intro.newsroom.come_back"))
	await _fade_out()


func _road() -> void:
	if skipped:
		return
	var r := ORIGIN + ROAD
	_drive(r + Vector3(LANE, 0, 6), r + Vector3(LANE, 0, -20), 17.0)
	_follow_car = true
	hud.fade(0.0, 1.2)
	hud.show_caption(_line("intro.road.caption"), 3.5)
	shots.append("road_follow")
	await _wait(4.0)
	for id in ["intro.road.radio.sleep", "intro.road.radio.spoonful", "intro.road.radio.since"]:
		hud.show_message("")   # one radio line at a time
		hud.show_message(_line(id), 4.2)
		await _wait(4.4)
		if skipped:
			return
	# The guardrail: a newer stretch where a car went through, years ago
	_follow_car = false
	_shot("guardrail", r + Vector3(-2.6, 0.7, -38.0), r + Vector3(0.0, 0.8, -29.0))
	_drive(r + Vector3(LANE, 0, -14), r + Vector3(LANE, 0, -50), 7.0)
	hud.show_message("")
	hud.show_message(_line("intro.road.radio.write"), 4.0)
	await _wait(4.2)
	hud.show_message("")
	# Square on to the board and close, so all four lines can be read
	_shot("road_sign", r + Vector3(3.0, 1.5, -57.9), r + Vector3(3.75, 1.72, -63.0), 40.0)
	_drive(r + Vector3(LANE, 0, -44), r + Vector3(LANE, 0, -76), 6.0)
	await _wait(1.6)
	hud.show_caption(_line("intro.road.sign"), 4.0)
	await _wait(4.4)
	await _fade_out()
	_driving = {}


func _gate_full() -> void:
	if skipped:
		return
	await _arrive_at_gate()
	_on_member()
	await _say(_line("intro.gate.evening"))
	await _say(_line("intro.gate.sign"))
	await _gate_book()
	_on_member()
	await _say(_line("intro.gate.number"))
	await _say(_line("intro.gate.straight_up"))
	await _say(_line("intro.gate.cup"))
	await _walk_in()


func _gate_short() -> void:
	if skipped:
		return
	await _arrive_at_gate()
	_on_member()
	await _say(_line("intro.gate.short.evening"))
	await _gate_book()
	_on_member()
	await _say(_line(["intro.gate.short.welcome.place", "intro.gate.short.welcome.again",
		"intro.gate.short.welcome.better"][n % 3]))
	await _say(_line("intro.gate.short.doors"))
	await _walk_in()


func _arrive_at_gate() -> void:
	var g := ORIGIN + GATE
	_driving = {}
	_car.position = g + Vector3(-3.6, 0, 8.5)
	_car.rotation.y = 0.3
	_reporter.position = g + Vector3(-1.2, 0, 6.0)
	_reporter.rotation.y = 0.0
	_shot("gate_wide", g + Vector3(-3.4, 1.9, 10.5), g + Vector3(0.6, 1.4, 0.0))
	hud.set_black(true)
	hud.fade(0.0, 1.0)
	hud.show_caption(_line("intro.gate.caption"), 3.5)
	_step(_reporter, g + Vector3(-1.2, 0, 6.0), g + Vector3(1.0, 0, 2.2), 3.2)
	await _wait(3.8)
	_finish_steps()
	_reporter.rotation.y = atan2(-(2.55 - 1.0), -(0.75 - 2.2))   # turned to the member


func _gate_book() -> void:
	if skipped:
		return
	var g := ORIGIN + GATE
	_shot("gate_book", g + Vector3(1.75, 1.75, 2.0), g + Vector3(1.75, 1.0, 1.25))
	hud.show_message("")
	hud.set_prompt("")
	var lore := LORE.new()
	var book: Array = lore._gate().split("\n")
	lore.free()
	if book.size() > 7:
		book = book.slice(0, 2) + book.slice(-5)   # the page holds the first visitor and the latest
	Sfx.play("paper", -4.0)
	hud.fade(0.55, 0.3)
	hud.show_card("\n".join(book))
	await _wait(0.4)
	await _press()
	hud.hide_card(0.0, 0.25)
	hud.fade(0.0, 0.3)


func _walk_in() -> void:
	if skipped:
		return
	var g := ORIGIN + GATE
	_shot("gate_walk", g + Vector3(0.6, 1.5, 6.5), g + Vector3(0.0, 1.6, -8.0))
	_step(_reporter, _reporter.position, g + Vector3(0.0, 0, -14.0), 6.5)
	await _wait(4.2)
	# The gate shuts behind them
	Sfx.play("chain", -2.0)
	var t := create_tween().set_parallel()
	t.tween_property(_gate_l, "rotation:y", 0.0, 1.2)
	t.tween_property(_gate_r, "rotation:y", 0.0, 1.2)
	await _wait(1.3)
	Sfx.play("steel_door", -2.0)
	await _fade_out(1.2)


func _press_pass() -> void:
	if skipped or main == null:
		return
	hud.show_message("")
	hud.set_prompt("")
	Sfx.play("paper", -4.0)
	hud.fade(0.75, 0.25)
	hud.show_card(main._night_intro_text())
	await _wait(0.4)
	await _press()
	hud.hide_card(0.0, 0.3)
	hud.fade(0.0, 0.3)


# ---------------------------------------------------------------- shots and waits

var _follow_car := false
const NEWSROOM_SHOTS := ["letter", "newsroom_wide", "corkboard", "wire_room", "frank_close", "frank", "reporter"]

func _shot(name: String, at: Vector3, look: Vector3, fov := 52.0) -> void:
	shots.append(name)
	var o := ORIGIN if name in NEWSROOM_SHOTS else Vector3.ZERO   # the newsroom's shots are given in its own space
	_cam.fov = fov
	_cam.global_position = at + o
	_cam.look_at(look + o, Vector3.UP)


func _on_frank() -> void:
	if shots.is_empty() or shots[-1] != "frank":
		_shot("frank", Vector3(0.55, 1.55, -0.2), Vector3(-0.05, 1.45, -2.3))


func _on_reporter() -> void:
	var p := _reporter.global_position - ORIGIN
	_shot("reporter", Vector3(-0.55, 1.7, -2.0), Vector3(p.x, 1.45, p.z))


func _on_member() -> void:
	var g := ORIGIN + GATE
	if shots.is_empty() or shots[-1] != "member":
		shots.append("member")
		_cam.fov = 48.0
		_cam.global_position = g + Vector3(3.0, 1.7, 3.6)
		_cam.look_at(g + Vector3(1.9, 1.4, 1.2), Vector3.UP)


## The next line of the line table, filled in for tonight.
func _line(id: String) -> String:
	return _story.line(id) if _story else ""


## Shows a line and waits for a fresh press of the action button (or Menu, which skips).
func _say(text: String, letter := false) -> void:
	if skipped or text == "":
		return
	hud.show_message(text, 0.0)
	if letter:
		hud.show_caption(text, 0.0)   # Nell's own words, typed out in brass
	hud.set_prompt("[{interact}] Continue    [{pause}] Skip")
	await _press()
	hud.show_message("")
	hud.set_prompt("")


func _press() -> void:
	_taken = _pressed_at   # a press from before the line came up doesn't count
	while not skipped:
		await get_tree().process_frame
		_check_skip()
		if _take_press():
			Sfx.play("ui_move", -10.0)
			return


## Waits a timed shot out; the action button cuts it short.
func _wait(seconds: float) -> void:
	var t := 0.0
	await get_tree().process_frame
	while t < seconds and not skipped:
		await get_tree().process_frame
		t += get_process_delta_time()
		_check_skip()
		if _take_press():
			return


## The buttons are read in _process as presses (down this frame, up the last), so a press is never
## missed or counted twice, whenever the waits look.
var _a_down := false
var _menu_down := false
var _pressed_at := 0    # process frame of the last fresh press of the action button
var _taken := 0         # the last press a wait used
var _menu_at := 0       # process frame of the last fresh press of Menu

func _take_press() -> bool:
	if _pressed_at > _taken:
		_taken = _pressed_at
		return true
	return false


func _check_skip() -> void:
	if not skipped and _menu_at > 0:
		skipped = true
		Sfx.play("ui_back", -6.0)


func _fade_out(seconds := 0.8) -> void:
	if skipped:
		return
	hud.show_message("")
	hud.fade(1.0, seconds)
	var t := 0.0
	while t < seconds + 0.1:
		await get_tree().process_frame
		t += get_process_delta_time()


func _step(m: Node3D, from: Vector3, to: Vector3, seconds: float) -> void:
	_stepping = _stepping.filter(func(s) -> bool: return s[0] != m)
	m.position = from
	var dir := (to - from)
	dir.y = 0.0
	if dir.length() > 0.01:
		m.rotation.y = atan2(-dir.x, -dir.z)   # people face -z
	_stepping.append([m, from, to, seconds, 0.0, 0.0])


## Puts everyone who was walking where they were going (a press can cut a walk's shot short).
func _finish_steps() -> void:
	for s in _stepping:
		(s[0] as Node3D).position = s[2]
		s[0].animate(s[5], false, false, 0.1)
	_stepping.clear()


func _drive(from: Vector3, to: Vector3, seconds: float) -> void:
	_driving = {"from": from, "to": to, "seconds": seconds, "t": 0.0}
	# It points where it is going (it was left turned the way it parks at the gate)
	_car.rotation.y = atan2(from.x - to.x, from.z - to.z)


func _process(delta: float) -> void:
	var a := Input.is_action_pressed("interact")
	if a and not _a_down:
		_pressed_at = Engine.get_process_frames()
	_a_down = a
	var menu := Input.is_action_pressed("pause")
	if menu and not _menu_down:
		_menu_at = Engine.get_process_frames()
	_menu_down = menu
	_walk += delta * 7.0
	for s in _stepping.duplicate():
		s[4] += delta
		var k: float = clampf(s[4] / s[3], 0.0, 1.0)
		var m: Node3D = s[0]
		m.position = (s[1] as Vector3).lerp(s[2], k)
		# The stride keeps pace with the ground covered
		s[5] += delta * ((s[2] as Vector3) - (s[1] as Vector3)).length() / maxf(0.1, s[3]) * m.stride_rate()
		m.animate(s[5], k < 1.0, false, delta)
		if k >= 1.0:
			_stepping.erase(s)
	if not _driving.is_empty() and _car:
		_driving.t += delta
		var k: float = clampf(_driving.t / _driving.seconds, 0.0, 1.0)
		_car.position = (_driving.from as Vector3).lerp(_driving.to, k)
		for w in _car.get_meta("wheels", []):
			(w as Node3D).rotate_object_local(Vector3.UP, -delta * 9.0)
		if _follow_car and _cam:
			_cam.global_position = _car.position + Vector3(-1.6, 2.2, 6.2)
			_cam.look_at(_car.position + Vector3(0.4, 0.9, -6.0), Vector3.UP)


# ---------------------------------------------------------------- the sets

func _build() -> void:
	var room := Node3D.new()
	room.name = "Newsroom"
	room.position = ORIGIN
	add_child(room)
	_build_newsroom(room)
	var road := Node3D.new()
	road.name = "Road"
	road.position = ORIGIN + ROAD
	add_child(road)
	_build_road(road)
	var gate := Node3D.new()
	gate.name = "Gate"
	gate.position = ORIGIN + GATE
	add_child(gate)
	_build_gate(gate)
	_car = _build_car()
	add_child(_car)
	_car.position = ORIGIN + GATE + Vector3(-3.6, 0, 8.5)
	_car.rotation.y = 0.3


func _build_newsroom(r: Node3D) -> void:
	# The room: 10 by 8, under fluorescent tubes. A working paper, painted and swept: nothing in
	# here is cracked, stained or peeling. That is for the compound.
	D.box(r, Vector3(10, 0.1, 8), Vector3(0, -0.05, 0), D.mat("floor_office", Vector2(2, 2)))
	D.box(r, Vector3(10, 0.1, 8), Vector3(0, 3.25, 0), D.mat("ceil_office", Vector2(2, 2)))
	var wall := D.mat("wall_office", Vector2(2, 3.2))
	D.box(r, Vector3(10, 3.2, 0.1), Vector3(0, 1.6, -4.05), wall)
	D.box(r, Vector3(10, 3.2, 0.1), Vector3(0, 1.6, 4.05), wall)
	D.box(r, Vector3(0.1, 3.2, 8), Vector3(-5.05, 1.6, 0), wall)
	D.box(r, Vector3(0.1, 3.2, 8), Vector3(5.05, 1.6, 0), wall)
	P.sign(r, Vector3(-0.2, 2.52, -3.97), "sign_courier", 0.51, Vector3(0, 0, 1))
	D.box(r, Vector3(3.46, 0.57, 0.02), Vector3(-0.2, 2.52, -3.99), D.mat("wood_dark"))
	_office_things(r)
	# Frank's desk, the letter under his lamp
	P.desk(r, Vector3(0, 0, -1.6), Vector3(1.7, 0.76, 0.85), "wood", Vector3(0, 0, -1))
	P.papers(r, Vector3(0.15, 0.76, -1.52), 0.12, "note")
	P.papers(r, Vector3(-0.55, 0.76, -1.75), -0.3, "newspaper")
	P.mug(r, Vector3(0.62, 0.76, -1.4))
	var lamp := Vector3(-0.45, 0.76, -1.45)
	D.cyl(r, 0.08, 0.03, lamp + Vector3(0, 0.015, 0), D.mat("brass"), 6)
	D.cyl(r, 0.012, 0.36, lamp + Vector3(0, 0.2, 0), D.mat("brass"), 6)
	D.cyl(r, 0.13, 0.12, lamp + Vector3(0.08, 0.42, 0), D.flat(Color(0.12, 0.35, 0.18), 0.3), 6, 0.05)
	var spot := SpotLight3D.new()
	spot.position = lamp + Vector3(0.12, 0.42, -0.02)
	spot.rotation = Vector3(-PI / 2 + 0.2, 0.6, 0)
	spot.light_color = Color(1.0, 0.82, 0.55)
	spot.light_energy = 3.0
	spot.spot_range = 2.5
	spot.spot_angle = 50.0
	r.add_child(spot)
	spot.look_at(r.global_position + Vector3(0.15, 0.76, -1.52), Vector3.FORWARD)
	var chair := Node3D.new()
	chair.position = Vector3(0, 0, -2.45)
	r.add_child(chair)
	P.chair(chair)
	# The rest of the desks: a typewriter, copy, a lamp and a telephone on each, a chair behind it
	for x in [-3.0, 3.0]:
		for z in [0.6, 2.4]:
			P.desk(r, Vector3(x, 0, z), Vector3(1.4, 0.76, 0.8), "wood", Vector3(0, 0, -1))
			P.typewriter(r, Vector3(x, 0.76, z), Vector3(0, 0, 1))
			P.papers(r, Vector3(x + 0.5, 0.76, z + 0.1), 0.4)
			P.papers(r, Vector3(x + 0.46, 0.775, z - 0.12), -0.2, "newspapers")
			_telephone(r, Vector3(x - 0.5, 0.76, z - 0.12))
			var seat := Node3D.new()
			seat.position = Vector3(x, 0, z + 0.82)
			r.add_child(seat)
			P.chair(seat)
	_corkboard(r, Vector3(2.9, 1.58, -3.98))
	# The wire room behind glass, the machine that the compound's line prints on
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.70, 0.72, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	D.box(r, Vector3(2.4, 2.1, 0.03), Vector3(-3.8, 1.95, -2.0), glass)
	D.box(r, Vector3(2.5, 0.9, 0.08), Vector3(-3.8, 0.45, -2.0), D.mat("wood_dark"))
	D.box(r, Vector3(0.08, 3.0, 0.1), Vector3(-2.6, 1.5, -2.0), D.mat("wood_dark"))
	D.box(r, Vector3(2.5, 0.1, 0.1), Vector3(-3.8, 3.0, -2.0), D.mat("wood_dark"))
	P.table(r, Vector3(-3.9, 0, -3.2), Vector3(1.2, 0.75, 0.6))
	P.telex(r, Vector3(-3.9, 0.75, -3.2), Vector3(0, 0, 1))
	P.W.plate(r, Vector3(-3.8, 2.62, -1.96), Vector3(0, 0, 1), ["WIRE ROOM"], 0.024, "enamel")
	var wire := OmniLight3D.new()
	wire.position = Vector3(-3.8, 2.2, -3.0)
	wire.light_color = Color(0.75, 0.95, 0.80)
	wire.light_energy = 0.9
	wire.omni_range = 3.0
	r.add_child(wire)
	# The tubes
	for x in [-2.5, 2.5]:
		P.fluoro(r, Vector3(x, 3.17, 0.5), true)
		var l := OmniLight3D.new()
		l.position = Vector3(x, 2.8, 0.5)
		l.light_color = Color(0.96, 0.97, 0.90)
		l.light_energy = 1.35
		l.omni_range = 7.5
		r.add_child(l)
	var key := OmniLight3D.new()
	key.position = Vector3(0.3, 2.2, -0.6)
	key.light_color = Color(1.0, 0.88, 0.70)
	key.light_energy = 0.9
	key.omni_range = 4.5
	r.add_child(key)
	# Frank, and tonight's reporter
	_frank = MODEL.new()
	_frank.build_kind("editor", "frank")
	_frank.position = Vector3(0, 0, -2.3)
	_frank.rotation.y = PI
	r.add_child(_frank)
	_reporter = MODEL.new()
	_reporter.build_reporter(maxi(1, int(GameState.meta.reporter)))
	_reporter.position = Vector3(0.1, 0, -0.55)
	add_child(_reporter)
	_reporter.global_position = ORIGIN + Vector3(0.1, 0, -0.55)


## What a town newspaper keeps along its walls: files, bound volumes, the coats, the clock, and the
## street outside the windows.
func _office_things(r: Node3D) -> void:
	# Night windows on the street side: Front Street's lit shops through half-drawn blinds
	var night := D.flat(Color(0.05, 0.07, 0.14), 0.5)
	var wood := D.mat("wood_dark")
	var slat := D.flat(Color(0.74, 0.71, 0.60))
	for z in [-2.0, 1.0]:
		D.box(r, Vector3(0.04, 1.3, 1.6), Vector3(4.99, 1.75, z), night)
		D.box(r, Vector3(0.05, 0.42, 1.6), Vector3(4.985, 1.32, z), D.flat(Color(0.07, 0.07, 0.09)))   # the roofs across the way
		for w: Array in [[-0.5, 1.36, Color(1.0, 0.78, 0.42)], [-0.12, 1.26, Color(1.0, 0.70, 0.36)], [0.46, 1.38, Color(0.85, 0.90, 0.70)]]:
			D.box(r, Vector3(0.05, 0.14, 0.18), Vector3(4.98, w[1], z + w[0]), D.flat(w[2], 0.9))
		for y in [1.06, 2.44]:
			D.box(r, Vector3(0.10, 0.09, 1.82), Vector3(4.96, y, z), wood)
		for s in [-0.86, 0.0, 0.86]:
			D.box(r, Vector3(0.08, 1.4, 0.07 if s != 0.0 else 0.04), Vector3(4.965, 1.75, z + s), wood)
		for i in 9:
			D.box(r, Vector3(0.05, 0.012, 1.56), Vector3(4.93, 2.36 - i * 0.06, z), slat, Vector3(0, 0, 0.5))
	# The clock, and it goes: a quarter to eleven, near enough
	var face := Vector3(4.92, 2.72, -0.5)
	D.cyl(r, 0.23, 0.05, face, D.mat("wood_dark"), 12, -1.0, Vector3(0, 0, PI / 2))
	D.cyl(r, 0.19, 0.06, face, D.flat(Color(0.90, 0.88, 0.80), 0.15), 12, -1.0, Vector3(0, 0, PI / 2))
	for hand: Array in [[TAU * (10.0 + 40.0 / 60.0) / 12.0, 0.10, 0.026], [TAU * 40.0 / 60.0, 0.15, 0.016]]:
		var way := Vector3(0, cos(hand[0]), sin(hand[0]))
		D.box(r, Vector3(0.01, hand[1], hand[2]), face + Vector3(-0.036, 0, 0) + way * hand[1] / 2.0, D.flat(Color(0.05, 0.05, 0.05)), Vector3(hand[0], 0, 0))
	# Files behind the desks, and the bound volumes over them
	for x in [-3.2, -2.55, 3.4]:
		P.filing(r, Vector3(x, 0.66, 3.7), Vector3(0.6, 1.32, 0.55), Vector3(0, 0, -1))
	P.shelves(r, Vector3(-4.78, 1.1, 1.5), Vector3(0.42, 2.2, 2.6), Vector3(1, 0, 0), "ledgers", "wood")
	P.shelves(r, Vector3(1.0, 1.1, 3.78), Vector3(2.4, 2.2, 0.42), Vector3(0, 0, -1), "ledgers", "wood")
	for i in 3:
		D.box(r, Vector3(0.42, 0.22 + 0.1 * i, 0.32), Vector3(4.55, 0.11 + 0.05 * i, 2.6 + i * 0.42), D.mat("newspapers", Vector2(0.42, 0.32)))
	# The front pages they're proud of, framed by the files
	for x in [-1.75, -0.85]:
		P.picture(r, Vector3(x, 1.8, 3.98), Vector2(0.62, 0.82), "newspaper", Vector3(0, 0, -1), "wood_dark")
	P.picture(r, Vector3(-4.98, 1.75, -0.7), Vector2(0.62, 0.82), "newspaper", Vector3(1, 0, 0), "wood_dark")
	# The coats, by the street door
	D.cyl(r, 0.03, 1.8, Vector3(4.6, 0.9, -3.5), wood, 6)
	D.cyl(r, 0.24, 0.05, Vector3(4.6, 0.03, -3.5), wood, 6)
	D.cyl(r, 0.22, 0.95, Vector3(4.6, 1.22, -3.44), D.flat(Color(0.22, 0.20, 0.17)), 6, 0.09)
	D.cyl(r, 0.13, 0.12, Vector3(4.6, 1.82, -3.5), D.flat(Color(0.28, 0.25, 0.20)), 8, 0.10)
	D.cyl(r, 0.21, 0.02, Vector3(4.6, 1.76, -3.5), D.flat(Color(0.28, 0.25, 0.20)), 8)
	# A wastebasket by Frank's desk, with a day's drafts in it
	D.cyl(r, 0.13, 0.36, Vector3(1.15, 0.18, -1.75), D.mat("steel_dark"), 8, 0.17)
	D.cyl(r, 0.13, 0.06, Vector3(1.15, 0.37, -1.75), D.mat("paper"), 5, 0.05, Vector3(0.2, 0, 0.1))


## A black desk telephone, its dial toward the typist.
func _telephone(r: Node3D, at: Vector3) -> void:
	var black := D.mat("plastic_black")
	D.box(r, Vector3(0.19, 0.08, 0.18), at + Vector3(0, 0.04, 0), black)
	D.cyl(r, 0.055, 0.02, at + Vector3(0, 0.09, 0.03), D.flat(Color(0.78, 0.76, 0.68)), 8, -1.0, Vector3(0.45, 0, 0))
	D.box(r, Vector3(0.24, 0.04, 0.05), at + Vector3(0, 0.125, -0.05), black)
	for s in [-0.1, 0.1]:
		D.box(r, Vector3(0.05, 0.05, 0.06), at + Vector3(s, 0.10, -0.05), black)


## The desk's corkboard: cork in a wooden frame, Walter Penn's staff photograph, the cuttings about
## him, and red string from pin to pin. `at` is its middle, on the wall behind Frank.
func _corkboard(r: Node3D, at: Vector3) -> void:
	const WIDE := 1.9
	const HIGH := 1.24
	D.box(r, Vector3(WIDE, HIGH, 0.03), at + Vector3(0, 0, 0.0), D.mat("cork"))
	var frame := D.mat("wood")
	for s in [-1.0, 1.0]:
		D.box(r, Vector3(WIDE + 0.14, 0.07, 0.07), at + Vector3(0, s * (HIGH / 2 + 0.02), 0.015), frame)
		D.box(r, Vector3(0.07, HIGH, 0.07), at + Vector3(s * (WIDE / 2 + 0.035), 0, 0.015), frame)
	var pins: Array[Vector3] = []
	# [picture, size, where on the board, tilt]
	for c: Array in [["photo_penn", Vector2(0.45, 0.60), Vector2(-0.62, 0.14), 0.03],
			["clip_missing", Vector2(0.40, 0.48), Vector2(-0.08, 0.30), -0.05],
			["clip_river", Vector2(0.50, 0.58), Vector2(0.55, 0.20), 0.04],
			["clip_hour", Vector2(0.44, 0.32), Vector2(-0.02, -0.36), 0.05]]:
		var size: Vector2 = c[1]
		var middle := at + Vector3(c[2].x, c[2].y, 0.022)
		D.decal(r, size, middle, D.mat(c[0], size), Vector3(0, 0, c[3]))
		pins.append(middle + Vector3(-sin(c[3]), cos(c[3]), 0) * (size.y / 2 - 0.025) + Vector3(0, 0, 0.012))
	P.W.plate(r, at + Vector3(0.62, -0.38, 0.02), Vector3(0, 0, 1), ["WHO GETS", "OUT?"], 0.0085, "card")
	pins.append(at + Vector3(0.62, -0.31, 0.034))
	var string := D.flat(Color(0.62, 0.05, 0.05))
	for pair: Array in [[0, 1], [1, 2], [1, 3], [2, 4]]:
		var a: Vector3 = pins[pair[0]]
		var b: Vector3 = pins[pair[1]]
		D.box(r, Vector3(a.distance_to(b), 0.007, 0.004), (a + b) / 2.0 + Vector3(0, 0, 0.004), string, Vector3(0, 0, atan2(b.y - a.y, b.x - a.x)))
	for i in pins.size():
		D.cyl(r, 0.014, 0.025, pins[i] + Vector3(0, 0, 0.006), D.flat([Color(0.80, 0.10, 0.08), Color(0.90, 0.75, 0.15), Color(0.10, 0.30, 0.60)][i % 3]), 6, 0.010, Vector3(PI / 2, 0, 0))


func _build_road(r: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1993
	D.box(r, Vector3(60, 0.1, 110), Vector3(0, -0.06, -40), D.mat("floor_grass", Vector2(2, 2)))
	D.box(r, Vector3(5.0, 0.04, 110), Vector3(0, 0.0, -40), D.flat(Color(0.11, 0.11, 0.12)))
	var paint := D.flat(Color(0.75, 0.66, 0.30))
	var z := 10.0
	while z > -95.0:
		D.box(r, Vector3(0.12, 0.05, 1.6), Vector3(0, 0.01, z), paint)
		z -= 4.0
	# The river, down the bank on the left
	D.box(r, Vector3(16, 0.05, 40), Vector3(-14.0, -0.5, -30), D.mat("floor_water", Vector2(2, 2), Color.WHITE, 0.2))
	D.box(r, Vector3(5, 0.8, 40), Vector3(-5.5, -0.3, -30), D.mat("floor_mud", Vector2(2, 2)), Vector3(0, 0, 0.16))
	# The guardrail along the bank, and the newer stretch where a car once went through
	for i in 16:
		var gz := -18.0 - i * 1.5
		var newer := gz < -27.0 and gz > -33.0
		var m := D.flat(Color(0.72, 0.74, 0.76)) if newer else D.flat(Color(0.33, 0.32, 0.30))
		D.box(r, Vector3(0.08, 0.6, 0.08), Vector3(-2.9, 0.3, gz), D.mat("wood_old"))
		D.box(r, Vector3(0.06, 0.25, 1.55), Vector3(-2.85, 0.55, gz - 0.75), m)
	# Pines, close and dark
	for i in 90:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(4.5, 24.0)
		if side < 0.0 and x > -20.0 and x < -4.5 and rng.randf() < 0.75:
			x = -rng.randf_range(21.0, 28.0)   # the river keeps that bank clear
		var pz := rng.randf_range(-92.0, 14.0)
		_pine(r, Vector3(x, 0, pz), rng.randf_range(4.0, 8.5))
	# The sign at the turn: one painted board on two posts that stand behind it
	var s := Vector3(3.8, 0, -63.0)
	var turn := Node3D.new()
	turn.position = s
	turn.rotation.y = -0.10   # square on to the road
	r.add_child(turn)
	for x in [-1.1, 1.1]:
		D.box(turn, Vector3(0.14, 2.75, 0.12), Vector3(x, 1.375, -0.11), D.mat("wood_old"))
	D.box(turn, Vector3(3.0, 1.773, 0.08), Vector3(0, 1.78, 0), D.flat(Color(0.10, 0.19, 0.12)))
	P.sign(turn, Vector3(0, 1.78, 0.045), "sign_lisle", 1.773, Vector3(0, 0, 1))
	# Moonlight along the road (no shadows: a few soft lights, the PlayStation way)
	for mz in [0.0, -14.0, -30.0, -46.0]:
		var m := OmniLight3D.new()
		m.position = Vector3(-1.5, 7.0, mz)
		m.light_color = Color(0.55, 0.62, 0.85)
		m.light_energy = 0.9
		m.omni_range = 16.0
		r.add_child(m)
	var moon := OmniLight3D.new()
	moon.position = s + Vector3(-1.2, 2.6, 4.2)
	moon.light_color = Color(0.86, 0.88, 0.95)
	moon.light_energy = 1.7
	moon.omni_range = 7.5
	r.add_child(moon)


func _pine(r: Node3D, at: Vector3, h: float) -> void:
	var green := D.flat(Color(0.07, 0.13, 0.09))
	D.cyl(r, 0.14, h * 0.3, at + Vector3(0, h * 0.15, 0), D.mat("wood_old"), 5)
	D.cyl(r, h * 0.26, h * 0.5, at + Vector3(0, h * 0.45, 0), green, 6, 0.0)
	D.cyl(r, h * 0.19, h * 0.42, at + Vector3(0, h * 0.72, 0), green, 6, 0.0)


func _build_gate(r: Node3D) -> void:
	D.box(r, Vector3(50, 0.1, 70), Vector3(0, -0.06, -20), D.mat("floor_grass", Vector2(2, 2)))
	D.box(r, Vector3(4.0, 0.04, 70), Vector3(0, 0.0, -20), D.mat("floor_gravel", Vector2(2, 2)))
	# The wall and the stone posts
	var stone := D.mat("wall_stairs", Vector2(2, 4))
	D.box(r, Vector3(16, 2.2, 0.5), Vector3(-10.0, 1.1, 0), stone)
	D.box(r, Vector3(16, 2.2, 0.5), Vector3(10.0, 1.1, 0), stone)
	for x in [-2.2, 2.2]:
		D.box(r, Vector3(0.8, 3.0, 0.8), Vector3(x, 1.5, 0), D.mat("stone"))
		D.box(r, Vector3(1.0, 0.2, 1.0), Vector3(x, 3.1, 0), D.mat("stone_dark"))
	# The gates: two iron leaves, open tonight (they shut behind the reporter)
	_gate_l = _gate_leaf(r, Vector3(-1.8, 0, 0), 1.0)
	_gate_r = _gate_leaf(r, Vector3(1.8, 0, 0), -1.0)
	_gate_l.rotation.y = 1.35
	_gate_r.rotation.y = -1.35
	# The lectern with the gate book, and the member's lantern on a hook
	var lec := Vector3(1.75, 0, 1.25)
	D.box(r, Vector3(0.12, 1.0, 0.12), lec + Vector3(0, 0.5, 0), D.mat("wood_dark"))
	D.box(r, Vector3(0.55, 0.06, 0.42), lec + Vector3(0, 1.02, 0), D.mat("wood_dark"), Vector3(0.25, 0, 0))
	P.book_open(r, lec + Vector3(0, 1.05, 0), 0.0)
	# The lantern hangs from an iron arm on the gatepost, over the book and clear of the member's head
	_lantern(r, Vector3(1.72, 2.2, 0.86))
	_member = MODEL.new()
	_member.build_kind("member", "gate")
	_member.position = Vector3(2.55, 0, 0.75)
	_member.rotation.y = 2.32   # turned to the visitor coming up the drive
	r.add_child(_member)
	# The compound, up the drive: the house, its lit windows, the chapel's bell tower
	var dark := D.flat(Color(0.10, 0.10, 0.12))
	var lit := D.flat(Color(1.0, 0.80, 0.50), 1.3)
	D.box(r, Vector3(26, 11, 9), Vector3(0, 5.5, -42), dark)
	D.box(r, Vector3(27, 1.2, 10), Vector3(0, 11.4, -42), D.flat(Color(0.07, 0.07, 0.08)), Vector3(0, 0, 0))
	D.box(r, Vector3(5, 18, 5), Vector3(-15.5, 9, -44), dark)
	D.cyl(r, 3.2, 5.0, Vector3(-15.5, 20.5, -44), D.flat(Color(0.07, 0.07, 0.08)), 4, 0.0, Vector3(0, PI / 4, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	for row in 3:
		for col in 9:
			if rng.randf() < 0.3:
				D.box(r, Vector3(0.9, 1.4, 0.05), Vector3(-11.0 + col * 2.75, 2.2 + row * 3.0, -37.45), lit)
	D.box(r, Vector3(3.0, 2.8, 0.05), Vector3(0, 1.4, -37.45), lit)   # the front doors, open
	var door := OmniLight3D.new()
	door.position = Vector3(0, 2.2, -36.0)
	door.light_color = Color(1.0, 0.78, 0.50)
	door.light_energy = 1.4
	door.omni_range = 9.0
	r.add_child(door)
	for i in 30:
		var x := (-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(4.0, 22.0)
		_pine(r, Vector3(x, 0, rng.randf_range(-34.0, -4.0)), rng.randf_range(4.0, 8.0))


## A lit lantern hung from an arm on the gatepost behind it. `at` is the middle of its glass.
func _lantern(r: Node3D, at: Vector3) -> void:
	var iron := D.mat("iron")
	var top := at + Vector3(0, 0.36, 0)
	D.box(r, Vector3(0.05, 0.05, top.z - 0.38), Vector3(at.x + 0.12, top.y, (top.z + 0.40) / 2.0), iron, Vector3(0, -0.24, 0))
	D.box(r, Vector3(0.12, 0.26, 0.04), Vector3(at.x + 0.18, top.y - 0.06, 0.42), iron)
	D.box(r, Vector3(0.02, 0.18, 0.02), at + Vector3(0, 0.27, 0), iron)
	D.cyl(r, 0.13, 0.09, at + Vector3(0, 0.155, 0), iron, 4, 0.03, Vector3(0, PI / 4, 0))
	D.box(r, Vector3(0.18, 0.03, 0.18), at - Vector3(0, 0.115, 0), iron)
	for x in [-0.075, 0.075]:
		for z in [-0.075, 0.075]:
			D.box(r, Vector3(0.018, 0.22, 0.018), at + Vector3(x, 0, z), iron)
	D.box(r, Vector3(0.12, 0.2, 0.12), at, D.flat(Color(1.0, 0.78, 0.45), 1.6))
	var light := OmniLight3D.new()
	light.name = "Lantern"
	light.position = at + Vector3(0, -0.02, 0.05)
	light.light_color = Color(1.0, 0.72, 0.40)
	light.light_energy = 1.7
	light.omni_range = 6.0
	r.add_child(light)


func _gate_leaf(r: Node3D, hinge: Vector3, dir: float) -> Node3D:
	var leaf := Node3D.new()
	leaf.position = hinge
	r.add_child(leaf)
	var iron := D.mat("iron")
	D.box(leaf, Vector3(1.8, 0.08, 0.06), Vector3(dir * 0.9, 0.3, 0), iron)
	D.box(leaf, Vector3(1.8, 0.08, 0.06), Vector3(dir * 0.9, 2.2, 0), iron)
	for i in 9:
		var x := dir * (0.1 + i * 0.2)
		D.box(leaf, Vector3(0.04, 2.5, 0.04), Vector3(x, 1.3, 0), iron)
		D.box(leaf, Vector3(0.07, 0.12, 0.07), Vector3(x, 2.6, 0), iron, Vector3(0, PI / 4, 0))
	return leaf


## A big, square 1980s sedan, facing -z. Its wheels are kept in meta "wheels" to turn.
func _build_car() -> Node3D:
	var car := Node3D.new()
	car.name = "Sedan"
	var paint := D.flat(Color(0.30, 0.12, 0.10))
	var chrome := D.flat(Color(0.70, 0.70, 0.72))
	var glass := D.flat(Color(0.05, 0.07, 0.10))
	D.box(car, Vector3(1.8, 0.55, 4.7), Vector3(0, 0.6, 0), paint)
	D.box(car, Vector3(1.62, 0.5, 2.3), Vector3(0, 1.12, 0.25), paint)
	D.box(car, Vector3(1.64, 0.38, 2.0), Vector3(0, 1.12, 0.25), glass)
	D.box(car, Vector3(1.4, 0.36, 2.34), Vector3(0, 1.13, 0.25), glass)   # the windscreen and the back window
	D.box(car, Vector3(1.84, 0.12, 0.12), Vector3(0, 0.42, -2.36), chrome)
	D.box(car, Vector3(1.84, 0.12, 0.12), Vector3(0, 0.42, 2.36), chrome)
	for x in [-0.6, 0.6]:
		D.box(car, Vector3(0.38, 0.16, 0.05), Vector3(x, 0.66, -2.36), D.flat(Color(1.0, 0.95, 0.80), 2.5))
		D.box(car, Vector3(0.34, 0.12, 0.05), Vector3(x, 0.66, 2.36), D.flat(Color(0.9, 0.1, 0.08), 1.5))
	var wheels: Array = []
	for x in [-0.86, 0.86]:
		for z in [-1.45, 1.45]:
			var w := Node3D.new()
			w.position = Vector3(x, 0.33, z)
			w.rotation.z = PI / 2
			car.add_child(w)
			D.cyl(w, 0.33, 0.22, Vector3.ZERO, D.flat(Color(0.05, 0.05, 0.05)), 8)
			D.cyl(w, 0.16, 0.24, Vector3.ZERO, chrome, 8)
			wheels.append(w)
	car.set_meta("wheels", wheels)
	for x in [-0.6, 0.6]:
		var h := SpotLight3D.new()
		h.position = Vector3(x, 0.66, -2.45)
		h.rotation.x = -0.12
		h.light_color = Color(1.0, 0.94, 0.78)
		h.light_energy = 4.0
		h.spot_range = 22.0
		h.spot_angle = 26.0
		car.add_child(h)
	return car

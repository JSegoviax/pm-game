extends SceneTree
## Headless test: everyone who says something has a name over the line, a mouth that goes with it,
## and the camera in close for it (scripts/voices.gd, face.gd, talk_camera.gd, tells.gd).
## Run: godot --headless --path . -s tests/test_voices.gd
var fails := 0
var gs
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

## Talk lines that say how someone is, not something they do: nothing on the screen argues with them.
const AS_THEY_ARE := ["blinked once", "blinked", "doesn't step aside", "smile stays", "smells of wet stone",
	"count to six between breaths", "hasn't let go of the rake", "just smiles at you", "more quietly this time", "asked you that already",
	"turns around slowly", "as if that answers it", "smiles as if", "thinks about it", "You didn't ask", "for what", "forgets why",
	"cap is stained", "doesn't move", "gurney", "two hollows", "holds a candle", "eyes follow you", "a beat behind", "Up close you can hear",
	"breathing in time", "The singing doesn't stop", "singing the same verse", "stops smiling"]


func _initialize() -> void:
	gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.reporter = 7
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.tutorial_seen = true
	gs.force_seed = 20261211
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(5)
	main.story.events = []
	var hud = main.hud
	var V = load("res://scripts/voices.gd")

	# --- names
	var none := []
	var wide := []
	var font: Font = ThemeDB.fallback_font
	for l in main.story.lines:
		if V.spoken(str(l.text)) and V.name_of(str(l.speaker)) == "" and str(l.speaker) not in ["notebook", "press"]:
			none.append(l.id)
	for k in V.NAMES:
		for n in ([V.NAMES[k][0], V.NAMES[k][1]] if V.NAMES[k] is Array else [V.NAMES[k]]):
			if font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > 200.0:
				wide.append(n)
	check(none.is_empty(), "every speaker in the line table has a name to show %s" % [none])
	check(wide.is_empty(), "and every name fits on a 320-wide screen %s" % [wide])
	check(V.name_of("ames") == "Man in a robe", "Brother Ames is a man in a robe until you've heard who he is")
	hud.show_message("\"Every penny is accounted for. Brother Ames is terribly thorough.\"", 2.0, "benefactor")
	check(V.name_of("ames") == "Brother Ames", "and Brother Ames once someone has said so")
	check(V.name_of("ashgrove_speakers") == "Voice on the speakers", "the founder is a voice on the speakers until you've met him")
	check(V.name_of("reporter") == gs.reporter_name(), "the reporter speaks under their own name")
	hud.show_message("\"Sit. You've read it?\"", 2.0, "editor")
	var said_color: Color = hud._message.get_theme_color("font_color")
	check(hud.speaker_text() == "Frank Dunleavy", "a spoken line has its speaker's name over it")
	# A line that only just needs a second row keeps its name clear of it
	var over := []
	for l in main.story.lines:
		if V.spoken(str(l.text)) and str(l.text).length() > 60:
			hud.show_message("")
			hud.show_message(main.story._fill(str(l.text)), 2.0, "editor")
			await process_frame
			await process_frame
			if hud._message.get_character_bounds(0).position.y + hud._message.global_position.y < hud._who.global_position.y + hud._who.size.y - 1.0:
				over.append(l.id)
	check(over.is_empty(), "and the name never lies over the words %s" % [over])
	hud.show_message("The gate opens from the other side.", 2.0, "editor")
	check(hud.speaker_text() == "" and hud._message.get_theme_color("font_color") != said_color, "the narration has no name, and a color of its own")
	hud.show_message("")

	# --- what everyone in the house has to say
	hud.unnamed.clear()
	var heard := []
	var kinds := {}
	for r in main.residents:
		if not r.can_talk() or r.talk_lines.is_empty() or r.kind == "founder":
			continue
		kinds[r.kind] = r
		r.say_line = func(t: String, who = null) -> void: heard.append([r, t, who])
		for how in [false, true, true]:
			r.state = r.State.IDLE
			r.engage(how)
			await process_frame
	var bad := []
	var asked := 0
	for h in heard:
		if V.spoken(h[1]) and V.name_of(h[2]) == "":
			bad.append(h[1])
		if h[1].begins_with(V.YOU):
			bad.append(h[1])
		asked += int(h[2] is String and h[2] == "reporter")
	check(kinds.size() >= 5 and heard.size() > 20 and bad.is_empty(), "all %d lines of %s say whose they are %s" % [heard.size(), kinds.keys(), bad])
	check(asked >= 4, "and the reporter's questions are the reporter's (%d)" % asked)

	# --- a line that says somebody does something: they do it, or it's how they are
	var T = load("res://scripts/tells.gd")
	var idle := []
	for l in main.story.lines:
		var t := str(l.text)
		if not str(l.id).begins_with("chat."):
			continue
		var told := ""
		var inside := false
		for c in t:
			if c == "\"": inside = not inside
			elif not inside: told += c
		if told.strip_edges().length() < 4:
			continue
		if not T.ACTS.any(func(a) -> bool: return t.contains(a[0])) and not AS_THEY_ARE.any(func(a) -> bool: return t.contains(a)):
			idle.append(l.id)
	check(idle.is_empty(), "every line that says someone does something has them doing it (tells.gd ACTS) %s" % [idle])

	# --- the faces
	var hall = main.story.beats.resident_by_id("hall")
	var nurse = kinds.get("nurse")
	hall.state = hall.State.IDLE
	hall.stand_up()
	var body: Node3D = hall._body
	hall.speak("\"I keep the desk and the books.\"")
	var shapes := {}
	var jaw := 0.0
	for i in 150:
		body.face.tick(1.0 / 60.0)
		shapes[body.face.shape] = true
		jaw = maxf(jaw, body.face.open)
	check(shapes.size() >= 4 and jaw > 0.3, "a line moves the mouth (%s, jaw %.2f)" % [shapes.keys(), jaw])
	for i in 200: body.face.tick(1.0 / 60.0)
	check(body.face.shape == "" and body.face.open == 0.0, "and it's shut when the line is said")
	var shut := false
	for i in 60 * 20:
		body.face.tick(1.0 / 60.0)
		shut = shut or body.face.lids > 0
	check(not shut, "a member doesn't blink in twenty seconds")
	if nurse != null:
		for i in 60 * 20:
			nurse._body.face.tick(1.0 / 60.0)
			shut = shut or nurse._body.face.lids == 2
		check(shut, "a nurse does")

	# --- the camera comes in for a talk, and goes back
	var p = main.player
	var spot: Vector3 = hall.global_position
	for t in 12:
		p.global_position = spot + Vector3(0, 0, 1.4).rotated(Vector3.UP, t * TAU / 12.0)
		if not p.test_move(p.global_transform, Vector3(0, 0, 0.01)) and main._room_at(p.global_position) == "East Hallway": break
	await frames(4)
	hall.state = hall.State.TALKING
	hud.unnamed.clear()
	main._say("\"The books balance. Remember that, when you write.\"", false, hall)
	await frames(3)
	var cam := root.get_camera_3d()
	check(main.talk_camera.on and cam == main.talk_camera.cam, "the picture cuts in close for a line")
	check(cam.global_position.distance_to(body.head_point()) < 2.2 and cam.is_position_in_frustum(body.head_point()), "with the speaker's face in it")
	var yaw: float = hall.rotation.y
	var to_you: float = absf(wrapf(atan2(-(p.global_position.x - spot.x), -(p.global_position.z - spot.z)) - yaw, -PI, PI))
	await create_timer(1.2).timeout
	var after: float = absf(wrapf(atan2(-(p.global_position.x - spot.x), -(p.global_position.z - spot.z)) - hall.rotation.y, -PI, PI))
	check(after < 0.15 or after < to_you * 0.5, "they turn round to whoever they're talking to while the game waits (%.2f -> %.2f)" % [to_you, after])
	Input.action_press("interact")
	await create_timer(0.1).timeout
	Input.action_release("interact")
	await create_timer(0.4).timeout
	check(not main.talk_camera.on and root.get_camera_3d() != cam, "and goes back to the room's camera when the talk is over")
	check(hud.unnamed.is_empty(), "no spoken line went by without a name %s" % [hud.unnamed])

	# --- what they carry goes when they turn
	check(hall._things.has("ledger"), "Brother Ames has his ledger")
	# --- and costs the Deck next to nothing: anything that moves and casts a shadow has every light
	# in the room draw its shadows again
	var heavy := []
	for r in main.residents:
		for k in r._things:
			var parts: Array = r._things[k].find_children("*", "GeometryInstance3D", true, false)
			if parts.size() > 1 or parts.any(func(v) -> bool: return v.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
				heavy.append("%s %s" % [r.resident_id, k])
	check(heavy.is_empty(), "what people hold is one mesh each and casts no shadow %s" % [heavy])
	var turning := hall.rotation.y as float
	for i in 90:
		hall._face(Vector3(0.3, 0, 1), 0.016)
	turning = hall.rotation.y
	hall._face(Vector3(0.3, 0, 1), 0.016)
	check(turning == hall.rotation.y, "and somebody who has turned to you stops turning")
	hall.start_hostile()
	await frames(4)
	check(hall._things.is_empty(), "and drops it when he turns")
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)

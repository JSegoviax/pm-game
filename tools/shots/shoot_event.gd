extends SceneTree
## The shot tool: a clip of one scripted event, as numbered frames, for review.
## Needs a screen (or a virtual one). tools/shots/shoot_events.sh wraps it and makes a contact
## sheet and a GIF from the frames:
##   godot --path . --rendering-driver opengl3 -s tools/shots/shoot_event.gd -- <event id> <out folder> [seed] [seconds]
## It starts a night on the seed, puts the reporter where the event plays, fires the event with the
## playtest command (story.debug_fire), and takes a frame every 0.2 s of game time. A resident who
## talks is answered after a short read. Erases the save, like the tests.

## Where each event plays, and what the scene needs first.
const SETUP := {
	"R01_the_threshold": {"at": "START_POS"},
	"R02_nobodys_in_a_hurry": {"at": "HALL"},
	"R03_the_count": {"at": "WELCOME", "offset": Vector3(0.8, 0.05, 1.6), "room": "Welcome Hall", "step_at": 2.2},
	"R04_the_bell_below": {"at": "RECORDS"},
	"R05_word_gets_out": {"at": "RECORDS"},
	"R06_he_stops_smiling": {"at": "HALL", "before": "R02_nobodys_in_a_hurry"},
	"R07_sister_kell_checks": {"at": "CHAPEL"},
	"R08_one_stirs": {"at": "DORM"},
	# Played as if the Infirmary had just been opened; in the Infirmary itself the reporter can be
	# caught before the clip ends
	"R09_the_founder_speaks": {"at": "CHAPEL", "ctx": {"level": 2, "why": "entered the Infirmary"}, "seconds": 24.0},
	"R10_the_gate": {"at": "STAIRS", "offset": Vector3(0, -2.35, -4.0), "face": PI},
	# The chain has just come off, from the Cold Storage side
	# The Well Shaft is a random room: "WELLHEAD" is its water, wherever it is tonight
	"L08_her_water": {"at": "WELLHEAD", "offset": Vector3(0.2, -0.85, 1.25), "face": 0.0, "ctx": {"room": "Well Shaft", "name": "wellhead_reached"}, "still": ["choir", "listener", "tireless", "keeper", "member"], "seconds": 14.0},
	"Y01_my_gate": {"at": "COLD", "offset": Vector3(-2.6, 0.05, -1.5), "face": -PI / 2, "ctx": {"room": "Cold Storage", "name": "gate_lifted"}, "still": ["tireless"]},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- <event id> <out folder> [seed] [seconds]")
		quit(2)
		return
	var id: String = args[0]
	var out: String = args[1]
	var seed_ := int(args[2]) if args.size() > 2 else 4242
	var seconds := float(args[3]) if args.size() > 3 else 18.0
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.tutorial_seen = true
	gs.force_seed = seed_
	gs.debug["demo_stay"] = true
	gs.pending = "night"
	var setup: Dictionary = SETUP.get(id, {"at": "START_POS"})
	if args.size() <= 3:
		seconds = float(setup.get("seconds", seconds))
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	# An event about the residents in a room wants a night where someone is in it
	var tries := 0
	while setup.has("room") and main.story.beats.residents_in(str(setup.room)).is_empty() and tries < 30:
		tries += 1
		main.queue_free()
		for i in 3: await process_frame
		gs.reset_all(); gs.tutorial_seen = true
		gs.force_seed = seed_ + tries * 7919
		gs.pending = "night"
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		for i in 20: await process_frame
	if tries > 0:
		print("seed %d has residents in the %s" % [gs.force_seed, setup.room])
	var s = main.story
	# The events before this one have played, as they would on the way here
	var order: Array = s.events.map(func(e) -> String: return str(e.id))
	var before := {}
	for e_id in order.slice(0, maxi(order.find(id), 0)):
		before[e_id] = 0.0
	gs.flags["story_fired"] = before
	if id != "R01_the_threshold":
		main.story.beats.lamp_red(true)
	# A clip of the room, not a fight: what would come for the reporter stands still
	for r in main.residents:
		if is_instance_valid(r) and str(r.get("kind")) in setup.get("still", []):
			r.process_mode = Node.PROCESS_MODE_DISABLED
	var base: Vector3 = Vector3.ZERO
	if str(setup.at) == "WELLHEAD":
		var wells: Array = main.get_tree().get_nodes_in_group("wellhead")
		base = (wells[0] as Node3D).global_position if not wells.is_empty() else main.START_POS
	else:
		base = main.get(str(setup.at))
	var at: Vector3 = base + setup.get("offset", Vector3(0, 0.05, 0))
	main.player.global_position = at
	main.player.rotation.y = float(setup.get("face", main.player.rotation.y))
	main._update_camera(true)
	for i in 20: await process_frame
	# Past the night's opening caption and the editor's note (13.5 s), unless the clip is the opening
	if id != "R01_the_threshold":
		while gs.night_time < 14.0:
			await process_frame
			if main.hud.talking:   # something said on the way in waits for a press, as in play
				await _answer(main)
		main.hud.show_message("", 0.1)
	if setup.has("before"):
		s.debug_fire(str(setup.before))
		while s._running != "":
			await _answer(main)
		for i in 30: await process_frame
	# The alert the compound would be at by now
	var level := 0
	if order.find(id) > order.find("R04_the_bell_below"):
		level = 1
	if order.find(id) > order.find("R09_the_founder_speaks"):
		level = 2
	gs.flags["alert"] = maxi(int(gs.flags.get("alert", 0)), level)
	if not s.debug_fire(id, setup.get("ctx", {})):
		push_error("couldn't fire %s (playtest tools off, or no such event)" % id)
		quit(1)
		return
	var n := 0
	var next := 0.0
	var start := Time.get_ticks_msec()
	var t := 0.0
	var talk_wait := 0
	while t < seconds:
		await process_frame
		t = (Time.get_ticks_msec() - start) / 1000.0
		# A step or two during the event (R03: moving turns heads)
		if setup.has("step_at"):
			var on: bool = t >= float(setup.step_at) and t < float(setup.step_at) + 0.6
			if on != Input.is_action_pressed("move_forward"):
				if on: Input.action_press("move_forward")
				else: Input.action_release("move_forward")
		if main.hud.talking:
			talk_wait += 1
			if talk_wait > 90:   # a second and a half to read the line, then answer
				talk_wait = 0
				Input.action_press("interact"); await process_frame; await process_frame; Input.action_release("interact")
		if t >= next:
			next += 0.2
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			if img.get_width() != 640:
				img.resize(640, int(640.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_NEAREST)
			img.save_png(out.path_join("%s_%03d.png" % [id, n]))
			n += 1
		if s._running == "" and t > 3.0 and t > seconds * 0.5:
			# the event is over: long enough to read its last line, then stop
			seconds = minf(seconds, t + 4.0)
	print("%s: %d frames in %.1f s (%d ms)" % [id, n, t, Time.get_ticks_msec() - start])
	gs.debug.erase("demo_stay")
	gs.reset_all()
	quit(0)


func _answer(main) -> void:
	for i in 60: await process_frame
	if main.hud.talking:
		Input.action_press("interact"); await process_frame; await process_frame; Input.action_release("interact")

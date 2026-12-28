extends SceneTree
## The shot tool for the intro (scripts/intro.gd): a still of every shot, as numbered frames.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tools/shots/shoot_intro.gd -- <out folder> [full|short]
## Plays the intro as the first reporter (or the third, for "short"), moving it on with the action
## button, and saves a frame a little after each new shot and each new line. Erases the save, like
## the tests.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://intro_shots"
	var version: String = args[1] if args.size() > 1 else "full"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = 4242
	if version == "short":
		gs.meta.reporter = 2
		gs.meta.history = [{"reporter": 1, "cause": "caught", "rooms": ["Chapel"]}, {"reporter": 2, "cause": "caught", "rooms": ["Infirmary"]}]
		gs.meta.dispatches = [{"reporter": 2, "text": "THE CHAPEL BELL RINGS ON ITS OWN."}]
	var intro_script = load("res://scripts/intro.gd")
	intro_script.forced = true
	gs.pending = "night"
	gs.intro_due = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var n := 0
	var seen := ""
	var since := 0
	for i in 60 * 300:
		await process_frame
		if main._started:
			break
		var intro = main.get_node_or_null("Intro")
		if intro == null:
			continue
		var key := "%d|%s|%s" % [intro.shots.size(), main.hud._message.text, main.hud.card_text()]
		if key != seen:
			Input.action_release("interact")
			seen = key
			since = 0
		since += 1
		if since == 40:
			n += 1
			var img: Image = root.get_texture().get_image()
			img.save_png("%s/%03d_%s.png" % [out, n, intro.shots[-1] if not intro.shots.is_empty() else "black"])
		# The first press puts the rest of a typed line up, the next moves on
		if since >= 55 and since % 15 == 10:
			Input.action_press("interact")
		if since > 55 and since % 15 == 13:
			Input.action_release("interact")
	print("saved %d frames to %s" % [n, out])
	quit(0)

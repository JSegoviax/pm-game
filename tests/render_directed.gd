extends SceneTree
## Pictures of the five rooms whose cameras and lights are placed by hand (Foyer, East Hallway,
## Records Room, Welcome Hall, Chapel), with the reporter standing where they come in and a
## few steps further on. Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_directed.gd -- <output folder> [seed]
## Erases the save, like the tests.

const SPOTS := [
	["foyer_in", "FOYER", Vector3(0, 0.05, 4.0), PI],
	["foyer_mid", "FOYER", Vector3(-1.5, 0.05, 1.5), PI],
	["foyer_north", "FOYER", Vector3(2.5, 0.05, -3.0), 0.0],
	["hall_in", "HALL", Vector3(0, 0.05, 7.0), 0.0],
	["hall_mid", "HALL", Vector3(0.4, 0.05, 2.0), 0.0],
	["hall_north", "HALL", Vector3(0, 0.05, -4.0), 0.0],
	["records_in", "RECORDS", Vector3(0, 0.05, 2.2), 0.0],
	["records_mid", "RECORDS", Vector3(-0.5, 0.05, 0.6), 0.0],
	["records_desk", "RECORDS", Vector3(0.4, 0.05, -1.2), 0.0],
	["welcome_in", "WELCOME", Vector3(4.2, 0.05, 2.0), PI / 2],
	["welcome_mid", "WELCOME", Vector3(0.5, 0.05, 1.0), 0.0],
	["welcome_north", "WELCOME", Vector3(0, 0.05, -4.0), 0.0],
	["chapel_in", "CHAPEL", Vector3(0, 0.05, 7.0), 0.0],
	["chapel_mid", "CHAPEL", Vector3(-3.6, 0.05, 2.0), 0.0],
	["chapel_altar", "CHAPEL", Vector3(1.5, 0.05, -4.5), 0.0],
]


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = int(args[1]) if args.size() > 1 else 20261211
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		await process_frame
		if main._started:
			break
	for i in 240:
		await process_frame   # the opening words
	main.hud.visible = false
	for r in main.residents:
		r.target = null      # nobody starts anything while the pictures are taken
	for s in SPOTS:
		main.player.global_position = main.get(s[1]) + s[2]
		main.player.face(s[3])
		for i in 3:
			await physics_frame
		main._update_camera(true)
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		img.save_png(out.path_join(s[0] + ".png"))
		print("shot ", s[0], " room ", main._room)
	gs.reset_all()
	quit(0)

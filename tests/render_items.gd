extends SceneTree
## Pictures of the item screen with a case full of things, for checking how items read in their
## slots and in the viewfinder: the screen as a player has it mid-game, each kind of item picked
## in turn, an hour key off the ring, and examining.
## Needs a screen (or a virtual one: xvfb-run -a):
##   godot --path . --rendering-driver opengl3 -s tests/render_items.gd -- <output folder> [seed]
## Erases the save, like the tests.

var main
var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func shot(name_: String, wait := 14) -> void:
	# The wristwatch of the night's opening beat would sit over the screen's corner
	var watch = main.hud.get_node_or_null("StoryWatch")
	if watch:
		watch.visible = false
	await ticks(wait)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	# The game draws at a low resolution; blow it up 3x like the Steam Deck does
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_, " ", img.get_size() / 3, " win ", root.size)


func _case(gs, ids: Array, equipped := "") -> void:
	gs.inventory.clear()
	gs.packs = []
	gs.ammo = 0
	gs.shells = 0
	for id in ids:
		gs.add_item(id)
	gs.equipped = equipped


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.force_seed = int(args[1]) if args.size() > 1 else 20261211
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
	main.hud.fade(0.0, 0.01)
	main.hud.pad = true
	await ticks(60)
	var inv = main.inventory_ui

	# As in Jaime's photo of v0.9.36: a pipe, the letter opener in hand, rounds, a box of shells,
	# and the Vespers Key picked off the ring
	_case(gs, ["pipe", "letter_opener", "rounds", "rounds", "shells_box"], "letter_opener")
	gs.ammo = 10
	gs.key_ring.assign(["key_vespers", "key_compline", "key_lauds"])
	inv._sel = 0
	inv.open()
	inv._sel = inv.RING_SLOT
	inv._refresh("")
	await shot("01_hour_key", 40)
	inv._sel = 1
	inv._refresh("")
	await shot("02_letter_opener", 30)
	inv.close()
	await ticks(10)

	# A full case mid-game
	_case(gs, ["revolver", "rounds", "pipe", "bandages", "bandages", "tonic", "key_east", "key_crypt"], "revolver")
	gs.ammo = 9
	load("res://scripts/combine.gd").load_gun("rounds")
	inv._sel = 0
	inv.open()
	await shot("03_full_case_revolver", 40)
	for pick in [[6, "04_brass_key"], [7, "05_iron_key"], [5, "06_tonic"], [3, "07_bandages"], [1, "08_rounds"]]:
		inv._sel = pick[0]
		inv._refresh("")
		await shot(pick[1], 30)
	inv._sel = 6
	inv._refresh("")
	inv.examine()
	await shot("09_examine_key", 30)
	inv._set_mode("grid")
	inv.close()
	await ticks(10)

	# The rest of what a reporter can carry
	_case(gs, ["shotgun", "shells_box", "fire_axe", "lamp_oil", "iodine", "friction_tape", "pocket_hymnal", "seal_blood"], "shotgun")
	inv._sel = 0
	inv.open()
	await shot("10_second_case", 40)
	inv.close()
	await ticks(10)
	_case(gs, ["key_infirmary", "key_keycard", "field_dressing", "clock_hand", "ink_ribbon", "hammer_spring", "ring_silas", "observer_lenses"])
	inv._sel = 0
	inv.open()
	await shot("11_third_case", 40)
	inv.close()
	await ticks(10)
	_case(gs, ["shotgun", "shells", "seal_word", "seal_bone", "bellringer_note", "ring_ada"], "shotgun")
	gs.shells = 5
	inv._sel = 1
	inv.open()
	await shot("13_fourth_case", 40)
	for pick in [[0, "14_shotgun"], [2, "15_seal"]]:
		inv._sel = pick[0]
		inv._refresh("")
		await shot(pick[1], 30)
	inv.close()
	await ticks(10)
	# Hurt: the press pass says so
	if main.player and "health" in main.player:
		main.player.health = 2
	_case(gs, ["pipe", "bandages"], "pipe")
	inv._sel = 1
	inv.open()
	await shot("12_hurt", 40)
	inv.close()
	gs.reset_all()
	quit()

extends SceneTree
## Pictures of every screen a player sees, for polish reviews: the title, Settings, Controls,
## the pause menu, the HUD in a room, the map, the typewriter, the item screen (slots, menu,
## examine, files, reading), the endgame menu and the post-mortem.
## Needs a screen (or a virtual one: xvfb-run -a):
##   godot --path . --rendering-driver opengl3 -s tests/render_screens.gd -- <output folder> [seed]
## Erases the save, like the tests.

var main
var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func tap(action: String) -> void:
	await process_frame
	Input.action_press(action)
	await ticks(2)
	Input.action_release(action)
	await ticks(3)


func shot(name_: String, wait := 14) -> void:
	await ticks(wait)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	# The game draws at a low resolution; blow it up 3x like the Steam Deck does
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_, " ", img.get_size() / 3, " win ", root.size)


func _boot(pending: String) -> void:
	var gs = root.get_node("GameState")
	gs.pending = pending
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.meta["endings"] = {"expose": true}   # so the title shows the endgame and credits
	gs.save_meta()
	gs.force_seed = int(args[1]) if args.size() > 1 else 20261211

	# ---- The title and its menus
	_boot("")
	await ticks(40)
	await shot("01_title", 30)
	# Title options with an ending found and no history: New Game, Endgame, The last edition, Watch the intro, Controls, Settings, ...
	for k in 4:
		await tap("move_back")
	await tap("interact")
	await shot("02a_title_controls")
	main.hud.pad = true
	await tap("cancel")
	await ticks(10)
	for k in 4:
		await tap("move_back")
	await tap("interact")
	await shot("02b_title_controls_pad")
	main.hud.pad = false
	await tap("cancel")
	await ticks(10)
	for k in 5:
		await tap("move_back")
	await tap("interact")
	await shot("02_settings")
	await tap("cancel")
	await ticks(10)
	await tap("move_back")   # the title comes back at the top: one down is Endgame
	await tap("interact")
	await shot("04_endgame_menu")
	await tap("cancel")
	await ticks(10)
	await tap("interact")    # New Game: which way it saves
	await shot("04b_mode_classic")
	await tap("move_back")
	await shot("04c_mode_modern")
	await tap("cancel")
	await ticks(10)
	main.queue_free()
	await ticks(5)

	# ---- A night
	gs.meta["endings"] = {}
	gs.save_meta()
	_boot("night")
	for i in 900:
		if main._started:
			break
		await process_frame
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
	main.hud.fade(0.0, 0.01)
	await ticks(60)
	await shot("05_hud_foyer", 30)
	main.hud.show_saved()
	await shot("05a_saved", 24)
	main.hud.show_message("A chain as thick as your wrist, and new. It's hooked on the far side, out of reach. Somewhere below, a choir is singing.", 6.0)
	# Hold the game still so the prompt it sets each frame stays as set here
	main.set_physics_process(false)
	main.hud.set_prompt("[{interact}] Pick up")
	await shot("05b_message", 20)
	main.hud.show_message("")
	main.hud.pad = true
	main.hud.set_prompt("[{aim}] Aim    [{interact}] Pick up    [{map}] Map")
	await shot("05c_prompt_controller", 10)
	main.hud.pad = false
	main.hud.set_prompt("")
	main.set_physics_process(true)

	main.menus.pause()
	await shot("06_pause")
	# Resume, Map, Controls: open Controls
	await tap("move_back")
	await tap("move_back")
	await tap("interact")
	await shot("03_controls")
	await tap("cancel")
	await ticks(6)
	await tap("cancel")
	await ticks(10)
	# Resume, Map, Controls, Settings, Play log
	main.menus.pause()
	await ticks(10)
	for k in 4:
		await tap("move_back")
	await tap("interact")
	await shot("06b_play_log")
	await tap("cancel")
	await ticks(6)
	await tap("cancel")
	await ticks(10)

	main.open_map()
	await shot("07_map", 20)
	await tap("cancel")
	await ticks(10)
	# And as it is once most of the compound has been walked
	var n := 0
	for room in main._bounds:
		n += 1
		if n % 5 != 0:
			main.MAP_SCRIPT.mark(room)
	main.open_map()
	await shot("07b_map_walked", 20)
	await tap("cancel")
	await ticks(10)

	main._save_prompt()
	await shot("08_typewriter")
	await tap("cancel")
	await ticks(10)

	# The item screen
	gs.inventory.clear()
	for id in ["pocket_hymnal", "key_crypt", "lamp_oil", "seal_blood", "pipe"]:
		gs.add_item(id)
	var inv = main.inventory_ui
	inv._sel = 0
	inv.open()
	await shot("09_items", 40)
	await tap("interact")
	await shot("10_item_menu")
	await tap("move_back")
	await tap("interact")
	await shot("11_examine", 20)
	await tap("cancel")
	await tap("turn_right")
	await shot("12_items_key", 40)
	await tap("move_forward")
	await shot("13_items_files_slot")
	# The hour keys hang beside the folder
	gs.key_ring.assign(["key_vespers", "key_compline"])
	inv._refresh("")
	await tap("turn_right")
	await shot("13b_items_hour_key")
	inv.open_files()
	await shot("14_files")
	inv.read_file(0)
	await shot("15_reading")
	inv.close()
	await ticks(10)
	# Combining by hand: bandages with iodine, then what it made
	gs.key_ring.clear()
	gs.inventory.clear()
	for id in ["pipe", "bandages", "iodine", "friction_tape"]:
		gs.add_item(id)
	inv._sel = 1
	inv.open()
	await ticks(20)
	inv.open_menu()
	inv._menu_sel = 2
	inv._draw_menu()
	await shot("17_item_menu_combine")
	inv.pick("Combine")
	await shot("18_combine_pick", 30)
	inv.combine_with(2)
	await shot("19_combined", 40)
	inv.close()
	await ticks(10)
	# Rounds lie together in one slot, with how many: found in the hollow hymnal, then with a
	# revolver and a box of rounds
	gs.inventory.clear()
	gs.ammo = 0
	gs.flags.erase("secret_pocket_hymnal")
	for id in ["fire_axe", "ring_silas", "bandages", "pipe", "pocket_hymnal"]:
		gs.add_item(id)
	gs.equipped = "pipe"
	main.hud.pad = true
	inv._sel = 4
	inv.open()
	await ticks(10)
	inv.find_secret("pocket_hymnal")
	await shot("19b_rounds_found", 60)
	inv.open_menu()
	await shot("19c_rounds_menu")
	inv.pick("Back")
	gs.add_item("revolver")
	gs.add_item("rounds_box")
	inv._refresh("")
	await shot("19d_rounds_and_revolver", 30)
	inv.pick("Examine")
	await shot("19e_rounds_examine", 30)
	inv._set_mode("grid")
	inv.close()
	await ticks(10)
	var C_load := func() -> void: load("res://scripts/combine.gd").load_gun("rounds")
	# v0.9.31: eight slots, a pack of bandages, a revolver with six loaded and four rounds spare;
	# then the satchel's ten
	gs.inventory.clear(); gs.packs = []; gs.ammo = 0; gs.equipped = ""
	for id in ["revolver", "rounds", "rounds", "rounds", "pipe", "bandages", "bandages", "lamp_oil", "iodine", "friction_tape", "letter_opener"]:
		gs.add_item(id)
	gs.ammo = 10
	C_load.call()
	inv._sel = 0
	inv.open()
	await shot("19f_eight_slots", 40)
	inv._sel = 3
	inv._refresh("")
	await shot("19g_bandage_pack", 30)
	inv.close()
	await ticks(10)
	gs.add_item("satchel")
	gs.add_item("field_dressing"); gs.add_item("clock_hand")
	inv._sel = 0
	inv.open()
	await shot("19h_satchel_ten_slots", 40)
	inv.close()
	gs.flags.erase("satchel")
	await ticks(10)
	gs.inventory.clear()
	gs.ammo = 0
	gs.equipped = ""
	for id in ["pipe", "field_dressing", "friction_tape"]:
		gs.add_item(id)
	# With a controller: the prompts show its buttons
	inv._sel = 1
	inv.open()
	await shot("20_items_controller", 30)
	inv.close()
	await ticks(10)
	main.hud.pad = false

	# The puzzles, each with its close-up beside the menu
	gs.flags["hymn_0"] = 7
	gs.flags["hymn_1"] = 3
	main.puzzles._use_hymn_board()
	await shot("22_hymn_board", 20)
	await tap("cancel")
	await ticks(20)
	main.puzzles._use_donor_wall()
	await ticks(10)
	await tap("interact")
	await ticks(6)
	await tap("move_back")
	await shot("23_donor_wall", 20)
	await tap("cancel")
	await ticks(20)
	gs.flags["valve_1"] = 2
	main.puzzles._use_coolant()
	await shot("24_coolant", 20)
	await tap("cancel")
	await ticks(20)

	# The post-mortem
	var summary := {"reporter": 1, "time": 412, "cause": "caught in Chapel", "sent": [], "lost": ["Donation ledger"], "hits": 3, "opened": ["the Records Room"], "night_seed": 20261211, "rooms": [], "found": 2}
	main.hud.set_black(true)
	main.hud.paper_next()
	var pm_first: Dictionary = main._post_mortem_pages(summary)[0]
	main.hud.choose(pm_first.title, ["Send the next reporter"], false, "\n".join(main._trim_blocks(pm_first.blocks)))
	await shot("16_post_mortem")
	await tap("interact")
	await ticks(10)

	# The credits, a few seconds in, over the compound at night
	gs.meta["history"] = [{"reporter": 1, "time": 412, "cause": "caught in Chapel"}, {"reporter": 2, "time": 1283, "cause": "caught in Infirmary"}]
	main.endings.credits("The compound is still there, and so are the Kept.")
	await ticks(400)
	await shot("21_credits", 1)
	# And on to the thanks
	var roll: Label = main.endings.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == "SPECIAL THANKS")[0]
	while roll.global_position.y > 120.0:
		await ticks(5)
	await shot("22_special_thanks", 1)

	gs.reset_all()
	quit()

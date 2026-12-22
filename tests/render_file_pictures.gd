extends SceneTree
## Pictures of the Files folder: the list, a file read from the folder, and a file read where
## it lies, each with the file's picture (scripts/file_art.gd). tests/render_file_art.gd draws
## every file's picture on sheets.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_file_pictures.gd -- <output folder> [seed]
## Erases the save, like the tests.

var main
var out := ""

## The folder as it was in Jaime's photo of the Deck (December 11, 2026), in that order.
const FOLDER := ["first_sermon", "lenore_card", "choir_note", "usher_note", "parlor_card", "attic_trunk",
	"door_lamps", "june_1", "bunk_roster", "boat_log", "gate_book", "brochure_1902", "portrait_plaque",
	"desk_log", "clippings", "lenore_stone"]


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func shot(name_: String, wait := 14) -> void:
	await ticks(wait)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	# The game draws at a low resolution; blow it up 3x like the Steam Deck does
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_, " ", img.get_size() / 3, " win ", root.size)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.meta["hint_files"] = true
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
		r.process_mode = Node.PROCESS_MODE_DISABLED
	if main.keeper:
		main.keeper.process_mode = Node.PROCESS_MODE_DISABLED
	main.hud.fade(0.0, 0.01)
	main.hud.show_message("", 0.01)
	var lore = main.lore
	gs.flags["files"] = FOLDER.duplicate()
	var inv = main.inventory_ui
	inv._sel = inv.FILES_SLOT
	inv.open()
	inv.open_files()
	inv._file_sel = inv.files().find("boat_log")
	inv._refresh("")
	await shot("01_files_list_boat_log")
	inv.read_file(inv.files().find("boat_log"))
	await shot("02_reading_boat_log")
	inv._set_mode("files")
	inv._file_sel = inv.files().find("lenore_card")
	inv._refresh("")
	await shot("03_files_list_prayer_card")
	inv.read_file(inv.files().find("lenore_card"))
	await shot("04_reading_prayer_card")
	inv._set_mode("files")
	inv._file_sel = inv.files().find("nell_letter")
	inv._refresh("")
	await shot("05_files_list_top")
	inv.read_file(inv.files().find("first_sermon"))
	await shot("06_reading_first_sermon")
	inv.read_file(inv.files().find("brochure_1902"))
	await shot("07_reading_brochure")
	inv.read_file(inv.files().find("lenore_stone"))
	await shot("08_reading_headstone")
	inv.close()
	await ticks(6)
	# Read where it lies
	for id in ["june_1", "door_lamps", "desk_log"]:
		lore.read(id)
		await shot("09_where_it_lies_" + id)
		main.hud._picked.emit(-1)
		await ticks(8)
	# A thing that isn't a file but is read the same way: an Easter egg
	if "eggs" in main and main.eggs:
		main.eggs._read("subject_zero")
		await shot("10_where_it_lies_specimen_jar")
		main.hud._picked.emit(-1)
		await ticks(8)
	# A long file, on its second page, and the same screens with the Deck's buttons
	inv.open()
	inv.open_files()
	inv.read_file(inv.files().find("nell_letter"))
	inv.turn_page(1)
	await shot("11_reading_letter_page_2")
	main.hud.pad = true
	inv._refresh("")
	await shot("12_deck_buttons_reading")
	inv._set_mode("files")
	inv._file_sel = inv.files().find("clippings")
	inv._refresh("")
	await shot("13_deck_buttons_files_list")
	inv.close()
	await ticks(4)
	lore.read("nell_letter")
	await shot("14_deck_buttons_where_it_lies")
	main.hud._picked.emit(-1)
	await ticks(8)
	gs.reset_all()
	quit()

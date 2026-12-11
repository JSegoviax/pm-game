extends SceneTree
## Pictures of the Files folder: the list, a file read from the folder, and a file read where
## it lies. With "sheet" as the third argument it also draws every file's picture on one sheet.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_file_pictures.gd -- <output folder> [seed] [sheet]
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
		r.say_line = func(_t): pass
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
	if args.size() > 2 and args[2] == "sheet" and ResourceLoader.exists("res://scripts/file_art.gd"):
		await _sheets()
	gs.reset_all()
	quit()


## Every file's picture, on sheets of twenty, each with its title under it.
func _sheets() -> void:
	var art = load("res://scripts/file_art.gd")
	var ids: Array = main.lore.all_files().keys()
	for e in main.eggs.DOCUMENTS.keys() if "eggs" in main and main.eggs else []:
		if not ids.has("egg_" + e):
			ids.append("egg_" + e)
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var per := 12
	var n := 0
	while n * per < ids.size():
		var bg := ColorRect.new()
		bg.color = Color(0.03, 0.028, 0.03)
		bg.size = Vector2(root.get_visible_rect().size)
		layer.add_child(bg)
		for k in per:
			var i := n * per + k
			if i >= ids.size():
				break
			var pic: Control = art.picture(ids[i], main.lore.info(ids[i]), Vector2(96, 96))
			pic.position = Vector2(6 + (k % 4) * 105, 4 + (k / 4) * 87)
			pic.scale = Vector2(0.75, 0.75)
			bg.add_child(pic)
			var l := Label.new()
			l.text = str(main.lore.info(ids[i]).get("title", ids[i])).left(22)
			l.position = pic.position + Vector2(0, 73)
			l.add_theme_font_size_override("font_size", 8)
			bg.add_child(l)
		await shot("sheet_%02d" % (n + 1), 6)
		bg.queue_free()
		n += 1
	layer.queue_free()

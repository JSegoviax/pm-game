extends SceneTree
## Headless test: every file has a picture (scripts/file_art.gd), and the game shows it.
## Each of the lore files and each Easter egg paper has a drawing made for it, a word for what
## it is and a mark for the list; a file nobody has drawn yet still gets one, picked from its
## title. The Files folder shows the picked file's picture beside the list and beside the page
## being read, the pages are cut to fit the paper beside it, and none of a file's words are
## lost in the cutting. Where a file lies, its picture shows on a screen wide enough for it.
## Run: godot --headless --path . -s tests/test_file_art.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func ticks(n: int) -> void:
	for i in n: await process_frame
func tap(action: String) -> void:
	Input.action_press(action); await ticks(2); Input.action_release(action); await ticks(3)

var gs

func night(seed: int) -> Node:
	gs.force_seed = seed
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(5)
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
		r.process_mode = Node.PROCESS_MODE_DISABLED
	if main.keeper:
		main.keeper.process_mode = Node.PROCESS_MODE_DISABLED
	return main

## The words of a page or a file with the spaces and line breaks taken out, to compare them.
func squeezed(t: String) -> String:
	return t.replace("\n", "").replace(" ", "")

func _initialize() -> void:
	gs = root.get_node("GameState")
	var ART = load("res://scripts/file_art.gd")
	var LORE = load("res://scripts/lore.gd")
	var EGGS = load("res://scripts/easter_eggs.gd")
	gs.reset_all()
	var main = await night(4242)
	var lore = main.lore
	var inv = main.inventory_ui

	# 1. Every file has its own drawing, a word for what it is, and a mark for the list
	var families := ["letter", "book", "notice", "card", "plaque", "stone", "music", "thing", "sheet"]
	var undrawn := []
	var unnamed := []
	var unmarked := []
	for id in lore.all_files():
		if not ART.has_own(id):
			undrawn.append(id)
		if not ART.KIND.has(id) or str(ART.kind(id, lore.info(id))) == "":
			unnamed.append(id)
		if not families.has(ART.family(id, lore.info(id))):
			unmarked.append(id)
	check(lore.all_files().size() >= LORE.FILES.size() + EGGS.FILED.size(), "the folder knows the lore files and the Easter egg papers (%d)" % lore.all_files().size())
	check(undrawn.is_empty(), "every file has a drawing of its own %s" % str(undrawn))
	check(unnamed.is_empty(), "every file says what it is: a letter, a log book, a card %s" % str(unnamed))
	check(unmarked.is_empty(), "every file has a mark for the list %s" % str(unmarked))
	var eggs_undrawn := []
	for id in EGGS.DOCUMENTS:
		if not ART.has_own("egg_" + id):
			eggs_undrawn.append(id)
	check(eggs_undrawn.is_empty(), "every Easter egg thing you read has a drawing %s" % str(eggs_undrawn))

	# 2. A file nobody has drawn still gets a picture, picked from its title
	check(not ART.has_own("not_drawn_yet"), "a new file has no drawing of its own")
	check(ART.kind("x", {"title": "Letter from the bishop"}) == "Letter" and ART.family("x", {"title": "Letter from the bishop"}) == "letter", "a new letter is shown as a letter")
	check(ART.kind("x", {"title": "Night log"}) == "Book" and ART.family("x", {"title": "Kitchen notice"}) == "notice", "a new log as a book, a new notice as a notice")
	check(ART.family("x", {"title": "Something else"}) == "sheet" and ART.kind("x", {"title": "Something else"}) == "Paper", "and anything else as a sheet of paper")
	var holder := Control.new()
	root.add_child(holder)
	var drew := 0
	for id in ["nell_letter", "boat_log", "prayer_card", "egg_clock", "not_drawn_yet"]:
		var p: Control = ART.picture(id, lore.info(id) if lore.all_files().has(id) else {"title": "Night log"}, Vector2(120, 116), true)
		holder.add_child(p)
		drew += 1 if p.size == Vector2(120, 116) else 0
	await ticks(3)   # they draw themselves without an error
	check(drew == 5 and holder.get_child_count() == 5, "pictures are made at the size asked for")
	holder.queue_free()

	# 3. The Files folder shows the picked file's picture, in the list and on the page
	gs.flags["files"] = ["boat_log", "prayer_card", "founder_sermon_1", "brochure_1902"]
	var fs: Array = lore.folder()
	inv._sel = inv.FILES_SLOT
	inv.open()
	await ticks(4)
	inv.open_files()
	await ticks(3)
	var first: String = fs[0]
	check(inv._mode == "files" and inv.file_picture() != null and inv.file_picture().id == first, "the list shows the picked file's picture (%s)" % first)
	check(inv._vf.visible and inv.file_picture().get_parent() == inv._vf and inv._caption.visible, "in the viewfinder, with a caption under it")
	check(inv._name.text == ART.kind(first, lore.info(first)) and inv._kind.text == "1 of %d" % fs.size(), "the caption says what it is and where it comes in the folder (%s, %s)" % [inv._name.text, inv._kind.text])
	check(inv._marks.rows.size() == mini(fs.size(), inv._list_rows()) and inv._marks.picked == 0, "each title in the list has its mark")
	check(inv._list_frame.position.x >= inv._vf.position.x + inv._vf.size.x and inv._desc_frame.size.x <= inv._vf.size.x, "the list stands beside the picture, the byline under it")
	await tap("move_back")
	check(inv._file_sel == 1 and inv.file_picture().id == fs[1] and inv._desc.text == lore.byline(fs[1]), "moving down the list changes the picture and the byline")
	await tap("interact")
	check(inv._mode == "read" and inv.file_picture() != null and inv.file_picture().id == fs[1], "reading a file keeps its picture beside the page")
	check(inv._paper.position.x >= inv._vf.position.x + inv._vf.size.x and inv._paper.size.x == inv._list_frame.size.x, "the page stands where the list did")
	await tap("cancel")
	check(inv._mode == "files" and inv.file_picture().id == fs[1], "back from the page is the list, on the same file")
	await tap("cancel")
	check(inv._mode == "grid" and inv.file_picture() == null and inv._desc_frame.size.x > inv._vf.size.x, "back from the list the viewfinder is the items' again")
	inv._sel = 0
	inv._refresh("")
	await ticks(2)
	check(not inv._big_folder.visible, "and the folder's picture has gone from it")

	# 4. Pages are cut to fit the paper beside the picture, and no words are lost
	inv.open()
	await ticks(3)
	inv.open_files()
	await ticks(2)
	var max_lines := int(inv._reader.size.y / float(inv._reader.get_line_height()))
	var over := []
	var lost := []
	var most := 0
	for id in lore.all_files():
		var ps: Array = inv.file_pages(id)
		most = maxi(most, ps.size())
		var all := ""
		for pg in ps:
			inv._measure.text = str(pg)
			if inv._measure.get_line_count() > max_lines:
				over.append(id)
			all += str(pg)
		if squeezed(all) != squeezed(lore.text(id)):
			lost.append(id)
	check(max_lines >= 10, "the paper holds a fair page (%d lines)" % max_lines)
	var long_by := []
	inv._measure.size.x = inv._desc.size.x
	for id in lore.all_files():
		inv._measure.text = lore.byline(id)
		if inv._measure.get_line_count() > inv._desc.max_lines_visible:
			long_by.append(id)
	inv._measure.size.x = inv._reader.size.x
	check(long_by.is_empty(), "who wrote each file, and when, fits under its picture %s" % str(long_by))
	check(over.is_empty(), "every page of every file fits the paper %s" % str(over))
	check(lost.is_empty(), "and every word of every file is on some page %s" % str(lost))
	check(most >= 2 and most <= 12, "long files run to a few pages, not dozens (%d at most)" % most)
	gs.flags["files"] = ["nell_letter"] if not lore.folder().has("nell_letter") else gs.flags["files"]
	var at: int = inv.files().find("nell_letter")
	inv.open()
	await ticks(3)
	inv.open_files()
	inv.read_file(at)
	await ticks(2)
	var pages: Array = inv.file_pages("nell_letter")
	var seen := str(inv._reader.text)
	for k in pages.size() - 1:
		await tap("turn_right")
		seen += str(inv._reader.text)
	check(inv._page == pages.size() - 1 and squeezed(seen) == squeezed(lore.text("nell_letter")), "turning the pages reads the whole letter (%d pages)" % pages.size())
	inv._reader.text = str(pages[inv._page])
	check(inv._reader.get_line_count() <= max_lines, "and the last page is all on the paper")
	inv.close()
	await ticks(2)

	# 5. Where a file lies: its picture shows where the screen is wide enough for it
	var wide: bool = lore.picture_fits()
	check(wide == (gs.ui_size().x >= lore.PICTURE_SCREEN), "the picture shows where the screen has room (%s at %d wide)" % [str(wide), int(gs.ui_size().x)])
	var pic = lore.picture_for("boat_log")
	check((pic != null) == wide, "a file read where it lies gets its picture there, or none on a narrow screen")
	if pic != null:
		pic.queue_free()
	check(lore.picture_for("no_such_file") == null and lore.picture_for("egg_The telex") == null, "something with no drawing gets no picture")
	if not wide:
		check(lore.world_pages("nell_letter") == LORE.paginate_lines(lore.text("nell_letter")), "on a narrow screen the pages are cut as before")
	else:
		var wp: Array = lore.world_pages("nell_letter")
		var all := ""
		for pg in wp:
			all += str(pg)
		check(squeezed(all) == squeezed(lore.text("nell_letter")), "beside its picture the letter keeps every word")

	main.queue_free()
	await ticks(2)
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

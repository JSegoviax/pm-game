extends SceneTree
## Headless test: files (scripts/lore.gd) and the Files folder on the item screen.
## Every file is complete and fits its pages; on many nights each one lies in its room, clear
## of doors and of other things you can use, where the action button reaches it. Reading one
## takes it into the folder; the folder reads it again, page by page, with the menu buttons;
## typing at the typewriter sends copies home, and the next reporter starts with them.
## Run: godot --headless --path . -s tests/test_lore.gd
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

var LORE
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
		r.process_mode = Node.PROCESS_MODE_DISABLED   # nobody interrupts the reading
	if main.keeper:
		main.keeper.process_mode = Node.PROCESS_MODE_DISABLED
	return main

func gone(main: Node) -> void:
	main.queue_free()
	await process_frame
	await process_frame

## Can the reporter stand somewhere this entry is the one the action button would use?
func reachable(main: Node, entry: Dictionary) -> bool:
	var p: Vector3 = entry.pos.call()
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.28
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.exclude = [main.player.get_rid()]
	var r: float = entry.range
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			if Vector2(x, z).length() <= r - 0.02:
				var at := Vector3(p.x + x, p.y, p.z + z)
				# from just above it (a high one is under a ceiling), down to where you'd stand
				var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at + Vector3(0, -2.0, 0))
				ray.exclude = [main.player.get_rid()]
				var hit := space.intersect_ray(ray)
				if not hit.is_empty() and hit.position.y < p.y + 0.15:
					q.transform = Transform3D(Basis(), hit.position + Vector3(0, 0.9, 0))
					if space.intersect_shape(q, 1).is_empty() and winner(main, hit.position) == entry:
						return true
			z += 0.12
		x += 0.12
	return false

func winner(main: Node, at: Vector3):
	var best = null
	var best_d := INF
	for it in main.interactables:
		var p: Vector3 = it.pos.call()
		var d := Vector2(at.x - p.x, at.z - p.z).length()
		if d <= it.range and d < best_d and str(it.prompt.call()) != "":
			best = it
			best_d = d
	return best

## Answers every page of a file being read in the world, then waits for the game to go on.
func finish_reading(main: Node) -> int:
	var shown := 0
	for k in 40:
		await ticks(2)
		if main.hud._choice_active:
			shown += 1
			main.hud._picked.emit(0)   # Next page, or Close on the last one
		elif shown > 0 and not main._busy:
			break
	return shown


func _initialize() -> void:
	gs = root.get_node("GameState")
	LORE = load("res://scripts/lore.gd")
	gs.reset_all()

	# 1. Every file is complete, and every page fits the reader
	var bad := []
	for id in LORE.FILES:
		var f: Dictionary = LORE.FILES[id]
		for k in ["title", "by", "date", "room", "text"]:
			if str(f.get(k, "")).strip_edges() == "":
				bad.append("%s has no %s" % [id, k])
		for p in LORE.paginate(str(f.text)):
			if p.length() > LORE.PAGE:
				bad.append("%s has a page of %d characters" % [id, p.length()])
		for p in LORE.paginate_lines(str(f.text)):
			if LORE._lines(p, LORE.WORLD_WIDTH) > LORE.WORLD_LINES:
				bad.append("%s has a page of %d lines where it lies" % [id, LORE._lines(p, LORE.WORLD_WIDTH)])
	check(bad.is_empty(), "every file has a title, writer, date, room and words, and its pages fit %s" % str(bad))
	check(LORE.paginate("One. Two.\n\nThree.", 8) == ["One.", "Two.", "Three."], "pages break between sentences when a paragraph is too long")
	var starts: Array = LORE.FILES.keys().filter(func(id) -> bool: return LORE.FILES[id].room == "start")
	check(starts.size() >= 2, "a reporter arrives with papers (%d)" % starts.size())

	# 2. On many nights, every file lies in its room, clear of doors and other things, reachable
	var unplaced := {}
	var crowded := []
	var unreachable := []
	var rooms_with_files := {}
	var on_floor := []
	for seed in [11, 202, 3003, 40004, 500005, 6060606]:
		var main := await night(seed)
		var lore = main.lore
		check(lore != null, "night %d has its files" % seed)
		var mine := []
		for id in lore.placed:
			mine.append(lore.placed[id].entry)
		for id in LORE.FILES:
			var f: Dictionary = LORE.FILES[id]
			if f.room == "start" or not main._bounds.has(f.room) or (str(f.get("when", "")).ends_with("later") and gs.meta.history.is_empty()):
				continue
			rooms_with_files[f.room] = true
			if not lore.placed.has(id):
				unplaced[id] = true
				continue
			var e: Dictionary = lore.placed[id].entry
			var p: Vector3 = e.pos.call()
			var b: AABB = main._bounds[f.room]
			if not b.grow(0.05).has_point(p + Vector3(0, 0.1, 0)):
				crowded.append("%s outside %s" % [id, f.room])
			for d in main.doors:
				if Vector2(p.x - d.pos.x, p.z - d.pos.z).length() < LORE.DOOR_CLEAR - 0.01:
					crowded.append("%s in a doorway on night %d (%.2f)" % [id, seed, Vector2(p.x - d.pos.x, p.z - d.pos.z).length()])
			for it in main.interactables:
				if it == e or it.has("look"):   # a picture comes after a file (looks.gd)
					continue
				var o: Vector3 = it.pos.call()
				var gap := Vector2(p.x - o.x, p.z - o.z).length()
				if gap < (LORE.FILE_CLEAR if mine.has(it) else LORE.THING_CLEAR) * LORE.TIGHT - 0.01:
					crowded.append("%s too close to %s (%.2f)" % [id, str(it.prompt.call()), gap])
					break
			if not reachable(main, e):
				unreachable.append("%s on night %d" % [id, seed])
			# on a table, a shelf, a bed, a wall, or in a drawer: not lying on the floor
			var held: bool = ["drawer", "trunk", "stone"].has(str(e.get("mount", "")))
			if not held and p.y - lore._floor_y(f.room, p) < 0.3:
				on_floor.append("%s in %s on night %d" % [id, f.room, seed])
		# the evidence pages too
		for it in main.interactables:
			if not it.has("lead"):
				continue
			var p: Vector3 = it.pos.call()
			for n in main._bounds:
				if (main._bounds[n] as AABB).has_point(p + Vector3(0, 0.1, 0)) and p.y - lore._floor_y(n, p) < 0.3:
					on_floor.append("evidence in %s on night %d" % [n, seed])
					break
			if not reachable(main, it):
				unreachable.append("evidence on night %d" % seed)
		await gone(main)
	check(unplaced.is_empty(), "every file for a room that's built is placed, every night %s" % str(unplaced.keys()))
	check(crowded.is_empty(), "files lie in their rooms, out of doorways and apart from other things %s" % str(crowded))
	check(unreachable.is_empty(), "every file can be reached and read %s" % str(unreachable))
	check(on_floor.is_empty(), "nothing to read lies on the floor %s" % str(on_floor))

	# 3. Reading a file in the world takes it into the folder
	var main := await night(777)
	var lore = main.lore
	var id: String = lore.placed.keys()[0]
	var entry: Dictionary = lore.placed[id].entry
	var says: String = entry.prompt.call()
	check(says == "Read" or says.begins_with("Open the"), "a file says Read, or Open the drawer (%s)" % says)
	entry.action.call()
	var shown: int = await finish_reading(main)
	check(shown == lore.world_pages(id).size(), "it shows every page (%d of %d)" % [shown, lore.world_pages(id).size()])
	check(not main.interactables.has(entry) and not lore.placed.has(id), "once read, it's taken")
	check(lore.folder().has(id) and lore.folder().size() == starts.size() + 1, "it's in the folder with the papers you came with")
	check(not main.get_tree().paused and not main._busy, "the night goes on after reading")

	# 4. The folder on the item screen, with the menu buttons alone
	var inv = main.inventory_ui
	main._ui_cd = 0.0
	inv._sel = 0
	inv.open()
	await ticks(4)
	check(inv._folder.visible and inv._folder_label.text == "Files (%d)" % lore.folder().size(), "the item screen shows the folder (%s)" % inv._folder_label.text)
	await tap("move_forward")          # up from the top row: the folder
	check(inv._sel == inv.FILES_SLOT, "up from the top row selects the folder")
	await tap("move_forward")          # up again: the bottom row, same column
	check(inv._sel == inv.FILES_SLOT - inv.COLS, "up from the folder is the bottom row, same column (%d)" % inv._sel)
	await tap("move_back")
	check(inv._sel == inv.FILES_SLOT, "down from the bottom row is the folder")
	await tap("interact")
	check(inv._mode == "files" and inv._list.text.contains(str(lore.info(starts[0]).title)), "the folder lists the files")
	var at: int = inv.files().find(id)
	for k in at:
		await tap("move_back")
	check(inv._file_sel == at and inv._desc.text == lore.byline(id), "moving down the list says who wrote each file")
	await tap("interact")
	check(inv._mode == "read" and inv._page == 0 and inv._reader.text == str(inv.file_pages(id)[0]) and inv._desc.text == lore.byline(id), "a file opens at its first page, with who wrote it beside it")
	var long_id := ""
	for f in LORE.FILES:
		if inv.file_pages(f).size() > 1 and inv.files().has(f):
			long_id = f
	if long_id == "":
		long_id = "nell_letter"
	inv.read_file(inv.files().find(long_id))
	var pgs: Array = inv.file_pages(long_id)
	if pgs.size() > 1:
		await tap("turn_right")
		check(inv._page == 1 and inv._reader.text.contains(str(pgs[1]).substr(0, 30)), "right turns the page")
		await tap("turn_left")
		check(inv._page == 0, "left turns it back")
	check(inv._footer.text.contains("Back"), "the footer says how to go back")
	await tap("cancel")
	check(inv._mode == "files", "back from a file is the list")
	await tap("cancel")
	check(inv._mode == "grid", "back from the list is the items")
	await tap("cancel")
	check(not inv.visible, "and back again closes the screen")

	# 5. The typewriter sends copies; the next reporter starts with them, and that file stays put
	check(lore.unsent() == [id], "tonight's file isn't safe yet")
	check(lore.send_copies() == 1 and gs.meta.files.has(id), "the typewriter sends a copy home")
	check(lore.send_copies() == 0, "a copy is sent only once")
	await gone(main)
	main = await night(778)   # the next reporter
	lore = main.lore
	check(lore.folder().has(id), "the next reporter starts with the copy")
	check(not lore.placed.has(id), "and the file isn't lying in the room again")
	check(lore.text("assignment").contains("REPORTER #%d" % int(gs.meta.reporter)) and lore.text("assignment").contains("didn't come back"), "the assignment knows how many have gone before")
	var nth := int(gs.meta.reporter)
	gs.meta.reporter = 2
	check(lore.text("assignment").contains("the second we've sent. The first didn't come back."), "one reporter gone before is 'the first', not 'the others'")
	gs.meta.reporter = 3
	check(lore.text("assignment").contains("the third we've sent. The others didn't come back."), "two or more are 'the others'")
	gs.meta.reporter = nth
	check(LORE._the_room("Infirmary") == "the Infirmary" and LORE._the_room("The Study") == "the Study" and LORE._the_room("Ashgrove's Sanctum") == "Ashgrove's Sanctum", "room names read right in the middle of a sentence")
	gs.end_night("caught in Cold Storage")   # this reporter goes missing; the next one is sent
	var lost := int(gs.meta.history[-1].reporter)
	await gone(main)
	main = await night(779)
	lore = main.lore
	check(lore.placed.has("last_notebook") and lore.text("last_notebook").contains(gs.reporter_name(lost).to_upper()), "the last reporter's notebook lies in Cold Storage, in their name (%s)" % lore.text("last_notebook").substr(0, 40))
	check(lore.text("observer_log").contains("Number %d got as far as the " % lost), "the Observer remembers the reporter before")
	check(lore.text("kept_roll").contains(gs.reporter_name(lost)) and lore.text("gate_book").contains(gs.reporter_name(lost)), "the roll and the gate book add them, by name")
	var leftovers := []
	for f in LORE.FILES:
		if lore.text(f).contains("{"):
			leftovers.append(f)
	check(leftovers.is_empty(), "every file fills in its blanks %s" % str(leftovers))

	# 6. A file another system adds is placed and read like the rest
	lore.add_file("test_note", {"title": "Test note", "by": "A test", "date": "Tonight", "room": "Foyer", "text": "Only a test."})
	lore.place("test_note", main.FOYER + Vector3(0, 0.05, 2.0))
	check(lore.placed.has("test_note") and lore.info("test_note").title == "Test note", "files can be added and placed from elsewhere")
	lore.placed["test_note"].entry.action.call()
	await finish_reading(main)
	check(lore.folder().has("test_note"), "and read into the folder")
	await gone(main)

	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

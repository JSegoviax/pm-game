extends SceneTree
## Headless test: the map on View or M.
## Run: godot --headless --path . -s tests/test_map.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func tap(action: String) -> void:
	await process_frame   # press at the start of a frame, as a real button would be
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(3)

func _initialize() -> void:
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(30)
	main._tut_step = -1
	main._busy = false
	paused = false
	await create_timer(0.5).timeout

	var m = main.map_screen
	var rooms: Dictionary = m.rooms()
	check(rooms.size() == main._bounds.size() and rooms.size() >= 16, "every room is on the plan (%d)" % rooms.size())
	var cells := {}
	for n in rooms:
		cells["%d,%d" % [rooms[n].col, rooms[n].row]] = cells.get("%d,%d" % [rooms[n].col, rooms[n].row], []) + [n]
	check(cells.values().all(func(v) -> bool: return v.size() == 1), "no two rooms share a spot on the plan: %s" % [cells.values().filter(func(v) -> bool: return v.size() > 1)])
	var links: Array = m.links()
	var names := {}
	for l in links:
		names[l.a] = true
		names[l.b] = true
	check(links.size() >= 15, "doors join the rooms (%d links)" % links.size())
	check(names.size() == rooms.size(), "every room has a door on the plan (%d of %d)" % [names.size(), rooms.size()])
	var foyer_hall = links.filter(func(l) -> bool: return (l.a == "Foyer" and l.b == "East Hallway") or (l.b == "Foyer" and l.a == "East Hallway"))
	check(foyer_hall.size() == 1, "the Foyer joins the East Hallway")
	var records = links.filter(func(l) -> bool: return l.a == "Records Room" or l.b == "Records Room")
	check(records.any(func(l) -> bool: return l.flag != ""), "the Records Room door shows as locked")
	check(m.mapped("Foyer"), "the room you start in is mapped")
	check(not m.mapped("Chapel"), "rooms nobody entered aren't")

	var t0: float = gs.night_time
	await tap("map")
	await frames(3)
	check(m._open and m._canvas.visible, "View/M opens the map")
	check(paused, "the night stops while the map is open")
	await create_timer(0.3).timeout
	await tap("map")
	await frames(3)
	check(not m._open and not paused, "View/M closes it again and the night goes on")
	check(absf(gs.night_time - t0) < 0.5, "the clock didn't run while the map was open")

	# From the pause menu
	await create_timer(0.4).timeout
	await tap("pause")
	await frames(3)
	check(main.hud._options.has("Map"), "the pause menu offers the map")
	await tap("move_back")
	await tap("interact")
	await frames(3)
	check(m._open, "Map in the pause menu opens it")
	await create_timer(0.3).timeout
	await tap("cancel")
	await frames(5)
	check(not m._open and main.hud._choice_active and paused, "closing it goes back to the pause menu")
	await tap("cancel")
	await frames(5)

	m.mark("Chapel")
	check(m.mapped("Chapel") and gs.meta.mapped.has("Chapel"), "a mapped room is remembered for later reporters")
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(fails)

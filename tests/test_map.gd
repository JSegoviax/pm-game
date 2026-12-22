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
	# Random rooms sit at fractional cells between story rooms; what matters is no two boxes overlap
	m._fit(rooms)
	var overlap := []
	var ns: Array = rooms.keys()
	for i in ns.size():
		for j in range(i + 1, ns.size()):
			if m._rect_of(rooms[ns[i]]).grow(-0.5).intersects(m._rect_of(rooms[ns[j]]).grow(-0.5)):
				overlap.append([ns[i], ns[j]])
	check(overlap.is_empty(), "no two rooms overlap on the plan: %s" % [overlap])
	# Lined up like a metroidvania's map: every room in a whole cell of its own, the doors drawn
	# in straight runs and right angles that never cross a room, and most rooms that share a door
	# side by side
	var cells := {}
	for n in rooms:
		cells[Vector2i(rooms[n].col, rooms[n].row)] = true
	check(cells.size() == rooms.size() and rooms.values().all(func(r) -> bool: return r.col == roundf(r.col) and r.row == roundf(r.row)), "every room sits in a whole cell of its own (%d cells, %d rooms)" % [cells.size(), rooms.size()])
	var bent := []
	var through := []
	var touching := 0
	var plan_links: Array = m.links()
	for l in plan_links:
		var pts: PackedVector2Array = m.door_line(l.a, l.b, rooms)
		for i in range(1, pts.size()):
			if pts[i].x != pts[i - 1].x and pts[i].y != pts[i - 1].y:
				bent.append("%s-%s" % [l.a, l.b])
			var seg := Rect2(pts[i - 1], Vector2.ZERO).expand(pts[i]).grow(0.4)
			for n in rooms:
				if n != l.a and n != l.b and seg.intersects(m._rect_of(rooms[n]).grow(-1.0)):
					through.append("%s-%s over %s" % [l.a, l.b, n])
		var d: Vector2 = (Vector2(rooms[l.a].col, rooms[l.a].row) - Vector2(rooms[l.b].col, rooms[l.b].row)).abs()
		if d.x + d.y == 1:
			touching += 1
	check(bent.is_empty(), "door lines only run straight across or up and down: %s" % [bent])
	check(through.is_empty(), "no door line crosses another room: %s" % [through])
	check(touching * 10 >= plan_links.size() * 7, "most doors join rooms side by side (%d of %d)" % [touching, plan_links.size()])
	var links: Array = m.links()
	var names := {}
	for l in links:
		names[l.a] = true
		names[l.b] = true
	check(links.size() >= 15, "doors join the rooms (%d links)" % links.size())
	check(names.size() == rooms.size(), "every room has a door on the plan (%d of %d)" % [names.size(), rooms.size()])
	var foyer_hall = links.filter(func(l) -> bool: return (l.a == "Foyer" and l.b == "East Hallway") or (l.b == "Foyer" and l.a == "East Hallway"))
	# Tonight the way may run through random rooms; follow links through them only
	var via := {"Foyer": true}
	var grew := true
	while grew:
		grew = false
		for l in links:
			for pair in [[l.a, l.b], [l.b, l.a]]:
				if via.has(pair[0]) and not via.has(pair[1]) and (pair[0] == "Foyer" or main.random_rooms.has(pair[0])):
					via[pair[1]] = true
					grew = true
	check(foyer_hall.size() == 1 or via.has("East Hallway"), "the Foyer joins the East Hallway, straight or through random rooms")
	var records = links.filter(func(l) -> bool: return l.a == "Records Room" or l.b == "Records Room")
	var on_way := func(n: String) -> bool:
		return n == "Records Room" or (main.random_rooms.has(n) and main.room_graph.residence.rooms[main.random_rooms[n].index].link == "hall_records")
	check(links.any(func(l) -> bool: return l.flag != "" and (on_way.call(l.a) or on_way.call(l.b))), "the way into the Records Room shows as locked")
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

	# The legend and the marks on the plan
	var legend: Array = m.legend_rows({}).map(func(r) -> String: return r[1])
	for want in ["You are here", "Been here", "Not yet explored", "Typewriter and item box", "Items left", "Door", "Locked", "Locked, you have the key", "Barred or sealed"]:
		check(legend.has(want), "the legend explains: " + want)
	check(not legend.has("All put to rest"), "the put-to-rest mark only shows after the story has run")
	m.mark("Records Room")
	var marks: Dictionary = m.marks()
	check(marks.get("Records Room", {}).has("save"), "the Records Room shows its typewriter")
	check(marks.get("Staff Lounge", {}).is_empty(), "rooms nobody mapped show no marks")
	var foyer_items: bool = marks.get("Foyer", {}).has("item")
	var any_item_in_foyer: bool = main.interactables.any(func(it) -> bool: return it.get("map", "") == "item" and m.room_at(it.pos.call()) == "Foyer")
	check(foyer_items == any_item_in_foyer, "items left in the room you're in show on the plan")
	check(not marks.get("Records Room", {}).has("item") or m.visited_tonight().has("Records Room"), "items only show in rooms entered tonight")
	var inf = m.links().filter(func(l) -> bool: return l.key == "key_infirmary")
	check(inf.size() > 0 and m.door_state(inf[0]) == "locked", "the infirmary door is locked")
	gs.add_item("key_infirmary")
	check(m.door_state(inf[0]) == "have_key", "with its key in your pocket it shows as one you can open")
	var gate = m.links().filter(func(l) -> bool: return l.flag == "gate_open")
	check(gate.size() > 0 and m.door_state(gate[0]) == "barred", "the chained gate shows as barred")
	# Keys on the map: a room entered tonight shows a key still lying there; Debug shows them all
	var lying: Dictionary = main.keys_lying()
	check(lying.has("key_vespers"), "tonight's Vespers Key lies somewhere (%s)" % [lying])
	var kroom: String = lying.get("key_vespers", "")
	check(not m.marks().get(kroom, {}).has("key"), "a key's room isn't marked before anyone has been in it tonight")
	gs.debug.keys_on_map = true
	check(m.marks().get(kroom, {}).has("key"), "Debug > Keys on the map marks every key's room")
	# A key's room nothing drawn reaches gets faint dots toward it in Debug, and only in Debug
	var floating: Array = m.marks().keys().filter(func(n) -> bool:
		return m.marks()[n].has("key") and not m.known(n) and n != main._room and not m._next_to_mapped(n))
	var hints: Array = m.hint_links()
	check(not floating.is_empty(), "with every key shown, some key's room floats on the plan (%s)" % [floating])
	var reached := func(n: String) -> bool: return hints.any(func(l) -> bool: return l.a == n or l.b == n)
	check(floating.all(func(n) -> bool: return reached.call(n)), "Debug draws dots toward every key's room that floats (%d dotted doors)" % hints.size())
	check(hints.all(func(l) -> bool: return not m.known(l.a) and not m.known(l.b) and l.a != main._room and l.b != main._room),
		"the dots never go over a door the map already draws")
	var linked := func(l: Dictionary) -> bool: return m.links().any(func(x) -> bool: return (x.a == l.a and x.b == l.b) or (x.a == l.b and x.b == l.a))
	check(hints.all(linked), "the dots follow real doors")
	gs.debug.keys_on_map = false
	check(m.hint_links().is_empty(), "with Debug's keys off, no dots")
	gs.log_event("room", {"room": kroom})
	check(m.marks().get(kroom, {}).has("key"), "once you've been in its room tonight, the key shows on the map")
	check(m.legend_rows({"key": true}).any(func(r) -> bool: return r[1] == "A key lies here"), "the legend explains the key mark")
	gs.log_event("room_cleared", {"room": "Chapel"})
	check(m.marks().get("Chapel", {}).has("quiet"), "a cleared room gets the put-to-rest mark")
	# The plan fits however many rooms there are
	var big := {}
	for col in 9:
		for row in 6:
			big["%d,%d" % [col, row]] = {"col": col, "row": row, "size": Vector2(12, 12), "box": AABB()}
	for n in big:
		m.mark(n)   # the plan is sized to what's been surveyed: here, all of it
	m._fit(big)
	var area: Rect2 = m.plan_area()
	var inside := true
	for n in big:
		inside = inside and area.grow(1).encloses(m._rect_of(big[n]))
	check(inside, "a 9 by 6 plan still fits beside the legend")
	m._fit(m.rooms())
	m.mark("Chapel")
	check(m.mapped("Chapel") and gs.meta.mapped.has("Chapel"), "a mapped room is remembered for later reporters")
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(fails)

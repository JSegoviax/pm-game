extends SceneTree
## Headless test: the Warden's Cell (v0.9.36, Jaime: "I can't go into that hole/vault"). When the
## Seal Chamber's stone is rolled aside, the opening behind it leads into a small room: the
## warden's cot with his card on it, a box of rounds, cameras that show the whole room, a place on
## the map by the Seal Chamber, and no one waiting in it. The sealed stone leads nowhere.
## Run: godot --headless --path . -s tests/test_wardens_cell.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const CELL := "Warden's Cell"
const SEED := 1000   # a night whose Seal Chamber has its stone rolled aside
var gs

func night(seed: int) -> Node:
	gs.reset_all(); gs.force_seed = seed; gs.pending = "night"; gs.tutorial_seen = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(3)
	return main

func gone(main: Node) -> void:
	main.queue_free()
	await process_frame
	await process_frame

func prompt_near(main: Node, text: String) -> Dictionary:
	for it in main.interactables:
		if (it.prompt as Callable).call() == text:
			return it
	return {}

func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	gs = root.get_node("GameState")
	var main = await night(SEED)
	check(main._layout.get("Seal Chamber", "") == "broken", "night %d: the Seal Chamber's stone is rolled aside" % SEED)
	check(main.random_rooms.has(CELL) and main._bounds.has(CELL), "the opening leads into the Warden's Cell")
	var box: AABB = main._bounds.get(CELL, AABB())
	var seal: AABB = main._bounds.get("Seal Chamber", AABB())
	check(not box.intersects(seal) and box.get_center().z < seal.position.z, "the cell is behind the Seal Chamber's north wall, not inside it")

	# The two sides of the opening, wired to each other
	var holes: Array = main.doors.filter(func(d) -> bool: return d.style == "hole")
	check(holes.size() == 2, "one opening on each side (%d)" % holes.size())
	check(holes.any(func(d) -> bool: return d.to_room == CELL) and holes.any(func(d) -> bool: return d.to_room == "Seal Chamber"),
		"one leads into the cell, the other back to the Seal Chamber")
	var into := prompt_near(main, "Climb through the opening")
	check(not into.is_empty() and seal.grow(0.6).has_point(into.pos.call() + Vector3(0, 0.5, 0)), "the Seal Chamber's side says Climb through the opening")
	var back := prompt_near(main, "Climb back out")
	check(not back.is_empty() and box.grow(0.6).has_point(back.pos.call() + Vector3(0, 0.5, 0)), "the cell's side says Climb back out")

	# What's in it
	check(main.lore.placed.has("warden_cell"), "the warden's card lies in the cell")
	if main.lore.placed.has("warden_cell"):
		var card: Node3D = main.lore.placed.warden_cell.node
		check(box.has_point(card.global_position) and card.global_position.y - box.position.y > 1.3, "on his cot, off the floor (%s)" % card.global_position)
	check(main.lore.text("warden_cell").contains("hooks are empty"), "the card says what the empty hooks mean")
	var rounds: Array = main.interactables.filter(func(it) -> bool:
		return (it.prompt as Callable).call() == "Pick up" and box.has_point(it.pos.call()))
	check(rounds.size() == 1, "one thing to pick up in the cell (%d)" % rounds.size())
	check(main.residents.all(func(r) -> bool: return not box.grow(0.5).has_point(r.global_position)), "nobody waits in the cell")
	check(main._spots.get(CELL, []).is_empty(), "and nowhere for anyone to stand")

	# The cameras show it, and the map has it by the Seal Chamber
	var pts: Array = main._floor_points(CELL)
	var seen := 0
	for p in pts:
		var cam: Camera3D = main._camera_for(p)
		if cam != null and main._cam_sees(cam, p + Vector3(0, 1.0, 0)):
			seen += 1
	check(not pts.is_empty() and seen * 10 >= pts.size() * 9, "the cell's cameras show it (%d of %d)" % [seen, pts.size()])
	var m = main.map_screen
	var rooms: Dictionary = m.rooms()
	check(rooms.has(CELL), "the cell is on the map")
	if rooms.has(CELL):
		var a := Vector2(rooms[CELL].col, rooms[CELL].row)
		var b := Vector2(rooms["Seal Chamber"].col, rooms["Seal Chamber"].row)
		check(absf(a.x - b.x) + absf(a.y - b.y) <= 2.0, "next to the Seal Chamber, or one cell past it (%s, %s)" % [a, b])
	check(m.links().any(func(l) -> bool: return (l.a == CELL and l.b == "Seal Chamber") or (l.b == CELL and l.a == "Seal Chamber")),
		"the map draws the opening as a door")

	# Through it and back
	main.player.global_position = into.pos.call() + Vector3(0, 0.05, 0.9)
	await frames(2)
	into.action.call()
	for i in 240:
		if main._room == CELL and not main._busy: break
		await physics_frame
	check(main._room == CELL and box.has_point(main.player.global_position + Vector3(0, 0.5, 0)), "climbing through puts the reporter in the cell")
	main.player.global_position = back.pos.call() + Vector3(0, 0.05, -0.9)
	await frames(2)
	back.action.call()
	for i in 240:
		if main._room == "Seal Chamber" and not main._busy: break
		await physics_frame
	check(main._room == "Seal Chamber", "climbing back out puts the reporter in the Seal Chamber")
	await gone(main)

	# A night whose stone is still in place: no opening, no cell
	var sealed := -1
	for s in range(1001, 1040):
		main = await night(s)
		var v: String = main._layout.get("Seal Chamber", "")
		if v == "sealed":
			sealed = s
			check(not main.random_rooms.has(CELL) and main.doors.all(func(d) -> bool: return d.style != "hole"),
				"night %d: the sealed stone opens on nothing" % s)
			await gone(main)
			break
		await gone(main)
	check(sealed >= 0, "found a night with the stone in place")
	print("RESULT: %s (FAILS: %d)" % ["ok" if fails == 0 else "failed", fails])
	quit(1 if fails > 0 else 0)

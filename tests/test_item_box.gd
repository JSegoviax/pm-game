extends SceneTree
## Headless test: the item boxes and the pick-up screen (v0.9.26). Every safe room has an item
## box, and they all open on the same space; things go in and come out as they were (rounds keep
## their count, a weapon its uses, a shotgun brings no free shells); the box is kept by a paused
## night and empty for the next reporter. Picking anything up shows it first, with Pick up and
## Leave it, and Swap when your hands are full, which leaves something of yours on the floor in
## its place, to be picked up again later (also kept by a paused night).
## Run: godot --headless --path . -s tests/test_item_box.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

var gs


func night(seed: int) -> Node:
	gs.force_seed = seed
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(3)
	return main


func full_hands() -> void:
	gs.inventory.clear(); gs.ammo = 0; gs.shells = 0; gs.equipped = ""; gs.wear = {}
	gs.packs = []
	for id in ["pipe", "field_dressing", "field_dressing", "field_dressing", "field_dressing", "field_dressing", "field_dressing", "field_dressing"]:
		gs.inventory.append(id)
	gs.wear["pipe"] = 3


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	gs = root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true

	# 1. The box itself, in GameState
	gs.new_night()
	check(gs.box.is_empty() and gs.dropped.is_empty(), "a new night starts with an empty box and nothing left lying about")
	gs.add_item("pipe")
	gs.wear["pipe"] = 2
	gs.add_item("revolver")
	gs.add_item("rounds")
	gs.add_item("rounds")
	check(gs.equipped == "pipe" and gs.ammo == 6, "carrying a pipe (in hand), a revolver and six rounds")
	gs.box_put("pipe")
	check(not gs.has_item("pipe") and gs.box.size() == 1 and int(gs.box[0].wear) == 2, "the pipe goes in the box with its uses")
	check(gs.equipped == "revolver", "putting away the weapon in your hand takes up the next one you carry")
	gs.box_put(gs.ROUNDS)
	check(gs.ammo == 0 and not gs.inventory.has(gs.ROUNDS) and int(gs.box[1].n) == 6, "the rounds go in as one stack of six")
	gs.add_item("rounds")
	gs.box_put(gs.ROUNDS)
	check(gs.box.size() == 2 and int(gs.box[1].n) == 9, "more rounds join the stack already in the box")
	check(gs.stack_label(gs.box[1]) == "Revolver Rounds (9)" and gs.stack_label(gs.box[0]) == "Lead Pipe (2)" or gs.stack_label(gs.box[0]).ends_with("(2)"),
		"the box lists them with counts and uses (%s, %s)" % [gs.stack_label(gs.box[0]), gs.stack_label(gs.box[1])])
	check(gs.box_take(1) and gs.ammo == 9 and gs.inventory.has(gs.ROUNDS), "taking the rounds out gives all nine back")
	check(gs.box_take(0) and int(gs.wear["pipe"]) == 2, "the pipe comes back with the uses it had")
	gs.shells = 0
	gs.add_item("shotgun")
	check(gs.shells == 0 and gs.loaded("shotgun") == 2, "the shotgun off the rack is loaded: two shells in it, none loose")
	gs.box_put("shotgun")
	check(gs.shells == 0 and gs.stack_label(gs.box[gs.box.size() - 1]) == "Shotgun (2)", "it goes in the box with its two shells still in it (%s)" % gs.stack_label(gs.box[gs.box.size() - 1]))
	gs.box_take(gs.box.size() - 1)
	check(gs.has_item("shotgun") and gs.loaded("shotgun") == 2 and gs.shells == 0, "and comes out still loaded, with no free shells")
	if not gs.has_item("revolver"):
		gs.add_item("revolver")
	gs.set_loaded("revolver", 5)
	var rev: int = gs.box.size()
	gs.box_put("revolver")
	check(gs.loaded("revolver") == 0 and gs.stack_label(gs.box[rev]) == "Revolver (5)", "a revolver goes in with the rounds in its cylinder")
	gs.box_take(rev)
	check(gs.loaded("revolver") == 5, "and comes back out with them")
	# Packs of bandages go in and come out as packs
	gs.add_item("bandages"); gs.add_item("bandages")
	var at: int = gs.inventory.find("bandages")
	check(gs.pack_at(at) == 2 and gs.inventory.count("bandages") == 1, "two rolls make one pack")
	gs.box_put("bandages", at)
	check(not gs.has_item("bandages") and gs.stack_label(gs.box[gs.box.size() - 1]) == "Bandages (2)", "the pack goes in whole (%s)" % gs.stack_label(gs.box[gs.box.size() - 1]))
	gs.box_take(gs.box.size() - 1)
	check(gs.pack_at(gs.inventory.find("bandages")) == 2, "and comes out a pack of two")
	full_hands()
	gs.box.append({"id": "lamp_oil"} if gs.ITEMS.has("lamp_oil") else {"id": "key_east"})
	check(not gs.box_take(0) and gs.box.size() == 1, "with your hands full nothing comes out")
	check(not gs.fits("key_east") and gs.fits("key_vespers") if gs.ITEMS.has("key_vespers") else not gs.fits("key_east"), "a full case has no room for a key, but the key ring always does")
	gs.ammo = 0
	check(not gs.fits("rounds"), "no room for rounds with no slot of them and the case full")

	# 2. Swapping leaves your item on the floor, where it can be picked up again
	full_hands()
	var st: Dictionary = gs.drop_item("pipe", Vector3(1, 0.5, 2))
	check(gs.inventory.size() == 7 and gs.dropped.size() == 1 and int(st.wear) == 3, "a swap leaves the pipe on the floor with its uses")
	check(gs.take_dropped(str(st.key)) and gs.dropped.is_empty() and int(gs.wear["pipe"]) == 3, "and it can be picked up again as it was")

	# 3. A paused night keeps the box and what's on the floor; the next reporter finds the box empty
	gs.box = [{"id": "pipe", "wear": 1}, {"id": "rounds", "n": 4}]
	gs.dropped = [{"id": "bandages", "pos": [1.0, 2.0, 3.0], "key": "k1"}]
	gs.save_game(Vector3.ZERO, 0.0, 5)
	gs.box = []
	gs.dropped = []
	check(gs.load_game(), "the paused night loads")
	check(gs.box.size() == 2 and int(gs.box[0].wear) == 1 and int(gs.box[1].n) == 4 and typeof(gs.box[1].n) == TYPE_INT, "the box comes back as it was")
	check(gs.dropped.size() == 1 and str(gs.dropped[0].key) == "k1" and is_equal_approx(float(gs.dropped[0].pos[2]), 3.0), "so does what a swap left on the floor")
	gs.clear_save()
	gs.new_night()
	check(gs.box.is_empty() and gs.dropped.is_empty(), "the next reporter's box is empty")

	# 4. Every safe room has a box, standing clear of everything else
	var shapes_ok := true
	var bad := []
	var seen_rooms := {}
	var main: Node
	for seed in [11, 22, 33, 44, 55, 66, 77, 99, 111, 222, 333, 444, 555, 666, 777, 88]:
		gs.reset_all()
		gs.tutorial_seen = true
		main = await night(seed)
		var save_rooms := {}
		for it in main.interactables:
			if str(it.prompt.call()) in ["Use typewriter", "Use telex"]:
				save_rooms[main._room_at(it.pos.call())] = true
		var box_rooms := {}
		var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
		for b: Node3D in main.item_boxes:
			var room: String = main._room_at(b.global_position + Vector3(0, 0.1, 0))
			box_rooms[room] = true
			seen_rooms["%s %s" % [room, b.position]] = true
			# Nothing else inside it: the box's own shape, a little smaller, touches nothing
			var q := PhysicsShapeQueryParameters3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(0.7, 0.4, 0.36)
			q.shape = shape
			q.transform = Transform3D(b.global_basis, b.global_position + Vector3(0, 0.27, 0))
			var hits := space.intersect_shape(q, 8)
			var others := hits.filter(func(h) -> bool: return not (h.collider as Node3D).global_position.is_equal_approx(b.global_position + Vector3(0, 0.25, 0)))
			if not others.is_empty():
				bad.append("%s (night %d): box overlaps %s" % [room, seed, others.map(func(h) -> String: return str(h.collider.get_parent().name) + "/" + str(h.collider.name))])
			# Room to stand in front of it and open it
			var stand := SphereShape3D.new()
			stand.radius = 0.25
			var q2 := PhysicsShapeQueryParameters3D.new()
			q2.shape = stand
			var front: Vector3 = b.global_position + b.global_basis.z * 0.7 + Vector3(0, 0.9, 0)
			q2.transform = Transform3D(Basis(), front)
			if not space.intersect_shape(q2, 4).is_empty():
				bad.append("%s (night %d): no room to stand at its front" % [room, seed])
			if main._room_at(front - Vector3(0, 0.9, 0)) != room:
				bad.append("%s (night %d): its front faces out of the room" % [room, seed])
			# Not in a doorway
			for d in main.doors:
				var dp: Vector3 = d.pos
				if Vector2(dp.x - b.global_position.x, dp.z - b.global_position.z).length() < 1.1:
					bad.append("%s (night %d): box in front of a door" % [room, seed])
		var missing: Array = save_rooms.keys().filter(func(r) -> bool: return not box_rooms.has(r))
		check(missing.is_empty() and main.item_boxes.size() == save_rooms.size(),
			"night %d: an item box in every room with a typewriter (%d): %s" % [seed, save_rooms.size(), "all" if missing.is_empty() else "missing in %s" % [missing]])
		if seed != 88:
			main.queue_free()
			await frames(3)
	check(bad.is_empty(), "every box stands clear of the furniture and the doors, with room in front of it %s" % [bad])
	print("  box placements seen: %d %s" % [seen_rooms.size(), seen_rooms.keys()])

	# 5. Opening a box: put something in, take it out, from another box
	var hud = main.hud
	gs.inventory.clear(); gs.ammo = 0; gs.box = []; gs.equipped = ""
	gs.add_item("bandages")
	var boxes: Array = main.interactables.filter(func(e) -> bool: return e.get("item_box", false))
	check(boxes.size() == main.item_boxes.size() and str(boxes[0].prompt.call()) == "Open the item box", "each box can be opened")
	main._busy = false
	boxes[0].action.call()
	var bx = main.box_ui
	check(bx.visible and main._busy and main.get_tree().paused, "it opens the box screen, the game paused")
	check(bx.size_of(1) == gs.max_slots() and bx.stack_in(1, 0).id == "bandages" and bx.stack_in(0, 0).is_empty(),
		"your things on the right, the empty box on the left")
	bx.side = 1; bx.sel = 0
	check(bx.move_selected() and gs.box.size() == 1 and not gs.has_item("bandages"), "A puts the thing under the cursor in the box")
	check(bx._name.text == "" and bx._note_l.text.contains("put the Bandages"), "and says so")
	bx.step(-1, 0)
	check(bx.side == 0 and bx.sel == 3, "left from your first slot crosses to the box's last column")
	bx.step(-3, 0)
	check(bx.side == 0 and bx.sel == 0 and bx.stack_in(0, 0).id == "bandages", "and on to what's in it")
	bx.step(1, 0); bx.step(1, 0); bx.step(1, 0); bx.step(1, 0)
	check(bx.side == 1 and bx.sel == 0, "right from the box's last column crosses back")
	bx.close()
	await frames(2)
	check(not bx.visible and not main._busy and not main.get_tree().paused, "closing the box gives you back control")
	boxes[boxes.size() - 1].action.call()
	check(bx.stack_in(0, 0).get("id", "") == "bandages", "another box opens on the same things")
	bx.side = 0; bx.sel = 0
	check(bx.move_selected() and gs.has_item("bandages") and gs.box.is_empty(), "and it comes out of that one")
	# Counts: rounds show how many, and stay one stack in the box
	gs.ammo = 12
	var rs := -1
	for i in gs.inventory.size():
		if gs.inventory[i] == gs.ROUNDS:
			rs = i
	if rs >= 0:
		bx.side = 1; bx.sel = rs
		bx._refresh()
		check(bx._cells[1][rs].badge.text == "12", "rounds show their count (%s)" % bx._cells[1][rs].badge.text)
		bx.move_selected()
		check(bx._cells[0][0].badge.text == "12" or bx._cells[0][1].badge.text == "12", "and keep it in the box")
	full_hands()
	gs.box = [{"id": "pipe", "wear": 5}]
	bx._refresh()
	bx.side = 0; bx.sel = 0
	check(not bx.move_selected() and gs.box.size() == 1 and bx._note_l.text.contains("hands are full"), "hands full: nothing comes out")
	bx.close()
	await frames(2)
	gs.inventory.clear(); gs.ammo = 0; gs.box = []

	# 6. The pick-up screen
	var pick = null
	for it in main.interactables:
		if str(it.prompt.call()) == "Pick up" and not it.has("lead"):
			pick = it
			break
	check(pick != null, "there's something to pick up tonight")
	if pick != null:
		var before: int = main.interactables.size()
		full_hands()
		main._busy = false
		pick.action.call()
		await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
		check(hud._options == ["Swap", "Leave it"] and hud._picture != null and hud._menu_sub.text.contains("hands are full"), "hands full: the item is shown, with Swap and Leave it (%s)" % [hud._options])
		hud._picked.emit(1)
		check(gs.inventory.size() == 8 and main.interactables.has(pick), "Leave it leaves it where it was")
		pick.action.call()
		await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
		hud._picked.emit(0)
		check(hud._menu_title.text == "Leave what in its place?" and str(hud._options[0]).begins_with("Lead Pipe"), "Swap asks what of yours to leave (%s)" % [hud._options])
		hud._picked.emit(0)
		check(not gs.has_item("pipe") and gs.dropped.size() == 1 and not main.interactables.has(pick), "the pipe is left and the item taken")
		var left = null
		for it in main.interactables:
			if str(it.prompt.call()) == "Pick up" and (it.pos.call() as Vector3).distance_to(pick.pos.call()) < 0.01:
				left = it
		check(left != null and main.interactables.size() == before, "the pipe lies where the item was, ready to pick up")
		gs.inventory.pop_back()
		if left != null:
			left.action.call()
			await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
			check(hud._options == ["Pick up", "Leave it"], "with a free slot: Pick up and Leave it")
			hud._picked.emit(0)
			check(gs.has_item("pipe") and int(gs.wear["pipe"]) == 3 and gs.dropped.is_empty(), "the pipe comes back with its uses")
		check(not main._busy and not main.get_tree().paused, "the screen gives you back control")

	gs.reset_all()
	print("\nDONE: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)

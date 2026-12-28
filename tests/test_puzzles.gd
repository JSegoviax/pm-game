extends SceneTree
## Headless test: the compound's puzzles and the item screen.
## On every layout of the rooms they're in, each puzzle can be reached from open floor, its clues
## add up to exactly one answer, and it can be solved with the menu buttons alone (the stick and
## A, as on the Steam Deck). The rewards open what they should, come back on a later night until
## they're used, and the Sanctum door takes all three seals. On the item screen, every item that
## hides something says so, and turning it over and looking closer finds it.
## Run: godot --headless --path . -s tests/test_puzzles.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func ticks(n: int) -> void:
	for i in n: await process_frame
## One press of a button, held for two frames the way a thumb would (menus read it per frame).
func tap(action: String) -> void:
	Input.action_press(action); await ticks(2); Input.action_release(action); await ticks(3)
func taps(action: String, n: int) -> void:
	for i in n: await tap(action)

var gs
var rec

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
	var step := 0.12
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			if Vector2(x, z).length() <= r - 0.02:
				var at := Vector3(p.x + x, p.y, p.z + z)
				var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0, 2.5, 0), at + Vector3(0, -1.0, 0))
				ray.exclude = [main.player.get_rid()]
				var hit := space.intersect_ray(ray)
				if not hit.is_empty() and hit.position.y < p.y + 0.15:
					q.transform = Transform3D(Basis(), hit.position + Vector3(0, 0.9, 0))
					if space.intersect_shape(q, 1).is_empty() and winner(main, hit.position) == entry:
						return true
			z += step
		x += step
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

## The pickup lying nearest `pos`, if there's one within half a metre.
func pickup_at(main: Node, pos: Vector3):
	for it in main.interactables:
		if str(it.prompt.call()) == "Pick up" and (it.pos.call() as Vector3).distance_to(pos) < 0.5:
			return it
	return null

func sanctum_door(main: Node):
	var at: Vector3 = main.CHOIR + Vector3(0, 0, -6.94)
	for it in main.interactables:
		if (it.pos.call() as Vector3).distance_to(at) < 0.3:
			return it
	return null

func reset_world() -> void:
	for k in ["hymns_set", "donor_open", "drawer12_open", "tomb_open", "sanctum_open", "seal_word_set", "seal_blood_set", "seal_bone_set", "door_infirmary_open"]:
		gs.meta.world.erase(k)


func _initialize() -> void:
	gs = root.get_node("GameState")
	rec = root.get_node("Recorder")
	gs.reset_all()

	# 1. Clues, answers and reach, over many nights, until every layout has come up
	var want := {"Welcome Hall": 2, "Chapel": 3, "Cold Storage": 2, "Ossuary": 2, "Dormitory": 2}
	var seen := {}
	var bad_clues := []
	var bad_reach := []
	var nights := 0
	for i in 24:
		var seed := 4000 + i * 7717
		var main = await night(seed)
		nights += 1
		var pz = main.puzzles
		for room in want:
			seen["%s/%s" % [room, main._layout.get(room, "?")]] = true
		# Hymns: the notice names three hymns, the hymnal numbers them, the board wants those numbers
		var order_ok: bool = pz.hymns.order.size() == 3
		for k in 3:
			var t: String = pz.hymns.order[k]
			order_ok = order_ok and pz.order_text().contains(t) and pz.hymnal_text().contains("%2d  %s" % [pz.hymns.answer[k], t])
		if not order_ok:
			bad_clues.append("seed %d hymns" % seed)
		# Donors: the guest book seats all five, and the top three are on the wall
		var book: String = pz.guest_book_text()
		var donor_ok: bool = pz.donor.wall.size() == 5
		for n in pz.donor.wall:
			donor_ok = donor_ok and book.contains(n)
		if not donor_ok or book.find(pz.donor.rank[0]) > book.find(pz.donor.rank[1]) or book.find(pz.donor.rank[1]) > book.find(pz.donor.rank[2]):
			bad_clues.append("seed %d donors" % seed)
		# Coolant: the tag's temperature can be reached, and the placard says what each valve does
		var reachable_t := false
		for a in 4:
			for b in 4:
				for c in 4:
					if pz.cold.start + pz.cold.w[0] * a + pz.cold.w[1] * b + pz.cold.w[2] * c == pz.cold.target:
						reachable_t = true
		var plac: String = pz.coolant_placard()
		if not reachable_t or not pz.drawer_tag().contains("%d°C" % pz.cold.target) or not plac.contains(str(-pz.cold.w[0])) or not plac.contains(str(pz.cold.w[2])):
			bad_clues.append("seed %d coolant" % seed)
		# Niches: the riddle picks out exactly one founder, and it's the answer
		var matches := []
		var years := {}
		for k in 8:
			var n: Dictionary = pz.ossuary.niches[k]
			years[n.year] = true
			if pz.ossuary.riddle.contains(pz.WORK[n.work][0]):
				matches.append(k)
		var first: bool = pz.ossuary.riddle.ends_with("first.")
		var pick := -1
		if matches.size() == 2:
			var a: int = matches[0]
			var b: int = matches[1]
			pick = a if (pz.ossuary.niches[a].year < pz.ossuary.niches[b].year) == first else b
		if years.size() != 8 or matches.size() != 2 or pick != pz.ossuary.answer:
			bad_clues.append("seed %d niches %s" % [seed, matches])
		# Debug > Tonight's answers: its valve turns reach the tag, and its niche is the riddle's founder
		var dt: Array = pz.coolant_turns()
		var ans: String = pz.answers_page()
		if dt.size() != 3 or pz.cold.start + pz.cold.w[0] * dt[0] + pz.cold.w[1] * dt[1] + pz.cold.w[2] * dt[2] != pz.cold.target \
				or not ans.contains(str(pz.ossuary.niches[int(pz.ossuary.answer)].name)) or not ans.contains("%d, %d, %d" % pz.hymns.answer):
			bad_clues.append("seed %d debug answers" % seed)
		# ...and it says which room each hour key lies in tonight
		var lying: Dictionary = main.keys_lying()
		for k in ["key_vespers", "key_compline", "key_matins", "key_lauds"]:
			if not lying.has(k) or not ans.contains("Key: in the " + str(lying[k])):
				bad_clues.append("seed %d debug answers: %s" % [seed, k])
		# Every puzzle's interactables can be stood at and used
		for key in pz.entries:
			if key == "drawer_12":
				continue   # nothing to look at until it's open: checked with the coolant panel, below
			if not reachable(main, pz.entries[key]):
				bad_reach.append("seed %d %s (%s/%s)" % [seed, key, main._layout.get("Ossuary"), main._layout.get("Cold Storage")])
		var door = sanctum_door(main)
		if door == null or not reachable(main, door):
			bad_reach.append("seed %d sanctum door" % seed)
		await gone(main)
		if seen.size() >= 11 and i >= 11:
			break
	check(seen.size() >= 11, "every layout of the puzzle rooms came up in %d nights: %s" % [nights, seen.keys()])
	check(bad_clues.is_empty(), "every night's clues add up to exactly one answer %s" % [bad_clues])
	check(bad_reach.is_empty(), "every puzzle, clue and the Sanctum door can be reached and used %s" % [bad_reach])

	# 2. Solving each puzzle with the menu buttons, on one night
	reset_world()
	var main = await night(5150)
	var pz = main.puzzles
	check(not gs.has_item("key_infirmary") and pickup_at(main, pz._reliquary_spot()) == null, "the reliquary is shut and the infirmary key isn't lying anywhere")

	# The hymn board: right on each wheel to the number, down to the next
	pz.entries.hymn_board.action.call()
	await ticks(10)
	for k in 3:
		await taps("turn_right", int(pz.hymns.answer[k]))
		await tap("move_back")
	await tap("interact")   # "Leave the board"
	await frames(6)
	check(gs.world("hymns_set") and pz.board_right(), "hymn board solved with the stick and A (%s)" % [pz.hymns.answer])
	var key = pickup_at(main, pz._reliquary_spot())
	check(key != null, "the reliquary opens on the Infirmary Key")
	if key:
		key.action.call()
		await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
		main.hud._picked.emit(0)   # the pick-up screen: Pick up
		await frames(2)
	check(gs.has_item("key_infirmary"), "the Infirmary Key can be picked up")

	# A wrong board does nothing
	gs.meta.world.erase("hymns_set")
	gs.flags["hymn_0"] = posmod(int(pz.hymns.answer[0]), 12) + 1
	check(not pz.board_right(), "a wrong hymn number doesn't open the reliquary")
	gs.remember("hymns_set")

	# The donor wall: press the top three, biggest first
	pz.entries.donor_wall.action.call()
	await ticks(10)
	for k in 3:
		await taps("move_back", pz.donor.wall.find(pz.donor.rank[k]))
		await tap("interact")
		await frames(4)
	await frames(6)
	check(gs.world("donor_open"), "donor wall solved by pressing %s" % [pz.donor.rank.slice(0, 3)])
	var seal = pickup_at(main, pz._donor_drawer_spot())
	check(seal != null, "the drawer under the plaques holds the Seal of the Word")
	if seal:
		seal.action.call()
		await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
		main.hud._picked.emit(0)   # the pick-up screen: Pick up
		await frames(2)

	# The coolant panel: turn each valve, then step away
	var turns := []
	for a in 4:
		for b in 4:
			for c in 4:
				if turns.is_empty() and pz.cold.start + pz.cold.w[0] * a + pz.cold.w[1] * b + pz.cold.w[2] * c == pz.cold.target:
					turns = [a, b, c]
	pz.entries.coolant_panel.action.call()
	await ticks(10)
	for k in 3:
		await taps("turn_right", turns[k])
		await tap("move_back")
	await tap("cancel")
	await frames(6)
	check(gs.world("drawer12_open") and pz.temperature() == pz.cold.target, "coolant panel set to %d°C with valves %s" % [pz.cold.target, turns])
	await frames(3)
	check(reachable(main, pz.entries.drawer_12), "the open drawer can be looked into (%s)" % main._layout.get("Cold Storage"))
	seal = pickup_at(main, pz._drawer_spot())
	check(seal != null, "drawer 12 holds the Seal of the Blood")
	if seal:
		seal.action.call()
		await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
		main.hud._picked.emit(0)   # the pick-up screen: Pick up
		await frames(2)

	# The niches: a wrong skull falls and makes a noise; the right one opens the tomb
	var wrong := (int(pz.ossuary.answer) + 1) % 8
	var noises: int = gs.count_events("noise")
	pz.entries["niche_%d" % wrong].action.call()
	await frames(6)
	await tap("interact")
	await frames(6)
	check(gs.count_events("noise") == noises + 1 and not gs.world("tomb_open"), "a wrong skull falls, loud, and the tomb stays shut")
	pz.entries["niche_%d" % pz.ossuary.answer].action.call()
	await frames(6)
	await tap("interact")
	await frames(6)
	check(gs.world("tomb_open"), "the right skull opens the founders' tomb")
	seal = pickup_at(main, pz._tomb_spot())
	check(seal != null, "the Seal of the Bone lies by the tomb")
	if seal:
		seal.action.call()
		await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
		main.hud._picked.emit(0)   # the pick-up screen: Pick up
		await frames(2)
	check(gs.has_item("seal_word") and gs.has_item("seal_blood") and gs.has_item("seal_bone"), "all three seals carried")

	# The Sanctum door takes them one by one, then opens
	var door = sanctum_door(main)
	check(str(door.prompt.call()).begins_with("Set the"), "the Sanctum door offers to take a seal")
	for k in 3:
		main._busy = false
		door.action.call()
		await frames(3)
	check(gs.world("sanctum_open") and pz.seals_set() == 3 and not gs.has_item("seal_bone"), "the Sanctum door opens with all three seals set")
	check(str(door.prompt.call()) == "Open door", "and then it's an ordinary door")
	await gone(main)

	# 3. A reward nobody used comes back the next night; a used one doesn't
	reset_world()
	for k in ["hymns_set", "donor_open", "seal_word_set"]:
		gs.remember(k)
	gs.new_night()
	main = await night(6262)
	pz = main.puzzles
	check(pickup_at(main, pz._reliquary_spot()) != null, "next night: the Infirmary Key is back in the reliquary, since the door's still locked")
	check(pickup_at(main, pz._donor_drawer_spot()) == null, "next night: a seal already set in the door doesn't come back")
	check(str(sanctum_door(main).prompt.call()) == "Examine door", "next night: the Sanctum door is still shut with one of three seals")

	# 4. The item screen: secrets are hinted at, and found by turning the item over
	var hint_words := ["other side", "back", "underside", "inside", "under the", "wrong", "heavier"]
	var unhinted := []
	for id in gs.ITEMS:
		var it: Dictionary = gs.ITEMS[id]
		if it.has("secret") and hint_words.filter(func(w) -> bool: return str(it.desc).contains(w)).is_empty():
			unhinted.append(id)
	check(unhinted.is_empty(), "every item with a secret hints at it in its description %s" % [unhinted])
	gs.inventory.clear()
	gs.ammo = 0
	gs.add_item("pipe")
	gs.add_item("pocket_hymnal")
	var inv = main.inventory_ui
	inv.open()
	await ticks(6)
	await tap("turn_right")          # the second slot: the hymnal
	await tap("interact")            # its menu: Use, Examine, Back
	await tap("move_back")
	await tap("interact")            # Examine
	await frames(4)
	check(inv._mode == "examine" and inv._pivot.get_child_count() > 0, "examining shows the item as a model")
	await tap("interact")            # look closer, still face up
	check(not gs.flags.get("secret_pocket_hymnal", false), "looking at the face finds nothing")
	Input.action_press("move_forward")   # tip it back until the underside faces you
	for k in 180:
		await process_frame
		if inv.facing_secret(): break
	await frames(3)
	Input.action_release("move_forward")
	await frames(3)
	await tap("interact")
	check(gs.flags.get("secret_pocket_hymnal", false) and not gs.has_item("pocket_hymnal") and gs.ammo == 3, "turning the hymnal over and looking closer finds the rounds hidden in it")
	await tap("cancel")
	await tap("cancel")
	check(not inv.visible and not paused, "the item screen closes with B")
	# Every other secret can be found the same way
	var missed := []
	for id in gs.ITEMS:
		if not gs.ITEMS[id].has("secret") or gs.ITEMS[id].has("gives"):
			continue
		gs.inventory.clear()
		gs.key_ring.clear()
		gs.add_item(id)
		# An hour key goes on the key ring, beside the folder, not in a slot
		inv._sel = inv.RING_SLOT + gs.key_ring.find(id) if gs.key_ring.has(id) else 0
		inv.open()
		inv.examine()
		inv.set_angle(0.0, -PI / 2)
		inv.look_closer()
		if not gs.flags.get("secret_" + id, false) or not inv._desc.text.contains(str(gs.ITEMS[id].secret).substr(0, 20)):
			missed.append(id)
		inv.close()
	check(missed.is_empty(), "every item's secret can be found and is shown in its description %s" % [missed])
	gs.inventory.clear()
	gs.key_ring.clear()
	gs.add_item("key_vespers")
	gs.add_item("key_lauds")
	inv._sel = 0
	inv.open()
	check(inv._ring[0].panel.visible and inv._ring[0].label.text == "V" and inv._ring[1].label.text == "L" and not inv._ring[2].panel.visible, "the key ring shows its hour keys beside the folder")
	inv._sel = inv.RING_SLOT + 1
	inv.open_menu()
	check(inv._menu_opts == ["Examine", "Back"] and inv._selected_id() == "key_lauds", "an hour key on the ring can be examined")
	inv.close()
	gs.key_ring.clear()
	await gone(main)

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

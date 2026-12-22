extends SceneTree
## Headless test (v0.9.31): eight item slots, packs of bandages and the satchel. Bandages picked up
## top up a pack until it holds three rolls, then start another; two packs combine up to three;
## using one takes one roll. The Canvas Satchel, out in the open part of the lab, gives two more
## slots. Saved at a typewriter wearing it, the compound keeps it (v0.9.32): every later reporter
## has ten slots and the satchel isn't put out again, with every other pick-up where it was.
## Found but never saved, the next reporter starts with eight again. A paused night keeps the
## packs and the satchel.
## Run: godot --headless --path . -s tests/test_packs.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func ticks(n: int) -> void:
	for i in n: await process_frame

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


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	gs = root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true
	var C = load("res://scripts/combine.gd")

	# 1. Eight slots
	gs.new_night()
	check(gs.MAX_SLOTS == 8 and gs.max_slots() == 8, "a reporter carries eight things")
	for id in ["pipe", "fire_axe", "iodine", "lamp_oil", "friction_tape", "clock_hand", "letter_opener", "field_dressing"]:
		gs.add_item(id)
	check(gs.inventory.size() == 8 and not gs.add_item("revolver"), "eight fill the case, a ninth doesn't fit")

	# 2. Bandages: up to three rolls a slot
	gs.inventory.clear(); gs.packs = []; gs.equipped = ""
	gs.add_item("pipe")
	for k in 3:
		gs.add_item("bandages")
	var b: int = gs.inventory.find("bandages")
	check(gs.inventory.count("bandages") == 1 and gs.pack_at(b) == 3, "three rolls picked up share one slot")
	check(gs.add_item("bandages") and gs.inventory.count("bandages") == 2 and gs.bandages_carried() == 4, "a fourth starts a new pack")
	var second: int = gs.inventory.rfind("bandages")
	check(gs.pack_at(second) == 1, "of one roll")
	var out: Dictionary = C.combine(b, second)
	check(not out.ok and str(out.text).contains("three"), "a full pack takes no more (%s)" % out.text)
	gs.use_one("bandages", b)
	check(gs.pack_at(b) == 2 and gs.bandages_carried() == 3, "using a pack takes one roll from it")
	out = C.combine(second, b)
	check(out.ok and gs.inventory.count("bandages") == 1 and gs.pack_at(gs.inventory.find("bandages")) == 3, "a roll and a pack of two combine into one pack of three (%s)" % out.text)
	gs.add_item("bandages"); gs.add_item("bandages")
	gs.set_pack(gs.inventory.find("bandages"), 2)
	out = C.combine(gs.inventory.find("bandages"), gs.inventory.rfind("bandages"))
	check(out.ok and gs.inventory.count("bandages") == 2 and gs.pack_at(gs.inventory.find("bandages")) == 3 and gs.pack_at(gs.inventory.rfind("bandages")) == 1,
		"two packs of two: one fills to three, one roll stays in the other (%s)" % out.text)
	# Bandages with iodine: a pack gives up one roll for the dressing
	gs.add_item("iodine")
	var full: int = gs.inventory.find("bandages")
	out = C.combine(full, gs.inventory.find("iodine"))
	check(out.ok and gs.has_item("field_dressing") and gs.bandages_carried() == 3 and not gs.has_item("iodine"),
		"iodine on a pack of three makes a field dressing and leaves two rolls (%d)" % gs.bandages_carried())
	# A full case still takes a roll if a pack has room
	gs.inventory.clear(); gs.packs = []
	for id in ["pipe", "fire_axe", "iodine", "lamp_oil", "friction_tape", "clock_hand", "letter_opener", "bandages"]:
		gs.add_item(id)
	check(gs.fits("bandages") and gs.add_item("bandages") and gs.inventory.size() == 8 and gs.bandages_carried() == 2, "a full case takes a roll into a pack with room")
	gs.add_item("bandages")
	check(not gs.fits("bandages") and not gs.add_item("bandages") and gs.bandages_carried() == 3, "but not once the pack is full")

	# 3. The satchel
	gs.inventory.clear(); gs.packs = []
	for id in ["pipe", "fire_axe", "iodine", "lamp_oil", "friction_tape", "clock_hand", "letter_opener", "field_dressing"]:
		gs.add_item(id)
	check(gs.fits("satchel") and gs.add_item("satchel"), "the satchel can be taken with full hands: it's worn, not carried")
	check(not gs.inventory.has("satchel") and gs.max_slots() == 10, "and makes ten slots")
	check(gs.add_item("revolver") and gs.add_item("bandages") and not gs.add_item("rounds") and gs.inventory.size() == 10, "two more things fit, then the case is full again")
	gs.save_game(Vector3.ZERO, 0.0, 5)
	gs.flags = {}
	gs.inventory.clear()
	check(gs.load_game() and gs.max_slots() == 10 and gs.inventory.size() == 10, "a paused night keeps the satchel and all ten things")
	gs.clear_save()
	check(gs.satchel_kept() and gs.world("satchel_kept"), "saving at a typewriter wearing it keeps it in the compound's memory")
	gs.new_night()
	check(gs.max_slots() == 10 and not gs.flags.get("satchel", false), "the next reporter starts with ten slots, without finding it again")
	gs.load_meta()
	check(gs.satchel_kept() and gs.max_slots() == 10, "it's written to the memory on disk, so it lasts past a restart")
	gs.reset_all()
	check(gs.max_slots() == 8 and not gs.satchel_kept(), "Start over takes it away again")
	gs.add_item("satchel")
	check(gs.max_slots() == 10 and not gs.satchel_kept(), "found but not yet saved: ten slots tonight, nothing kept")
	gs.new_night()
	check(gs.max_slots() == 8, "caught before a typewriter: the next reporter starts with eight slots")
	gs.reset_all(); gs.tutorial_seen = true

	# 4. Out in the compound
	var main: Node = await night(5150)
	var rec = root.get_node("Recorder")
	var at := str(rec.placed.get("satchel", ""))
	check(at != "", "the satchel is out there tonight (%s)" % at)
	var spot = null
	for m in main.markers if "markers" in main else []:
		if str(m.id) == at:
			spot = m
	if spot != null:
		check((spot.needs as Array).has("lab"), "in the lab (%s)" % [spot.needs])
	var look := Node3D.new()
	main._item_look(look, "satchel", "pack")
	check(look.get_child_count() > 0, "it has a model where it lies")
	look.free()
	main.queue_free()
	await frames(3)
	gs.reset_all(); gs.tutorial_seen = true
	main = await night(5150)
	check(str(rec.placed.get("satchel", "")) == at, "the same night puts it in the same place")
	# Picking it up, hands full
	var spot_pos := Vector3.INF
	for m in main.markers:
		if str(m.id) == at:
			spot_pos = m.pos
	var pick = null
	for it in main.interactables:
		if str(it.prompt.call()) == "Pick up" and (it.pos.call() as Vector3).distance_to(spot_pos) < 0.6:
			pick = it
	check(pick != null, "it can be picked up")
	if pick != null:
		gs.inventory.clear(); gs.packs = []
		for id in ["pipe", "fire_axe", "iodine", "lamp_oil", "friction_tape", "clock_hand", "letter_opener", "field_dressing"]:
			gs.add_item(id)
		main._busy = false
		pick.action.call()
		await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
		check(main.hud._options == ["Pick up", "Leave it"], "even with full hands it offers Pick up, not Swap (%s)" % [main.hud._options])
		main.hud._picked.emit(0)
		await frames(2)
		check(gs.max_slots() == 10 and gs.inventory.size() == 8 and not main.interactables.has(pick), "picked up: ten slots, nothing of yours left behind")
		check(main.hud._message.text.contains("carry 10"), "and it says so (%s)" % main.hud._message.text)
		gs.flags.erase("satchel")

	# 4b. Kept: the same night, with no satchel out and everything else where it was
	var placed_before: Dictionary = rec.placed.duplicate()
	main.queue_free()
	await frames(3)
	gs.reset_all(); gs.tutorial_seen = true
	gs.remember("satchel_kept")
	main = await night(5150)
	check(not rec.placed.has("satchel"), "once kept, the satchel isn't put out again")
	var moved := []
	for k in placed_before:
		if k != "satchel" and str(rec.placed.get(k, "")) != str(placed_before[k]):
			moved.append(k)
	check(moved.is_empty() and rec.placed.size() == placed_before.size() - 1, "and nothing else on the night moves (%s)" % [moved])
	var gone := true
	for it in main.interactables:
		if str(it.prompt.call()) == "Pick up" and (it.pos.call() as Vector3).distance_to(spot_pos) < 0.6:
			gone = false
	check(gone, "nothing to pick up where it lay")
	check(gs.max_slots() == 10, "and the reporter has ten slots from the start")
	gs.reset_all(); gs.tutorial_seen = true

	# 5. The item screen: eight slots in two rows of four, ten in two rows of five
	var inv = main.inventory_ui
	gs.inventory.clear(); gs.packs = []
	gs.add_item("pipe")
	gs.add_item("bandages"); gs.add_item("bandages")
	inv.open()
	await ticks(4)
	var shown: int = inv._slots.filter(func(s) -> bool: return s.panel.visible).size()
	check(shown == 8 and inv.FILES_SLOT == 8 and inv.COLS == 4, "eight slots on the item screen, four to a row (%d shown)" % shown)
	check(inv._slots[1].badge.text == "2", "the pack of bandages shows its rolls (%s)" % inv._slots[1].badge.text)
	inv._sel = 1
	inv._refresh("")
	check(inv._kind.text == "Medicine, 2 rolls", "and says so under the viewfinder (%s)" % inv._kind.text)
	main.player.health = 1
	inv.open_menu()
	inv.pick("Use")
	check(gs.bandages_carried() == 1 and gs.inventory.has("bandages"), "using it takes one roll and leaves the other")
	inv.close()
	gs.add_item("satchel")
	inv.open()
	await ticks(4)
	shown = inv._slots.filter(func(s) -> bool: return s.panel.visible).size()
	check(shown == 10 and inv.FILES_SLOT == 10 and inv.COLS == 5, "with the satchel, ten slots, five to a row (%d shown)" % shown)
	var right: float = 0.0
	for s in inv._slots:
		if s.panel.visible:
			right = maxf(right, s.panel.position.x + s.panel.size.x)
	check(right <= gs.ui_size().x, "and they fit on the screen (%.0f of %.0f)" % [right, gs.ui_size().x])
	inv.close()

	gs.reset_all()
	main.queue_free()
	await frames(3)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

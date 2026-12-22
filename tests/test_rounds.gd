extends SceneTree
## Headless test: revolver rounds are an item. Every round carried lies in one slot of the item
## screen with how many there are, however it was found (the hollow hymnal, loose rounds, a box,
## a second revolver); the slot empties with the last shot; and the rounds load the revolver.
## Run: godot --headless --path . -s tests/test_rounds.gd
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
	gs = root.get_node("GameState")
	gs.reset_all()
	gs.debug.infinite_ammo = false
	var C = load("res://scripts/combine.gd")
	var main = await night(5150)
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
	var inv = main.inventory_ui

	# 1. What Jaime found: the hollow hymnal's rounds are an item, in the hymnal's slot
	gs.inventory.clear()
	gs.ammo = 0
	for id in ["fire_axe", "bandages", "pocket_hymnal", "pipe"]:
		gs.add_item(id)
	inv._sel = 2
	inv.open()
	await ticks(6)
	inv.find_secret("pocket_hymnal")
	check(Array(gs.inventory) == ["fire_axe", "bandages", "rounds", "pipe"] and gs.ammo == 3, "the hymnal's three rounds take the hymnal's slot %s" % [gs.inventory])
	check(inv._mode == "grid" and inv._selected_id() == "rounds", "and the screen is on them")
	check(inv._slots[2].badge.text == "3" and inv._slots[2].pivot.get_child_count() > 0, "the slot shows the rounds and how many")
	check(inv._name.text == "Revolver Rounds" and inv._kind.text == "3 rounds", "with their name and count under the viewfinder")
	check(not inv._pass_who.text.contains("Rounds"), "the press pass no longer counts them: they have a slot")
	check(inv._desc.text.contains("three revolver rounds"), "the description still says what was in the book")
	inv.open_menu()
	check(inv._menu_opts == ["Load", "Examine", "Combine", "Back"], "their menu offers Load")
	inv.pick("Load")
	check(gs.equipped != "revolver" and inv._desc.text.contains("don't have one") and gs.ammo == 3, "with no revolver there's nothing to load, and they're kept")

	# 2. Every way of finding rounds adds to the same slot
	var slots: int = gs.inventory.size()
	check(gs.add_item("rounds") and gs.ammo == 6 and gs.inventory.size() == slots, "more loose rounds go in with them")
	check(gs.add_item("rounds_box") and gs.ammo == 12 and gs.inventory.count("rounds") == 1 and not gs.inventory.has("rounds_box"), "so does a box of rounds")
	gs.add_item("revolver")
	slots = gs.inventory.size()
	check(gs.add_item("revolver") and gs.ammo == 14 and gs.inventory.size() == slots, "and the rounds from a second revolver")
	inv._refresh("")
	var gun_slot: int = gs.inventory.find("revolver")
	check(inv._slots[2].badge.text == "14" and inv._slots[gun_slot].badge.text == "0", "the rounds show how many; the revolver how many are in it (none yet)")
	for id in ["rounds", "rounds_box"]:
		var look := Node3D.new()
		main._item_look(look, id, "ammo")
		check(look.get_child_count() > 0, "the %s has a model where it lies" % gs.ITEMS[id].name)
		look.free()
	var few := Node3D.new()
	var many := Node3D.new()
	main._item_look(few, "rounds", "ammo", 2)
	main._item_look(many, "rounds", "ammo", 9)
	check(many.get_child_count() > few.get_child_count(), "the item shows more rounds when there are more")
	few.free()
	many.free()

	# 3. Loading: from the rounds' menu, or by combining them with the revolver
	gs.equipped = "pipe"
	inv._sel = 2
	inv._refresh("")
	inv.pick("Load")
	check(gs.equipped == "revolver" and inv._desc.text.contains("Ready") and gs.loaded("revolver") == 6 and gs.ammo == 8,
		"Load puts six rounds in the revolver and leaves the other eight (%d loaded, %d left)" % [gs.loaded("revolver"), gs.ammo])
	check(inv._slots[gun_slot].badge.text == "6" and inv._slots[2].badge.text == "8", "the revolver now says 6, the rounds 8")
	gs.equipped = ""
	var out: Dictionary = C.combine(2, gun_slot)
	check(out.ok and gs.equipped == "revolver" and gs.ammo == 8 and str(out.text).contains("already loaded") and int(out.slot) == gun_slot,
		"a full revolver takes no more: nothing is used (%s)" % out.text)
	# What Jaime asked for: an empty revolver and ten rounds give a revolver with six and four left
	gs.set_loaded("revolver", 0)
	gs.ammo = 10
	gs.equipped = ""
	out = C.combine(gs.inventory.find("rounds"), gun_slot)
	check(out.ok and gs.equipped == "revolver" and gs.loaded("revolver") == 6 and gs.ammo == 4 and gs.inventory.has("rounds"),
		"empty revolver + 10 rounds: 6 in the revolver, 4 still in the rounds (%d, %d)" % [gs.loaded("revolver"), gs.ammo])
	check(str(out.text).contains("6 rounds"), "and it says how many went in (%s)" % out.text)
	# A partly loaded one only takes what it has room for, either way round
	gs.set_loaded("revolver", 4)
	gs.equipped = ""
	out = C.combine(gun_slot, gs.inventory.find("rounds"))
	check(out.ok and gs.equipped == "revolver" and gs.loaded("revolver") == 6 and gs.ammo == 2, "4 loaded + 4 spare: 2 go in, 2 stay (%d, %d)" % [gs.loaded("revolver"), gs.ammo])
	# The last rounds going in empty the rounds' slot
	gs.set_loaded("revolver", 3)
	out = C.combine(gs.inventory.find("rounds"), gs.inventory.find("revolver"))
	check(out.ok and gs.loaded("revolver") == 5 and gs.ammo == 0 and not gs.inventory.has("rounds") and int(out.slot) == gs.inventory.find("revolver"),
		"when they all go in, the rounds' slot is gone and the revolver is picked")
	out = C.combine(2, gs.inventory.find("pipe"))
	check(not out.ok, "rounds and a pipe don't go together")
	inv.close()

	# 4. Firing takes from the cylinder; an empty cylinder is loaded from the rounds carried
	gs.set_loaded("revolver", 1)
	gs.ammo = 0
	gs.add_item("rounds")   # three
	gs.equipped = "revolver"
	var reloads: int = gs.count_events("reload")
	main._attack()
	check(gs.loaded("revolver") == 3 and gs.ammo == 0 and not gs.inventory.has("rounds"),
		"the cylinder empties and what's carried goes in by itself (%d loaded, %d carried)" % [gs.loaded("revolver"), gs.ammo])
	check(main.player.attack_cd > 1.0 and gs.count_events("reload") == reloads + 1, "and loading it takes a moment")
	for k in 3:
		main.player.attack_cd = 0.0
		main._attack()
	check(gs.loaded("revolver") == 0 and gs.has_item("revolver"), "three more shots empty it")
	inv.open()
	await ticks(4)
	check(inv._slots[gs.inventory.find("revolver")].badge.text == "0", "an empty revolver says 0")
	inv.close()
	main.player.attack_cd = 0.0
	main._attack()
	check(gs.count_events("dry_fire") == 1, "and the next pull clicks on nothing")
	# Rounds found while it's empty: the next pull loads, the one after fires
	gs.add_item("rounds")
	main.player.attack_cd = 0.0
	main._attack()
	check(gs.loaded("revolver") == 3 and gs.ammo == 0 and gs.count_events("dry_fire") == 1, "with rounds carried, pulling on an empty revolver loads it")

	# 5. A full case has no slot for rounds, unless some are already in it
	gs.inventory.clear()
	gs.ammo = 0
	for id in ["pipe", "fire_axe", "bandages", "iodine", "lamp_oil", "friction_tape", "clock_hand", "letter_opener"]:
		gs.add_item(id)
	check(gs.inventory.size() == 8, "eight things fill the case %s" % [gs.inventory])
	check(not gs.add_item("rounds") and gs.ammo == 0, "eight things carried: no room for rounds")
	check(not gs.add_item("rounds_box") and gs.ammo == 0, "or a box of them")
	gs.remove_item("iodine")
	check(gs.add_item("rounds") and not gs.add_item("lamp_oil") and gs.add_item("rounds_box") and gs.ammo == 9 and gs.inventory.size() == 8, "with rounds in the case, more always fit, even when it's full")

	# 6. Pausing keeps them; a night paused before rounds had a slot gets one
	gs.equipped = ""
	gs.save_game(main.player.global_position, 0.0, main.player.health)
	gs.inventory.clear()
	gs.ammo = 0
	check(gs.load_game() and gs.ammo == 9 and gs.inventory.count("rounds") == 1 and gs.inventory.size() == 8, "a paused night keeps the rounds and their slot")
	gs.inventory.clear()
	gs.ammo = 0
	for id in ["revolver", "pipe"]:
		gs.add_item(id)
	gs.save_game(main.player.global_position, 0.0, main.player.health)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(gs.SAVE_PATH))
	data.ammo = 4   # as v0.9.9 saved it: rounds counted, no item
	data.erase("inv_format")   # and before guns held their own
	var f := FileAccess.open(gs.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	check(gs.load_game() and gs.loaded("revolver") == 4 and gs.ammo == 0 and Array(gs.inventory) == ["revolver", "pipe"],
		"an older paused night's rounds go into its revolver (%d loaded, %d carried) %s" % [gs.loaded("revolver"), gs.ammo, gs.inventory])
	data.ammo = 10
	f = FileAccess.open(gs.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	check(gs.load_game() and gs.loaded("revolver") == 6 and gs.ammo == 4 and Array(gs.inventory) == ["revolver", "pipe", "rounds"],
		"ten of them: six in the revolver, four in a slot of their own (%d, %d) %s" % [gs.loaded("revolver"), gs.ammo, gs.inventory])
	# With no free slot they wait, still fire, and take the first slot that empties
	gs.inventory.clear()
	gs.ammo = 0
	for id in ["revolver", "pipe", "fire_axe", "bandages", "iodine", "lamp_oil", "clock_hand", "letter_opener"]:
		gs.add_item(id)
	gs.ammo = 4
	check(gs.ammo == 4 and not gs.inventory.has("rounds") and gs.can_fire(), "rounds a full case had no slot for still fire")
	inv.open()
	await ticks(4)
	check(inv._pass_who.text.contains("Rounds 4"), "and the press pass counts them until they have a slot")
	inv.close()
	gs.remove_item("iodine")
	check(gs.inventory.has("rounds") and gs.inventory.size() == 8, "they take the first slot that empties")

	gs.reset_all()
	main.queue_free()
	await process_frame
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

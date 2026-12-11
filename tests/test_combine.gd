extends SceneTree
## Headless test: hand-combining on the item screen. Bandages and iodine make a field dressing,
## friction tape winds round a weapon's grip for more swings, things that don't go together
## say so, and the iodine and tape turn up in the compound every night.
## Run: godot --headless --path . -s tests/test_combine.gd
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
var rec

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

func gone(main: Node) -> void:
	main.queue_free()
	await process_frame
	await process_frame


func _initialize() -> void:
	gs = root.get_node("GameState")
	rec = root.get_node("Recorder")
	gs.reset_all()
	var C = load("res://scripts/combine.gd")

	var main = await night(5150)
	check(rec.placed.has("iodine") and rec.placed.has("friction_tape"), "a bottle of iodine and a roll of tape are out there tonight")
	check(not str(rec.placed.get("iodine", "")).ends_with("_key"), "never on a spot made for a key")
	for id in ["iodine", "field_dressing", "friction_tape"]:
		var look := Node3D.new()
		main._item_look(look, id, str(gs.ITEMS[id].kind))
		check(look.get_child_count() > 0, "the %s has a model of its own" % gs.ITEMS[id].name)
		look.free()

	# Recipes, either way round
	check(C.recipe("bandages", "iodine").get("makes", "") == "field_dressing", "bandages and iodine make a field dressing")
	check(C.recipe("iodine", "bandages").get("makes", "") == "field_dressing", "either way round")
	check(not C.recipe("friction_tape", "pipe").is_empty() and not C.recipe("fire_axe", "friction_tape").is_empty(), "tape goes on any weapon")
	check(C.recipe("bandages", "pipe").is_empty() and C.recipe("friction_tape", "revolver").is_empty(), "the rest don't go together")

	# Through the item screen, the way a player does it
	gs.inventory.clear()
	gs.key_ring.clear()
	gs.add_item("pipe")
	gs.add_item("bandages")
	gs.add_item("iodine")
	var inv = main.inventory_ui
	inv._sel = 1
	inv.open()
	await ticks(6)
	await tap("interact")            # the bandages' menu: Use, Examine, Combine, Back
	check(inv._menu_opts == ["Use", "Examine", "Combine", "Back"], "an item's menu offers Combine")
	await tap("move_back")
	await tap("move_back")
	await tap("interact")            # Combine
	check(inv._mode == "combine" and inv._combine_from == 1 and inv._sel == 2, "Combine waits for the other half, starting on the next slot")
	check(inv._header.text == "COMBINE" and inv._slots[1].tag.text == "WITH", "the screen says what's happening and marks the first item")
	check(inv._desc.text.contains("Bandages") and inv._desc.text.contains("Iodine"), "and names both items")
	await tap("interact")
	check(Array(gs.inventory) == ["pipe", "field_dressing"], "the bandages and iodine are a field dressing now, in the bandages' slot")
	check(inv._mode == "grid" and inv._sel == 1 and inv._selected_id() == "field_dressing", "back on the slots, on what was made")
	check(gs.ITEMS.field_dressing.amount > gs.ITEMS.bandages.amount, "and it does more than bandages do")

	# Something that doesn't go together: stays on the pick, says so
	inv.open_menu()
	inv.pick("Combine")
	check(inv._sel == 0, "the next pick starts on the pipe (it wraps round)")
	inv.combine_with(0)
	check(inv._mode == "combine" and gs.inventory.size() == 2 and inv._desc.text.contains("don't go together"), "a dressing and a pipe don't go together, and nothing is used up")
	await tap("cancel")
	check(inv._mode == "grid" and inv._sel == 1, "Back returns to the item you started from")

	# Tape on the pipe
	gs.add_item("friction_tape")
	var before := int(gs.wear.pipe)
	inv._sel = 2
	inv._refresh("")
	inv.open_menu()
	inv.pick("Combine")
	inv.combine_with(0)
	check(int(gs.wear.pipe) == before + C.TAPE_SWINGS and not gs.has_item("friction_tape"), "taping the pipe's grip gives it more swings and uses up the tape")
	check(inv._selected_id() == "pipe" and inv._desc.text.contains("more swings"), "the pipe stays in its slot, and the screen says so")
	gs.add_item("friction_tape")
	gs.wear.pipe = int(gs.ITEMS.pipe.uses) + C.TAPE_SWINGS
	var out: Dictionary = C.combine(gs.inventory.find("friction_tape"), gs.inventory.find("pipe"))
	check(not out.ok and gs.has_item("friction_tape"), "a grip already taped as far as it goes keeps the tape")
	gs.add_item("letter_opener")
	out = C.combine(gs.inventory.find("friction_tape"), gs.inventory.find("letter_opener"))
	check(not out.ok and gs.has_item("friction_tape"), "a weapon that never breaks doesn't need it")

	# Used alone
	gs.inventory.clear()
	gs.add_item("iodine")
	main.player.health = 1
	inv._sel = 0
	inv._refresh("")
	inv.pick("Use")
	check(main.player.health == 2 and not gs.has_item("iodine"), "iodine on its own does a little")
	gs.add_item("friction_tape")
	inv._sel = 0
	inv.pick("Use")
	check(gs.has_item("friction_tape") and inv._desc.text.contains("Combine"), "tape on its own says to combine it")
	inv.close()

	# The same night rebuilds the same way
	var spot: String = str(rec.placed.get("iodine", ""))
	await gone(main)
	gs.reset_all()
	main = await night(5150)
	check(str(rec.placed.get("iodine", "")) == spot, "the same night puts the iodine in the same place")
	await gone(main)

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

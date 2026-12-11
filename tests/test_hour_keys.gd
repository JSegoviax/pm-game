extends SceneTree
## Headless test: the hour keys are Dead Cells-style runes. They go on a key ring (no slot), open
## their doors without being used up, and once a reporter saves at a typewriter with one, every
## later reporter starts with it and the key no longer turns up in the compound.
## Run: godot --headless --path . -s tests/test_hour_keys.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

var gs
var rec

func _initialize() -> void:
	gs = root.get_node("GameState")
	rec = root.get_node("Recorder")
	gs.reset_all()
	check(gs.HourKeys.KEEP_BETWEEN_REPORTERS, "hour keys are kept between reporters (the play-test switch is on)")

	var main = await night(5150)
	check(rec.placed.has("key_vespers"), "a first reporter finds the Vespers key somewhere in the house")
	var spot: String = str(rec.placed.get("key_vespers", ""))
	check(main.random_rooms.values().any(func(r) -> bool: return r.region == "residence" and spot.begins_with(r.id + "_")),
		"it's in one of tonight's random upstairs rooms (%s)" % spot)
	var before: int = gs.inventory.size()
	gs.add_item("key_vespers")
	check(gs.has_item("key_vespers") and gs.inventory.size() == before, "it goes on the key ring and takes no slot")
	var front: Array = main.doors.filter(func(d) -> bool: return d.key == "key_vespers" and main._room_at(d.pos + d.inward) == "Welcome Hall")
	check(front.size() == 1, "the Welcome Hall's front door takes the Vespers key")
	var door = _door_dict(main, front[0] if front.size() > 0 else {})
	if door != null:
		main._use_door(door)
		await frames(2)
	check(gs.world("door_vespers_grounds"), "the key opens it")
	check(gs.has_item("key_vespers"), "and stays on the ring for its other doors")
	check(main.random_rooms.values().any(func(r) -> bool: return r.region == "grounds"), "the grounds are out there tonight")
	check(not gs.world("kept_key_vespers"), "the key isn't kept yet: nobody has saved with it")
	gs.save_game(Vector3.ZERO, 0.0, gs.health)
	check(gs.world("kept_key_vespers"), "saving at a typewriter keeps it for later reporters")
	await gone(main)

	main = await night(77)
	check(gs.has_item("key_vespers"), "the next reporter starts with the Vespers key")
	check(not rec.placed.has("key_vespers"), "and it doesn't turn up in the house again")
	check(rec.placed.has("key_compline"), "the Compline key is still out there to find")
	var c_spot: String = str(rec.placed.get("key_compline", ""))
	check(main.random_rooms.values().any(func(r) -> bool: return r.region == "grounds" and c_spot.begins_with(r.id + "_")),
		"in the grounds (%s)" % c_spot)
	await gone(main)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


## The door dictionary behind a doors[] entry (story doors on a link keep theirs in _link_doors).
func _door_dict(main: Node, entry: Dictionary):
	for l in main._link_doors:
		for side in main._link_doors[l]:
			var d: Dictionary = main._link_doors[l][side]
			if d._entry == entry:
				return d
	return null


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

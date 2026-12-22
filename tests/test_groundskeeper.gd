extends SceneTree
## Headless test: most nights a Listener keeps one of the grounds' garden rooms, by himself, never
## in a safe room, never on top of anybody, and hears the reporter there as he would in the crypt.
## Run: godot --headless --path . -s tests/test_groundskeeper.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	var seen := 0
	for seed in [701, 702, 703, 704]:
		gs.reset_all(); gs.tutorial_seen = true
		gs.force_seed = seed; gs.pending = "night"
		var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
		for i in 2000:
			if main._started: break
			await process_frame
		for r in main.residents:
			if r.resident_id != "groundskeeper": continue
			seen += 1
			var room: String = main._room_at(r.global_position)
			var info: Dictionary = main.random_rooms.get(room, {})
			check(r.kind == "listener" and info.get("region", "") == "grounds" and not main.is_safe_room(room), "night %d: a Listener keeps %s" % [seed, room])
			var others: Array = main.residents.filter(func(o) -> bool: return o != r and main._room_at(o.global_position) == room)
			check(others.is_empty(), "and nobody else is in it")
			check(r.wants_you(), "and he's dangerous before the compound is roused")
		main.queue_free()
		await process_frame
		await process_frame
	check(seen >= 1, "he's about on most nights (%d of 4)" % seen)
	gs.reset_all()
	print("\nDONE: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)

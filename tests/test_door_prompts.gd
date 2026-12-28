extends SceneTree
## Standing in front of a door, the button is the door's: nothing fixed (a board, a notice, another
## door) is nearer and takes its prompt. v0.9.55 first hung the Founder's Stair's door over the
## chapel's hymn board. An item on the floor may take it once: it's gone when picked up.
## godot --headless --path . -s tests/test_door_prompts.gd

const SEEDS := [900, 904, 909, 1342472005]
const PASSING := ["Pick up"]
var failures := 0


func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _initialize() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	load("res://scripts/story_events.gd").muted = true
	for s: int in SEEDS:
		gs.reset_all()
		gs.tutorial_seen = true
		gs.pending = "night"
		gs.force_seed = s
		gs.meta.reporter = 2
		var main: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		for i in 400:
			if main._started:
				break
			await process_frame
		for r in main.residents:
			r.set_physics_process(false)
			r.global_position += Vector3(5000, -50, 0)
		await physics_frame
		var taken := []
		var looked := 0
		for d in main.doors:
			if d.hidden:
				continue
			for back in [0.6, 0.9]:
				looked += 1
				var at: Vector3 = d.pos + d.inward * back
				var best = _nearest(main, at)
				var what := "" if best == null else str(best.prompt.call())
				if best == null or (_flat(best.pos.call(), d.pos) > 0.05 and not PASSING.has(what)):
					taken.append("%s, to %s, %.1f m out: \"%s\"" % [d.pos, d.to_room, back, what])
		check("seed %d: every door has its own button (%d spots)%s" % [s, looked, "" if taken.is_empty() else ": " + "; ".join(taken)],
			taken.is_empty() and looked > 100)
		main.queue_free()
		await process_frame
		await process_frame
	gs.reset_all()
	print("%d failures" % failures)
	quit(1 if failures else 0)


func _nearest(main: Node, at: Vector3):
	var best = null
	var best_d := INF
	for it in main.interactables:
		var p: Vector3 = it.pos.call()
		if absf(p.y - at.y) > 10.0 or it.has("look"):   # a picture comes after a door (tests/test_looks.gd)
			continue
		var dd := _flat(p, at)
		if dd <= it.range and dd < best_d and str(it.prompt.call()) != "":
			best = it
			best_d = dd
	return best


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

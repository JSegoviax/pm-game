extends SceneTree
## Headless test: the Choir Nave before the Sanctum (v0.9.41, Jaime: "There needs to be more
## enemies in this room. The player needs to have enough weapons to take them all out").
## Five or six of the choir; strike one and they all turn; and down past the crypt door there's
## a revolver (or its rounds), a box of rounds, a box of shells and lamp oil to take them on with.
## Run: godot --headless --path . -s tests/test_choir_nave.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	var rec = root.get_node("Recorder")
	for seed in [20261211, 4242, 99]:
		gs.reset_all(); gs.tutorial_seen = true; gs.meta.tutorial_done = true
		gs.force_seed = seed
		gs.pending = "night"
		var main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		for i in 900:
			if main._started: break
			await process_frame
		await frames(5)
		for r in main.residents: r.say_line = func(_t, _who = null): pass
		var choir: Array = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and r.kind == "choir" and main._room_at(r.global_position) == "Choir Nave")
		check(choir.size() >= 5 and choir.size() <= 6, "seed %d: the Choir Nave holds five or six of the choir (%d)" % [seed, choir.size()])
		var spots := {}
		for r in choir:
			spots["%.1f,%.1f" % [r.global_position.x, r.global_position.z]] = true
		check(spots.size() == choir.size(), "each of them stands in a place of their own")
		var cache: Array = main.CRYPT_CACHE.filter(func(id) -> bool: return rec.placed.has(id))
		check(cache.size() == main.CRYPT_CACHE.size(), "a revolver, rounds, shells and lamp oil wait past the crypt door (%s)" % str(cache))
		var behind := true
		for m in main.markers:
			for id in cache:
				if str(rec.placed[id]) == str(m.id) and not (m.needs as Array).has(main.LOCK_CRYPT):
					behind = false
		check(behind, "all of it behind the crypt door, on the way to the choir")
		# Strike one: the whole choir turns
		main.player.global_position = main.CHOIR + Vector3(0, 0.05, 5.5)
		main._room = "Choir Nave"
		await frames(5)
		check(choir.all(func(r) -> bool: return r.state_name() == "idle"), "they sing and leave you be until you start it")
		var c0: Vector3 = choir[0].global_position
		var toward: Vector3 = (main.CHOIR - c0)
		toward.y = 0.0
		main.player.global_position = c0 + toward.normalized() * 1.5 + Vector3(0, 0.05, 0)
		choir[0].damage(1, main.player.global_position)
		await frames(30)
		var turned: int = choir.filter(func(r) -> bool: return r.is_hostile()).size()
		check(turned == choir.size(), "strike one and they all turn on you (%d of %d)" % [turned, choir.size()])
		main.queue_free()
		await process_frame
		await process_frame
	# Awake nights keep the pack as the endgame has it: the three, and the endgame's two
	gs.reset_all(); gs.tutorial_seen = true; gs.meta.tutorial_done = true
	gs.remember("story_printed")
	gs.force_seed = 20261211
	gs.pending = "night"
	var m2 = load("res://scenes/main.tscn").instantiate()
	root.add_child(m2)
	for i in 900:
		if m2._started: break
		await process_frame
	var ids: Array = m2.residents.filter(func(r) -> bool: return is_instance_valid(r) and r.kind == "choir").map(func(r) -> String: return str(r.resident_id))
	check(not ids.has("choir_f") and not ids.has("choir_g") and not ids.has("choir_h"), "on awake nights the new singers stay out of it (%s)" % str(ids))
	m2.queue_free()
	await process_frame
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)

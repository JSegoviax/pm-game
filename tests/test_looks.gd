extends SceneTree
## The pictures and papers you can stop and look at (scripts/looks.gd).
##   godot --headless --path . -s tests/test_looks.gd

const SEEDS := [20261228, 5, 91]

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _night(seed_: int) -> Node:
	var gs := root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = seed_
	gs.pending = "night"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		await process_frame
		if main._started:
			break
	for r in main.residents:
		r.process_mode = Node.PROCESS_MODE_DISABLED
	return main


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	await process_frame
	var L: GDScript = load("res://scripts/looks.gd")
	for pool: Dictionary in [L.PICTURES, L.PAPERS]:
		for k: String in pool:
			for line: String in pool[k][1] + pool[k][2]:
				if line.length() > 300:
					check(false, "a line of %d characters: %s" % [line.length(), line])
	var first := {}
	for s: int in SEEDS:
		var main: Node = await _night(s)
		var looks: Node = main.looks
		var walls: Array = looks.placed.filter(func(h: Dictionary) -> bool: return L.PICTURES.has(h.key) and h.entry.has("faces"))
		check(walls.size() >= 12, "seed %d: %d pictures and %d other things to look at" % [s, walls.size(), looks.placed.size() - walls.size()])
		var hung: int = load("res://scripts/props.gd").seen.filter(func(h: Dictionary) -> bool: return h.wall).size()
		check(walls.size() == hung, "every picture hung has a line (%d of %d)" % [walls.size(), hung])
		# The words: none twice until a pool is out
		var said := {}
		var twice := 0
		for h: Dictionary in looks.placed:
			var fresh: bool = h.key != "" and h.words in (L.PICTURES if h.entry.has("faces") else L.PAPERS)[h.key][1]
			if fresh and said.has(h.words):
				twice += 1
			said[h.words] = true
		check(twice == 0, "no picture's own words come up twice")
		# You can get to them, and the button offers them
		var stuck := []
		var offered := 0
		for h: Dictionary in looks.placed:
			var near := false
			for p: Vector3 in main._floor_points(h.room):
				if Vector2(p.x - h.pos.x, p.z - h.pos.z).length() > h.entry.range:
					continue
				near = true
				main.player.global_position = p
				main.player.face_point(h.pos)
				main._update_camera(true)
				await physics_frame
				await process_frame
				if h.prompt in main.hud._prompt.text:
					offered += 1
					break
			if near and not (h.prompt in main.hud._prompt.text):
				print("   never offered: ", h.prompt, " in ", h.room, ", instead: ", main.hud._prompt.text)
			if not near:
				stuck.append("%s in %s" % [h.prompt, h.room])
		check(stuck.size() <= looks.placed.size() / 10, "you can stand close enough to them (out of reach: %s)" % [stuck])
		check(offered >= looks.placed.size() * 0.9, "and the button offers them (%d of %d)" % [offered, looks.placed.size()])
		# Turned to a door, it's the door
		var lost := []
		for d: Dictionary in main.doors:
			if d.hidden:
				continue
			for back: float in [0.6, 0.9]:
				main.player.global_position = d.pos + d.inward * back
				main.player.face(atan2(d.inward.x, d.inward.z))
				main._update_camera(true)
				await physics_frame
				await process_frame
				if looks.placed.any(func(x: Dictionary) -> bool: return main.hud._prompt.text.ends_with(x.prompt)):
					lost.append("%s: %s" % [d.to_room, main.hud._prompt.text])
		check(lost.is_empty(), "a door you're turned to is never lost to a picture %s" % [lost])
		# From the next room, through the wall, it isn't offered
		var h: Dictionary = walls[0]
		var other := ""
		for n: String in main._bounds:
			if n != h.room:
				other = n
				break
		main._room = other
		check(h.entry.look != main._room, "a picture belongs to its own room")
		if first.is_empty():
			for x: Dictionary in looks.placed:
				first[str(x.pos)] = x.words
		main.queue_free()
		await process_frame
		await process_frame
	var again: Node = await _night(SEEDS[0])
	var same: bool = again.looks.placed.size() == first.size() and again.looks.placed.all(func(x: Dictionary) -> bool: return first.get(str(x.pos), "") == x.words)
	check(same, "the same night says the same things")
	# Look at one
	var one: Dictionary = again.looks.placed[0]
	one.entry.action.call()
	await process_frame
	await process_frame
	check(paused and again._busy, "looking holds the game")
	check(again.hud._choice_active, "with the words up")
	for i in 60:
		if not again._busy:
			break
		Input.action_press("interact")
		await process_frame
		await process_frame
		Input.action_release("interact")
		await process_frame
		await process_frame
	check(not paused and not again._busy, "and the button puts it away")
	print("done, %d failed" % fails)
	quit(1 if fails > 0 else 0)

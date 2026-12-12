extends SceneTree
## The five rooms with cameras and lights placed by hand (fable review, fix 7): the hand-placed
## camera is the one you see coming in, it never loses the reporter, each room has one warm key
## light, and the rim light only shows in these rooms and only on the reporter.

const ROOMS := {
	"Foyer": Vector3(-2.0, 0.05, 2.0),
	"East Hallway": Vector3(0.3, 0.05, 5.0),
	"Records Room": Vector3(0.0, 0.05, 2.0),
	"Welcome Hall": Vector3(4.0, 0.05, 2.0),
	"Chapel": Vector3(0.0, 0.05, 6.5),
}

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	await process_frame
	var gs := root.get_node("GameState")
	for night_seed in [20261211, 7]:
		gs.reset_all()
		gs.tutorial_seen = true
		gs.force_seed = night_seed
		gs.pending = "night"
		var main: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		for i in 900:
			await process_frame
			if main._started:
				break
		check(main._started, "night %d starts" % night_seed)
		for r in main.residents:
			r.target = null
		for room in ROOMS:
			var tag := "%s (night %d, %s)" % [room, night_seed, main._layout.get(room, "")]
			var mine: Array = main.zones.filter(func(z) -> bool: return z.room == room and z.get("directed", false))
			check(not mine.is_empty(), tag + ": has a hand-placed camera")
			# It keeps the reporter on screen everywhere it is used
			var worst := 1.0
			for z in mine:
				worst = minf(worst, main._coverage(z.camera, main._floor_points(room, z.box)))
			check(worst >= main.COVER_NEEDED, tag + ": that camera never loses the reporter (%.0f%%)" % (worst * 100.0))
			# And it is what you see a step or two inside the door
			var origin: Vector3 = (main._bounds[room] as AABB).get_center()
			main.player.global_position = Vector3(origin.x, 0, origin.z) + ROOMS[room]
			await frames(3)
			main._update_camera(true)
			await frames(40)
			var now: Dictionary = main.zones[main._current_zone]
			check(main._room == room and now.get("directed", false), tag + ": coming in, you are under it")
			# One key light with shadows, warm
			var box: AABB = (main._bounds[room] as AABB).grow(0.5)
			var keys := 0
			var warm := false
			for l in main.find_children("*", "OmniLight3D", true, false):
				if l != main._rim and l.shadow_enabled and box.has_point(l.global_position):
					keys += 1
					warm = l.light_color.r > l.light_color.b + 0.25
			check(keys == 1 and warm, tag + ": one key light casts the shadows, and it is warm")
			check(main._rim != null and main._rim.visible and main._rim.light_cull_mask == main.RIM_LAYER, tag + ": the rim light is on, and only for the reporter")
		# Somewhere else: no rim
		var other := ""
		for room in main._bounds:
			if not ROOMS.has(room) and not main.RIM_ROOMS.has(room):
				other = room
				break
		var c: Vector3 = (main._bounds[other] as AABB).get_center()
		main.player.global_position = Vector3(c.x, (main._bounds[other] as AABB).position.y + 1.05, c.z)
		await frames(3)
		main._update_camera(true)
		await frames(90)
		if main._room == other:
			check(not main._rim.visible, "%s: no rim light in a room that isn't lit by hand" % other)
		main.queue_free()
		await frames(5)
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

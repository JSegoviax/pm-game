extends SceneTree
## Headless test: low flat things on the floor are walked over, not walked into (Jaime, v0.9.36
## on the Deck: "If something is on the ground and flat the player and enemies should be able to
## climb on it"), and the Loading Dock's platform is reached by its steps.
## Run: godot --headless --path . -s tests/test_low_props.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const GRAVITY := 18.0


## A body the size of the reporter and the residents (they share one capsule), walked the way
## they walk: gravity, then move_and_slide. Returns [highest it stood, where it ended].
func walk(main: Node, from: Vector3, to: Vector3, speed: float) -> Array:
	var body := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	body.add_child(cs)
	main.add_child(body)
	body.global_position = from
	for i in 40:   # settle on the floor
		body.velocity = Vector3(0, body.velocity.y - GRAVITY / 60.0, 0)
		body.move_and_slide()
		await physics_frame
	var floor_y := body.global_position.y
	var high := 0.0
	var dir := to - from
	dir.y = 0.0
	var steps := int(dir.length() / speed * 60.0) + 30
	dir = dir.normalized()
	for i in steps:
		body.velocity.y = 0.0 if body.is_on_floor() else body.velocity.y - GRAVITY / 60.0
		var left := to - body.global_position
		left.y = 0.0
		var go := dir * speed if left.dot(dir) > 0.0 else Vector3.ZERO
		body.velocity.x = go.x
		body.velocity.z = go.z
		body.move_and_slide()
		high = maxf(high, body.global_position.y - floor_y)
		await physics_frame
	var end := body.global_position
	body.queue_free()
	return [high, end, floor_y]


## Builds one random room template out past the compound and returns its room node.
func build(main: Node, id: String, variant: String, at: Vector3) -> Node3D:
	for kit in main.ROOM_KITS:
		for t: Dictionary in kit.TEMPLATES:
			if str(t.id) != id:
				continue
			var size: Vector2 = t.size
			var room: Node3D = main._room_shell("Low" + id.to_pascal_case() + variant.to_pascal_case(), at, size.x, size.y, t.floor, t.wall, t.get("ceil", "ceil_plaster"), t.get("fixture", "pendant"))
			main._spots[t.name + "#low" + variant] = []
			kit.call(t.build, main, room, variant, {"id": t.id, "name": t.name + "#low" + variant, "center": at, "needs": []})
			return room
	return null


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(5)

	# --- every template, both layouts: nothing low and flat on a floor is a wall
	var at := Vector3(7000, 0, 7000)
	var walls := []
	var low := 0
	for kit in main.ROOM_KITS:
		for t: Dictionary in kit.TEMPLATES:
			for v in t.variants:
				at += Vector3(40, 0, 0)
				var size: Vector2 = t.size
				var room: Node3D = main._room_shell("Scan", at, size.x, size.y, t.floor, t.wall, t.get("ceil", "ceil_plaster"), t.get("fixture", "pendant"))
				main._spots[t.name + "#scan"] = []
				main.random_rooms[t.name + "#scan"] = {"region": t.region, "tags": t.tags, "id": t.id, "index": 0}
				var annexes: int = main._annexes.size()
				kit.call(t.build, main, room, v, {"id": t.id, "name": t.name + "#scan", "center": at, "needs": []})
				for b in room.get_children():
					if not (b is StaticBody3D):
						continue
					for c in b.get_children():
						var cs := c as CollisionShape3D
						if cs == null:
							continue
						if b.has_meta("walk_over"):
							low += 1
						elif cs.shape is BoxShape3D and main._is_low_flat(room, (cs.shape as BoxShape3D).size, b.position + cs.position):
							walls.append("%s [%s] %s" % [t.id, v, (cs.shape as BoxShape3D).size])
				main.random_rooms.erase(t.name + "#scan")
				main._annexes.resize(annexes)   # a scanned room's annex is never built
				room.free()
	check(walls.is_empty(), "no low flat thing on a floor is a wall (%s)" % ", ".join(walls.slice(0, 4)))
	check(low >= 3, "the rooms have low flat things to walk over (%d)" % low)
	for room_name in ["Foyer", "Welcome Hall", "Chapel", "Dormitory", "Infirmary"]:
		var story: Node = main.get_node_or_null(room_name.replace(" ", ""))
		if story == null:
			continue
		for b in story.get_children():
			if b is StaticBody3D and not b.has_meta("walk_over"):
				for c in b.get_children():
					if c is CollisionShape3D and c.shape is BoxShape3D and main._is_low_flat(story, c.shape.size, b.position + c.position):
						walls.append(room_name)
	check(walls.is_empty(), "nor in the story rooms")

	# --- the Loading Dock's pallet: the reporter and a slow resident both step up and across
	var dock_at := Vector3(7000, 0, 7400)
	var dock := build(main, "loading_dock", "cleared", dock_at)
	check(dock != null, "the Loading Dock builds")
	await frames(3)
	var pallet := dock_at + Vector3(2.2, 0, 0.8)
	for speed in [2.2, 1.05]:
		var r: Array = await walk(main, pallet + Vector3(-1.6, 0.3, 0.1), pallet + Vector3(1.6, 0, 0.1), speed)
		check(r[0] > 0.12 and r[0] < 0.3, "at %.2f m/s a body steps up onto the pallet (%.2f m up)" % [speed, r[0]])
		check((r[1] as Vector3).x > pallet.x + 1.0, "and walks off the far side (x %.2f past the middle)" % ((r[1] as Vector3).x - pallet.x))
	var r2: Array = await walk(main, pallet + Vector3(0.1, 0.3, 1.6), pallet + Vector3(0.1, 0, 0.0), 1.05)
	check(absf((r2[1] as Vector3).y - r2[2] - 0.15) < 0.03, "a body that stops on the pallet stands on its top (%.2f m)" % ((r2[1] as Vector3).y - r2[2]))

	gs.reset_all()
	print("RESULT: %s" % ("ALL PASSED" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)

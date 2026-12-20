extends SceneTree
## Headless test: an outdoor room has no room walls (Jaime on the Pier, Dec 2026: "It's within a
## building, there are walls. This should be an open area ... If it's an outdoor space there can
## be no walls"). Every side of an open-air room is a hedge, a building's side, railings or
## water; the open sides draw no wall but still keep the reporter in.
## Run: godot --headless --path . -s tests/test_open_air.gd
const OUTDOORS := preload("res://scripts/outdoors.gd")
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const GRAVITY := 18.0

## The reporter's capsule walked straight from one point toward another; returns where it ended.
func walk(main: Node, from: Vector3, to: Vector3) -> Vector3:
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
	var dir := (to - from) * Vector3(1, 0, 1)
	var steps := int(dir.length() / 2.2 * 60.0) + 30
	dir = dir.normalized()
	for i in steps:
		body.velocity.y = 0.0 if body.is_on_floor() else body.velocity.y - GRAVITY / 60.0
		body.velocity.x = dir.x * 2.2
		body.velocity.z = dir.z * 2.2
		body.move_and_slide()
		await physics_frame
	var end := body.global_position
	body.queue_free()
	return end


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

	var at := Vector3(9000, 0, 9000)
	var outdoor := 0
	for kit in main.ROOM_KITS:
		for t: Dictionary in kit.TEMPLATES:
			if str(t.get("ceil", "")) != "ceil_night":
				continue
			outdoor += 1
			var edges: Dictionary = t.get("edges", {})
			var kind := OUTDOORS.kinds(str(t.wall), edges)
			check(not kind.values().has("wall"), "%s: every side is a hedge, a building, railings or water (%s)" % [t.id, kind])
			at += Vector3(40, 0, 0)
			var size: Vector2 = t.size
			var room: Node3D = main._room_shell("OpenAir", at, size.x, size.y, t.floor, t.wall, "ceil_night", t.get("fixture", "pendant"), edges)
			OUTDOORS.fences(room, size.x, size.y, kind, [])
			await frames(2)
			var hx := size.x / 2.0
			var hz := size.y / 2.0
			var walls := []
			var held := []
			for k: String in OUTDOORS.SIDE_KEYS:
				if not OUTDOORS.is_open(kind[k]):
					continue
				var axis := Vector3(1, 0, 0) if k.ends_with("x") else Vector3(0, 0, 1)
				var sgn := -1.0 if k.begins_with("-") else 1.0
				var line := (hx if k.ends_with("x") else hz) * sgn
				# no tall wall stands along an open side
				for m in room.find_children("*", "MeshInstance3D", true, false):
					var mi := m as MeshInstance3D
					if not mi.is_visible_in_tree() or room.get_node("Outside").is_ancestor_of(mi):
						continue
					var box := (room.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
					var c := box.get_center()
					if box.size.y >= 3.0 and absf(c.dot(axis) - line) < 0.5 and box.size.dot(Vector3.ONE - axis - Vector3.UP) > 1.0:
						walls.append(k)
				# and the reporter still can't walk out through it
				var end := await walk(main, at + Vector3(0, 0.2, 0), at + axis * sgn * ((hx if k.ends_with("x") else hz) + 4.0))
				if absf((end - at).dot(axis)) > (hx if k.ends_with("x") else hz) + 0.3:
					held.append(k)
			check(walls.is_empty(), "%s: no room wall on an open side (%s)" % [t.id, walls])
			check(held.is_empty(), "%s: the reporter can't walk off an open side (%s)" % [t.id, held])
			room.free()
	check(outdoor >= 10, "the outdoor rooms were all looked at (%d)" % outdoor)

	# The Pier is an open waterfront: water on three sides, the boathouse behind
	for kit in main.ROOM_KITS:
		for t: Dictionary in kit.TEMPLATES:
			if str(t.id) == "pier":
				var kind := OUTDOORS.kinds(str(t.wall), t.get("edges", {}))
				check(kind.values().count("water") == 3, "the Pier has water on three sides")
	gs.reset_all()
	print("RESULT: %s" % ("ALL PASSED" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)

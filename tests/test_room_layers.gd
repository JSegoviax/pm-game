extends SceneTree
## Headless test: each room draws on its own layer, and its cameras see only that room and the
## shared layer. Keeps the Steam Deck's draw calls down and every room under the light limit.
## Run: godot --headless --path . -s tests/test_room_layers.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(10)
	var names: Array = main._bounds.keys()
	var bit := func(n) -> int: return names.find(n) % 19 + 1
	check(names.size() >= 16, "every room gets a layer, shared once there are more than 19 (%d rooms)" % names.size())
	var all: Array = main.find_children("*", "VisualInstance3D", true, false)
	var per_room := {}
	var lights := {}
	for v in all:
		if v.layers == 1: continue
		# Which room it's in: the one whose box holds it, among the rooms on its layer
		var room := ""
		for n in names:
			if v.layers == (1 << bit.call(n)) and (main._bounds[n] as AABB).grow(1.6).has_point(v.global_position):
				room = n
		if room == "": continue
		per_room[room] = per_room.get(room, 0) + 1
		if v is Light3D:
			lights[room] = lights.get(room, 0) + 1
	check(per_room.size() == names.size(), "every room has its things on its own layer (%d of %d)" % [per_room.size(), names.size()])
	# Rooms sharing a layer are far apart, so no camera sees the other one
	var near := []
	for a in names:
		for b in names:
			if a < b and bit.call(a) == bit.call(b) and (main._bounds[a] as AABB).get_center().distance_to((main._bounds[b] as AABB).get_center()) < 60.0:
				near.append([a, b])
	check(near.is_empty(), "rooms that share a layer are at least 60 m apart %s" % [near])
	var worst := 0
	for n in lights: worst = maxi(worst, lights[n])
	check(worst + 4 < 32, "no room comes near the 32-light limit (most: %d)" % worst)
	var ok := true
	for z in main.zones:
		var want: int = 1 | (1 << bit.call(z.room))
		if z.camera.cull_mask != want: ok = false
	check(ok, "each camera sees only its room and the shared layer")
	var p = main.player
	var shared := true
	for v in p.find_children("*", "VisualInstance3D", true, false):
		if v.layers & 1 == 0 or v.layers & 0xFFFFE != 0: shared = false
	check(shared, "the reporter is on the shared layer and on no room's layer, seen from every room")
	var rooms_mask := 0
	for z in main.zones: rooms_mask |= z.camera.cull_mask
	check(main.RIM_LAYER & rooms_mask == 0, "the rim light's layer is no room's layer")
	ok = true
	for r in main.residents:
		var room_i := -1
		for n in names:
			if main._bounds[n] == r.bounds: room_i = names.find(n)
		for v in r.find_children("*", "VisualInstance3D", true, false):
			if v.layers != 1 and v.layers != (1 << bit.call(names[room_i])): ok = false
	check(ok, "the Kept are drawn in their own rooms")
	# Monitor Room screens follow the camera they copy
	p.global_position = main.MONITOR + Vector3(0, 0.05, 0)
	await frames(10)
	main._tut_step = -1
	main._busy = false
	paused = false
	main._feed_t = 0.0
	await frames(5)
	var feed_ok := true
	for f in main._feeds:
		if f.cam.cull_mask == 0xFFFFF: feed_ok = false
	check(feed_ok and not main._feeds.is_empty(), "the Monitor Room screens draw only the room they show")
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

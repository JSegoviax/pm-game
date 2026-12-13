extends SceneTree
## Headless test: no fixed camera looks through a pipe, a cable tray or a beam right in front of
## its lens, and none sits inside anything (v0.9.28: the Service Tunnel's camera sat beside its
## cable tray, a flat dark band over half the screen, and a cultist attacked from behind it).
## Every story room and every random room on several nights, so most room templates come up.
## Run: godot --headless --path . -s tests/test_camera_lens.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

const SEEDS := [20261211, 7, 1234, 99991, 424242, 31337]

func _initialize() -> void:
	var gs = root.get_node("GameState")
	var rooms_seen := {}
	for seed in SEEDS:
		gs.reset_all(); gs.tutorial_seen = true
		gs.meta.tutorial_done = true
		gs.force_seed = seed
		gs.pending = "night"
		var main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		for i in 900:
			if main._started: break
			await process_frame
		check(main._started, "night %d starts" % seed)
		var bad := []
		for z in main.zones:
			var cam: Camera3D = z.camera
			var share: float = main.lens_blocked(cam)
			var mid: float = main.lens_blocked(cam, main.LENS_MID)
			rooms_seen[z.room] = true
			if not main.lens_clear(cam):
				bad.append("%s (camera at %s: %d%% of the frame closer than 1 m, %d%% closer than 2 m)" % [z.room, cam.global_position.snapped(Vector3.ONE * 0.1), int(share * 100), int(mid * 100)])
		check(bad.is_empty(), "night %d: every one of %d cameras has a clear lens%s" % [seed, main.zones.size(), "" if bad.is_empty() else ": " + ", ".join(bad)])
		# The check itself: a camera pushed up against a wall, or inside one, is caught
		var probe := Camera3D.new()
		probe.fov = 62.0
		main.add_child(probe)
		var z0: Dictionary = main.zones[0]
		var b: AABB = main._bounds[z0.room]
		probe.global_position = Vector3(b.get_center().x, b.position.y + 2.0, b.get_center().z)
		probe.look_at(probe.global_position + Vector3(0, -0.2, -1), Vector3.UP)
		var open_share: float = main.lens_blocked(probe)
		probe.global_position = Vector3(b.get_center().x, b.position.y + 0.9, b.get_center().z)   # inside the floor
		check(main.lens_blocked(probe) >= 1.0, "night %d: a camera inside the floor of %s is caught" % [seed, z0.room])
		# Where the Service Tunnel's camera used to stand, beside its cable tray
		var tunnel = main.get_node_or_null("ServiceTunnel")
		if tunnel != null:
			var old := Camera3D.new()
			old.fov = 62.0
			tunnel.add_child(old)
			old.global_position = tunnel.global_position + Vector3(-1.1, 3.3, -5.6)
			old.look_at(tunnel.global_position + Vector3(0.75, 0.5, 3.0), Vector3.UP)
			var old_share: float = main.lens_blocked(old)
			check(old_share > main.LENS_BLOCKED, "night %d: the Service Tunnel's old camera spot is caught (%d%% of the frame was cable tray)" % [seed, int(old_share * 100)])
		print("  (a camera mid-room in %s: %d%% covered)" % [z0.room, int(open_share * 100)])
		main.queue_free()
		await process_frame
		await process_frame
	print("rooms checked: %d" % rooms_seen.size())
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)

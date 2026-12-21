extends SceneTree
## Headless test: bodies where they belong (Jaime, v0.9.34 on the Deck). On the Basement Stairs a
## body on the floor lies on the drawn steps, not in them, and the Keeper kneels on them; a
## sleeper gets out of bed (sits up, swings the legs off with the knees bent, stands beside it);
## and a line said with someone hostile in the room doesn't stop the game.
## Run: godot --headless --path . -s tests/test_bodies.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame


## How far the lowest point of a lying body is from the drawn floor under it, over its whole
## shape: below 0 it is sunk in, well above 0 it hovers.
func clearance(r: Node) -> float:
	var m: Node3D = r._body
	var low := INF
	var pts: PackedVector3Array = m.posed_points()
	for i in range(0, pts.size(), 3):
		var p: Vector3 = m.global_transform * pts[i]
		var top: float = r.surface_at(p)
		if top > -INF:
			low = minf(low, p.y - top)
	return low


## Where the ramp the feet walk on is, straight down from `at`.
func ramp_at(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 3, 0), at + Vector3(0, -4, 0), 1)
	var hit: Dictionary = root.get_world_3d().direct_space_state.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else at.y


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
	var p = main.player
	var stairs: Vector3 = main.STAIRS

	# --- the steps are lying surfaces, standing proud of the ramp the feet walk on
	var hall = main.get_node("Resident_hall")
	var was_at: Vector3 = hall.global_position
	var was_room: AABB = hall.bounds
	hall.bounds = main._bounds["Basement Stairs"]
	hall.target = null
	hall.global_position = stairs + Vector3(0, 0.2, -1.6)
	hall.rotation.y = 0.0   # head down the stairs
	await frames(40)
	var probe := stairs + Vector3(0, 0, -1.95)
	var proud: float = hall.surface_at(probe + Vector3(0, ramp_at(probe) - probe.y, 0)) - ramp_at(probe)
	check(proud > 0.1, "on the stairs, the drawn step stands above the ramp the feet walk on (%.2f m)" % proud)
	for yaw in [0.0, PI, PI / 2]:
		hall.state = hall.State.STALKING
		hall._body.transform = Transform3D.IDENTITY
		hall.rotation.y = yaw
		hall.hp = 1
		hall.damage(5, hall.global_position + Vector3(0, 0, 1))
		await frames(60)
		var gap := clearance(hall)
		check(hall.is_down() and gap > -0.08 and gap < 0.2, "a body down on the stairs (facing %.0f deg) lies on the steps, not in them or above them (%.2f m clear)" % [rad_to_deg(yaw), gap])
		hall.lie_down()
		gap = clearance(hall)
		check(gap > -0.08 and gap < 0.2, "and one put straight on the floor there does too (%.2f m clear)" % gap)
	hall.state = hall.State.IDLE
	hall._body.transform = Transform3D.IDENTITY
	hall.collision_layer = 1
	hall.global_position = was_at
	hall.bounds = was_room
	hall.target = p
	# On a flat floor nothing changes
	await frames(5)
	hall.floor_fit()
	check(is_zero_approx(hall._ground_lift) and is_zero_approx(hall._ground_pitch), "on a flat floor a body lies as it always did")

	# --- the Keeper kneels on the steps
	var k = main.keeper
	if k != null:
		k.visible = true
		var at := stairs + Vector3(0, 0, -2.2)
		k.global_position = Vector3(at.x, ramp_at(at), at.z)
		k.rotation.y = 0.0
		await frames(2)
		k._go_down()
		var knee_y: float = k.global_position.y + k._body.position.y
		var top := -INF
		for d in [-0.4, 0.0, 0.3, 0.6, 0.9]:
			top = maxf(top, k.surface_at(k.global_position + Vector3(0, 0, -d)))
		check(knee_y >= top - 0.46, "the Keeper kneels on the step under him, not inside it (%.2f below its top)" % (top - knee_y))
		k.state = k.State.RECOVER
		k._body.transform = Transform3D.IDENTITY

	# --- a sleeper gets out of bed
	var sl = main.get_node("Resident_sleeper_a")
	var bed: Vector3 = sl.global_position
	sl.start_asleep()
	var up: Vector3 = sl._body.global_basis.y
	check(absf(up.y) < 0.2, "asleep, the sleeper lies flat")
	check(sl._body.global_basis.z.y < -0.8, "on their back, face up")
	var head: Vector3 = sl._body.global_transform * Vector3(0, 1.5, 0)
	check(head.z < bed.z - 0.4 and head.y > bed.y + 0.5, "head on the pillow end of the bed, on top of it")
	p.global_position = bed + Vector3(2.5, 0, 0)
	sl._wake()
	var off := Vector2(sl.global_position.x - bed.x, sl.global_position.z - bed.z)
	check(off.length() > 0.7 and off.length() < 1.2, "they'll stand beside the bed (%.2f m from its middle)" % off.length())
	var bent := false
	var sat := false
	var steps := int(sl.WAKE_RISE * 60.0)
	for i in steps:
		await physics_frame
		if sl.state != sl.State.RISING:
			break
		var t := float(i) / float(steps)
		if t > 0.3 and t < 0.6 and sl._body.leg_l.rotation.x > 1.2 and absf(sl._body.global_basis.y.y) > 0.9:
			sat = true
		if sl._body.shin_l != null and sl._body.shin_l.rotation.x < -1.0 and sl._body.leg_l.rotation.x > 1.0:
			bent = true
	check(sat, "first they sit up, legs out along the bed")
	check(bent, "then they sit on the edge, hips and knees bent")
	await frames(10)
	check(sl.state != sl.State.RISING and sl._body.transform.is_equal_approx(Transform3D.IDENTITY), "and stand up straight beside it (%s)" % sl.state_name())
	# (Standing is a clip's pose since v0.9.45: a little weight on one leg, not a soldier's attention)
	var thigh: float = (sl._body.leg_l.global_basis * Vector3.DOWN).angle_to(Vector3.DOWN)
	var knee: float = (sl._body.leg_l.global_basis * Vector3.DOWN).angle_to(sl._body.shin_l.global_basis * Vector3.DOWN)
	check(thigh < 0.4 and knee < 0.5, "legs under them again (thigh %.2f off straight, knee %.2f)" % [thigh, knee])

	# Struck down asleep: they stay lying on the bed, and get out of it when they rise
	var sb = main.get_node_or_null("Resident_sleeper_b")
	var su = main.get_node_or_null("Resident_subject_a")
	var who = sb if sb != null else su
	if who != null:
		who.start_asleep()
		var lie: Transform3D = who._body.global_transform
		who.hp = 1
		who.damage(5, p.global_position)
		await frames(5)
		check(who.is_down() and who._body.global_transform.origin.distance_to(lie.origin) < 0.05, "struck down asleep, they stay on the bed")
		who._timer = 0.01
		await frames(5)
		check(who.state == who.State.RISING and who._bed_rise, "and get out of it when they rise")

	# --- a line with someone hostile in the room is said over the action
	var r = main.get_node("Resident_hall")
	var room: String = r.home_room
	var spots: Array = main._floor_points(room).filter(func(x) -> bool: return main._free_spot(x))
	p.global_position = spots[0]
	main._update_camera(true)
	await frames(3)
	r.global_position = spots[min(3, spots.size() - 1)]
	r.start_hostile()
	await frames(2)
	check(main.hostile_here(), "someone in the room is after the reporter")
	main._say("\"There you are.\"")
	await process_frame
	await process_frame
	check(not paused, "a line said with someone hostile in the room doesn't stop the game")
	check(main.hud._message.text.contains("There you are"), "it shows as a subtitle")
	check(not main.hud.talking, "and doesn't wait for the button")

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

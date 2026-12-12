extends SceneTree
## The Kept go round furniture inside their room instead of pushing at it (fable review, fix 5),
## still walk straight at you across open floor, and still don't follow you out of the room.

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


## A bare room with one Kept and a stand-in for the reporter.
func room(with_table: bool, table_size := Vector3(2.4, 1.0, 0.8)) -> Dictionary:
	var world := Node3D.new()
	root.add_child(world)
	var floor_ := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	var fb := BoxShape3D.new()
	fb.size = Vector3(14, 0.2, 14)
	fs.shape = fb
	floor_.add_child(fs)
	floor_.position = Vector3(0, -0.1, 0)
	world.add_child(floor_)
	if with_table:
		var t := StaticBody3D.new()
		var ts := CollisionShape3D.new()
		var tb := BoxShape3D.new()
		tb.size = table_size
		ts.shape = tb
		t.add_child(ts)
		t.position = Vector3(0, table_size.y / 2.0, 0)
		world.add_child(t)
	var you := StaticBody3D.new()
	var ys := CollisionShape3D.new()
	var yc := CapsuleShape3D.new()
	yc.radius = 0.3
	yc.height = 1.7
	ys.shape = yc
	ys.position = Vector3(0, 0.85, 0)
	you.add_child(ys)
	world.add_child(you)
	you.global_position = Vector3(0, 0, 3.0)
	var r: Node3D = load("res://scripts/resident.gd").new()
	world.add_child(r)
	r.global_position = Vector3(0.15, 0, -3.0)
	r.target = you
	r.bounds = AABB(Vector3(-7, -1, -7), Vector3(14, 5, 14))
	r.start_hostile()
	return {"world": world, "kept": r, "you": you}


func _initialize() -> void:
	await process_frame

	# Open floor: a straight line
	var a := room(false)
	var r: Node3D = a.kept
	var widest := 0.0
	var reached := -1
	for i in 900:
		await physics_frame
		widest = maxf(widest, absf(r.global_position.x))
		if r.global_position.distance_to(a.you.global_position) < 2.0:
			reached = i
			break
	check(reached > 0, "across open floor it reaches you (%d frames)" % reached)
	check(widest < 0.3, "in a straight line (strayed %.2f m)" % widest)
	a.world.queue_free()
	await frames(3)

	# A table in the way: it goes round
	var b := room(true)
	r = b.kept
	var reached_b := -1
	var stuck_longest := 0
	var stuck := 0
	var last: Vector3 = r.global_position
	for i in 1500:
		await physics_frame
		if r.state == r.State.STALKING:
			stuck = stuck + 1 if r.global_position.distance_to(last) < 0.004 else 0
			stuck_longest = maxi(stuck_longest, stuck)
		last = r.global_position
		if r.global_position.distance_to(b.you.global_position) < 2.0:
			reached_b = i
			break
	check(reached_b > 0, "with a table in the way it still reaches you (%d frames)" % reached_b)
	check(reached_b > 0 and reached_b < reached * 2.2, "and doesn't take forever about it (%d frames against %d in the open)" % [reached_b, reached])
	check(stuck_longest < 30, "it never stands pushing at the table (longest standstill %d frames)" % stuck_longest)
	b.world.queue_free()
	await frames(3)

	# A long counter: it commits to one side instead of dithering
	var c := room(true, Vector3(5.0, 1.0, 0.8))
	r = c.kept
	var flips := 0
	var side := 0
	var reached_c := -1
	for i in 2400:
		await physics_frame
		if r._steer_side != 0 and side != 0 and r._steer_side != side:
			flips += 1
		if r._steer_side != 0:
			side = r._steer_side
		if r.global_position.distance_to(c.you.global_position) < 2.0:
			reached_c = i
			break
	check(reached_c > 0, "round a long counter too (%d frames)" % reached_c)
	check(flips <= 1, "without changing its mind about which way (%d changes)" % flips)

	# You step out of its room: it stops, as before
	c.you.global_position = Vector3(0, 0, 30.0)
	await frames(20)
	var at: Vector3 = r.global_position
	await frames(120)
	check(r.global_position.distance_to(at) < 0.05, "it doesn't follow you out of its room")
	c.world.queue_free()

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

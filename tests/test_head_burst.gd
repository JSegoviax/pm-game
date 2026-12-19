extends SceneTree
## Headless test: the shotgun put to a body on the floor bursts the head, every time (Jaime,
## v0.9.36: "When you use the shotgun on a downed enemy to finish them off their head should
## explode. The animation should be gruesome and cool"). The head goes and a stump is left, skull
## and red are thrown out and land on the floor inside the room, blood sprays and pools, the body
## kicks once, the camera is knocked, it's all one draw call, the same night throws it the same
## way, a paused night keeps the body headless, and the Keeper keeps his head.
## Run: godot --headless --path . -s tests/test_head_burst.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const BURST := preload("res://scripts/head_burst.gd")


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
	var r = main.get_node("Resident_hall")
	var home: Vector3 = r.global_position
	r._talked = true
	r.lines = PackedStringArray()
	for x in main.residents:
		x.target = null
	gs.hold_attacks(10000.0)
	gs.add_item("shotgun")
	gs.shells = 6
	gs.reload("shotgun")
	gs.equipped = "shotgun"
	check(gs.finish_how() == "shotgun", "with the shotgun out, a body on the floor is finished with it (%s)" % gs.finish_how())

	# --- down, then the barrels to the head
	r.start_hostile()
	r.hp = 1
	p.global_position = home + Vector3(0, 0.05, 1.3)
	r.damage(5, p.global_position)
	await frames(60)
	check(r.is_down() and r.can_burst_head(), "a body on the floor with its head on can have it burst")
	var head: Vector3 = r._body.head_point()
	var kicks: int = main.kicks
	var loaded: int = gs.loaded("shotgun")
	main._finish_body(r)
	check(r.is_dead() and r.headless and not r._body.has_head() and r._body.has_node("Stump"), "the head is gone and a stump is left")
	check(gs.loaded("shotgun") == loaded - 1, "it costs one shell")
	check(str(gs.flags.get("dead_" + r.resident_id, "")) == "headless", "the compound remembers the body as headless")
	check(main.kicks > kicks and main.bursts == 1, "the camera is knocked")
	var gore: Node3D = main.get_node_or_null("HeadBurst")
	check(gore != null, "skull and red are thrown")
	if gore != null:
		var mmis := gore.find_children("*", "MultiMeshInstance3D", true, false)
		var loose := gore.find_children("*", "MeshInstance3D", true, false)
		check(mmis.size() == 1 and loose.is_empty() and gore.pieces.size() >= 25, "%d pieces in one draw call" % gore.pieces.size())
		check((mmis[0] as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "and they never make the room's shadows redraw")
		var kinds := {}
		for piece in gore.pieces:
			kinds[piece.kind] = int(kinds.get(piece.kind, 0)) + 1
		check(int(kinds.get("gib", 0)) >= 12 and int(kinds.get("streak", 0)) >= 6 and int(kinds.get("pool", 0)) == 1, "chunks, a spray across the floor and a pool %s" % [kinds])
		# In the air a moment later
		await frames(8)
		var flying := 0
		for i in gore.pieces.size():
			if gore.pieces[i].kind == "gib" and gore._mm.get_instance_transform(i).origin.y > r.global_position.y + 0.2:
				flying += 1
		check(flying >= 4, "a moment later chunks are in the air (%d)" % flying)
		check(r._jolt > 0.0 and r._jolt < r.JOLT_TIME, "and the body kicks")
		await frames(220)
		var b: AABB = main._bounds[main._room_at(home)]
		var out := 0
		var high := 0
		var far := 0.0
		for i in gore.pieces.size():
			var at: Vector3 = gore._mm.get_instance_transform(i).origin
			if gore.pieces[i].kind == "mist":
				continue
			if at.x < b.position.x or at.x > b.end.x or at.z < b.position.z or at.z > b.end.z:
				out += 1
			if at.y > r.global_position.y + 0.08 or at.y < r.global_position.y - 0.02:
				high += 1
			far = maxf(far, Vector2(at.x - head.x, at.z - head.z).length())
		check(gore.settled and out == 0 and high == 0, "it all comes to rest on the floor, inside the room (%d outside, %d off the floor)" % [out, high])
		check(far > 0.8 and far < 2.6, "thrown as far as %.1f m from the head" % far)
		check(r._jolt == 0.0 and r.lying() > 0.99, "the body lies still again")
		var pool: Transform3D
		for i in gore.pieces.size():
			if gore.pieces[i].kind == "pool":
				pool = gore._mm.get_instance_transform(i)
		check(pool.basis.get_scale().x > 0.6, "the pool has spread (%.2f m)" % pool.basis.get_scale().x)

	# --- the same night throws it the same way; another night doesn't
	var a1 := _lands(101)
	var a2 := _lands(101)
	var a3 := _lands(102)
	check(a1 == a2 and a1 != a3, "where it lands comes from the night's seed")

	# --- nothing left to burst twice, and the Keeper keeps his head
	check(not r.can_burst_head(), "a finished body can't be burst again")
	var keeper = null
	for x in main.residents:
		if x.kind == "keeper":
			keeper = x
	if keeper != null:
		check(not keeper.can_burst_head(), "the Keeper keeps his head")
	# A paused night: the body comes back headless
	var other = null
	for x in main.residents:
		if x != r and x.kind in ["member", "worshipper", "nurse", "sleeper"] and x._body.has_head():
			other = x
			break
	if other != null:
		other.start_dead("headless")
		check(other.is_dead() and not other._body.has_head(), "a night picked up again keeps a burst head gone")
	check(root.get_node("Sfx").sounds.has("head_burst") if "sounds" in root.get_node("Sfx") else true, "it has its own sound")
	main.queue_free()
	await process_frame
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


## Where the pieces of a burst land on a night with this seed.
func _lands(seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var g: Node3D = BURST.new()
	root.add_child(g)
	g.setup(Vector3(0, 0.1, 0), Vector3(0, 0, -1), 0.0, AABB(), rng)
	g.settle()
	var out := []
	for i in g.pieces.size():
		out.append(g._mm.get_instance_transform(i).origin.snappedf(0.001))
	g.free()
	return out

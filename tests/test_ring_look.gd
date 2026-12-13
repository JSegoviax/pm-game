extends SceneTree
## Headless test: the two gold rings are drawn as round gold bands with a hole, not as the
## lump of glowing boxes that showed white on the Deck's item screen (fixed in v0.9.29).
## Run: godot --headless --path . -s tests/test_ring_look.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1


func _band(n: Node) -> MeshInstance3D:
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh is ArrayMesh and c.mesh.get_surface_count() == 3:
			return c
	return null


func _initialize() -> void:
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.force_seed = 777
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame

	var sizes := {}
	for id in ["ring_silas", "ring_ada"]:
		var look := Node3D.new()
		main._item_look(look, id, "curio")
		var name_: String = gs.ITEMS[id].name
		var band := _band(look)
		check(band != null, "the %s is one band, with a top, an outside and an inside" % name_)
		if band == null:
			look.free()
			continue
		var box: AABB = band.get_aabb()
		sizes[id] = box.size.x
		check(absf(box.size.x - box.size.z) < 0.002 and box.size.y < box.size.x * 0.5,
			"the %s lies flat and round (%.3f across, %.3f tall)" % [name_, box.size.x, box.size.y])
		# The hole: no corner of the inside wall comes near the middle
		var arr: Array = band.mesh.surface_get_arrays(2)
		var nearest := INF
		for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
			nearest = minf(nearest, Vector2(v.x, v.z).length())
		check(nearest > box.size.x * 0.3, "the %s has its hole (inside %.3f from the middle)" % [name_, nearest])
		# Flat golds, not the gold texture that the glow washed out to white
		var top: StandardMaterial3D = band.get_surface_override_material(0)
		var inside: StandardMaterial3D = band.get_surface_override_material(2)
		var lit := top.albedo_color * (1.0 + top.emission_energy_multiplier)
		check(top.albedo_texture == null and top.albedo_color.r > top.albedo_color.b * 2.5,
			"the %s's gold is a gold, not a near white" % name_)
		check(lit.b < 1.0, "even with its glow, the %s's blue stays low, so it can't wash out to white" % name_)
		check(inside.albedo_color.v < top.albedo_color.v * 0.7, "the %s's inside is in shadow" % name_)
		look.free()
	if sizes.size() == 2:
		check(sizes["ring_ada"] < sizes["ring_silas"], "Clara's ring is the smaller one")

	# Where you find it, it stands on its edge
	var spot: Vector3 = main.player.global_position + Vector3(0.6, 0, 0)
	main._pickup("ring_silas", spot)
	var holder: Node3D = null
	for c in main.get_children():
		if c is Node3D and c.global_position.is_equal_approx(spot) and c.get_child_count() > 0:
			holder = c
	check(holder != null, "the ring is put down in the room")
	if holder != null:
		var look: Node3D = holder.get_child(0)
		check(absf(look.rotation.x - PI / 2) < 0.01, "and stands on its edge there, to catch the light")
		var band := _band(look)
		check(band != null and band.global_position.y - 0.022 * look.scale.y > spot.y - 0.002, "resting on the floor, not through it")

	gs.reset_all()
	main.queue_free()
	await process_frame
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

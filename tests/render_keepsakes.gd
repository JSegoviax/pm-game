extends SceneTree
## Pictures of the keepsakes (the two gold rings and the spare spectacles) on the item screen,
## in the big turning view and the slots, and on the pick-up screen. Added with the gold ring's
## new model (v0.9.29), which had read as a lump of white squares.
## Needs a screen (or a virtual one: xvfb-run -a):
##   godot --path . --rendering-driver opengl3 -s tests/render_keepsakes.gd -- <output folder>
## Erases the save, like the tests.

var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func shot(name_: String, wait := 14) -> void:
	await ticks(wait)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	load("res://scripts/story_events.gd").muted = true
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.tutorial_seen = true
	gs.force_seed = 20261211
	gs.pending = "night"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	for r in main.residents:
		r.set_physics_process(false)
		r.visible = false
	main.hud.fade(0.0, 0.01)
	main.hud.hide_card(0.0, 0.01)
	main.hud.pad = true
	# Where the first ring lies tonight, through the room's own camera
	var band := _find_band(main)
	if band != null:
		var at: Vector3 = band.global_position
		main.player.global_position = Vector3(at.x + 0.9, main.player.global_position.y, at.z + 0.6)
		main.player.face_point(at)
		main.player.frozen = true
		for i in 4:
			await physics_frame
		main._update_camera(true)
		await ticks(5)
		print("ring on screen at ", root.get_viewport().get_camera_3d().unproject_position(at), " room ", main._room_at(at), " y ", at.y)
		await shot("world_gold_ring_%s" % str(main._room_at(at)).to_snake_case(), 20)
		# And up close, from a camera of our own a little above it
		var room_cam := root.get_viewport().get_camera_3d()
		var cam := Camera3D.new()
		main.add_child(cam)
		cam.fov = 40.0
		cam.look_at_from_position(at + Vector3(0.25, 0.22, 0.45), at)
		cam.make_current()
		await shot("world_gold_ring_close", 10)
		cam.queue_free()
		room_cam.make_current()
	else:
		print("no ring lying out tonight")
	# The item screen as Jaime had it on the Deck: the ring beside a pipe, a bandage and a keycard
	gs.inventory.clear()
	gs.ammo = 0
	for id in ["pipe", "ring_ada", "observer_lenses", "bandages", "key_keycard", "ring_silas"]:
		gs.add_item(id)
	gs.equipped = "pipe"
	var inv = main.inventory_ui
	for pair in [[5, "items_gold_ring"], [1, "items_small_gold_ring"], [2, "items_spectacles"]]:
		inv._sel = pair[0]
		inv.open()
		await shot(pair[1], 30)
		if pair[0] == 5:
			# Turned a little, as when you look it over, and turned to its inside
			inv.set_angle(1.2, 0.5)
			await shot("items_gold_ring_turned", 10)
			inv.set_angle(0.0, 0.0)
			await shot("items_gold_ring_edge", 10)
		inv.close()
		await ticks(10)
	# The pick-up screen, hands free and hands full
	main._busy = false
	main._pickup_screen("ring_silas", 1, "Gold Ring")
	await shot("pickup_gold_ring", 30)
	main.hud._picked.emit(1)
	await ticks(10)
	gs.inventory.remove_at(gs.inventory.find("ring_silas"))
	gs.inventory.remove_at(gs.inventory.find("ring_ada"))
	main._busy = false
	main._pickup_screen("ring_ada", 1, "Small Gold Ring")
	await shot("pickup_small_gold_ring", 30)
	main.hud._picked.emit(1)
	await ticks(10)
	gs.reset_all()
	quit()


## The ring band lying in the room (its mesh has three surfaces: faces, outside, inside).
func _find_band(n: Node) -> Node3D:
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh is ArrayMesh and c.mesh.get_surface_count() == 3:
			return c
		var f := _find_band(c)
		if f != null:
			return f
	return null

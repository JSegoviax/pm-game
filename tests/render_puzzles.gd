extends SceneTree
## Pictures of the puzzles and the item screen, through the game's own cameras at 320x240:
## the reporter at each puzzle, the puzzle's menu, what solving it changes, and items examined.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_puzzles.gd -- <output folder> [seed]
## Erases the save, like the tests.

var main
var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func tap(action: String) -> void:
	await process_frame   # after a picture we're at the end of a frame: press at the start of the next
	Input.action_press(action)
	await ticks(2)
	Input.action_release(action)
	await ticks(3)


func shot(name_: String) -> void:
	await ticks(12)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_)


## Stands the reporter where `entry` is the thing the action button would use, facing it.
func stand_at(entry: Dictionary) -> void:
	var p: Vector3 = entry.pos.call()
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.exclude = [main.player.get_rid()]
	var best := p
	var best_d := INF
	var r: float = entry.range
	for xi in range(-10, 11):
		for zi in range(-10, 11):
			var off := Vector3(xi, 0, zi) * r / 10.0
			if off.length() > r * 0.9:
				continue
			var at := p + off
			q.transform = Transform3D(Basis(), at + Vector3(0, 0.95, 0))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			# prefer about half the range away, so the reporter isn't inside the thing
			var d := absf(off.length() - r * 0.5)
			if d < best_d:
				best_d = d
				best = at
	main.player.global_position = Vector3(best.x, p.y + 0.05, best.z)
	main.player.face_point(Vector3(p.x, p.y, p.z) + (p - best).normalized() * 0.5)
	main.player.frozen = true
	for i in 4:
		await physics_frame
	main._update_camera(true)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.force_seed = int(args[1]) if args.size() > 1 else 20261211
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
		r.set_physics_process(false)   # everyone holds still for the pictures
	main.hud.fade(0.0, 0.01)
	var pz = main.puzzles

	# The chapel: the hymn board, its menu, the hymnal, the notice, and the open reliquary
	await stand_at(pz.entries.hymn_board)
	await shot("01_chapel_hymn_board")
	pz.entries.hymn_board.action.call()
	await ticks(10)
	await tap("turn_right")
	await tap("turn_right")
	await shot("02_hymn_board_menu")
	await tap("cancel")
	pz.entries.hymnal.action.call()
	await shot("03_hymnal")
	await tap("cancel")
	await stand_at(pz.entries.order_of_service)
	await shot("04_welcome_hall_order_of_service")
	pz.entries.order_of_service.action.call()
	await shot("05_order_of_service_text")
	await tap("cancel")
	for k in 3:
		gs.flags["hymn_%d" % k] = pz.hymns.answer[k]
	pz.solve_hymns()
	await stand_at(pz.entries.reliquary)
	await shot("06_reliquary_open_with_key")

	# The donor wall and the guest book
	await stand_at(pz.entries.donor_wall)
	await shot("07_donor_wall")
	pz.entries.donor_wall.action.call()
	await shot("08_donor_wall_menu")
	await tap("cancel")
	await stand_at(pz.entries.guest_book)
	await shot("09_guest_book")
	pz.entries.guest_book.action.call()
	await shot("10_guest_book_text")
	await tap("cancel")

	# Cold Storage: the coolant panel, drawer 12's tag, and the drawer once it's right
	await stand_at(pz.entries.coolant_panel)
	await shot("11_cold_storage_coolant_panel")
	pz.entries.coolant_panel.action.call()
	await ticks(10)
	await tap("turn_right")
	await shot("12_coolant_panel_menu")
	await tap("cancel")
	await ticks(6)
	pz.entries.drawer_tag.action.call()
	await shot("13_drawer_tag")
	await tap("cancel")
	pz.solve_coolant()
	await stand_at(pz.entries.coolant_panel)
	await shot("14_drawer_12_open")

	# The Ossuary: a niche's nameplate, the tomb's riddle, and the tomb opened
	await stand_at(pz.entries.niche_0)
	await shot("15_ossuary_niche")
	pz.entries.niche_0.action.call()
	await shot("16_niche_nameplate")
	await tap("cancel")
	await stand_at(pz.entries.tomb)
	pz.entries.tomb.action.call()
	await shot("17_tomb_riddle")
	await tap("cancel")
	pz.solve_tomb()
	await stand_at(pz.entries.tomb)
	await shot("18_tomb_open")

	# The Sanctum door, empty and then with all three seals
	var door = null
	for it in main.interactables:
		if (it.pos.call() as Vector3).distance_to(main.CHOIR + Vector3(0, 0, -6.94)) < 0.3:
			door = it
	await stand_at(door)
	await shot("19_sanctum_door_empty")
	for s in pz.SEALS:
		gs.add_item(s)
		pz.set_seal(s)
	await shot("20_sanctum_door_three_seals")

	# The item screen: the list with its spinning preview, an item examined, a secret found
	gs.inventory.clear()
	for id in ["pocket_hymnal", "key_crypt", "lamp_oil", "seal_blood", "pipe"]:
		gs.add_item(id)
	var inv = main.inventory_ui
	inv.open()
	await shot("21_items")
	await tap("interact")
	await shot("22_item_menu")
	await tap("move_back")
	await tap("interact")
	await shot("23_examine_hymnal")
	inv.set_angle(0.3, -1.4)
	inv.look_closer()
	await shot("24_hymnal_secret_found")
	await tap("cancel")
	inv.examine()   # the hymnal is gone: the first slot is the iron key now
	inv.set_angle(0.5, -1.3)
	inv.look_closer()
	await shot("25_iron_key_tag_secret")
	inv.close()
	gs.reset_all()
	quit()

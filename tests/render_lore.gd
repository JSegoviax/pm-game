extends SceneTree
## Pictures of files: one lying in a room, a page read where it lies, the Files folder on the
## item screen, and a file read again from the folder.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_lore.gd -- <output folder> [seed]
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
		r.set_physics_process(false)
	main.hud.fade(0.0, 0.01)
	var lore = main.lore
	var id := "desk_log" if lore.placed.has("desk_log") else str(lore.placed.keys()[0])
	await stand_at(lore.placed[id].entry)
	await shot("01_file_on_the_floor")
	lore.placed[id].entry.action.call()
	await shot("02_reading_where_it_lies")
	main.hud._picked.emit(0)
	await ticks(10)
	for f in ["june_1", "visitor_rules", "nell_letter"]:
		if lore.placed.has(f):
			lore.take(f)
			for k in 6:
				await ticks(3)
				if main.hud._choice_active:
					main.hud._picked.emit(1 if lore.world_pages(f).size() > 1 else 0)
	await ticks(10)
	var inv = main.inventory_ui
	inv._sel = inv.FILES_SLOT
	inv.open()
	await shot("03_items_with_folder")
	inv.open_files()
	await shot("04_folder_list")
	inv.read_file(inv.files().find("nell_letter"))
	await shot("05_reading_page_1")
	inv.turn_page(1)
	await shot("06_reading_page_2")
	inv.close()
	gs.reset_all()
	quit()

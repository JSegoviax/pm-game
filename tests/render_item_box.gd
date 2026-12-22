extends SceneTree
## Screenshots of the item boxes (v0.9.26): each safe room's box through the room's own camera,
## with the reporter in front of it, then the box screen (also at the Deck's 1280x800) and the
## pick-up screen (hands full).
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_item_box.gd -- <output folder>
## Erases the save, like the other tests.

func shot(out: String, name: String, scale := 3) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	load("res://scripts/story_events.gd").muted = true
	var seen := {}
	var main: Node = null
	for seed in [11, 22, 33, 44, 66, 99]:
		gs.reset_all()
		gs.meta.tutorial_done = true
		gs.tutorial_seen = true
		gs.force_seed = seed
		gs.pending = "night"
		main = load("res://scenes/main.tscn").instantiate()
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
		for b: Node3D in main.item_boxes:
			var room: String = main._room_at(b.global_position + Vector3(0, 0.1, 0))
			var key := "%s %s" % [room, b.position]
			if seen.has(key):
				continue
			seen[key] = true
			main.player.global_position = b.global_position + b.global_basis.z * 0.9 + b.global_basis.x * 0.8
			main.player.face_point(b.global_position)
			main.player.frozen = true
			for i in 4:
				await physics_frame
			main._update_camera(true)
			await shot(out, "box_%s_%d" % [room.to_snake_case().replace("'", ""), seen.size()])
		if seed != 99:
			main.queue_free()
			for i in 3:
				await process_frame
	# The box's menu, and the pick-up screen with full hands
	var hud = main.hud
	gs.inventory.clear(); gs.ammo = 0; gs.box = [{"id": "pipe", "wear": 3}, {"id": "rounds", "n": 9}]
	for id in ["revolver", "bandages", "bandages", "bandages", "bandages"]:
		gs.inventory.append(id)
	gs.ammo = 6
	gs.box.append({"id": "lamp_oil"})
	gs.box.append({"id": "fire_axe", "wear": 12})
	gs.box.append({"id": "shells", "n": 4})
	main._busy = false
	main._item_box()
	main.box_ui.step(0, 0)
	await shot(out, "ui_box_menu")
	await shot(out, "ui_box_deck", 4)   # 1280x800, the Steam Deck's screen
	main.box_ui.step(-1, 0)
	main.box_ui.step(-1, 0)
	await shot(out, "ui_box_take")
	main.box_ui.close()
	await process_frame
	var pick = null
	for it in main.interactables:
		if str(it.prompt.call()) == "Pick up" and not it.has("lead"):
			pick = it
			break
	main._busy = false
	pick.action.call()
	await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
	await shot(out, "ui_pickup_full")
	hud._picked.emit(0)
	await shot(out, "ui_pickup_swap")
	hud._picked.emit(-1)
	hud._picked.emit(1)
	gs.inventory.pop_back()
	pick.action.call()
	await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
	await shot(out, "ui_pickup_room")
	hud._picked.emit(1)
	gs.reset_all()
	quit()

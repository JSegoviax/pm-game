extends SceneTree
## Pictures of the shotgun (v0.9.18): on its rack in the Grounds' safe room, then on the item
## screen with its shells, examined, and with the secret on the stock. Needs a screen:
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tests/render_shotgun.gd -- <output folder> [seed]
## Erases the save, like the tests.

var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func shot(name_: String, wait := 20) -> void:
	await ticks(wait)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders/shotgun"
	DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.tutorial_seen = true
	gs.force_seed = int(args[1]) if args.size() > 1 else 20261211
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
	main.hud.fade(0.0, 0.01)
	await ticks(420)   # let the night's title card go

	# 1. On the rack: stand a couple of steps off it, looking at it
	var rack: Dictionary = main.gun_racks[0]
	var p = main.player
	var inward := signf((rack.turn as Vector3).y)   # the rack's model turns to face into the room
	var spot: Vector3 = rack.pos + Vector3(inward, 0, 0) * 1.6
	spot.y = rack.pos.y - 1.3
	p.global_position = spot
	p.face_point(rack.pos)
	p.frozen = true
	for i in 4:
		await physics_frame
	main._update_camera(true)
	main.hud.show_message("")
	await shot("01_rack_" + rack.room.to_snake_case().replace("'", ""), 30)

	# 2. The item screen: the shotgun beside the revolver, the shells in their own slot
	gs.inventory.clear()
	for id in ["revolver", "rounds", "shotgun", "shells_box", "lamp_oil"]:
		gs.add_item(id)
	var inv = main.inventory_ui
	inv._sel = gs.inventory.find("shotgun")
	inv.open()
	await shot("02_items_shotgun", 200)
	inv._sel = gs.inventory.find("shells")
	inv._refresh("")
	await shot("03_items_shells", 200)
	inv._sel = gs.inventory.find("shotgun")
	inv._refresh("")
	inv.open_menu()
	await shot("04_shotgun_menu")
	inv.pick("Examine")
	await shot("05_shotgun_examine", 200)
	inv.find_secret("shotgun")
	await shot("06_shotgun_secret", 200)
	inv.close()
	await ticks(10)

	gs.reset_all()
	quit()

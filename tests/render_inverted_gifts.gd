extends SceneTree
## Pictures of what the compound turned over gives you (scripts/overturned.gd): the Observer with the
## bandana and without it, the screens for the bandana and the plate, the Keeper on his knee and
## dead, his plate on the floor, and the reporter wearing both. Needs a screen (or xvfb-run -a):
##   godot --path . --rendering-driver opengl3 -s tests/render_inverted_gifts.gd -- <output folder>
## Erases the save, like the tests.

var main
var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))


func who(kind: String) -> Node3D:
	for r in main.residents:
		if is_instance_valid(r) and r.kind == kind:
			return r
	return null


func stand(room: String, at: Vector3, look: Vector3) -> void:
	main.player.global_position = at
	main.player.face_point(look)
	main.player.frozen = true
	main._room = room
	await ticks(10)
	main._update_camera(true)
	await ticks(4)


func near(at: Vector3, from: Vector3) -> Camera3D:
	var c := Camera3D.new()
	root.add_child(c)
	c.cull_mask = 0xFFFFF
	c.fov = 45
	c.global_position = at + from
	c.look_at(at)
	c.make_current()
	return c


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()
	gs.meta.reporter = 3
	gs.meta.tutorial_done = true
	gs.begin_mode("overturned")
	gs.force_seed = 20261211
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started and not main.overturned.turning:
			break
		await process_frame
	main.hud.fade(0.0, 0.01)
	await create_timer(16.0).timeout   # the place's name and the first lines have gone
	for r in main.residents:
		r.target = null

	var ob := who("observer")
	await stand("Monitor Room", ob.global_position - ob.global_basis.z * 1.4, ob.global_position)
	await shot("1_observer_room")
	var cam := main.get_viewport().get_camera_3d() as Camera3D
	var c := near(ob.global_position + Vector3(0, 1.45, 0), (cam.global_position - ob.global_position).normalized() * 2.0 * Vector3(1, 0.2, 1))
	await ticks(4)
	await shot("2_observer_near")
	main._pickup_screen("bandana", 0, gs.item_name("bandana"))
	await ticks(12)
	await shot("3_bandana")
	main.hud._picked.emit(0)
	await ticks(4)
	main.put_on("bandana")
	ob._body.rebuild(func() -> void: ob._body.build_kind("observer_inverted", ob.resident_id))
	await ticks(12)
	await shot("4_observer_after")
	c.queue_free()
	cam.make_current()

	var k = main.keeper
	var spot: Vector3 = main.WELCOME + Vector3(0, 0.05, 0.6)
	for r in main.residents:
		if r != k and r.global_position.distance_to(spot) < 8.0:
			r.global_position += Vector3(0, -30, 0)
	await stand("Welcome Hall", spot + Vector3(0, 0, 1.7), spot)
	k._track_room = "Welcome Hall"
	k._appear("Welcome Hall", spot, PI)
	k.where = k.Where.HERE
	await ticks(6)
	main._sword_cut(k)
	await create_timer(1.2).timeout
	await shot("5_keeper_kneels")
	main._finish_body(k)
	await create_timer(0.6).timeout
	await shot("6_keeper_finished")
	await create_timer(3.0).timeout
	await shot("7_keeper_dead")
	c = near(k.global_position + Vector3(0, 0.3, 0.5), Vector3(1.8, 1.6, 1.8))
	await ticks(4)
	await shot("8_plate_on_floor")
	main._pickup_screen("keepers_plate", 0, gs.item_name("keepers_plate"))
	await ticks(12)
	await shot("9_plate")
	main.hud._picked.emit(0)
	await ticks(4)
	c.queue_free()
	cam.make_current()
	main.put_on("keepers_plate")
	await ticks(10)
	main._update_camera(true)
	await ticks(4)
	await shot("10_worn_room")
	c = near(main.player.global_position + Vector3(0, 1.1, 0), -main.player.global_basis.z * 2.2 + main.player.global_basis.x * 1.0)
	gs.equipped = "dracula_sword"
	await ticks(12)
	await shot("11_worn_near")
	c.queue_free()
	main.queue_free()
	await ticks(5)
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()
	quit()

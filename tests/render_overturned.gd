extends SceneTree
## Pictures of the compound turned over (scripts/overturned.gd): how a night in it opens (on its
## head, coming round with the name over it, upright), the same room before and after, a Kept with the green light over its head, Father Ashgrove on his feet, and
## Dracula's Sword on the item screen. Needs a screen (or a virtual one: xvfb-run -a):
##   godot --path . --rendering-driver opengl3 -s tests/render_overturned.gd -- <output folder> [seed]
## Erases the save, like the tests.

var main
var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func shot(name_: String, wait := 20) -> void:
	var watch = main.hud.get_node_or_null("StoryWatch")
	if watch:
		watch.visible = false
	await ticks(wait)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_, " in ", main._room)


func night(gs, opening := false) -> void:
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	if opening:
		var ov = main.overturned
		await create_timer(2.6).timeout
		await shot("2_opening_upside_down", 1)
		await create_timer(ov.HANG_TIME - 2.6 + ov.TURN_TIME * 0.45).timeout
		await shot("2_opening_turning", 1)
		for i in 400:
			if not ov.turning:
				break
			await process_frame
		await shot("2_opening_upright", 10)
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
	main.hud.fade(0.0, 0.01)
	main.hud.show_message("")
	await ticks(30)


## Stands the reporter a step in front of `r`, facing it, and holds still for the picture.
func beside(r: Node3D, d := 1.6) -> void:
	r.target = null
	var fwd: Vector3 = -r.global_transform.basis.z
	main.player.global_position = r.global_position + fwd * d + r.global_transform.basis.x * 0.7
	main.player.face_point(r.global_position)
	main.player.frozen = true
	for i in 4:
		await physics_frame
	main._update_camera(true)


func by_id(id: String) -> Node3D:
	for x in main.residents:
		if is_instance_valid(x) and x.resident_id == id:
			return x
	return null


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	var seed_ := int(args[1]) if args.size() > 1 else 20261211
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()
	gs.meta.reporter = 3
	gs.meta.tutorial_done = true
	gs.remember("story_printed")
	gs.save_meta()

	# The Welcome Hall the right way up, after the story has run
	gs.force_seed = seed_
	await night(gs)
	var w := by_id("welcome")
	if w:
		await beside(w)
		await shot("1_welcome_hall_before")
	main.queue_free()
	await ticks(5)

	# And turned over
	gs.begin_mode("overturned")
	gs.force_seed = seed_
	await night(gs, true)
	w = by_id("welcome")
	if w:
		await beside(w)
		await shot("2_welcome_hall_overturned")
	main.open_map()
	await shot("2_map", 20)
	main.map_screen._closed.emit()
	await ticks(5)
	# A Kept with the green light over its head
	var hosts: Array = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and r.has_meta("zero_host"))
	for i in mini(2, hosts.size()):
		await beside(hosts[i], 1.8)
		await shot("%d_host_%s" % [3 + i, str(hosts[i].home_room).to_snake_case()])
	# Father Ashgrove, once he's the last body it has
	var f := by_id("founder")
	if f:
		gs.meta.world["zero_cut"] = 5
		main.overturned._wake_founder(f, true)
		f.target = null
		await beside(f, 2.0)
		await shot("5_father_ashgrove_overturned", 30)
	# The sword on the item screen
	main.hud.pad = true
	var inv = main.inventory_ui
	inv._sel = 0
	inv.open()
	await shot("6_dracula_sword", 40)
	inv.examine()
	await shot("7_dracula_sword_examine", 40)
	inv.close()
	await ticks(10)
	main.queue_free()
	await ticks(5)
	gs.erase_mode("overturned")
	gs.back_to_story()
	gs.reset_all()
	quit()

extends SceneTree
## Pictures of the post-mortem's screens at the Steam Deck's size (X02, v0.9.31): a night like
## the one in Jaime's photo (reporter four, two leads sent, one lost), and a late night with
## nearly the whole story in. Needs a screen (or a virtual one: xvfb-run -a):
##   godot --path . --rendering-driver opengl3 -s tests/render_post_mortem.gd -- <output folder>
## Erases the save, like the tests.

var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func _night(gs, reporter: int, sent: Array) -> Node:
	gs.reset_all()
	gs.tutorial_seen = true
	gs.meta.tutorial_done = true
	gs.meta.reporter = reporter - 1
	gs.meta.history = []
	for n in range(1, reporter):
		gs.meta.history.append({"reporter": n, "time": 300.0 + 60 * n, "cause": "caught in Chapel", "rooms": ["Foyer"]})
	gs.meta.sent = sent
	gs.save_meta()
	gs.force_seed = 645907682
	gs.pending = "night"
	load("res://scripts/story_events.gd").muted = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await ticks(30)
	var rooms: Array = main._bounds.keys()
	for i in int(rooms.size() * 0.6):   # most of tonight's compound walked by someone
		gs.remember("seen_" + str(rooms[i]).to_snake_case())
	return main


func _shoot_pages(main, pages: Array, name_: String) -> void:
	var done := [false]
	var run := func() -> void:
		await main._show_pages(pages, ["Send the next reporter"])
		done[0] = true
	main.hud.set_black(true)
	run.call()
	var n := 0
	for i in 60 * 30:
		await process_frame
		if done[0]: break
		if main.hud._choice_active and main.hud._arm <= 0:
			await ticks(12)
			await RenderingServer.frame_post_draw
			n += 1
			var img: Image = root.get_texture().get_image()
			img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
			img.save_png(out.path_join("%s_%d.png" % [name_, n]))
			print("shot %s_%d %s" % [name_, n, img.get_size() / 3])
			main.hud._picked.emit(0)   # Select, as the A button does
			await ticks(4)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")

	# Reporter four: the batch label and the consent form sent, the note with numbers lost
	var main = await _night(gs, 4, ["lead_ledger", "lead_benefactors"])
	gs.add_lead("lead_batch")
	gs.add_lead("lead_trial")
	gs.send_leads()
	gs.add_lead("lead_code")
	gs.inventory.clear()
	for id in ["pipe", "seal_word", "shotgun", "revolver", "iodine"]:
		gs.inventory.append(id)
	gs.log_event("opened", {"what": "the basement gate"})
	gs.log_event("opened", {"what": "the Compline door"})
	gs.night_time = 22 * 60 + 6
	var summary: Dictionary = gs.end_night("caught in Boathouse")
	await _shoot_pages(main, main._post_mortem_pages(summary), "pm_night")
	main.queue_free()
	await ticks(5)

	# Reporter nine: almost everything in, the tapes sent tonight
	main = await _night(gs, 9, ["lead_ledger", "lead_benefactors", "lead_batch", "lead_trial", "lead_code",
		"lead_shipping", "lead_founding", "lead_reel", "lead_roadmap"])
	gs.add_lead("lead_tapes")
	gs.send_leads()
	gs.inventory.clear()
	gs.inventory.append("fire_axe")
	gs.night_time = 41 * 60 + 30
	summary = gs.end_night("caught in Cold Storage")
	await _shoot_pages(main, main._post_mortem_pages(summary), "pm_late")
	main.queue_free()
	await ticks(5)
	gs.reset_all()
	quit(0)

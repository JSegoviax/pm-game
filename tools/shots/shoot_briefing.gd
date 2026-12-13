extends SceneTree
## The shot tool for package 5: still pictures of the briefing (X01), the post-mortem (X02) and
## a reactive line, for review. Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tools/shots/shoot_briefing.gd -- <out folder>
## Erases the save, like the tests.

var gs
var out := ""


func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 640:
		img.resize(640, int(640.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name + ".png"))
	print("saved ", name)


func ticks(n: int) -> void:
	for i in n: await process_frame


func tap(action: String) -> void:
	Input.action_press(action); await ticks(2); Input.action_release(action); await ticks(3)


func said(text: String) -> bool:
	return gs.events.any(func(e) -> bool: return e.type == "message" and str(e.get("text", "")).contains(text))


func night(reporter_before: int, history: Array, sent: Array, dispatches: Array) -> Node:
	gs.reset_all()
	gs.tutorial_seen = true
	gs.meta.reporter = reporter_before
	gs.meta.history = history
	gs.meta.sent = sent
	gs.meta.dispatches = dispatches
	gs.force_seed = 4242
	gs.debug["demo_stay"] = true
	gs.pending = "night"
	paused = false
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await ticks(20)
	return main


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")

	# X01, reporter one: the board's line after the press pass and the editor's note
	var main = await night(0, [], [], [])
	while not said("The board at the office:") and gs.night_time < 40.0:
		await process_frame
		if main.hud.talking:
			await ticks(60)
			Input.action_press("interact"); await ticks(2); Input.action_release("interact")
	await ticks(40)
	await snap("x01_board_line")
	# The board in the papers: the Files folder, then the page
	var inv = main.inventory_ui
	inv._sel = inv.FILES_SLOT
	inv.open()
	await ticks(4)
	inv.open_files()
	await ticks(3)
	var at: int = main.lore.folder().find("evidence_board")
	for i in at:
		await tap("move_back")
	await ticks(10)
	await snap("x01_board_in_files")
	inv.read_file()
	await ticks(10)
	await snap("x01_board_page")
	await tap("cancel")
	await tap("cancel")
	await tap("cancel")
	main.queue_free()
	await ticks(3)

	# X01, reporter three: the briefing screen with the board, the consent forms sent home
	main = await night(2, [
		{"reporter": 1, "rooms": ["Foyer", "Chapel"], "cause": "caught", "time": 400.0},
		{"reporter": 2, "rooms": ["Foyer", "Records Room"], "cause": "caught", "time": 700.0}],
		["lead_ledger", "lead_trial"],
		[{"reporter": 1, "header": "", "lines": ["CHURCH TAKING HUGE DONATIONS FOR THE WORK"]},
		{"reporter": 2, "header": "", "lines": ["CONSENT FORMS SIGNED BY TRIAL SUBJECTS"]}])
	var t := 0
	while not main.hud._choice_active and t < 600:
		await process_frame
		t += 1
	await ticks(30)
	await snap("x01_briefing_reporter3")
	Input.action_press("interact"); await ticks(2); Input.action_release("interact")
	await ticks(30)

	# A reactive line: Ames, to reporter three
	var hall = null
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == "hall":
			hall = r
	var react_line: String = main.story.react(hall, "talk") if hall else ""
	if hall:
		main.player.global_position = hall.global_position + hall.global_transform.basis.z * 1.4
		main.player.face_point(hall.global_position)
		main._update_camera(true)
		await ticks(30)
		main.hud.show_message("", 0.1)
		hall.engage(true)
		for i in 600:
			await process_frame
			if main.hud.talking and react_line != "" and main.hud._message.text.contains(react_line):
				await ticks(30)
				await snap("react_ames_ledger")
				break
			if main.hud.talking and i % 90 == 89:
				Input.action_press("interact"); await ticks(2); Input.action_release("interact")
	# X02: the post-mortem, with what they had on them
	for i in 40:
		await process_frame
		if main.hud.talking:
			Input.action_press("interact"); await ticks(2); Input.action_release("interact")
	gs.inventory.clear()
	for id in ["pipe", "bandages", "bandages", "key_infirmary"]:
		gs.inventory.append(id)
	gs.leads.append("lead_benefactors")
	var summary: Dictionary = gs.end_night("caught in the Chapel")
	var pm_first: Dictionary = main._post_mortem_pages(summary)[0]
	main.hud.choose(pm_first.title, ["Send the next reporter"], false, "\n".join(main._trim_blocks(pm_first.blocks)))
	await ticks(40)
	await snap("x02_post_mortem")
	gs.debug.erase("demo_stay")
	gs.reset_all()
	quit(0)

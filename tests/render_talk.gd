extends SceneTree
## Films people talking: the intro's newsroom and its gate, and the talk in the house, each line up
## for as long as it takes to read. Needs a screen:
##   godot --path . --rendering-driver opengl3 --fixed-fps 30 -s tests/render_talk.gd -- <folder> <set> [<set> ...]
## Sets: newsroom, newsroom_short, gate (the intro); hall, observer, nurse, benefactor, worshipper,
## choir (a word with one of the people in the house); founder; first_turn (the East Hallway on the
## first night). Writes <folder>/<set>/0001.jpg ...; turn one into a film with
##   ffmpeg -framerate 30 -i <folder>/<set>/%04d.jpg -pix_fmt yuv420p <set>.mp4
## With no set named it saves a still every second of a few of them (tools/ci/render_screenshots.sh).
## It runs on older versions too (copy it into a worktree). Erases the save, like the other tests.

const FPS := 30


var gs: Node
var _out := ""
var _frame := 0
var _every := 0
var _film := true


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	gs = root.get_node("GameState")
	await process_frame
	var sets: Array = args.slice(1)
	if sets.is_empty():
		sets = ["newsroom_short", "hall"]
		_every = 30
	for what: String in sets:
		_out = out.path_join(what)
		_frame = 0
		_film = true
		DirAccess.make_dir_recursive_absolute(_out)
		if what in ["newsroom", "newsroom_short", "gate"]:
			await _intro(what)
		else:
			await _house(what)
		print("filmed ", what, ": ", _frame, " frames")
	gs.reset_all()
	quit()


func _step() -> void:
	await physics_frame
	await process_frame
	await RenderingServer.frame_post_draw
	if not _film:
		return
	_frame += 1
	if _every == 0:
		root.get_texture().get_image().save_jpg(_out.path_join("%04d.jpg" % _frame), 0.95)
	elif _frame % _every == 1:
		root.get_texture().get_image().save_png(_out.path_join("%04d.png" % _frame))


func _shoot(seconds: float) -> void:
	for i in int(round(seconds * FPS)):
		await _step()


func _tap() -> void:
	Input.action_press("interact")
	await _step()
	await _step()
	Input.action_release("interact")
	await _step()


## Whatever is being said stays up for as long as it takes to read, then A.
func _read(hud: Node) -> void:
	var text: String = hud._message.text
	if hud._choice_active:
		text = hud._menu_sub.text
	await _shoot(0.9 + text.length() / 16.0)
	await _tap()


func _intro(what: String) -> void:
	var intro_script = load("res://scripts/intro.gd")
	intro_script.forced = true
	gs.reset_all()
	gs.tutorial_seen = true
	gs.meta.reporter = 2 if what == "newsroom_short" else 0
	gs.meta.history = [{"reporter": 1, "cause": "caught", "rooms": ["Chapel"]}, {"reporter": 2, "cause": "caught", "rooms": ["Infirmary"]}] if what == "newsroom_short" else []
	gs.force_seed = 4242
	gs.pending = "night"
	gs.intro_due = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	_film = false
	root.add_child(main)
	var wanted := ["gate_wide", "member", "member_close", "gate_book", "gate_walk"] if what == "gate" else ["newsroom_wide", "frank", "frank_mid", "reporter", "corkboard", "wire_room", "frank_close"]
	for i in 100000:
		await _step()
		var intro := main.get_node_or_null("Intro")
		if intro == null:
			if _frame > 0 or main._started:
				break
			continue
		var on: bool = not intro.shots.is_empty() and intro.shots[-1] in wanted
		if _film and not on:
			break
		_film = on
		if not on:
			if i % 6 == 0:
				await _tap()
		elif str(main.hud._prompt.text) != "" or main.hud._choice_active:
			await _read(main.hud)
		elif intro.shots[-1] in ["gate_book"] and i % 60 == 0:
			await _tap()
		elif intro.shots[-1] in ["frank", "frank_mid"] and i % 60 == 0 and str(main.hud._message.text) == "":
			await _tap()   # the press pass
	_film = false
	main.queue_free()
	await process_frame
	intro_script.forced = false


func _house(what: String) -> void:
	gs.reset_all()
	gs.meta.reporter = 0 if what == "first_turn" else 7
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.tutorial_seen = true
	gs.force_seed = 20261211
	gs.pending = "night"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_film = false
	for i in 900:
		if main._started:
			break
		await process_frame
	main.hud.fade(0.0, 0.01)
	if what == "first_turn":
		load("res://scripts/story_events.gd").muted = true
		var hall: Vector3 = main._bounds["East Hallway"].get_center()
		for d in main.doors:
			if str(d.room) == "East Hallway":
				main._travel(d.to, d.yaw, d.room)
				break
		print("hall at ", hall)
		_film = true
		await _shoot(11.0)
		main.queue_free()
		await process_frame
		return
	var who: Node3D = null
	for r in main.residents:
		if r.resident_id == what or (r.kind == what and who == null):
			who = r
	if who == null:
		print("nobody here: ", what)
		return
	var room: String = main._room_at(who.global_position)
	var mid: Vector3 = main._bounds[room].get_center()
	var way := (mid - who.global_position) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.3 else -who.global_basis.z
	var p: CharacterBody3D = main.player
	p.global_position = who.global_position + way * 1.35
	p.velocity = Vector3.ZERO
	var to := who.global_position - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	for i in 30:
		await _step()
	_film = true
	await _shoot(1.5)
	main._resident_action(who)
	for i in 100000:
		await _step()
		if main.hud._choice_active or main.hud.talking:
			await _read(main.hud)
		elif i > 45:
			break
	await _shoot(1.0)
	_film = false
	main.queue_free()
	paused = false
	await process_frame

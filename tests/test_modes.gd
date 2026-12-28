extends SceneTree
## Classic and Modern, the two game modes (scripts/autosave.gd). Classic saves only at a typewriter,
## as the game always has. Modern also saves on coming into a room, picking something up and clearing
## a room, so closing the game doesn't lose the night. In both, a reporter who dies is gone.
##
## The saves are tested with real quits: each part runs in a copy of the game that is killed where it
## stands, with nothing said to it first, and the next copy picks up what's on the disk.
## Run: godot --headless --path . -s tests/test_modes.gd

const NOTE := "user://test_modes.json"   # what the copy that was killed knew, for the next one

var fails := 0
var gs: Node


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func until(ok: Callable, most := 900) -> bool:
	for i in most:
		if ok.call():
			return true
		await physics_frame
	return ok.call()


func tap(action: String) -> void:
	Input.action_press(action)
	for i in 2: await process_frame
	Input.action_release(action)
	for i in 3: await process_frame


func _initialize() -> void:
	gs = root.get_node("GameState")
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] == "copy":
		create_timer(240.0).timeout.connect(func() -> void: quit(3))   # a copy that got stuck
		await call("_copy_" + args[1], args.slice(2))
		quit(1 if fails > 0 else 0)
		return
	var kept: Dictionary = gs.settings.duplicate()
	await _the_choice()
	_real_quits()
	gs.settings.merge(kept, true)
	gs.save_settings()
	gs.reset_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NOTE))
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


# ---------------------------------------------------------------- the title

func _title() -> Node:
	gs.pending = ""
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await until(func() -> bool: return main.hud._choice_active and main.hud._menu_title.text == "P.M.")
	for i in 10: await process_frame   # a menu takes no button in its first frames
	return main


func _pick(main: Node, option: String) -> void:
	var row := -1
	for i in main.hud._options.size():
		if str(main.hud._options[i]).begins_with(option):
			row = i
	check(row >= 0, "%s is offered (%s)" % [option, main.hud._options])
	while main.hud._sel != row and row >= 0:
		await tap("move_back" if main.hud._sel < row else "move_forward")
	var from: String = main.hud._menu_title.text
	await tap("interact")
	await until(func() -> bool: return main.hud._choice_active and main.hud._menu_title.text != from, 30)
	for i in 10: await process_frame


func _the_choice() -> void:
	load("res://scripts/story_events.gd").muted = true
	gs.reset_all()
	var on_disk: Dictionary = gs.settings.duplicate()
	on_disk.erase("autosave")
	gs.SAFE.write(gs.SETTINGS_PATH, JSON.stringify(on_disk))
	gs.settings.autosave = false
	gs.load_settings()
	check(not gs.settings.autosave and not gs.autosaves(), "settings from before there were two modes are Classic")

	var main: Node = await _title()
	await _pick(main, "New Game")
	var hud: CanvasLayer = main.hud
	check(hud._menu_title.text == "Game mode" and hud._options == ["Classic", "Modern"], "New Game asks which mode (%s: %s)" % [hud._menu_title.text, hud._options])
	check(hud._sel == 0, "Classic is the one picked to start with")
	check(hud._menu_sub.text.contains("Classic: only a typewriter saves") and hud._menu_sub.text.contains("Modern: the game also saves when you enter a room") \
		and hud._menu_sub.text.contains("still gone"), "and says what each does, dying included (%s)" % hud._menu_sub.text)
	for scr in [Vector2(320, 240), Vector2(426, 266)]:
		check(hud.page_fits("Game mode", hud._menu_sub.text, hud._options, scr), "and it all fits at %s" % scr)
	await tap("move_back")
	check(hud._sel == 1, "Modern is one down")
	await tap("cancel")
	await until(func() -> bool: return hud._menu_title.text == "P.M.", 60)
	check(hud._menu_title.text == "P.M." and not gs.has_history() and not gs.settings.autosave, "backing out goes back to the title, and nothing is chosen or begun")
	await _pick(main, "New Game")
	await tap("move_back")
	main._intro_watched = true   # the opening has a test of its own
	await tap("interact")
	check(gs.settings.autosave, "Modern is chosen")
	check(bool(gs.SAFE.read(gs.SETTINGS_PATH).autosave), "and written down")
	await until(func() -> bool: return main._started)
	check(gs.has_history(), "the night begins")
	await until(func() -> bool: return main.autosave.saves > 0, 1500)
	check(main.autosave.saves > 0 and gs.has_save(), "Modern has saved it from the first room on")
	paused = false

	# Quit to title says where the night picks up
	main._tut_step = -1
	await until(func() -> bool: return not main._busy and main._ui_cd <= 0.0)
	await tap("pause")
	await until(func() -> bool: return hud._menu_title.text == "Paused", 60)
	await _pick(main, "Quit to title")
	await until(func() -> bool: return hud._menu_title.text.begins_with("Quit"), 60)
	check(hud._menu_sub.text.contains("last saved when you came into the Foyer") and not hud._menu_sub.text.contains("typewriter"),
		"quitting in Modern says where the night picks up (%s)" % hud._menu_sub.text)
	await tap("cancel")
	await until(func() -> bool: return hud._menu_title.text == "Paused", 60)
	# Settings has it too, and Classic from here saves nothing more
	await _pick(main, "Settings")
	await until(func() -> bool: return hud._menu_title.text == "Settings", 60)
	check(hud._options.has("Game mode: Modern"), "Settings shows the mode (%s)" % [hud._options])
	while hud._sel < hud._options.find("Game mode: Modern"):
		await tap("move_back")
	await tap("turn_right")
	check(hud._options.has("Game mode: Classic") and not gs.settings.autosave, "and changes it in the middle of a night")
	await tap("cancel")
	await tap("cancel")
	await until(func() -> bool: return not main._busy)
	var n: int = main.autosave.saves
	gs.log_event("pickup", {"id": "pipe"})
	await frames(30)
	check(main.autosave.saves == n, "back in Classic, nothing more is saved by itself")
	gs.settings.autosave = true
	await frames(30)
	check(main.autosave.saves == n + 1, "and picking Modern in the middle of a night saves it there and then")

	# What holds a save up: a scripted event, the walk out, a line on the screen
	for hold in [["_running", "story", "R03", ""], ["kind", "last_walk", "expose", ""], ["press_state", "eggs", "falling", ""], ["_busy", "", true, false]]:
		var on: Object = main if hold[1] == "" else main.get(hold[1])
		n = main.autosave.saves
		on.set(hold[0], hold[2])
		gs.log_event("pickup", {"id": "pipe"})
		for i in 10:
			main.autosave.tick()
		var waited: bool = main.autosave.saves == n
		on.set(hold[0], hold[3])
		main.autosave.tick()
		check(waited and main.autosave.saves == n + 1, "a save waits while %s is %s, then comes" % [hold[0], hold[2]])

	# The other endgame modes keep their own rules
	for m in ["long_night", "unbroken", "hardcore"]:
		gs.mode = m
		check(not gs.autosaves(), "%s doesn't save itself" % m)
	gs.mode = "randomizer"
	check(gs.autosaves(), "the Randomizer does")
	gs.mode = "story"

	# The log is written out a piece at a time, and comes back whole
	gs.log_event("message", {"text": "\"Quotes\", a comma, and a ] bracket"})
	gs.save_game(main.player.global_position, 0.0, 5, {"why": "room", "room": "Foyer", "hunt": -1, "queue": []})
	gs.log_event("message", {"text": "One more"})
	gs.save_game(main.player.global_position, 0.0, 5, {"why": "room", "room": "Foyer", "hunt": -1, "queue": []})
	var written: Dictionary = gs.SAFE.read(gs.SAVE_PATH)
	check(JSON.stringify(written.log) == JSON.stringify(JSON.parse_string(JSON.stringify(gs.events))), "the night's log is saved whole (%d events)" % gs.events.size())

	# What only a typewriter keeps for the reporters to come
	gs.key_ring.append("key_lauds")
	gs.flags["satchel"] = true
	main.autosave.due = "item"
	await frames(5)
	check(not gs.world("kept_key_lauds") and not gs.world("satchel_kept"), "an autosave keeps no hour key and no satchel for the next reporter")
	gs.save_game(main.player.global_position, 0.0, 5)
	check(gs.world("kept_key_lauds") and gs.world("satchel_kept"), "a typewriter does, as before")
	main.queue_free()
	await frames(3)

	# The title: a night waiting is never ended by a slip
	main = await _title()
	await _pick(main, "Send the next reporter")
	check(main.hud._menu_title.text == "Send the next reporter?" and main.hud._sel == 0, "in Modern, sending the next reporter asks first when a night is waiting")
	await tap("interact")
	await until(func() -> bool: return main.hud._menu_title.text == "P.M.", 60)
	check(gs.has_save(), "and keeps it")
	main.queue_free()
	await frames(3)


# ---------------------------------------------------------------- real quits

## Runs a copy of the game as `part` and adds up its checks. `killed`: it ends itself the hard way.
func _run(part: String, args := [], killed := true) -> void:
	var out := []
	var line: Array = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "tests/test_modes.gd", "--", "copy", part]
	line.append_array(args)
	var code := OS.execute(OS.get_executable_path(), line, out, true)
	var said := str(out[0]) if not out.is_empty() else ""
	var n := 0
	for l in said.split("\n"):
		if l.begins_with("PASS ") or l.begins_with("FAIL "):
			print("%s (%s %s)" % [l, part, " ".join(args)])
			n += 1
			if l.begins_with("FAIL "):
				fails += 1
	check(n > 0 and ((code != 0) if killed else true) and not said.contains("SCRIPT ERROR"),
		"%s %s ran, and %s" % [part, " ".join(args), "was killed (%d)" % code if killed else "ended"])
	if said.contains("SCRIPT ERROR") or n == 0:
		print(said.right(3000))


func _real_quits() -> void:
	for moment in ["room", "item", "clear"]:
		_run("play", ["modern", moment])
		_run("back", ["modern"], false)
	_run("play", ["classic", "room"])
	_run("gone", [], false)
	_run("play", ["classic", "item"])
	_run("gone", [], false)
	_run("play", ["classic", "clear"])
	_run("gone", [], false)
	for m in ["classic", "modern"]:
		_run("play", [m, "typewriter"])
		_run("back", [m], false)
		_run("play", [m, "die"])
		_run("gone", ["died"], false)
	_run("play", ["modern", "beside"])
	_run("back", ["modern", "beside"], false)


func _night(pending: String) -> Node:
	gs.pending = pending
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await until(func() -> bool: return main._started, 3000)
	main._tut_step = -1
	return main


func _write_note(main: Node, extra := {}) -> void:
	var p: Vector3 = main.player.global_position
	var note := {"room": main._room, "pos": [p.x, p.y, p.z], "health": main.player.health, "inventory": gs.inventory,
		"seed": gs.night_seed, "reporter": int(gs.meta.reporter), "why": str(gs.saved_as.get("why", "")), "ms": main.autosave.last_usec / 1000.0}
	note.merge(extra)
	var f := FileAccess.open(NOTE, FileAccess.WRITE)
	f.store_string(JSON.stringify(note))
	f.close()


func _note() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(NOTE))


## The game closed under the player: no goodbye, nothing flushed, nothing asked.
func _killed() -> void:
	OS.kill(OS.get_process_id())


func _hostile_in(main: Node, room: String, at: Vector3) -> Node3D:
	for r in main.residents:
		if is_instance_valid(r) and r.kind == "member" and r.has_method("start_hostile") and not r.is_dead():
			r.global_position = at
			r.bounds = main._bounds[room]
			r.home_room = room
			r.held_until = 0.0
			r.occupied = false
			r.provoked = true
			r.start_hostile()
			gs.flags["met_" + str(r.resident_id)] = true
			return r
	return null


func _copy_play(args: Array) -> void:
	load("res://scripts/story_events.gd").muted = true
	var modern: bool = args[0] == "modern"
	gs.settings.autosave = modern
	gs.save_settings()
	gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = 20261228
	var main: Node = await _night("night")
	await until(func() -> bool: return not main._busy)
	await frames(20)
	check(gs.has_save() == modern, "%s: the night %s as it starts" % [args[0], "is saved" if modern else "isn't saved"])
	var before: int = main.autosave.saves
	var extra := {}
	# Through the first door, as every night goes
	var d: Dictionary = main.door_dicts.filter(func(x) -> bool: return str(x.get("_from", "")) == "Foyer" and str(x.room) == "East Hallway")[0]
	await main._travel(d.to, d.yaw, d.room)
	await frames(5)
	check(main._room == "East Hallway", "through the door (%s)" % main._room)
	match str(args[1]):
		"item":
			await until(func() -> bool: return not modern or main.autosave.saves > before)
			before = main.autosave.saves
			var found: Array = main.interactables.filter(func(it) -> bool:
				return str(it.get("item", "")) in ["bandages", "pipe", "lamp_oil"] and str(main._room_at(it.pos.call())) != "")
			var it: Dictionary = found[0]
			var id := str(it.item)
			main.player.global_position = Vector3(it.pos.call().x, main.player.global_position.y, it.pos.call().z + 0.4)
			it.action.call()
			await until(func() -> bool: return main.hud._choice_active)
			for i in 10: await process_frame
			check(main.autosave.saves == before, "nothing is saved while the item is being looked at")
			await tap("interact")
			await until(func() -> bool: return not main._busy)
			await frames(20)
			check(gs.has_item(id), "the %s is picked up" % id)
			extra["item"] = id
		"clear":
			await until(func() -> bool: return not modern or main.autosave.saves > before)
			for r in main.residents:   # only the one this is about
				if is_instance_valid(r) and main._room_at(r.global_position) == main._room:
					r.global_position += Vector3(0, -40, 0)
			var foe := _hostile_in(main, main._room, main.player.global_position + Vector3(0, 0, -3.0))
			await frames(3)
			check(main.hostile_here(), "one of the Kept is after you")
			before = main.autosave.saves
			foe.stagger(main.player.global_position, 3.0)
			await frames(10)
			check(main.autosave.saves == before, "nothing is saved while it's on its feet")
			foe._go_down()
			await frames(20)
			check(foe.is_down(), "it goes down")
			extra["down"] = str(foe.resident_id)
		"beside":
			# The worst place for one: a pickup taken with somebody already swinging
			await until(func() -> bool: return main.autosave.saves > before)
			before = main.autosave.saves
			var foe := _hostile_in(main, main._room, main.player.global_position + Vector3(0, 0, -0.8))
			main.player.health = 1
			gs.log_event("pickup", {"id": "pipe"})
			await frames(3)
			extra["beside"] = str(foe.resident_id)
		"typewriter":
			main.menus.suspend()
			await until(func() -> bool: return gs.has_save() and gs.saved_as.is_empty(), 60)
			_write_note(main, extra)
			check(true, "paused at a typewriter")
			_killed()
			return
		"die":
			await frames(20)
			check(gs.has_save() == modern, "%s before the end" % ("a save is waiting" if modern else "no save"))
			gs.save_game(main.player.global_position, 0.0, main.player.health)   # a typewriter's, in either mode
			main.player.health = 1
			main.player._mercy = 0.0
			main.player._stagger = 0.0
			main.player.take_hit(main.player.global_position + Vector3(0, 0, -1), 5)
			check(main._dead, "the reporter dies")
			_write_note(main, extra)
			_killed()
			return
		_:
			await frames(20)
	check(main.autosave.saves > before if modern else main.autosave.saves == 0, "%s (%d)" % ["it's saved by itself" if modern else "nothing is saved by itself", main.autosave.saves])
	if modern:
		check(main.hud._saved != null and main.hud._saved.text == "Saved", "and says so")
		check(main.autosave.last_usec < 20000, "in %.1f ms" % (main.autosave.last_usec / 1000.0))
	_write_note(main, extra)
	_killed()


func _copy_back(args: Array) -> void:
	load("res://scripts/story_events.gd").muted = true
	check(gs.settings.autosave == (args[0] == "modern"), "the mode is remembered")
	check(gs.has_save(), "there's a night to continue")
	var note := _note()
	var main: Node = await _night("continue")
	check(gs.night_seed == int(note.seed) and int(gs.meta.reporter) == int(note.reporter), "it's the same night, and the same reporter")
	check(main._room == str(note.room), "in the same room (%s)" % main._room)
	var at := Vector3(note.pos[0], note.pos[1], note.pos[2])
	check(main.player.global_position.distance_to(at) < 0.4, "on the same spot (%.2f m off)" % main.player.global_position.distance_to(at))
	check(Array(gs.inventory) == Array(note.inventory), "with the same things (%s)" % [gs.inventory])
	check(main.player.health == int(note.health), "in the same state")
	if note.has("item"):
		check(gs.has_item(str(note.item)), "the %s is still in the case" % note.item)
		check(gs.saved_as.why == "item" and main.autosave.where_saved().contains("picked something up"), "and the quit screen knows it")
	if note.has("down"):
		var foe: Array = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and str(r.resident_id) == str(note.down))
		check(foe.size() == 1 and foe[0].is_down(), "the one put down is still down")
		check(gs.saved_as.why == "clear", "and the room counts as cleared")
	if args.has("beside"):
		var foe: Node3D = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and str(r.resident_id) == str(note.beside))[0]
		# He goes back to where he belongs; put him on the spot, to see that the way back in clears it
		foe.global_position = main.player.global_position + Vector3(0.5, 0, 0)
		foe.start_hostile()
		await main._clear_the_way_back()
		var gap: float = Vector2(foe.global_position.x - main.player.global_position.x, foe.global_position.z - main.player.global_position.z).length()
		check(gap >= main.door_clear() - 0.05, "nobody stands within reach of where you come back (%.1f m)" % gap)
		main._come_back_in()
		check(paused, "nobody moves before the picture is up")
		await until(func() -> bool: return not paused, 600)
		check(not paused and gs.attacks_held(), "and then there's the moment a door gives you")
		var hp: int = main.player.health
		await frames(60)
		check(main.player.health == hp, "a second later the reporter is still standing")
	var n: int = main.autosave.saves
	await until(func() -> bool: return not main._busy)
	await frames(20)
	check(main.autosave.saves == n, "coming back doesn't save by itself")
	var out: Array = main.door_dicts.filter(func(x) -> bool: return str(x.get("_from", "")) == str(main._room) and str(x.room) != "" and not x.has("flag"))
	if out.is_empty():
		return   # every way on from here has a lock of its own
	await main._travel(out[0].to, out[0].yaw, out[0].room)
	await frames(20)
	check((main.autosave.saves > n) == (args[0] == "modern"), "the next room %s" % ("saves again" if args[0] == "modern" else "doesn't save"))


func _copy_gone(args: Array) -> void:
	check(not gs.has_save(), "there's no night to continue")
	check(int(gs.meta.reporter) == 1, "the reporter was sent")
	if args.has("died"):
		check((gs.meta.history as Array).size() == 1 and str(gs.meta.history[0].cause) == "caught in East Hallway", "and is gone: %s" % [gs.meta.history.map(func(h) -> String: return str(h.cause))])

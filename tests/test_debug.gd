extends SceneTree
## Headless test: the unlimited-ammo debug switch.
## Run: godot --headless --path . -s tests/test_debug.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func tap(a: String) -> void:
	Input.action_press(a); await frames(2); Input.action_release(a); await frames(2)

func _initialize() -> void:
	# The scripted events take the stick and hold residents (R01 at the door, R03's count); this
	# test checks other things, and test_story_slice.gd covers them
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	var rec = root.get_node("Recorder")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	gs.debug.infinite_ammo = false
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main = scene.instantiate(); root.add_child(main)
	await frames(30)
	await tap("debug_menu")
	await frames(5)
	check(main._busy and main.hud._choice_active, "the debug key opens the debug menu")
	check(main.hud._options[0] == "Save a screenshot", "Save a screenshot is the first option")
	main.hud._picked.emit(1)
	await frames(5)
	check(gs.debug.infinite_ammo, "switch turns on")
	check(gs.has_item("revolver") and gs.equipped == "revolver", "you're handed the revolver, ready")
	main.hud._picked.emit(main.hud._options.find("Close"))
	await frames(5)
	check(not main._busy, "Close returns to the game")
	await frames(30)  # the game ignores input for a moment after a menu closes
	main.player.global_position = main.FOYER + Vector3(0, 0.05, 2)
	Input.action_press("aim"); await frames(3)
	for k in 10:
		await tap("interact")
		await frames(45)
	Input.action_release("aim")
	var shots: int = gs.events.filter(func(e) -> bool: return e.type == "shot").size()
	check(shots == 10 and gs.ammo == 0, "10 shots fired, no rounds needed (%d shots)" % shots)
	check(gs.weapon_label().contains("unlimited"), "weapon readout says unlimited")
	# The shotgun too (before v0.9.31 the switch only covered the revolver: the shotgun still
	# counted down its two barrels and stopped to load after every second shot)
	main._debug_give_shotgun()
	gs.shells = 0
	gs.set_loaded("shotgun", 0)
	gs.set_loaded("revolver", 0)
	var shot0: int = gs.count_events("shot")
	var reload0: int = gs.count_events("reload")
	for k in 6:
		main.player.attack_cd = 0.0
		main._attack()
	check(gs.count_events("shot") == shot0 + 6 and gs.count_events("reload") == reload0 and gs.count_events("dry_fire") == 0,
		"the shotgun fires six times running with no shells and never stops to load (%d shots, %d loads)" % [gs.count_events("shot") - shot0, gs.count_events("reload") - reload0])
	check(gs.shells == 0 and gs.weapon_label() == "Shotgun: unlimited (debug)", "and uses none (%s)" % gs.weapon_label())
	check(main._attack_prompt() == "[{fire}] Fire", "the prompt never asks to load it")
	gs.equipped = "revolver"
	for k in 8:
		main.player.attack_cd = 0.0
		main._attack()
	check(gs.count_events("shot") == shot0 + 14 and gs.count_events("reload") == reload0, "an empty revolver fires eight times running and never loads either")
	rec.flush()
	var data = JSON.parse_string(FileAccess.get_file_as_string(rec.folder.path_join(rec.run_name + ".json")))
	check(data.debug.infinite_ammo == true, "the run report records the switch")
	# Next night: still on, gun handed over again
	gs.end_night("test"); main.queue_free(); await frames(3)
	gs.pending = "night"
	main = scene.instantiate(); root.add_child(main)
	await frames(30)
	check(gs.has_item("revolver") and gs.equipped == "revolver", "next reporter starts with the revolver while the switch is on")
	# Aim assist: off by default; when on, raising a weapon turns you to a hostile resident
	var r = main.get_node("Resident_hall")
	r.set_physics_process(false)
	r.start_hostile()
	# He's about 25° off to one side. (Toward the middle of the hallway: where he stands changes
	# with the night, and 2 m to the east of him is sometimes inside the wall.)
	var toward: float = 1.4 if r.global_position.x < r.bounds.get_center().x else -1.4
	main.player.global_position = r.global_position + Vector3(toward, 0, 3.0)
	main.player.face(0.0)
	main._update_camera(true)
	await frames(30)
	var yaw0: float = main.player.rotation.y
	check(gs.settings.aim_assist == true, "aim assist is on by default")
	gs.settings.aim_assist = false
	Input.action_press("aim"); await frames(20); Input.action_release("aim"); await frames(5)
	check(absf(main.player.rotation.y - yaw0) < 0.01, "off: raising the gun doesn't turn you")
	gs.settings.aim_assist = true
	Input.action_press("aim"); await frames(20)
	var to: Vector3 = r.global_position - main.player.global_position
	var off: float = rad_to_deg((-main.player.global_transform.basis.z).angle_to(Vector3(to.x, 0, to.z)))
	Input.action_release("aim"); await frames(5)
	check(off < 3.0, "on: raising the gun turns you to face him (%.1f° off)" % off)
	gs.debug.infinite_ammo = false

	# The pause menu has a Debug entry in playtest builds, so it opens with a controller
	await frames(30)
	check(gs.debug_tools(), "debug tools are on when run from the project folder")
	main.menus.pause()
	await frames(5)
	check(main.hud._choice_active and paused, "the pause menu opens")
	main.hud._picked.emit(main.hud._options.find("Debug"))
	await frames(5)
	check(main.hud._choice_active, "Debug opens the debug menu from the pause menu")
	main.hud._picked.emit(1)
	await frames(5)
	check(gs.debug.infinite_ammo and gs.equipped == "revolver", "and the switch works from there")
	main.hud._picked.emit(main.hud._options.find("Close"))
	await frames(5)
	check(main.hud._choice_active and paused, "Close goes back to the pause menu, still paused")
	main.hud._picked.emit(0)
	await frames(5)
	check(not paused and not main._busy, "Resume goes back to the game")
	# Debug > Sound check: plays a test tone, says what became of it, and goes back
	main.menus.pause()
	await frames(5)
	main.hud._picked.emit(main.hud._options.find("Debug"))
	await frames(5)
	check(main.hud._options[7] == "Sound check", "the debug menu has a sound check")
	main.hud._picked.emit(7)
	await frames(5)
	check(main.hud._choice_active and main.hud._options[0] == "Play test sound", "the sound check opens")
	main.hud._picked.emit(0)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	await frames(5)
	check(main.hud._choice_active and main.hud._options[0] == "Play test sound", "after the test sound the check is back on screen")
	check("test sound" in main.hud._menu_sub.text and "Buses:" in main.hud._menu_sub.text, "the result and the sound path are shown (%s)" % main.hud._menu_sub.text.left(160))
	main.hud._picked.emit(3)   # Back
	await frames(5)
	main.hud._picked.emit(main.hud._options.find("Close"))   # Close
	await frames(5)
	main.hud._picked.emit(0)   # Resume
	await frames(5)
	check(not paused and not main._busy, "the sound check closes back to the game")
	# Debug > Tonight's answers: every puzzle's solution for this night, and they're right
	var pz = main.puzzles
	main.menus.pause()
	await frames(5)
	main.hud._picked.emit(main.hud._options.find("Debug"))
	await frames(5)
	check(main.hud._options[8] == "Tonight's answers", "the debug menu has tonight's answers")
	main.hud._picked.emit(8)
	await frames(5)
	var page: String = main.hud._menu_sub.text
	check(main.hud._choice_active and main.hud._menu_title.text == "Tonight's answers", "tonight's answers opens")
	check(("Hymn board: %d, %d, %d" % pz.hymns.answer) in page, "it gives the hymn numbers (%s)" % str(pz.hymns.answer))
	check(("%s, then %s, then %s" % pz.donor.rank.slice(0, 3)) in page, "it gives the three biggest givers, biggest first")
	var t: Array = pz.coolant_turns()
	check(t.size() == 3 and pz.cold.start + pz.cold.w[0] * t[0] + pz.cold.w[1] * t[1] + pz.cold.w[2] * t[2] == pz.cold.target
		and t.all(func(v) -> bool: return v >= 0 and v <= 3), "its valve turns bring the drawer to the tag (%s)" % str(t))
	check(("hold %d°C. Turn A %d, B %d, C %d" % [pz.cold.target, t[0], t[1], t[2]]) in page, "it gives the temperature and the turns")
	check(str(pz.ossuary.niches[int(pz.ossuary.answer)].name) in page, "it names the founder whose skull to turn")
	check(gs.fact("cabinet_code") in page and "Sanctum door" in page, "it gives the cabinet code and the seals")
	main.hud._picked.emit(0)   # Back
	await frames(5)
	check(main.hud._choice_active and main.hud._options[8] == "Tonight's answers", "Back returns to the debug menu")
	main.hud._picked.emit(main.hud._options.find("Close"))   # Close
	await frames(5)
	main.hud._picked.emit(0)   # Resume
	await frames(5)
	check(not paused and not main._busy, "and the game carries on")
	# Debug > Go to a room (v0.9.41): every room with a door, and you land just inside it
	var spots: Dictionary = main.debug_room_spots()
	var rooms_with_doors := {}
	for e in main.doors:
		var a: Vector3 = (e.pos as Vector3) + (e.inward as Vector3) * 1.0
		if main._room_at(a + Vector3(0, 0.05, 0)) != "":
			rooms_with_doors[main._room_at(a + Vector3(0, 0.05, 0))] = true
	check(spots.size() == rooms_with_doors.size() and spots.size() > 30 and spots.has("Choir Nave") and spots.has("Monitor Room"),
		"every room tonight can be gone to (%d rooms)" % spots.size())
	main.menus.pause()
	await frames(5)
	main.hud._picked.emit(main.hud._options.find("Debug"))
	await frames(5)
	var go: int = main.hud._options.find("Go to a room")
	check(go >= 0, "the debug menu has Go to a room")
	main.hud._picked.emit(go)
	await frames(5)
	var crypt: int = -1
	for k in main.hud._options.size():
		if str(main.hud._options[k]).begins_with("The crypt"): crypt = k
	check(main.hud._menu_title.text == "Go to a room" and crypt >= 0, "it lists the parts of the compound")
	main.hud._picked.emit(crypt)
	await frames(5)
	var nave: int = main.hud._options.find("Choir Nave")
	check(nave >= 0, "the crypt lists the Choir Nave")
	main.hud._picked.emit(nave)
	for k in 240:
		await frames(1)
		if not main._busy: break
	await frames(10)
	check(main._room_at(main.player.global_position) == "Choir Nave" and not main._busy and not paused, "and it takes you there (%s)" % main._room_at(main.player.global_position))
	gs.debug.infinite_ammo = false
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)

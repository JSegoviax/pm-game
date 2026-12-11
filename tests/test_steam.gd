extends SceneTree
## Headless test: Steam features. The game runs without Steam, achievements unlock from the
## compound's memory and from the night's events, old saves move into the named save folder, and
## the Steam overlay pauses the night.
## Run: godot --headless --path . -s tests/test_steam.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame


func _initialize() -> void:
	var gs = root.get_node("GameState")
	var steam = root.get_node("SteamService")
	var ach = root.get_node("Achievements")
	var saved_settings: Dictionary = gs.settings.duplicate()
	await frames(2)   # let the autoloads finish starting up

	# ---- Steam absent: nothing breaks
	check(not steam.available(), "no Steam in a plain Godot build: %s" % steam.status())
	check(steam.APP_ID >= 0, "the App ID has one home in steam_service.gd (now %d)" % steam.APP_ID)
	check(steam.set_achievement("ACH_FIRST_DISPATCH") == false, "unlocking without Steam is a quiet no-op")
	check(not steam.has_achievement("ACH_FIRST_DISPATCH"), "and reads as not unlocked")

	# ---- The save folder has its own name
	var ud := OS.get_user_data_dir()
	check(ud.get_file() == "PM-Postmortem", "saves live in a folder named for the game: %s" % ud)
	var SF = load("res://scripts/save_folder.gd")
	var tmp := OS.get_cache_dir().path_join("pm_test_saves_%d" % Time.get_ticks_usec())
	var old := tmp.path_join("old")
	var new := tmp.path_join("new")
	DirAccess.make_dir_recursive_absolute(old)
	for f in ["meta.json", "meta_hardcore.json", "save.json", "settings.json", "notes.txt"]:
		var w := FileAccess.open(old.path_join(f), FileAccess.WRITE)
		w.store_string("{\"from\": \"%s\"}" % f)
		w.close()
	DirAccess.make_dir_recursive_absolute(old.path_join("runs"))
	var n: int = SF.migrate([tmp.path_join("missing"), old], new)
	check(n == 4, "old saves copied into the new folder (%d files)" % n)
	check(FileAccess.file_exists(new.path_join("meta_hardcore.json")) and FileAccess.file_exists(new.path_join("save.json")),
		"the endgame compounds and a paused night come along")
	check(not FileAccess.file_exists(new.path_join("notes.txt")), "other files stay behind")
	check(FileAccess.file_exists(old.path_join("meta.json")), "the old folder is left as it was")
	check(FileAccess.get_file_as_string(new.path_join("meta.json")).contains("meta.json"), "copied files are the same")
	var w2 := FileAccess.open(new.path_join("meta.json"), FileAccess.WRITE)
	w2.store_string("{\"mine\": true}")
	w2.close()
	check(SF.migrate([old], new) == 0, "a folder with saves of its own is never overwritten")
	check(FileAccess.get_file_as_string(new.path_join("meta.json")).contains("mine"), "its own saves are kept")
	check(SF.old_folders().any(func(p) -> bool: return p.ends_with("app_userdata/P.M")), "looks where Godot kept P.M.'s saves before")
	for d in [new, old]:
		for f in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(f))
	DirAccess.remove_absolute(old.path_join("runs"))
	for d in [new, old, tmp]:
		DirAccess.remove_absolute(d)

	# ---- Achievements: the list is complete and well formed
	var ids := {}
	var ok_list := true
	for a in ach.LIST:
		if ids.has(a.id) or not a.id.begins_with("ACH_") or a.name == "" or a.desc == "" or (a.has("meta") == a.has("event")):
			ok_list = false
		ids[a.id] = true
	check(ok_list and ach.LIST.size() >= 15, "%d achievements, unique API names, each earned one way" % ach.LIST.size())

	# ---- Achievements from the compound's memory
	gs.reset_all()
	ach.unlocked.clear()
	var got: Array = []
	ach.achieved.connect(func(id: String) -> void: got.append(id))
	ach.check_meta()
	check(ach.unlocked.is_empty(), "a fresh compound has earned nothing")
	gs.meta.sent.append("lead_trial")
	gs.save_meta()
	check(ach.unlocked.has("ACH_FIRST_DISPATCH"), "first evidence sent home")
	gs.remember("gate_open")
	check(ach.unlocked.has("ACH_CHAIN_LIFTED"), "lifting the chain off the gate")
	for f in ach.PUZZLE_FLAGS:
		gs.remember(f)
	check(ach.unlocked.has("ACH_SANCTUM") and ach.unlocked.has("ACH_ALL_PUZZLES") and ach.unlocked.has("ACH_HYMN_BOARD"), "the puzzles")
	var E = load("res://scripts/endings.gd")
	E.record("expose")
	check(ach.unlocked.has("ACH_ENDING_EXPOSE") and not ach.unlocked.has("ACH_ENDING_HIS_STORY"), "the true ending, and only that one")
	E.record("his_story")
	check(ach.unlocked.has("ACH_ENDING_HIS_STORY"), "his ending")
	gs.meta.reporter = 9
	gs.save_meta()
	check(not ach.unlocked.has("ACH_TEN_REPORTERS"), "not yet at nine reporters")
	gs.new_night()
	check(ach.unlocked.has("ACH_TEN_REPORTERS"), "the tenth reporter")
	var EGGS = load("res://scripts/easter_eggs.gd")
	gs.remember("egg_" + EGGS.COUNTED[0])
	check(ach.unlocked.has("ACH_FIRST_EGG") and not ach.unlocked.has("ACH_ALL_EGGS"), "the first secret")
	for id in EGGS.COUNTED:
		gs.meta.world["egg_" + id] = true
	gs.save_meta()
	check(ach.unlocked.has("ACH_ALL_EGGS"), "every counted secret")
	var files := []
	for i in ach.ARCHIVE_FILES:
		files.append("file_%d" % i)
	gs.meta["files"] = files
	gs.save_meta()
	check(ach.unlocked.has("ACH_ARCHIVE"), "30 documents in the office archive")

	# Endgame modes record their wins in the story's memory, from their own compound
	gs.begin_mode("unbroken")
	gs.story_record("unbroken_won", true)
	check(ach.unlocked.has("ACH_UNBROKEN"), "Unbroken, written from the mode's own compound")
	gs.back_to_story()
	gs.story_record("long_night_won", true)
	check(ach.unlocked.has("ACH_LONG_NIGHT"), "the Long Night's dawn")
	check(not ach.unlocked.has("ACH_HARDCORE") and not ach.unlocked.has("ACH_RANDOMIZER"), "modes not finished stay locked")

	# Unlocking again is harmless, and already-earned achievements come back after a restart
	var before: int = got.size()
	ach.unlock("ACH_FIRST_DISPATCH")
	ach.unlock("NOT_A_REAL_ONE")
	check(got.size() == before, "an achievement unlocks once; unknown names are ignored")
	ach.unlocked.clear()
	ach.check_meta()
	check(ach.unlocked.has("ACH_FIRST_DISPATCH") and ach.unlocked.has("ACH_ENDING_EXPOSE") and ach.unlocked.has("ACH_LONG_NIGHT"),
		"earned achievements are granted again from the saved memory (for Steam connecting later)")

	# ---- Achievements from the night's events
	gs.log_event("finished", {"who": "r1", "how": "axe"})
	check(not ach.unlocked.has("ACH_BURNED"), "an axe isn't a burning")
	gs.log_event("finished", {"who": "r1", "how": "burned"})
	check(ach.unlocked.has("ACH_BURNED"), "burning a body")
	gs.log_event("keeper_down", {"room": "Chapel"})
	gs.log_event("room_cleared", {"room": "Chapel"})
	check(ach.unlocked.has("ACH_KEEPER_DOWN") and ach.unlocked.has("ACH_ROOM_CLEARED"), "the Keeper down, a room put to rest")

	# ---- The Steam overlay pauses the night
	gs.reset_all()
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(30)
	main._tut_step = -1
	main._busy = false
	paused = false
	await frames(5)
	var t0: float = gs.night_time
	steam.overlay_toggled.emit(true)
	await frames(10)
	check(paused and main._busy, "opening the Steam overlay brings up the pause menu")
	var t1: float = gs.night_time
	await frames(20)
	check(is_equal_approx(gs.night_time, t1) and t1 >= t0, "the night's clock stops behind the overlay")
	steam.overlay_toggled.emit(false)
	await frames(10)
	check(paused, "the pause menu is still there when the overlay closes")
	# Close the menu, then try with something else on screen
	Input.action_press("cancel")
	await frames(2)
	Input.action_release("cancel")
	await frames(10)
	check(not paused, "Resume picks the night back up")
	main._busy = true   # a dialog has the screen
	steam.overlay_toggled.emit(true)
	await frames(3)
	check(paused, "with a dialog up, the night is held still under the overlay")
	steam.overlay_toggled.emit(false)
	await frames(3)
	check(not paused, "and goes on when the overlay closes")
	main._busy = false

	gs.reset_all()
	gs.settings = saved_settings
	gs.save_settings()
	print("RESULT: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)

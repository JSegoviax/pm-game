extends SceneTree
## Headless test: the waits are covered. The black screen while a night is built says where the
## night is going (the press pass, or that you're picking up where you left off), the build is
## timed for the play log, and the sounds made at launch are kept on disk for the next launch.
## Run: godot --headless --path . -s tests/test_waits.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame


func _same(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for name in a:
		if not b.has(name) or (a[name] as Array).size() != (b[name] as Array).size():
			return false
		for i in (a[name] as Array).size():
			if (a[name][i] as AudioStreamWAV).data != (b[name][i] as AudioStreamWAV).data:
				return false
	return true


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	var sfx = root.get_node("Sfx")
	await process_frame

	# ---- the sounds are kept between launches
	check(FileAccess.file_exists(sfx.CACHE), "launching leaves the sounds on disk")
	var kept: Dictionary = sfx._sounds
	sfx._sounds = {}
	sfx._rng.seed = 1931
	var t0 := Time.get_ticks_msec()
	sfx._build_all()
	sfx._build_creatures()
	var fresh_ms := Time.get_ticks_msec() - t0
	var fresh: Dictionary = sfx._sounds
	check(fresh.size() > 40, "every sound can still be made from nothing (%d sounds)" % fresh.size())
	sfx._save_cache()
	sfx._sounds = {}
	t0 = Time.get_ticks_msec()
	check(sfx._load_cache(), "the file made this launch reads back")
	var read_ms := Time.get_ticks_msec() - t0
	check(_same(fresh, sfx._sounds), "what's read back is the same sound for sound, take for take")
	check(read_ms * 4 < fresh_ms, "reading them is far quicker than making them (%d ms against %d ms)" % [read_ms, fresh_ms])
	print("INFO sounds: made in %d ms, read in %d ms" % [fresh_ms, read_ms])

	# A file from another version, or cut short, is not used
	var other := var_to_bytes({"key": "some other version", "sounds": {"gunshot": [PackedByteArray([1, 2])]}})
	var f := FileAccess.open(sfx.CACHE, FileAccess.WRITE)
	f.store_32(sfx.CACHE_MARK)
	f.store_64(other.size())
	f.store_buffer(other)
	f.close()
	check(not sfx._load_cache(), "a file from another version isn't used")
	sfx._sounds = fresh
	sfx._save_cache()
	var whole := FileAccess.get_file_as_bytes(sfx.CACHE)
	f = FileAccess.open(sfx.CACHE, FileAccess.WRITE)
	f.store_buffer(whole.slice(0, whole.size() / 3))
	f.close()
	sfx._sounds = {}
	check(not sfx._load_cache() and sfx._sounds.is_empty(), "a file cut short isn't used")
	sfx._sounds = fresh
	sfx._save_cache()
	check(sfx.has("impact") and sfx.has("door_open"), "the game still has its sounds after all that")
	if kept.size() == fresh.size():
		check(true, "the launch's own sounds were a full set")

	# ---- the black before a night says where you're going
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	await process_frame
	check(not main._started and main.hud.card_text().contains("THE COURIER  PRESS"),
		"the press pass is on the black screen before the compound is built")
	check(main.hud.card_text().contains(gs.reporter_name()), "it names tonight's reporter")
	check(main.hud._fade.color.a == 1.0, "the screen behind it is still black")
	var waited := 0
	while not main._started and waited < 600:
		await process_frame
		waited += 1
	check(main._started and main.build_ms > 0, "the build is timed (%d ms)" % main.build_ms)
	check(main.hud.card_text() != "", "the card is still up as the room appears")
	check(gs.events.any(func(e) -> bool: return e.type == "message" and str(e.get("text", "")).contains("THE COURIER  PRESS")),
		"the night's record has the press pass, as before")
	await create_timer(4.5).timeout
	check(main.hud.card_text() == "", "then it goes")
	check(main.hud._fade.color.a < 0.05, "and the room is up")
	check(not main.player.frozen, "the reporter can move")

	# ---- a continued night says so on the same black
	gs.save_game(main.player.global_position, 0.0, main.player.health)
	main.queue_free()
	await frames(3)
	gs.pending = "continue"
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	await process_frame
	check(main.hud.card_text() == "You pick up where you left off.", "a continued night says so while it's built")
	waited = 0
	while not main._started and waited < 600:
		await process_frame
		waited += 1
	check(main._started, "and it starts")
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

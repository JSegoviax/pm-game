extends SceneTree
## Headless test: doors are long the first time and short after that. The first time through a
## doorway each night is the full beat; the same doorway after that (either way) is quick; a lift
## ride is always long, and so is any door while the Keeper is after you.
## Run: godot --headless --path . -s tests/test_door_beat.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	await frames(30)

	var first: Dictionary = main.door_beat("Foyer", "East Hallway", false)
	check(first.long and is_equal_approx(first.fade * 2.0 + first.hold, 1.8), "the first time through a doorway is the full 1.8 s")
	var again: Dictionary = main.door_beat("Foyer", "East Hallway", false)
	check(not again.long and again.fade * 2.0 + again.hold <= 0.8, "the second time is under a second (%.2f s)" % (again.fade * 2.0 + again.hold))
	var back: Dictionary = main.door_beat("East Hallway", "Foyer", false)
	check(not back.long, "coming back the other way is the same doorway")
	check(main.door_beat("Foyer", "Records Room", false).long, "a different doorway is long the first time")
	check(main.door_beat("Basement Stairs", "Lab Corridor", true).long and main.door_beat("Basement Stairs", "Lab Corridor", true).hold == 1.6,
		"a lift ride is long every time")
	if main.keeper != null:
		var was = main.keeper.where
		main.keeper.where = main.keeper.Where.COMING
		check(main.door_beat("Foyer", "East Hallway", false).long, "with the Keeper coming, even a door you know is the long beat")
		main.keeper.where = was
	else:
		check(true, "(no Keeper tonight)")
	gs.flags.clear()
	check(main.door_beat("Foyer", "East Hallway", false).long, "a new night forgets: every door is long once again")

	# Timed for real: through a door and back
	gs.flags.clear()
	var from: Vector3 = main.player.global_position
	var t0: float = gs.night_time
	await main._travel(main.HALL + Vector3(0, 0.05, 6.5), 0.0, "East Hallway")
	var long_s: float = gs.night_time - t0
	check(main._room == "East Hallway" and long_s > 1.6 and long_s < 2.1, "the first trip takes about 1.8 s (%.2f)" % long_s)
	t0 = gs.night_time
	await main._travel(from, 0.0, "Foyer")
	var short_s: float = gs.night_time - t0
	check(main._room == "Foyer" and short_s < 0.95, "the trip back takes under a second (%.2f)" % short_s)
	check(not main._busy and not main.player.frozen, "and hands the reporter back")

	gs.reset_all()
	print("\nDONE: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)

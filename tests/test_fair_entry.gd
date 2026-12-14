extends SceneTree
## Headless test: fair doors and fair lines (Jaime, v0.9.33 on the Deck). Coming through a door
## gives a grace moment and clears the Kept who want you away from the door; while a line holds
## the reporter still, and for a moment after, nobody starts a blow and no blow lands.
## Run: godot --headless --path . -s tests/test_fair_entry.gd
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
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(5)
	var p = main.player
	var r = main.get_node("Resident_hall")
	var room: String = r.home_room
	var box: AABB = main._bounds[room]
	var spots: Array = main._floor_points(room).filter(func(x) -> bool: return main._free_spot(x))
	check(spots.size() > 4, "the %s has free floor to test on" % room)
	var at: Vector3 = spots[0]
	p.global_position = at
	main._update_camera(true)

	# --- the doorway clears
	r.global_position = at + Vector3(0.8, 0, 0) if box.has_point(at + Vector3(0.8, 0.5, 0)) else at + Vector3(-0.8, 0, 0)
	r.start_hostile()
	r.state = r.State.WINDUP
	main.clear_doorway(room, at)
	var d := Vector2(r.global_position.x - at.x, r.global_position.z - at.z).length()
	check(d >= main.door_clear() - 0.01, "a hostile at the door steps back out of reach (%.1f m, needs %.1f)" % [d, main.door_clear()])
	check(r.state == r.State.STALKING, "and the blow it was starting is dropped")
	check(box.has_point(r.global_position + Vector3(0, 0.5, 0)), "it stays in its own room")
	check(main.entry_grace() > 1.0 and main.ENTRY_GRACE_HARDCORE < main.ENTRY_GRACE, "the grace is shorter in Hardcore")

	# --- a grace moment: no new blow, and no blow lands
	var hp0: int = p.health
	gs.attack_hold = 0.0
	gs.hold_attacks(1.5)
	r.global_position = at + (r.global_position - at).normalized() * 1.2
	r.state = r.State.STALKING
	var swung := false
	for i in 50:   # under a second
		await physics_frame
		if r.state in [r.State.WINDUP, r.State.LUNGE]:
			swung = true
	check(not swung, "during the grace it stands off and doesn't swing")
	r.hit_player.emit()
	await frames(2)
	check(p.health == hp0, "a blow that lands in the grace does nothing")
	for i in 120:
		await physics_frame
		if r.state in [r.State.WINDUP, r.State.LUNGE]:
			swung = true
			break
	check(swung, "once the grace is over it comes for you again")

	# --- a line that holds the reporter still
	gs.attack_hold = 0.0
	p.frozen = true
	await frames(3)
	p.frozen = false
	check(gs.attacks_held(), "a hold on the reporter leaves a grace moment after it")
	await frames(int(main.text_grace() * 60.0) + 10)
	check(not gs.attacks_held(), "and the grace runs out")

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

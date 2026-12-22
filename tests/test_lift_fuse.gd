extends SceneTree
## Headless test: the lift down to the lab is dead until its fuse is back in. The fuse hangs in a
## box on the Basement Stairs, past the locked Records Room, so the way to the lab goes through
## the whole house. It can always be reached before the lab, the stairs go dark without it, the
## compound remembers it, and nobody can end up stuck below.
## Run: godot --headless --path . -s tests/test_lift_fuse.gd
var fails := 0
var gs
var main

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await physics_frame

func night(seed := 0) -> void:
	if main != null and is_instance_valid(main):
		main.queue_free()
		await frames(3)
	gs.pending = "night"
	gs.tutorial_seen = true
	if seed != 0: gs.force_seed = seed
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(3)

func find(room: String, text: String):
	for it in main.interactables:
		if main._bounds[room].has_point(it.pos.call()) and str(it.prompt.call()).begins_with(text):
			return it
	return null

func fuse():
	for it in main.interactables:
		if it.get("item", "") == "lift_fuse": return it
	return null


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	gs = root.get_node("GameState")
	gs.reset_all()
	await night(101)

	# Where it is
	var f = fuse()
	check(f != null, "the fuse is in the compound")
	check(f != null and main._room_at(f.pos.call()) == "Basement Stairs", "on the Basement Stairs")
	check(main._fuse_lamp.light_energy > 0.1, "the lamp by it is on")
	var step: Vector3 = main.STAIRS + Vector3(-1.3, 0, -2.75)
	var drop := PhysicsRayQueryParameters3D.create(step + Vector3(0, 2.5, 0), step + Vector3(0, -4.0, 0))
	var ground: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(drop)
	var stand: Vector3 = ground.position
	check(stand.distance_to(f.pos.call()) < 2.3 and Vector2(stand.x - f.pos.call().x, stand.z - f.pos.call().z).length() < 1.5, "within reach of the stairs")
	check(main.keys_lying().get("lift_fuse", "") == "Basement Stairs", "the map knows it as a key lying there")

	# The lift without it
	var lift = find("Infirmary", "Examine lift")
	check(lift != null, "the lift can only be looked at")
	lift.action.call()
	await frames(5)
	check(main._room != "Lab Corridor" and not gs.world("lift_powered"), "and goes nowhere")

	# Every night: the Records Room's key can be reached with nothing else open
	var bad := []
	for m in main.markers:
		if m.id == root.get_node("Recorder").placed.get("key_east", "") and not m.needs.is_empty():
			bad.append(m.id)
	check(bad.is_empty(), "the Records Room's key is in front of every lock")

	# With it
	gs.add_item("lift_fuse")
	check(find("Infirmary", "Use Lift Fuse") != null, "with the fuse, the lift takes it")
	find("Infirmary", "Use Lift Fuse").action.call()
	await frames(5)
	check(gs.world("lift_powered") and not gs.has_item("lift_fuse"), "the fuse goes in and stays in")
	check(find("Infirmary", "Ride the lift down") != null, "and the lift runs")

	# The next reporter
	await night(102)
	check(fuse() == null, "the next reporter finds the box empty")
	check(main._fuse_lamp.light_energy < 0.01, "and the lower stairs dark")
	check(find("Infirmary", "Ride the lift down") != null, "but the lift still runs")

	# From below, by the grounds
	gs.reset_all()
	await night(103)
	var up = find("Lab Corridor", "Throw the breaker")
	check(up != null, "at the bottom there's a breaker, so nobody who came in by the grounds is stuck below")
	up.action.call()
	await frames(5)
	check(find("Lab Corridor", "Ride the lift up") != null and find("Infirmary", "Ride the lift down") != null, "and it runs the lift both ways")

	# A compound from before the fuse
	gs.reset_all()
	load("res://scripts/map_screen.gd").mark("Lab Corridor")
	await night(104)
	check(gs.world("lift_powered"), "a compound that's already been below keeps its lift")

	gs.reset_all()
	print("\nDONE: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)

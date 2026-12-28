extends SceneTree
## Headless test: the blind Kept in the Ossuary hunt by sound.
## Run: godot --headless --path . -s tests/test_listener.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func secs(t: float) -> void:
	await create_timer(t).timeout
	await process_frame

func _initialize() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.pending = "night"
	load("res://scripts/story_events.gd").muted = true   # no skull falling off a shelf (C01) while it listens
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(20)
	main._tut_step = -1
	paused = false

	var L = null
	for r in main.residents:
		if r.resident_id == "listener_a":
			L = r
	check(L != null, "a listener is in the Ossuary tonight")
	if L == null:
		quit(1)
		return
	for r in main.residents:   # keep the test to one listener
		if r != L and r.kind == "listener":
			r.start_dead("burned")
	check(not L.can_talk() and L.kind == "listener", "it doesn't talk")
	for t in ["{His} head snaps toward the sound.", "{He} goes down.", "{his} {him} {he}"]:
		check(not L.words(t).contains("{"), "messages about it read as words: " + L.words(t))
	var O: Vector3 = main.OSSUARY
	var p = main.player
	var home: Vector3 = L.global_position
	# Stand in the doorway, opposite side from it, and keep still
	p.global_position = O + Vector3(-signf(home.x - O.x) * 0.3, 0.05, 4.2)
	p.face(0.0)
	await secs(1.0)
	check(L.state == L.State.IDLE, "standing still, it doesn't hear you (%s)" % L.state_name())

	# Walk the aisle past it, slowly
	Input.action_press("move_forward")
	await secs(1.6)
	Input.action_release("move_forward")
	await secs(0.3)
	check(L.state == L.State.IDLE, "walking past slowly, it doesn't hear you (%s, %.1f m away)" % [L.state_name(), L.global_position.distance_to(p.global_position)])

	# Run, and it comes to where it heard you
	p.global_position = O + Vector3(0, 0.05, 4.2)
	p.face(0.0)
	await frames(3)
	Input.action_press("run")
	Input.action_press("move_forward")
	await secs(0.5)
	Input.action_release("move_forward")
	Input.action_release("run")
	await frames(3)
	var heard: Vector3 = L._heard
	check(L.state == L.State.STALKING, "running, it hears you (%s)" % L.state_name())
	check(heard.distance_to(p.global_position) < 2.5, "it goes to where the sound came from")

	# Step away to a far corner and keep still: it loses you, searches and goes back
	p.global_position = O + Vector3(signf(home.x - O.x) * -3.2, 0.05, -4.2) if home.z > O.z else O + Vector3(signf(home.x - O.x) * -3.2, 0.05, 4.3)
	var reached := false
	var back := false
	for i in 40:
		await secs(0.5)
		if L.global_position.distance_to(heard) < 0.8:
			reached = true
		if reached and L.state == L.State.IDLE:
			back = true
			break
	check(reached, "it walks to the spot it heard you")
	check(back and L.global_position.distance_to(home) < 0.9, "nothing more to hear: it goes back and listens (%.1f m from home)" % L.global_position.distance_to(home))
	check(p.health == gs.MAX_HEALTH, "it never found you")

	# A gunshot in the room brings it straight over
	L.hear(p.global_position)
	check(L.state == L.State.STALKING and L._heard.distance_to(p.global_position) < 0.1, "a gunshot brings it to you")
	# Standing next to it, it can feel you there
	L.state = L.State.IDLE
	p.global_position = L.global_position + Vector3(0.6, 0, 0)
	var lunged := false
	for i in 120:
		await process_frame
		if L.state in [L.State.WINDUP, L.State.LUNGE]:
			lunged = true
			break
	check(lunged, "right next to it, it finds you anyway")
	check(gs.meta.get("hint_listener", false), "the first meeting teaches you to walk")
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(fails)

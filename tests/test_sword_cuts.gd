extends SceneTree
## Headless test: Dracula's Sword takes the Kept apart sometimes (Jaime, 26 Dec: "the Dracula sword
## should cause the enemies to be dismembered sometimes, including blown up heads"). An arm, a leg or
## the head comes off as a piece of its own that lands on the floor of the room, or the head bursts;
## the body has a stump and is finished for good; a paused night keeps it that way; the same night
## cuts the same way; and the last fight and the Keeper are left whole.
## Run: godot --headless --path . -s tests/test_sword_cuts.gd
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
	gs.meta.reporter = 2
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(5)
	gs.hold_attacks(10000.0)
	for x in main.residents:
		x.target = null
	var at: Vector3 = main.WELCOME + Vector3(0, 0.05, 0.6)
	main.player.global_position = at + Vector3(0, 0, 1.4)
	var room: AABB = main._bounds["Welcome Hall"]
	var make := func(id: String, kind: String) -> Node3D:
		main._spawn_resident({"id": id, "kind": kind, "room": "Welcome Hall", "threshold": 0, "turn": ""}, at, PI)
		var r = main.residents[-1]
		r.target = null
		return r

	for how: Array in [["arm", "member"], ["leg", "benefactor"], ["head", "nurse"], ["burst", "worshipper"], ["arm", "tireless"], ["head", "listener"]]:
		var r = make.call("cut_%s_%s" % [how[0], how[1]], how[1])
		await frames(3)
		var tris: int = (r._body.get_node("Mesh") as MeshInstance3D).mesh.get_faces().size() / 3
		var pieces: int = main.find_children("Severed*", "MeshInstance3D", false, false).size()
		gs.debug.sword_cut = how[0]
		main._sword_cut(r)
		await create_timer(r.FALL_TIME + 0.9).timeout
		var all: Array = main.find_children("*", "MeshInstance3D", false, false).filter(func(n) -> bool: return n.get_script() == load("res://scripts/severed.gd"))
		check(r.is_dead() and r.finished_by == "sword", "%s: finished for good with one cut (%s)" % [how[1], how[0]])
		if how[0] in ["head", "burst"]:
			check(not r._body.has_head() and r._body.has_node("Stump"), "%s: the head is gone and a stump is left" % how[1])
		else:
			var now: int = (r._body.get_node("Mesh") as MeshInstance3D).mesh.get_faces().size() / 3
			check(now < tris - 20 and r._body.severed.size() == 1, "%s: the body is short an %s (%d of %d triangles left)" % [how[1], how[0], now, tris])
		if how[0] != "burst":
			var piece: MeshInstance3D = all[-1]
			var mid: Vector3 = piece.global_transform * piece.get_aabb().get_center()
			check(piece.settled and room.has_point(mid) and mid.y < at.y + 0.3, "%s: the piece lies on the floor of the room (%.2f up)" % [how[1], mid.y])
			check(piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "and never makes the room's shadows redraw")
		check(str(gs.flags.get("cut_" + r.resident_id, "")) != "", "%s: the night remembers what's gone" % how[1])
		r.global_position += Vector3(0, -30, 0)

	# A robe to the floor hides a leg: the arm goes instead
	var robed = make.call("robed", "choir")
	await frames(3)
	gs.debug.sword_cut = "leg"
	main._sword_cut(robed)
	await create_timer(robed.FALL_TIME + 0.4).timeout
	check(robed._body.severed.size() == 1 and str(robed._body.severed[0]).begins_with("arm"), "under a robe to the floor it's the arm (%s)" % [robed._body.severed])

	# A night picked up again: the body is still short what it lost
	gs.flags["dead_again"] = "sword"
	gs.flags["cut_again"] = "arm_r"
	var again = make.call("again", "member")
	check(again.is_dead() and again._body.severed == ["arm_r"], "a paused night keeps the body as it was cut")

	# The last fight and the Keeper are left whole
	gs.debug.sword_cut = "head"
	var f = make.call("cut_founder", "founder")
	check(main._dismember(f) == "" and f._body.has_head(), "Father Ashgrove isn't taken apart")
	check(main._dismember(main.keeper) == "", "nor the Keeper")
	gs.debug.sword_cut = ""

	# Sometimes: over many cuts each comes up, and some bodies are left whole; the same night, the same cuts
	var tally := func() -> Array:
		gs._streams.erase("sword_cuts")
		var got := []
		for i in 60:
			var m = make.call("tally_%d" % i, "benefactor")
			got.append(main._dismember(m))
			main.residents.erase(m)
			m.queue_free()
		return got
	var one: Array = tally.call()
	var count := {}
	for c in one:
		count[c] = int(count.get(c, 0)) + 1
	check(count.size() == 5 and int(count[""]) >= 15 and int(count[""]) <= 45, "sometimes an arm, a leg, the head, a burst, or none %s" % [count])
	check(tally.call() == one, "the same night cuts the same way")

	main.queue_free()
	await process_frame
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

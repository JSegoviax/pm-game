extends SceneTree
## Headless test: the Easter eggs (scripts/easter_eggs.gd).
## Every egg can be reached from open floor and read with the action button alone; the
## figurines count across nights and the twelfth gives up the letter opener, which never breaks;
## the two rings set the clock striking; the Observer's spectacles turn up once you've met him;
## the post-mortem uses its template and "Compound explored" stops at 111.52%; the East
## Hallway loops four times on a loop night; the true ending's file page has its photograph.
## Run: godot --headless --path . -s tests/test_easter_eggs.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func ticks(n: int) -> void:
	for i in n: await process_frame
func tap(action: String) -> void:
	Input.action_press(action); await ticks(2); Input.action_release(action); await ticks(3)

var gs

func night(seed: int) -> Node:
	gs.force_seed = seed
	gs.pending = "night"
	gs.tutorial_seen = true
	gs.meta["tutorial_done"] = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(5)
	for r in main.residents:
		r.say_line = func(_t): pass
	return main

func gone(main: Node) -> void:
	main.queue_free()
	await process_frame
	await process_frame

## Can the reporter stand somewhere this entry is the one the action button would use?
func reachable(main: Node, entry: Dictionary) -> bool:
	var p: Vector3 = entry.pos.call()
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.28
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.exclude = [main.player.get_rid()]
	var r: float = entry.range
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			if Vector2(x, z).length() <= r - 0.02:
				var at := Vector3(p.x + x, 0.0, p.z + z)
				var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0, 2.5, 0), at + Vector3(0, -1.0, 0))
				ray.exclude = [main.player.get_rid()]
				var hit := space.intersect_ray(ray)
				if not hit.is_empty() and hit.position.y < 0.15:
					q.transform = Transform3D(Basis(), hit.position + Vector3(0, 0.9, 0))
					if space.intersect_shape(q, 1).is_empty() and winner(main, hit.position) == entry:
						return true
			z += 0.12
		x += 0.12
	return false

func winner(main: Node, at: Vector3):
	var best = null
	var best_d := INF
	for it in main.interactables:
		var p: Vector3 = it.pos.call()
		var d := Vector2(at.x - p.x, at.z - p.z).length()
		if d <= it.range and d < best_d and str(it.prompt.call()) != "":
			best = it
			best_d = d
	return best

func pickup_near(main: Node, pos: Vector3, within := 0.6):
	for it in main.interactables:
		if str(it.prompt.call()) in ["Pick up", "Read"] and (it.pos.call() as Vector3).distance_to(pos) < within:
			return it
	return null

func pickup_in(main: Node, room: String):
	for it in main.interactables:
		if str(it.prompt.call()) in ["Pick up", "Read"] and main._room_at(it.pos.call()) == room:
			return it
	return null

## Answers whatever page is up, one press at a time, until the call finishes.
func answer_pages(n: int) -> void:
	for i in n:
		await ticks(8)
		await tap("interact")


func _initialize() -> void:
	gs = root.get_node("GameState")
	gs.reset_all()

	# 1. Reporter 1: the briefing, the stringer and the fixed eggs, on both layouts of each room
	var main = await night(7001)
	var eg = main.eggs
	check(eg.at_peace_text().contains("the city can sleep easy"), "reporter 1's editor's note says the city can sleep easy")
	check(eg.entries.has("stringer") and main.has_node("Stringer"), "reporter 1 finds the stringer in the East Hallway")
	if eg.entries.has("stringer"):
		check(reachable(main, eg.entries.stringer), "the stringer can be examined from open floor")
	await gone(main)
	var bad := []
	var seen := {}
	for i in 10:
		main = await night(7100 + i * 3331)
		eg = main.eggs
		for room in ["Dormitory", "Welcome Hall", "Cold Storage", "Staff Lounge"]:
			seen["%s/%s" % [room, main._layout.get(room, "?")]] = true
		for k in ["keepers_log", "clock", "subject_zero", "roadmap", "ticket_1152"]:
			if not eg.entries.has(k) or not reachable(main, eg.entries[k]):
				bad.append("%s on seed %d (%s)" % [k, 7100 + i * 3331, main._layout])
		if eg.figurine_spot != null and not reachable(main, eg.entries.figurine):
			bad.append("figurine at %s" % eg.figurine_spot)
		if i == 0:
			check(not main.has_node("Stringer"), "no stringer after reporter 1")
		await gone(main)
	check(seen.size() >= 8, "every layout of the egg rooms came up (%s)" % [seen.keys()])
	check(bad.is_empty(), "every egg can be reached on every layout %s" % [bad])

	# 2. Reading things with the action button
	main = await night(7300)
	eg = main.eggs
	eg.entries.keepers_log.action.call()
	await answer_pages(main.lore.world_pages("egg_keepers_log").size())
	await ticks(8)
	check(gs.world("egg_keepers_log"), "the Keeper's book can be read")
	check(main.lore.has_file("egg_keepers_log"), "and it goes in the Files folder")
	check(not paused, "and the night goes on after it")
	check(eg.doc("keepers_log").contains("WAITING FOR THE BELL"), "and ends waiting for the bell")
	eg.entries.roadmap.action.call()
	await answer_pages(1)
	check(gs.leads.has("lead_roadmap"), "the whiteboard goes in the notebook")
	eg.telex_prints = true
	eg.telex.call()
	await answer_pages(2)
	check(gs.world("egg_sticky_note") and gs.world("egg_eleven_fifty_two"), "the telex has its note, and prints 1152 on its own")

	var keys_ok := true
	for k in ["key_vespers", "key_compline", "key_matins", "key_lauds"]:
		keys_ok = keys_ok and str(gs.ITEMS[k].get("secret", "")).contains("KEPT AFTER THE REPORTER IS GONE")
	check(keys_ok, "every hour key says what carries over, on the back of its tag")

	# 3. Little Ashgroves: one a night, counted across reporters, twelve for the letter opener
	check(eg.figurine_spot != null, "a figurine is somewhere tonight")
	gs.add_item("pipe")
	gs.equipped = "pipe"
	var before: int = eg.ashgroves()
	eg._use_figurine()
	check(eg.ashgroves() == before + 1 and str(eg.entries.figurine.prompt.call()) == "", "smashing it counts, and it's gone")
	await gone(main)
	gs.meta["egg_ashgroves"] = 11
	main = await night(7400)
	eg = main.eggs
	check(eg.figurine_spot != null, "the next reporter finds another")
	gs.add_item("pipe")
	gs.equipped = "pipe"
	eg._use_figurine()
	var opener = null
	for m in main.markers:
		if m.id == "foyer_desk":
			opener = pickup_near(main, m.pos + Vector3(0.45, 0, 0.1))
	check(eg.ashgroves() == 12 and opener != null, "the twelfth leaves the letter opener on the Foyer desk")
	if opener:
		opener.action.call()
	gs.equipped = "letter_opener"
	for k in 20:
		main._wear("letter_opener")
	check(gs.has_item("letter_opener") and gs.weapon_label() == "Courier Letter Opener", "the letter opener never breaks")
	await gone(main)
	main = await night(7401)
	check(main.eggs.figurine_spot == null, "no more figurines after twelve")
	await gone(main)

	# 4. Thirteen bells: the first ring upstairs, the second below once the first is set
	var silas = null
	for i in 6:
		main = await night(7500 + i)
		for room in ["Infirmary", "Chapel"]:
			for it in main.interactables:
				if str(it.prompt.call()) == "Pick up" and main._room_at(it.pos.call()) == room and silas == null:
					silas = it
		if silas: break
		await gone(main)
	check(silas != null, "the first ring is in the Infirmary or the Chapel")
	gs.add_item("ring_silas")
	main.eggs._use_clock.call()
	await frames(4)
	check(gs.world("egg_ring_silas_set") and main.eggs.rings_set() == 1, "it goes in the clock")
	await gone(main)
	main = await night(7600)
	check(pickup_in(main, "Ossuary") != null, "then the second turns up in the Ossuary")
	gs.add_item("ring_ada")
	main.eggs._use_clock.call()
	await answer_pages(3)
	await frames(4)
	check(gs.world("egg_thirteen_bells"), "both rings: the clock strikes thirteen")
	check(pickup_near(main, main.eggs._clock_drawer()) != null, "and its drawer holds the 1931 photograph")
	await gone(main)

	# 5. The Observer's spectacles, once you've met him, and what they show in the Sanctum
	gs.remember("met_observer")
	main = await night(7700)
	check(pickup_in(main, "Monitor Room") != null, "the spare spectacles are in the Monitor Room")
	var obs = null
	for r in main.residents:
		if r.kind == "observer": obs = r
	check(obs != null and "\n".join(obs.talk_lines).contains("spare spectacles"), "and the Observer mentions them")
	gs.add_item("observer_lenses")
	main.eggs.founder_lenses.call("Father Silas Ashgrove")
	await answer_pages(1)
	check(gs.leads.has("lead_sleepless") and gs.world("egg_lenses"), "through them, he admits he hasn't slept since 1931")

	# 6. The post-mortem
	var pm: String = main._post_mortem_text({"reporter": 4, "time": 300, "cause": "caught in Records Room", "sent": [], "lost": ["Sermon reel"], "hits": 2, "opened": [], "night_seed": 1})
	check(pm.contains("What went well:") and pm.contains("What didn't:") and pm.contains("Action items for the next reporter:"), "the post-mortem uses the template")
	check(pm.contains("find a typewriter"), "and its action item fits the night")
	for room in main._bounds:
		gs.remember("seen_" + (room as String).to_snake_case())
	for id in main.eggs.COUNTED:
		gs.remember("egg_" + id)
	check(is_equal_approx(main.eggs.explored(main._bounds.size()), 111.52), "everything found: 111.52% explored")
	pm = main._post_mortem_text({"reporter": 4, "time": 300, "cause": "caught in Ossuary", "sent": [], "lost": [], "hits": 1, "opened": [], "night_seed": 1})
	check(pm.contains("Compound explored: 111.52%"), "the post-mortem says so")
	var page: String = main.eggs.filed_page({"reporter": 4})
	check(page.contains("Photo on file:") and page.contains("Action items"), "the true ending's file has its photograph")
	await gone(main)

	# 7. The long hallway: four passes, then the Records Room again, and a page from the Observer
	gs.remember("story_printed")
	gs.remember("door_records_open")
	main = await night(7800)
	eg = main.eggs
	eg.loop_night = true
	main._room = "East Hallway"
	var door := {"room": "Records Room", "flag": "door_records_open", "to": main.RECORDS, "yaw": 0.0}
	var looped := 0
	for i in 5:
		if eg.door_override(door):
			looped += 1
		await frames(140)
		main._room = "East Hallway"
	await frames(600)
	check(looped == 4, "the far door loops back four times, then opens (%d)" % looped)
	check(gs.world("egg_long_hallway") and gs.world("egg_behind_you") and gs.leads.has("lead_loop"), "the fourth time, someone is behind you in the glass")
	await gone(main)

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

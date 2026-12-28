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

func night(seed: int, mode := "night") -> Node:
	gs.force_seed = seed
	gs.pending = mode
	gs.tutorial_seen = true
	gs.meta["tutorial_done"] = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(5)
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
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
	# The closest one: a file or another find can lie on the same desk
	var best = null
	var best_d := within
	for it in main.interactables:
		var d: float = (it.pos.call() as Vector3).distance_to(pos)
		if str(it.prompt.call()) in ["Pick up", "Read"] and d < best_d:
			best = it
			best_d = d
	return best

func pickup_in(main: Node, room: String):
	for it in main.interactables:
		if str(it.prompt.call()) in ["Pick up", "Read"] and main._room_at(it.pos.call()) == room:
			return it
	return null

## Rooms the reporter can walk to from `from` through doors that open tonight.
func walkable(main: Node, from: String) -> Dictionary:
	var seen := {from: true}
	var todo := [from]
	while not todo.is_empty():
		var at: String = todo.pop_back()
		for e in main.doors:
			if e.flag == "never_open" or (e.flag != "" and not gs.world(e.flag)):
				continue
			if main._room_at(e.pos + e.inward * 0.6) == at and e.to_room != "" and not seen.has(e.to_room):
				seen[e.to_room] = true
				todo.append(e.to_room)
	return seen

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
	check(not main.has_node("Stringer"), "nobody lies on the floor at the start of the night")
	main._travel(main.RECORDS + Vector3(0, 0.05, 2.0), 0.0, "Records Room")
	for i in 900:
		await physics_frame
		if not main._busy: break
	check(eg.entries.has("stringer") and main.has_node("Stringer"), "reporter 1 finds the stringer behind the first locked door")
	if eg.entries.has("stringer"):
		gs.flags["stringer"] = "here"   # once Ames is up off him (tests/test_stringer.gd plays it through)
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
		await create_timer(main.REACH_TIME + 0.15).timeout   # a hand to it first
		main.hud._picked.emit(0)   # the pick-up screen: Pick up
		await ticks(2)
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
	# v0.9.41: met for the first time tonight, they turn up tonight
	gs.meta.world.erase("met_observer")
	main = await night(7700)
	var count_in := func(room: String) -> int:
		return main.interactables.filter(func(it) -> bool: return str(it.prompt.call()) in ["Pick up", "Read"] and main._room_at(it.pos.call()) == room).size()
	var lens_before: int = count_in.call("Monitor Room")
	check(not main.eggs._lens_out, "before you've met the Observer, no spectacles")
	var watcher = null
	for r in main.residents:
		if r.kind == "observer": watcher = r
	if watcher:
		main._resident_action(watcher)
		await ticks(4)
	check(gs.world("met_observer") and main.eggs._lens_out and count_in.call("Monitor Room") == lens_before + 1, "talk to him once and his spare spectacles turn up the same night")
	await gone(main)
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
	await gone(main)
	# After the story has run he's gone from the Sanctum, but his photograph on the front page of
	# the paper on his desk shows the same through them (Jaime, v0.9.34)
	gs.remember("story_printed")
	main = await night(7750)
	var founder_here := false
	for r in main.residents:
		if is_instance_valid(r) and r.kind == "founder": founder_here = true
	check(not founder_here, "once the story has run, Father Ashgrove isn't in the Sanctum")
	gs.leads.erase("lead_sleepless")
	if not gs.has_item("observer_lenses"):
		gs.add_item("observer_lenses")
	check(main.eggs.paper_lenses_ready(), "with the spectacles, the newspaper on his desk has something to show")
	main.eggs.paper_lenses.call()
	await answer_pages(2)
	check(gs.leads.has("lead_sleepless"), "his photograph through them, and the line the Courier printed: the same lead")
	check(not main.eggs.paper_lenses_ready(), "once a night")
	gs.meta.world.erase("story_printed")
	gs.save_meta()

	# 6. The post-mortem
	var pm: String = main._post_mortem_text({"reporter": 4, "time": 300, "cause": "caught in Records Room", "sent": [], "lost": ["Sermon reel"], "hits": 2, "opened": [], "night_seed": 1})
	check(pm.contains("What went well:") and pm.contains("What didn't:") and pm.contains("Action item for the next reporter:"), "the post-mortem uses the template")
	check(pm.contains("find a typewriter"), "and its action item fits the night")
	for room in main._bounds:
		gs.remember("seen_" + (room as String).to_snake_case())
	for id in main.eggs.COUNTED:
		gs.remember("egg_" + id)
	check(is_equal_approx(main.eggs.explored(main._bounds.keys()), 111.52), "everything found: 111.52% explored")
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
	# The hallway's own residents stay out of it: this checks the loop, not a fight in it
	for r in main.residents:
		r.set_physics_process(false)
		r.set_process(false)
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

	# 8. The random rooms. The Trophy Room's ceiling comes down until the crank is turned
	gs.meta.reporter = 3
	var trophy := ""
	var t_layouts := {}
	var t_bad := []
	var seed := 8100
	while seed < 8400 and t_layouts.size() < 2:
		main = await night(seed)
		seed += 1
		for n in main.random_rooms:
			if main.random_rooms[n].id == "trophy_room":
				t_layouts[main._layout[n]] = true
				for k in ["press_note", "press_crank"]:
					if not reachable(main, main.eggs.entries[k]):
						t_bad.append("%s/%s" % [main._layout[n], k])
				trophy = n
		if t_layouts.size() < 2:
			await gone(main)
	check(t_layouts.size() == 2, "both layouts of the Trophy Room came up (%s)" % [t_layouts.keys()])
	check(t_bad.is_empty(), "the scratches and the crank can be reached on both %s" % [t_bad])
	eg = main.eggs
	if eg.press_room == "":
		eg.arm_press(trophy)
	main.player.global_position = eg._floor_of(trophy) + Vector3(0, 0.05, 0)
	main._room = trophy
	eg.on_room(trophy)
	await frames(90)
	check(eg.press_state == "falling" and eg._slab.visible, "walking into the Trophy Room brings its ceiling down")
	check(eg.door_override({"_from": trophy}), "and its doors won't open while it falls")
	await frames(120)
	var low: float = eg._slab.global_position.y
	eg.entries.press_crank.action.call()
	check(eg.press_state == "rising", "the crank stops it")
	await frames(400)
	check(eg.press_state == "done" and eg._slab.global_position.y > low and not eg._press_cam.current, "it goes back up, and the room's own camera comes back")
	check(not eg.door_override({"_from": trophy}), "and the doors open again")
	var hp: int = main.player.health
	eg.arm_press(trophy)
	eg.on_room(trophy)
	await frames(60)
	eg._press_t = eg.PRESS_TIME - 0.05
	await frames(10)
	check(eg.press_state == "rising" and (main.player.health == hp - 1 or hp <= 1), "left alone, it stops short with one knock to the head")
	check(gs.world("egg_pressed_flat"), "the Trophy Room counts as found")
	await gone(main)

	# 9. The Kennel and the Old Chapel, built by hand (their regions aren't on main yet)
	gs.remember("story_printed")
	main = await night(8500)
	eg = main.eggs
	var built := {}
	var spot := 0
	for spec in [["res://scripts/rooms_grounds.gd", "kennel", "Kennel", "shut"], ["res://scripts/rooms_crypt.gd", "old_chapel", "Old Chapel", "vigil"]]:
		var kit = load(spec[0])
		for t in kit.TEMPLATES:
			if t.id != spec[1]:
				continue
			var center := Vector3(600 + 40 * spot, 0, 600)
			spot += 1
			var size: Vector2 = t.size
			var room: Node3D = main._room_shell(str(t.id).to_pascal_case(), center, size.x, size.y, t.floor, t.wall, t.get("ceil", "ceil_plaster"), t.get("fixture", "pendant"))
			var n: String = spec[2]
			main.random_rooms[n] = {"region": t.region, "tags": t.tags, "id": t.id, "index": 0}
			main._spots[n] = []
			main._layout[n] = spec[3]
			main._bounds[n] = AABB(center + Vector3(-size.x / 2, -1, -size.y / 2), Vector3(size.x, 5, size.y))
			kit.call(t.build, main, room, spec[3], {"id": t.id, "name": n, "center": center, "needs": []})
			built[spec[1]] = n
	eg._build_strays(built.kennel)
	eg._build_procession(built.old_chapel)
	await frames(4)
	check(eg._dogs.size() == 3, "three strays in the Kennel's pens")
	check(reachable(main, eg.entries.strays), "the latch can be reached")
	eg.entries.strays.action.call()
	await frames(200)
	check(gs.world("egg_strays") and eg._dogs.is_empty(), "lifting it lets them out")
	check(main.eggs.filed_page({"reporter": 4}).contains("three stray dogs"), "and the true ending's file remembers them")
	check(eg._bearers.size() == 4, "after the story runs, four bearers stand at the Old Chapel's float")
	check(reachable(main, eg.entries.procession), "the float can be reached")
	var res_before: int = main.residents.size()
	eg.entries.procession.action.call()
	await frames(10)
	var woke: Array = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and str(r.resident_id).begins_with("bearer_"))
	check(woke.size() == 4 and main.residents.size() == res_before + 4 and gs.world("egg_procession"), "touching it wakes all four")
	check(str(eg.entries.procession.prompt.call()) == "Look under the float", "then there's something under the float")
	eg.entries.procession.action.call()
	await answer_pages(main.lore.world_pages("egg_float_confession").size())
	await ticks(8)
	check(gs.world("egg_float_confession") and main.lore.has_file("egg_float_confession") and not paused, "the bell-ringer's confession, filed with the rest")
	await gone(main)

	# 10. The drop-in: a Kept on the Basement Stairs some nights, and the landing to jump from
	gs.meta.reporter = 3
	gs.meta.world.erase("egg_drop_in")   # section 6 marked every egg found
	var dropped := false
	var drop_seed := 0
	for i in 12:
		drop_seed = 8600 + i
		main = await night(drop_seed)
		if main.eggs.drop_night:
			break
		await gone(main)
	eg = main.eggs
	check(eg.drop_night and eg.drop_kept != null, "some nights a Kept waits on the Basement Stairs")
	if eg.drop_kept:
		await frames(40)
		check(main._room_at(eg.drop_kept.global_position) == "Basement Stairs" and absf(wrapf(eg.drop_kept.rotation.y, -PI, PI)) < 0.2, "on the steps, with its back to the landing")
		check(reachable(main, eg.entries.drop_in) or str(eg.entries.drop_in.prompt.call()) == "", "the landing's edge can be stood on")
		check(eg.drop_kept.global_position.z - (main.STAIRS.z - 5.0) > 3.0, "it stands well up the steps, clear of the gate")
		check(eg.drop_kept.lines.is_empty(), "it doesn't stop to talk")
		main.player.global_position = eg.DROP_EDGE
		main._room = "Basement Stairs"
		await frames(1)
		check(eg.can_drop() and str(eg.entries.drop_in.prompt.call()) == "Jump down onto it", "from the top, you can jump down onto it")
		await eg.drop_in()
		check(eg.drop_kept.is_down() and gs.world("egg_drop_in"), "it folds onto the steps, a free hit")
		check(not eg.can_drop(), "and you can't do it twice")
		var pm2: String = main._post_mortem_text({"reporter": 3, "time": 200, "cause": "caught in Basement Stairs", "sent": [], "lost": [], "hits": 0, "opened": [], "night_seed": 1})
		check(pm2.contains("They jumped down onto a Kept on the Basement Stairs. Recommended."), "the post-mortem recommends it, the first time")
		dropped = true
	await gone(main)
	# v0.9.41: come up through the gate and it turns and comes down the steps for you
	if dropped:
		# up on the landing behind it, it stays put for the drop (a fresh night: forget the last one's)
		var was_awake: bool = gs.world("story_printed")
		gs.meta.world.erase("story_printed")   # a calm compound, before the story ran
		main = await night(drop_seed)
		eg = main.eggs
		main.player.global_position = eg.DROP_EDGE
		main._room = "Basement Stairs"
		await frames(60)
		if main.awake():
			check(eg.drop_kept.is_hostile(), "once the compound is awake, even from the landing it comes for you")
		else:
			check(eg.drop_kept.state_name() == "idle" and eg.can_drop(), "up on the landing behind it, it keeps its back to you (%s, alert %d)" % [eg.drop_kept.state_name(), gs.alert()])
		await gone(main)
		main = await night(drop_seed)
		eg = main.eggs
		var k: Node3D = eg.drop_kept
		await frames(10)
		var below: Vector3 = main.STAIRS + Vector3(0.5, -2.35, -4.6)
		main.player.global_position = below
		main._room = "Basement Stairs"
		var d0 := Vector2(k.global_position.x - below.x, k.global_position.z - below.z).length()
		var closest := d0
		for t in 240:
			await physics_frame
			main.player.global_position = below
			closest = minf(closest, Vector2(k.global_position.x - below.x, k.global_position.z - below.z).length())
		check(k.is_hostile() and closest < d0 - 0.8, "seen from below the steps, the stair Kept comes for you (%.1f m to %.1f m)" % [d0, closest])
		await gone(main)
		if was_awake:
			gs.remember("story_printed")
	if dropped:
		main = await night(8700)
		var pm3: String = main._post_mortem_text({"reporter": 4, "time": 200, "cause": "caught in Foyer", "sent": [], "lost": [], "hits": 0, "opened": [], "night_seed": 1})
		check(not pm3.contains("Recommended"), "and only the first time")
		await gone(main)

	# 11. The last edition: after the true ending, a run from the Sanctum to the front doors
	gs.meta["endings"] = {"expose": 1}
	gs.meta.world.erase("egg_last_edition_photographer")
	gs.save_meta()
	var disk := FileAccess.get_file_as_string(gs.META_PATH)
	var reporters: int = gs.meta.reporter
	main = await night(8800)
	var got := [""]
	var pick := func() -> void: got[0] = await main.eggs.last_edition_menu(main.hud)
	pick.call()
	await answer_pages(1)
	check(got[0] == "photographer", "the title's Last edition offers the photographer first")
	await gone(main)
	disk = FileAccess.get_file_as_string(gs.META_PATH)
	main = await night(8801, "last_photographer")
	eg = main.eggs
	check(gs.last_edition == "photographer", "the photographer's run starts")
	check(main._room_at(main.player.global_position) == "Ashgrove's Sanctum", "in Ashgrove's Sanctum")
	check(gs.equipped == "revolver" and gs.loaded("revolver") + gs.ammo == 12 and gs.loaded("revolver") == 6 and gs.bandages_carried() == 2,
		"with a revolver, twelve rounds (six of them loaded) and two bandages")
	check(main.player._body.has_node("PressCamera"), "and a camera on the strap")
	var no_files := true
	for it in main.interactables:
		if str(it.prompt.call()) in ["Pick up", "Read"] and not str(it.prompt.call()).begins_with("Read the"):
			no_files = false
	check(no_files, "nothing to pick up on the way: the kit is all there is")
	await main._save_prompt()
	check(not gs.has_save() and not paused, "no typewriter tonight")
	var reach := walkable(main, "Ashgrove's Sanctum")
	check(reach.has("Foyer"), "every door between the Sanctum and the Foyer opens (%d rooms)" % reach.size())
	check(eg.entries.has("front_doors") and reachable(main, eg.entries.front_doors), "the Foyer has its front doors back, in reach")
	check(FileAccess.get_file_as_string(gs.META_PATH) == disk, "nothing about the run is saved")
	gs.end_last_edition(true)
	await gone(main)
	check(gs.meta.reporter == reporters + 1 and gs.world("egg_last_edition_photographer"), "after it, the real game is as it was, and remembers the run")
	main = await night(8802)
	got = [""]
	pick = func() -> void: got[0] = await main.eggs.last_edition_menu(main.hud)
	pick.call()
	await ticks(8)
	await tap("move_back")
	await answer_pages(1)
	check(got[0] == "bottle", "then the tonic bottle")
	await gone(main)
	var reporters2: int = gs.meta.reporter
	main = await night(8803, "last_bottle")
	check(main.player.has_node("TonicBottle") and not main.player._body.visible, "the bottle walks on its own two feet")
	check(gs.inventory == ["letter_opener"] and gs.equipped == "letter_opener", "with a letter opener and nothing else")
	await gone(main)
	main = await night(8804)
	check(gs.last_edition == "" and gs.meta.reporter == reporters2 + 1 and not gs.world("egg_last_edition_bottle"), "leaving a run without its front page puts the real game back")
	await gone(main)

	# 12. Hardcore: the ribbons a reporter carried stay where they fell, for the next one only
	check(str(gs.ITEMS.ink_ribbon.desc).contains("Every word typed here costs something. Choose them well."), "the ink ribbon's band has its line")
	main = await night(9000, "mode:hardcore")
	check(gs.mode == "hardcore", "a Hardcore night")
	gs.ribbons = 2
	var fell: Vector3 = main.player.global_position
	main.eggs.leave_satchel(fell, "Foyer")
	gs.save_meta()
	check(typeof(gs.meta.get("egg_satchel")) == TYPE_DICTIONARY and int(gs.meta.egg_satchel.ribbons) == 2, "going missing with two ribbons leaves a satchel")
	var rand_room := ""
	for n in main.random_rooms:
		rand_room = n
	main.eggs.on_room("Foyer")
	if rand_room != "":
		main.eggs.leave_satchel(Vector3(999, 0, 999), rand_room)
		check(gs.meta.egg_satchel.room == "Foyer", "in a room that moves every night, it's left in the last fixed room instead")
		main.eggs.leave_satchel(fell, "Foyer")
		gs.save_meta()
	await gone(main)
	main = await night(9001, "mode:hardcore")
	check(main.has_node("Satchel") and main.eggs.entries.has("satchel"), "the next reporter finds it")
	if main.eggs.entries.has("satchel"):
		check(reachable(main, main.eggs.entries.satchel), "where it can be reached")
		var had: int = gs.ribbons
		main.eggs.entries.satchel.action.call()
		await frames(2)
		check(gs.ribbons == had + 2 and gs.world("egg_left_behind") and str(main.eggs.entries.satchel.prompt.call()) == "", "with both ribbons still in it")
	gs.ribbons = 0
	main.eggs.leave_satchel(main.player.global_position, "Foyer")
	check(not gs.meta.has("egg_satchel"), "going missing with none leaves nothing")
	gs.ribbons = 1
	main.eggs.leave_satchel(main.player.global_position, "Foyer")
	gs.save_meta()
	await gone(main)
	gs.meta.reporter = int(gs.meta.reporter) + 1   # a reporter goes missing without walking back
	gs.save_meta()
	main = await night(9002, "mode:hardcore")
	check(not main.has_node("Satchel") and not gs.meta.has("egg_satchel"), "and one reporter later it's gone")
	await gone(main)
	gs.back_to_story()

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

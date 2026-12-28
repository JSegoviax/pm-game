extends SceneTree
## Headless test: Dead Cells-style random rooms. Thousands of seeds each give a plan that joins
## every story room, has its special rooms and leaves nothing out of reach; built nights frame
## every random room, and a walk through the doors with the keys found reaches the Sanctum.
## Run: godot --headless --path . -s tests/test_regions.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const Regions := preload("res://scripts/regions.gd")
# The same kits as main.gd's ROOM_KITS (main.gd can't be preloaded before the game's singletons exist)
const KITS := [preload("res://scripts/rooms_residence.gd"), preload("res://scripts/rooms_residence_2.gd"),
	preload("res://scripts/rooms_grounds.gd"), preload("res://scripts/rooms_lab.gd"), preload("res://scripts/rooms_lab_2.gd"),
	preload("res://scripts/rooms_crypt.gd")]
const SEEDS := 2000
const BUILT := 10

var gs
var rec

func templates() -> Array:
	var out := []
	for k in KITS:
		out.append_array(k.TEMPLATES)
	return out

func _initialize() -> void:
	gs = root.get_node("GameState")
	rec = root.get_node("Recorder")
	var tpls := templates()

	# 0. The templates themselves: sockets on walls, unique names, builders that exist
	var bad_t := []
	var names := {}
	for t in tpls:
		var half: Vector2 = t.size / 2.0
		if names.has(t.name): bad_t.append("%s: name taken" % t.id)
		names[t.name] = true
		if t.size.x > 12.0 or t.size.y > 12.0: bad_t.append("%s: too big" % t.id)
		if t.sockets.is_empty() or t.sockets.size() > 4: bad_t.append("%s: 1-4 sockets" % t.id)
		for s in t.sockets:
			var on_x: bool = absf(absf(s.x) - (half.x - 0.06)) < 0.011
			var on_z: bool = absf(absf(s.z) - (half.y - 0.06)) < 0.011
			if not (on_x or on_z): bad_t.append("%s: socket %s not on a wall" % [t.id, s])
		var kit = KITS.filter(func(k) -> bool: return k.TEMPLATES.has(t))[0]
		if not (kit as Script).get_script_method_list().any(func(m) -> bool: return m.name == t.build):
			bad_t.append("%s: no %s" % [t.id, t.build])
	check(bad_t.is_empty(), "%d templates: sockets on walls, unique names, builders exist %s" % [tpls.size(), bad_t])

	# 1. Plans: every link joined, specials placed, everything reachable once the locks are open
	var bad := []
	var sizes := {}
	var hours_seen := {}
	var used_tpl := {}
	var direct := 0
	var through := 0
	for region in Regions.REGIONS:
		var spec: Dictionary = Regions.REGIONS[region]
		var start: String = Regions.links_in(region)[0].a
		for i in SEEDS:
			var r := RandomNumberGenerator.new()
			r.seed = hash("%d:regions" % (i * 7919 + 13))
			var p: Dictionary = Regions.plan(r, tpls, region)
			var n: int = p.rooms.size()
			sizes[n] = sizes.get(n, 0) + 1
			# Each story door wired exactly once
			var ends := {}
			for w in p.wires:
				for e in w.slice(0, 2):
					var key: String = ("%s:%s" % [e.link, e.side]) if e.has("link") else ("#%d:%d" % [e.room, e.socket])
					ends[key] = ends.get(key, 0) + 1
			for l in Regions.links_in(region):
				for s in ["a", "b"]:
					if ends.get("%s:%s" % [l.id, s], 0) != 1:
						bad.append("seed %d: %s side %s wired %d times" % [i, l.id, s, ends.get("%s:%s" % [l.id, s], 0)])
			if ends.values().any(func(v) -> bool: return v != 1):
				bad.append("seed %d: an end wired twice" % i)
			var seen_t := {}
			for room in p.rooms:
				if seen_t.has(room.tpl.id): bad.append("seed %d: %s twice" % [i, room.tpl.id])
				seen_t[room.tpl.id] = true
				used_tpl[room.tpl.id] = true
				if room.used.size() != ends.keys().filter(func(k) -> bool: return k.begins_with("#%d:" % p.rooms.find(room))).size():
					bad.append("seed %d: %s doors don't match" % [i, room.name])
			for tag in spec.specials:
				if not p.rooms.any(func(x) -> bool: return (x.tpl.tags as Array).has(tag)):
					bad.append("seed %d: no %s room" % [i, tag])
			# A few more than planned: when every door is taken, a room is added for a special room or an hour-key door to hang from
			if n < int(spec.fillers[0]) or n > int(spec.fillers[1]) + (spec.specials as Array).size() + 2 * (spec.get("locks", []) as Array).size():
				bad.append("seed %d: %d random rooms in %s" % [i, n, region])
			var missed: Array = Regions.unreachable(p, region, start, Regions.all_locks(p, region))
			var hour_doors: int = p.wires.filter(func(w) -> bool: return w.size() > 2).size()
			hours_seen[region] = hours_seen.get(region, 0) + hour_doors
			if not missed.is_empty():
				bad.append("seed %d: can't reach %s" % [i, missed])
			# Nothing behind a lock is reachable without its key
			var closed: Array = Regions.unreachable(p, region, start, [])
			for j in p.rooms.size():
				if not (p.rooms[j].needs as Array).is_empty() and not closed.has("#%d" % j):
					bad.append("seed %d: %s reachable without its key" % [i, p.rooms[j].name])
			for l in Regions.links_in(region):
				if p.rooms.any(func(x) -> bool: return x.link == l.id): through += 1
				else: direct += 1
	check(bad.is_empty(), "%d seeds: every link joined once, special rooms placed, all reachable once unlocked, locks hold %s" % [SEEDS, bad.slice(0, 5)])
	var on_plan: Array = tpls.filter(func(t) -> bool: return Regions.REGIONS.has(t.region))
	check(used_tpl.size() == on_plan.size(), "every template of a region on the plan turns up on some night (%d of %d)" % [used_tpl.size(), on_plan.size()])
	check(direct > 0 and through > 0, "links sometimes go straight through, sometimes through random rooms (%d / %d)" % [direct, through])
	print("random rooms per night: ", sizes)
	print("hour-key doors on random rooms, over all seeds: ", hours_seen)
	check(Regions.REGIONS.keys().all(func(r) -> bool: return (Regions.REGIONS[r].get("locks", []) as Array).is_empty() or hours_seen.get(r, 0) >= SEEDS),
		"every region with hour-key doors has them on its random rooms %s" % [hours_seen])

	# 2. Built nights
	var differ := {}
	var bad_frame := []
	var bad_walk := []
	var bad_doors := []
	var bad_map := []
	var bad_keys := []
	var first := {}
	for i in BUILT:
		var seed: int = 4242 + i * 104729
		var main = await night(seed)
		var names_tonight: Array = main.random_rooms.keys()
		names_tonight.sort()
		differ[",".join(names_tonight)] = true
		for room in main.random_rooms:
			var share: float = framing(main, room)
			if share < 0.9:
				bad_frame.append("%s (%s) %.2f" % [room, main._layout.get(room, ""), share])
		for d in main.doors:
			if d.to_room == "" or not main._bounds.has(d.to_room) and d.flag != "never_open":
				bad_doors.append("%s -> '%s'" % [main._room_at(d.pos + d.inward), d.to_room])
		var m = main.map_screen
		var plan_rooms: Dictionary = m.rooms()
		m._fit(plan_rooms)
		var ns: Array = plan_rooms.keys()
		for x in ns.size():
			for y in range(x + 1, ns.size()):
				if m._rect_of(plan_rooms[ns[x]]).grow(-0.5).intersects(m._rect_of(plan_rooms[ns[y]]).grow(-0.5)):
					bad_map.append("seed %d: %s / %s" % [seed, ns[x], ns[y]])
		# Door lines run straight and never across another room
		for l in m.links():
			var pts: PackedVector2Array = m.door_line(l.a, l.b, plan_rooms)
			for k in range(1, pts.size()):
				if pts[k].x != pts[k - 1].x and pts[k].y != pts[k - 1].y:
					bad_map.append("seed %d: %s-%s bends" % [seed, l.a, l.b])
				var seg := Rect2(pts[k - 1], Vector2.ZERO).expand(pts[k]).grow(0.4)
				for n in ns:
					if n != l.a and n != l.b and seg.intersects(m._rect_of(plan_rooms[n]).grow(-1.0)):
						bad_map.append("seed %d: %s-%s over %s" % [seed, l.a, l.b, n])
		# Every hour key lies in a random room of its own region tonight (Jaime looked twice for
		# the Matins Key): never dropped, never in a story room
		var lying: Dictionary = main.keys_lying()
		for k in gs.HourKeys.KEYS:
			var room: String = lying.get(k, "")
			if room == "" or not main.random_rooms.has(room) or main.random_rooms[room].region != gs.HourKeys.KEYS[k].found_in:
				bad_keys.append("seed %d: %s in '%s'" % [seed, k, room])
		var miss: Array = walk(main)
		if not miss.is_empty():
			bad_walk.append("seed %d: %s" % [seed, miss])
		if i == 0:
			first = {"seed": seed, "rooms": names_tonight, "items": rec.placed.duplicate()}
		await gone(main)
	check(bad_doors.is_empty(), "%d built nights: every door leads to a room %s" % [BUILT, bad_doors.slice(0, 5)])
	check(bad_frame.is_empty(), "every random room keeps the reporter on screen across 90%% of its floor %s" % [bad_frame])
	check(bad_keys.is_empty(), "every hour key lies in a random room of its own region on every night %s" % [bad_keys.slice(0, 5)])
	check(bad_walk.is_empty(), "walking the doors with the keys found reaches every room, the Sanctum included %s" % [bad_walk])
	check(bad_map.is_empty(), "no two rooms overlap on the map, and no door line bends or crosses a room, on any night %s" % [bad_map.slice(0, 6)])
	check(differ.size() >= BUILT - 2, "the random rooms differ night to night (%d different sets in %d nights)" % [differ.size(), BUILT])
	var again = await night(first.seed)
	var names_again: Array = again.random_rooms.keys()
	names_again.sort()
	check(names_again == first.rooms and rec.placed == first.items, "the same seed rebuilds the same random rooms and items")
	await gone(again)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


func night(seed: int) -> Node:
	gs.reset_all()
	gs.force_seed = seed
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(3)
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
	return main

func gone(main: Node) -> void:
	main.queue_free()
	await process_frame
	await process_frame

func framing(main: Node, room: String) -> float:
	var pts: Array = main._floor_points(room)
	if pts.is_empty():
		return 0.0
	var seen := 0
	for p in pts:
		var cam: Camera3D = main._camera_for(p)
		if cam != null and main._cam_sees(cam, p + Vector3(0, 1.0, 0)):
			seen += 1
	return float(seen) / pts.size()

## Walks the compound the way a player can: through open doors, picking up every key in reach,
## unlocking what they open, lifting the gate's chain from its own side. Returns rooms missed.
func walk(main: Node) -> Array:
	var by_id := {}
	for m in main.markers:
		by_id[m.id] = m
	var items_in := {}   # room -> [item]
	for item in rec.placed:
		if not by_id.has(rec.placed[item]): continue
		var room: String = main._room_at(by_id[rec.placed[item]].pos + Vector3(0, 0.1, 0))
		if not items_in.has(room): items_in[room] = []
		items_in[room].append(str(item).get_slice("#", 0))
	# Puzzles give their rewards to whoever reaches their room (tests/test_puzzles.gd solves them)
	var rewards := {"Chapel": ["key_infirmary"], "Welcome Hall": ["seal_word"], "Cold Storage": ["seal_blood"], "Ossuary": ["seal_bone"]}
	if main.bath.holds_card():
		rewards[main.bath.NAME] = [main.bath.KEYCARD]   # on him (tests/test_stringer_fight.gd takes it off him)
	for room in rewards:
		if not items_in.has(room): items_in[room] = []
		items_in[room].append_array(rewards[room])
	var keys := {}
	var open := {}
	var reach := {"Foyer": true}
	var changed := true
	while changed:
		changed = false
		for room in reach.keys():
			for it in items_in.get(room, []):
				if not keys.has(it):
					keys[it] = true
					changed = true
		for d in main.doors:
			var from: String = main._room_at(d.pos + d.inward * 1.0 + Vector3(0, 0.1, 0))
			if not reach.has(from) or reach.has(d.to_room) or not main._bounds.has(d.to_room):
				continue
			var ok: bool = d.flag == "" or open.has(d.flag) or gs.world(d.flag)
			if not ok and d.key != "" and keys.has(d.key):
				open[d.flag] = true
				ok = true
			if not ok and d.flag == main.puzzles.SANCTUM_OPEN and ["seal_word", "seal_blood", "seal_bone"].all(func(x) -> bool: return keys.has(x)):
				ok = true
			if not ok and d.flag == main.bath.BELOW and not open.is_empty():
				ok = true   # they carry him down there as soon as the first locked door is opened
			if not ok and d.bar:
				open[d.flag] = true
				ok = true
			if ok:
				reach[d.to_room] = true
				changed = true
	var missed := []
	for room in main._bounds:
		if not reach.has(room):
			missed.append(room)
	return missed

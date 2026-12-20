extends SceneTree
## Room audit: builds a run of nights and lists, for every room, what a reporter can find or do
## there (things to pick up, files, puzzles, things to look at, people) and how you get in.
## A room with nothing but its doors on a night is "empty" that night.
## Run: godot --headless --path . -s tools/audit_rooms.gd -- [nights] [out.csv]
##
## Jaime, Dec 19: "The burial niche gallery is a great example of a cool looking room with
## literally nothing in it. It required a key to get into but there is nothing here for the
## player to discover, experience, unlock, or push the game or story forward."

const HourKeys := preload("res://scripts/hour_keys.gd")
const Regions := preload("res://scripts/regions.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var nights := int(args[0]) if args.size() > 0 else 12
	var out_path: String = args[1] if args.size() > 1 else ""
	var gs = root.get_node("GameState")
	var key_flags := {}
	for k in HourKeys.KEYS:
		for d in HourKeys.KEYS[k].opens:
			key_flags[d.flag] = HourKeys.KEYS[k].hour
	var stats := {}   # room -> {drawn, empty, keyed, region, what: {prompt: n}}
	for n in nights:
		gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
		gs.force_seed = 1000 + n * 7919
		var main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		for i in 600:
			if main._started: break
			await process_frame
		for i in 6: await physics_frame
		print("night %d: %d rooms" % [n, main._bounds.size()])
		await process_frame
		var door_pos := []
		for d in main.doors:
			door_pos.append(d.pos)
		# Which hour key's side door a random room sits behind tonight (the regions' own locks:
		# every grounds room needs Vespers, the way in, and that one isn't counted)
		var keyed := {}
		for region in main.room_graph:
			var side := {}
			for lock in Regions.REGIONS[region].get("locks", []):
				side[Regions.door_flag(lock)] = true
			for r in main.room_graph[region].rooms:
				for f in r.needs:
					if key_flags.has(f) and side.has(f):
						keyed[r.name] = key_flags[f]
		for room in main._bounds:
			var box: AABB = main._bounds[room]
			var s: Dictionary = stats.get(room, {"drawn": 0, "empty": 0, "keyed_n": 0, "keyed_empty": 0, "keyed": {}, "region": "", "what": {}})
			s.drawn += 1
			if main.random_rooms.has(room):
				s.region = main.random_rooms[room].region
			else:
				s.region = "story"
			if keyed.has(room):
				s.keyed[keyed[room]] = true
				s.keyed_n += 1
			var found := 0
			for e in main.interactables:
				var p: Vector3 = e.pos.call()
				if not box.grow(0.3).has_point(p):
					continue
				if door_pos.any(func(q) -> bool: return (q as Vector3).distance_to(p) < 0.05):
					continue
				var prompt := ""
				var pr = e.prompt.call()
				prompt = str(pr)
				if prompt == "":
					prompt = "(hidden)"
				prompt = prompt.get_slice("\n", 0)
				if e.has("item"):
					prompt += " " + str(e.item)
				if prompt.begins_with("Talk"):
					continue   # a person is listed below, and a wanderer is no find
				s.what[prompt] = int(s.what.get(prompt, 0)) + 1
				found += 1
			for r in main.residents:
				if is_instance_valid(r) and box.has_point(r.global_position):
					var k := "person: " + str(r.kind)
					s.what[k] = int(s.what.get(k, 0)) + 1
			if found == 0:
				s.empty += 1
				if keyed.has(room):
					s.keyed_empty += 1
			stats[room] = s
		main.queue_free()
		await process_frame
		await process_frame
	var lines := ["room,region,keyed_by,nights_drawn,nights_empty,nights_keyed,nights_keyed_empty,what"]
	var rows := stats.keys()
	rows.sort_custom(func(a, b) -> bool:
		return [stats[a].region, a] < [stats[b].region, b])
	for room in rows:
		var s: Dictionary = stats[room]
		var what := []
		for k in s.what:
			what.append("%s x%d" % [k, s.what[k]])
		lines.append("%s,%s,%s,%d,%d,%d,%d,\"%s\"" % [room, s.region, "/".join(s.keyed.keys()), s.drawn, s.empty, s.keyed_n, s.keyed_empty, "; ".join(what)])
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
	quit(0)

extends SceneTree
## Headless test: every random room template (scripts/rooms_*.gd) is well formed and every one of
## its layouts builds: sockets on walls, furniture clear of every socket, item spots and places
## to stand inside the room, a typewriter in safe rooms and a healing spot in garden rooms.
## Run: godot --headless --path . -s tests/test_templates.gd
const D := preload("res://scripts/dressing.gd")
const REGIONS := ["residence", "grounds", "lab", "crypt"]
const TAGS := ["corridor", "combat", "storage", "dead_end", "garden", "safe", "wellhead"]
const CLEAR := 1.6
const AT_DOOR := 0.9   # how close to a door someone stops to open it (as in tests/gdunit)
var fails := 0
var checks := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		print("FAIL " + what)
		fails += 1

func _initialize() -> void:
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	var story := {}
	for n in main._bounds:
		if not main.random_rooms.has(n):
			story[n] = true
	var ids := {}
	var names := {}
	var per_region := {}
	var total := 0
	var at := Vector3(4000, 0, 4000)
	var key_rooms := {}
	# Every scripts/rooms_*.gd, listed in main.gd's ROOM_KITS or not yet (TPL_ONLY=rooms_x.gd
	# tests one file while it is being written).
	var kits := []
	var only := OS.get_environment("TPL_ONLY")
	var listed := {}
	for kit in main.ROOM_KITS:
		listed[kit.resource_path] = true
	for f in DirAccess.get_files_at("res://scripts"):
		if f.begins_with("rooms_") and f.ends_with(".gd") and (only == "" or f == only):
			var path := "res://scripts/" + f
			kits.append(load(path))
			if only == "":
				check(listed.has(path), "%s is in main.gd's ROOM_KITS" % f)
	for kit in kits:
		for t: Dictionary in kit.TEMPLATES:
			total += 1
			var id: String = t.get("id", "?")
			check(not ids.has(id), "%s: id is unique" % id)
			ids[id] = true
			check(not names.has(t.name) and not story.has(t.name), "%s: name '%s' is unique" % [id, t.name])
			names[t.name] = true
			check(t.region in REGIONS, "%s: region '%s' is known" % [id, t.region])
			per_region[t.region] = per_region.get(t.region, 0) + 1
			for tag in t.tags:
				check(tag in TAGS, "%s: tag '%s' is known" % [id, tag])
			var size: Vector2 = t.size
			check(size.x >= 2.0 and size.y >= 2.0 and size.x <= 12.0 and size.y <= 12.0, "%s: size %s within 12 x 12" % [id, size])
			var socks: Array = t.sockets
			check(socks.size() >= 1 and socks.size() <= 4, "%s: 1-4 sockets" % id)
			if (t.tags as Array).has("dead_end"):
				check(socks.size() == 1, "%s: a dead end has one socket" % id)
			if (t.tags as Array).has("corridor"):
				check(socks.size() >= 2, "%s: a corridor has two or more sockets" % id)
			var hx := size.x / 2.0
			var hz := size.y / 2.0
			for s: Vector3 in socks:
				var on_x := is_equal_approx(absf(s.x), hx - 0.06) and absf(s.z) <= hz - 0.8
				var on_z := is_equal_approx(absf(s.z), hz - 0.06) and absf(s.x) <= hx - 0.8
				check(on_x or on_z, "%s: socket %s sits on a wall, 0.06 m in, clear of corners" % [id, s])
			for a in socks.size():
				for b in range(a + 1, socks.size()):
					check((socks[a] as Vector3).distance_to(socks[b]) >= 1.8, "%s: sockets %d and %d far enough apart for two doors" % [id, a, b])
			for key in [t.floor, t.wall, t.get("ceil", "ceil_plaster")]:
				check(not D.about(key).is_empty() and ResourceLoader.exists(D.TEX_DIR + key + ".png"), "%s: dressing key '%s' exists" % [id, key])
			check(t.get("fixture", "pendant") in ["pendant", "fluoro", "none"], "%s: fixture is known" % id)
			var vars: Array = t.variants
			check(vars.size() >= 1 and vars.size() <= 3, "%s: 1-3 layouts" % id)
			check(kit.has_method(t.build), "%s: build func %s exists" % [id, t.build])
			if not kit.has_method(t.build):
				continue
			for v: String in vars:
				at += Vector3(40, 0, 0)
				var room: Node3D = main._room_shell("Tpl" + str(id).to_pascal_case() + v.to_pascal_case(), at, size.x, size.y, t.floor, t.wall, t.get("ceil", "ceil_plaster"), t.get("fixture", "pendant"))
				var before := room.get_child_count()
				var nm: String = "%s/%s" % [t.name, v]
				main._spots[nm] = []
				var marks0: int = main.markers.size()
				var inter0: int = main.interactables.size()
				var c := {"id": id, "name": nm, "center": at, "needs": []}
				kit.call(t.build, main, room, v, c)
				var added := []
				for i in range(before, room.get_child_count()):
					added.append(room.get_child(i))
				var label := "%s [%s]" % [id, v]
				# furniture clear of every socket, stands not inside furniture
				var rects := []
				var lights := 0
				for n in added:
					for node in _walk(n):
						if node is OmniLight3D or node is SpotLight3D:
							lights += 1
						if node is CollisionShape3D and node.shape is BoxShape3D:
							var bs: Vector3 = (node.shape as BoxShape3D).size
							var xf: Transform3D = (node as Node3D).global_transform
							var lo := Vector2(INF, INF)
							var hi := Vector2(-INF, -INF)
							for cx in [-0.5, 0.5]:
								for cz in [-0.5, 0.5]:
									var p: Vector3 = xf * Vector3(bs.x * cx, 0, bs.z * cz) - at
									lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
									hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
							rects.append([lo, hi, (xf.origin.y + bs.y / 2.0)])
				check(lights >= 1 and lights <= 4, "%s: 1-4 lights (%d)" % [label, lights])
				for s: Vector3 in socks:
					var q := Vector2(s.x, s.z)
					for rc in rects:
						var d := _rect_dist(q, rc[0], rc[1])
						check(d >= CLEAR - 0.01, "%s: furniture %.2f m from socket %s (needs %.1f)" % [label, d, s, CLEAR])
				var marks: Array = main.markers.slice(marks0)
				if marks.any(func(mk) -> bool: return str(mk.id).ends_with("_key")):
					key_rooms[t.region] = key_rooms.get(t.region, 0) + 1
				check(marks.size() >= 1, "%s: at least one item spot" % label)
				for mk in marks:
					var lp: Vector3 = mk.pos - at
					check(absf(lp.x) < hx - 0.15 and absf(lp.z) < hz - 0.15 and lp.y >= 0.0 and lp.y < 2.4, "%s: item spot %s inside the room" % [label, mk.id])
					check(str(mk.id).begins_with(id + "_"), "%s: item spot id %s starts with the template id" % [label, mk.id])
					var q := Vector2(lp.x, lp.z)
					for rc in rects:
						if _rect_dist(q, rc[0] + Vector2(0.05, 0.05), rc[1] - Vector2(0.05, 0.05)) == 0.0:
							check(lp.y >= rc[2] - 0.08, "%s: item spot %s not buried in furniture" % [label, mk.id])
					# The nearest thing takes the button: someone who has walked up to a door gets the
					# door, not whatever lies beside it
					for s: Vector3 in socks:
						var inward := Vector2(-signf(s.x), 0) if is_equal_approx(absf(s.x), hx - 0.06) else Vector2(0, -signf(s.z))
						var stop := Vector2(s.x, s.z) + inward * AT_DOOR
						check(q.distance_to(stop) > AT_DOOR, "%s: item spot %s is %.2f m from someone at the door in %s, so it takes the door's button" % [label, mk.id, q.distance_to(stop), s])
				if (t.tags as Array).has("garden"):
					check(marks.any(func(mk) -> bool: return "garden" in str(mk.id)), "%s: a garden room has a garden spot" % label)
				if (t.tags as Array).has("safe"):
					check(main.interactables.size() > inter0, "%s: a safe room has a typewriter" % label)
				var stands: Array = main._spots[nm]
				if (t.tags as Array).has("combat") or (t.tags as Array).has("corridor"):
					check(stands.size() >= 1, "%s: somewhere for a resident to stand" % label)
				for st in stands:
					var lp: Vector3 = (st[0] as Vector3) - at
					var q := Vector2(lp.x, lp.z)
					check(absf(lp.x) < hx - 0.3 and absf(lp.z) < hz - 0.3, "%s: stand %s inside the room" % [label, lp])
					for rc in rects:
						check(_rect_dist(q, rc[0], rc[1]) >= 0.3, "%s: stand %s clear of furniture" % [label, lp])
				main._spots.erase(nm)
				room.queue_free()
	# The hour keys: each has rooms to sit in, opens about three doors, and comes after the keys it needs.
	if only == "":
		var HK = load("res://scripts/hour_keys.gd")
		var seen := {}
		for k in HK.KEYS:
			var e: Dictionary = HK.KEYS[k]
			check(gs.ITEMS.has(k), "%s is an item" % k)
			check(key_rooms.get(e.found_in, 0) >= 2, "%s: at least two %s rooms have a key spot (%d)" % [k, e.found_in, key_rooms.get(e.found_in, 0)])
			check((e.opens as Array).size() >= 2 and (e.opens as Array).size() <= 4, "%s opens 2-4 doors" % k)
			for n in e.needs:
				check(seen.has(n), "%s comes after %s" % [k, n])
			seen[k] = true
			for d in e.opens:
				check(not HK.lock_for(k, d.id).is_empty(), "%s: lock for %s" % [k, d.id])
	print("key rooms: %s" % key_rooms)
	print("templates: %d %s" % [total, per_region])
	print("checks: %d" % checks)
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)


func _walk(n: Node) -> Array:
	var out := [n]
	for ch in n.get_children():
		out.append_array(_walk(ch))
	return out


func _rect_dist(q: Vector2, lo: Vector2, hi: Vector2) -> float:
	var dx := maxf(maxf(lo.x - q.x, 0.0), q.x - hi.x)
	var dy := maxf(maxf(lo.y - q.y, 0.0), q.y - hi.y)
	return sqrt(dx * dx + dy * dy)

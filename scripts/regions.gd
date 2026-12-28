extends RefCounted
const HourKeys := preload("res://scripts/hour_keys.gd")
## Regions and random rooms, the way Dead Cells builds its levels.
##
## The frame is fixed: the regions, the story rooms in each, and which story rooms a door joins
## (the LINKS). Every night, the night's seed decides which handmade room templates go between
## those story rooms and which hang off them as side rooms, the way Dead Cells fills each biome's
## concept graph from a pool of hand-built tiles. Templates live in scripts/rooms_<region>.gd.
##
## A template is a Dictionary:
##   id       unique snake_case id ("servants_passage")
##   name     what the reporter sees on arrival and on the map ("Servants' Passage")
##   region   "residence", "lab", "crypt", ...
##   tags     any of: corridor, combat, storage, dead_end, garden, safe
##   size     Vector2(x, z) in metres, at most 12 x 12
##   floor, wall, ceil, fixture   dressing keys for the room shell (see dressing.gd)
##   sockets  Array of Vector3: where a door can go, on a wall, 0.06 m inside it
##            (a 4 x 12 room's north end is Vector3(0, 0, -5.94)). 1 to 4 of them.
##   variants Array of String: the room's dressing layouts; one is drawn each night
##   build    name of a static func in the template's script:
##            func build_x(m: Node3D, room: Node3D, v: String, c: Dictionary) -> void
##            m is main.gd, room the shell (furniture goes in local space), v tonight's layout,
##            c the room's context: use m.tpl_mark(c, "a", local_pos) for item spots and
##            m.tpl_stand(c, local_pos, yaw) for where a resident can stand.
##
## Nothing here touches the scene: plan() returns data, so tests can check thousands of seeds.

const ORIGIN := Vector3(240, 0, 0)   # random rooms are built out here, clear of the story rooms
const STEP := 30.0
const PER_ROW := 8

## What each region asks of a night. fillers: how many random rooms in all; specials: side
## rooms every night must have (by tag), as Dead Cells places special tiles before the filler.
const REGIONS := {
	"residence": {"name": "The Residence", "fillers": [5, 8], "specials": ["garden", "safe", "storage"], "chain": 0.6, "row": 0,
		"locks": ["compline_records"]},
	"lab": {"name": "The Lab", "fillers": [3, 6], "specials": ["garden", "safe", "storage"], "chain": 0.7, "row": 1,
		"locks": ["compline_infirmary", "matins_cold"]},
	# The wellhead is in the Crypt every night: Lenore is heard there (Jaime, 12 Dec)
	"crypt": {"name": "The Crypt", "fillers": [4, 6], "specials": ["garden", "safe", "wellhead"], "chain": 0.7, "row": 2,
		"locks": ["matins_bell", "matins_ossuary", "lauds_chapel"]},
	# Outside, between the house's front door and the works' service door in the Lab Corridor
	"grounds": {"name": "The Grounds", "fillers": [6, 9], "specials": ["garden", "safe", "storage"], "chain": 0.8, "row": 3,
		"locks": ["vespers_works", "vespers_gatehouse", "lauds_tower"]},
}

## Who the region's random rooms hold: a resident of `kind` in a combat-tagged room on `chance`
## of nights, more often in corridors (where Resident Evil kept its crowds). threshold: how roused
## the compound must be before they turn, the same as their kind's story residents.
const ENEMIES := {
	"residence": {"kind": "member", "chance": 0.4, "corridor_bonus": 0.15, "threshold": 1,
		"turn": "He stops smiling.", "turn_she": "She stops smiling."},
	# Trial subjects sleep on gurneys in the ward; the works' own rooms have staff on the night shift
	"lab": {"kind": "nurse", "chance": 0.45, "corridor_bonus": 0.15, "threshold": 2,
		"turn": "\"You're not on the rota.\"", "turn_she": "\"It's time for your dose.\""},
	"grounds": {"kind": "member", "chance": 0.4, "corridor_bonus": 0.2, "threshold": 1,
		"turn": "He puts the rake down.", "turn_she": "She puts the rake down."},
	"crypt": {"kind": "worshipper", "chance": 0.5, "corridor_bonus": 0.15, "threshold": 2,
		"turn": "He stops counting.", "turn_she": "She stops counting."},
}

## The story rooms' doors that random rooms can go between. a and b are story rooms; side "a"
## is the door in room a. max: most random rooms in a row; needs: locks passed to get there.
const LINKS := [
	{"id": "foyer_hall", "region": "residence", "a": "Foyer", "b": "East Hallway", "max": 2, "needs": []},
	{"id": "foyer_welcome", "region": "residence", "a": "Foyer", "b": "Welcome Hall", "max": 2, "needs": []},
	{"id": "hall_dorm", "region": "residence", "a": "East Hallway", "b": "Dormitory", "max": 2, "needs": []},
	{"id": "welcome_chapel", "region": "residence", "a": "Welcome Hall", "b": "Chapel", "max": 2, "needs": []},
	{"id": "hall_records", "region": "residence", "a": "East Hallway", "b": "Records Room", "max": 1, "needs": ["door_records_open"]},
	{"id": "chapel_infirmary", "region": "residence", "a": "Chapel", "b": "Infirmary", "max": 1, "needs": ["door_infirmary_open"]},
	{"id": "infirmary_dorm", "region": "residence", "a": "Infirmary", "b": "Dormitory", "max": 1, "needs": ["door_infirmary_open"]},
	# Below: the lift from the Infirmary comes down into the Lab Corridor, and the lab's far door
	# opens on Cold Storage. The side rooms (Trial Ward, Monitor Room, Staff Lounge) stay on the
	# corridor, where the lab's own shuffle puts them.
	{"id": "lab_cold", "region": "lab", "a": "Lab Corridor", "b": "Cold Storage", "max": 2, "needs": ["door_infirmary_open", "lab"]},
	# The crypt: through the old oak door, down to the Ossuary, on to the Choir Nave. The Sanctum
	# door (the seals) stays where it is.
	{"id": "cold_ossuary", "region": "crypt", "a": "Cold Storage", "b": "Ossuary", "max": 1, "needs": ["door_infirmary_open", "lab", "door_crypt_open"]},
	{"id": "ossuary_choir", "region": "crypt", "a": "Ossuary", "b": "Choir Nave", "max": 2, "needs": ["door_infirmary_open", "lab", "door_crypt_open"]},
	# The Grounds: out through the Welcome Hall's front door (Vespers), and back in by the Lab
	# Corridor's service door (Compline, a key found out here). Always a few rooms long.
	{"id": "welcome_grounds", "region": "grounds", "a": "Welcome Hall", "b": "Lab Corridor", "min": 3, "max": 5,
		"needs": ["door_vespers_grounds"], "lock_a": "vespers_grounds", "lock_b": "compline_lab", "bow": 1.0},
]

const SPECIAL_TAGS := ["garden", "safe", "storage", "dead_end", "wellhead"]


## How far gone each story room is, 0 (dusted every morning) to 1 (nobody has kept it for years).
## In Jaime's words: "The rooms should be rundown deeper into the mansion". What visitors see is
## well kept; wear creeps in behind it, and below the house nobody pretends any more.
const DECAY := {
	"Foyer": 0.0, "Welcome Hall": 0.0, "East Hallway": 0.30, "Chapel": 0.35, "Records Room": 0.42,
	"Dormitory": 0.52, "Infirmary": 0.68, "Basement Stairs": 0.72, "Lab Corridor": 0.75, "Staff Lounge": 0.78,
	"Monitor Room": 0.80, "Trial Ward": 0.85, "Bath Hall": 0.88, "Cold Storage": 0.90, "Ossuary": 0.95, "Choir Nave": 1.0, "Ashgrove's Sanctum": 1.0,
}
const OUTSIDE := 0.35   # weather gets at the grounds however well the house is kept

## Dressings that show a room gone wrong, and what the same room looks like while it's still kept.
const TIDY := {"searched": "tidy", "spilled": "folded", "ransacked": "kept", "toppled": "lamplit", "smashed": "lit_case",
	"flooded": "hung", "cluttered": "swept", "picked_over": "stocked", "emptied": "hung", "unpicked": "stitched",
	"abandoned": "recital", "sheeted": "lit", "cleared": "laid", "dark": "lit"}
const KEPT := 0.28      # below this a room is one of the front rooms


## Writes "decay" on every room of a plan, by where it sits tonight: a room between two story rooms
## is as worn as that far along the way, and a side room a little worse than the one it opens off.
static func wear_in(plan: Dictionary) -> void:
	var rooms: Array = plan.rooms
	for i in rooms.size():
		var r: Dictionary = rooms[i]
		if r.link != "":
			var l: Dictionary = _link(r.link)
			var chain := rooms.filter(func(x) -> bool: return x.link == r.link)
			r["decay"] = lerpf(DECAY[l.a], DECAY[l.b], float(chain.find(r) + 1) / float(chain.size() + 1))
	for step in rooms.size():   # side rooms can hang off side rooms
		for r: Dictionary in rooms:
			if not r.has("decay") and r.parent >= 0 and rooms[r.parent].has("decay"):
				r["decay"] = minf(1.0, float(rooms[r.parent].decay) + 0.1)
	for r: Dictionary in rooms:
		r["decay"] = maxf(float(r.get("decay", 1.0)), OUTSIDE if r.tpl.region == "grounds" else 0.0)


## The dressing a room gets: a front room never draws the one where it has been turned over.
static func tidy(variant: String, variants: Array, decay: float) -> String:
	var better: String = TIDY.get(variant, variant)
	return better if decay < KEPT and variants.has(better) else variant


static func links_in(region: String) -> Array:
	return LINKS.filter(func(l) -> bool: return l.region == region)


## Tonight's random rooms for one region.
## Returns {"rooms": [room], "wires": [[end, end]]}, where a room is
##   {"tpl": template, "name", "center": Vector3, "needs": Array, "used": {socket index: true},
##    "parent": room index or -1, "link": link id or ""}
## and an end is {"link": id, "side": "a"/"b"} for a story room's door, or {"room": i, "socket": k}.
## Every link in the region ends up as one wire or a chain of wires through random rooms.
static func plan(rng: RandomNumberGenerator, templates: Array, region: String) -> Dictionary:
	var spec: Dictionary = REGIONS[region]
	var pool: Array = templates.filter(func(t) -> bool: return t.region == region)
	_shuffle(rng, pool)
	var rooms: Array = []
	var wires: Array = []
	var total: int = rng.randi_range(int(spec.fillers[0]), int(spec.fillers[1]))
	var specials: Array = (spec.specials as Array).filter(func(tag) -> bool:
		return pool.any(func(t) -> bool: return (t.tags as Array).has(tag)))
	var take := func(ok: Callable):
		for i in pool.size():
			if ok.call(pool[i]):
				return pool.pop_at(i)
		return null
	var add_room := func(t: Dictionary, needs: Array, parent: int, link: String) -> int:
		var i := rooms.size()
		var row: int = int(spec.row) * 2 + int(i / PER_ROW)
		rooms.append({"tpl": t, "name": t.name, "center": ORIGIN + Vector3((i % PER_ROW) * STEP, 0, row * STEP),
			"needs": needs.duplicate(), "used": {}, "parent": parent, "link": link})
		return i
	var passable := func(t) -> bool:
		var tags: Array = t.tags
		return (t.sockets as Array).size() >= 2 and not tags.any(func(x) -> bool: return x in ["garden", "safe", "dead_end"])

	# 1. Chains: random rooms in a row between two story rooms' doors.
	var links := links_in(region)
	var budget: int = maxi(total - specials.size(), 1)
	var lengths := {}
	var order := links.duplicate()
	_shuffle(rng, order)
	for l in order:
		var n := 0
		while n < int(l.max) and (n < int(l.get("min", 0)) or (budget > 0 and rng.randf() < float(spec.chain))):
			n += 1
			budget -= 1
		lengths[l.id] = n
	if lengths.values().max() == 0 and not specials.is_empty():
		lengths[links[0].id] = 1   # side rooms need somewhere to hang from
	for l in links:
		var prev: Dictionary = {"link": l.id, "side": "a"}
		for k in int(lengths[l.id]):
			var t = take.call(passable)
			if t == null:
				break
			var i: int = add_room.call(t, l.needs, -1, l.id)
			var pair := _far_pair(rng, t.sockets)
			rooms[i].used[pair[0]] = true
			rooms[i].used[pair[1]] = true
			var w := [prev, {"room": i, "socket": pair[0]}]
			if k == 0 and l.has("lock_a"):
				w.append({"door": l.lock_a, "at": 1})   # the random room's door back to story room a
			wires.append(w)
			prev = {"room": i, "socket": pair[1]}
		var last := [prev, {"link": l.id, "side": "b"}]
		if prev.has("room") and l.has("lock_b"):
			last.append({"door": l.lock_b, "at": 0})   # the random room's door on to story room b
		wires.append(last)

	# 2. Special side rooms, then 3. the rest, each behind a free door of a room already placed.
	var attach := func(t: Dictionary, lock: String) -> bool:
		var free := []
		for i in rooms.size():
			var socks: Array = rooms[i].tpl.sockets
			if socks.size() < 2 and rooms[i].parent >= 0:
				continue   # a dead end leads nowhere else
			for k in socks.size():
				if not rooms[i].used.has(k):
					free.append([i, k])
		if free.is_empty():
			return false
		var at: Array = free[rng.randi_range(0, free.size() - 1)]
		var needs: Array = (rooms[at[0]].needs as Array).duplicate()
		if lock != "":
			needs.append(door_flag(lock))
		var j: int = add_room.call(t, needs, at[0], "")
		var k := rng.randi_range(0, (t.sockets as Array).size() - 1)
		rooms[at[0]].used[at[1]] = true
		rooms[j].used[k] = true
		var w := [{"room": at[0], "socket": at[1]}, {"room": j, "socket": k}]
		if lock != "":
			w.append({"door": lock, "at": 0})   # an hour key's door, on the way into this room
		wires.append(w)
		return true
	var free_count := func() -> int:
		var n := 0
		for i in rooms.size():
			if (rooms[i].tpl.sockets as Array).size() < 2 and rooms[i].parent >= 0:
				continue
			n += (rooms[i].tpl.sockets as Array).size() - rooms[i].used.size()
		return n
	# When every door is taken, add one more room to the end of a chain, just before its
	# story door; one with three or more doors leaves a door free for a side room.
	var splice := func() -> bool:
		var t = take.call(func(x) -> bool: return passable.call(x) and (x.sockets as Array).size() >= 3)
		if t == null:
			return false
		var by_len := links.duplicate()
		_shuffle(rng, by_len)
		by_len.sort_custom(func(x, y) -> bool:
			return rooms.filter(func(r) -> bool: return r.link == x.id).size() < rooms.filter(func(r) -> bool: return r.link == y.id).size())
		var l: Dictionary = by_len[0]
		for w in wires:
			if w[1].has("link") and w[1].link == l.id and w[1].side == "b":
				var i: int = add_room.call(t, l.needs, -1, l.id)
				var pair := _far_pair(rng, t.sockets)
				rooms[i].used[pair[0]] = true
				rooms[i].used[pair[1]] = true
				var end: Dictionary = w[1]
				w[1] = {"room": i, "socket": pair[0]}
				var tail := [{"room": i, "socket": pair[1]}, end]
				if w.size() > 2:
					tail.append(w.pop_back())   # the lock stays on the door next to the story room
				wires.append(tail)
				return true
		pool.append(t)
		return false
	for tag in specials:
		var t = take.call(func(x) -> bool: return (x.tags as Array).has(tag))
		if t == null:
			continue
		if free_count.call() == 0:
			splice.call()
		if not attach.call(t, ""):
			pool.append(t)
	var locks_left: Array = (spec.get("locks", []) as Array).duplicate()
	while rooms.size() < total and not pool.is_empty():
		# Keep a door free while more rooms are still to come: no dead end on the last free door.
		var need_more: bool = total - rooms.size() > 1
		var free: int = free_count.call()
		if free == 0:
			if not splice.call():
				break
			continue
		var pick := 0
		if need_more and free == 1:
			pick = -1
			for i in pool.size():
				if (pool[i].sockets as Array).size() >= 2:
					pick = i
					break
			if pick < 0:
				pick = 0
		# The region's hour-key doors go on the first side rooms after the special ones
		var lock: String = locks_left.pop_front() if not locks_left.is_empty() else ""
		if not attach.call(pool.pop_at(pick), lock):
			break
	# Hour-key doors still to place go on side rooms already there (not the garden or the safe
	# room: nobody should need a key to heal or save), or on one more side room if none will do.
	for lock in locks_left:
		var ok := []
		for w in wires:
			if w.size() > 2 or not (w[0].has("room") and w[1].has("room")):
				continue
			var j: int = w[1].room
			if rooms[j].parent == w[0].room and not (rooms[j].tpl.tags as Array).any(func(x) -> bool: return x in ["garden", "safe"]):
				ok.append(w)
		if not ok.is_empty():
			var w: Array = ok[rng.randi_range(0, ok.size() - 1)]
			w.append({"door": lock, "at": 0})
			var flag := door_flag(lock)
			for j in rooms.size():
				var up := j
				while up >= 0 and up != w[1].room:
					up = rooms[up].parent
				if up == w[1].room and not (rooms[j].needs as Array).has(flag):
					rooms[j].needs.append(flag)
		elif free_count.call() > 0 or splice.call():
			var t = take.call(func(x) -> bool: return not (x.tags as Array).any(func(y) -> bool: return y in ["garden", "safe"]))
			if t != null:
				attach.call(t, lock)
	return {"rooms": rooms, "wires": wires}


## Two sockets far apart, in a random order: a way in and a way out.
static func _far_pair(rng: RandomNumberGenerator, sockets: Array) -> Array:
	var best := [0, 1]
	var best_d := -1.0
	for a in sockets.size():
		for b in range(a + 1, sockets.size()):
			var d: float = (sockets[a] as Vector3).distance_to(sockets[b]) + rng.randf() * 2.0
			if d > best_d:
				best_d = d
				best = [a, b]
	if rng.randf() < 0.5:
		best.reverse()
	return best


static func _shuffle(rng: RandomNumberGenerator, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


## Checks a plan the way a player would walk it: every story room of the region and every random
## room can be reached from `start` once the locks in `open` are open. Returns the rooms missed.
static func unreachable(p: Dictionary, region: String, start: String, open: Array) -> Array:
	var adj := {}
	var node := func(e: Dictionary) -> String:
		if e.has("link"):
			var l: Dictionary = _link(e.link)
			return l[e.side]
		return "#%d" % e.room
	var add := func(a: String, b: String) -> void:
		if not adj.has(a): adj[a] = []
		if not adj.has(b): adj[b] = []
		adj[a].append(b)
		adj[b].append(a)
	for w in p.wires:
		var e0: Dictionary = w[0]
		var e1: Dictionary = w[1]
		# A wire inside a locked link is passable only once its locks are open
		var lid := ""
		if e0.has("link"): lid = e0.link
		elif e1.has("link"): lid = e1.link
		elif p.rooms[e0.room].link != "": lid = p.rooms[e0.room].link
		if lid != "" and not (_link(lid).needs as Array).all(func(f) -> bool: return open.has(f)):
			continue
		if w.size() > 2 and not open.has(door_flag(w[2].door)):
			continue   # an hour key's door
		add.call(node.call(e0), node.call(e1))
	var seen := {start: true}
	var todo := [start]
	while not todo.is_empty():
		var n: String = todo.pop_back()
		for m in adj.get(n, []):
			if not seen.has(m):
				seen[m] = true
				todo.append(m)
	var want := []
	for l in links_in(region):
		for s in ["a", "b"]:
			if not want.has(l[s]): want.append(l[s])
	for i in p.rooms.size():
		want.append("#%d" % i)
	return want.filter(func(n) -> bool: return not seen.has(n))


## The flag an hour key's door sets once opened (hour_keys.gd).
static func door_flag(door_id: String) -> String:
	for k in HourKeys.KEYS:
		for d in HourKeys.KEYS[k].opens:
			if d.id == door_id:
				return d.flag
	return ""


## The hour key that opens a door (hour_keys.gd).
static func door_key(door_id: String) -> String:
	for k in HourKeys.KEYS:
		for d in HourKeys.KEYS[k].opens:
			if d.id == door_id:
				return k
	return ""


## Every flag a region's doors and links need, for tests and the solver: all locks open.
static func all_locks(p: Dictionary, region: String) -> Array:
	var out := []
	for l in links_in(region):
		for f in l.needs:
			if not out.has(f): out.append(f)
	for w in p.wires:
		if w.size() > 2 and not out.has(door_flag(w[2].door)):
			out.append(door_flag(w[2].door))
	return out


static func _link(id: String) -> Dictionary:
	for l in LINKS:
		if l.id == id:
			return l
	return {}

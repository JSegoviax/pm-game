extends SceneTree
## Headless test: every random room has something in it (scripts/room_finds.gd).
## Jaime, Dec 19: the Burial Niche Gallery "required a key to get into but there is nothing here
## for the player to discover, experience, unlock, or push the game or story forward."
##   1. Every find belongs to a room that exists, sits on a spot that room lays, and its pages fit.
##   2. On many nights, every random room holds something besides its doors, and a find is placed
##      for every room that has one.
##   3. A room behind an hour key's side door always has a cache to pick up, and the first one for
##      each hour holds that hour's page of the Book of Hours.
##   4. Reading a find: an item is left to pick up, a scare brings a resident out already turned,
##      a clue names tonight's answer; it's remembered, and a second read gives nothing more.
## Run: godot --headless --path . -s tests/test_room_finds.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func ticks(n: int) -> void:
	for i in n: await process_frame

# room_finds.gd uses GameState, so it is loaded once the game's singletons exist
var FINDS
const KITS := [preload("res://scripts/rooms_residence.gd"), preload("res://scripts/rooms_residence_2.gd"),
	preload("res://scripts/rooms_grounds.gd"), preload("res://scripts/rooms_lab.gd"), preload("res://scripts/rooms_lab_2.gd"),
	preload("res://scripts/rooms_crypt.gd")]
const NIGHTS := 16

var gs

func night(seed: int) -> Node:
	gs.reset_all(); gs.tutorial_seen = true
	gs.force_seed = seed
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(3)
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
		r.process_mode = Node.PROCESS_MODE_DISABLED
	if main.keeper:
		main.keeper.process_mode = Node.PROCESS_MODE_DISABLED
	return main

func things_in(main, room: String) -> Array:
	var box: AABB = (main._bounds[room] as AABB).grow(0.3)
	var doors: Array = main.doors.map(func(d) -> Vector3: return d.pos)
	var out := []
	for e in main.interactables:
		var p: Vector3 = e.pos.call()
		if not box.has_point(p) or e.has("look"):   # a picture to look at isn't a find
			continue
		if doors.any(func(q) -> bool: return (q as Vector3).distance_to(p) < 0.05):
			continue
		out.append(e)
	return out

func _initialize() -> void:
	gs = root.get_node("GameState")
	FINDS = load("res://scripts/room_finds.gd")
	# 1. The data
	var ids := {}
	for k in KITS:
		for t in k.TEMPLATES:
			ids[t.id] = t
	var bad := []
	for id in FINDS.FINDS:
		var f: Dictionary = FINDS.FINDS[id]
		if not ids.has(id):
			bad.append("%s: no such room" % id)
			continue
		for k in ["at", "prompt", "pages"]:
			if not f.has(k): bad.append("%s: no %s" % [id, k])
		for p in f.pages:
			if str(p).length() > 430: bad.append("%s: a page of %d characters" % [id, str(p).length()])
		if (f.at as Array).any(func(s) -> bool: return str(s) == "key"):
			bad.append("%s: sits on a key spot" % id)
		var then: Dictionary = f.get("then", {})
		if then.has("item") and not gs.ITEMS.has(then.item):
			bad.append("%s: no item %s" % [id, then.item])
		if ids.has(id) and ("safe" in ids[id].tags):
			bad.append("%s: a safe room has a find" % id)
	check(bad.is_empty(), "%d finds: each in a room that exists, with a prompt and pages that fit %s" % [FINDS.FINDS.size(), bad])
	var pages_ok: bool = ["hours_vespers", "hours_compline", "hours_matins", "hours_lauds"].all(func(i) -> bool:
		return load("res://scripts/lore.gd").FILES.has(i))
	check(pages_ok, "the Book of Hours has a page for each hour key")

	# 2 and 3. Many nights
	var empty := []
	var unplaced := []
	var no_cache := []
	var no_page := []
	var no_story := []
	var keyed_seen := 0
	var rooms_seen := 0
	var finds_seen := 0
	for n in NIGHTS:
		var main = await night(5000 + n * 104729)
		for name_ in main.random_rooms:
			var info: Dictionary = main.random_rooms[name_]
			rooms_seen += 1
			var things := things_in(main, name_)
			if things.is_empty():
				empty.append("%s (night %d)" % [name_, n])
			if FINDS.FINDS.has(info.id):
				if main.finds.placed.has(info.id):
					finds_seen += 1
				else:
					unplaced.append("%s (night %d)" % [name_, n])
		var hours := {}
		for name_ in main.finds.keyed:
			keyed_seen += 1
			var hour: String = main.finds.keyed[name_]
			hours[hour] = true
			var cached: bool = things_in(main, name_).any(func(e) -> bool: return e.has("item"))
			if not cached:
				no_cache.append("%s (night %d)" % [name_, n])
			# Jaime: every room behind a key holds story, evidence, an important item or new lore,
			# not only supplies
			var story: bool = things_in(main, name_).any(func(e) -> bool:
				return not e.has("item") or not ["rounds", "shells", "bandages", "lamp_oil", "iodine", "friction_tape"].has(e.item))
			if not story:
				no_story.append("%s (night %d)" % [name_, n])
		for hour in hours:
			var id: String = FINDS.PAGES[hour]
			var room: String = main.lore.info(id).get("room", "")
			if not main.finds.keyed.has(room) or not main.lore.placed.has(id):
				no_page.append("%s (night %d)" % [hour, n])
		main.queue_free()
		await ticks(2)
	check(empty.is_empty(), "%d random rooms over %d nights: every one holds something besides its doors %s" % [rooms_seen, NIGHTS, empty.slice(0, 8)])
	check(unplaced.is_empty() and finds_seen > NIGHTS * 10, "every room with a find has it placed (%d placed) %s" % [finds_seen, unplaced.slice(0, 8)])
	check(no_cache.is_empty() and keyed_seen > NIGHTS, "every room behind an hour key's side door has something to pick up (%d rooms) %s" % [keyed_seen, no_cache.slice(0, 8)])
	check(no_story.is_empty(), "every room behind a key holds a piece of the story, not only supplies %s" % [no_story.slice(0, 8)])
	check(no_page.is_empty(), "each hour's Book of Hours page lies in a room behind that hour's door %s" % [no_page.slice(0, 8)])

	# 4. Reading finds: an item, a scare, a clue
	var main = await night(5000)
	var hud = main.hud
	var read := func(id: String) -> void:
		var e: Dictionary = main.finds.placed[id].entry
		main.player.global_position = main.finds.placed[id].pos + Vector3(0, 0, 0.5)
		e.action.call()
		for i in 8:
			await ticks(3)
			if not main._busy:
				break
			hud._picked.emit(0)
		await ticks(4)
	var kinds := {}
	for id in main.finds.placed:
		var then: Dictionary = FINDS.FINDS[id].get("then", {})
		for k in ["item", "scare", "clue"]:
			if then.has(k) and not kinds.has(k):
				kinds[k] = id
	check(kinds.has("item") and kinds.has("scare") and kinds.has("clue"), "tonight has finds of each kind %s" % kinds)
	if kinds.has("item"):
		var id: String = kinds.item
		var before: int = main.interactables.size()
		await read.call(id)
		var item: String = FINDS.FINDS[id].then.item
		var left: bool = main.interactables.any(func(e) -> bool: return e.get("item", "") == item and (e.pos.call() as Vector3).distance_to(main.finds.placed[id].pos) < 0.1)
		check(left and main.interactables.size() == before + 1, "reading %s leaves %s to pick up" % [id, item])
		check(gs.flags.get("finds", []).has(id), "and the compound remembers it was found")
		var here: Vector3 = main.finds.placed[id].pos
		var prompts: Array = main.interactables.filter(func(e) -> bool:
			return Vector2(e.pos.call().x - here.x, e.pos.call().z - here.z).length() < 0.1).map(func(e) -> String: return str(e.prompt.call()))
		check(prompts.has("Pick up") and not prompts.has(FINDS.FINDS[id].prompt), "standing there, the prompt is to pick it up %s" % [prompts])
		await read.call(id)
		check(main.interactables.size() == before + 1, "reading it again gives nothing more")
	if kinds.has("scare"):
		var id: String = kinds.scare
		var before: int = main.residents.size()
		await read.call(id)
		var r = main.residents[-1] if main.residents.size() > before else null
		check(r != null and str(r.resident_id) == "find_" + id, "reading %s brings someone out of it" % id)
	if kinds.has("clue"):
		var id: String = kinds.clue
		var words := ""
		for p in FINDS.FINDS[id].pages:
			words += main.finds.text(id, str(p))
		check(not words.contains("{") and words.length() > 40, "%s's clue is filled in with tonight's answer: %s" % [id, words.right(90)])
	# Every clue fills in on this night
	var unfilled := []
	for id in FINDS.FINDS:
		for p in FINDS.FINDS[id].pages:
			if main.finds.text(id, str(p)).contains("{"):
				unfilled.append(id)
	check(unfilled.is_empty(), "every find's words fill in %s" % unfilled)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

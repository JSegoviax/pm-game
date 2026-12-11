extends Node
## Files: letters, diaries, logs and notices left around the compound. They tell its story,
## and many of them point at something useful: a key, a puzzle's answer, a way past a resident.
##
## Reading one takes it: it goes in the Files folder on the item screen, where it can be read
## again. Files take no item slot. The two papers a reporter arrives with are always there.
##
## Saving is only on the typewriter, and files follow that rule: what you read tonight is
## yours until the night ends. Copies go down the line with the next thing you type at a
## typewriter or the telex, and every reporter after that starts with them in the folder.
##
## Each file says where it lies (a room's name). A file whose room isn't built tonight waits
## until it is, so files for new rooms can be written before the rooms are. Spots are drawn
## from tonight's seed (stream "lore"), so a paused night comes back the same.
##
## To add a file: add an entry to FILES. Keys:
##   title  what it's called in the folder
##   by     who wrote it, as the folder shows it
##   date   when, as the folder shows it ("Tonight" for something written tonight)
##   room   where it's found ("start" for the papers a reporter arrives with)
##   text   the words. Blank lines separate paragraphs; a page breaks between paragraphs.
##          "{reporter}" becomes tonight's reporter number.
##   at     optional [x, y, z] relative to the room's centre, for a file with a set place
##   when   optional: "later" (only from the second reporter on), "fresh" (written anew
##          every night: always placed, never carried over), "fresh_later" (both)
## Blanks filled in by text(): {reporter}, {lost_line}, {observer}, {notebook}, {last_by},
## {gate} and {roll}, each written from what has really happened so far.
## Other scripts can also add files at run time with add_file(), or place one with place().

const D := preload("res://scripts/dressing.gd")

const PAGE := 430           # most characters on one page (fits the reader at 320x240)
const DOOR_CLEAR := 1.8     # keep files out of doorways
const THING_CLEAR := 1.1    # and off other things you can use
const FILE_CLEAR := 1.2     # and apart from each other

const FILES := {
	# ------------------------------------------------------------ what a reporter arrives with
	"nell_letter": {
		"title": "Letter to the city desk", "by": "Nell Garrow", "date": "October 19, 1993", "room": "start",
		"text": "To whoever reads the mail at the Courier,\n\nMy brother Tom went up to the Fellowship of the Quiet Hour in August. He answered a notice for paid volunteers: forty dollars a week to sleep at their compound and take a tonic. He wrote every Sunday. The last letter came on September 5. Since then, nothing.\n\nI drove up. A man at the gate told me Tom had \"gone on retreat\" and that retreats do not take visitors. He would not say for how long. He smiled the whole time.\n\nThe police say a grown man is allowed to join a church. I know that. But Tom has never gone a week without writing to me, not since our mother died.\n\nI have heard the Courier sent someone up there years ago and never ran the story. I am asking you to send someone again. Please. Someone who will look in the cellars.\n\nNell Garrow, Lisle",
	},
	"assignment": {
		"title": "Assignment sheet", "by": "Frank Dunleavy, city editor", "date": "Tonight", "room": "start",
		"text": "REPORTER #{reporter}\n\nThe Fellowship of the Quiet Hour, up the Lisle road. They are letting the press in tonight for their \"open evening\". Find out what happened to Thomas Garrow. Find out what Perennial Biosciences is doing up there. Find out who pays for it.\n\nThere is a teleprinter line into the compound. The church leased it from the phone company in the fifties, and it still runs straight to our wire room. Any typewriter wired to it sends what you type. Use it. Type up what you find as you find it. Anything you are still carrying when you go missing goes missing with you.\n\n{lost_line}Don't eat anything. Don't drink anything. Come back.\n\nF.D.",
	},

	# ------------------------------------------------------------ Foyer
	"visitor_rules": {
		"title": "Rules for visitors", "by": "The Fellowship of the Quiet Hour", "date": "Printed 1972", "room": "Foyer",
		"text": "WELCOME, GUEST. While you are with us:\n\n1. Walk. Nobody here is in a hurry.\n2. Do not wind any clock. Our clocks are kept as they are by the Founder's wish.\n3. At the Quiet Hour, eight minutes before midnight, stop where you are and be still.\n4. Doors with a red lamp are closed for a reason. A brother will open them if you are meant to go through.\n5. Our sleepers are resting. Do not wake them.\n6. You may write down anything you like. We have nothing to hide.\n\nWe hope you will stay.",
	},
	"desk_log": {
		"title": "Front desk log", "by": "Brother Leonard Ames", "date": "Tonight", "room": "Foyer",
		"text": "11:30. Choir dismissed to the nave. Lamps lit in the hall.\n\n11:41. Word from the Sanctum. The Founder says let the press in. \"Let them walk where they like. Let them see how we live.\" I said that is what we said last time. He did not answer.\n\n11:44. Took the records key off the front desk and left it somewhere in the house. If they want the files, let them look for them.\n\n11:49. Rang down to the warden. He is awake. He is always awake when the Founder speaks.\n\n11:51. Car on the road.",
	},

	# ------------------------------------------------------------ East Hallway
	"june_1": {
		"title": "June's diary, first page", "by": "Sister June Hadley", "date": "September 12, 1993", "room": "East Hallway",
		"text": "Eleven years in the Fellowship and I have never kept a diary. Brother Ames says a diary is a door left open. Maybe that is why I want one.\n\nThe new volunteers are sleeping too long. Thomas Garrow, the tall one from Lisle, used to be up before the bell. Now Sister Kell has to shake him for his cup.\n\nTom gave me a letter for his sister and asked me to post it in town. I did. If Brother Ames asks, I did not.\n\nI have started writing the cabinet number in the back of my pocket diary, because I can never remember it and Ames will not say it twice.",
	},
	"door_lamps": {
		"title": "Warden's chit about the lamps", "by": "A. Tate, warden", "date": "1958", "room": "East Hallway",
		"text": "BROTHERS. A red lamp over a door means I have locked it. A green lamp means you may pass.\n\nI keep every key. If you need a door opened, ask me, and I will decide.\n\nIf you find a key that is not on my ring, it is still mine. Leave it where it is.\n\nDo not run in the halls. I can hear you.\n\nA.T.",
	},

	# ------------------------------------------------------------ Records Room
	"line_card": {
		"title": "Teleprinter line card", "by": "Lisle Telephone Co.", "date": "1952", "room": "Records Room",
		"text": "LEASED LINE 14. Subscriber: Fellowship of the Quiet Hour. Terminates: Lisle Courier wire room, Front Street.\n\nThis line is open at all hours. Any machine wired to it transmits as it is typed. There is no need to dial.\n\nNote in pencil, later: The Founder wanted a line for his sermons, so the Courier could print them every Sunday. They printed four. After that the Courier stopped printing and he stopped sending. The line was never cut.",
	},
	"warden_rule": {
		"title": "The warden's rule", "by": "Silas Ashgrove", "date": "1936", "room": "Records Room",
		"text": "To Absalom, who keeps my house:\n\nYou may go where you like in it but three kinds of rooms. You will not go where I keep my Word: the rooms with the writing machines, where my sermons go out to the world. You will not go into the Sanctum unless I call you. You will not go down into the water.\n\nAnyone who reaches a room where the Word is written is my guest until they leave it. Wait outside. You are good at waiting.\n\nS.A.",
	},

}

var main: Node3D
var placed := {}             # file id -> {node, entry}: the files lying in the world tonight
var _extra := {}             # files added at run time


# ---------------------------------------------------------------- the folder

## Every file, including those added at run time.
func all_files() -> Dictionary:
	if _extra.is_empty():
		return FILES
	var out := FILES.duplicate()
	out.merge(_extra, true)
	return out


## Adds a file at run time (another system's documents, for example). Same keys as FILES.
func add_file(id: String, def: Dictionary) -> void:
	_extra[id] = def


func info(id: String) -> Dictionary:
	return all_files().get(id, {})


## The files in the folder, in the order they were found: what a reporter arrives with,
## then copies the office already has, then tonight's.
func folder() -> Array:
	var out := []
	var files := all_files()
	for id in files:
		if files[id].room == "start":
			out.append(id)
	for id in GameState.meta.get("files", []) + GameState.flags.get("files", []):
		if files.has(id) and not out.has(id):
			out.append(id)
	return out


func has_file(id: String) -> bool:
	return folder().has(id)


## Files found tonight that the office doesn't have a copy of yet.
func unsent() -> Array:
	var have: Array = GameState.meta.get("files", [])
	return GameState.flags.get("files", []).filter(func(id) -> bool:
		return not have.has(id) and not str(info(id).get("when", "")).begins_with("fresh"))


## Sends copies of tonight's files down the line. Called whenever a typewriter is used.
func send_copies() -> int:
	var ids := unsent()
	if ids.is_empty():
		return 0
	if not GameState.meta.has("files"):
		GameState.meta["files"] = []
	GameState.meta.files.append_array(ids)
	GameState.save_meta()
	GameState.log_event("files_sent", {"ids": ids})
	return ids.size()


## A file's words, with tonight's details filled in.
func text(id: String) -> String:
	var t := str(info(id).get("text", ""))
	t = t.replace("{reporter}", str(int(GameState.meta.reporter)))
	t = t.replace("{lost_line}", _lost_line())
	for k in ["observer", "notebook", "last_by", "gate", "roll"]:
		if t.contains("{%s}" % k):
			t = t.replace("{%s}" % k, call("_" + k))
	return t


func _last() -> Dictionary:
	var h: Array = GameState.meta.history
	return h[-1] if not h.is_empty() else {}


func _last_by() -> String:
	var l := _last()
	return "Reporter #%d" % int(l.reporter) if l.has("reporter") else "A reporter"


## The notebook the last reporter left behind, from what really happened to them.
func _notebook() -> String:
	var l := _last()
	if l.is_empty():
		return "The pages are blank."
	var out := ["REPORTER #%d. Notes, in a hurry." % int(l.reporter)]
	var rooms: Array = l.get("rooms", [])
	if not rooms.is_empty():
		out.append("Got as far as: " + ", ".join(rooms.slice(maxi(0, rooms.size() - 4))) + ".")
	var sent: Array = l.get("sent", [])
	out.append(("Sent home: " + ", ".join(sent) + ".") if not sent.is_empty() else "Haven't sent anything yet. Have to find a typewriter.")
	var lost: Array = l.get("lost", [])
	if not lost.is_empty():
		out.append("Still carrying, not sent: " + ", ".join(lost) + ". If you're reading this, they're gone. Find them again.")
	var cause := str(l.get("cause", ""))
	if cause.begins_with("caught in "):
		out.append("Something is following me through the doors. Keys. I can hear keys. " + cause.substr(10) + " next. Don't stay in one place.")
	elif cause.contains("kept"):
		out.append("He talked to me for a long time. He was kind. I think I said yes.")
	else:
		out.append("I'm getting out. If you find this, I didn't need it.")
	return "\n\n".join(out)


## What the Observer has written tonight. He has watched every reporter.
func _observer() -> String:
	var n := int(GameState.meta.reporter)
	var out := ["11:51. Car on the Lisle road. Number %d, by the Courier's count. Mine too." % n]
	var h: Array = GameState.meta.history
	for e in h.slice(maxi(0, h.size() - 3)):
		var rooms: Array = e.get("rooms", [])
		var far := str(rooms[-1]) if not rooms.is_empty() else "the foyer"
		out.append("Number %d got as far as %s. %s" % [int(e.reporter), far, "They are still here." if str(e.get("cause", "")).begins_with("caught") or str(e.get("cause", "")).contains("kept") else "They got out. The Founder was pleased anyway."])
	out.append("11:52. In the foyer. Ames lets them in, as told.")
	out.append("The iron key is on my desk, where the Founder says to leave it. He wants them to come down.")
	return "\n\n".join(out)


## The gate book: everyone who came up the road from the Courier.
func _gate() -> String:
	var out := ["VISITORS AT THE GATE.", "April 9, 1964. W. Penn, Lisle Courier. In: 11:52 P.M. Out: (blank)"]
	for e in GameState.meta.history:
		var gone := str(e.get("cause", "")).begins_with("caught") or str(e.get("cause", "")).contains("kept")
		out.append("Reporter #%d, Lisle Courier. In: 11:52 P.M. Out: %s" % [int(e.reporter), "(blank)" if gone else "before dawn"])
	out.append("Reporter #%d, Lisle Courier. In: 11:52 P.M. Out:" % int(GameState.meta.reporter))
	return "\n".join(out)


## The roll of the Kept, which grows.
func _roll() -> String:
	var out := ["THOSE WHO ARE KEPT.", "The first eight, 1931 to 1958.", "Walter Penn, 1964.", "Thomas Garrow, 1993.", "June Hadley, 1993."]
	for e in GameState.meta.history:
		var cause := str(e.get("cause", ""))
		if cause.begins_with("caught") or cause.contains("kept"):
			out.append("Reporter #%d, 1993." % int(e.reporter))
	out.append("Room is left below for more.")
	return "\n".join(out)


func _lost_line() -> String:
	var n := int(GameState.meta.reporter)
	if n <= 1:
		return ""
	return "You are the %s we have sent. The others did not come back. Read what they sent before you go in. " % _ordinal(n)


static func _ordinal(n: int) -> String:
	var words := ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
	if n < words.size():
		return words[n]
	var suffix := "th"
	if n % 100 < 11 or n % 100 > 13:
		suffix = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return str(n) + suffix


## A file's words cut into pages that fit the reader. Pages break between paragraphs where
## they can, and between sentences when a paragraph is too long for one page.
static func paginate(t: String, limit := PAGE) -> Array:
	var pieces := []
	for para in t.split("\n\n", false):
		if para.length() <= limit:
			pieces.append(para)
			continue
		var cur := ""
		for s in _sentences(para):
			if cur != "" and cur.length() + 1 + s.length() > limit:
				pieces.append(cur)
				cur = ""
			cur = s if cur == "" else cur + " " + s
		if cur != "":
			pieces.append(cur)
	var pages := []
	var page := ""
	for p in pieces:
		if page != "" and page.length() + 2 + p.length() > limit:
			pages.append(page)
			page = ""
		page = p if page == "" else page + "\n\n" + p
	if page != "":
		pages.append(page)
	return pages


static func _sentences(para: String) -> Array:
	var out := []
	var cur := ""
	for i in para.length():
		cur += para[i]
		if para[i] in [".", "!", "?"] and (i + 1 >= para.length() or para[i + 1] == " "):
			out.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out


func pages(id: String) -> Array:
	return paginate(text(id))


## The line under a file's title: who wrote it and when.
func byline(id: String) -> String:
	var f := info(id)
	return "%s, %s" % [f.get("by", "Unknown"), f.get("date", "undated")]


# ---------------------------------------------------------------- in the world

## Lays tonight's files in the rooms that exist. Call after the other pickups are placed.
func spawn() -> void:
	# Spots are found by casting rays at the floor, so the rooms' shapes must be in the
	# physics world first (when every room's cameras come from the cache, nothing has waited)
	await main.get_tree().physics_frame
	await main.get_tree().physics_frame
	var r := GameState.rng("lore")
	var taken: Array = GameState.flags.get("files", [])
	var have: Array = GameState.meta.get("files", [])
	var files := all_files()
	var spots_by_room := {}
	var used := []
	for id in files:
		var f: Dictionary = files[id]
		var room: String = f.room
		if room == "start" or not main._bounds.has(room):
			continue
		var when: String = f.get("when", "")
		if when.ends_with("later") and GameState.meta.history.is_empty():
			continue
		if taken.has(id) or (have.has(id) and not when.begins_with("fresh")):
			continue
		var pos: Vector3
		if f.has("at"):
			var a: Array = f.at
			pos = main.get_node(room).global_position + Vector3(a[0], a[1], a[2])
		else:
			if not spots_by_room.has(room):
				spots_by_room[room] = _free_spots(room)
			var pool: Array = spots_by_room[room].filter(func(p: Vector3) -> bool:
				for u in used:
					if p.distance_to(u) < FILE_CLEAR:
						return false
				return true)
			if pool.is_empty():
				continue
			pos = pool[r.randi() % pool.size()]
		used.append(pos)
		place(id, pos, r.randf() * TAU)


## Floor spots in a room away from doors and from other things you can use, nearest the
## walls first (papers tend to end up against a wall).
func _free_spots(room: String) -> Array:
	var b: AABB = main._bounds[room]
	var others := []
	for it in main.interactables:
		others.append(it.pos.call())
	var out := []
	for p in main._floor_points(room):
		var ok := true
		for d in main.doors:
			if Vector2(p.x - d.pos.x, p.z - d.pos.z).length() < DOOR_CLEAR:
				ok = false
				break
		if ok:
			for o in others:
				if Vector2(p.x - o.x, p.z - o.z).length() < THING_CLEAR:
					ok = false
					break
		if ok:
			out.append(p)
	var wall := func(p: Vector3) -> float:
		return minf(minf(p.x - b.position.x, b.end.x - p.x), minf(p.z - b.position.z, b.end.z - p.z))
	out.sort_custom(func(a: Vector3, c: Vector3) -> bool: return wall.call(a) < wall.call(c))
	# Keep the outer half: near the walls, but still drawn from a few spots each night
	return out.slice(0, maxi(1, (out.size() + 1) / 2))


## Puts a file where it can be picked up and read.
func place(id: String, pos: Vector3, yaw := 0.0) -> void:
	if placed.has(id):
		return
	var node := Node3D.new()
	node.name = "File_" + id
	main.add_child(node)
	node.global_position = pos
	node.rotation.y = yaw
	look(node)
	var glint := OmniLight3D.new()
	glint.light_color = Color(1.0, 0.92, 0.7)
	glint.light_energy = 0.35
	glint.omni_range = 0.8
	glint.position.y = 0.15
	node.add_child(glint)
	var entry: Dictionary = main._add_interactable(
		func() -> Vector3: return pos,
		1.4,
		func() -> String: return "Read",
		Callable())
	entry.map = "item"
	entry.action = func() -> void: take(id)
	placed[id] = {"node": node, "entry": entry}


## A few loose sheets, one a little askew.
static func look(n: Node3D) -> void:
	var g := 0.45
	D.box(n, Vector3(0.21, 0.006, 0.28), Vector3(0, 0.003, 0), D.mat("note", Vector2(0.21, 0.28), Color(0.95, 0.93, 0.86), g))
	D.box(n, Vector3(0.21, 0.006, 0.28), Vector3(0.025, 0.009, -0.02), D.mat("note", Vector2(0.21, 0.28), Color(0.88, 0.86, 0.78), g), Vector3(0, -0.3, 0))


## Picks a file up and reads it. It goes in the folder.
func take(id: String) -> void:
	if placed.has(id):
		main.interactables.erase(placed[id].entry)
		placed[id].node.queue_free()
		placed.erase(id)
	if not GameState.flags.has("files"):
		GameState.flags["files"] = []
	if not GameState.flags.files.has(id):
		GameState.flags.files.append(id)
	GameState.log_event("file", {"id": id, "room": main._room})
	Sfx.play("paper", -4.0)
	await read(id)
	if not GameState.meta.get("hint_files", false):
		GameState.meta["hint_files"] = true
		GameState.save_meta()
		main.hud.flash_hint("Kept in your Files, on the item screen [{inventory}].", 6.0)


## Shows a file, page by page, with the game paused.
func read(id: String) -> void:
	main._busy = true
	main.get_tree().paused = true
	var ps := pages(id)
	var i := 0
	while i < ps.size():
		var last := i == ps.size() - 1
		var opts := ["Close"] if last else ["Next page", "Close"]
		var title := str(info(id).title)
		var head := byline(id) + ("" if ps.size() == 1 else "   (%d/%d)" % [i + 1, ps.size()])
		var c: int = await main.hud.choose(title, opts, true, head + "\n\n" + ps[i])
		if last or c != 0:
			break
		i += 1
	main.get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3

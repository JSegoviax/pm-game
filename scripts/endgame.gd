extends Node
## The endgame: what opens after the first true ending (the story runs).
##
## New Kept on the awake nights of the story: the Penitent, the Mimics, the loose choir and the
## Shepherd. And three ways to play the night again, each in a compound of its own:
## - Long Night: the awake compound, every door the story opened, and no evidence to send. The
##   bell rings the hours and each hour brings something worse. Hold out until dawn.
## - Unbroken: one reporter, from nothing to the true ending. If they die, it's over.
## - Hardcore: the story again, but the typewriter needs an ink ribbon each time you use it.
## Saving stays typewriter-only in the story, unless it's played in Modern (autosave.gd), which goes
## with the Randomizer too but not with the other three. In Long Night and Unbroken you can also suspend from
## the pause menu: the suspended night is picked up once, then it's gone.
## Owned by main.gd, which calls in here at a few points (see "endgame" in main.gd).

const PENITENT := preload("res://scripts/penitent.gd")

var main: Node   # set by main.gd

## The hours of a Long Night, in seconds since it began. Each brings its own Kept.
const HOURS := [
	{"name": "Vespers", "at": 0.0, "line": "The bell rings for Vespers. The Kept are awake, all of them."},
	{"name": "Compline", "at": 240.0, "line": "The bell rings for Compline. Somewhere, the dead are being laid out."},
	{"name": "Matins", "at": 480.0, "line": "The bell rings for Matins. Something heavy is dragging itself through the compound."},
	{"name": "Lauds", "at": 720.0, "line": "The bell rings for Lauds. Down in the lab, humming."},
	{"name": "Dawn", "at": 960.0, "line": ""},
]
const MIMIC_ROOMS := ["Chapel", "Trial Ward", "Welcome Hall"]
const PENITENT_ROOMS := ["Choir Nave", "Trial Ward", "Cold Storage"]
## Where the Penitent stands in each room he can be in (local to the room's centre).
const PENITENT_SPOTS := {
	"Choir Nave": [Vector3(0, 0.05, -4.5), 0.0],
	"Trial Ward": [Vector3(2.5, 0.05, 1.5), PI],
	"Cold Storage": [Vector3(-2.0, 0.05, -1.5), PI / 2],
}
const MODE_NAMES := {"long_night": "Long Night", "unbroken": "Unbroken", "hardcore": "Hardcore", "randomizer": "Randomizer", "overturned": "The Inverted Compound"}

var _done_lauds_pack := false


func _room_centre(room: String) -> Vector3:
	var b: AABB = main._bounds[room]
	return Vector3(b.get_center().x, 0.0, b.get_center().z)


## Whether the endgame's Kept walk tonight: on the awake nights, after the story ran.
func active() -> bool:
	return main.awake()


# ---------------------------------------------------------------- the title

## The Endgame menu on the title. Returns the mode to start, or "".
func title_menu() -> String:
	var hud: CanvasLayer = main.hud
	while true:
		var opts := ["Long Night", "Unbroken", "Hardcore", "Randomizer"]
		var story := GameState.story_meta()
		# Hardcore and the Randomizer keep going from reporter to reporter, so they can start over
		for k in [[2, "hardcore", "Hardcore"], [3, "randomizer", "Randomizer"]]:
			var mm := _mode_meta(k[1])
			if int(mm.get("reporter", 0)) > 0:
				opts[k[0]] = "%s (Reporter #%d next)" % [k[2], int(mm.reporter) + 1]
				opts.append("Start %s over" % k[2])
		opts.append("Back")
		# One line for each mode, shown beside the one you're on
		var notes := [
			"The compound awake, every door open. Hold out until dawn.%s" % _record_line(story, "long_night"),
			"One reporter, the whole story. Die and it's over.%s" % _record_line(story, "unbroken"),
			"The story again. The typewriter needs an ink ribbon for each use, and the Keeper follows you through doors.%s" % _record_line(story, "hardcore"),
			"The story again, with the keys, weapons and evidence anywhere. Every key can still be reached.%s" % _record_line(story, "randomizer"),
		]
		for o in opts.slice(4):
			notes.append(("Erase every %s reporter and start it from the first." % str(o).trim_prefix("Start ").trim_suffix(" over")) if str(o).begins_with("Start ") else "")
		hud.notes_next(notes)
		var i: int = await hud.choose("Endgame", opts, true, "Ways to play after the story. Each keeps its own reporters." \
			+ (" Only the Randomizer saves as you go; the others keep their own rules." if GameState.settings.autosave else ""))
		if i < 0 or opts[i] == "Back":
			return ""
		var pick: String = opts[i]
		if pick.begins_with("Start ") and pick.ends_with(" over"):
			var which: String = pick.trim_prefix("Start ").trim_suffix(" over")
			var c: int = await hud.choose("Start %s over?" % which, ["No", "Yes, erase %s" % which], true,
				"Every %s reporter and everything they sent will be gone. The story isn't touched." % which)
			if c == 1:
				GameState.erase_mode(which.to_lower())
			continue
		var m := "long_night"
		for k in MODE_NAMES:
			if pick.begins_with(MODE_NAMES[k]):
				m = k
		if GameState.has_save():
			var c: int = await hud.choose("Start a new night?", ["Keep the paused night", "Start anyway"], true,
				"There's a paused night waiting. Starting this one ends it.")
			if c != 1:
				continue
		return m
	return ""


func _mode_meta(m: String) -> Dictionary:
	var data = GameState.SAFE.read("user://meta_%s.json" % m)
	return data if typeof(data) == TYPE_DICTIONARY else {}


func _record_line(story: Dictionary, m: String) -> String:
	match m:
		"long_night":
			if story.get("long_night_won", false):
				return " You've seen the dawn."
			var best := int(story.get("best_long_night", 0))
			return (" Longest so far: until %s." % hour_at(best).name) if best > 0 else ""
		"unbroken":
			return " Done once." if story.get("unbroken_won", false) else ""
		"hardcore", "randomizer":
			return " Done once." if story.get(m + "_won", false) else ""
	return ""


static func hour_at(t: float) -> Dictionary:
	var h: Dictionary = HOURS[0]
	for x in HOURS:
		if t >= float(x.at):
			h = x
	return h


static func mode_name() -> String:
	return MODE_NAMES.get(GameState.mode, "")


# ---------------------------------------------------------------- tonight's Kept

## Called once tonight's ordinary Kept are placed. Draws from its own random stream, so the
## story's placements never shift.
func spawn_extras() -> void:
	if not active():
		return
	var r := GameState.rng("endgame")
	if not GameState.flags.get("endgame_night", false):
		GameState.flags["endgame_night"] = true
		GameState.meta["endgame_nights"] = int(GameState.meta.get("endgame_nights", 0)) + 1
		GameState.save_meta()
	var night := int(GameState.meta.get("endgame_nights", 1))
	var long := GameState.mode == "long_night"
	# Every draw happens whatever is placed, so a resumed night rebuilds the same way
	var pen_roll := r.randf()
	var pen_room: String = PENITENT_ROOMS[r.randi_range(0, PENITENT_ROOMS.size() - 1)]
	var shep_roll := r.randf()
	var mimic_rooms := MIMIC_ROOMS.duplicate()
	var first: String = mimic_rooms.pop_at(r.randi_range(0, 2))
	var second: String = mimic_rooms[r.randi_range(0, 1)]
	var penitent := false
	if main.keeper:
		main.keeper.held = long   # a Long Night brings him at Compline
	if not long:
		if night == 1:
			spawn_penitent("Choir Nave", true)
			penitent = true
		elif pen_roll < 0.6:
			spawn_penitent(pen_room, false)
			penitent = true
		if not penitent and shep_roll < 0.5:
			spawn_shepherd()
		spawn_mimics(first, 1)
		spawn_mimics(second, 2)
	# The choir hunts as a pack now: two more of them in the Nave, and from the second night,
	# a pack of three in the lab.
	for i in 2:
		_spawn_choir("choir_%s" % ["d", "e"][i], "Choir Nave", [Vector3(-1.8 + 3.6 * i, 0.05, -1.0), PI])
	if night >= 2 and not long:
		spawn_lab_pack()
	if long:
		# A suspended Long Night: the hours that already rang have already brought their Kept
		for h in ["Compline", "Matins", "Lauds"]:
			if GameState.flags.get("hour_" + h.to_lower(), false):
				_hour_spawn(h)


func _spawn_choir(id: String, room: String, local: Array) -> void:
	var c := {"id": id, "kind": "choir", "room": room, "chance": 1.0, "threshold": 0,
		"turn": "The humming stops.", "she": id.unicode_at(id.length() - 1) % 2 == 1}
	var p := _clear_spot(room, _room_centre(room) + local[0])
	main._spawn_resident(c, p, local[1])


func spawn_lab_pack() -> void:
	for i in 3:
		_spawn_choir("lab_choir_%d" % i, "Lab Corridor", [Vector3(0.0, 0.05, -4.5 + i * 3.0), 0.0])


## The Penitent. `kneel`: the first time, he kneels in the Choir Nave with his back to the door.
func spawn_penitent(room: String, kneel: bool) -> void:
	var at: Array = PENITENT_SPOTS[room]
	var c := {"id": "penitent", "kind": "penitent", "room": room, "chance": 1.0, "threshold": 0,
		"turn": "", "kneel": kneel}
	main._spawn_resident(c, _clear_spot(room, _room_centre(room) + at[0]), at[1])


func spawn_shepherd() -> void:
	var c := {"id": "shepherd", "kind": "shepherd", "room": "Trial Ward", "chance": 1.0, "threshold": 0,
		"turn": "\"Come into the light, all of you.\"", "she": true}
	main._spawn_resident(c, _clear_spot("Trial Ward", _room_centre("Trial Ward") + Vector3(3.0, 0.05, -2.5)), PI)


## One Mimic and one body that really is only a body, laid out on the floor of `room`.
func spawn_mimics(room: String, n: int) -> void:
	var look: String = {"Chapel": "worshipper", "Trial Ward": "subject", "Welcome Hall": "member"}[room]
	var r := GameState.rng("endgame_bodies")
	var pts: Array = main._floor_points(room)
	pts.sort_custom(func(a, b) -> bool: return hash("%d:%v" % [GameState.night_seed, a]) < hash("%d:%v" % [GameState.night_seed, b]))
	for real in [true, false]:
		for p in pts:
			if not _free(p, 1.6):
				continue
			var c := {"id": "mimic_%d%s" % [n, "" if real else "_body"], "kind": "mimic", "room": room, "chance": 1.0,
				"threshold": 0, "turn": "", "she": look == "worshipper", "props": {"real": real, "look": look}}
			main._spawn_resident(c, p, r.randf() * TAU)
			break


## Whether `p` is clear of doors, the Kept and where the reporter starts.
func _free(p: Vector3, gap: float) -> bool:
	for d in main.doors:
		if Vector2(d.pos.x - p.x, d.pos.z - p.z).length() < gap + 0.6:
			return false
	for x in main.residents:
		if is_instance_valid(x) and Vector2(x.global_position.x - p.x, x.global_position.z - p.z).length() < gap:
			return false
	return p.distance_to(main.START_POS) > 3.0


## The open floor nearest to `want` in `room`, clear of the Kept already there.
func _clear_spot(room: String, want: Vector3) -> Vector3:
	var best := want
	var best_d := INF
	for p in main._floor_points(room):
		if not _free(p, 1.2):
			continue
		var d: float = p.distance_to(want)
		if d < best_d:
			best = p
			best_d = d
	return best


## A body is finished for good: what it leaves, and what the compound remembers.
func on_finished(r: Node) -> void:
	if r.kind != "penitent":
		return
	GameState.meta["penitents_put_down"] = int(GameState.meta.get("penitents_put_down", 0)) + 1
	GameState.save_meta()
	var got := []
	for id in r.leaves():
		if GameState.add_item(id):
			got.append(GameState.item_name(id))
	await get_tree().create_timer(3.6, false).timeout
	if not got.is_empty():
		main.hud.show_message("Under the clock face, his hands are still holding something. You take the %s." % " and the ".join(got), 4.0)
	else:
		main.hud.show_message("Something is still in his hands. You can't carry any more.", 3.0)


# ---------------------------------------------------------------- pickups

# ---------------------------------------------------------------- the Randomizer

## The keys that open the story's locked doors, and the lock each opens. The Infirmary Key isn't
## here: the chapel's hymn board gives it, and nothing about that is locked.
const RANDOM_KEYS := {"key_east": "door_records_open", "key_keycard": "door_monitor_open", "key_crypt": "door_crypt_open"}

## The Randomizer's pickups: the story's items, anywhere in the compound. The keys go first, in a
## random order, each on a spot reachable with the locks already open; that's the solver, and it
## means every key can always be reached before its door. Returns false outside the Randomizer.
func shuffled_pickups() -> bool:
	if GameState.mode != "randomizer":
		return false
	var free: Array = main.markers.duplicate()
	var r := GameState.rng("items")
	var opened := ["door_infirmary_open", "lab", "gate_open"]
	for lock in RANDOM_KEYS.values():
		if GameState.world(lock):
			opened.append(lock)
	var reachable := func(m) -> bool:
		return (m.needs as Array).all(func(n) -> bool: return opened.has(n))
	var place := func(id: String, ok: Callable, show: bool) -> void:
		var m = GameState.pick("items", free.filter(ok))
		if m == null:
			return
		free.erase(m)
		if show:
			main._pickup(id, m.pos)
			Recorder.placed[id] = m.id
	var keys: Array = RANDOM_KEYS.keys()
	for i in range(keys.size() - 1, 0, -1):
		var k := r.randi_range(0, i)
		var t = keys[i]
		keys[i] = keys[k]
		keys[k] = t
	for key in keys:
		var lock: String = RANDOM_KEYS[key]
		place.call(key, reachable, not GameState.world(lock))
		if not opened.has(lock):
			opened.append(lock)
	# The hour keys, in their order: each anywhere the keys so far can reach, then its doors open
	for key in GameState.HourKeys.KEYS:
		place.call(key, reachable, not GameState.has_item(key))
		for d in GameState.HourKeys.KEYS[key].opens:
			if not opened.has(d.flag):
				opened.append(d.flag)
	var anywhere := func(_m) -> bool: return true
	var unsent := func(id: String) -> bool: return not GameState.is_sent(id) or GameState.flags.get("picked_" + id, false)
	for id in ["lead_batch", "lead_tapes", "lead_trial", "lead_code", "lead_ledger", "lead_benefactors", "lead_reel"]:
		place.call(id, anywhere, unsent.call(id))
	# Something to fight with is still always in the open part of the house
	place.call("pipe", func(m) -> bool: return (m.needs as Array).is_empty(), true)
	var chance := func(p: float) -> bool: return r.randf() < p
	var awake: bool = main.awake()
	var axe: bool = awake or chance.call(0.5)
	var gun: bool = awake or chance.call(0.35)
	place.call("fire_axe", anywhere, axe)
	place.call("revolver", anywhere, gun)
	for i in 3:
		place.call("rounds#%d" % i, anywhere, gun and i < 2 + int(awake))
	for i in 3:
		place.call("lamp_oil" + ("" if i == 0 else "#%d" % (i + 1)), anywhere, i == 0 or chance.call(0.5))
	for i in 3:
		place.call("bandages" + ("" if i == 0 else "#%d" % (i + 1)), anywhere, i < 2 or chance.call(0.5))
	main._free_markers = free   # what's left, for the easter eggs
	place_pickups()
	return true


## Called after the night's pickups are placed. Ink ribbons in Hardcore, by the typewriters; and once
## a Penitent has been put down, his clock hand is left where he used to kneel.
func place_pickups() -> void:
	var r := GameState.rng("endgame_items")
	if GameState.mode == "hardcore":
		var n := 0
		for room in main.SAFE_ROOMS:
			var count := 2 + int(r.randf() < 0.5)
			var pts: Array = main._floor_points(room).filter(func(p) -> bool: return _free(p, 1.0))
			for i in count:
				if pts.is_empty():
					break
				var p: Vector3 = pts.pop_at(r.randi_range(0, pts.size() - 1))
				main._pickup("ink_ribbon#%d" % n, p)
				Recorder.placed["ink_ribbon#%d" % n] = room
				n += 1
	if active() and int(GameState.meta.get("penitents_put_down", 0)) > 0:
		main._pickup("clock_hand", _clear_spot("Choir Nave", _room_centre("Choir Nave") + Vector3(0, 0.05, -4.5)))


# ---------------------------------------------------------------- the typewriter

## What the typewriter says tonight, or "" to use it as usual.
func typewriter_block() -> String:
	if GameState.mode == "long_night":
		return "There's no one to send it to tonight. Hold out until dawn."
	if GameState.mode == "hardcore" and GameState.ribbons <= 0:
		return "The ribbon is dry. You need an ink ribbon to use the typewriter."
	return ""


## A line under the typewriter's menu in Hardcore.
func typewriter_note() -> String:
	if GameState.mode == "hardcore":
		return "\nInk ribbons: %d. Sending or pausing uses one." % GameState.ribbons
	return ""


## Called when the typewriter is used (a send or a pause).
func typewriter_used() -> void:
	if GameState.mode == "hardcore":
		GameState.ribbons = maxi(0, GameState.ribbons - 1)
		GameState.log_event("ribbon_used", {"left": GameState.ribbons})


# ---------------------------------------------------------------- the Long Night

func tick(_delta: float) -> void:
	if GameState.mode != "long_night" or str(main.last_walk.kind) != "":   # the bell has been rung: no more hours
		return
	var t := GameState.night_time
	for h in HOURS:
		var key: String = "hour_" + str(h.name).to_lower()
		if t >= float(h.at) and not GameState.flags.get(key, false):
			GameState.flags[key] = true
			_ring(h)


func _ring(h: Dictionary) -> void:
	GameState.log_event("hour", {"name": h.name})
	if h.name == "Dawn":
		main._long_night_dawn()
		return
	Sfx.play("bell", -6.0)
	main.hud.show_message(h.line, 4.0)
	_hour_spawn(str(h.name))


## What each hour brings, placed away from the room the reporter is in.
func _hour_spawn(hour: String) -> void:
	match hour:
		"Compline":
			if main.keeper:
				main.keeper.held = false
				main.keeper.release_now()
			for i in 2:
				var room: String = ["Chapel", "Welcome Hall"][i]
				if room != main._room:
					spawn_mimics(room, 10 + i)
		"Matins":
			var room: String = PENITENT_ROOMS.filter(func(x) -> bool: return x != main._room)[0]
			spawn_penitent(room, false)
		"Lauds":
			if main._room != "Lab Corridor":
				spawn_lab_pack()


## The hour it is in a Long Night.
func hour_name() -> String:
	return str(hour_at(GameState.night_time).name)


# ---------------------------------------------------------------- the end of a night

## Lines the post-mortem adds in an endgame mode.
func post_mortem_lines() -> Array:
	match GameState.mode:
		"hardcore":
			return ["Hardcore. Ink ribbons left: %d." % GameState.ribbons]
	return []

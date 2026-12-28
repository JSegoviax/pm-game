extends RefCounted
## Extra supplies on unlucky nights. Shinji Mikami's sum for the first Resident Evil: count what it
## takes to put everyone down, then see that the compound holds enough. Once a night is laid out,
## this counts the weapons and rounds against the Kept, part by part, and where a part comes out
## short it leaves a few more revolver rounds there: three or six on most nights, none on one in five.
##
## It counts two ways through: everything, and only what lies on the road down that never opens an
## hour key's door (no Grounds, so no shotgun). Extras go where both can reach them.
##
## A night's extras are counted once, when it begins, and kept in GameState.flags.supplies, so a
## paused night comes back with the same ones in the same places. Not on nights the Kept are awake
## (those are meant to be the hard ones) and not in the Randomizer, which places everything anywhere.

const Regions := preload("res://scripts/regions.gd")

## How many of the Kept each thing puts down on a normal night, never missing and never shoving
## (tests/test_supplies.gd fights them): two swings of the pipe or the axe, two rounds, one shell.
const SWINGS_EACH := 2.0
const ROUNDS_EACH := 2.0
const TAPE_SWINGS := 4.0   # combine.gd TAPE_SWINGS
## People who never come for you, and the Keeper, who can't be put down for good.
const NOT_COUNTED := ["founder", "observer", "benefactor", "keeper", "june"]
const DOOR_GAP := 1.6
const PARTS := ["house", "grounds", "lab", "crypt"]
## The rounds in June's hollow hymnal are a secret, so they aren't counted on.
const LOOSE_ROUNDS := {"rounds": 3, "rounds_box": 6}
const SHELLS := {"shells": 2, "shells_box": 5}

var main: Node3D
var _needs := {}   # room -> the locks passed to get there
var _hours := []   # the flags of every door an hour key opens


func _init(level: Node3D) -> void:
	main = level
	for k in GameState.HourKeys.KEYS:
		for d in GameState.HourKeys.KEYS[k].opens:
			_hours.append(d.flag)
	for m in main.markers:
		var room: String = main._room_at(m.pos)
		if room != "" and not _needs.has(room):
			_needs[room] = m.needs
	for name_ in main.random_rooms:
		var info: Dictionary = main.random_rooms[name_]
		if info.has("needs"):
			_needs[name_] = info.needs


## Which part of the compound a room is in, by the locks on the way to it.
func part_of(room: String) -> String:
	var needs: Array = _needs.get(room, [])
	if needs.has(main.LOCK_CRYPT):
		return "crypt"
	if needs.has("lab"):
		return "lab"
	return "grounds" if needs.has(Regions.door_flag("vespers_grounds")) else "house"


## On the road down that never opens an hour key's door.
func on_the_road(room: String) -> bool:
	return _needs.has(room) and not (_needs[room] as Array).any(func(f) -> bool: return _hours.has(f))


## Everything lying in the compound tonight, and everyone standing in it: [[id, room]] of each.
func _lying() -> Array:
	var out := []
	for e in main.interactables:
		if e.has("item") and not e.has("lead"):
			out.append([str(e.item), main._room_at(e.pos.call())])
	if main.finds:
		for id in main.finds.placed:
			var then: Dictionary = main.finds.FINDS[id].get("then", {})
			if then.has("item"):
				out.append([str(then.item), str(main.finds.placed[id].room)])
	return out


func _standing() -> Array:
	var out := []
	for r in main.residents:
		if is_instance_valid(r) and not NOT_COUNTED.has(r.kind):
			out.append([str(r.kind), str(r.home_room) if "home_room" in r and str(r.home_room) != "" else main._room_at(r.global_position)])
	return out


## What's in `parts` put to use: how many it could put down, how many are there, and whether there's
## a revolver to fire more rounds with. `road`: only what's on the road down.
func count(parts: Array, road: bool) -> Dictionary:
	var here := func(room: String) -> bool:
		return room != "" and parts.has(part_of(room)) and (not road or on_the_road(room))
	var n := {}
	var rounds := 0
	var shells := 0
	for it in _lying():
		if not here.call(it[1]):
			continue
		rounds += int(LOOSE_ROUNDS.get(it[0], 0))
		shells += int(SHELLS.get(it[0], 0))
		n[it[0]] = int(n.get(it[0], 0)) + 1
	var can := 0.0
	var tape: int = n.get("friction_tape", 0)
	for w in ["pipe", "fire_axe"]:
		if n.has(w):
			var swings := float(GameState.ITEMS[w].uses)
			if tape > 0:   # one roll to a weapon
				tape -= 1
				swings += TAPE_SWINGS
			can += swings / SWINGS_EACH
	if n.has("revolver"):
		can += rounds / ROUNDS_EACH
	if n.has("shotgun"):
		can += 2 + shells   # it comes off the rack loaded
	var there: int = _standing().filter(func(x) -> bool: return here.call(x[1])).size()
	return {"can": can, "there": there, "gun": n.has("revolver"), "rounds": rounds}


## Every stretch of the night that has to hold enough, in the order they're met: [parts, road only].
## The crypt isn't counted for the road alone: more than half of who's down there is the choir, who
## sing on unless they're struck, and topping it up for them left about nine more rounds every night
## where the rest needs about three. Skipping the Grounds has to cost something.
static func stretches() -> Array:
	return [[["house"], true], [["house"], false], [["house", "lab"], true], [["house", "grounds", "lab"], false],
		[PARTS, false]]


## Counts tonight and leaves the extras. Returns what it left: [[pickup id, room, x, y, z]].
func top_up() -> Array:
	var r := GameState.rng("supplies")
	var out := []
	# The revolver is empty where it lies: there's always a handful of rounds in the open house for it
	var open_rounds := _lying().any(func(it) -> bool: return LOOSE_ROUNDS.has(it[0]) and (_needs.get(it[1], ["?"]) as Array).is_empty())
	if not open_rounds and count(["house"], true).gun:
		_leave("rounds", func(room: String) -> bool: return (_needs[room] as Array).is_empty(), r, out)
	for s in stretches():
		var c := count(s[0], s[1])
		if not c.gun:
			continue   # nothing to fire them with (the demo, or the gun moved again)
		var short: float = (float(c.there) - float(c.can)) * ROUNDS_EACH
		var part: String = s[0][-1]
		while short > 0.0:
			var id := "rounds_box" if short > 3.0 else "rounds"
			if not _leave(id, func(room: String) -> bool: return part_of(room) == part and on_the_road(room), r, out):
				break
			short -= int(LOOSE_ROUNDS[id])
	return out


## Puts one pickup in a room `ok` allows: on a spot nothing took tonight, or a clear bit of floor.
func _leave(id: String, ok: Callable, r: RandomNumberGenerator, out: Array) -> bool:
	var taken: Array = main.eggs._used if main.eggs else []
	var spots: Array = main._free_markers.filter(func(m) -> bool:
		var room: String = main._room_at(m.pos)
		return not taken.has(m) and not (m.id as String).ends_with("_key") and _needs.has(room) and ok.call(room))
	var pos := Vector3.INF
	var room := ""
	if not spots.is_empty():
		var m = spots[r.randi_range(0, spots.size() - 1)]
		main._free_markers.erase(m)
		pos = m.pos
		room = main._room_at(m.pos)
	else:
		var rooms: Array = _needs.keys().filter(func(x) -> bool: return ok.call(x) and not main.is_safe_room(x))
		rooms.sort()
		while pos == Vector3.INF and not rooms.is_empty() and main.finds:
			room = rooms.pop_at(r.randi_range(0, rooms.size() - 1))
			pos = main.finds._clear_floor(room, r)
			# In a tight room that can be right at a door, where picking it up would take the door's button
			if pos != Vector3.INF and main.doors.any(func(d) -> bool: return Vector2(d.pos.x - pos.x, d.pos.z - pos.z).length() < DOOR_GAP):
				pos = Vector3.INF
	if pos == Vector3.INF:
		return false
	var pickup := "%s#supply%d" % [id, out.size()]
	out.append([pickup, room, pos.x, pos.y, pos.z])
	_put(out[-1])
	return true


func _put(e: Array) -> void:
	main._pickup(str(e[0]), Vector3(float(e[2]), float(e[3]), float(e[4])))
	Recorder.placed[str(e[0])] = str(e[1])


## Called once the night's items and people are in place. `loaded`: a paused night picked up again.
func spawn(loaded: bool) -> void:
	if loaded:
		for e in GameState.flags.get("supplies", []):
			_put(e)
		return
	if main.awake() or GameState.mode == "randomizer":
		return
	GameState.flags["supplies"] = top_up()

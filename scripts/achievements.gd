extends Node
## P.M.'s achievements, registered as the autoload "Achievements".
##
## Each one is earned either by something the compound remembers (checked whenever the game writes
## its memory, so an achievement earned before Steam was connected is granted the next time it is),
## or by something that happens during a night (read from GameState's event log as it happens).
## Unlocks go to Steam through SteamService; without Steam they're only kept for this session,
## and nothing new is ever written to disk. docs/steam.md has the list to enter in Steamworks.

const EGGS := preload("res://scripts/easter_eggs.gd")

## How many document copies the office has to hold for "The Office Archive".
const ARCHIVE_FILES := 30
## How many reporters for "Another Reporter".
const REPORTERS := 10
## The five puzzles, by the flag each leaves in the compound's memory (scripts/puzzles.gd).
const PUZZLE_FLAGS := ["hymns_set", "donor_open", "drawer12_open", "tomb_open", "sanctum_open"]

## Every achievement, in the order Steamworks should list them.
## id: the Steamworks API name. name and desc: what the player sees.
## meta: a flag check on the compound's memory. event: [event type, {data that must match}].
const LIST := [
	{"id": "ACH_FIRST_DISPATCH", "name": "Word Gets Out", "desc": "Send evidence home from a typewriter.", "meta": "sent_any"},
	{"id": "ACH_CHAIN_LIFTED", "name": "The Way Back Up", "desc": "Lift the chain off the basement gate.", "meta": "world:gate_open"},
	{"id": "ACH_HYMN_BOARD", "name": "Order of Service", "desc": "Set the Chapel's hymn board.", "meta": "world:hymns_set"},
	{"id": "ACH_OBSERVER", "name": "Under Observation", "desc": "Meet the Observer in the Monitor Room.", "meta": "world:met_observer"},
	{"id": "ACH_SANCTUM", "name": "Word, Blood and Bone", "desc": "Set the three seals and open Ashgrove's Sanctum.", "meta": "world:sanctum_open"},
	{"id": "ACH_ALL_PUZZLES", "name": "Every Lock Answered", "desc": "Solve all five of the compound's puzzles.", "meta": "puzzles"},
	{"id": "ACH_BURNED", "name": "So It Doesn't Get Back Up", "desc": "Burn the body of one of the Kept.", "event": ["finished", {"how": "burned"}]},
	{"id": "ACH_ROOM_CLEARED", "name": "Quiet Now", "desc": "Put every one of the Kept in a room to rest.", "event": ["room_cleared", {}]},
	{"id": "ACH_KEEPER_DOWN", "name": "Not Tonight, Absalom", "desc": "Bring the Keeper to his knees.", "event": ["keeper_down", {}]},
	{"id": "ACH_ENDING_HIS_STORY", "name": "The Story He Wanted", "desc": "Write Father Ashgrove's headline.", "meta": "ending:his_story"},
	{"id": "ACH_ENDING_EXPOSE", "name": "The Story That Ran", "desc": "Find the true ending: the story he can't use.", "meta": "ending:expose"},
	{"id": "ACH_ENDING_MORNING", "name": "Lauds", "desc": "Ring the morning in.", "meta": "ending:morning"},
	{"id": "ACH_TEN_REPORTERS", "name": "Another Reporter", "desc": "Send the tenth reporter into the compound.", "meta": "reporters"},
	{"id": "ACH_ARCHIVE", "name": "The Office Archive", "desc": "Send home copies of 30 documents.", "meta": "archive"},
	{"id": "ACH_FIRST_EGG", "name": "Something Familiar", "desc": "Find one of the compound's secrets.", "meta": "egg_any"},
	{"id": "ACH_ALL_EGGS", "name": "111.52%", "desc": "Find every secret the explored figure counts.", "meta": "egg_all"},
	{"id": "ACH_LONG_NIGHT", "name": "Saw the Dawn", "desc": "Hold out until dawn in the Long Night.", "meta": "won:long_night"},
	{"id": "ACH_UNBROKEN", "name": "Unbroken", "desc": "Finish the story with a single reporter.", "meta": "won:unbroken"},
	{"id": "ACH_HARDCORE", "name": "One Ribbon at a Time", "desc": "Find the true ending in Hardcore.", "meta": "won:hardcore"},
	{"id": "ACH_RANDOMIZER", "name": "Anywhere at All", "desc": "Find the true ending in the Randomizer.", "meta": "won:randomizer"},
]

## API names unlocked during this session (whether or not Steam was there to hear it).
var unlocked: Array[String] = []

## Debug and tests: every unlock in order, with whether Steam took it.
signal achieved(id: String)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.logged.connect(_on_event)
	GameState.meta_saved.connect(check_meta)
	check_meta()


## Looks up an achievement by its API name.
func info(id: String) -> Dictionary:
	for a in LIST:
		if a.id == id:
			return a
	return {}


func unlock(id: String) -> void:
	if unlocked.has(id) or info(id).is_empty():
		return
	unlocked.append(id)
	SteamService.set_achievement(id)
	achieved.emit(id)


func _on_event(e: Dictionary) -> void:
	for a in LIST:
		if not a.has("event") or unlocked.has(a.id) or e.get("type", "") != a.event[0]:
			continue
		var want: Dictionary = a.event[1]
		var ok := true
		for k in want:
			if str(e.get(k, "")) != str(want[k]):
				ok = false
		if ok:
			unlock(a.id)


## Grants every achievement the compound's memory has already earned. Runs at start and after
## every write of the memory; cheap enough for that.
func check_meta() -> void:
	var metas := [GameState.meta]
	if GameState.profile != "main":
		metas.append(GameState.story_meta())
	for a in LIST:
		if not a.has("meta") or unlocked.has(a.id):
			continue
		for m in metas:
			if _meta_has(m, str(a.meta)):
				unlock(a.id)
				break


func _meta_has(m: Dictionary, what: String) -> bool:
	var world: Dictionary = m.get("world", {}) if typeof(m.get("world")) == TYPE_DICTIONARY else {}
	var parts := what.split(":", true, 1)
	match parts[0]:
		"sent_any":
			return not (m.get("sent", []) as Array).is_empty()
		"world":
			return bool(world.get(parts[1], false))
		"puzzles":
			return PUZZLE_FLAGS.all(func(f) -> bool: return bool(world.get(f, false)))
		"ending":
			var e = m.get("endings", {})
			return typeof(e) == TYPE_DICTIONARY and e.has(parts[1])
		"reporters":
			return int(m.get("reporter", 0)) >= REPORTERS
		"archive":
			return (m.get("files", []) as Array).size() >= ARCHIVE_FILES
		"egg_any":
			return EGGS.COUNTED.any(func(id) -> bool: return bool(world.get("egg_" + id, false)))
		"egg_all":
			return EGGS.COUNTED.all(func(id) -> bool: return bool(world.get("egg_" + id, false)))
		"won":
			return bool(m.get(parts[1] + "_won", false))
	return false

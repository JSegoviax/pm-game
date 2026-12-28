extends RefCounted
## The reporter's next lead: one line in the notebook saying what to do next tonight, and the room
## it points to. The map shows it under the plan (with the room marked) and the item screen shows
## it on the notebook line. Worked out from the night as it stands, every time it's asked for, so
## it can never fall behind. It says "below" or "upstairs" when the next step is on the other floor,
## so the reporter knows when to go back.
##
## The order is the road through the compound: into the Infirmary, the lift's fuse, down the lift, the trial's
## evidence, the iron key, proof of who he is, the three seals, sending it home, then him.
## The words are `lead.next.*` lines in data/story/lines.json.

const SEALS := {
	"seal_word": {"key": "lead.next.seal_word", "room": "Welcome Hall", "below": false},
	"seal_blood": {"key": "lead.next.seal_blood", "room": "Cold Storage", "below": true},
	"seal_bone": {"key": "lead.next.seal_bone", "room": "Ossuary", "below": true},
}
## The three things Legal needs (story_events.gd's BOARD).
const BOARD_LEADS := ["lead_trial", "lead_tapes", "lead_reel", "lead_founding", "lead_congregation"]
const WHO := ["lead_reel", "lead_founding", "lead_congregation"]


## {"key": line id, "room": the room it points to}, or {} when there's no lead to give (the Kept
## are awake, a Long Night, or nothing left but to go and see him).
static func next(main: Node) -> Dictionary:
	if main == null or (main.has_method("awake") and main.awake()) or GameState.mode == "long_night":
		return {}
	var below := false
	if main.has_method("is_below"):
		below = main.is_below(str(main.get("_room")))
	var been_below: bool = GameState.flags.get("below_tonight", false) or below
	# Into the Infirmary, and down
	if not been_below:
		if not GameState.world("door_infirmary_open"):
			if GameState.has_item("key_infirmary"):
				return _at("lead.next.infirmary_door", "Chapel")
			if GameState.world("hymns_set"):
				return _at("lead.next.reliquary", "Chapel")
			return _at("lead.next.hymns", "Chapel")
		if not GameState.world("lift_powered"):
			# The lift wants its fuse, and that's at the far end of the house
			if GameState.has_item("lift_fuse"):
				return _at("lead.next.fuse_in", "Infirmary")
			if not GameState.world("door_records_open"):
				if GameState.has_item("key_east"):
					return _at("lead.next.records_door", "Records Room")
				return _at("lead.next.records_key", "East Hallway")
			return _at("lead.next.fuse", "Basement Stairs")
		return _at("lead.next.lift", "Infirmary")
	# The trial's evidence
	if not _have("lead_trial"):
		return _at("lead.next.forms", "Trial Ward")
	if not _have("lead_tapes"):
		if not GameState.world("door_monitor_open") and not GameState.has_item("key_keycard"):
			if main.get("bath") != null and main.bath.holds_card():
				return _at("lead.next.keycard_bath", "Bath Hall")
			return _at("lead.next.keycard", "Lab Corridor")
		return _at("lead.next.tapes", "Monitor Room")
	# The way down to him
	if not GameState.world("door_crypt_open") and not GameState.has_item("key_crypt"):
		return _at("lead.next.iron_key", "Monitor Room")
	if not WHO.any(func(id) -> bool: return _have(id)):
		return _at("lead.next.who", "Ossuary")
	if not GameState.world("sanctum_open"):
		var missing: Array = SEALS.keys().filter(func(s) -> bool:
			return not GameState.world(s + "_set") and not GameState.has_item(s))
		if not missing.is_empty():
			# The nearest first: one on the floor you're on, if there is one
			missing.sort_custom(func(a, b) -> bool: return int(SEALS[a].below == below) > int(SEALS[b].below == below))
			var s: Dictionary = SEALS[missing[0]]
			return _at(str(s.key), str(s.room))
	# Send it home before you go to him: he judges by what the office has
	var unsent: bool = GameState.leads.any(func(id) -> bool: return str(id) in BOARD_LEADS)
	if unsent:
		return _at("lead.next.send_below" if below else "lead.next.send_above", "Staff Lounge" if below else "Records Room")
	if not GameState.world("sanctum_open"):
		return _at("lead.next.sanctum_door", "Choir Nave")
	return _at("lead.next.ashgrove", "Ashgrove's Sanctum")


## The lead's words, or "" when there's none.
static func text(main: Node) -> String:
	var l := next(main)
	if l.is_empty():
		return ""
	var story = main.get("story")
	return str(story.line(str(l.key))) if story != null else ""


## While the Keeper is hunting, a line saying where he hunts and what ends it (`lead.keeper.<stretch>`),
## or "" when he isn't. Shown with the next lead, so a stretch never feels endless.
static func keeper_key(main: Node) -> String:
	var k = main.get("keeper") if main != null else null
	if k == null or not is_instance_valid(k) or int(k.get("hunt")) < 0:
		return ""
	return "lead.keeper." + str(k.HUNTS[int(k.hunt)].id)


static func keeper_text(main: Node) -> String:
	var key := keeper_key(main)
	var story = main.get("story") if key != "" else null
	return str(story.line(key)) if story != null else ""


## Carried in the notebook tonight, or already in at the office.
static func _have(id: String) -> bool:
	return GameState.leads.has(id) or GameState.is_sent(id)


static func _at(key: String, room: String) -> Dictionary:
	return {"key": key, "room": room}

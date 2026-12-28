extends Node
## The scripted events and the lines the compound says: the story spine's runner.
##
## Events and lines live in data files (data/story/events.json and data/story/lines.json), not in
## scripts, so a beat can change without touching code. main.gd calls `trigger()` at its hooks
## (a room entered or left, the alert rising, a dispatch sent, a named moment such as a wrong
## answer on the hymn board) and this node decides what fires, in what order, and when.
##
## It is also the core of the Night Director: it keeps events 90 seconds apart unless the
## catalogue chains them, keeps them out of safe rooms and puzzle screens, and remembers what has
## fired, per night (GameState.flags, so a typewriter save keeps it) and between reporters
## (GameState.meta.story, the compound's memory). No event writes a save.
##
## Event fields (see docs/story-events.md for the full list):
##   id, purpose, anchor, trigger, when, repeat, min_gap_seconds, if_spaced, steps, if_abandoned, test
## Line fields: id, speaker, when, priority, once, text (and ask, for a talk line's question:
## see "Talk lines" in docs/story-events.md)

const EVENTS_PATH := "res://data/story/events.json"
const LINES_PATH := "res://data/story/lines.json"

const PURPOSES := ["teach", "reveal", "scare", "pay_off", "stake", "dread"]
const REPEATS := ["once_per_reporter", "once_ever", "recurring"]
const TRIGGERS := ["room_entered", "room_exited", "alert_raised", "dispatch_sent", "moment", "night_time"]
const ALERT_NAMES := {"calm": 0, "uneasy": 1, "roused": 2}
## The story rooms: every event hangs on one of these, on an alert change, or on a tagged slot.
const STORY_ROOMS := ["Foyer", "East Hallway", "Records Room", "Basement Stairs", "Welcome Hall",
	"Chapel", "Infirmary", "Dormitory", "Lab Corridor", "Trial Ward", "Monitor Room", "Staff Lounge", "Bath Hall",
	"Cold Storage", "Ossuary", "Choir Nave", "Ashgrove's Sanctum"]
const SAFE_ROOMS := ["Records Room", "Staff Lounge"]
## The moments main.gd announces with trigger("moment", {"name": ...}).
const MOMENTS := ["hymn_wrong", "skull_wrong", "seal_set", "drawer_opened", "lift_ride", "gate_examined",
	"gate_reached", "sleeper_stirred", "gate_lifted", "wellhead_reached", "back_up", "keeper_hunts", "forms_taken", "first_door"]
## What a step can do, and the fields it needs. Limits from the spec: the stick is never taken
## for more than 3 s, a camera cut never lasts more than 6 s.
const STEPS := {
	"wait": ["seconds"],
	"sound": ["cue"],
	"stinger": ["name"],
	"message": ["line"],
	"say": ["line"],
	"caption": ["line"],
	"lights_dip": [],
	"hold_player": ["seconds"],
	"flag": ["key"],
	"remember": ["key"],
	"fire": ["event"],
	"beat": ["name"],   # a longer beat in scripts/story_beats.gd: beat_<name>()
}
const MAX_HOLD := 3.0
const MAX_CUT := 6.0
const DEFAULT_GAP := 90.0
## Placeholders a line may use, and where each comes from (see _fill).
const PLACEHOLDERS := ["n", "n_prev", "last_room", "time", "name", "next_name", "list",
	"prev_surname_caps", "prev_name", "room", "clock", "minutes", "count"]
## Placeholders the caller fills through ctx (the post-mortem: who, where and when), and those
## the caller may fill in place of the compound's own ({name} for the reporter who went missing).
const CTX_PLACEHOLDERS := ["list", "room", "clock", "minutes", "count", "name"]
## {he}, {him}, {his} (and {He}, {His}): the resident's own pronouns, filled by resident.words().
const PRONOUNS := ["he", "him", "his"]
## Talk lines: chat.<speaker>.<part>.<name>. The parts of a conversation (see chat()).
const CHAT_PARTS := ["first", "again", "notice", "tell", "parting"]
## Who has a set of talk lines of their own. Each needs at least a few lines in "first" and
## "again", so talking twice never gives the same words (the validator checks).
const CHAT_SPEAKERS := ["member", "ames", "nurse", "kell", "worshipper", "benefactor", "choir"]
const CHAT_MIN := 4
## A speaker who also draws on another's lines: Sister Kell is a nurse too.
const CHAT_SHARES := {"kell": "nurse"}
## Which part of the compound a story room is in (random rooms say their own region).
const STORY_REGIONS := {"Foyer": "residence", "East Hallway": "residence", "Records Room": "residence",
	"Basement Stairs": "residence", "Welcome Hall": "residence", "Chapel": "residence",
	"Infirmary": "residence", "Dormitory": "residence", "Lab Corridor": "lab", "Trial Ward": "lab",
	"Monitor Room": "lab", "Bath Hall": "lab", "Staff Lounge": "lab", "Cold Storage": "lab", "Ossuary": "crypt",
	"Choir Nave": "crypt", "Ashgrove's Sanctum": "crypt"}
const REGIONS := ["residence", "grounds", "lab", "crypt"]
## Who may say a reporter's name. The Courier knows its people by name; the Fellowship, and
## everyone else in the compound, only ever says the number (spec: "Numbers and names").
const COURIER_SPEAKERS := ["courier", "editor", "telex", "press"]
const Voices := preload("res://scripts/voices.gd")
const BEATS := preload("res://scripts/story_beats_below.gd")   # which extends story_beats.gd

var main: Node3D
var events: Array = []
var lines: Array = []
var _by_id := {}
var _running := ""             # the event playing now, or ""
var _queue: Array = []         # [{id, ctx}] waiting for the gap, or for the player to leave a safe room
var _last_fired_at := -1000.0  # night_time when the last spaced event fired
var debug_pending := ""        # an event the debug menu picked, fired once the game runs again
static var muted := false      # tests of other systems turn the scripted events off (they're rebuilt each night)
var beats: Node                # the longer beats (scripts/story_beats.gd)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	load_data()
	beats = BEATS.new()
	beats.name = "Beats"
	beats.main = main
	beats.story = self
	add_child(beats)


## Reads the two data files. Returns the problems found reading them (empty when both read).
func load_data() -> Array:
	var errs: Array = []
	events = []
	lines = []
	_by_id = {}
	var ev = _read_json(EVENTS_PATH)
	if typeof(ev) == TYPE_DICTIONARY and ev.has("events"):
		events = ev.events
	else:
		errs.append("%s doesn't read as {\"events\": [...]}" % EVENTS_PATH)
	var ln = _read_json(LINES_PATH)
	if typeof(ln) == TYPE_DICTIONARY and ln.has("lines"):
		lines = ln.lines
	else:
		errs.append("%s doesn't read as {\"lines\": [...]}" % LINES_PATH)
	for e in events:
		_by_id[str(e.get("id", ""))] = e
	return errs


static func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func event(id: String) -> Dictionary:
	return _by_id.get(id, {})


## Whether an event is playing now (an autosave waits for it to end: autosave.gd).
func playing() -> bool:
	return _running != ""


## The events waiting their turn, for an autosave to keep: it can come seconds after the door that
## set one off. take_up() puts them back.
func waiting() -> Array:
	return _queue.duplicate(true)


func take_up(queue: Array) -> void:
	for q in queue:
		if q is Dictionary and _by_id.has(str(q.get("id", ""))) and q.get("ctx") is Dictionary:
			_queue.append({"id": str(q.id), "ctx": q.ctx})


# ---------------------------------------------------------------- memory

## The compound's record of events between reporters: {"ever": {id: reporter}, "lines": {id: true}}.
func _memory() -> Dictionary:
	if not GameState.meta.has("story") or typeof(GameState.meta.story) != TYPE_DICTIONARY:
		GameState.meta["story"] = {}
	var m: Dictionary = GameState.meta.story
	if not m.has("ever"):
		m["ever"] = {}
	if not m.has("lines"):
		m["lines"] = {}
	return m


## This night's record: {id: night_time when it fired}. Kept in flags, so a paused night keeps it.
func _tonight() -> Dictionary:
	if not GameState.flags.has("story_fired") or typeof(GameState.flags.story_fired) != TYPE_DICTIONARY:
		GameState.flags["story_fired"] = {}
	return GameState.flags.story_fired


func fired_tonight(id: String) -> bool:
	return _tonight().has(id)


func fired_ever(id: String) -> bool:
	return _memory().ever.has(id) or fired_tonight(id)


func fired_list() -> Array:
	return _tonight().keys()


## How many times June has been called by her name, from 0 to 3 (the spec's June counter).
func june() -> int:
	return int(_memory().get("june", 2))


# ---------------------------------------------------------------- conditions

static func _alert_value(v) -> int:
	if typeof(v) == TYPE_STRING:
		return int(ALERT_NAMES.get(v, 0))
	return int(v)


static func _as_list(v) -> Array:
	return v if typeof(v) == TYPE_ARRAY else [v]


## Whether every condition in `when` holds now. `ctx` is the trigger's context (room, level, event).
func holds(when: Dictionary, ctx := {}) -> bool:
	var rep := int(GameState.meta.get("reporter", 1))
	for k in when:
		var v = when[k]
		var ok := true
		match k:
			"reporter_at_least": ok = rep >= int(v)
			"reporter_at_most": ok = rep <= int(v)
			"reporter_is": ok = rep == int(v)
			"alert_at_least": ok = GameState.alert() >= _alert_value(v)
			"alert_below": ok = GameState.alert() < _alert_value(v)
			"level": ok = int(ctx.get("level", -1)) == int(v)
			"office_has": ok = _as_list(v).all(func(x) -> bool: return GameState.is_sent(str(x)))
			"office_lacks": ok = not _as_list(v).any(func(x) -> bool: return GameState.is_sent(str(x)))
			"carrying": ok = _as_list(v).all(func(x) -> bool: return GameState.has_item(str(x)))
			"not_carrying": ok = not _as_list(v).any(func(x) -> bool: return GameState.has_item(str(x)))
			"fired_this_night": ok = _as_list(v).all(func(x) -> bool: return fired_tonight(str(x)))
			"not_fired_this_night": ok = not _as_list(v).any(func(x) -> bool: return fired_tonight(str(x)))
			"fired_ever": ok = _as_list(v).all(func(x) -> bool: return fired_ever(str(x)))
			"not_fired_ever": ok = not _as_list(v).any(func(x) -> bool: return fired_ever(str(x)))
			"june_at_least": ok = june() >= int(v)
			"june_at_most": ok = june() <= int(v)
			"world": ok = _as_list(v).all(func(x) -> bool: return GameState.world(str(x)))
			"not_world": ok = not _as_list(v).any(func(x) -> bool: return GameState.world(str(x)))
			"flag": ok = _as_list(v).all(func(x) -> bool: return _flag_on(GameState.flags.get(str(x))))
			"not_flag": ok = not _as_list(v).any(func(x) -> bool: return _flag_on(GameState.flags.get(str(x))))
			"room": ok = str(ctx.get("room", "")) in _as_list(v)
			"region": ok = region_of(str(ctx.get("room", ""))) in _as_list(v)
			"moment": ok = str(ctx.get("name", "")) == str(v)
			"event": ok = str(ctx.get("event", "")) == str(v)
			"modes": ok = GameState.mode in _as_list(v)
			"night_time_at_least": ok = GameState.night_time >= float(v)
			"calm_member_here": ok = (beats != null and main != null
				and (beats.calm("member", str(ctx.get("room", ""))) != null) == bool(v))
			"kind_here": ok = beats != null and main != null \
				and beats.residents_in(str(ctx.get("room", ""))).any(func(r) -> bool: return r.kind in _as_list(v))
			"dispatches_at_most": ok = (GameState.meta.get("dispatches", []) as Array).size() <= int(v)
			"dispatches_at_least": ok = (GameState.meta.get("dispatches", []) as Array).size() >= int(v)
			"dispatch_has": ok = _as_list(v).any(func(x) -> bool: return str(x) in (ctx.get("ids", []) as Array))
			"why_mentions": ok = str(ctx.get("why", "")).contains(str(v))
			"hurt": ok = _player_hurt() == bool(v)
			"running": ok = (main != null and main.player != null and bool(main.player.running)) == bool(v)
			"near_clock": ok = _near_clock() == bool(v)
			"visited_tonight": ok = _as_list(v).all(func(x) -> bool: return _visited(str(x)))
			"office_has_file": ok = _as_list(v).all(func(x) -> bool: return (GameState.meta.get("files", []) as Array).has(str(x)))
			"can_ask_for_lauds": ok = (main != null and main.last_walk != null and main.last_walk.can_say()) == bool(v)
			_: ok = false   # an unknown condition never holds (the validator names it)
		if not ok:
			return false
	return true


## Whether a flag is set: true, a number or a word ("name"), but not false, 0 or "".
static func _flag_on(v: Variant) -> bool:
	return v != null and str(v) not in ["false", "0", "0.0", ""]


const CONDITIONS := ["reporter_at_least", "reporter_at_most", "reporter_is", "alert_at_least",
	"alert_below", "level", "office_has", "office_lacks", "carrying", "not_carrying",
	"fired_this_night", "not_fired_this_night", "fired_ever", "not_fired_ever", "june_at_least",
	"june_at_most", "world", "not_world", "flag", "not_flag", "room", "moment", "event", "modes",
	"night_time_at_least", "calm_member_here", "dispatches_at_most", "dispatches_at_least",
	"dispatch_has", "why_mentions", "hurt", "running", "near_clock", "visited_tonight", "office_has_file", "can_ask_for_lauds",
	"region", "kind_here"]


## The part of the compound a room is in: residence, grounds, lab or crypt ("" if unknown).
func region_of(room: String) -> String:
	if STORY_REGIONS.has(room):
		return STORY_REGIONS[room]
	if main != null:
		var rr = main.get("random_rooms")
		if rr is Dictionary and rr.has(room):
			return str(rr[room].get("region", ""))
	return ""


func _player_hurt() -> bool:
	return main != null and main.player != null and int(main.player.health) < int(main.player.MAX_HEALTH)


## A wall clock in the reporter's room, within a few steps (they all read 11:52).
func _near_clock() -> bool:
	if main == null or main.player == null or not is_inside_tree():
		return false
	var room := str(main.get("_room"))
	var b = main._bounds.get(room)
	var p: Vector3 = main.player.global_position
	for c in get_tree().get_nodes_in_group("wall_clock"):
		var at: Vector3 = (c as Node3D).global_position
		if (b == null or (b as AABB).grow(0.3).has_point(at)) and Vector2(at.x - p.x, at.z - p.z).length() < 5.0:
			return true
	return false


## Whether the reporter has been in `room` tonight.
static func _visited(room: String) -> bool:
	for e in GameState.events:
		if str(e.get("type", "")) == "room" and str(e.get("room", "")) == room:
			return true
	return false


# ---------------------------------------------------------------- lines

## The text for `key`: the line with that id, or the best of the lines whose id starts with
## "key." and whose conditions hold. Highest priority wins, then the most specific (most
## conditions). A line marked once is skipped once this player has heard it.
## `skip` holds line ids that may not be picked.
func line(key: String, ctx := {}, skip := {}) -> String:
	var best := {}
	var best_rank := [-1000000, -1]
	var ties: Array = []
	var mem := _memory()
	for l in lines:
		var id := str(l.get("id", ""))
		if id != key and not id.begins_with(key + "."):
			continue
		if skip.has(id) or (bool(l.get("once", false)) and mem.lines.has(id)):
			continue
		var when: Dictionary = l.get("when", {})
		if not holds(when, ctx):
			continue
		var rank := [int(l.get("priority", 0)), when.size()]
		if rank[0] > best_rank[0] or (rank[0] == best_rank[0] and rank[1] > best_rank[1]):
			best = l
			best_rank = rank
			ties = [l]
		elif rank == best_rank:
			ties.append(l)
	if best.is_empty():
		return ""
	# Equal lines are a pool: the night's line stream picks one, so a seed always says the same
	if ties.size() > 1:
		best = ties[GameState.rng("lines").randi_range(0, ties.size() - 1)]
	if bool(best.get("once", false)):
		mem.lines[str(best.id)] = true
	last_id = str(best.get("id", ""))
	last_speaker = str(best.get("speaker", ""))
	return _fill(str(best.get("text", "")), ctx)


## The line line() last gave, and whose it is (a speaker of lines.json).
var last_id := ""
var last_speaker := ""


## Whose line `key` is, without saying it: the speaker of the first line of that name.
func whose(key: String) -> String:
	for l in lines:
		var id := str(l.get("id", ""))
		if id == key or id.begins_with(key + "."):
			return str(l.get("speaker", ""))
	return ""


## Fills a line's {placeholders} from the compound's memory.
func _fill(text: String, _ctx := {}) -> String:
	if not text.contains("{"):
		return text
	var rep := int(GameState.meta.get("reporter", 1))
	var hist: Array = GameState.meta.get("history", [])
	var last_room := "front door"
	if not hist.is_empty():
		var rooms = hist[-1].get("rooms", [])
		if typeof(rooms) == TYPE_ARRAY and not rooms.is_empty():
			last_room = str(rooms[-1])
	var map := {
		"n": str(rep),
		"n_prev": str(maxi(rep - 1, 1)),
		"last_room": last_room,
		"time": GameState.clock_time() if GameState.has_method("clock_time") else "",
		"name": GameState.reporter_name() if GameState.has_method("reporter_name") else "",
		"next_name": GameState.reporter_name(rep + 1) if GameState.has_method("reporter_name") else "",
		"prev_name": GameState.reporter_name(maxi(rep - 1, 1)) if GameState.has_method("reporter_name") else "",
		"list": "",
		"prev_surname_caps": (GameState.reporter_name(maxi(rep - 1, 1)).split(" ")[-1].to_upper()
			if GameState.has_method("reporter_name") else ""),
	}
	for k in CTX_PLACEHOLDERS:
		if _ctx.has(k):
			map[k] = str(_ctx[k])
	for k in map:
		text = text.replace("{%s}" % k, map[k])
	return text


# ---------------------------------------------------------------- reactive lines

## What a resident says because of what the reporter has done (the spec's reactive lines).
## `how` is "talk" (the reporter spoke first), "notice" (the resident did) or "turn" (turning
## hostile). The lines are talk.<speaker>.* and turn.<speaker>.*; "" when none fits, and the
## resident says their own lines.
func react(r: Node, how: String) -> String:
	if muted or r == null:
		return ""
	var key := ("turn." if how == "turn" else "talk.") + speaker_of(r)
	last_id = ""
	var said := line(key, {"room": str(main.get("_room")) if main else "", "how": how}, _react_heard)
	if said != "":
		_react_heard[last_id] = true   # by anyone: nobody says it again tonight
	return said


var _react_heard := {}       # reactive lines said tonight, line id -> true
const REACTS_EACH := 2       # how many of them one resident says in a night, before it's their own lines


## Who a resident is to the line table: Brother Ames keeps the East Hallway desk, Sister Kell
## is R07's nurse, and everyone else goes by their kind (member, benefactor, nurse).
static func speaker_of(r: Node) -> String:
	match str(r.get("resident_id")):
		"hall": return "ames"
		"kell": return "kell"
		"choir_june": return "june_sings"   # she has lines of her own (main.gd)
	return str(r.get("kind"))


# ---------------------------------------------------------------- talk lines

## What a resident says, as a list of lines, picked from the talk lines (chat.<speaker>.<part>.*).
## `how` is "talk" (the reporter spoke to them) or "notice" (they spoke first). Empty when there
## are no talk lines for this resident, and they say their own (the observer, a past reporter).
##
##   The first time the reporter talks to them: the reporter's question (the line's `ask`), the
##   answer, and often a parting line. A reactive line, if one fits, takes the parting's place.
##   Every time after: one short line from "again" (or a second reactive line).
##   When they speak first: a "notice" line, often with a "tell" (what you see them do).
##
## Lines rotate: nobody says a line that anyone has said tonight until the whole pool has been
## heard, and the same resident never says the same line twice in a row. Lines with conditions
## (a room, a region, the alert, the reporter's number) come up more often than plain ones.
func chat(r: Node, how: String) -> PackedStringArray:
	var out := PackedStringArray()
	if muted or r == null:
		return out
	var sp := speaker_of(r)
	if not sp in CHAT_SPEAKERS:
		return out
	var ctx := {"room": str(r.get("home_room")), "how": how}
	var rid := str(r.get("resident_id"))
	var said: Dictionary = _chat_said.get(rid, {})
	_chat_said[rid] = said
	var extra := react(r, "talk" if how == "talk" else "notice") if int(said.get("_reacts", 0)) < REACTS_EACH else ""
	if extra != "":
		said["_reacts"] = int(said.get("_reacts", 0)) + 1
	var rng := GameState.rng("chat")
	if how == "notice":
		if extra != "":
			return PackedStringArray([extra])   # said in passing: the one line
		var n := _chat_pick(r, "notice", ctx)
		if n.is_empty():
			return out
		out.append(_fill(str(n.text), ctx))
		var t: Dictionary = _chat_pick(r, "tell", ctx) if rng.randf() < CHAT_TELL else {}
		if not t.is_empty():
			out.append(_fill(str(t.text), ctx))
		return out
	var talks := int(r.get("talks"))
	if talks > 0:
		if extra != "":
			return PackedStringArray([extra])
		var a := _chat_pick(r, "again", ctx)
		if not a.is_empty():
			out.append(_fill(str(a.text), ctx))
		return out
	var f := _chat_pick(r, "first", ctx)
	if f.is_empty():
		return out
	if str(f.get("ask", "")) != "":
		out.append(Voices.YOU + _fill(str(f.ask), ctx))
	out.append(_fill(str(f.text), ctx))
	if extra != "":
		out.append(extra)
	elif rng.randf() < CHAT_PARTING:
		var p := _chat_pick(r, "parting", ctx)
		if not p.is_empty():
			out.append(_fill(str(p.text), ctx))
	return out


const CHAT_TELL := 0.65      # how often a resident who speaks first gets a line of what they do
const CHAT_PARTING := 0.7    # how often a first conversation ends with a parting line
var _chat_heard := {}        # line id -> true: said by anyone tonight (this night's runner)
var _chat_said := {}         # resident id -> "_last" line per part, and "_reacts", how many reactive lines


## The lines a speaker could say now for `part`, with the lines of anyone they share with.
func chat_pool(sp: String, part: String, ctx := {}) -> Array:
	var out := []
	var mem := _memory()
	var keys := ["chat.%s.%s." % [sp, part]]
	if CHAT_SHARES.has(sp):
		keys.append("chat.%s.%s." % [CHAT_SHARES[sp], part])
	for l in lines:
		var id := str(l.get("id", ""))
		if not keys.any(func(k) -> bool: return id.begins_with(k)):
			continue
		if bool(l.get("once", false)) and mem.lines.has(id):
			continue
		if not holds(l.get("when", {}), ctx):
			continue
		out.append(l)
	return out


## One line for this resident from the pool, in turn: not one heard tonight until all have
## been, and never the one they said last time. Drawn from the night's "chat" stream.
func _chat_pick(r: Node, part: String, ctx: Dictionary) -> Dictionary:
	var pool := chat_pool(speaker_of(r), part, ctx)
	if r.get("carrying"):   # a tray in both hands: nothing about the book he hasn't got
		var free := pool.filter(func(l) -> bool: return not (str(l.text).contains("ledger") or str(l.text).contains("straightens a pen")))
		pool = free if not free.is_empty() else pool
	if pool.is_empty():
		return {}
	var said: Dictionary = _chat_said.get(str(r.get("resident_id")), {})
	var last := str(said.get("_last_" + part, ""))
	var fresh := pool.filter(func(l) -> bool: return not _chat_heard.has(str(l.id)))
	if fresh.is_empty():
		# Everyone has heard the lot: start the pool again, but not with what this one just said
		for l in pool:
			_chat_heard.erase(str(l.id))
		fresh = pool.filter(func(l) -> bool: return str(l.id) != last)
		if fresh.is_empty():
			fresh = pool
	var total := 0
	for l in fresh:
		total += _chat_weight(l)
	var roll := GameState.rng("chat").randi_range(0, maxi(total - 1, 0))
	var pick: Dictionary = fresh[-1]
	for l in fresh:
		roll -= _chat_weight(l)
		if roll < 0:
			pick = l
			break
	_chat_heard[str(pick.id)] = true
	said["_last_" + part] = str(pick.id)
	if bool(pick.get("once", false)):
		_memory().lines[str(pick.id)] = true
	return pick


## A line that fits this room, this night or this reporter comes up more often than a plain one.
static func _chat_weight(l: Dictionary) -> int:
	return 1 + 2 * (l.get("when", {}) as Dictionary).size() + maxi(0, int(l.get("priority", 0)))


# ---------------------------------------------------------------- the evidence board (X01)

## What the true ending needs the office to hold, as the board shows it: the consent forms, the
## trial tapes, and one proof of who he is (main._founder_verdict decides on the same three).
const BOARD := [
	{"key": "forms", "leads": ["lead_trial"]},
	{"key": "tapes", "leads": ["lead_tapes"]},
	{"key": "who", "leads": ["lead_reel", "lead_founding", "lead_congregation"]},
]


## How many of the board's three are in at the office.
static func board_in() -> int:
	return BOARD.filter(func(b) -> bool: return (b.leads as Array).any(func(id) -> bool: return GameState.is_sent(str(id)))).size()


## The board in full (the file a reporter arrives with), or `short`: one line for the briefing.
func board_text(short := false) -> String:
	var parts := []
	for b in BOARD:
		var got: bool = (b.leads as Array).any(func(id) -> bool: return GameState.is_sent(str(id)))
		var state := line("board.in" if got else "board.missing")
		if short:
			parts.append("%s, %s." % [line("board.short." + str(b.key)), state.to_lower()])
		else:
			parts.append("%s: %s" % [line("board.item." + str(b.key)), state])
	if short:
		return line("board.short.lead") + " " + " ".join(parts)
	return line("board.head") + "\n\n" + "\n".join(parts) + "\n\n" + board_note()


## The editor's note on the board: what the office still wants before he's confronted.
func board_note() -> String:
	var n := board_in()
	return line("board.note.all" if n == BOARD.size() else ("board.note.some" if n > 0 else "board.note.none"))


# ---------------------------------------------------------------- the office's file (X02)

## The post-mortem's story so far: what everything sent home adds up to, one thread at a time.
## A thread shows its best file.<thread>.* lines that hold: the line tying the most leads first
## (its priority), at most two, never two that tell the same lead.
const FILE_THREADS := ["tonic", "trial", "garrow", "who", "watch"]
## The still-unknown questions, in the order they're asked (tease.<key>, each with its condition).
const TEASES := ["forms", "tapes", "who", "garrow", "batch", "shipping", "money"]
const FILE_PER_THREAD := 2


func office_file() -> Array:
	var out := []
	for t in FILE_THREADS:
		var cands := []
		for i in lines.size():
			var l: Dictionary = lines[i]
			if str(l.get("id", "")).begins_with("file.%s." % t) and holds(l.get("when", {})):
				cands.append([int(l.get("priority", 0)), -i, l])
		cands.sort_custom(func(a, b) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
		var told := {}
		var n := 0
		for c in cands:
			var leads := _as_list((c[2] as Dictionary).get("when", {}).get("office_has", []))
			if n >= FILE_PER_THREAD or leads.any(func(x) -> bool: return told.has(x)):
				continue
			for x in leads:
				told[x] = true
			out.append(_fill(str(c[2].text)))
			n += 1
	return out


## The first `most` still-unknown questions that hold for what the office has.
func teases(most := 2) -> Array:
	var out := []
	for k in TEASES:
		if out.size() >= most:
			break
		var t := line("tease." + k)
		if t != "":
			out.append(t)
	return out


# ---------------------------------------------------------------- firing

## main.gd's hooks call this. `kind` is one of TRIGGERS; ctx carries room / level / name.
func trigger(kind: String, ctx := {}) -> void:
	if not is_inside_tree():
		return
	for e in events:
		if str(e.get("trigger", "")) != kind:
			continue
		if not _anchor_matches(e, kind, ctx):
			continue
		_offer(str(e.id), ctx)


func _anchor_matches(e: Dictionary, kind: String, ctx: Dictionary) -> bool:
	var a: Dictionary = e.get("anchor", {})
	if a.has("story_room") and kind in ["room_entered", "room_exited", "moment"]:
		if str(ctx.get("room", "")) != str(a.story_room):
			return false
	if a.has("alert") and kind == "alert_raised":
		if int(ctx.get("level", -1)) != _alert_value(a.alert):
			return false
	if a.has("moment") and str(ctx.get("name", "")) != str(a.moment):
		return false
	return true


## An event that could fire: checks its count and conditions, then the director's spacing.
func _offer(id: String, ctx: Dictionary) -> void:
	var e := event(id)
	if muted or e.is_empty() or not _countable(e) or _walking():
		return
	if not holds(e.get("when", {}), ctx):
		return
	if _queue.any(func(q) -> bool: return q.id == id):
		return
	if _blocked(e):
		if str(e.get("if_spaced", "defer")) == "defer":
			_queue.append({"id": id, "ctx": ctx})
		return
	_run(id, ctx)


## The walk out of an ending (last_walk.gd): the night's own events are over.
func _walking() -> bool:
	return main != null and main.get("last_walk") != null and str(main.last_walk.kind) != ""


func _countable(e: Dictionary) -> bool:
	match str(e.get("repeat", "once_per_reporter")):
		"once_ever":
			return not fired_ever(str(e.id))
		"recurring":
			return true
		_:
			return not fired_tonight(str(e.id))


## Why an event can't fire this moment: another is playing, the gap hasn't passed, or the
## player is in a safe room or a puzzle screen.
func _blocked(e: Dictionary) -> bool:
	if _running != "":
		return true
	var gap := float(e.get("min_gap_seconds", DEFAULT_GAP))
	if GameState.night_time - _last_fired_at < gap:
		return true
	if not bool(e.get("safe_room_ok", false)) and main and (main.is_safe_room(str(main.get("_room"))) if main.has_method("is_safe_room") else str(main.get("_room")) in SAFE_ROOMS):
		return true
	if main and (bool(main.get("_busy")) or main.hud.get("_choice_active") == true):
		return true   # a puzzle screen, a menu, a conversation or a door on its way
	return false


func _process(_delta: float) -> void:
	if debug_pending != "" and main and not bool(main.get("_busy")):
		var id := debug_pending
		debug_pending = ""
		debug_fire(id)
		return
	if _running != "" or main == null or not bool(main.get("_started")):
		return
	for e in events:
		# A night_time event, or one that also comes at a time if its trigger hasn't come first
		var at := float(e.get("at_seconds", e.get("or_at_seconds", -1.0)))
		var timed: bool = str(e.get("trigger", "")) == "night_time" or e.has("or_at_seconds")
		if timed and at >= 0.0 and GameState.night_time >= at:
			if _countable(e) and not _queue.any(func(q) -> bool: return q.id == e.id):
				_offer(str(e.id), {"room": str(main.get("_room")), "timed": true})
	for q in _queue.duplicate():
		var e := event(q.id)
		var gone: bool = bool(e.get("ends_on_leave", false)) and str(q.ctx.get("room", "")) not in ["", str(main.get("_room"))]   # it comes again with the room
		if gone or not _countable(e) or not holds(e.get("when", {}), q.ctx):
			_queue.erase(q)
		elif not _blocked(e):
			_queue.erase(q)
			_run(q.id, q.ctx)
			return


## Plays an event's steps in order. Marks it fired first, so a walk-out mid-event never replays it.
func _run(id: String, ctx: Dictionary, forced := false) -> void:
	var e := event(id)
	_running = id
	_tonight()[id] = GameState.night_time
	if float(e.get("min_gap_seconds", DEFAULT_GAP)) > 0.0 or forced:
		_last_fired_at = GameState.night_time
	if str(e.get("repeat", "")) == "once_ever":
		_memory().ever[id] = int(GameState.meta.get("reporter", 1))
		GameState.save_meta()   # the compound's memory, not a save of the night
	var c := ctx.duplicate()
	c["event"] = id
	var room := str(main.get("_room")) if main else ""
	GameState.log_event("story_event", {"id": id, "room": room, "forced": forced})
	for s in e.get("steps", []):
		if not is_inside_tree():
			break
		if _walking():
			break
		if bool(e.get("ends_on_leave", false)) and main and str(main.get("_room")) != room:
			_abandon(e)
			break
		await _step(s, c)
	_running = ""


## A player who walked out mid-event: put things back the way the event's if_abandoned says.
func _abandon(e: Dictionary) -> void:
	GameState.log_event("story_abandoned", {"id": str(e.id)})
	if main and main.player:
		main.player.frozen = false


func _step(s: Dictionary, ctx: Dictionary) -> void:
	match str(s.get("do", "")):
		"wait":
			await get_tree().create_timer(float(s.seconds), false).timeout
		"sound":
			Sfx.play(str(s.cue), float(s.get("volume_db", 0.0)))
			if s.has("lead_seconds"):
				await get_tree().create_timer(float(s.lead_seconds), false).timeout
		"stinger":
			Music.stinger(str(s.name))
		"message":
			var t := line(str(s.line), ctx)
			if t != "" and main:
				main.hud.show_message(t, float(s.get("seconds", 4.0)), last_speaker)
		"caption":
			var t := line(str(s.line), ctx)
			if t != "" and main:
				main.hud.show_caption(t, float(s.get("seconds", 4.5)), last_speaker)
		"say":
			var t := line(str(s.line), ctx)
			if t != "" and main and main.has_method("_say"):
				await main._say(t, false, last_speaker)
		"lights_dip":
			if main and main.has_method("lights_dip"):
				main.lights_dip()
		"hold_player":
			if main and main.player:
				main.player.frozen = true
				await get_tree().create_timer(minf(float(s.seconds), MAX_HOLD), false).timeout
				main.player.frozen = false
		"flag":
			GameState.flags[str(s.key)] = true
		"remember":
			GameState.remember(str(s.key))
		"beat":
			var m := "beat_" + str(s.name)
			if beats != null and beats.has_method(m) and main != null:
				await Callable(beats, m).call(s, ctx)
		"fire":
			var next := str(s.event)
			if not event(next).is_empty() and _countable(event(next)):
				_running = ""
				await _run(next, ctx)
				_running = str(ctx.get("event", ""))


## Playtest builds only: fires any event by id in the current room, skipping its trigger,
## conditions, count and spacing. The shot tool uses this to make clips.
func debug_fire(id: String, ctx: Dictionary = {}) -> bool:
	if not GameState.debug_tools() or event(id).is_empty():
		return false
	_running = ""
	var c := {"room": str(main.get("_room")) if main else ""}
	c.merge(ctx, true)   # what the trigger would have said (the shot tool's R09: why it was raised)
	_run(id, c, true)
	return true


# ---------------------------------------------------------------- the validator

## Every problem with the data, as sentences (empty when it's all sound). CI runs this
## (tests/test_story_events.gd): every event has a known anchor, a purpose, a test file and
## lines that exist, and every line's placeholders resolve.
func validate() -> Array:
	var errs := load_data()
	errs.append_array(check_data(events, lines))
	return errs


## The validator's checks on any list of events and lines (the test feeds it broken ones too).
func check_data(evs: Array, lns: Array) -> Array:
	var errs: Array = []
	var by_id := {}
	for e in evs:
		by_id[str(e.get("id", ""))] = e
	var ids := {}
	var line_ids := {}
	for l in lns:
		var id := str(l.get("id", ""))
		if id == "":
			errs.append("a line has no id")
			continue
		if line_ids.has(id):
			errs.append("line %s is listed twice" % id)
		line_ids[id] = true
		if str(l.get("speaker", "")) == "":
			errs.append("line %s has no speaker" % id)
		if str(l.get("text", "")) == "":
			errs.append("line %s has no text" % id)
		for c in (l.get("when", {}) as Dictionary):
			if not c in CONDITIONS:
				errs.append("line %s has an unknown condition %s" % [id, c])
		var rx := RegEx.create_from_string("\\{([a-z_]+)\\}")
		for m in rx.search_all(str(l.get("text", "")) + " " + str(l.get("ask", ""))):
			if m.get_string(1) in PRONOUNS:
				continue
			if not m.get_string(1) in PLACEHOLDERS:
				errs.append("line %s uses {%s}, which nothing fills" % [id, m.get_string(1)])
			elif m.get_string(1) == "name" and not str(l.get("speaker", "")) in COURIER_SPEAKERS:
				errs.append("line %s gives the reporter's name to %s; only the Courier says names" % [id, l.get("speaker", "")])
		if not str(l.get("speaker", "")) in COURIER_SPEAKERS:
			for nm in _all_table_names():
				if (str(l.get("text", "")) + " " + str(l.get("ask", ""))).contains(nm):
					errs.append("line %s has %s say a reporter's name (%s)" % [id, l.get("speaker", ""), nm])
	errs.append_array(_check_chat(lns))
	for e in evs:
		var id := str(e.get("id", ""))
		if id == "":
			errs.append("an event has no id")
			continue
		if ids.has(id):
			errs.append("event %s is listed twice" % id)
		ids[id] = true
		if not str(e.get("purpose", "")) in PURPOSES:
			errs.append("event %s has no purpose (one of %s)" % [id, ", ".join(PURPOSES)])
		if not str(e.get("trigger", "")) in TRIGGERS:
			errs.append("event %s has an unknown trigger %s" % [id, e.get("trigger", "")])
		if not str(e.get("repeat", "once_per_reporter")) in REPEATS:
			errs.append("event %s has an unknown repeat %s" % [id, e.get("repeat", "")])
		var a = e.get("anchor", {})
		var anchored: bool = typeof(a) == TYPE_DICTIONARY and (
			(a.has("story_room") and str(a.story_room) in STORY_ROOMS)
			or (a.has("alert") and str(a.alert) in ALERT_NAMES)
			or a.has("slot"))
		if not anchored:
			errs.append("event %s has no known anchor (a story room, an alert state or a slot)" % id)
		if typeof(a) == TYPE_DICTIONARY and a.has("moment") and not str(a.moment) in MOMENTS:
			errs.append("event %s waits for an unknown moment %s" % [id, a.moment])
		if bool(e.get("safe_room_ok", false)) and str(e.get("safe_room_why", "")) == "":
			errs.append("event %s may fire in a safe room but doesn't say why" % id)
		var test := str(e.get("test", ""))
		if test == "" or not FileAccess.file_exists("res://" + test):
			errs.append("event %s has no test file (%s)" % [id, test])
		elif not FileAccess.get_file_as_string("res://" + test).contains(id):
			errs.append("event %s's test file %s never mentions it" % [id, test])
		for c in (e.get("when", {}) as Dictionary):
			if not c in CONDITIONS:
				errs.append("event %s has an unknown condition %s" % [id, c])
		var held := 0.0
		for s in e.get("steps", []):
			var d := str(s.get("do", ""))
			if not STEPS.has(d):
				errs.append("event %s has an unknown step %s" % [id, d])
				continue
			for f in STEPS[d]:
				if not s.has(f):
					errs.append("event %s's %s step needs %s" % [id, d, f])
			if s.has("line"):
				var key := str(s.line)
				if not line_ids.keys().any(func(x) -> bool: return x == key or str(x).begins_with(key + ".")):
					errs.append("event %s says line %s, which isn't in the line table" % [id, key])
			if d == "hold_player":
				held += float(s.get("seconds", 0.0))
			if d == "beat" and not _beat_names().has("beat_" + str(s.get("name", ""))):
				errs.append("event %s plays beat %s, which scripts/story_beats.gd doesn't have" % [id, s.get("name", "")])
			if d == "fire" and not by_id.has(str(s.get("event", ""))):
				errs.append("event %s chains to %s, which doesn't exist" % [id, s.get("event", "")])
		if held > MAX_HOLD:
			errs.append("event %s holds the player for %.1f s (at most %.0f)" % [id, held, MAX_HOLD])
	return errs


## The validator's checks on the talk lines: known parts and speakers, a question on every first
## line but the choir's (who only sing), and enough lines that talking twice says something new.
static func _check_chat(lns: Array) -> Array:
	var errs: Array = []
	var counts := {}
	for l in lns:
		var id := str(l.get("id", ""))
		if not id.begins_with("chat."):
			continue
		var bits := id.split(".")
		if bits.size() < 4:
			errs.append("talk line %s should be chat.<speaker>.<part>.<name>" % id)
			continue
		if not bits[1] in CHAT_SPEAKERS:
			errs.append("talk line %s is for %s, who has no talk lines (CHAT_SPEAKERS)" % [id, bits[1]])
		if not bits[2] in CHAT_PARTS:
			errs.append("talk line %s has an unknown part %s" % [id, bits[2]])
		if bits[2] == "first" and bits[1] != "choir" and str(l.get("ask", "")) == "":
			errs.append("talk line %s has no ask: what the reporter says first" % id)
		if bits[2] != "first" and l.has("ask"):
			errs.append("talk line %s has an ask, but only first lines are asked" % id)
		for c in (l.get("when", {}) as Dictionary):
			if c == "region" and not (_as_list(l.when[c]).all(func(x) -> bool: return str(x) in REGIONS)):
				errs.append("talk line %s names an unknown region %s" % [id, l.when[c]])
		var k := "%s.%s" % [bits[1], bits[2]]
		if (l.get("when", {}) as Dictionary).is_empty():
			counts[k] = int(counts.get(k, 0)) + 1
	for sp in CHAT_SPEAKERS:
		if CHAT_SHARES.has(sp):
			continue
		for part in ["first", "again"]:
			if int(counts.get("%s.%s" % [sp, part], 0)) < CHAT_MIN:
				errs.append("%s has fewer than %d %s talk lines that always hold" % [sp, CHAT_MIN, part])
	return errs


static func _beat_names() -> Array:
	var sc: Script = BEATS
	return sc.get_script_method_list().map(func(m) -> String: return str(m.name))


## Every full name the name table could give (for the validator's "numbers, not names" check).
static func _all_table_names() -> Array:
	var f := FileAccess.open("res://data/story/names.json", FileAccess.READ)
	if f == null:
		return []
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return []
	var out := []
	for l in d.get("last", []):
		out.append(" " + str(l))   # a surname as a word on its own, after a first name or a space
	return out

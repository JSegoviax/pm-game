extends Node
## Modern, the second game mode (Settings > Game mode, asked at New Game; Jaime, 28 Dec: "Yes, build
## both modes"): the night also saves itself as the reporter goes, on coming into a room, on picking
## something up, on clearing a room, and when evidence goes down the wire. Classic has none of this:
## there only a typewriter saves, and this node does nothing.
##
## An autosave is for somebody who has to stop, not a way back from a death. It writes the same one
## file a typewriter does (GameState.save_game), and the night's end removes it the same way
## (GameState.end_night). What only a typewriter does it doesn't: keeping an hour key or the satchel
## for the reporters to come.
##
## main.gd calls tick() on every frame the reporter is free: no menu, no door, no line holding the
## game. What asked for the save (a line of the night's log) waits here until then, and until
## nothing is going on that a save couldn't put back: a scripted event, an ending's walk, a ceiling
## coming down. What the reporter comes back to is main._come_back_in().

var main: Node3D   # set by main.gd

var due := ""             # what's waiting to be saved: "room", "item", "clear" or "sent"; "" for nothing
var saves := 0            # how many tonight, and how long the last one took (the tests read both)
var last_usec := 0
var _fell := false        # one of the Kept has just gone down: is that the room clear?
var _was_on := false
var _told := false        # said once that it couldn't be saved


func _ready() -> void:
	GameState.logged.connect(_on_logged)


## The night is under way. A new one saves itself as it starts; one picked up is already saved.
func night_began(loaded: bool) -> void:
	due = ""
	_fell = false
	_was_on = loaded and GameState.autosaves()


func _on_logged(e: Dictionary) -> void:
	if main == null or not main._started or not GameState.autosaves():
		return
	match str(e.type):
		"room":
			due = "room"
		"pickup", "lead_found":
			due = "item"
		"dispatch":
			due = "sent"
		"stringer_beaten":
			_fell = true
		"resident_down", "finished":
			if str(e.get("who", "")) != "keeper":   # he only goes down on one knee
				_fell = true


func tick() -> void:
	var on := GameState.autosaves()
	if on != _was_on:
		_was_on = on
		due = "room" if on else ""   # the night begins, or Modern was picked in the middle of one
	if not on:
		return
	if _fell:
		_fell = false
		if not main.hostile_here():
			due = "clear"
	if due != "" and can_save():
		save()


## Whether the night can be put down as it stands and picked up the same.
func can_save() -> bool:
	return main._started and not main._dead and not main._busy and not get_tree().paused \
		and main.player != null and main.player.can_act() and main.player.is_on_floor() \
		and main.last_walk.kind == "" and not main.overturned.turning \
		and (main.story == null or not main.story.playing()) \
		and (main.eggs == null or not main.eggs.press_state in ["falling", "rising"]) \
		and (main.eggs == null or main.eggs.stringer == null or not main.eggs.stringer.busy()) \
		and (main.bath == null or not main.bath.fighting)


func save() -> void:
	var from := Time.get_ticks_usec()
	var why := due
	due = ""
	main.note_downed()
	var auto := {"why": why, "room": str(main._room), "hunt": -1, "queue": []}
	if main.keeper != null and is_instance_valid(main.keeper):
		auto.hunt = int(main.keeper.hunt)
	if main.story != null:
		auto.queue = main.story.waiting()
	var ok := GameState.save_game(main.player.global_position, main.player.rotation.y, main.player.health, auto)
	if ok:
		saves += 1
		main.hud.show_saved()
	last_usec = Time.get_ticks_usec() - from
	GameState.log_event("autosave", {"why": why, "room": auto.room, "ok": ok, "ms": snappedf(last_usec / 1000.0, 0.1)})
	if not _told and (not ok or not OS.is_userfs_persistent()):
		_told = true
		main.hud.flash_hint("This browser isn't keeping saves, so the night will be gone when the page closes." if OS.has_feature("web") \
			else "The night couldn't be saved. The disk may be full.", 8.0)


## Where Continue picks the night up, for the quit screen. "" when a typewriter was the last to save
## it, or nothing has.
static func where_saved() -> String:
	var a: Dictionary = GameState.saved_as
	if a.is_empty() or not GameState.has_save():
		return ""
	var room := str(a.get("room", ""))
	var the := room if room.begins_with("Ashgrove") else "the " + room
	match str(a.get("why", "")):
		"item":
			return "when you picked something up in %s" % the
		"clear":
			return "when you cleared %s" % the
		"sent":
			return "when you sent word home from %s" % the
	return "when you came into %s" % the

extends Node
## Play log, registered as the autoload "PlayLog".
##
## One small, readable text file for every time the game is opened, so Claude can read a play
## session afterwards the way a user research moderator watches one: what the player did, how it
## went, and anything that went wrong. It's on by default; Settings > "Play log" turns it off.
##
## Where it goes (a folder you can see in a file manager, not a hidden one):
##   Linux and Steam Deck  ~/PMLogs        (on the Deck: /home/deck/PMLogs)
##   Windows and macOS     Documents/PMLogs
##   Web (iPad)            the browser's own storage; Menu > Play log > Send the log to Claude (or Save the log)
##
## The file has a summary at the top (rooms and time in each, deaths, saves, errors, frame rate,
## whether the game made any sound), then the timeline. It's rewritten every few seconds, so a
## crash or a force-quit still leaves everything up to that moment.
##
## What's in it: version, device, audio driver and output, volume settings and bus levels, every
## room entered and time spent, items picked up, used and combined, files read, puzzle attempts,
## fights, damage and deaths, typewriter sends and pauses, how each night ended, frame rate every
## 30 seconds and every slow moment, and every Godot error or warning (also the engine's own startup
## lines, where an audio driver failing would show).
##
## It never saves the game (autosave.gd and the typewriters do) and never sends anything anywhere.
##
## R3 on a controller (F9 on a keyboard) marks a moment: a line in the log and a screenshot next to
## it, for "something felt wrong here".

const WebShare := preload("res://scripts/web_share.gd")
const KEEP := 30               # newest session logs kept; older ones are deleted
const WRITE_EVERY := 5.0       # seconds between rewrites of the file
var _write_task := -1          # the rewrite going on off the main thread, if one is
var writes_behind := 0         # how many rewrites have gone that way
const SLOW_FPS := 25           # a second under this many frames counts as slow
const HITCH_MS := 250          # one frame longer than this counts as a hitch
const SLOW_QUIET := 15.0       # at most one slow line this often (the rest are counted)
const MAX_LINES := 20000       # the timeline stops growing past this (the summary keeps counting)
const MAX_TEXT := 140          # long messages are cut to this many characters
const SILENT_DB := -60.0       # quieter than this is no sound at all

## Event types left out of the timeline: too many to read, and the summary covers them.
const QUIET_TYPES := ["resident", "aim_assist"]

const Lore := preload("res://scripts/lore.gd")

## Set by tests: write here instead of the usual folder, and write even without a screen.
var folder_override := ""
var force := false
## Seconds between frame rate lines.
var perf_every := 30.0

var folder := ""
var file_name := ""
var lines: Array[String] = []

var _main: Node = null
var _enabled := false
var _started_ms := Time.get_ticks_msec()
var _started_at := ""
var _header: Array[String] = []
var _dirty := false
var _write_t := 0.0
var _settings_seen := {}
var _engine_lines_done := false
var _marks := 0
var _nights_started := 0
var _audio_failed := false     # the engine's log says every audio driver failed
var _ended := false

# The summary's counts
var _rooms := {}               # room -> {"seconds": float, "visits": int}
var _room := ""
var _room_since := 0.0
var _nights: Array[String] = []    # how each night ended
var _counts := {}              # "pickup" -> n, ...
var _files: Array[String] = []
var _puzzles := {}             # puzzle -> {"tries": n, "solved": bool}
var _errors := 0
var _warnings := 0
var _error_seen := {}          # same error text -> times, so a repeating error doesn't fill the log

# Frame rate
var _perf_t := 0.0
var _sec_t := 0.0
var _sec_frames := 0
var _win_frames := 0
var _win_time := 0.0
var _win_min_fps := 999
var _win_worst_ms := 0.0
var _win_peak_db := -200.0
var _all_frames := 0
var _all_time := 0.0
var _slow_seconds := 0
var _worst_ms := 0.0
var _worst_where := ""
var _slow_quiet_t := 0.0
var _slow_held := 0
var _peak_db := -200.0
var _first_sound := {}         # "effect" / "music" -> true once the first one has been logged
var _mixer_logged := false     # the system mixer's volume and mute for P.M. are in the log
var _mix_stalled := false      # the sound output stopped asking for sound (logged once until it comes back)

# Errors arrive from any thread; they wait here until the main thread writes them.
var _catcher: Catcher = null
var _mutex := Mutex.new()
var _pending: Array = []


## Hands every engine error, warning and printerr to the play log.
class Catcher extends Logger:
	var owner_log: Object

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var what := rationale if rationale != "" else code
		var kind := "WARNING" if error_type == ERROR_TYPE_WARNING else "ERROR"
		if error_type == ERROR_TYPE_SCRIPT:
			kind = "SCRIPT ERROR"
		elif error_type == ERROR_TYPE_SHADER:
			kind = "SHADER ERROR"
		owner_log.queue_error(kind, "%s (%s:%d in %s)" % [what, file.get_file(), line, function])

	func _log_message(message: String, error: bool) -> void:
		if error:
			owner_log.queue_error("ERROR", message.strip_edges())


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _started_at == "":
		_started_at = Time.get_datetime_string_from_system(false, true)
	_catcher = Catcher.new()
	_catcher.owner_log = self
	OS.add_logger(_catcher)
	GameState.logged.connect(_on_event)
	GameState.settings_saved.connect(_on_settings_saved)
	_settings_seen = GameState.settings.duplicate()
	if GameState.handed_over:
		return  # this copy started silent and handed over to a second one, which writes the log
	start()


func _exit_tree() -> void:
	end_session("closed")
	if _catcher != null:
		OS.remove_logger(_catcher)
		_catcher = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		end_session("quit")
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		write()   # the Deck's Steam button, or a phone putting the browser away


## Whether a log is being written: the setting, and a real screen (tests set `force`).
func enabled() -> bool:
	if not bool(GameState.settings.get("play_log", true)):
		return false
	return force or DisplayServer.get_name() != "headless"


## Starts this session's file. Called at launch, and again if the setting is switched back on.
func start() -> void:
	if _enabled and file_name != "" and (folder_override == "" or folder == folder_override):
		return   # already writing this session
	_enabled = enabled()
	if not _enabled:
		return
	if _started_at == "":
		_started_at = Time.get_datetime_string_from_system(false, true)
	folder = folder_override if folder_override != "" else pick_folder()
	if file_name == "":
		var d := Time.get_datetime_dict_from_system()
		file_name = "PM-play-%04d-%02d-%02d_%02d%02d%02d.txt" % [d.year, d.month, d.day, d.hour, d.minute, d.second]
	_header = _describe()
	_prune()
	add("session", "game opened" if lines.is_empty() else "play log switched on")
	write()


## The folder for play logs: one you can see in a file manager.
static func pick_folder() -> String:
	if OS.has_feature("web"):
		return _user_folder()
	var base := ""
	if OS.get_name() in ["Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]:
		base = OS.get_environment("HOME")
	if base == "":
		base = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if base != "":
		var f := base.path_join("PMLogs")
		if DirAccess.make_dir_recursive_absolute(f) == OK:
			return f
	return _user_folder()


static func _user_folder() -> String:
	var f := ProjectSettings.globalize_path("user://play_logs")
	DirAccess.make_dir_recursive_absolute(f)
	return f


func path() -> String:
	return folder.path_join(file_name) if file_name != "" else ""


## The path as a person would type it, with ~ for the home folder.
func pretty_path() -> String:
	var p := path()
	var home := OS.get_environment("HOME")
	if home != "" and p.begins_with(home):
		return "~" + p.substr(home.length())
	return p


# ---------------------------------------------------------------- what the game tells it

## A night is starting (or a paused one picked up again). Called by main.gd.
func night_began(main: Node, resumed: bool) -> void:
	_main = main
	_nights_started += 1
	add("night", "%s: reporter #%d, %s, seed %d%s" % [
		"Continued a paused night" if resumed else "New night",
		int(GameState.meta.get("reporter", 0)), _mode_name(), GameState.night_seed,
		", health %d" % main.player.health if main.get("player") != null else ""])
	# The camera picks the first room once the night has started
	for i in 3:
		await get_tree().process_frame
	var room := _screen()
	if room != "" and _room == "":
		_enter_room(room)
		add("room", "Starts in %s" % room)


## The title screen is up. Called by main.gd.
func title_screen() -> void:
	_leave_room()
	_main = null
	add("menu", "Title screen")


## A free line from anywhere in the game.
func note(text: String) -> void:
	add("note", text)


## Marks this moment for review: a line and a screenshot next to the log.
func mark(reason := "marked by the player") -> void:
	if not _enabled:
		return
	_marks += 1
	var shot := file_name.get_basename() + "_mark%d.png" % _marks
	add("MARK", "#%d %s%s. Screenshot: %s" % [_marks, reason, _where(), shot])
	write()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(folder.path_join(shot))
	if _main != null and is_instance_valid(_main) and _main.get("hud") != null:
		_main.hud.flash_hint("Marked #%d. Tell Claude what you saw." % _marks, 4.0)


## Called from any thread by the Catcher.
func queue_error(kind: String, text: String) -> void:
	_mutex.lock()
	if _pending.size() < 500:
		_pending.append([kind, text])
	_mutex.unlock()


func _on_settings_saved() -> void:
	var changes := []
	for k in GameState.settings:
		if str(_settings_seen.get(k)) != str(GameState.settings[k]):
			changes.append("%s %s -> %s" % [k, _val(_settings_seen.get(k)), _val(GameState.settings[k])])
	_settings_seen = GameState.settings.duplicate()
	if changes.is_empty():
		return
	var on := enabled()
	if on and not _enabled:
		start()
	if _enabled:
		add("settings", ", ".join(changes) + ". " + _bus_levels())
		if not on:
			add("session", "play log switched off")
			write()
			_enabled = false


## A setting's value as it reads in the menu (whole numbers without ".0").
static func _val(v) -> String:
	if typeof(v) == TYPE_FLOAT and v == floorf(v):
		return str(int(v))
	return str(v)


func _on_event(e: Dictionary) -> void:
	var type: String = e.get("type", "")
	_count(type, e)
	if type in QUIET_TYPES:
		return
	var text := _describe_event(type, e)
	if text != "":
		add(type, text)


func _count(type: String, e: Dictionary) -> void:
	_counts[type] = int(_counts.get(type, 0)) + 1
	match type:
		"room":
			_enter_room(str(e.get("room", "")))
		"file":
			var id := str(e.get("id", ""))
			if not _files.has(id):
				_files.append(id)
		"solved":
			var p := str(e.get("puzzle", ""))
			var d: Dictionary = _puzzles.get(p, {"tries": 0, "solved": false})
			d.tries = int(d.tries) + 1
			d.solved = true
			_puzzles[p] = d
		"puzzle_try":
			var p := str(e.get("puzzle", ""))
			var d: Dictionary = _puzzles.get(p, {"tries": 0, "solved": false})
			d.tries = int(d.tries) + 1
			_puzzles[p] = d
		"missing":
			_leave_room()
			_nights.append(str(e.get("cause", "")))
		"paused", "quit_to_title":
			_leave_room()


## One readable sentence for an event, or "" to leave it out.
func _describe_event(type: String, e: Dictionary) -> String:
	match type:
		"night_start":
			return ""   # night_began() writes the fuller line
		"room":
			return "Entered %s" % e.get("room", "?")
		"pickup":
			return "Picked up %s" % GameState.item_name(str(e.get("id", "")))
		"item_box":
			return "Opened an item box in %s (%s in it)" % [e.get("room", "?"), e.get("in_box", "?")]
		"box_put":
			return "Put %s in the item box" % GameState.item_name(str(e.get("id", "")))
		"box_take":
			return "Took %s out of the item box" % GameState.item_name(str(e.get("id", "")))
		"left_item":
			return "Left %s on the floor (swap)" % GameState.item_name(str(e.get("id", "")))
		"pickup_screen":
			var chose := str(e.get("chose", ""))
			if chose == "leave":
				return "Left %s where it was" % GameState.item_name(str(e.get("id", "")))
			return ""
		"use":
			return "Used %s (health %s)" % [GameState.item_name(str(e.get("id", ""))), e.get("health", "?")]
		"combine":
			var made = e.get("makes", e.get("swings", ""))
			return "Combined %s with %s -> %s" % [GameState.item_name(str(e.get("a", ""))), GameState.item_name(str(e.get("b", ""))), made]
		"file":
			return "Read file: \"%s\" (in %s)" % [_file_title(str(e.get("id", ""))), e.get("room", "?")]
		"reread":
			return "Reread a file in the folder: %s" % _file_title(str(e.get("id", "")))
		"solved":
			return "SOLVED puzzle: %s" % e.get("puzzle", "?")
		"puzzle_try":
			return "Puzzle try, not right: %s (%s)" % [e.get("puzzle", "?"), e.get("tried", "")]
		"hurt":
			return "HURT in %s, health now %s" % [e.get("room", "?"), e.get("health", "?")]
		"healed":
			return "Healed, health %s" % e.get("health", "?")
		"shot":
			return "Fired%s, %s rounds left" % [" and hit " + str(e.hit) if str(e.get("hit", "")) != "" else ", missed", e.get("rounds_left", "?")]
		"swing":
			return "Swung %s%s" % [e.get("weapon", ""), " and hit " + str(e.hit) if str(e.get("hit", "")) != "" else ", missed"]
		"missing":
			var cause := str(e.get("cause", ""))
			if cause.begins_with("caught"):
				return "DIED: %s (night lasted %s)" % [cause, clock(GameState.night_time)]
			return "NIGHT ENDED: %s (after %s)" % [cause, clock(GameState.night_time)]
		"dispatch":
			var ids: Array = e.get("ids", [])
			return "TYPEWRITER: sent home %s" % ", ".join(ids.map(func(id) -> String: return GameState.item_name(str(id))))
		"paused":
			return "TYPEWRITER: paused the night (saved here)%s" % _where()
		"autosave":
			return "%s (%s) in %s ms%s" % ["AUTOSAVE" if e.get("ok", true) else "AUTOSAVE FAILED", e.get("why", "?"), e.get("ms", "?"), _where()]
		"quit_to_title":
			return "Quit to title without saving%s" % _where()
		"message", "hint":
			return "%s%s: \"%s\"" % ["Message" if type == "message" else "Hint", " (%s)" % e.who if e.has("who") else "", _cut(str(e.get("text", "")).replace("\n", " / "))]
		"menu":
			var title := str(e.get("title", ""))
			var opts: Array = e.get("options", [])
			return "Menu \"%s\": %s" % [title, _cut(" | ".join(opts))]
		"picked":
			return "Chose: %s" % e.get("option", "cancelled")
		"flag":
			return "MARK #%s (run report screenshot %s)" % [e.get("n", "?"), e.get("screenshot", "")]
	# Anything else: its name and its details
	var parts := []
	for k in e:
		if k == "t" or k == "type":
			continue
		var v = e[k]
		if typeof(v) == TYPE_FLOAT and v == floorf(v):
			v = int(v)
		parts.append("%s=%s" % [k, _cut(str(v))])
	return (type.replace("_", " ") + " " + " ".join(parts)).strip_edges()


func _file_title(id: String) -> String:
	return str(Lore.FILES.get(id, {}).get("title", id))


func _mode_name() -> String:
	return "story" if GameState.mode == "story" else GameState.mode.replace("_", " ") + " mode"


func _cut(s: String) -> String:
	return s if s.length() <= MAX_TEXT else s.left(MAX_TEXT - 3) + "..."


## " in <room>, health n" while a night is on.
func _where() -> String:
	if _main == null or not is_instance_valid(_main):
		return ""
	var room := str(_main.get("_room")) if _main.get("_room") != null else ""
	var hp = _main.player.health if _main.get("player") != null else null
	return (" in " + room if room != "" else "") + (", health %d" % hp if hp != null else "")


# ---------------------------------------------------------------- rooms

func _enter_room(room: String) -> void:
	_leave_room()
	_room = room
	_room_since = _now()
	var d: Dictionary = _rooms.get(room, {"seconds": 0.0, "visits": 0})
	d.visits = int(d.visits) + 1
	_rooms[room] = d


func _leave_room() -> void:
	if _room == "":
		return
	var spent := _now() - _room_since
	_rooms[_room].seconds = float(_rooms[_room].seconds) + spent
	if _enabled and spent >= 1.0:
		add("room", "Left %s after %s" % [_room, clock(spent)])
	_room = ""


# ---------------------------------------------------------------- frame rate, sound, errors

func _process(delta: float) -> void:
	_drain_errors()
	if not _enabled:
		return
	if not _engine_lines_done:
		_engine_lines_done = true
		_engine_startup_lines()
	_frame(delta)
	_write_t -= delta
	if _write_t <= 0.0:
		_write_t = WRITE_EVERY
		if _dirty:
			_write_behind()


func _frame(delta: float) -> void:
	var ms := delta * 1000.0
	_all_frames += 1
	_all_time += delta
	_win_frames += 1
	_win_time += delta
	_win_worst_ms = maxf(_win_worst_ms, ms)
	var peak := maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0))
	_win_peak_db = maxf(_win_peak_db, peak)
	_peak_db = maxf(_peak_db, peak)
	_watch_mixer()
	_slow_quiet_t -= delta
	if ms > _worst_ms and _all_time > 3.0:
		_worst_ms = ms
		_worst_where = _screen()
	if ms >= HITCH_MS and _all_time > 3.0:
		_slow("hitch: one frame took %d ms" % int(ms))
	_sec_frames += 1
	_sec_t += delta
	if _sec_t >= 1.0:
		var fps := int(round(_sec_frames / _sec_t))
		_win_min_fps = mini(_win_min_fps, fps)
		if fps < SLOW_FPS and _all_time > 3.0:
			_slow_seconds += 1
			_slow("%d fps for a second" % fps)
		_sec_frames = 0
		_sec_t = 0.0
	_perf_t += delta
	if _perf_t >= perf_every:
		_perf_t = 0.0
		add("perf", "%d fps average, lowest second %d fps, worst frame %d ms, %d draw calls, loudest sound %s%s" % [
			int(round(_win_frames / maxf(_win_time, 0.001))), _win_min_fps, int(_win_worst_ms),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), _db(_win_peak_db),
			"" if _screen() == "" else " (" + _screen() + ")"])
		_win_frames = 0
		_win_time = 0.0
		_win_min_fps = 999
		_win_worst_ms = 0.0
		_win_peak_db = -200.0


func _slow(what: String) -> void:
	if _slow_quiet_t > 0.0:
		_slow_held += 1
		return
	add("SLOW", "%s%s%s" % [what, " in " + _screen() if _screen() != "" else "",
		" (and %d more slow moments since the last line)" % _slow_held if _slow_held > 0 else ""])
	_slow_held = 0
	_slow_quiet_t = SLOW_QUIET


## Where the player is, for frame rate lines: the room, or the menu.
func _screen() -> String:
	if _main != null and is_instance_valid(_main) and _main.get("_room") != null:
		return str(_main._room)
	return ""


static func _db(v: float) -> String:
	return "none (silent)" if v <= SILENT_DB else "%d dB" % int(round(v))


func _drain_errors() -> void:
	if _pending.is_empty():
		return
	_mutex.lock()
	var got := _pending.duplicate()
	_pending.clear()
	_mutex.unlock()
	for p in got:
		var kind: String = p[0]
		var text: String = p[1]
		if kind == "WARNING":
			_warnings += 1
		else:
			_errors += 1
		var seen := int(_error_seen.get(text, 0)) + 1
		_error_seen[text] = seen
		if not _enabled:
			continue
		if seen <= 3:
			add(kind, _cut(text) if text.length() > 300 else text)
		elif seen == 4:
			add(kind, "(repeating; counted in the summary from now on) " + _cut(text))
	if _enabled:
		write()


## The engine writes its own log from the very start, before any game script runs. An audio driver
## that fails to start shows up there and nowhere else, so its errors and warnings are copied in.
func _engine_startup_lines() -> void:
	var p := ProjectSettings.globalize_path(str(ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/godot.log")))
	if not FileAccess.file_exists(p):
		return
	var text := FileAccess.get_file_as_string(p)
	if text.length() > 65536:
		text = text.left(65536)
	var found := 0
	var rows := text.split("\n")
	for i in rows.size():
		var l := rows[i].strip_edges()
		if l.begins_with("ERROR:") or l.begins_with("WARNING:") or l.begins_with("USER ERROR:") or l.begins_with("USER WARNING:"):
			var at := rows[i + 1].strip_edges() if i + 1 < rows.size() and rows[i + 1].strip_edges().begins_with("at:") else ""
			add("ENGINE", l + (" " + at if at != "" else ""))
			if l.to_lower().contains("audio drivers failed") or l.to_lower().contains("falling back to the dummy"):
				_audio_failed = true
			found += 1
			if found >= 30:
				break
	if found == 0:
		add("engine", "no errors or warnings while the engine started")


# ---------------------------------------------------------------- the file

func _now() -> float:
	return (Time.get_ticks_msec() - _started_ms) / 1000.0


static func clock(seconds: float) -> String:
	var s := int(seconds)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


## Logs the first sound effect and the first piece of music the game starts, with where it went,
## so a silent session shows whether the game ever tried to make a sound and on what.
func sound_started(kind: String, name: String, bus: String) -> void:
	if not _enabled or _first_sound.has(kind):
		return
	_first_sound[kind] = true
	var i := AudioServer.get_bus_index(bus)
	var level := "missing" if i < 0 else ("%.0f dB%s" % [AudioServer.get_bus_volume_db(i), " MUTED" if AudioServer.is_bus_mute(i) else ""])
	add("sound", "first %s played: %s on the %s bus (%s, Master %.0f dB), driver %s, output \"%s\", last mix %d ms ago" % [
		kind, name, bus, level, AudioServer.get_bus_volume_db(0), AudioServer.get_driver_name(),
		AudioServer.output_device, GameState.SOUND_CHECK.ms_since_mix()])
	if OS.has_feature("web"):
		add("sound", WebShare.audio_summary())


## Notes once when Godot stops mixing sound (the output no longer asks for it), and when it starts again.
func _watch_mixer() -> void:
	if _all_time < 3.0:
		return
	if not _mixer_logged:
		# By now the game's stream is in the system mixer: note its volume and mute there
		_mixer_logged = true
		add("sound", GameState.SOUND_CHECK.mixer_line(GameState.SOUND_CHECK.mixer_state()))
	var ms := GameState.SOUND_CHECK.ms_since_mix()
	if ms > 1000 and not _mix_stalled:
		_mix_stalled = true
		add("sound", "the sound output stopped asking for sound: nothing mixed for %d ms (driver %s, output \"%s\")" % [ms, AudioServer.get_driver_name(), AudioServer.output_device])
		if OS.has_feature("web"):
			add("sound", WebShare.audio_summary())
	elif ms < 200 and _mix_stalled:
		_mix_stalled = false
		add("sound", "the sound output is asking for sound again")


## Adds one line to the timeline: session time, night time (while a night is on), what happened.
func add(kind: String, text: String) -> void:
	if not _enabled:
		return
	_dirty = true
	if lines.size() >= MAX_LINES:
		return
	var night := clock(GameState.night_time) if _main != null and is_instance_valid(_main) else ""
	lines.append("%8s %7s  %-9s %s" % [clock(_now()), night, kind, text])
	if lines.size() == MAX_LINES:
		lines.append("(the timeline is full; the summary above keeps counting)")


## The top of the file: the device, the sound setup and the settings when the game opened.
func _describe() -> Array[String]:
	var out: Array[String] = []
	var win := DisplayServer.window_get_size() if DisplayServer.get_name() != "headless" else Vector2i.ZERO
	var screen := DisplayServer.screen_get_size() if DisplayServer.get_name() != "headless" else Vector2i.ZERO
	out.append("P.M. play log")
	out.append("Game v%s (%s build), Godot %s" % [GameState.VERSION, "test" if OS.is_debug_build() else "release", Engine.get_version_info().string])
	out.append("Opened %s" % _started_at.replace("T", " "))
	out.append("Device: %s %s, %s, GPU %s (%s), screen %dx%d at %s, window %dx%d" % [
		OS.get_name(), OS.get_version(), OS.get_model_name(), RenderingServer.get_video_adapter_name(),
		RenderingServer.get_current_rendering_method(), screen.x, screen.y,
		_refresh(), win.x, win.y])
	var pads := Input.get_connected_joypads().map(func(id) -> String: return Input.get_joy_name(id))
	out.append("Controllers: %s" % (", ".join(pads) if not pads.is_empty() else "none"))
	var steam: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("SteamService")
	out.append("Steam: %s" % (steam.status() if steam != null else "no Steam service"))
	out.append("Audio: driver %s, output \"%s\" (devices: %s), %d Hz, %d ms latency, speakers %s" % [
		AudioServer.get_driver_name(), AudioServer.output_device, ", ".join(AudioServer.get_output_device_list()),
		int(AudioServer.get_mix_rate()), int(AudioServer.get_output_latency() * 1000.0), _speakers()])
	if OS.has_feature("web"):
		out.append(WebShare.audio_summary())
		out.append("Browser controllers: %s" % WebShare.pad_summary())
	if OS.has_environment(GameState.SOUND_CHECK.RETRY_ENV):
		out.append("Sound start: the first start found no sound output, so the game started itself again without Steam's runtime libraries. This is that second start.")
	out.append(GameState.SOUND_CHECK.report())
	out.append("Volume settings: master %s, music %s, effects %s (out of 10). %s" % [
		_val(GameState.settings.get("master")), _val(GameState.settings.get("music")), _val(GameState.settings.get("effects")), _bus_levels()])
	var s := []
	for k in GameState.settings:
		if not k in ["master", "music", "effects"]:
			s.append("%s %s" % [k, _val(GameState.settings[k])])
	out.append("Other settings: " + ", ".join(s))
	out.append("Save folder: %s" % ProjectSettings.globalize_path("user://"))
	out.append("Engine log: %s" % ProjectSettings.globalize_path(str(ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/godot.log"))))
	return out


## What the sound did this session, in one line: the first thing to read when there's no sound.
func _sound_verdict() -> String:
	var driver := AudioServer.get_driver_name()
	var loud := _db(_peak_db)
	if driver == "Dummy" and OS.has_environment(GameState.SOUND_CHECK.RETRY_ENV):
		return "NO AUDIO OUTPUT, even after starting again without Steam's runtime libraries. The silent Dummy driver is in use. The game tried to play sound as loud as %s. See the Sound line in the header." % loud
	if driver == "Dummy" and _audio_failed:
		return "NO WORKING AUDIO OUTPUT. Godot couldn't open the sound device and fell back to its silent Dummy driver, so nothing could be heard (the game tried to play sound as loud as %s). See the ENGINE lines below." % loud
	if driver == "Dummy":
		return "NO AUDIO OUTPUT: the silent Dummy driver is in use (no sound device was opened). The game tried to play sound as loud as %s." % loud
	if _peak_db <= SILENT_DB:
		return "driver %s, but the game itself played no sound (loudest %s). Check the volume settings and buses above." % [driver, loud]
	return "driver %s, output \"%s\", loudest the game played was %s. The game is making sound, so if nothing was heard, it's lost after the game (the device's own volume or output)." % [driver, AudioServer.output_device, loud]


func _refresh() -> String:
	if DisplayServer.get_name() == "headless":
		return "no screen"
	var hz := DisplayServer.screen_get_refresh_rate()
	return "%d Hz" % int(round(hz)) if hz > 0.0 else "unknown Hz"


func _speakers() -> String:
	match AudioServer.get_speaker_mode():
		AudioServer.SPEAKER_MODE_STEREO: return "stereo"
		AudioServer.SPEAKER_SURROUND_31: return "3.1"
		AudioServer.SPEAKER_SURROUND_51: return "5.1"
		AudioServer.SPEAKER_SURROUND_71: return "7.1"
	return "?"


## Every audio bus: its level and whether it's muted.
func _bus_levels() -> String:
	var parts := []
	for i in AudioServer.bus_count:
		var v := AudioServer.get_bus_volume_db(i)
		parts.append("%s %s%s" % [AudioServer.get_bus_name(i), "off" if v <= -79.0 else "%.1f dB" % v, " MUTED" if AudioServer.is_bus_mute(i) else ""])
	return "Buses: " + ", ".join(parts)


## The summary at the top of the file, from everything so far.
func summary() -> Array[String]:
	var out: Array[String] = []
	var room_time := _rooms.duplicate(true)
	if _room != "":
		room_time[_room].seconds = float(room_time[_room].seconds) + _now() - _room_since
	out.append("SUMMARY (%s so far%s)" % [clock(_now()), ", session ended" if _ended else ""])
	var night_lines := _nights.map(func(c: String) -> String: return ("died, " + c) if c.begins_with("caught") else c)
	out.append("Nights: %d played, %d ended%s" % [_nights_started, _nights.size(),
		(": " + "; ".join(night_lines)) if not night_lines.is_empty() else ""])
	var names := room_time.keys()
	names.sort_custom(func(a, b) -> bool: return float(room_time[a].seconds) > float(room_time[b].seconds))
	var rparts := []
	for r in names.slice(0, 15):
		rparts.append("%s %s (%dx)" % [r, clock(room_time[r].seconds), int(room_time[r].visits)])
	if names.size() > 15:
		rparts.append("and %d more" % (names.size() - 15))
	out.append("Rooms by time: " + (", ".join(rparts) if not rparts.is_empty() else "none yet"))
	out.append("Items: %d picked up, %d used, %d combined. Files read: %d%s" % [
		int(_counts.get("pickup", 0)), int(_counts.get("use", 0)), int(_counts.get("combine", 0)), _files.size(),
		(" (" + ", ".join(_files.map(func(id) -> String: return _file_title(id))) + ")") if not _files.is_empty() and _files.size() <= 12 else ""])
	var pparts := []
	for p in _puzzles:
		pparts.append("%s %s after %d %s" % [p, "solved" if _puzzles[p].solved else "not solved", int(_puzzles[p].tries), "try" if int(_puzzles[p].tries) == 1 else "tries"])
	out.append("Puzzles: " + (", ".join(pparts) if not pparts.is_empty() else "none tried"))
	out.append("Fights: hurt %d times, %d shots, %d swings, %d shoves, %d enemies down" % [
		int(_counts.get("hurt", 0)), int(_counts.get("shot", 0)), int(_counts.get("swing", 0)),
		int(_counts.get("shove", 0)), int(_counts.get("resident_down", 0)) + int(_counts.get("keeper_down", 0))])
	out.append("Typewriter: %d sends, %d pauses. Autosaves: %d. Marked moments: %d" % [int(_counts.get("dispatch", 0)), int(_counts.get("paused", 0)), int(_counts.get("autosave", 0)), _marks + int(_counts.get("flag", 0))])
	out.append("Frame rate: %d fps average, %d seconds under %d fps, worst frame %d ms%s" % [
		int(round(_all_frames / maxf(_all_time, 0.001))), _slow_seconds, SLOW_FPS, int(_worst_ms),
		" in " + _worst_where if _worst_where != "" else ""])
	out.append("Sound: " + _sound_verdict())
	out.append("Errors: %d, warnings: %d" % [_errors, _warnings])
	return out


## Rewrites the whole file: header, summary, timeline. Returns once it is on disk.
func write() -> void:
	if not _enabled or file_name == "":
		return
	_wait_for_write()
	_dirty = false
	_store(path(), _whole_text())


## The same, but the disk work happens off the game's own thread: the rewrite every few seconds
## was a hitch on a slow card once a session's log had grown. If the last one is still going,
## this one waits for the next turn.
func _write_behind() -> void:
	if not _enabled or file_name == "":
		return
	if not OS.has_feature("threads"):
		write()
		return
	if _write_task != -1:
		if not WorkerThreadPool.is_task_completed(_write_task):
			return
		WorkerThreadPool.wait_for_task_completion(_write_task)
		_write_task = -1
	_dirty = false
	_write_task = WorkerThreadPool.add_task(_store.bind(path(), _whole_text()))
	writes_behind += 1


func _wait_for_write() -> void:
	if _write_task != -1:
		WorkerThreadPool.wait_for_task_completion(_write_task)
		_write_task = -1


func _whole_text() -> String:
	var head := "\n".join(_header)
	var sum := "\n".join(summary())
	return head + "\n\n" + sum + "\n\n" + "    TIME   NIGHT  WHAT\n" + "\n".join(lines) + "\n"


static func _store(to: String, what: String) -> void:
	var f := FileAccess.open(to, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(what)
	f.close()


## The game is closing: the last lines and the summary.
func end_session(how: String) -> void:
	if _ended:
		return
	_drain_errors()
	_leave_room()
	if _enabled:
		add("session", "game %s after %s" % [how, clock(_now())])
	_ended = true
	write()


## The whole log as text (for copying or downloading it).
func text() -> String:
	write()
	if path() == "" or not FileAccess.file_exists(path()):
		return ""
	return FileAccess.get_file_as_string(path())


## The web build: offers the log as a file (the page's Save, or a browser download).
func download() -> bool:
	if not OS.has_feature("web"):
		return false
	var t := text()
	if t == "":
		return false
	WebShare.save(t.to_utf8_buffer(), file_name, "text/plain")
	return true


## The web build on its claude.ai page: puts the log in the page's own data, where Claude reads it.
func send_to_claude() -> bool:
	return WebShare.send_log(text(), file_name)


## Keeps the newest KEEP logs and their screenshots.
func _prune() -> void:
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	var logs: Array = []
	for f in dir.get_files():
		if f.begins_with("PM-play-") and f.ends_with(".txt"):
			logs.append(f.get_basename())
	logs.sort()
	if logs.size() < KEEP:
		return
	var old: Array = logs.slice(0, logs.size() - KEEP + 1)
	for f in dir.get_files():
		for o in old:
			if f.begins_with(o):
				dir.remove(f)
				break


# ---------------------------------------------------------------- marking a moment

func _unhandled_input(event: InputEvent) -> void:
	# The run recorder marks moments itself when it's on; otherwise the play log does
	if event.is_action_pressed("flag_moment") and not event.is_echo() and not Recorder.get("_active"):
		mark()

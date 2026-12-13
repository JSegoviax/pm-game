extends RefCounted
## Makes sure the game can be heard, and says so in the log when it can't.
##
## Godot picks its sound output once, as it starts: PulseAudio first (on the Steam Deck that's
## PipeWire answering as PulseAudio), then ALSA. If both fail it plays everything into a silent
## "Dummy" output, and the game runs with no music and no footsteps at all. That's what a Steam
## Deck showed in Gaming Mode with P.M. added as a non-Steam game.
##
## The usual reason on Linux is the setting Steam hands to programs it starts: LD_LIBRARY_PATH
## points into Steam's own runtime, whose older sound libraries can't reach the Deck's sound
## server. So when the game starts silent, it starts itself again once, with Steam's runtime
## folders taken out of that path and the sound server's address spelled out. The second copy
## never tries again (PM_SOUND_RETRY), so this can't loop.
##
## Every start writes one line beginning "Sound:" to Godot's log
## (~/.local/share/PM-Postmortem/logs/godot.log on the Deck), so a silent start can be read later.

const RETRY_ENV := "PM_SOUND_RETRY"
const DUMMY := "Dummy"


## The output Godot is using: "PulseAudio", "ALSA", or "Dummy" when nothing could be opened.
static func driver() -> String:
	return AudioServer.get_driver_name()


static func has_sound() -> bool:
	return driver() != DUMMY


## Whether a Unix socket (or any file) is at `p`. FileAccess only sees regular files, so ask the system.
static func socket_exists(p: String) -> bool:
	if p == "" or OS.get_name() != "Linux":
		return false
	return OS.execute("test", ["-e", p]) == 0


## True for folders that belong to Steam's runtime, not to the system.
static func is_steam_runtime_path(p: String) -> bool:
	var l := p.to_lower()
	return "steam-runtime" in l or "/ubuntu12_32" in l or "/ubuntu12_64" in l or "steamrt" in l \
		or "pinned_libs" in l


## What to change in the environment before starting again. `env` holds the current values of
## LD_LIBRARY_PATH, XDG_RUNTIME_DIR and PULSE_SERVER ("" when unset), `uid` is the user's id and
## `exists` says whether a path is there. Returns {name: value}; "" means unset it.
static func fixed_env(env: Dictionary, uid: String, exists: Callable) -> Dictionary:
	var out := {}
	var lib: String = env.get("LD_LIBRARY_PATH", "")
	if lib != "":
		var kept: PackedStringArray = []
		for p in lib.split(":", false):
			if not is_steam_runtime_path(p):
				kept.append(p)
		var joined := ":".join(kept)
		if joined != lib:
			out["LD_LIBRARY_PATH"] = joined
	var run_dir: String = env.get("XDG_RUNTIME_DIR", "")
	if run_dir == "" and uid != "":
		run_dir = "/run/user/" + uid
		out["XDG_RUNTIME_DIR"] = run_dir
	if env.get("PULSE_SERVER", "") == "" and run_dir != "":
		var sock := run_dir.path_join("pulse/native")
		if exists.call(sock):
			out["PULSE_SERVER"] = "unix:" + sock
	return out


## Whether this start is one that should try again: Linux, a real window, not a test or the
## editor, not already the second try, and either silent or started by Steam (`steam_paths` is how
## many of Steam's runtime folders are in LD_LIBRARY_PATH) without reaching PulseAudio. The second
## case matters on the Deck: when Steam's libraries keep Godot from PulseAudio, ALSA can still open
## a device nobody listens to (the HDMI port), and the game plays into it with no error at all.
static func should_retry(drv: String, os_name: String, display: String, args: PackedStringArray,
		already_retried: bool, steam_paths := 0) -> bool:
	var silent := drv == DUMMY or (drv != "PulseAudio" and steam_paths > 0)
	if not silent or os_name != "Linux" or display == "headless" or already_retried:
		return false
	for a in args:
		# A chosen driver, a script run (tests, renders) or the editor: leave it alone.
		if a.begins_with("--audio-driver") or a in ["-s", "--script", "-e", "--editor", "--headless", "--doctool"]:
			return false
	return true


## How many of Steam's runtime folders are in LD_LIBRARY_PATH.
static func steam_path_count(lib: String) -> int:
	var n := 0
	for p in lib.split(":", false):
		if is_steam_runtime_path(p):
			n += 1
	return n


## The output in a few words, for the Settings screen: "PulseAudio" or "none (silent)".
static func summary() -> String:
	var d := driver()
	var s := "none (silent)" if d == DUMMY else d
	if OS.has_environment(RETRY_ENV):
		s += ", second start"
	if d != DUMMY and mixer_silent(mixer_state()):
		s += ", but muted for P.M. in the system mixer (Debug > Sound check turns it up)"
	return s


## The line the log gets at every start.
static func report() -> String:
	var steam_paths := steam_path_count(OS.get_environment("LD_LIBRARY_PATH"))
	var run_dir := OS.get_environment("XDG_RUNTIME_DIR")
	var sock := run_dir.path_join("pulse/native") if run_dir != "" else ""
	return "Sound: %s, device %s, %d Hz. Second try: %s. Started by Steam: %s. Steam runtime folders in LD_LIBRARY_PATH: %d. XDG_RUNTIME_DIR %s, PulseAudio socket %s, PULSE_SERVER %s." % [
		driver(), AudioServer.output_device, AudioServer.get_mix_rate(),
		"yes" if OS.has_environment(RETRY_ENV) else "no",
		"yes" if OS.has_environment("SteamAppId") or OS.has_environment("SteamGameId") else "no", steam_paths,
		"set" if run_dir != "" else "not set",
		"found" if socket_exists(sock) else "not found",
		"set" if OS.get_environment("PULSE_SERVER") != "" else "not set"]


## Called once at start. Returns true if a second copy of the game was started; the caller quits.
static func retry_if_silent() -> bool:
	if not should_retry(driver(), OS.get_name(), DisplayServer.get_name(), OS.get_cmdline_args(),
			OS.has_environment(RETRY_ENV), steam_path_count(OS.get_environment("LD_LIBRARY_PATH"))):
		return false
	var env := {}
	for k in ["LD_LIBRARY_PATH", "XDG_RUNTIME_DIR", "PULSE_SERVER"]:
		env[k] = OS.get_environment(k)
	var before := report()
	var uid := ""
	var got := []
	if OS.execute("id", ["-u"], got) == 0 and not got.is_empty():
		uid = str(got[0]).strip_edges()
	var change := fixed_env(env, uid, func(p: String) -> bool: return socket_exists(p))
	for k in change:
		if change[k] == "":
			OS.unset_environment(k)
		else:
			OS.set_environment(k, change[k])
	OS.set_environment(RETRY_ENV, "1")
	var args := OS.get_cmdline_args()
	var user := OS.get_cmdline_user_args()
	if not user.is_empty():
		args.append("--")
		args.append_array(user)
	print("Sound: no usable output found; starting again with %s changed. (%s)" % [", ".join(PackedStringArray(change.keys())), before.trim_prefix("Sound: ")])
	var pid := OS.create_process(OS.get_executable_path(), args)
	if pid <= 0:
		print("Sound: could not start again; carrying on without sound.")
		return false
	return true


# ---------------------------------------------------------------- the Debug menu's sound check

## Milliseconds since Godot last mixed sound. While the game makes sound this stays under about
## 100; a sound output that has stopped asking for sound lets it grow without end.
static func ms_since_mix() -> int:
	return int(AudioServer.get_time_since_last_mix() * 1000.0)


## Everything about the sound path, a line each, for the Debug screen and the play log.
static func status_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	var devices := AudioServer.get_output_device_list()
	out.append("Output: %s, device \"%s\" of %d (%s)" % [summary(), AudioServer.output_device, devices.size(), ", ".join(devices)])
	out.append("%d Hz, %d ms latency, last mix %d ms ago" % [int(AudioServer.get_mix_rate()), int(AudioServer.get_output_latency() * 1000.0), ms_since_mix()])
	var buses: PackedStringArray = []
	for name in ["Master", "Music", "SFX"]:
		var i := AudioServer.get_bus_index(name)
		if i < 0:
			buses.append("%s missing" % name)
		else:
			buses.append("%s %.0f dB%s" % [name, AudioServer.get_bus_volume_db(i), " MUTED" if AudioServer.is_bus_mute(i) else ""])
	out.append("Buses: " + ", ".join(buses))
	out.append(mixer_line(mixer_state()))
	out.append("Game v%s from %s" % [GameState.VERSION, OS.get_executable_path().get_base_dir()])
	out.append("Started by Steam: %s, Steam runtime folders in LD_LIBRARY_PATH: %d, second start: %s" % [
		"yes" if OS.has_environment("SteamAppId") or OS.has_environment("SteamGameId") else "no",
		steam_path_count(OS.get_environment("LD_LIBRARY_PATH")), "yes" if OS.has_environment(RETRY_ENV) else "no"])
	return out


## A plain one-second tone, made here so the check needs nothing else in the game to work.
static func test_tone(seconds := 1.0, hz := 440.0) -> AudioStreamWAV:
	var rate := 22050
	var n := int(seconds * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := minf(1.0, minf(t * 40.0, (seconds - t) * 40.0))
		data.encode_s16(i * 2, int(sin(TAU * hz * t) * env * 0.5 * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


## What a test tone showed, in words: `peak_db` is the loudest the main bus got while it played,
## `mixing` whether Godot kept mixing all the while.
static func verdict(peak_db: float, mixing: bool, mixer := {}) -> String:
	if driver() == DUMMY:
		return "The test sound played into the silent Dummy output: the game found no way to the speakers."
	if not mixing:
		return "The test sound never left the game: the sound output (%s) stopped asking for sound, so nothing is mixed." % driver()
	if peak_db <= -60.0:
		return "The game mixed the test sound but it came out silent: a volume or mute in the game is at zero."
	if mixer_silent(mixer):
		return "The test sound left the game at %d dB, but the system mixer has P.M. muted, at 0%% or paused, so nothing reaches the speakers. Press Turn P.M. up in the system mixer." % int(round(peak_db))
	return "The test sound left the game at %d dB on %s, device \"%s\". If you heard nothing, it is lost after the game: try Next sound output." % [int(round(peak_db)), driver(), AudioServer.output_device]


## The next output device in the list after the current one ("Default" comes round again).
static func next_device() -> String:
	var list := AudioServer.get_output_device_list()
	if list.is_empty():
		return AudioServer.output_device
	var i := list.find(AudioServer.output_device)
	return list[(i + 1) % list.size()]


# ---------------------------------------------------------------- the system's own mixer (Linux)
#
# On Linux the sound server (PipeWire on the Deck) keeps a volume and a mute switch for every
# program, remembered by name from one start to the next. If "P.M." was ever turned down to 0 or
# muted there, every later start is silent too, though the game plays at full volume. Godot can't
# see that, so ask the server with pactl, and let the player turn it back up from the sound check.

## Runs pactl with Steam's libraries out of the way and English output; {"code", "text"}.
static func _pactl(args: Array) -> Dictionary:
	if OS.get_name() != "Linux":
		return {"code": -1, "text": ""}
	var out := []
	var code := OS.execute("env", ["-u", "LD_LIBRARY_PATH", "LC_ALL=C", "pactl"] + args, out, true)
	return {"code": code, "text": "".join(out)}


## Finds this game's stream in `pactl list sink-inputs` text: by process id, else by `app_name`.
## Returns {} when it isn't there, else {id, muted, volume (percent), sink, corked}.
static func parse_sink_inputs(text: String, pid: int, app_name: String) -> Dictionary:
	var found := {}
	for block in text.split("Sink Input #").slice(1):
		var by_pid := ('application.process.id = "%d"' % pid) in block
		var by_name := ('application.name = "%s"' % app_name) in block
		if not (by_pid or (by_name and found.is_empty())):
			continue
		var d := {"id": int(block.get_slice("\n", 0).strip_edges()), "muted": false, "volume": -1, "sink": "", "corked": false}
		for line in block.split("\n"):
			var l := line.strip_edges()
			if l.begins_with("Mute:"):
				d.muted = l.ends_with("yes")
			elif l.begins_with("Corked:"):
				d.corked = l.ends_with("yes")
			elif l.begins_with("Sink:"):
				d.sink = l.trim_prefix("Sink:").strip_edges()
			elif l.begins_with("Volume:") and d.volume < 0:
				var m := RegEx.create_from_string("(\\d+)%").search(l)
				if m:
					d.volume = int(m.get_string(1))
		found = d
		if by_pid:
			break
	return found


## What the system's mixer has for this game: {"found": bool, "why", and the fields above,
## plus "sink_name" and "default_sink"}.
static func mixer_state() -> Dictionary:
	if OS.get_name() != "Linux":
		return {"found": false, "why": "not on Linux"}
	var r := _pactl(["list", "sink-inputs"])
	if r.code != 0:
		return {"found": false, "why": "couldn't ask the sound server (pactl %d)" % r.code}
	var d := parse_sink_inputs(r.text, OS.get_process_id(), str(ProjectSettings.get_setting("application/config/name", "P.M.")))
	if d.is_empty():
		return {"found": false, "why": "P.M.'s stream isn't listed"}
	d["found"] = true
	d["default_sink"] = str(_pactl(["get-default-sink"]).text).strip_edges()
	d["sink_name"] = d.sink
	for line in str(_pactl(["list", "sinks", "short"]).text).split("\n"):
		var cols := line.split("\t")
		if cols.size() > 1 and cols[0] == d.sink:
			d["sink_name"] = cols[1]
	return d


## True when the mixer is what keeps the game silent: muted, at 0%, or paused (corked).
static func mixer_silent(m: Dictionary) -> bool:
	return m.get("found", false) and (m.muted or m.volume == 0 or m.corked)


static func mixer_line(m: Dictionary) -> String:
	if not m.get("found", false):
		return "System mixer: %s" % m.get("why", "unknown")
	var s := "System mixer: P.M. %s at %d%%%s, to %s" % ["MUTED" if m.muted else "not muted", m.volume,
		", PAUSED" if m.corked else "", m.sink_name]
	if m.default_sink != "" and m.default_sink != m.sink_name:
		s += " (the default is %s)" % m.default_sink
	return s


## Unmutes the game's stream, sets it to 100% and sends it to the default output. Returns what happened.
static func mixer_turn_up() -> String:
	var m := mixer_state()
	if not m.get("found", false):
		return "Couldn't change the system mixer: %s." % m.get("why", "unknown")
	var id := str(m.id)
	var ok: bool = _pactl(["set-sink-input-mute", id, "0"]).code == 0
	ok = _pactl(["set-sink-input-volume", id, "100%"]).code == 0 and ok
	if m.default_sink != "" and m.default_sink != m.sink_name:
		ok = _pactl(["move-sink-input", id, m.default_sink]).code == 0 and ok
	var after := mixer_state()
	return ("Turned P.M. up in the system mixer. " if ok else "The system mixer refused part of that. ") + mixer_line(after) + "."

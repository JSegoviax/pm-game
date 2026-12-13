extends SceneTree
## Headless test: the game makes sound, and a silent start on a Steam Deck tries again with
## Steam's runtime libraries out of the way.
## Run: godot --headless --path . -s tests/test_sound.gd
const SC := preload("res://scripts/sound_check.gd")
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

const DECK_LIB := "/home/deck/.local/share/Steam/ubuntu12_32/steam-runtime/pinned_libs_32:/home/deck/.local/share/Steam/ubuntu12_32/steam-runtime/pinned_libs_64:/usr/lib/x86_64-linux-gnu:/home/deck/.local/share/Steam/ubuntu12_32/steam-runtime/lib/x86_64-linux-gnu:/home/deck/.local/share/Steam/ubuntu12_64"

func _initialize() -> void:
	# --- when to try again
	var game := PackedStringArray(["--path", "/home/deck/PM"])
	check(SC.should_retry("Dummy", "Linux", "X11", PackedStringArray(), false), "a silent start on Linux tries again")
	check(SC.should_retry("Dummy", "Linux", "Wayland", game, false), "a silent start under Gamescope (Wayland) tries again")
	check(not SC.should_retry("PulseAudio", "Linux", "X11", game, false), "a start with sound carries on")
	check(not SC.should_retry("ALSA", "Linux", "X11", game, false), "a start with ALSA sound carries on")
	check(SC.should_retry("ALSA", "Linux", "X11", game, false, SC.steam_path_count(DECK_LIB)), "a Steam start that only reached ALSA tries again (the Deck can open its HDMI port and play into nothing)")
	check(not SC.should_retry("PulseAudio", "Linux", "X11", game, false, SC.steam_path_count(DECK_LIB)), "a Steam start that reached PulseAudio carries on")
	check(not SC.should_retry("ALSA", "Linux", "X11", game, true, SC.steam_path_count(DECK_LIB)), "...and the second try never tries again")
	check(SC.steam_path_count(DECK_LIB) == 4 and SC.steam_path_count("/usr/lib") == 0, "Steam's runtime folders are counted (got %d)" % SC.steam_path_count(DECK_LIB))
	check(not SC.should_retry("Dummy", "Linux", "X11", game, true), "the second try never tries again")
	check(not SC.should_retry("Dummy", "Windows", "Windows", game, false), "only Linux tries again")
	check(not SC.should_retry("Dummy", "Linux", "headless", game, false), "headless runs don't try again")
	check(not SC.should_retry("Dummy", "Linux", "X11", PackedStringArray(["-s", "tests/test_sound.gd"]), false), "script runs (tests, renders) don't try again")
	check(not SC.should_retry("Dummy", "Linux", "X11", PackedStringArray(["--audio-driver", "Dummy"]), false), "a chosen sound driver is left alone")
	check(not SC.should_retry("Dummy", "Linux", "X11", PackedStringArray(["-e"]), false), "the editor doesn't try again")

	# --- what changes for the second try
	var yes := func(_p: String) -> bool: return true
	var no := func(_p: String) -> bool: return false
	var c: Dictionary = SC.fixed_env({"LD_LIBRARY_PATH": DECK_LIB, "XDG_RUNTIME_DIR": "/run/user/1000", "PULSE_SERVER": ""}, "1000", yes)
	check(c.get("LD_LIBRARY_PATH", "?") == "/usr/lib/x86_64-linux-gnu", "Steam's runtime folders are taken out of LD_LIBRARY_PATH, the system's stay (got %s)" % c.get("LD_LIBRARY_PATH", "?"))
	check(c.get("PULSE_SERVER", "") == "unix:/run/user/1000/pulse/native", "the sound server's address is spelled out when its socket is there")
	check(not c.has("XDG_RUNTIME_DIR"), "a set XDG_RUNTIME_DIR is kept")
	var only_steam: Dictionary = SC.fixed_env({"LD_LIBRARY_PATH": "/home/deck/.steam/steam/ubuntu12_64/steam-runtime/usr/lib", "XDG_RUNTIME_DIR": "", "PULSE_SERVER": ""}, "1000", yes)
	check(only_steam.get("LD_LIBRARY_PATH", "?") == "", "a path that's only Steam's runtime is cleared")
	check(only_steam.get("XDG_RUNTIME_DIR", "") == "/run/user/1000", "a missing XDG_RUNTIME_DIR is filled in from the user id")
	check(only_steam.get("PULSE_SERVER", "") == "unix:/run/user/1000/pulse/native", "...and the socket is looked for there")
	var no_sock: Dictionary = SC.fixed_env({"LD_LIBRARY_PATH": "/usr/lib", "XDG_RUNTIME_DIR": "/run/user/1000", "PULSE_SERVER": ""}, "1000", no)
	check(no_sock.is_empty(), "nothing to change on a clean system with no socket")
	var set_server: Dictionary = SC.fixed_env({"LD_LIBRARY_PATH": "", "XDG_RUNTIME_DIR": "/run/user/1000", "PULSE_SERVER": "tcp:host"}, "1000", yes)
	check(not set_server.has("PULSE_SERVER"), "a PULSE_SERVER already set is kept")
	check(SC.is_steam_runtime_path("/home/deck/.local/share/Steam/ubuntu12_32/steam-runtime/pinned_libs_64"), "pinned_libs folders count as Steam's")
	check(not SC.is_steam_runtime_path("/usr/lib/x86_64-linux-gnu"), "system folders don't count as Steam's")

	# --- the log line
	var line: String = SC.report()
	check(line.begins_with("Sound: ") and "Steam runtime folders" in line, "every start can write a Sound line to the log (%s)" % line)

	# --- the game itself makes sound: the title music and a footstep reach the speakers' bus.
	# Headless runs use Godot's silent Dummy output, which still mixes, so the levels can be read.
	await process_frame
	var gs = root.get_node("GameState")
	var saved: Dictionary = gs.settings.duplicate()
	gs.settings.master = 8
	gs.settings.music = 8
	gs.settings.effects = 8
	gs.apply_settings()
	var music = root.get_node("Music")
	for i in 900:
		if music._players.has("title"): break
		await process_frame
	music.title()
	var master := AudioServer.get_bus_index("Master")
	var peak := -200.0
	for i in 240:
		await process_frame
		peak = maxf(peak, maxf(AudioServer.get_bus_peak_volume_left_db(master, 0), AudioServer.get_bus_peak_volume_right_db(master, 0)))
	check(peak > -40.0, "the title music is heard on the main bus (peak %.1f dB)" % peak)
	music.mode = "idle"
	for p in music._players.values():
		p.stop()
	music._sting.stop()
	for i in 30: await process_frame
	root.get_node("Sfx").play("step_tile")
	peak = -200.0
	for i in 30:
		await process_frame
		peak = maxf(peak, maxf(AudioServer.get_bus_peak_volume_left_db(master, 0), AudioServer.get_bus_peak_volume_right_db(master, 0)))
	check(peak > -50.0, "a footstep is heard on the main bus (peak %.1f dB)" % peak)
	gs.settings = saved
	gs.apply_settings()

	# --- the Debug sound check: its status, its test tone and its verdicts
	var lines: PackedStringArray = SC.status_lines()
	check(lines.size() == 6 and "Output:" in lines[0] and "Buses: Master" in lines[2] and "System mixer:" in lines[3] and "Game v" in lines[4] and "Started by Steam" in lines[5],
		"the sound check lists output, timing, buses and Steam (%s)" % " | ".join(lines))
	var tone: AudioStreamWAV = SC.test_tone()
	check(tone.data.size() == 22050 * 2 and tone.mix_rate == 22050, "the test tone is one second long")
	var tp := AudioStreamPlayer.new()
	tp.stream = tone
	root.add_child(tp)
	tp.play()
	peak = -200.0
	for i in 30:
		await process_frame
		peak = maxf(peak, maxf(AudioServer.get_bus_peak_volume_left_db(master, 0), AudioServer.get_bus_peak_volume_right_db(master, 0)))
	check(peak > -20.0, "the test tone is heard on the main bus (peak %.1f dB)" % peak)
	tp.queue_free()
	check(SC.ms_since_mix() < 500, "Godot keeps mixing while the game runs (%d ms)" % SC.ms_since_mix())
	check("Dummy" in SC.verdict(-10.0, true), "in tests (Dummy output) the verdict names the silent output")
	check(SC.next_device() in AudioServer.get_output_device_list(), "the next output is one of the outputs")
	check(gs.settings.has("sound_device") and gs.settings.sound_device == "", "the sound output setting starts at the default")
	check(gs.VERSION == str(ProjectSettings.get_setting("application/config/version")),
		"the version the game shows (%s) matches project.godot (%s)" % [gs.VERSION, ProjectSettings.get_setting("application/config/version")])
	# --- the system mixer: a stream muted or at 0% there is silent whatever the game plays
	var listing := """Sink Input #12
	Driver: protocol-native.c
	Sink: 45
	Corked: no
	Mute: no
	Volume: front-left: 65536 / 100% / 0.00 dB,   front-right: 65536 / 100% / 0.00 dB
	Properties:
		application.name = "Firefox"
		application.process.id = "100"
Sink Input #53
	Driver: PipeWire
	Sink: 47
	Corked: no
	Mute: yes
	Volume: front-left: 0 /   0% / -inf dB,   front-right: 0 /   0% / -inf dB
	Properties:
		application.name = "P.M."
		application.process.id = "556"
"""
	var mine: Dictionary = SC.parse_sink_inputs(listing, 556, "P.M.")
	check(mine.get("id") == 53 and mine.muted and mine.volume == 0 and mine.sink == "47", "the game's stream is found in the mixer, muted at 0%% (%s)" % [mine])
	check(SC.parse_sink_inputs(listing, 999, "P.M.").get("id") == 53, "found by name when the process id doesn't match")
	check(SC.parse_sink_inputs(listing, 999, "Other").is_empty(), "nothing found when it isn't there")
	mine["found"] = true
	check(SC.mixer_silent(mine), "a muted stream counts as silent")
	mine.muted = false; mine.volume = 80
	check(not SC.mixer_silent(mine), "a stream at 80% doesn't")
	mine.muted = true; mine.sink_name = "speaker"; mine.default_sink = "speaker"
	check("MUTED" in SC.mixer_line(mine), "the mixer line says MUTED (%s)" % SC.mixer_line(mine))
	check(SC.mixer_line({"found": false, "why": "x"}) == "System mixer: x", "an unreadable mixer says why")
	var log = root.get_node("PlayLog")
	check(log.has_method("sound_started"), "the play log can note the first sound played")

	print("RESULT %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)

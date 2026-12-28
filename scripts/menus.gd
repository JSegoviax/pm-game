extends Node
## The pause menu, Settings and Controls, and putting a night aside.
## Owned by main.gd. Menus use the HUD's menu, so they look like every other menu in the game.

var main: Node   # set by main.gd

## How each setting reads in the menu, in order.
const WebShare := preload("res://scripts/web_share.gd")
const ROWS := [
	["master", "Volume"], ["music", "Music"], ["effects", "Sound effects"], ["sound", "Sound"],
	["brightness", "Brightness"], ["less_flash", "Reduce flashing"], ["fullscreen", "Full screen"], ["direct_keys", "WASD"], ["direct_move", "Stick movement"], ["rumble", "Rumble"], ["aim_assist", "Aim assist"],
	["autosave", "Game mode"], ["intro", "Intro"], ["show_stats", "Performance stats"], ["play_log", "Play log"], ["record_runs", "Save run reports"],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.apply_settings()


var holding := false   # the pause menu is up: everything stands still (main.gd _live_on)

# ---------------------------------------------------------------- pause

## Menu (Start) or Esc during a night. Everything waits while it's open.
func pause() -> void:
	var hud: CanvasLayer = main.hud
	main._busy = true
	holding = true
	get_tree().paused = true
	GameState.log_event("pause_menu", {})
	var done := false
	var sel := 0
	while not done:
		var opts := ["Resume"]
		if main.has_method("open_map"):
			opts.append("Map")
		opts.append_array(["Controls", "Settings", sound_label()])
		if PlayLog.enabled():
			opts.append("Play log")
		if GameState.debug_tools() and main.has_method("_debug_menu"):
			opts.append("Debug")
		if GameState.mode in GameState.SUSPEND_MODES and str(main.last_walk.kind) == "":   # not on the way out
			opts.append("Suspend the night")   # the endgame's own save: picked up once
		opts.append("Quit to title")
		var i: int = await hud.choose_at("Paused", opts, true, _status(), sel)
		sel = 0
		var pick: String = opts[i] if i >= 0 else "Resume"
		if pick.begins_with("Sound: "):   # (the key may have changed the label meanwhile)
			GameState.toggle_sound()
			sel = i
			continue
		match pick:
			"Map":
				await main.open_map()
			"Controls":
				await controls()
			"Settings":
				await settings()
			"Play log":
				await play_log()
			"Debug":
				if await main._debug_menu(true):
					return   # Go to a room: you're already back in the game, somewhere else
			"Suspend the night":
				var c: int = await hud.choose("Suspend and return to the title?", ["Keep playing", "Suspend"], true,
					"You can pick up from here once. The suspended night is gone as soon as you continue it.")
				if c == 1:
					await suspend()
					return
			"Quit to title":
				# Only a typewriter saves: it's how the reporter sends word home. Quitting from
				# here keeps nothing from after the last typewriter. In Modern the night has saved
				# itself along the way, and the screen says where it picks up.
				var kept: String = main.autosave.where_saved()
				if kept != "" or GameState.autosaves():
					var ask := "The night was last saved %s. Continue the night picks up there." % kept if kept != "" else \
						("Nothing is saved since you last paused at a typewriter. Continue the night picks up there." if GameState.has_save() \
						else "Tonight hasn't been saved yet. Quitting now ends it.")
					if await hud.choose("Quit to the title?", ["Keep playing", "Quit to title"], true, ask) == 1:
						await leave()
						return
					continue
				var why := "Nothing is saved since you last paused at a typewriter. Continue the night picks up there." \
					if GameState.has_save() else \
					"Only a typewriter saves the night. Reporter #%d's night won't be kept, and nothing you haven't sent home will reach the office." % int(GameState.meta.reporter)
				var c: int = await hud.choose("Quit without saving?", ["Keep playing", "Quit to title"], true, why)
				if c == 1:
					await leave()
					return
			_:
				done = true
	holding = false
	get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3


## Where you are and how you're doing, under the pause menu's title.
func _status() -> String:
	var lines := [
		"Reporter #%d    %s    %s" % [int(GameState.meta.reporter), main._room, GameState.clock_time()],
		"Condition: %s" % main.player.condition(),
	]
	if GameState.mode == "long_night":
		lines.append("The Long Night: the last bell was %s. Dawn is about %d minutes away." % [main.endgame.hour_name(), ceili(maxf(0.0, 960.0 - GameState.night_time) / 60.0)])
	elif GameState.mode == "hardcore":
		lines.append("Ink ribbons: %d" % GameState.ribbons)
	elif GameState.mode == "overturned":
		lines.append(main.overturned.status_line())
	if not GameState.worn_names().is_empty():
		lines.append("Wearing: %s." % _and(GameState.worn_names()))
	var carried: int = GameState.leads.size()
	if carried > 0:
		lines.append("%d %s in your notebook, not sent yet." % [carried, "lead" if carried == 1 else "leads"])
	return "\n".join(lines)


static func _and(names: Array) -> String:
	return " and ".join(names)


## New Game asks which way the game saves. False if they backed out. It's a setting, so it can be
## changed any time (Settings > Game mode), and every save from before there were two is Classic.
const MODES := ["Classic", "Modern"]
const MODE_NOTES := "Classic: only a typewriter saves, as in the old survival horror games. Close the game anywhere else and you lose what came after." \
	+ "\n\nModern: the game also saves when you enter a room, pick something up or clear a room. If you die, that reporter is still gone." \
	+ "\n\nYou can change it later in Settings."

func pick_mode() -> bool:
	var hud: CanvasLayer = main.hud
	var i: int = await hud.choose_at("Game mode", MODES, true, MODE_NOTES, 1 if GameState.settings.autosave else 0)
	if i < 0:
		return false
	if GameState.settings.autosave != (i == 1):
		GameState.settings.autosave = i == 1
		GameState.save_settings()
	return true


## The typewriter's "Pause the night": saves where the reporter stands and goes back to the
## title. Death still ends the night.
func suspend() -> void:
	GameState.log_event("paused", {})
	main.note_downed()
	GameState.save_game(main.player.global_position, main.player.rotation.y, main.player.health)
	Recorder.finish("paused")
	get_tree().paused = false
	await main.hud.fade(1.0, 0.8).finished
	get_tree().reload_current_scene()


## Quit to title from the pause menu: nothing new is saved. A typewriter pause from earlier
## tonight is still there to continue from.
func leave() -> void:
	GameState.log_event("quit_to_title", {})
	Recorder.finish("quit")
	get_tree().paused = false
	await main.hud.fade(1.0, 0.8).finished
	GameState.pending = ""
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- the play log

## Menu > Play log: where this session's log is, and ways to hand it to Claude.
func play_log() -> void:
	var hud: CanvasLayer = main.hud
	while true:
		var opts := ["Mark this moment"]
		if OS.has_feature("web"):
			if WebShare.available():
				opts.append("Send the log to Claude")
				opts.append("Save the log")
			else:
				opts.append("Download the log")
		elif DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
			opts.append("Copy the log")
		opts.append("Back")
		var where := "This session's log is saved as you play:\n%s" % PlayLog.pretty_path() if not OS.has_feature("web") \
			else ("This session's log is kept in the browser. Send it straight to Claude, or save it as a file." if WebShare.available() \
			else "This session's log is kept in the browser. Download it to send it to Claude.")
		var i: int = await hud.choose("Play log", opts, true,
			where + ("\n\n" if WebShare.available() else "\n\nAttach it in Claude Duet so Claude can look at your session. ") \
			+ hud.keys("{flag}") + " marks a moment while you play.")
		var pick: String = opts[i] if i >= 0 else "Back"
		match pick:
			"Mark this moment":
				PlayLog.mark("marked from the pause menu")
				hud.show_message("Marked. Tell Claude what you saw.", 2.5)
				return
			"Send the log to Claude":
				PlayLog.send_to_claude()
				return
			"Download the log", "Save the log":
				PlayLog.download()
				return
			"Copy the log":
				DisplayServer.clipboard_set(PlayLog.text())
				hud.show_message("The log is copied. Paste it into Claude Duet.", 2.5)
				return
			_:
				return


# ---------------------------------------------------------------- settings

## On/off settings whose two states read better as words.
## Settings with named choices. An on/off one names off first; a numbered one names each value from 0.
const CHOICES := {"autosave": MODES, "direct_keys": ["Tank (A and D turn)", "Regular"], "direct_move": ["Tank", "Direct"], "intro": ["Off", "Short", "Full"]}

func sound_label() -> String:
	return _label("sound", "Sound")


func _label(key: String, title: String) -> String:
	var v = GameState.settings[key]
	if CHOICES.has(key):
		return "%s: %s" % [title, CHOICES[key][(1 if v else 0) if typeof(v) == TYPE_BOOL else clampi(int(v), 0, CHOICES[key].size() - 1)]]
	if typeof(v) == TYPE_BOOL:
		return "%s: %s" % [title, "On" if v else "Off"]
	return "%s: %d" % [title, int(v)]


## Settings opens on Controls, which is a page of its own; the settings follow it.
const FIRST := 1

func _labels() -> Array:
	var out := ["Controls"]
	for r in ROWS:
		out.append(_label(r[0], r[1]))
	out.append("Back")
	return out


## Changes one setting: `dir` is -1 or 1 for levels; any change flips an on/off.
func _change(row: int, dir: int) -> void:
	if row < 0 or row >= ROWS.size():
		return
	var key: String = ROWS[row][0]
	var v = GameState.settings[key]
	if typeof(v) == TYPE_BOOL:
		GameState.settings[key] = not v
	elif CHOICES.has(key):
		GameState.settings[key] = posmod(int(v) + dir, CHOICES[key].size())
	else:
		GameState.settings[key] = clampi(int(v) + dir, 0, 10)
	if key in ["master", "music", "effects"] and dir > 0:
		GameState.settings.sound = true   # turned up, so they want to hear it
	if key == "show_stats" and main != null:
		main.hud.set_stats(GameState.settings.show_stats)
	GameState.apply_settings()
	GameState.save_settings()
	if key in ["master", "effects"] and has_node("/root/Sfx"):
		get_node("/root/Sfx").play("ui_move")
	if key == "rumble" and GameState.settings.rumble:
		GameState.rumble(0.4, 0.6, 0.25)


func settings() -> void:
	var hud: CanvasLayer = main.hud
	var sel := 0
	while true:
		hud.adjuster = func(row: int, dir: int) -> Array:
			_change(row - FIRST, dir)
			return _labels()
		var i: int = await hud.choose_at("Settings", _labels(), true, _settings_help(), sel)
		hud.adjuster = Callable()
		if i < 0 or i >= FIRST + ROWS.size():
			return
		sel = i
		if i == 0:
			await controls()
			continue
		# Pressing the button on a row changes it too: a level goes up (and round), an on/off flips.
		var key: String = ROWS[i - FIRST][0]
		if typeof(GameState.settings[key]) != TYPE_BOOL and int(GameState.settings[key]) >= 10:
			GameState.settings[key] = -1
		_change(i - FIRST, 1)


func _settings_help() -> String:
	var help := "Left and right change a setting. Settings are kept even if you start over. Intro: Short plays the whole opening for the first reporter and a short one after."
	help += " Game mode: Classic saves only at a typewriter; Modern also saves as you go."
	help += " Sound output: %s." % GameState.SOUND_CHECK.summary()
	help += " Version %s" % GameState.VERSION
	help += "." if OS.has_feature("web") else ", running from %s." % OS.get_executable_path().get_base_dir()   # a page has no folder
	if not GameState.SOUND_CHECK.has_sound():
		help += " No sound output was found, so the game is silent. The game's log says why."
	return help


# ---------------------------------------------------------------- controls

## What every button does, named for whatever is in the player's hands (hud.keys). Opened from the
## title, from Settings and from the pause menu; Back goes back to whichever it was.
func controls() -> void:
	var hud: CanvasLayer = main.hud
	var direct: bool = hud.walks_direct()
	var rows := []
	if hud.pad:
		rows = [["Walk forward / back", "{move}"], ["Turn", "{turn}"], ["Run", "Hold {run}"], ["Quick turn", "Hold back, tap {run}"]]
		if not hud.touching():   # the on-screen buttons have no sticks
			rows.append(["Left stick", "walk the way you push" if direct else "tank, like the D-pad"])
			# (one row for it, or the last line of the page doesn't fit on the Deck)
			rows.append(["Right stick", "turn, aim, flick down for a quick turn"])
	elif direct:
		rows = [["Walk", "W, A, S, D or the arrow keys"], ["Run", "Hold {run}"]]
	else:
		rows = [["Walk forward / back", "{move} or up/down arrow"], ["Turn", "{turn} or left/right arrow"],
			["Run", "Hold {run}"], ["Quick turn", "Hold back, tap {run}"]]
	rows += [
		["Use, talk, pick up, shove", "{interact}"],
		["Use the best medicine you carry", "{heal}"],
		["Raise a weapon", "Hold {aim}"],
		["Fire or swing (weapon raised)", "{fire}"],
		["Items and notebook", "{inventory}"],
	]
	if main.has_method("open_map"):
		rows.append(["Map", "{map}"])
	# (a controller has no button to spare for the sound, and its page no line)
	rows.append(["Pause", "{pause}, and Sound on or off" if hud.pad else "{pause}"])
	if not hud.pad:
		rows.append(["Sound on or off", "{mute}"])
	if not hud.pad:
		if direct:
			rows.insert(5, ["Turn your aim (weapon raised)", "{turn}"])
		rows.append(["WASD", "walks the way you press. Tank controls are in Settings" if direct else "tank controls. Regular walking is in Settings"])
		if OS.has_feature("web"):
			rows.append(["Controller", WebShare.pad_line()])
	var lines := []
	for r in rows:
		lines.append("%s:  %s" % [r[0], hud.keys(r[1])])
	await hud.choose("Controls", ["Back"], true, "\n".join(lines))

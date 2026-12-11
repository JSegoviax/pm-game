extends Node
## Steam, registered as the autoload "SteamService".
##
## P.M. talks to Steam through GodotSteam (https://godotsteam.com, MIT). GodotSteam comes as a
## build of Godot with Steam inside it: its export templates add an engine singleton named
## "Steam". Ordinary Godot has no such singleton, so in the editor, in the plain Linux build on the
## Steam Deck and in every test, `available()` is false and the game runs exactly as before.
## Nothing here ever stops the game from starting.
##
## The App ID lives in one place: APP_ID below. It stays 0 until Steamworks gives P.M. one;
## while it's 0, Steam is never started, even in a GodotSteam build. For development, a debug build
## started with `-- --steam-dev` uses Valve's public test app (Spacewar, 480) instead.
## docs/steam.md says how to build with GodotSteam and what to enter in Steamworks.

## P.M.'s Steam App ID. Put the number from Steamworks here (Steamworks > All Applications).
const APP_ID := 0
## Valve's public test app. Only ever used by a debug build started with --steam-dev.
const DEV_APP_ID := 480

## The Steam overlay opened (true) or closed (false). main.gd pauses the night on it.
signal overlay_toggled(active: bool)

var _steam: Object = null
var _app_id := 0
var _status := "Steam not in this build"
var _store_pending := false
var overlay_open := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_app_id = _wanted_app_id()
	if not Engine.has_singleton("Steam"):
		return
	if _app_id <= 0:
		_status = "No Steam App ID yet"
		return
	var steam: Object = Engine.get_singleton("Steam")
	var r = steam.call("steamInitEx", _app_id, false)
	var code := int(r.get("status", 1)) if typeof(r) == TYPE_DICTIONARY else 1
	if code != 0:
		_status = "Steam didn't start: %s" % (str(r.get("verbal", "")) if typeof(r) == TYPE_DICTIONARY else "")
		print("[Steam] ", _status)
		return
	_steam = steam
	_status = "Steam connected (app %d)" % _app_id
	print("[Steam] ", _status)
	if _steam.has_signal("overlay_toggled"):
		_steam.connect("overlay_toggled", _on_overlay_toggled)


## The App ID this run uses: APP_ID, or the test app for a debug build started with --steam-dev.
func _wanted_app_id() -> int:
	if OS.is_debug_build() and ("--steam-dev" in OS.get_cmdline_user_args() or "--steam-dev" in OS.get_cmdline_args()):
		return DEV_APP_ID
	return APP_ID


## True once Steam is running and P.M. is connected to it.
func available() -> bool:
	return _steam != null


## One line on how Steam is doing, for the debug menu and run reports.
func status() -> String:
	return _status


func _process(_delta: float) -> void:
	if _steam == null:
		return
	_steam.call("run_callbacks")
	if _store_pending:
		_store_pending = false
		_steam.call("storeStats")


func _exit_tree() -> void:
	if _steam != null:
		if _store_pending:
			_steam.call("storeStats")
		_steam.call("steamShutdown")
		_steam = null


func _on_overlay_toggled(active: bool, _user_initiated := false, _app := 0) -> void:
	overlay_open = active
	overlay_toggled.emit(active)


## Unlocks an achievement by its Steamworks API name. Does nothing without Steam. The unlock is
## stored with Steam at the end of the frame, so several in a row are sent together.
func set_achievement(api_name: String) -> bool:
	if _steam == null:
		return false
	var ok: bool = bool(_steam.call("setAchievement", api_name))
	if ok:
		_store_pending = true
	return ok


## Whether Steam already has an achievement unlocked for this player (false without Steam).
func has_achievement(api_name: String) -> bool:
	if _steam == null:
		return false
	var r = _steam.call("getAchievement", api_name)
	return typeof(r) == TYPE_DICTIONARY and bool(r.get("achieved", false))

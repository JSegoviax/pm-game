## The browser build's sound is mixed on the same thread as the game, so while the game works the
## browser has only what was mixed before to play (tools/web/pm_audio.js). Work that will keep the
## page longer than a moment asks here for more to be mixed first. Everywhere else the sound has a
## thread of its own, and this does nothing.
extends RefCounted

const LONG := 8.0     # seconds in hand for the loading bar: the opening's sets, the compound
const SCENE := 0.45   # in the opening, where nobody's button makes a sound: late by less than you'd notice
const WAIT_MS := 1500
const DOOR := 0.6     # on the title screen, where what follows a press can take a moment
const ROOM := 0.8     # and for a door, where the next room is drawn for the first time


## Asked for as a word: a true from the page comes back as the number 1, and in an exported build
## comparing that with true stops the script without a sound.
static func available() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("window.pmAudio && window.pmAudio.hold ? 'yes' : 'no'", true)) == "yes"


## Mixes `seconds` ahead from now on, until release(). `wait`: comes back when most of it is in hand
## (or after WAIT_MS: a slow machine mixes the rest between the steps of the work).
static func hold(tree: SceneTree, seconds: float, wait := false) -> void:
	if not available():
		return
	var page := JavaScriptBridge.get_interface("pmAudio")
	page.hold(seconds)
	var from := Time.get_ticks_msec()
	while wait and Time.get_ticks_msec() - from < WAIT_MS:
		await tree.process_frame
		if str(page.ready()) == "yes":
			break


## Back to as little as the machine can do with. `sharp`: what was mixed ahead dies away at once, so
## the next sound is heard when it happens; without it the rest plays out, and nothing is lost.
## `keep` seconds stay in hand for `secs` (0: until the next hold or release).
static func release(sharp := false, keep := 0.0, secs := 0.0) -> void:
	if not available():
		return
	var page := JavaScriptBridge.get_interface("pmAudio")
	var over := float(page.release(sharp, keep, secs))
	if over > 0.0:
		var music := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Music")
		if music != null:
			music.back(over)
		page.pump()


## The sound off or on, at once: with seconds of it in hand, the game's own mute would come late.
## False where the game does it itself.
static func mute(on: bool) -> bool:
	if not available():
		return false
	JavaScriptBridge.get_interface("pmAudio").mute(on)
	return true

## The browser build's sound is mixed on the same thread as the game, so while the game works the
## browser has only what was mixed before to play (tools/web/pm_audio.js). Work that will keep the
## page longer than a moment asks here for more to be mixed first. Everywhere else the sound has a
## thread of its own, and this does nothing.
extends RefCounted

const LONG := 3.0     # seconds in hand for the loading bar: the opening's sets, the compound
const DOOR := 0.6     # and for a door, where the next room is drawn for the first time


## Asked for as a word: a true from the page comes back as the number 1, and in an exported build
## comparing that with true stops the script without a sound.
static func available() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("window.pmAudio && window.pmAudio.hold ? 'yes' : 'no'", true)) == "yes"


## Mixes `seconds` ahead from now on, until release(). Give it `frames` to do it in.
static func hold(tree: SceneTree, seconds: float, frames := 0) -> void:
	if not available():
		return
	JavaScriptBridge.get_interface("pmAudio").hold(seconds)
	for i in frames:
		await tree.process_frame


## Back to as little as the machine can do with. `sharp`: what was mixed ahead dies away at once, so
## the next sound is heard when it happens; without it the rest plays out, and nothing is lost.
static func release(sharp := false) -> void:
	if available():
		JavaScriptBridge.get_interface("pmAudio").release(sharp)

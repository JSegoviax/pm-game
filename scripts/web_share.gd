## The web build's way to hand files out of the page it runs in (tools/web/pm_share.js). The
## claude.ai page refuses plain downloads, so the page offers window.pmShare: the play log goes into
## the page's own data, where Claude reads it, and files go through the page's Save. A page
## without pmShare (any other web host) gets Godot's own download.
extends RefCounted


static func available() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.eval("typeof window.pmShare === 'object'", true) == true


## Sends the play log to Claude. False where the page can't (then offer saving instead).
static func send_log(text: String, file_name: String) -> bool:
	if not available() or text == "":
		return false
	JavaScriptBridge.get_interface("pmShare").send(text, file_name)
	return true


## Offers a file to the player: the page's Save where it has one, a browser download elsewhere.
static func save(bytes: PackedByteArray, file_name: String, mime: String) -> void:
	if not OS.has_feature("web") or bytes.is_empty():
		return
	if available():
		JavaScriptBridge.get_interface("pmShare").save(Marshalls.raw_to_base64(bytes), file_name)
	else:
		JavaScriptBridge.download_buffer(bytes, file_name, mime)


## What the page's sound helper (tools/web/pm_audio.js) saw: whether the browser's sound output is
## running, how many taps tried to start it, and whether Godot's audio helper scripts loaded.
## Empty off the web.
static func audio_summary() -> String:
	if not OS.has_feature("web"):
		return ""
	var s: Variant = JavaScriptBridge.eval("(window.pmAudio && window.pmAudio.summary) ? window.pmAudio.summary() : 'Web Audio: no sound helper on this page'", true)
	return str(s) if s != null else ""

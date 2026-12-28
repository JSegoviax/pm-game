extends SceneTree
## The browser build's sound: mixed ahead of what the page is doing, so work never tears it
## (tools/web/pm_audio.js, run by Node in a make-believe browser), and the score made before the
## export (tools/web/bake_score.gd), so the title screen has no long frames.
##   godot --headless --path . -s tests/test_web_sound.gd

var fails := 0
var M: GDScript


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


## Some of what a piece plays, from the start of it.
func _heard(w: AudioStreamWAV, frames: int) -> PackedVector2Array:
	var p := w.instantiate_playback()
	p.start(0.0)
	return p.mix_audio(float(M.RATE) / AudioServer.get_mix_rate(), frames)


func _initialize() -> void:
	await process_frame
	M = load("res://scripts/music.gd")
	var out := []
	var code := OS.execute("node", [ProjectSettings.globalize_path("res://tests/web_sound.js")], out, true)
	if code == -1 or (code == 127):
		print("SKIP this machine has no Node: the page's sound output isn't run")
	else:
		for line: String in str(out[0]).split("\n"):
			if line.begins_with("PASS ") or line.begins_with("FAIL "):
				check(line.begins_with("PASS "), line.substr(5))
			elif line != "" and code != 0:
				print("     ", line)
		check(code == 0, "the page's sound output passes in Node")

	# ---- the score as the browser gets it
	for name: String in ["pulse", "toll"]:
		var data: PackedByteArray = M.to_pcm(M.build(name))
		var plain: AudioStreamWAV = M._wav(data, name in M.LAYERS)
		var small: AudioStreamWAV = M.pressed(data, name in M.LAYERS)
		check(small.loop_mode == plain.loop_mode and small.loop_end == plain.loop_end and absf(small.get_length() - plain.get_length()) < 0.01,
			"%s ready made is as long and goes round the same (%.2f s)" % [name, small.get_length()])
		check(small.data.size() < data.size() / 4, "and takes a fifth of the room (%d KB of %d)" % [small.data.size() / 1024, data.size() / 1024])
		var a := _heard(plain, 40000)
		var b := _heard(small, 40000)
		var sound := 0.0
		var off := 0.0
		for i in mini(a.size(), b.size()):
			sound += a[i].x * a[i].x
			off += (a[i].x - b[i].x) * (a[i].x - b[i].x)
		check(sound > 0.0 and off < sound * 0.003, "and sounds the same (%.0f dB under it)" % (10.0 * log(maxf(off, 1e-12) / maxf(sound, 1e-12)) / log(10.0)))
	check(M.shipped("res://data/web/none.res").is_empty(), "without the file the page makes the score itself")
	check(not FileAccess.file_exists("res://data/web/score.res"), "the file is made for the export and not kept")

	# ---- off the web none of this does anything
	var W = load("res://scripts/web_sound.gd")
	check(not W.available(), "the desktop and the Deck have a thread for the sound and are left alone")
	var f := Engine.get_process_frames()
	await W.hold(self, W.LONG, 6)
	W.release(true)
	check(Engine.get_process_frames() == f, "and wait for nothing")
	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)

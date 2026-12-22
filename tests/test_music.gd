extends SceneTree
## Headless test: the score. Nobody can listen in a test, so it checks the music by numbers.
##   1. Every layer is clean: no silence, nothing past -1 dB, no click where the loop joins.
##   2. The director: worse situations get more intense music, and each place sounds like itself.
##   3. A scripted night, mixed offline: levels, no clipping, no jumps between situations.
##      Pass a path after -- to keep that mix as a WAV: ... -s tests/test_music.gd -- out.wav
##   4. In the game: the music follows the real night (safe room, a resident after you, hurt).
## Run: godot --headless --path . -s tests/test_music.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const M := preload("res://scripts/music.gd")
const CTRL := 0.02   # the offline mix changes volumes every 20 ms, about as often as the game does

var stems := {}


func _initialize() -> void:
	# ---------------------------------------------------------------- 1. the layers
	for name in M.LAYERS + M.STINGERS:
		var b: PackedFloat32Array = M.normalize(M.build(name))
		stems[name] = b
		var peak := 0.0
		var sq := 0.0
		var bad := false
		var dmax := 0.0
		var dsum := 0.0
		for i in b.size():
			var v := b[i]
			if is_nan(v) or is_inf(v): bad = true
			peak = maxf(peak, absf(v))
			sq += v * v
			if i > 0:
				var d := absf(v - b[i - 1])
				dmax = maxf(dmax, d)
				dsum += d
		var rms_db := linear_to_db(sqrt(sq / b.size()))
		check(not bad and peak <= 0.9 and rms_db > -30.0, "%s: peak %.1f dB, RMS %.1f dB" % [name, linear_to_db(peak), rms_db])
		if name in M.LAYERS:
			check(b.size() == M.N, "%s lasts exactly %.0f s" % [name, M.LOOP])
			var seam := absf(b[0] - b[b.size() - 1])
			var mean := dsum / (b.size() - 1)
			check(seam <= dmax and seam <= mean * 6.0, "%s loops without a click (join %.4f, average step %.4f, largest %.4f)" % [name, seam, mean, dmax])

	# ---------------------------------------------------------------- 2. the director
	var base := {"room": "East Hallway", "alert": 0, "health": 5}
	var safe: Dictionary = M.mix_for(_with(base, {"room": "Records Room", "safe": true}))
	var explore: Dictionary = M.mix_for(base)
	var near: Dictionary = M.mix_for(_with(base, {"threat": 0.8}))
	var hunted: Dictionary = M.mix_for(_with(base, {"hunted": 0.8}))
	var fight: Dictionary = M.mix_for(_with(base, {"hunted": 1.0, "combat": 1.0}))
	check(safe.refuge == 1.0 and safe.drive == 0.0 and safe.unease == 0.0, "typewriter room: the safe-room tune and nothing else")
	var order := [safe, explore, near, hunted, fight]
	var ints := order.map(func(t): return M.intensity_of(t))
	var rising := true
	for i in range(1, ints.size()):
		if ints[i] <= ints[i - 1]: rising = false
	check(rising, "safe < exploring < someone near < hunted < fighting (%s)" % [ints.map(func(x): return snappedf(x, 0.01))])
	check(fight.shriek > 0.9 and fight.drive == 1.0, "a fight brings in everything")
	var later: Dictionary = M.mix_for(_with(base, {"alert": 2, "night_time": 1200.0}))
	var awake: Dictionary = M.mix_for(_with(base, {"alert": 2, "night_time": 1200.0, "awake": true}))
	check(later.unease > explore.unease and awake.unease >= later.unease, "the night gets worse as it goes on, and after the story runs (unease %.2f, %.2f, %.2f)" % [explore.unease, later.unease, awake.unease])
	var lab: Dictionary = M.mix_for(_with(base, {"room": "Trial Ward"}))
	var crypt: Dictionary = M.mix_for(_with(base, {"room": "Choir Nave"}))
	var stairs: Dictionary = M.mix_for(_with(base, {"room": "Basement Stairs"}))
	check(explore.bed_house == 1.0 and lab.bed_lab == 1.0 and crypt.bed_crypt == 1.0 and lab.bed_house == 0.0, "each area has its own ground: house, lab, crypt")
	check(crypt.choir > 0.7 and stairs.choir > 0.0 and stairs.choir < crypt.choir and explore.choir == 0.0, "the choir is faint on the stairs and all around you in the nave")
	check(lab.unease > explore.unease and crypt.unease > lab.unease, "deeper is worse (unease %.2f, %.2f, %.2f)" % [explore.unease, lab.unease, crypt.unease])
	var hurt: Dictionary = M.mix_for(_with(base, {"health": 1}))
	check(hurt.sick == 1.0 and explore.sick == 0.0, "badly hurt: the music turns sick")
	var listen: Dictionary = M.mix_for(_with(base, {"room": "Ossuary", "threat": 0.7, "hush": 1.0}))
	var heard: Dictionary = M.mix_for(_with(base, {"room": "Ossuary", "hunted": 0.8, "hush": 1.0}))
	check(listen.drive == 0.0 and listen.pulse < 0.2 and heard.drive > 0.5, "near the blind ones the music holds its breath, until they hear you")
	var talk: Dictionary = M.mix_for(_with(base, {"hunted": 1.0, "combat": 1.0, "story": true}))
	check(talk.drive == 0.0 and talk.shriek == 0.0, "talking or reading: the drums stop")
	var chase: Dictionary = M.mix_for(_with(base, {"room": "Choir Nave", "chase": 1.0}))
	check(chase.choir == 1.0 and chase.drive == 1.0, "the choir sent after you: everything, voices too")

	# ---------------------------------------------------------------- 3. a night, mixed offline
	var night := [
		[12.0, "typewriter room", {"room": "Records Room", "safe": true}],
		[14.0, "the east hallway", {"room": "East Hallway"}],
		[10.0, "someone stirs", {"room": "East Hallway", "threat": 0.85}],
		[12.0, "he comes for you", {"room": "East Hallway", "hunted": 0.9}],
		[8.0, "a fight", {"room": "East Hallway", "hunted": 1.0, "combat": 1.0}],
		[10.0, "badly hurt, still chased", {"room": "East Hallway", "hunted": 0.8, "health": 1}],
		[12.0, "back at the typewriter", {"room": "Records Room", "safe": true, "health": 1}],
		[14.0, "the lab, later, alarms up", {"room": "Trial Ward", "alert": 2, "night_time": 900.0}],
		[12.0, "the blind ones listening", {"room": "Ossuary", "alert": 2, "threat": 0.7, "hush": 1.0}],
		[12.0, "the choir nave", {"room": "Choir Nave", "alert": 2, "threat": 0.5}],
		[12.0, "the choir sent after you", {"room": "Choir Nave", "alert": 2, "chase": 1.0, "hunted": 1.0}],
		[3.0, "caught", {"over": true}],
	]
	var out := _mix(night)
	var segs: Array = out.segments
	var clip := false
	var max_jump := 0.0
	for sg in segs:
		print("     %-28s RMS %6.1f dB  peak %6.1f dB  intensity %.2f" % [sg.label, sg.rms_db, sg.peak_db, sg.intensity])
		if sg.peak_db > -0.5: clip = true
		max_jump = maxf(max_jump, sg.jump)
	check(not clip, "the whole night stays under full scale before the limiter (loudest %.1f dB)" % segs.map(func(x): return x.peak_db).max())
	check(max_jump <= 0.06, "no sudden jumps: no layer moves more than 6%% of its range in 20 ms (largest %.3f)" % max_jump)
	var by := {}
	for sg in segs: by[sg.label] = sg
	check(by["he comes for you"].rms_db > by["the east hallway"].rms_db + 2.0 and by["a fight"].rms_db > by["the east hallway"].rms_db + 3.0, "being hunted is clearly louder than exploring (%.1f vs %.1f dB)" % [by["he comes for you"].rms_db, by["the east hallway"].rms_db])
	check(by["the choir sent after you"].intensity > 0.85 and by["typewriter room"].intensity < 0.05, "it goes from calm to as bad as it gets")
	check(by["the blind ones listening"].intensity < by["the choir nave"].intensity + 0.3, "quiet around the listeners")
	check(out.tail_rms_db < -50.0, "caught: the music is cut off (%.1f dB at the end)" % out.tail_rms_db)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = M.RATE
		w.data = out.pcm
		w.save_to_wav(args[0])
		print("     wrote %s (%.0f s)" % [args[0], out.seconds])

	# ---------------------------------------------------------------- 4. in the game
	var gs = root.get_node("GameState")
	var mu = root.get_node("Music")
	gs.reset_all()
	gs.pending = "night"
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main = scene.instantiate()
	root.add_child(main)
	for i in 900:
		if main._started and mu.ready_all(): break
		await process_frame
	check(mu.ready_all(), "every layer built in the background (%d of %d)" % [mu._players.size(), M.LAYERS.size()])
	check(mu.mode == "night", "the music knows a night is on")
	for x in main.residents: x.say_line = func(_t, _who = null): pass
	main._tut_step = -1
	main._busy = false
	paused = false
	var all_music := true
	for p in mu._players.values():
		if p.bus != "Music": all_music = false
	check(all_music and mu._sting.bus == "Music", "every layer plays on the Music bus, so the Music slider sets it")
	# The typewriter room
	var records: AABB = main._bounds["Records Room"]
	_put(main, records.get_center() + Vector3(0, -records.size.y / 2.0 + 0.05, 0))
	await frames(20)
	check(main._room == "Records Room" and mu.targets.refuge == 1.0, "in the Records Room the safe-room tune plays (%s)" % main._room)
	# The hallway, and the man at the end of it
	var hall: AABB = main._bounds["East Hallway"]
	var r = null
	for x in main.residents:
		if is_instance_valid(x) and x.resident_id == "hall": r = x
	_put(main, hall.get_center() + Vector3(0, -hall.size.y / 2.0 + 0.05, 0))
	await frames(20)
	var calm: float = mu.intensity
	check(main._room == "East Hallway" and mu.targets.bed_house == 1.0 and mu.targets.refuge == 0.0, "in the hallway, the house's own music")
	if r != null:
		r.global_position = main.player.global_position + Vector3(0, 0, 2.0)
		r.start_hostile()
		r.provoked = true
		await frames(90)
		check(mu.state.hunted > 0.5 and mu.targets.drive > 0.4, "a resident coming for you brings in the drums (hunted %.2f, drums %.2f)" % [mu.state.hunted, mu.targets.drive])
		check(mu.intensity > calm, "and the music gets more intense (%.2f from %.2f)" % [mu.intensity, calm])
		r.global_position = main.player.global_position + Vector3(0, 0, 40.0)
	# The hunters' chase signal, once the game has it
	var gstate = root.get_node("GameState")
	if gstate.get("chase") != null:
		await frames(260)   # let the drums from the last check die away
		if main.has_node("Danger"):
			main.get_node("Danger").set_physics_process(false)   # it would set chase from the night itself
		gstate.chase = 0.35
		await frames(5)
		check(mu.state.threat >= 0.6 and mu.state.hunted < 0.5, "the keeper's keys coming: the music tightens (threat %.2f)" % mu.state.threat)
		gstate.chase = 1.0
		await frames(5)
		check(mu.state.hunted >= 1.0 and mu.targets.drive > 0.9, "the keeper in the room after you: the drums")
		gstate.chase = 0.0
		if main.has_node("Danger"):
			main.get_node("Danger").set_physics_process(true)
	main.player.health = 1
	await frames(10)
	check(mu.targets.sick == 1.0, "at one health, the sick layer comes in")
	main.player.health = 5
	quit(1 if fails else 0)


func _put(main: Node, p: Vector3) -> void:
	main.player.global_position = p
	main._update_camera(true)


func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var c := a.duplicate()
	c.merge(b, true)
	return c


## Mixes the stems the way the game would for a list of [seconds, label, state] situations.
func _mix(night: Array) -> Dictionary:
	var mu = M.new()
	mu.reset_levels()
	mu.mode = "night"
	var gains := {}
	for l in M.LAYERS: gains[l] = 0.0
	var pcm := PackedByteArray()
	var total := 0
	for seg in night: total += int(float(seg[0]) / CTRL) * int(CTRL * M.RATE)
	pcm.resize(total * 2)
	var segments := []
	var pos := 0
	var block := int(CTRL * M.RATE)
	var tail_sq := 0.0
	var tail_n := 0
	for seg in night:
		var secs: float = seg[0]
		var s: Dictionary = seg[2]
		if s.get("over", false):
			mu.mode = "over"
			mu._over = 0.4
			mu.targets = {}   # as the game does once the night is over
		else:
			mu.targets = M.mix_for(_with({"health": 5}, s))
		var sq := 0.0
		var peak := 0.0
		var jump := 0.0
		var ints := 0.0
		var n := 0
		var blocks := int(secs / CTRL)
		for k in blocks:
			var lv0: Dictionary = mu.levels.duplicate()
			mu.step(CTRL)
			ints += mu.intensity
			var g1 := {}
			for l in M.LAYERS:
				g1[l] = 0.0 if mu.levels[l] < 0.002 else db_to_linear(M.GAIN_DB[l]) * mu.levels[l]
			# add each sounding layer into this 20 ms block, ramping its gain across the block
			var buf := PackedFloat32Array()
			buf.resize(block)
			var start := pos % M.N
			for l in M.LAYERS:
				var ga: float = gains[l]
				var gb: float = g1[l]
				if ga <= 0.0 and gb <= 0.0:
					continue
				var st: PackedFloat32Array = stems[l]
				var dg := (gb - ga) / block
				for i in block:
					buf[i] += st[(start + i) % M.N] * (ga + dg * i)
			var tail: bool = s.get("over", false) and k > blocks - 25
			for i in block:
				var x := buf[i]
				sq += x * x
				peak = maxf(peak, absf(x))
				if tail:
					tail_sq += x * x
					tail_n += 1
				pcm.encode_s16((pos + i) * 2, int(clampf(x, -1.0, 1.0) * 32767.0))
			pos += block
			n += block
			for l in M.LAYERS:
				jump = maxf(jump, absf(mu.levels[l] - lv0[l]))
			gains = g1
		segments.append({"label": seg[1], "rms_db": linear_to_db(sqrt(sq / maxf(1, n))), "peak_db": linear_to_db(peak),
			"jump": jump, "intensity": ints / maxf(1, blocks)})
	mu.free()
	return {"segments": segments, "pcm": pcm, "seconds": pos / float(M.RATE),
		"tail_rms_db": linear_to_db(sqrt(tail_sq / maxf(1, tail_n)) + 0.0000001)}

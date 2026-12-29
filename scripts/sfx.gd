extends Node
## Sound effects, registered as the autoload "Sfx".
##
## Every sound is made here, in code, when the game starts: no audio files, nothing to license.
## They're mono, 22 kHz and a little rough on purpose, like a PS1 game. Each sound can have a few
## takes (footsteps, clicks) so repeats don't sound identical.
##
## Sfx.play("door_open") plays a sound on the "SFX" bus. `pitch` nudges it up or down, and
## `volume_db` makes it quieter (negative) or louder. Sfx.play_at("groan", where) plays one that
## has a place in the world: it comes from the left or the right, and dulled through a wall.

const RATE := 22050
const VOICES := 12

var _sounds := {}       # name -> Array[AudioStreamWAV] (one or more takes)
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


var _logged_first := false   # the play log has the first sound effect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # menu sounds play while the game is paused
	_rng.seed = 1931
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_setup_buses()
	var t0 := Time.get_ticks_msec()
	from_cache = _load_cache()
	if not from_cache:
		_build_all()
		_build_creatures()
		_build_desk()
		_save_cache()
	build_ms = Time.get_ticks_msec() - t0


# ---------------------------------------------------------------- the sounds, kept between launches
#
# Making every sound takes the better part of a second, all of it before the first picture. The
# sounds are the same every launch, so they're made once and kept in user://cache/sounds.bin.
# The file is thrown away whenever the game's version or this script changes.

const CACHE := "user://cache/sounds.bin"
const CACHE_MARK := 0x504D5346   # "PMSF"

var from_cache := false   # this launch read its sounds from the file
var build_ms := 0         # how long the sounds took this launch, either way


func _cache_key() -> String:
	var script: GDScript = get_script()
	return "%s|%d|%d" % [str(ProjectSettings.get_setting("application/config/version", "")), RATE,
		script.source_code.hash() if script else 0]


func _load_cache() -> bool:
	if not FileAccess.file_exists(CACHE):
		return false
	var f := FileAccess.open(CACHE, FileAccess.READ)
	if f == null or f.get_length() < 16:
		return false
	# The file says how long it should be, so one cut short is seen before it's read
	if f.get_32() != CACHE_MARK or int(f.get_64()) != int(f.get_length()) - 12:
		return false
	var got: Variant = bytes_to_var(f.get_buffer(f.get_length() - 12))
	f.close()
	if not (got is Dictionary) or str(got.get("key", "")) != _cache_key() or not (got.get("sounds") is Dictionary):
		return false
	var made := {}
	for name in got.sounds:
		var list: Array = []
		if not (got.sounds[name] is Array) or (got.sounds[name] as Array).is_empty():
			return false
		for data in got.sounds[name]:
			if not (data is PackedByteArray) or (data as PackedByteArray).is_empty():
				return false
			var w := AudioStreamWAV.new()
			w.format = AudioStreamWAV.FORMAT_16_BITS
			w.mix_rate = RATE
			w.stereo = false
			w.data = data
			list.append(w)
		made[name] = list
	if made.is_empty():
		return false
	_sounds = made
	return true


func _save_cache() -> void:
	DirAccess.make_dir_recursive_absolute(CACHE.get_base_dir())
	var sounds := {}
	for name in _sounds:
		var list: Array = []
		for w in _sounds[name]:
			list.append((w as AudioStreamWAV).data)
		sounds[name] = list
	# Written beside the real file and swapped in whole, so a launch cut short leaves the old one
	var f := FileAccess.open(CACHE + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	var bytes := var_to_bytes({"key": _cache_key(), "sounds": sounds})
	f.store_32(CACHE_MARK)
	f.store_64(bytes.size())
	f.store_buffer(bytes)
	f.close()
	DirAccess.rename_absolute(CACHE + ".tmp", CACHE)


# ---------------------------------------------------------------- where a sound comes from
#
# The sounds are mono. A sound with a place in the world (a Kept stirring, claws on tile, the
# Keeper's keys behind a door) is sent left or right to match where it is on screen, and dulled
# if it's behind a wall. That's done with a handful of buses: five positions across, clear and
# dulled, all feeding "SFX" so the volume setting covers them.

const PANS := [-0.8, -0.4, 0.0, 0.4, 0.8]
const FAR_CUTOFF := 1100.0   # Hz: what's left of a sound that comes through a wall
const FAR_DB := -5.0

## Set by the level (main.gd) while a night is up: takes a place in the world and says where
## that is to the player: {"pan": -1 (left) to 1 (right), "far": behind a wall}.
var place := Callable()
var last_bus := "SFX"   # where the last sound was sent (for tests)


func _setup_buses() -> void:
	if AudioServer.get_bus_index("SFX") == -1 or AudioServer.get_bus_index("SFX Far") != -1:
		return
	AudioServer.add_bus()
	var far := AudioServer.bus_count - 1
	AudioServer.set_bus_name(far, "SFX Far")
	AudioServer.set_bus_send(far, "SFX")
	AudioServer.set_bus_volume_db(far, FAR_DB)
	var dull := AudioEffectLowPassFilter.new()
	dull.cutoff_hz = FAR_CUTOFF
	AudioServer.add_bus_effect(far, dull)
	for to in ["SFX", "SFX Far"]:
		for i in PANS.size():
			if i == 2 and to == "SFX":
				continue   # straight ahead and clear is "SFX" itself
			AudioServer.add_bus()
			var b := AudioServer.bus_count - 1
			AudioServer.set_bus_name(b, bus_for(PANS[i], to == "SFX Far"))
			AudioServer.set_bus_send(b, to)
			if PANS[i] != 0.0:
				var pan := AudioEffectPanner.new()
				pan.pan = PANS[i]
				AudioServer.add_bus_effect(b, pan)


## The bus for a sound at `pan` (-1 left to 1 right), dulled or not.
func bus_for(pan: float, far: bool) -> String:
	var i := clampi(int(round(pan * 2.0)) + 2, 0, PANS.size() - 1)
	if i == 2 and not far:
		return "SFX"
	return "%s %d" % ["SFX Far" if far else "SFX", i - 2]


## Plays a sound that has a place in the world. `behind` says it's on the far side of a door or
## a wall whatever the level thinks (the Keeper on his way).
func play_at(name: String, at: Vector3, volume_db := 0.0, pitch := 1.0, behind := false) -> void:
	var bus := "SFX Far 0" if behind else "SFX"
	if place.is_valid():
		var w: Dictionary = place.call(at)
		bus = bus_for(float(w.get("pan", 0.0)), behind or bool(w.get("far", false)))
	if AudioServer.get_bus_index(bus) == -1:
		bus = "SFX"
	play(name, volume_db, pitch, bus)


func has(name: String) -> bool:
	return _sounds.has(name)


## One take of a sound, for something that plays it on a player of its own (the newsroom's typists,
## who would use up everybody else's voices).
func take(name: String, i := 0) -> AudioStreamWAV:
	return _sounds[name][posmod(i, _sounds[name].size())] if _sounds.has(name) else null


## Somebody else's typing, across a room: single keys, the bell at the end of a line and the
## carriage thrown back. Last of all, so the sounds before it come out as they always have.
func _build_desk() -> void:
	_takes("type_key", 5, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.07)
		_noise(b, 0.0, 0.022, 1100.0, 4200.0 + 350.0 * i, 0.8, 7.0)
		_tone(b, 0.0, 0.035, 420.0 + 35.0 * i, 330.0, 0.5, 7.0)
		_noise(b, 0.030, 0.015, 700.0, 2400.0, 0.25, 7.0)     # and back up
		return _wav(b, 0.42))
	_takes("type_bell", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.7)
		_tone(b, 0.0, 0.65, 2150.0, 2150.0, 0.5, 3.0)
		return _wav(b, 0.22))
	_takes("type_return", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.45)
		for k in 14:
			_noise(b, k * 0.021, 0.012, 1400.0, 4600.0, 0.35, 6.0)
		_tone(b, 0.31, 0.08, 210.0, 130.0, 0.9, 7.0)
		_noise(b, 0.31, 0.05, 300.0, 2600.0, 0.7, 7.0)
		return _wav(b, 0.42))


func play(name: String, volume_db := 0.0, pitch := 1.0, bus := "SFX") -> void:
	last_bus = bus
	if not _sounds.has(name):
		return
	var takes: Array = _sounds[name]
	# Use a free voice if there is one; otherwise the oldest.
	var p: AudioStreamPlayer = null
	for i in VOICES:
		var q: AudioStreamPlayer = _players[(_next + i) % VOICES]
		if not q.playing:
			p = q
			_next = (_next + i + 1) % VOICES
			break
	if p == null:
		p = _players[_next]
		_next = (_next + 1) % VOICES
	p.stream = takes[_rng.randi_range(0, takes.size() - 1)]
	p.bus = bus
	p.volume_db = volume_db
	p.pitch_scale = pitch * _rng.randf_range(0.96, 1.04)
	p.play()
	if not _logged_first:
		_logged_first = true
		var log := get_node_or_null("/root/PlayLog")
		if log != null:
			log.sound_started("effect", name, bus)


# ---------------------------------------------------------------- building blocks

func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


func _wav(b: PackedFloat32Array, gain := 0.8) -> AudioStreamWAV:
	var peak := 0.0001
	for v in b:
		peak = maxf(peak, absf(v))
	var data := PackedByteArray()
	data.resize(b.size() * 2)
	var k := gain / peak
	for i in b.size():
		data.encode_s16(i * 2, int(clampf(b[i] * k, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


## Adds a decaying sine at `at` seconds: frequency `f0` gliding to `f1`, gone after `len`.
func _tone(b: PackedFloat32Array, at: float, len: float, f0: float, f1: float, amp: float, decay := 6.0, attack := 0.002) -> void:
	var start := int(at * RATE)
	var n := int(len * RATE)
	var phase := 0.0
	for i in n:
		var j := start + i
		if j >= b.size():
			break
		var t := float(i) / RATE
		var f := lerpf(f0, f1, t / len)
		phase += TAU * f / RATE
		var env := minf(1.0, t / attack) * exp(-decay * t / len * 4.0)
		b[j] += sin(phase) * env * amp


## Adds filtered noise at `at`: `lo`..`hi` Hz roughly (one-pole filters), decaying over `len`.
func _noise(b: PackedFloat32Array, at: float, len: float, lo: float, hi: float, amp: float, decay := 6.0, attack := 0.001) -> void:
	var start := int(at * RATE)
	var n := int(len * RATE)
	var a_hi := exp(-TAU * hi / RATE)   # low-pass at `hi`
	var a_lo := exp(-TAU * lo / RATE)   # high-pass at `lo`
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var j := start + i
		if j >= b.size():
			break
		var t := float(i) / RATE
		var x := _rng.randf() * 2.0 - 1.0
		lp = lp * a_hi + x * (1.0 - a_hi)
		lp2 = lp2 * a_lo + lp * (1.0 - a_lo)
		var env := minf(1.0, t / attack) * exp(-decay * t / len * 4.0)
		b[j] += (lp - lp2) * env * amp


## A buzzy, voice-like tone: a sawtooth through a resonant band at `formant` (Q about 5).
func _saw(b: PackedFloat32Array, at: float, len: float, f0: float, f1: float, formant: float, amp: float, attack := 0.05) -> void:
	var start := int(at * RATE)
	var n := int(len * RATE)
	var phase := 0.0
	var bp := _bandpass(formant, 5.0)
	for i in n:
		var j := start + i
		if j >= b.size():
			break
		var t := float(i) / RATE
		var f := lerpf(f0, f1, t / len) * (1.0 + 0.02 * sin(TAU * 5.5 * t))
		phase = fmod(phase + f / RATE, 1.0)
		var env := minf(1.0, t / attack) * minf(1.0, (len - t) / 0.15)
		b[j] += _bp_step(bp, phase * 2.0 - 1.0) * env * amp


## A hinge: uneven little slips, each ringing a wooden or metal resonance.
func _creak(b: PackedFloat32Array, at: float, len: float, rate0: float, rate1: float, ring: float, amp: float) -> void:
	var start := int(at * RATE)
	var n := int(len * RATE)
	var bp := _bandpass(ring, 14.0)
	var bp2 := _bandpass(ring * 2.3, 10.0)
	var next := 0.0
	for i in n:
		var j := start + i
		if j >= b.size():
			break
		var t := float(i) / RATE
		var x := 0.0
		if t >= next:
			x = 1.0
			var rate := lerpf(rate0, rate1, t / len) * _rng.randf_range(0.7, 1.3)
			next = t + 1.0 / rate
		var env := minf(1.0, t / 0.05) * minf(1.0, (len - t) / 0.12)
		b[j] += (_bp_step(bp, x) + 0.5 * _bp_step(bp2, x)) * env * amp


## A band-pass filter (RBJ cookbook, 0 dB at the peak): [b0, b2, a1, a2, x1, x2, y1, y2].
func _bandpass(freq: float, q: float) -> PackedFloat32Array:
	var w := TAU * freq / RATE
	var alpha := sin(w) / (2.0 * q)
	var a0 := 1.0 + alpha
	return PackedFloat32Array([alpha / a0, -alpha / a0, -2.0 * cos(w) / a0, (1.0 - alpha) / a0, 0.0, 0.0, 0.0, 0.0])


func _bp_step(f: PackedFloat32Array, x: float) -> float:
	var y := f[0] * x + f[1] * f[5] - f[2] * f[6] - f[3] * f[7]
	f[5] = f[4]
	f[4] = x
	f[7] = f[6]
	f[6] = y
	return y


## Several takes of one sound, each built by `make` with a different random draw.
func _takes(name: String, count: int, make: Callable) -> void:
	var list: Array = []
	for i in count:
		list.append(make.call(i))
	_sounds[name] = list


# ---------------------------------------------------------------- the sounds

func _build_all() -> void:
	# Footsteps: hard tile upstairs and in the lab, older stone in the crypt
	_takes("step_tile", 4, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.09)
		_noise(b, 0.0, 0.05, 400.0, 3200.0, 1.0, 8.0)
		_tone(b, 0.0, 0.06, 160.0 + i * 12.0, 90.0, 0.6, 8.0)
		return _wav(b, 0.5))
	_takes("step_stone", 4, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.12)
		_noise(b, 0.0, 0.08, 150.0, 1400.0, 1.0, 6.0)
		_tone(b, 0.0, 0.08, 110.0 + i * 8.0, 70.0, 0.7, 6.0)
		return _wav(b, 0.5))
	_takes("step_wood", 4, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.12)
		_noise(b, 0.0, 0.06, 200.0, 1800.0, 0.8, 7.0)
		_tone(b, 0.0, 0.1, 210.0 + i * 15.0, 140.0, 0.8, 5.0)
		return _wav(b, 0.5))

	# Doors
	_takes("door_open", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.9)
		_noise(b, 0.0, 0.04, 1500.0, 6000.0, 0.6, 6.0)        # the latch
		_creak(b, 0.05, 0.8, 18.0 + i * 4.0, 55.0, 1150.0 + i * 120.0, 3.0)   # the hinge
		return _wav(b, 0.6))
	_takes("door_close", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.45)
		_tone(b, 0.0, 0.4, 70.0 + i * 6.0, 45.0, 1.0, 5.0)
		_noise(b, 0.0, 0.2, 80.0, 900.0, 0.9, 6.0)
		_noise(b, 0.02, 0.04, 2000.0, 7000.0, 0.3, 6.0)
		return _wav(b, 0.75))
	_takes("door_locked", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.5)
		for k in 4:
			var at := k * (0.085 + i * 0.01)
			_noise(b, at, 0.03, 1800.0, 6000.0, 0.8, 6.0)
			_tone(b, at, 0.05, 900.0, 820.0, 0.25, 6.0)
			_tone(b, at, 0.08, 90.0, 70.0, 0.5, 6.0)
		return _wav(b, 0.6))
	_takes("unlock", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.5)
		_noise(b, 0.0, 0.03, 2000.0, 7000.0, 0.7, 6.0)
		_tone(b, 0.0, 0.05, 1400.0, 1300.0, 0.3, 6.0)
		_noise(b, 0.18, 0.05, 1200.0, 6000.0, 1.0, 6.0)
		_tone(b, 0.18, 0.12, 300.0, 200.0, 0.6, 6.0)
		return _wav(b, 0.6))
	_takes("steel_door", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.2)
		for f in [220.0, 331.0, 487.0, 702.0]:
			_tone(b, 0.0, 1.1, f, f * 0.99, 0.35, 3.0)
		_noise(b, 0.0, 0.15, 300.0, 3000.0, 0.8, 6.0)
		return _wav(b, 0.6))
	_takes("lift", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(2.6)
		_noise(b, 0.0, 0.2, 400.0, 5000.0, 0.8, 5.0)                    # the gate
		for f in [55.0, 110.0, 165.0]:
			_tone(b, 0.1, 2.3, f, f * 0.97, 0.35, 0.6, 0.5)            # the motor
		_noise(b, 0.1, 2.3, 30.0, 300.0, 0.6, 0.6, 0.5)
		_tone(b, 2.2, 0.35, 90.0, 60.0, 0.8, 5.0)                       # the stop
		_noise(b, 2.2, 0.2, 300.0, 4000.0, 0.6, 6.0)
		return _wav(b, 0.7))
	_takes("chain", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.0)
		for k in 16:
			var at := _rng.randf_range(0.0, 0.8)
			_noise(b, at, 0.03, 2500.0, 8000.0, 0.6, 6.0)
			_tone(b, at, 0.06, _rng.randf_range(2200.0, 3600.0), 2000.0, 0.15, 6.0)
		return _wav(b, 0.6))

	# Picking things up and reading
	_takes("key", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.6)
		for k in 4:
			var f: float = [2800.0, 3350.0, 4100.0, 3000.0][k]
			_tone(b, k * 0.06, 0.4, f, f, 0.4, 4.0)
		return _wav(b, 0.45))
	_takes("item", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.25)
		_tone(b, 0.0, 0.12, 180.0 + i * 20.0, 120.0, 0.7, 6.0)
		_noise(b, 0.02, 0.2, 500.0, 4000.0, 0.5, 4.0, 0.02)
		return _wav(b, 0.5))
	_takes("paper", 2, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.45)
		for k in 5:
			_noise(b, k * 0.07 + _rng.randf() * 0.03, 0.1, 1500.0, 7000.0, 0.5, 4.0, 0.01)
		return _wav(b, 0.4))
	_takes("typewriter", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.6)
		var at := 0.0
		for k in 11:
			_noise(b, at, 0.03, 1500.0, 6000.0, 0.9, 6.0)
			_tone(b, at, 0.04, 600.0, 500.0, 0.4, 6.0)
			at += _rng.randf_range(0.07, 0.13)
		_tone(b, at + 0.05, 0.6, 2350.0, 2350.0, 0.35, 2.5)   # the bell at the end of the line
		return _wav(b, 0.55))
	_takes("bandage", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.6)
		_noise(b, 0.0, 0.55, 800.0, 5000.0, 0.6, 1.5, 0.1)
		return _wav(b, 0.35))

	# Menus
	_takes("ui_move", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.05)
		_tone(b, 0.0, 0.04, 1100.0, 1050.0, 1.0, 6.0)
		return _wav(b, 0.25))
	_takes("ui_select", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.12)
		_tone(b, 0.0, 0.05, 660.0, 660.0, 1.0, 5.0)
		_tone(b, 0.05, 0.07, 990.0, 990.0, 1.0, 5.0)
		return _wav(b, 0.3))
	_takes("ui_back", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.12)
		_tone(b, 0.0, 0.05, 880.0, 880.0, 1.0, 5.0)
		_tone(b, 0.05, 0.07, 587.0, 587.0, 1.0, 5.0)
		return _wav(b, 0.3))

	_takes("ui_open", 1, func(_i: int) -> AudioStreamWAV:
		# A case unlatched: a soft knock, then a short rustle
		var b := _buf(0.22)
		_tone(b, 0.0, 0.06, 180.0, 120.0, 0.9, 9.0)
		_noise(b, 0.03, 0.16, 1500.0, 5000.0, 0.25, 10.0)
		return _wav(b, 0.35))
	_takes("ui_close", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.16)
		_noise(b, 0.0, 0.08, 1500.0, 4500.0, 0.2, 12.0)
		_tone(b, 0.06, 0.07, 150.0, 100.0, 0.9, 9.0)
		return _wav(b, 0.35))
	_takes("ui_deny", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.14)
		_tone(b, 0.0, 0.05, 220.0, 210.0, 0.8, 7.0)
		_tone(b, 0.06, 0.07, 196.0, 185.0, 0.8, 7.0)
		return _wav(b, 0.3))
	_takes("combine", 1, func(_i: int) -> AudioStreamWAV:
		# Two things fitted together: a rustle, a pull, and a soft click as it sits
		var b := _buf(0.42)
		_noise(b, 0.0, 0.22, 900.0, 4500.0, 0.35, 5.0, 0.04)
		_noise(b, 0.2, 0.12, 400.0, 1800.0, 0.3, 9.0)
		_tone(b, 0.3, 0.05, 1400.0, 1100.0, 0.6, 12.0)
		_tone(b, 0.33, 0.06, 240.0, 160.0, 0.8, 9.0)
		return _wav(b, 0.35))

	# Fighting
	_takes("swing", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.3)
		_noise(b, 0.0, 0.28, 300.0 + i * 100.0, 2500.0, 1.0, 3.0, 0.08)
		return _wav(b, 0.45))
	_takes("impact", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.3)
		_tone(b, 0.0, 0.25, 110.0 + i * 15.0, 50.0, 1.0, 5.0)
		_noise(b, 0.0, 0.12, 200.0, 2500.0, 0.9, 6.0)
		return _wav(b, 0.8))
	_takes("shove", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.3)
		_tone(b, 0.0, 0.2, 90.0, 60.0, 1.0, 5.0)
		_noise(b, 0.0, 0.25, 200.0, 1500.0, 0.7, 4.0, 0.02)
		return _wav(b, 0.7))
	_takes("break", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.35)
		_noise(b, 0.0, 0.08, 2000.0, 9000.0, 1.0, 6.0)
		_noise(b, 0.03, 0.3, 300.0, 3000.0, 0.6, 5.0)
		_tone(b, 0.0, 0.1, 400.0, 200.0, 0.5, 6.0)
		return _wav(b, 0.7))
	_takes("hurt", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.45)
		_tone(b, 0.0, 0.35, 80.0 + i * 10.0, 40.0, 1.0, 4.0)
		_noise(b, 0.0, 0.25, 100.0, 2000.0, 0.9, 5.0)
		_saw(b, 0.03, 0.3, 160.0, 120.0, 700.0, 1.2, 0.01)   # a gasp
		return _wav(b, 0.9))
	_takes("burn", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(2.0)
		_noise(b, 0.0, 0.1, 2000.0, 8000.0, 0.6, 6.0)        # the match
		_noise(b, 0.15, 1.8, 100.0, 2500.0, 0.7, 0.8, 0.3)   # the fire
		for k in 22:
			_noise(b, _rng.randf_range(0.2, 1.9), 0.02, 1000.0, 7000.0, 0.8, 6.0)
		return _wav(b, 0.6))
	_takes("chop", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.4)
		_tone(b, 0.0, 0.3, 140.0, 60.0, 1.0, 5.0)
		_noise(b, 0.0, 0.2, 400.0, 4000.0, 1.0, 5.0)
		return _wav(b, 0.8))

	# The residents
	_takes("groan", 3, func(i: int) -> AudioStreamWAV:
		var b := _buf(1.0)
		_saw(b, 0.0, 0.95, 92.0 - i * 6.0, 70.0, 480.0 + i * 60.0, 2.0, 0.12)
		_saw(b, 0.0, 0.95, 93.5 - i * 6.0, 71.0, 1100.0, 0.6, 0.12)
		return _wav(b, 0.55))
	_takes("lunge", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.45)
		_noise(b, 0.0, 0.3, 400.0, 3000.0, 0.7, 3.0, 0.03)
		_saw(b, 0.0, 0.35, 150.0 + i * 20.0, 110.0, 650.0, 2.0, 0.02)
		return _wav(b, 0.7))
	# A head bursting under the shotgun: a deep knock, a wet crack, then it lands in pieces
	_takes("head_burst", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.9)
		_tone(b, 0.0, 0.22, 95.0, 38.0, 1.0, 7.0)
		_noise(b, 0.0, 0.07, 500.0, 3800.0, 1.0, 14.0)
		_noise(b, 0.02, 0.22, 120.0, 900.0, 0.9, 7.0)
		for n in 5:
			var at := 0.16 + 0.11 * n + 0.02 * ((n + i) % 3)
			_noise(b, at, 0.07, 180.0 + 60.0 * ((n * 7 + i) % 4), 1300.0, 0.55 - 0.08 * n, 16.0)
			_tone(b, at, 0.05, 130.0 - 12.0 * n, 70.0, 0.3, 14.0)
		return _wav(b, 0.9))
	_takes("body_fall", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.6)
		_tone(b, 0.0, 0.3, 75.0, 45.0, 1.0, 5.0)
		_noise(b, 0.0, 0.3, 80.0, 1200.0, 0.8, 5.0)
		_tone(b, 0.18, 0.2, 65.0, 45.0, 0.6, 5.0)
		return _wav(b, 0.8))
	_takes("stir", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.7)
		_creak(b, 0.0, 0.6, 25.0 + i * 5.0, 40.0, 1700.0, 2.0)   # bed springs
		_noise(b, 0.1, 0.5, 300.0, 2500.0, 0.3, 2.0, 0.1)
		return _wav(b, 0.4))
	_takes("rise", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.4)
		_saw(b, 0.0, 1.3, 60.0, 95.0, 420.0, 2.0, 0.3)
		_noise(b, 0.2, 1.0, 100.0, 1500.0, 0.4, 1.0, 0.2)
		return _wav(b, 0.55))
	# A wrong chord that swells and cuts off: someone has turned on you
	_takes("sting", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.4)
		for f in [116.5, 123.5, 185.0, 246.9, 261.6]:
			_tone(b, 0.0, 1.3, f, f * 1.01, 0.3, 0.6, 0.6)
		_noise(b, 0.0, 1.3, 1000.0, 6000.0, 0.04, 0.6, 0.8)
		return _wav(b, 0.6))
	_takes("death", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(3.0)
		_tone(b, 0.0, 2.8, 50.0, 30.0, 1.0, 1.0)
		_noise(b, 0.0, 2.0, 30.0, 500.0, 0.6, 1.2)
		for f in [110.0, 116.5, 164.8]:
			_tone(b, 0.1, 2.6, f, f * 0.94, 0.25, 1.0, 0.3)
		return _wav(b, 0.8))
	_takes("heartbeat", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.5)
		_tone(b, 0.0, 0.14, 55.0, 40.0, 1.0, 4.0, 0.01)
		_tone(b, 0.16, 0.16, 50.0, 38.0, 0.8, 4.0, 0.01)
		return _wav(b, 0.8))

	# The compound
	_takes("bell", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(4.0)
		for p in [[1.0, 0.5], [2.0, 0.3], [2.76, 0.25], [5.4, 0.12], [0.5, 0.3]]:
			_tone(b, 0.0, 3.9, 196.0 * p[0], 196.0 * p[0], p[1], 0.9, 0.003)
		return _wav(b, 0.6))
	_takes("speaker", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.6)
		_noise(b, 0.0, 1.5, 300.0, 4000.0, 0.5, 0.5, 0.05)
		_tone(b, 0.0, 1.5, 60.0, 60.0, 0.3, 0.5, 0.05)
		_tone(b, 0.0, 1.5, 120.0, 120.0, 0.2, 0.5, 0.05)
		for k in 10:
			_noise(b, _rng.randf_range(0.0, 1.4), 0.03, 1500.0, 8000.0, 0.8, 6.0)
		return _wav(b, 0.5))

	# The endgame: the Penitent's clock and chain, and the choir that hums
	_takes("tick", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.08)
		_noise(b, 0.0, 0.02, 2500.0, 7000.0, 0.7, 9.0)
		_tone(b, 0.0, 0.05, 1400.0 + i * 220.0, 1300.0, 0.4, 9.0)
		return _wav(b, 0.6))
	_takes("chime", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.2)
		for p in [[1.0, 0.5], [2.4, 0.25], [3.9, 0.12]]:
			_tone(b, 0.0, 1.15, 660.0 * p[0], 650.0 * p[0], p[1], 2.5, 0.002)
		return _wav(b, 0.6))
	_takes("scrape", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.6)
		_noise(b, 0.0, 0.55, 200.0 + i * 60.0, 1800.0, 0.6, 1.5, 0.08)
		_tone(b, 0.0, 0.5, 80.0, 70.0, 0.3, 2.0, 0.05)
		return _wav(b, 0.6))
	_takes("slam", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.7)
		_tone(b, 0.0, 0.6, 55.0, 32.0, 1.0, 4.0, 0.002)
		_noise(b, 0.0, 0.3, 60.0, 1200.0, 1.0, 5.0)
		_tone(b, 0.0, 0.5, 420.0, 400.0, 0.3, 5.0)
		return _wav(b, 0.9))
	_takes("hum", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(2.0)
		for f in [110.0, 138.6, 164.8]:
			_tone(b, 0.0, 2.0, f, f * 1.005, 0.25, 0.8, 0.4)
		return _wav(b, 0.5))

	# Lenore, at the wellhead: a child humming a hymn's first line, from a long way down the
	# shaft, with the shaft's echo under it (Jaime, 12 Dec: only heard and glimpsed)
	_takes("well_hum", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(4.2)
		var tune := [[392.0, 0.5], [440.0, 0.5], [493.9, 0.7], [440.0, 0.4], [392.0, 0.5], [329.6, 0.9]]
		if i == 1:
			tune = [[493.9, 0.6], [440.0, 0.4], [392.0, 0.9], [392.0, 0.5]]
		for echo in [[0.0, 0.32], [0.21, 0.14], [0.47, 0.06]]:
			var at: float = 0.1 + echo[0]
			for nt in tune:
				var f: float = nt[0]
				# A small voice: the note, a soft octave, and breath
				_tone(b, at, nt[1] + 0.12, f * 0.995, f * 1.004, echo[1], 1.2, 0.06)
				_tone(b, at, nt[1] + 0.1, f * 2.0, f * 2.01, echo[1] * 0.18, 1.6, 0.06)
				_noise(b, at, nt[1], 900.0, 3200.0, echo[1] * 0.12, 1.4, 0.05)
				at += nt[1]
		return _wav(b, 0.45))
	# Something under the water, close, and gone: a slap and a long drip
	_takes("well_splash", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.4)
		_noise(b, 0.0, 0.35, 150.0, 2400.0, 1.0, 3.0, 0.004)
		_tone(b, 0.0, 0.25, 140.0, 60.0, 0.6, 4.0)
		for k in 4:
			_tone(b, 0.45 + k * 0.22, 0.08, 1400.0 - k * 90.0, 900.0, 0.25, 6.0)
		return _wav(b, 0.6))

	_build_below()


# ---------------------------------------------------------------- the Lab's and the Crypt's events

func _build_below() -> void:
	# The Stringer (stringer_boss.gd): the flash charging, the flash, the current, and his feet in water
	_takes("pan_whine", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.5)
		_tone(b, 0.0, 1.45, 640.0, 5200.0, 0.55, 0.1, 0.35)
		_tone(b, 0.0, 1.45, 648.0, 5290.0, 0.35, 0.1, 0.35)
		_tone(b, 0.0, 1.4, 60.0, 62.0, 0.30, 0.2, 0.2)
		return _wav(b, 0.45))
	# The shutter in his face: down, and up again. Leaves of thin steel, wet
	_takes("shutter", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.5)
		_noise(b, 0.08, 0.34, 1500.0, 4200.0, 0.20, 1.2, 0.15)
		_noise(b, 0.41, 0.10, 700.0, 5200.0, 1.0, 5.0)
		_tone(b, 0.41, 0.14, 520.0, 300.0, 0.55, 5.0)
		_noise(b, 0.80, 0.42, 1300.0, 3600.0, 0.15, 1.2, 0.2)
		_noise(b, 1.22, 0.09, 1200.0, 6400.0, 0.8, 5.0)
		_tone(b, 1.22, 0.10, 780.0, 560.0, 0.35, 5.0)
		return _wav(b, 0.95))
	_takes("shutter_soft", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.4)
		_noise(b, 0.09, 0.04, 900.0, 4800.0, 0.8, 7.0)
		_tone(b, 0.09, 0.07, 1200.0, 820.0, 0.25, 7.0)
		_noise(b, 0.32, 0.03, 1500.0, 6000.0, 0.35, 7.0)
		return _wav(b, 0.4))
	_takes("pan_pop", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.8)
		_noise(b, 0.0, 0.12, 800.0, 9000.0, 1.0, 5.0)
		_tone(b, 0.0, 0.25, 220.0, 70.0, 0.8, 5.0)
		_tone(b, 0.05, 0.7, 3100.0, 2900.0, 0.12, 2.0, 0.01)
		return _wav(b, 0.8))
	_takes("shock", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.6)
		_noise(b, 0.0, 0.08, 500.0, 8000.0, 1.0, 5.0)
		for k in 9:
			_noise(b, 0.10 + k * 0.13 + 0.03 * (k % 3), 0.07, 1200.0, 7000.0, 0.8 - k * 0.06, 5.0)
		_saw(b, 0.0, 1.4, 60.0, 58.0, 900.0, 0.8, 0.02)
		return _wav(b, 0.7))
	_takes("wade", 3, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.55)
		_noise(b, 0.0, 0.30, 180.0 + i * 40.0, 1700.0, 0.9, 3.5, 0.02)
		_noise(b, 0.16, 0.30, 600.0, 3200.0, 0.35, 4.0, 0.03)
		return _wav(b, 0.5))
	# Someone who hasn't breathed in weeks, breathing in once
	_takes("breath", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.1)
		_noise(b, 0.0, 0.7, 500.0, 2600.0, 0.6, 1.0, 0.45)
		_noise(b, 0.75, 0.3, 300.0, 1500.0, 0.25, 3.0, 0.05)
		return _wav(b, 0.35))
	# A leather strap taking weight, and the buckle letting go
	_takes("strap", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(1.0)
		_creak(b, 0.0, 0.62, 26.0 + i * 5.0, 70.0, 620.0, 1.4)
		_noise(b, 0.66, 0.05, 1200.0, 6000.0, 0.9, 6.0)
		_tone(b, 0.66, 0.2, 2100.0, 1900.0, 0.4, 4.0)
		_tone(b, 0.74, 0.16, 1700.0, 1600.0, 0.25, 5.0)
		return _wav(b, 0.6))
	# A skull coming off a shelf: once, twice, and a roll across flagstones
	_takes("skull_roll", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.9)
		for hit in [[0.0, 1.0], [0.24, 0.6], [0.40, 0.35]]:
			_tone(b, hit[0], 0.12, 640.0, 520.0, hit[1], 7.0)
			_noise(b, hit[0], 0.06, 500.0, 3500.0, hit[1], 7.0)
		for k in 9:
			var at := 0.55 + k * (0.10 + k * 0.006)
			_tone(b, at, 0.07, 420.0 - k * 9.0, 380.0, 0.30 - k * 0.028, 6.0)
			_noise(b, at, 0.05, 250.0, 1600.0, 0.22 - k * 0.02, 5.0)
		return _wav(b, 0.7))
	# The speakers pulled out in the middle of a word: the hum, a pop, and nothing
	_takes("speaker_cut", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.5)
		_tone(b, 0.0, 0.18, 120.0, 118.0, 0.4, 0.5, 0.01)
		_noise(b, 0.18, 0.03, 200.0, 5000.0, 1.0, 5.0)
		_tone(b, 0.18, 0.1, 80.0, 40.0, 0.8, 5.0)
		return _wav(b, 0.6))
	# A car horn a long way down in the river, held, and let go
	_takes("drowned_horn", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(3.6)
		for f in [98.0, 123.5]:
			_saw(b, 0.1, 2.9, f, f * 0.97, 340.0, 0.5, 0.35)
		_noise(b, 0.0, 3.5, 40.0, 220.0, 0.3, 0.5, 0.6)
		for k in 7:
			_tone(b, 0.4 + k * 0.37, 0.14, 210.0 + 40.0 * (k % 3), 340.0 + 60.0 * (k % 2), 0.12, 3.0)
		return _wav(b, 0.5))
	# A bell rope taking weight in the dark, and the beam it hangs from
	_takes("rope", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(2.4)
		_creak(b, 0.0, 0.9, 14.0, 60.0, 420.0, 1.0)
		_creak(b, 1.2, 1.0, 11.0, 50.0, 360.0, 0.7)
		return _wav(b, 0.45))
	# The tower bell: the only real bell in the game. A bronze that size takes a long time to stop
	_takes("great_bell", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(6.5)
		for p in [[73.0, 0.9, 0.55], [146.5, 1.0, 0.7], [174.0, 0.7, 0.9], [219.0, 0.55, 1.1], [293.0, 0.6, 1.3], [440.0, 0.32, 1.9], [587.0, 0.2, 2.6], [880.0, 0.12, 3.6]]:
			_tone(b, 0.0, 6.4, p[0], p[0], p[1] * 0.5, p[2])
			_tone(b, 0.0, 6.4, p[0] * 1.004, p[0] * 1.004, p[1] * 0.4, p[2])
		_noise(b, 0.0, 0.05, 300.0, 4500.0, 0.8, 6.0)
		return _wav(b, 0.9))
	# A bird, one of a few, outside
	_takes("bird", 4, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.9)
		var base: float = 2300.0 + i * 420.0
		for k in 2 + i % 3:
			var at := k * (0.13 + 0.03 * (i % 2))
			_tone(b, at, 0.09, base, base * (1.28 if (k + i) % 2 == 0 else 0.8), 0.5, 3.5, 0.01)
		return _wav(b, 0.35))
	# A lock on one door, turned by someone on the other side of it
	_takes("lock_turn", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.7)
		_noise(b, 0.0, 0.05, 1500.0, 5000.0, 0.5, 5.0)
		_creak(b, 0.05, 0.25, 40.0, 60.0, 1500.0, 0.6)
		_noise(b, 0.34, 0.05, 300.0, 2600.0, 1.0, 5.0)
		_tone(b, 0.34, 0.2, 130.0, 85.0, 1.0, 5.0)
		return _wav(b, 0.7))


# ---------------------------------------------------------------- the Tireless and the Keeper

func _build_creatures() -> void:
	# The Tireless: nails skittering on tile, a hiss when it finds you, a shriek before it leaps
	_takes("claws", 3, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.35)
		for k in 6:
			_noise(b, k * 0.05 + _rng.randf_range(0.0, 0.015), 0.025, 2500.0, 9000.0, 1.0 - k * 0.08, 7.0)
			_tone(b, k * 0.05, 0.02, 2200.0 + i * 300.0, 1800.0, 0.3, 8.0)
		return _wav(b, 0.5))
	_takes("hiss", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.9)
		_noise(b, 0.0, 0.85, 1800.0, 7500.0, 0.9, 1.2, 0.08)
		_saw(b, 0.0, 0.8, 210.0 + i * 25.0, 180.0, 1800.0, 0.5, 0.1)
		return _wav(b, 0.55))
	_takes("screech", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.7)
		_saw(b, 0.0, 0.65, 520.0 + i * 40.0, 1350.0, 2600.0, 1.2, 0.03)
		_saw(b, 0.0, 0.65, 780.0 + i * 60.0, 2000.0, 3400.0, 0.6, 0.03)
		_noise(b, 0.0, 0.6, 2500.0, 9000.0, 0.35, 1.0, 0.05)
		return _wav(b, 0.75))
	# The Keeper: the keys you hear first, the footsteps that shake the floor, the doors he opens
	_takes("keys", 3, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.9)
		for k in 16:
			var at := _rng.randf_range(0.0, 0.55)
			var f := _rng.randf_range(2300.0, 5200.0)
			_tone(b, at, 0.25, f, f * 0.995, _rng.randf_range(0.3, 0.8), 3.0, 0.001)
			_tone(b, at, 0.2, f * 1.52, f * 1.5, 0.2, 4.0, 0.001)
			_noise(b, at, 0.02, 3000.0, 10000.0, 0.3, 6.0)
		return _wav(b, 0.5))
	_takes("keeper_step", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(0.5)
		_tone(b, 0.0, 0.45, 58.0 - i * 4.0, 36.0, 1.0, 3.0, 0.004)
		_noise(b, 0.0, 0.2, 60.0, 900.0, 0.8, 5.0)
		return _wav(b, 0.9))
	_takes("door_bang", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(1.2)
		_creak(b, 0.0, 0.35, 30.0, 60.0, 900.0, 1.0)
		_tone(b, 0.32, 0.6, 70.0, 45.0, 1.0, 4.0, 0.003)
		_noise(b, 0.32, 0.4, 80.0, 2500.0, 1.0, 5.0)
		return _wav(b, 0.9))
	_takes("keeper_swing", 1, func(_i: int) -> AudioStreamWAV:
		var b := _buf(0.8)
		_noise(b, 0.0, 0.45, 200.0, 1800.0, 0.6, 1.5, 0.25)   # the whoosh as it comes down
		for k in 8:
			var f := _rng.randf_range(1800.0, 4200.0)
			_tone(b, 0.42 + _rng.randf_range(0.0, 0.08), 0.3, f, f, 0.5, 3.0)
		_tone(b, 0.42, 0.3, 90.0, 50.0, 0.9, 4.0)
		return _wav(b, 0.8))
	_takes("keeper_breath", 2, func(i: int) -> AudioStreamWAV:
		var b := _buf(1.6)
		_saw(b, 0.0, 1.5, 52.0 + i * 4.0, 46.0, 260.0, 1.2, 0.4)
		_noise(b, 0.0, 1.5, 100.0, 900.0, 0.25, 0.6, 0.4)
		return _wav(b, 0.55))

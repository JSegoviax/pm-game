extends Node
## The score, registered as the autoload "Music".
##
## Everything here is made in code when the game starts, like the sound effects: no audio files,
## nothing to license. The score is a stack of loops that all last exactly 16 seconds and play in
## step with each other. Each loop is a layer, and what's happening sets how loud each layer is:
##
##   refuge     the typewriter rooms: a slow, sad tune that says you're safe for now
##   bed_*      each area's ground: the old house upstairs, the lab's hum, the crypt's deep stone
##   tex_*      each area's noises: creaks and knocks, drips and cooling pipes, whispers
##   unease     a cluster of strings that leans in as the night gets worse
##   pulse      a slow drum, when something in the room could come for you
##   drive      toms and a bass line, when something is coming for you
##   shriek     high strings, when it's on top of you
##   sick       a seasick wobble, when you're badly hurt
##   choir      voices from below: faint on the stairs, all around you in the crypt
##   title      the title screen
##
## Most layers are always playing, just at no volume, so bringing one in never falls out of step.
## Stingers (a bell when the compound wakes, a drop when you go further down, the end of a night)
## play once on top. The music only listens: it never changes the game.
##
## The game tells it two things: Music.title() on the title screen, Music.begin_night(main) when
## a night starts. Everything else it works out for itself, each frame, from the night.

const RATE := 16000          # low and a little rough on purpose, like the sound effects
const LOOP := 16.0           # seconds; every layer is exactly this long
const N := 256000            # RATE * LOOP
const TSZ := 2048            # wavetable size

const LAYERS := ["title", "refuge", "bed_house", "bed_lab", "bed_crypt", "tex_house", "tex_lab",
	"tex_crypt", "unease", "pulse", "drive", "shriek", "sick", "choir"]
const STINGERS := ["toll", "descent", "taken", "requiem", "hymn"]
## Built in this order, so the title is ready first and the first room soon after.
const BUILD_ORDER := ["title", "bed_house", "refuge", "tex_house", "unease", "pulse", "drive",
	"sick", "toll", "taken", "shriek", "bed_lab", "tex_lab", "descent", "bed_crypt", "tex_crypt",
	"choir", "requiem", "hymn"]

## How loud each layer is at full strength (dB), so the stack stays balanced.
const GAIN_DB := {
	"title": -6.0, "refuge": -7.0,
	"bed_house": -8.0, "bed_lab": -9.0, "bed_crypt": -8.0,
	"tex_house": -11.0, "tex_lab": -12.0, "tex_crypt": -11.0,
	"unease": -12.0, "pulse": -9.0, "drive": -6.0, "shriek": -12.0, "sick": -12.0, "choir": -9.0,
}
const STING_DB := {"toll": -5.0, "descent": -6.0, "taken": -4.0, "requiem": -6.0, "hymn": -7.0}
## Seconds to come in, and to go out. Danger comes in fast and lingers after it's gone.
const ATTACK := {"drive": 0.5, "shriek": 0.35, "pulse": 1.2, "unease": 2.5}
const RELEASE := {"drive": 4.0, "shriek": 2.0, "pulse": 5.0, "unease": 7.0, "refuge": 2.5, "sick": 3.0}
const DEFAULT_ATTACK := 2.5
const DEFAULT_RELEASE := 4.0

## Which area a room belongs to, and how deep it is (deeper is worse).
const SAFE := ["Records Room", "Staff Lounge"]   # without a night; with one, main.is_safe_room() (every typewriter room)
const LAB := ["Lab Corridor", "Trial Ward", "Monitor Room", "Staff Lounge", "Cold Storage", "Bath Hall"]
const CRYPT := ["Ossuary", "Choir Nave", "Ashgrove's Sanctum"]

var main: Node = null          # the night being played, while there is one
var mode := "idle"             # idle, title, night, over
var levels := {}               # layer -> 0..1, what's playing now
var targets := {}              # layer -> 0..1, where it's heading
var state := {}                # what the music read from the night this frame (for tests)
var intensity := 0.0           # 0 calm .. 1 as bad as it gets, for tests and the debug readout

var _players := {}             # layer -> AudioStreamPlayer
var _sting: AudioStreamPlayer
var _stings := {}              # name -> AudioStreamWAV
var _web_queue: Array = []     # web build only: pieces still to take up, one a frame
var _shipped := {}             # web build only: name -> AudioStreamWAV, made before the export
var _pending: Array = []       # stems built on the worker, waiting to be handed to a player
var _mutex := Mutex.new()
var _task := -1
var _abort := false
var _combat := 0.0             # seconds of "a fight just happened" left
var _chase := 0.0              # seconds of "the choir is after you" left
var _over := 0.0               # the night has ended: fade time
var _seen_areas := {}          # areas reached tonight, for the drop when you go deeper
var _hush_choir := 0.0         # seconds the singing has stopped for (story event C03)
var choir_pitch := 1.0         # the hymn drops a tone for every seal in the Sanctum's door (C02)
var _filter: AudioEffectLowPassFilter
var _bus := -1
var _gs: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the music carries on under menus and dialogue
	reset_levels()
	_sting = AudioStreamPlayer.new()
	_sting.bus = "Music"
	add_child(_sting)
	_setup_bus()
	_gs = get_node("/root/GameState")   # by path, so tests can preload this script before autoloads exist
	_gs.logged.connect(_on_event)
	if OS.has_feature("web"):
		# The web build has no worker threads, so a task here would run all at once and hold the
		# page on a black screen while the whole score builds. It comes ready made (SHIPPED), or, in
		# a build without that file, is made one piece a frame.
		_web_queue = BUILD_ORDER.duplicate()
		_shipped = shipped()
	else:
		_task = WorkerThreadPool.add_task(_build_all, false, "Build the score")


func _exit_tree() -> void:
	_abort = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func reset_levels() -> void:
	for l in LAYERS:
		levels[l] = 0.0
		targets[l] = 0.0


## True once every layer and stinger has been built.
func ready_all() -> bool:
	return _players.size() == LAYERS.size() and _stings.size() == STINGERS.size()


# ---------------------------------------------------------------- what the game tells it

func title() -> void:
	main = null
	mode = "title"
	_over = 0.0


func begin_night(m: Node) -> void:
	main = m
	mode = "night"
	_over = 0.0
	_combat = 0.0
	_chase = 0.0
	_seen_areas = {}


func _on_event(e: Dictionary) -> void:
	if mode != "night":
		return
	match str(e.type):
		"alert":
			stinger("toll")
		"shot", "swing", "shove", "hurt":
			_combat = maxf(_combat, 6.0)
		"choir_called":
			_chase = 45.0
		"room":
			var a := area_of(str(e.get("room", "")))
			if not _seen_areas.has(a):
				_seen_areas[a] = true
				if a == "lab" or a == "crypt":
					stinger("descent")
		"missing":
			var cause := str(e.get("cause", ""))
			mode = "over"
			if cause.begins_with("came back"):
				_over = 3.0
				stinger("requiem", 2.0)
			elif cause.begins_with("kept"):
				_over = 3.0
				stinger("hymn", 2.0)
			else:
				_over = 0.4   # caught: the music is cut off
				stinger("taken")


## The singing stops, all at once, for `seconds`. Then it goes on.
func hush_choir(seconds: float) -> void:
	_hush_choir = seconds


func stinger(name: String, delay := 0.0) -> void:
	if not _stings.has(name):
		return
	if delay > 0.0:
		await get_tree().create_timer(delay, true, false, true).timeout
	_sting.stream = _stings[name]
	_sting.volume_db = STING_DB[name]
	_sting.play()


# ---------------------------------------------------------------- reading the night

static func area_of(room: String) -> String:
	if room in CRYPT:
		return "crypt"
	if room in LAB:
		return "lab"
	return "house"


## What the night looks like to the music, read from the game. Cheap: a few residents at most.
func _read_night() -> Dictionary:
	var s := {"room": "", "safe": false, "alert": 0, "awake": false, "night_time": 0.0,
		"threat": 0.0, "hunted": 0.0, "combat": 0.0, "chase": 0.0, "hush": 0.0,
		"health": 5, "story": false, "menu": false}
	if main == null or not is_instance_valid(main) or not main.get("_started"):
		return s
	var room: String = main._room
	s.room = room
	s.alert = _gs.alert()
	s["walk"] = main.last_walk.kind if main.last_walk else ""
	s.awake = main.awake()
	s.night_time = _gs.night_time
	s["seals"] = ["seal_word_set", "seal_blood_set", "seal_bone_set"].filter(func(k) -> bool: return _gs.world(k)).size()
	var p: Node3D = main.player
	if p != null:
		s.health = int(p.health)
	var box: AABB = main._bounds.get(room, AABB())
	var any_hostile := false
	for r in main.residents:
		if not is_instance_valid(r) or not r.is_inside_tree() or r.is_dead() or p == null or not p.is_inside_tree():
			continue
		if not box.has_point(r.global_position + Vector3(0, 0.5, 0)):
			continue
		var lucid: bool = r.threshold >= 99 and not r.provoked
		if lucid:
			continue
		var d: float = r.global_position.distance_to(p.global_position)
		var near := clampf(1.0 - (d - 1.5) / 9.0, 0.0, 1.0)
		var st: String = r.state_name()
		match st:
			"stalking", "windup", "lunge", "recover", "stunned":
				any_hostile = true
				s.hunted = maxf(s.hunted, 0.55 + 0.45 * near)
				if st == "windup" or st == "lunge":
					s.combat = 1.0
			"stirring", "rising":
				s.threat = maxf(s.threat, 0.5 + 0.4 * near)
			"down":
				s.threat = maxf(s.threat, 0.25 * near)
			"asleep":
				s.threat = maxf(s.threat, 0.35 * near)
			_:
				if r.kind == "listener":
					s.hush = maxf(s.hush, clampf(1.0 - d / 10.0, 0.3, 1.0))   # it's listening
					s.threat = maxf(s.threat, 0.5 + 0.3 * near)
				else:
					s.threat = maxf(s.threat, 0.3 + 0.4 * near)
	# The hunters, when the game has them: GameState.chase is 0 calm, about 0.35 when the keeper's
	# keys are coming, 0.6 when a Tireless hunts you, 1 when the keeper is in the room after you.
	var hunt: float = float(_gs.get("chase")) if _gs.get("chase") != null else 0.0
	if hunt >= 0.5:
		s.hunted = maxf(s.hunted, hunt)
		any_hostile = true
	elif hunt > 0.0:
		s.threat = maxf(s.threat, minf(0.9, hunt * 2.0))
	s.safe = _safe(room) and not any_hostile
	s.combat = maxf(s.combat, clampf(_combat / 6.0, 0.0, 1.0))
	s.chase = 1.0 if _chase > 0.0 and area_of(room) == "crypt" else 0.0
	var paused: bool = get_tree().paused
	s.story = paused and main._busy and not main._dead
	s.menu = paused and not main._busy and not main._dead
	return s


## Where every layer should be heading, for a given night. Pure, so tests can call it.
## 0 is silent and 1 is full strength.
static func mix_for(s: Dictionary) -> Dictionary:
	var t := {}
	for l in LAYERS:
		t[l] = 0.0
	var room: String = s.get("room", "")
	var area := area_of(room)
	match str(s.get("walk", "")):   # the walk out of an ending (last_walk.gd)
		"his_story":
			t.choir = 0.45   # they never stopped, and tonight it carries through the whole house
			t["bed_" + area] = 0.4
			return t
		"expose", "morning":
			return t   # not a note
	var depth: float = {"house": 0.0, "lab": 1.0, "crypt": 2.0}[area]
	if room == "Basement Stairs":
		depth = 0.6
	# Dread: how bad the night is in general. It only climbs: deeper, louder alarms, later, the Kept awake.
	var dread := 0.1 + 0.17 * depth + 0.12 * float(s.get("alert", 0)) \
		+ (0.15 if s.get("awake", false) else 0.0) + 0.1 * clampf(float(s.get("night_time", 0.0)) / 1200.0, 0.0, 1.0)
	dread = clampf(dread, 0.0, 0.85)
	var threat: float = s.get("threat", 0.0)
	var hunted: float = s.get("hunted", 0.0)
	var combat: float = s.get("combat", 0.0)
	var chase: float = s.get("chase", 0.0)
	var hush: float = s.get("hush", 0.0)
	var danger := maxf(maxf(hunted, combat), chase)
	var tension := maxf(threat, dread)

	if s.get("safe", false) and danger < 0.2:
		t.refuge = 1.0
		t["bed_" + area] = 0.15
	else:
		t["bed_" + area] = 1.0
		t["tex_" + area] = clampf(0.35 + 0.5 * dread + 0.2 * threat, 0.0, 1.0) * (1.0 - 0.5 * hush)
		t.unease = clampf((tension - 0.2) / 0.5, 0.0, 1.0) * 0.85 + 0.15 * danger
		t.pulse = clampf((maxf(threat, danger) - 0.25) / 0.45, 0.0, 1.0)
		t.drive = clampf((danger - 0.3) / 0.45, 0.0, 1.0)
		t.shriek = clampf((danger - 0.75) / 0.25, 0.0, 1.0)
		# Near the blind ones, the music holds its breath so you can hear yourself walk
		t.pulse *= 1.0 - 0.85 * hush * (1.0 - hunted)
		t.drive *= 1.0 - 0.8 * hush * (1.0 - hunted)
	# Voices from below: faint on the stairs, then all around you
	if room == "Basement Stairs":
		t.choir = 0.3
	elif area == "crypt":
		t.choir = {"Ossuary": 0.35, "Choir Nave": 0.85, "Ashgrove's Sanctum": 0.6}.get(room, 0.4)
		t.choir = maxf(t.choir, chase)
	# Badly hurt: the music turns sick
	var hp: int = s.get("health", 5)
	if hp <= 2 and hp > 0:
		t.sick = 0.55 if hp == 2 else 1.0
	# Talking to someone, reading, the briefing, the map: the music steps back
	if s.get("story", false):
		for l in t:
			t[l] *= 0.45
		t.drive = 0.0
		t.shriek = 0.0
		if room == "Ashgrove's Sanctum":
			t.choir = 0.5
			t.unease = maxf(t.unease, 0.4)
	return t


## How bad things are, 0 to 1, for tests and the stats readout.
static func intensity_of(t: Dictionary) -> float:
	return clampf(0.15 * t.get("unease", 0.0) + 0.2 * t.get("pulse", 0.0) + 0.35 * t.get("drive", 0.0) \
		+ 0.2 * t.get("shriek", 0.0) + 0.1 * t.get("sick", 0.0) \
		+ 0.1 * maxf(t.get("tex_house", 0.0), maxf(t.get("tex_lab", 0.0), t.get("tex_crypt", 0.0))), 0.0, 1.0)


# ---------------------------------------------------------------- each frame

func _process(delta: float) -> void:
	if not _web_queue.is_empty():
		var name: String = _web_queue.pop_front()
		_pending.append([name, _shipped[name] if _shipped.has(name) else to_pcm(build(name))])
	_take_pending()
	_combat = maxf(0.0, _combat - delta)
	_chase = maxf(0.0, _chase - delta)
	_hush_choir = maxf(0.0, _hush_choir - delta)
	if mode == "night" and (main == null or not is_instance_valid(main)):
		mode = "idle"   # the scene went away (a new night, or back to the title)
	match mode:
		"title":
			for l in LAYERS:
				targets[l] = 1.0 if l == "title" else 0.0
		"night":
			state = _read_night()
			targets = mix_for(state)
		_:
			for l in LAYERS:
				targets[l] = 0.0
	step(delta)
	choir_pitch = move_toward(choir_pitch, tone_for(int(state.get("seals", 0)) if mode == "night" else 0), delta * 0.04)
	var menu: bool = mode == "night" and state.get("menu", false)
	var hp: int = state.get("health", 5) if mode == "night" else 5
	# Muffled under the pause menu, and when you're close to the end
	var cutoff := 16000.0
	if menu:
		cutoff = 900.0
	elif hp == 1:
		cutoff = 3500.0
	elif hp == 2:
		cutoff = 7000.0
	if _filter != null:
		_filter.cutoff_hz = lerpf(_filter.cutoff_hz, cutoff, clampf(delta * 3.0, 0.0, 1.0))
	_apply(-5.0 if menu else 0.0)


## How low the hymn has gone, with this many seals in the door: a whole tone for each.
static func tone_for(seals: int) -> float:
	return pow(2.0, -2.0 * clampi(seals, 0, 3) / 12.0)


## Moves every layer toward its target. Separate from _process so tests can run it offline.
func step(delta: float) -> void:
	var fade_out := _over if mode == "over" else 0.0
	for l in LAYERS:
		var tgt: float = targets.get(l, 0.0)
		var cur: float = levels[l]
		var secs: float
		if fade_out > 0.0:
			secs = fade_out
		elif tgt > cur:
			secs = ATTACK.get(l, DEFAULT_ATTACK)
		else:
			secs = RELEASE.get(l, DEFAULT_RELEASE)
		levels[l] = move_toward(cur, tgt, delta / secs)
	intensity = intensity_of(levels)


## Takes every layer back `seconds`: in a browser that much was mixed and never heard (web_sound.gd).
func back(seconds: float) -> void:
	for p: AudioStreamPlayer in _players.values():
		if p.playing:
			p.seek(fposmod(p.get_playback_position() - seconds * p.pitch_scale, LOOP))


func _apply(duck_db: float) -> void:
	for l in _players:
		var p: AudioStreamPlayer = _players[l]
		var lv: float = levels[l]
		p.volume_db = -80.0 if lv < 0.002 else GAIN_DB[l] + linear_to_db(lv) + duck_db
		if l == "choir":
			if _hush_choir > 0.0:
				p.volume_db = -80.0
			p.pitch_scale = choir_pitch


func _setup_bus() -> void:
	_bus = AudioServer.get_bus_index("Music")
	if _bus < 0:
		return
	_filter = AudioEffectLowPassFilter.new()
	_filter.cutoff_hz = 16000.0
	_filter.resonance = 0.5
	AudioServer.add_bus_effect(_bus, _filter)
	var verb := AudioEffectReverb.new()
	verb.room_size = 0.75
	verb.damping = 0.6
	verb.spread = 0.8
	verb.wet = 0.22
	verb.dry = 0.9
	AudioServer.add_bus_effect(_bus, verb)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(_bus, lim)


# ---------------------------------------------------------------- handing built stems to players

func _take_pending() -> void:
	if _pending.is_empty():
		return
	_mutex.lock()
	var got := _pending.duplicate()
	_pending.clear()
	_mutex.unlock()
	for item in got:
		var name: String = item[0]
		var w: AudioStreamWAV = item[1] if item[1] is AudioStreamWAV else _wav(item[1], name in LAYERS)
		if name in STINGERS:
			_stings[name] = w
			continue
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.stream = w
		p.volume_db = -80.0
		add_child(p)
		# Start in step with whatever is already playing
		var at := 0.0
		for other in _players.values():
			if (other as AudioStreamPlayer).playing:
				at = fmod((other as AudioStreamPlayer).get_playback_position() + AudioServer.get_time_since_last_mix(), LOOP)
				break
		p.play(at)
		_players[name] = p
		var log := get_node_or_null("/root/PlayLog")
		if log != null:
			log.sound_started("music", name, "Music")


## The score, made before the web build was exported (tools/web/bake_score.gd). Each piece takes the
## page a third of a second or more to make, and the sound tears every time.
const SHIPPED := "res://data/web/score.res"

static func shipped(path := SHIPPED) -> Dictionary:
	if not ResourceLoader.exists(path):
		return {}
	var res := ResourceLoader.load(path)
	return res.get_meta("pieces", {}) if res != null else {}


## A piece as SHIPPED keeps it: the same samples, pressed to a fifth of the size.
static func pressed(data: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.load_from_buffer(_wav_file(data), {"compress/mode": 2, "edit/trim": false, "edit/normalize": false})
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = data.size() / 2
	return w


static func _wav_file(data: PackedByteArray) -> PackedByteArray:
	var f := StreamPeerBuffer.new()
	f.put_data("RIFF".to_ascii_buffer())
	f.put_u32(36 + data.size())
	f.put_data("WAVEfmt ".to_ascii_buffer())
	f.put_u32(16)
	f.put_u16(1)
	f.put_u16(1)
	f.put_u32(RATE)
	f.put_u32(RATE * 2)
	f.put_u16(2)
	f.put_u16(16)
	f.put_data("data".to_ascii_buffer())
	f.put_u32(data.size())
	f.put_data(data)
	return f.data_array


static func _wav(data: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = data.size() / 2
	return w


# ---------------------------------------------------------------- building the score (worker thread)

func _build_all() -> void:
	for name in BUILD_ORDER:
		if _abort:
			return
		var b := build(name)
		var data := to_pcm(b)
		_mutex.lock()
		_pending.append([name, data])
		_mutex.unlock()


## One layer or stinger, as samples. Same every time: each has its own seed.
static func build(name: String) -> PackedFloat32Array:
	var g := Synth.new(hash("pm-music:" + name))
	match name:
		"title": return g.title()
		"refuge": return g.refuge()
		"bed_house": return g.bed_house()
		"bed_lab": return g.bed_lab()
		"bed_crypt": return g.bed_crypt()
		"tex_house": return g.tex_house()
		"tex_lab": return g.tex_lab()
		"tex_crypt": return g.tex_crypt()
		"unease": return g.unease()
		"pulse": return g.pulse()
		"drive": return g.drive()
		"shriek": return g.shriek()
		"sick": return g.sick()
		"choir": return g.choir()
		"toll": return g.toll()
		"descent": return g.descent()
		"taken": return g.taken()
		"requiem": return g.requiem()
		"hymn": return g.hymn()
	return PackedFloat32Array()


## Levels every stem to the same loudness (about -18 dB RMS), never past -1 dB peak.
static func normalize(b: PackedFloat32Array) -> PackedFloat32Array:
	var peak := 0.000001
	var sq := 0.0
	for v in b:
		peak = maxf(peak, absf(v))
		sq += v * v
	var rms := sqrt(sq / maxf(1.0, b.size())) + 0.000001
	var k := minf(0.126 / rms, 0.89 / peak)
	for i in b.size():
		b[i] *= k
	return b


static func to_pcm(b: PackedFloat32Array) -> PackedByteArray:
	normalize(b)
	var data := PackedByteArray()
	data.resize(b.size() * 2)
	for i in b.size():
		data.encode_s16(i * 2, int(clampf(b[i], -1.0, 1.0) * 32767.0))
	return data


# ================================================================ the instruments and the parts

class Synth:
	var rng := RandomNumberGenerator.new()
	var _tables := {}

	func _init(seed_: int) -> void:
		rng.seed = seed_

	static func m(midi: float) -> float:
		return 440.0 * pow(2.0, (midi - 69.0) / 12.0)

	## Rounds a frequency so it fits a whole number of times into the loop: no seam.
	static func q(f: float) -> float:
		return maxf(1.0 / LOOP, roundf(f * LOOP) / LOOP)

	static func buf(seconds := LOOP) -> PackedFloat32Array:
		var b := PackedFloat32Array()
		b.resize(int(seconds * RATE))
		return b

	# ---------------------------------------------------------------- instruments

	## A single-cycle wave from harmonic amplitudes, so a note costs one lookup a sample.
	func table(name: String) -> PackedFloat32Array:
		if _tables.has(name):
			return _tables[name]
		var harm: Array = {
			"sine": [1.0],
			"organ": [1.0, 0.5, 0.22, 0.12, 0.05, 0.03],
			"soft": [1.0, 0.3, 0.1, 0.04],
			"string": [1.0, 0.5, 0.33, 0.25, 0.2, 0.16, 0.14, 0.12, 0.1, 0.08, 0.06, 0.05],
			"hum": [1.0, 0.6, 0.45, 0.2, 0.25, 0.08, 0.1],
			"glass": [1.0, 0.0, 0.35, 0.0, 0.15, 0.0, 0.07],
			"bass": [1.0, 0.7, 0.45, 0.3, 0.18, 0.1],
		}[name]
		var t := PackedFloat32Array()
		t.resize(TSZ)
		var peak := 0.0001
		for i in TSZ:
			var x := 0.0
			for k in harm.size():
				x += harm[k] * sin(TAU * (k + 1) * i / TSZ)
			t[i] = x
			peak = maxf(peak, absf(x))
		for i in TSZ:
			t[i] /= peak
		_tables[name] = t
		return t

	## A vowel ("ah") sung at one pitch: harmonics shaped by the mouth's resonances.
	func vowel(f: float) -> PackedFloat32Array:
		var key := "vowel%d" % int(f * 10.0)
		if _tables.has(key):
			return _tables[key]
		var formants := [[700.0, 1.0, 110.0], [1150.0, 0.5, 120.0], [2800.0, 0.25, 160.0], [3500.0, 0.12, 200.0]]
		var t := PackedFloat32Array()
		t.resize(TSZ)
		var amps := []
		var k := 1
		while k * f < RATE * 0.45 and k < 60:
			var hf := k * f
			var a := 0.0
			for fm in formants:
				var d: float = (hf - fm[0]) / fm[2]
				a += fm[1] / (1.0 + d * d)
			amps.append(a / k * 2.0 + 0.002)
			k += 1
		var peak := 0.0001
		for i in TSZ:
			var x := 0.0
			for h in amps.size():
				x += amps[h] * sin(TAU * (h + 1) * i / TSZ)
			t[i] = x
			peak = maxf(peak, absf(x))
		for i in TSZ:
			t[i] /= peak
		_tables[key] = t
		return t

	## A sustained tone that lasts the whole loop and joins its own start seamlessly.
	## The level swells `swells` times a loop, `depth` deep; vibrato `vib_c` times a loop.
	func drone(b: PackedFloat32Array, tab: PackedFloat32Array, f: float, amp: float, swells := 0, depth := 0.0, ph := 0.0, vib_c := 0, vib := 0.0) -> void:
		var inc := q(f) * TSZ / RATE
		var p := rng.randf() * TSZ   # each voice starts somewhere else, so they never all line up at the join
		var ws := TAU * swells / N
		var wv := TAU * vib_c / N
		for i in N:
			var g := amp
			if depth > 0.0:
				g *= 1.0 - depth * 0.5 * (1.0 - cos(ws * i + ph))
			p += inc * (1.0 + vib * sin(wv * i)) if vib > 0.0 else inc
			if p >= TSZ:
				p -= TSZ
			b[i] += tab[int(p)] * g

	## A note from a wavetable: fades in over `att`, out over `rel`. In a loop, it wraps around
	## the end back to the start, so a note that rings past the end isn't cut off.
	func note(b: PackedFloat32Array, tab: PackedFloat32Array, t0: float, dur: float, f: float, amp: float, att: float, rel: float, wrap := true, vib_hz := 0.0, vib := 0.0, f_end := 0.0) -> void:
		var size := b.size()
		var s0 := int(t0 * RATE)
		var n := int(dur * RATE)
		var p := rng.randf() * TSZ
		var inc0 := f * TSZ / RATE
		var inc1 := (f_end if f_end > 0.0 else f) * TSZ / RATE
		for i in n:
			var j := s0 + i
			if j >= size:
				if not wrap:
					break
				j %= size
			var t := float(i) / RATE
			var env := minf(minf(1.0, t / att), maxf(0.0, (dur - t) / rel))
			var inc := lerpf(inc0, inc1, float(i) / n)
			if vib > 0.0:
				inc *= 1.0 + vib * sin(TAU * vib_hz * t)
			p += inc
			while p >= TSZ:
				p -= TSZ
			b[j] += tab[int(p)] * env * amp

	## A struck note that dies away: a sine bent by another sine (FM), like a bell or a music box.
	func bell(b: PackedFloat32Array, t0: float, dur: float, f: float, ratio: float, index: float, amp: float, decay: float, wrap := true) -> void:
		var size := b.size()
		var s0 := int(t0 * RATE)
		var n := int(dur * RATE)
		var wc := TAU * f / RATE
		var wm := TAU * f * ratio / RATE
		for i in n:
			var j := s0 + i
			if j >= size:
				if not wrap:
					break
				j %= size
			var t := float(i) / RATE
			var env := exp(-decay * t) * minf(1.0, t / 0.004)
			b[j] += sin(wc * i + index * env * sin(wm * i)) * env * amp

	## A drum: a sine that drops in pitch, and a burst of noise.
	func drum(b: PackedFloat32Array, t0: float, dur: float, f0: float, f1: float, amp: float, noise: float, lo := 200.0, hi := 2000.0, wrap := true) -> void:
		var size := b.size()
		var s0 := int(t0 * RATE)
		var n := int(dur * RATE)
		var ph := 0.0
		var a_hi := exp(-TAU * hi / RATE)
		var a_lo := exp(-TAU * lo / RATE)
		var lp := 0.0
		var lp2 := 0.0
		for i in n:
			var j := s0 + i
			if j >= size:
				if not wrap:
					break
				j %= size
			var t := float(i) / RATE
			var env := exp(-5.0 * t / dur) * minf(1.0, t / 0.002)
			ph += TAU * lerpf(f0, f1, minf(1.0, t / (dur * 0.5))) / RATE
			var x := rng.randf() * 2.0 - 1.0
			lp = lp * a_hi + x * (1.0 - a_hi)
			lp2 = lp2 * a_lo + lp * (1.0 - a_lo)
			b[j] += (sin(ph) * amp + (lp - lp2) * noise * exp(-14.0 * t / dur)) * env

	## Noise in a band, for the whole loop. It's made a second longer than the loop and the
	## extra second is faded into the start, so the loop has no seam.
	func noise_bed(b: PackedFloat32Array, lo: float, hi: float, amp: float, swells := 0, depth := 0.0, am_hz := 0.0) -> void:
		var extra := RATE
		var x := PackedFloat32Array()
		x.resize(N + extra)
		var a_hi := exp(-TAU * hi / RATE)
		var a_lo := exp(-TAU * lo / RATE)
		var lp := 0.0
		var lp2 := 0.0
		var lp3 := 0.0
		var ws := TAU * swells / N
		for i in N + extra:
			var r := rng.randf() * 2.0 - 1.0
			lp = lp * a_hi + r * (1.0 - a_hi)
			lp3 = lp3 * a_hi + lp * (1.0 - a_hi)
			lp2 = lp2 * a_lo + lp3 * (1.0 - a_lo)
			var g := amp * (1.0 - depth * 0.5 * (1.0 - cos(ws * i)))
			if am_hz > 0.0:
				g *= absf(sin(PI * am_hz * i / RATE))
			x[i] = (lp3 - lp2) * g
		for i in N:
			if i < extra:
				var w := float(i) / extra
				b[i] += x[i] * sqrt(w) + x[i + N] * sqrt(1.0 - w)
			else:
				b[i] += x[i]

	## Noise through a resonance, enveloped: a breath, a whisper, a scrape.
	func breath(b: PackedFloat32Array, t0: float, dur: float, freq: float, qf: float, amp: float, freq2 := 0.0, wrap := true) -> void:
		var size := b.size()
		var s0 := int(t0 * RATE)
		var n := int(dur * RATE)
		var f1 := _bp(freq, qf)
		var f2 := _bp(freq2 if freq2 > 0.0 else freq * 1.7, qf)
		for i in n:
			var j := s0 + i
			if j >= size:
				if not wrap:
					break
				j %= size
			var t := float(i) / dur / RATE
			var env := sin(PI * t) * sin(PI * t)
			var x := rng.randf() * 2.0 - 1.0
			b[j] += (_bps(f1, x) + 0.6 * _bps(f2, x)) * env * amp

	## A hinge or a floorboard: uneven little slips, each ringing a resonance.
	func creak(b: PackedFloat32Array, t0: float, dur: float, rate0: float, rate1: float, ring: float, amp: float) -> void:
		var size := b.size()
		var s0 := int(t0 * RATE)
		var n := int(dur * RATE)
		var f1 := _bp(ring, 18.0)
		var f2 := _bp(ring * 2.4, 12.0)
		var next := 0.0
		for i in n:
			var j := (s0 + i) % size
			var t := float(i) / RATE
			var x := 0.0
			if t >= next:
				x = 1.0
				next = t + 1.0 / (lerpf(rate0, rate1, t / dur) * rng.randf_range(0.6, 1.4))
			var env := minf(1.0, t / 0.08) * minf(1.0, (dur - t) / 0.15)
			b[j] += (_bps(f1, x) + 0.5 * _bps(f2, x)) * env * amp

	static func _bp(freq: float, qf: float) -> PackedFloat32Array:
		var w := TAU * freq / RATE
		var alpha := sin(w) / (2.0 * qf)
		var a0 := 1.0 + alpha
		return PackedFloat32Array([alpha / a0, -alpha / a0, -2.0 * cos(w) / a0, (1.0 - alpha) / a0, 0.0, 0.0, 0.0, 0.0])

	static func _bps(f: PackedFloat32Array, x: float) -> float:
		var y := f[0] * x + f[1] * f[5] - f[2] * f[6] - f[3] * f[7]
		f[5] = f[4]
		f[4] = x
		f[7] = f[6]
		f[6] = y
		return y

	# ---------------------------------------------------------------- the layers (D minor, 60 bpm)

	func title() -> PackedFloat32Array:
		var b := buf()
		drone(b, table("sine"), m(26), 0.45, 1, 0.3)
		drone(b, table("organ"), m(38), 0.16, 1, 0.6, 1.0)
		drone(b, table("soft"), m(45), 0.07, 2, 0.8, 2.0)
		noise_bed(b, 70.0, 500.0, 0.25, 2, 0.7)
		# A music box far away, slowing down
		var tune := [[0.0, 74], [2.0, 69], [4.0, 70], [6.0, 69], [8.0, 67], [10.0, 65], [12.0, 64], [14.0, 61]]
		for n in tune:
			bell(b, n[0], 3.5, m(n[1]), 3.0, 1.6, 0.14, 1.5)
			bell(b, n[0] + 0.75, 3.0, m(n[1]), 3.0, 1.2, 0.04, 1.8)   # its echo
		return b

	func refuge() -> PackedFloat32Array:
		var b := buf()
		var pad := table("soft")
		var chords := [[38, 50, 53, 57], [34, 50, 53, 57], [31, 50, 55, 58], [33, 49, 52, 57]]   # Dm, Bb, Gm, A
		for c in 4:
			for k in chords[c].size():
				note(b, pad, c * 4.0, 5.2, m(chords[c][k]), 0.12 if k > 0 else 0.18, 1.0, 1.4)
		var tune := [[0.0, 69, 1.6], [2.0, 65, 0.9], [3.0, 64, 0.9], [4.0, 62, 2.5], [6.5, 60, 0.5],
			[7.0, 62, 0.9], [8.0, 65, 1.6], [10.0, 67, 0.9], [11.0, 65, 0.9], [12.0, 64, 1.8],
			[14.0, 61, 0.9], [15.0, 64, 0.9]]
		for n in tune:
			bell(b, n[0], n[2] + 1.6, m(n[1]), 1.0, 1.3, 0.2, 2.2)   # an old electric piano
		return b

	func bed_house() -> PackedFloat32Array:
		var b := buf()
		drone(b, table("sine"), m(26), 0.5, 1, 0.25)
		drone(b, table("organ"), m(38), 0.22, 1, 0.45, 0.5)
		drone(b, table("organ"), m(45), 0.07, 3, 0.7, 1.3)
		drone(b, table("sine"), m(50), 0.05, 2, 0.6)
		drone(b, table("sine"), m(51), 0.035, 2, 0.9, PI)   # a semitone above, rubbing against it
		noise_bed(b, 60.0, 400.0, 0.3, 2, 0.6)
		return b

	func bed_lab() -> PackedFloat32Array:
		var b := buf()
		drone(b, table("hum"), m(33), 0.3)                       # the building's hum
		drone(b, table("sine"), m(38), 0.22, 1, 0.4)
		drone(b, table("glass"), m(81), 0.03, 4, 0.9)          # high, cold
		drone(b, table("glass"), m(82), 0.022, 4, 0.9, PI)
		noise_bed(b, 900.0, 2500.0, 0.06, 0, 0.0, 110.0)      # fluorescent tubes
		noise_bed(b, 40.0, 200.0, 0.15, 1, 0.5)
		return b

	func bed_crypt() -> PackedFloat32Array:
		var b := buf()
		drone(b, table("sine"), m(26), 0.55, 1, 0.3)
		drone(b, table("sine"), m(32), 0.3, 2, 0.7, 1.0)      # the tritone
		drone(b, table("organ"), m(38), 0.12, 1, 0.8, 2.0)
		drone(b, table("soft"), m(44), 0.06, 3, 0.9, 0.3)
		noise_bed(b, 25.0, 160.0, 0.5, 2, 0.6)                 # the earth moving
		return b

	func tex_house() -> PackedFloat32Array:
		var b := buf()
		for t in [1.3, 5.7, 9.2, 13.6]:
			creak(b, t, rng.randf_range(0.6, 1.1), rng.randf_range(15.0, 25.0), rng.randf_range(40.0, 70.0), rng.randf_range(700.0, 1300.0), 0.6)
		drum(b, 6.0, 0.4, 70.0, 45.0, 0.35, 0.25, 80.0, 900.0)   # a knock, two rooms away
		drum(b, 6.32, 0.4, 70.0, 45.0, 0.3, 0.22, 80.0, 900.0)
		drum(b, 14.1, 0.5, 60.0, 40.0, 0.3, 0.2, 80.0, 700.0)
		noise_bed(b, 300.0, 1400.0, 0.12, 3, 0.95)              # wind in the eaves
		note(b, table("bass"), 10.0, 2.4, m(44), 0.06, 0.6, 1.2, true, 0.0, 0.0, m(41))   # the house settling
		return b

	func tex_lab() -> PackedFloat32Array:
		var b := buf()
		for k in 11:   # the coolant pipes ticking, never in time: the clocks in here are stopped
			drum(b, rng.randf_range(0.0, LOOP), 0.05, 2400.0 if k % 2 == 0 else 1900.0, 1800.0, 0.05, 0.25, 2500.0, 7000.0)
		for k in 9:   # drips
			var t := rng.randf_range(0.0, LOOP)
			var f := rng.randf_range(1300.0, 2100.0)
			note(b, table("sine"), t, 0.18, f, 0.12, 0.002, 0.15, true, 0.0, 0.0, f * 0.7)
		for t in [4.5, 11.2]:   # a fault in the wiring
			for k in 14:
				drum(b, t + rng.randf_range(0.0, 0.35), 0.02, 3000.0, 2500.0, 0.0, 0.5, 2000.0, 7000.0)
		drone(b, table("sine"), 3200.0, 0.012, 3, 1.0)
		return b

	func tex_crypt() -> PackedFloat32Array:
		var b := buf()
		for k in 7:   # whispers
			var t := rng.randf_range(0.0, LOOP)
			breath(b, t, rng.randf_range(0.5, 1.2), rng.randf_range(1800.0, 3200.0), 6.0, 0.5, rng.randf_range(600.0, 1100.0))
		for k in 4:   # water a long way down
			bell(b, rng.randf_range(0.0, LOOP), 2.0, rng.randf_range(700.0, 1000.0), 2.0, 0.3, 0.08, 2.5)
		breath(b, 7.0, 3.5, 220.0, 2.0, 0.5, 90.0)                # stone dragged on stone
		return b

	func unease() -> PackedFloat32Array:
		var b := buf()
		var s := table("string")
		var voices := [[62, 0.0], [63, 1.6], [68, 3.1], [69, 4.4], [56, 2.2]]   # D, Eb, Ab, A over Ab
		for v in voices:
			drone(b, s, m(v[0]), 0.07, 1, 0.95, v[1], 3, 0.003)
			drone(b, s, m(v[0]) * 1.004, 0.05, 1, 0.95, v[1] + 0.5, 5, 0.002)
		noise_bed(b, 3000.0, 6000.0, 0.03, 2, 0.8)
		return b

	func pulse() -> PackedFloat32Array:
		var b := buf()
		for k in 16:
			var down := k % 4 == 0
			drum(b, k * 1.0, 0.7, 90.0 if down else 75.0, 42.0, 0.7 if down else 0.45, 0.15, 60.0, 600.0)
			drum(b, k * 1.0 + 0.5, 0.06, 3000.0, 2500.0, 0.0, 0.12, 3000.0, 7000.0)   # a tick between
		drone(b, table("sine"), m(26), 0.15, 4, 0.9)
		return b

	func drive() -> PackedFloat32Array:
		var b := buf()
		# Sixteen steps a bar, four bars. x: low tom, o: high tom, -: rest
		var bar := "x--ox-o-x--oxoo-"
		for k in 64:
			var c: String = bar[k % 16]
			var t := k * 0.25
			if c == "x":
				drum(b, t, 0.5, 120.0, 50.0, 0.8, 0.4, 100.0, 1500.0)
			elif c == "o":
				drum(b, t, 0.35, 190.0, 95.0, 0.45, 0.35, 200.0, 2500.0)
			drum(b, t, 0.03, 2800.0, 2200.0, 0.0, 0.1, 2000.0, 6000.0)    # strings struck with the wood
		# The bass: D, D, Eb, D, low and close
		var line := [38, 38, 39, 38, 38, 41, 39, 37]
		var ba := table("bass")
		for k in 32:
			note(b, ba, k * 0.5, 0.45, m(line[k % 8]), 0.22, 0.01, 0.12)
		return b

	func shriek() -> PackedFloat32Array:
		var b := buf()
		var s := table("string")
		for k in 4:
			var t := k * 4.0
			note(b, s, t, 4.6, m(86), 0.08, 0.3, 0.8, true, 7.0, 0.006, m(87))
			note(b, s, t, 4.6, m(80), 0.06, 0.3, 0.8, true, 7.5, 0.006, m(81))
			note(b, s, t + 0.1, 4.5, m(87) * 1.006, 0.05, 0.3, 0.8, true, 8.0, 0.008, m(88))
		noise_bed(b, 2500.0, 6000.0, 0.05, 32, 1.0)   # a bowed scrape that comes in eighths
		return b

	func sick() -> PackedFloat32Array:
		var b := buf()
		var g := table("glass")
		drone(b, g, m(50), 0.14, 1, 0.3, 0.0, 4, 0.025)
		drone(b, g, m(57), 0.1, 1, 0.4, 1.0, 3, 0.03)
		drone(b, g, m(51), 0.06, 2, 0.8, 2.0, 5, 0.02)
		drone(b, table("sine"), m(26), 0.2, 4, 0.8)
		return b

	func choir() -> PackedFloat32Array:
		var b := buf()
		var chords := [[50, 53, 57, 62], [50, 53, 58, 62], [50, 55, 58, 62], [49, 52, 55, 58]]   # Dm, Bb/D, Gm/D, a diminished chord
		for c in 4:
			for k in 4:
				var f := m(chords[c][k])
				var v := vowel(f)
				note(b, v, c * 4.0, 5.4, f, 0.09, 1.3, 1.6, true, 5.0, 0.004)
				note(b, v, c * 4.0 + 0.05, 5.3, f * 1.0035, 0.07, 1.4, 1.6, true, 5.6, 0.005)
		drone(b, table("sine"), m(26), 0.12, 1, 0.5)
		return b

	# ---------------------------------------------------------------- stingers

	## The compound wakes: a swell, then a great bell.
	func toll() -> PackedFloat32Array:
		var b := buf(9.0)
		var s := table("string")
		for v in [50, 51, 56]:
			note(b, s, 0.0, 1.6, m(v), 0.06, 1.4, 0.05, false)
		for p in [[1.0, 0.5], [2.0, 0.3], [2.4, 0.22], [3.0, 0.2], [4.2, 0.12], [5.4, 0.08]]:
			bell(b, 1.6, 7.3, m(38) * p[0], 1.41, 0.3, p[1], 0.45 + p[0] * 0.08, false)
		drum(b, 1.6, 1.5, 70.0, 30.0, 0.6, 0.3, 40.0, 500.0, false)
		return b

	## Further down: the floor drops away.
	func descent() -> PackedFloat32Array:
		var b := buf(7.0)
		note(b, table("sine"), 0.0, 4.0, 90.0, 0.5, 0.3, 2.0, false, 0.0, 0.0, 28.0)
		var s := table("string")
		for v in [50, 51, 56, 57]:
			note(b, s, 0.6, 6.0, m(v), 0.05, 2.0, 3.0, false)
		return b

	## Caught: everything at once, then nothing.
	func taken() -> PackedFloat32Array:
		var b := buf(7.0)
		var s := table("string")
		for v in [38, 39, 44, 45, 50, 51, 56, 63]:
			note(b, s, 0.0, 6.5, m(v), 0.06, 0.01, 6.0, false)
		drum(b, 0.0, 2.5, 60.0, 25.0, 1.0, 0.5, 40.0, 900.0, false)
		return b

	## The story runs: the minor key gives way, for once.
	func requiem() -> PackedFloat32Array:
		var b := buf(9.0)
		for f in [m(50), m(54), m(57), m(62)]:   # D major
			var v := vowel(f)
			note(b, v, 0.0, 8.5, f, 0.1, 2.5, 4.0, false, 5.0, 0.004)
			note(b, v, 0.1, 8.4, f * 1.003, 0.08, 2.6, 4.0, false, 5.5, 0.004)
		note(b, table("sine"), 0.0, 8.5, m(26), 0.25, 2.0, 4.0, false)
		return b

	## His story runs: a hymn that's a little out of tune.
	func hymn() -> PackedFloat32Array:
		var b := buf(8.0)
		var o := table("organ")
		for f in [m(38), m(50), m(54), m(57)]:
			note(b, o, 0.0, 7.5, f, 0.12, 0.8, 3.0, false, 0.4, 0.008)
			note(b, o, 0.0, 7.5, f * 1.012, 0.06, 0.8, 3.0, false, 0.3, 0.01)
		return b


func _safe(room: String) -> bool:
	if main != null and is_instance_valid(main) and main.has_method("is_safe_room"):
		return main.is_safe_room(room)
	return room in SAFE

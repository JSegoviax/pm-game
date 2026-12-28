extends SceneTree
## Clips nobody has recorded for us, posed by hand and written into data/anim/clips.bin beside the
## baked ones: people at a desk, and the reporter taking notes.
##   godot --headless --path . -s tools/anim/hand_clips.gd
## Run it again after tools/anim/bake_clips.gd, which writes the file from scratch.
##
## Each clip is a function of time that says where the hips are, how the trunk and the head are
## turned, and where each hand goes; the arms are bent to get there (character_model.gd
## _reach_for), as an animator would with a hand pinned to a key. They are made on a body of
## height 1, like the rest. Clips with sounds of their own keep the moments of them ("taps").
##
##   desk_type    typing at the desk in front of them, a line at a time, with the carriage thrown back
##   desk_phone   the receiver at the right ear, the left hand making notes
##   desk_lean    standing, both hands flat on the desk in front, the weight going from one to the other
##   desk_tap     one hand on the desk, the other driving a point home on it, then thrown open
##   offer        the right hand held out, palm up: there, if you would (once, not a loop)
##   crouch_over  down on one knee over a man on the floor, both hands busy in his coat
##   crouch_still still down there, the hands stopped where they were
##   crouch_rise  up off that knee, and the hands wiped down the front (once, not a loop)
##   book_hold    a ledger open on the left forearm, a pen in the right hand (arms)
##   book_write   a line written in it (once, arms);  page_turn  the right hand turns a leaf (once, arms;
##                mirrored, the left hand does something small to what the right one holds)
##   point_up     the right hand points at the ceiling, thinks again, and points at the floor (once)
##   pin_touch    the right hand to the lapel, a thumb over the pin (once)
##   pole_hold    a rake stood upright in the right hand (arms);  pole_work  raking with it, both hands
##   haul_lift    down with both hands to someone on the floor, a grip on him, and up with the weight (once)
##   haul_hold    his weight held low in front (arms)
##   tall_*       the Stringer's own (stringer_boss.gd): tall_rise, up out of the bath and on up; tall_idle;
##                tall_look, his head up and his arms back, the flash coming; tall_sweep, the long right arm
##                from behind him all the way across; tall_club, the left one overhead and down; tall_short,
##                the current through him (a loop); tall_sink, onto his knees and over (once)
##   note_take    the left arm writing in a notebook the right one holds up

const FPS := 24.0
const PATH := "res://data/anim/clips.bin"
const TRACKS := 15
const SEAT := -0.335     # how far the hips come down onto a chair (seat 0.475 m up)

var m: Node3D
var q: Array[Quaternion] = []
var gq: Array[Quaternion] = []
var gp: Array[Vector3] = []


func _initialize() -> void:
	await process_frame
	m = load("res://scripts/character_model.gd").new()
	root.add_child(m)
	m.build_kind("observer")     # the one kind who is exactly 1 high
	m._ready_poses()
	var bytes := FileAccess.get_file_as_bytes(PATH)
	var head_len := bytes.decode_u32(4)
	var head: Dictionary = JSON.parse_string(bytes.slice(8, 8 + head_len).get_string_from_utf8())
	var old := bytes.slice(8 + head_len).to_float32_array()
	var data := PackedFloat32Array()
	var index := {}
	var per := TRACKS * 4 + 3
	for name_: String in head.clips:
		if name_ in ["desk_type", "desk_phone", "desk_lean", "desk_tap", "offer", "note_take", "crouch_over", "crouch_still", "crouch_rise",
				"book_hold", "book_write", "page_turn", "point_up", "pin_touch", "pole_hold", "pole_work", "haul_lift", "haul_hold"] or name_.begins_with("tall_"):
			continue
		var c: Dictionary = head.clips[name_]
		var at := int(c.at)
		c.at = data.size()
		c.frames = int(c.frames)
		data.append_array(old.slice(at, at + int(c.frames) * per))
		index[name_] = c
	_keys()
	for spec: Array in [["desk_type", 9.0, _type], ["desk_phone", 8.0, _phone], ["desk_lean", 8.0, _lean], ["desk_tap", 6.0, _tap], ["offer", 3.4, _offer], ["note_take", 4.0, _note],
			["crouch_over", 7.0, _crouch], ["crouch_still", 4.0, _still], ["crouch_rise", 3.8, _rise],
			["book_hold", 5.0, _book_hold], ["book_write", 3.2, _book_write], ["page_turn", 1.7, _page], ["point_up", 3.4, _point],
			["pin_touch", 2.2, _pin], ["pole_hold", 5.0, _pole_hold], ["pole_work", 2.6, _pole_work],
			["haul_lift", 3.0, _haul_lift], ["haul_hold", 4.0, _haul_hold],
			["tall_rise", 3.6, _tall_rise], ["tall_idle", 4.0, _tall_idle], ["tall_look", 2.2, _tall_look], ["tall_sweep", 2.3, _tall_sweep],
			["tall_club", 2.9, _tall_club], ["tall_short", 1.0, _tall_short], ["tall_sink", 4.0, _tall_sink]]:
		var frames := int(round(float(spec[1]) * FPS))
		var entry := {"at": data.size(), "frames": frames, "fps": FPS, "loop": not spec[0] in ["offer", "crouch_rise", "book_write", "page_turn", "point_up", "pin_touch", "haul_lift",
			"tall_rise", "tall_look", "tall_sweep", "tall_club", "tall_sink"], "stride": 0.0, "hit": 0.0}
		if spec[0] == "desk_type":
			entry["taps"] = taps.map(func(t: Array) -> float: return snappedf(t[0], 0.001))
			entry["bell"] = BELL
		for f in frames:
			var hip: Vector3 = (spec[2] as Callable).call(f / FPS)
			for i in TRACKS:
				var a := q[i].normalized()
				data.append_array(PackedFloat32Array([a.x, a.y, a.z, a.w]))
			data.append_array(PackedFloat32Array([hip.x, hip.y, hip.z]))
		index[spec[0]] = entry
		print("%-12s %3d frames" % [spec[0], frames])
	var out := JSON.stringify({"tracks": TRACKS, "clips": index}).to_utf8_buffer()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_buffer("PMA1".to_ascii_buffer())
	f.store_32(out.size())
	f.store_buffer(out)
	f.store_buffer(data.to_byte_array())
	f.close()
	print("wrote %s: %d clips, %d KB" % [PATH, index.size(), (data.size() * 4 + out.size()) / 1024])
	quit()


# ---------------------------------------------------------------- posing

func _start(hip: Vector3, hips: Vector3, chest: Vector3, head: Vector3) -> void:
	q.resize(TRACKS)
	for i in TRACKS:
		q[i] = Quaternion.IDENTITY
	q[m.B_HIPS] = Quaternion.from_euler(hips)
	q[m.B_CHEST] = Quaternion.from_euler(chest)
	q[m.B_HEAD] = Quaternion.from_euler(head)
	for left in [true, false]:
		# Arms start out bent in front, elbows down and a little out: _hand takes them from there
		var s := -1.0 if left else 1.0
		q[m.B_ARM_L if left else m.B_ARM_R] = Quaternion.from_euler(Vector3(0.35, 0.0, s * 0.16))
		q[m.B_FORE_L if left else m.B_FORE_R] = Quaternion.from_euler(Vector3(1.2, 0.0, 0.0))
	_places(hip)


func _places(hip: Vector3) -> void:
	for i in TRACKS:
		m._pose[i] = q[i]
	m._pose_places(hip)


## Sitting: the thighs out along the seat, the shins down, the feet flat, one a little ahead.
func _sit(spread := 0.10) -> void:
	for left in [true, false]:
		var s := -1.0 if left else 1.0
		var leg: int = m.B_LEG_L if left else m.B_LEG_R
		var hips_inv := q[m.B_HIPS].inverse()
		var ahead := 0.10 if left else -0.04
		var thigh := Quaternion.from_euler(Vector3(1.46, -s * spread, 0.0))
		q[leg] = hips_inv * thigh
		var shin := Quaternion.from_euler(Vector3(ahead, -s * spread, 0.0))
		q[leg + 1] = thigh.inverse() * shin
		q[leg + 2] = shin.inverse() * Quaternion.from_euler(Vector3(0.0, -s * spread, 0.0))


## A wrist to `at` (in the model's own space), the fingers along `fingers` and the back of the
## hand toward `back`.
func _hand(left: bool, at: Vector3, fingers: Vector3, back: Vector3, hip: Vector3) -> void:
	_places(hip)
	var arm: int = m.B_ARM_L if left else m.B_ARM_R
	var fore: int = m.B_FORE_L if left else m.B_FORE_R
	var hand: int = m.B_HAND_L if left else m.B_HAND_R
	m._reach_for(m._gp[arm], m._gq[arm], m._gq[fore], m._rest[fore] - m._rest[arm], m._rest[hand] - m._rest[fore], at, 1.0)
	var chest: Quaternion = m._gq[m.B_CHEST]
	q[arm] = chest.inverse() * m._solved[0]
	q[fore] = (m._solved[0] as Quaternion).inverse() * m._solved[1]
	# The hand's own space: fingers down (-y), the back of it outward (-x on the left, +x on the right)
	var y := -fingers.normalized()
	var x := back * (-1.0 if left else 1.0)
	x = (x - y * x.dot(y)).normalized()
	var turned := Basis(x, y, x.cross(y)).get_rotation_quaternion()
	q[hand] = (m._solved[1] as Quaternion).inverse() * turned


static func _bump(t: float, at: float, up: float, down: float) -> float:
	if t < at - up or t > at + down:
		return 0.0
	return smoothstep(at - up, at, t) if t < at else 1.0 - smoothstep(at, at + down, t)


# ---------------------------------------------------------------- typing

const BELL := 7.05        # the end of the line: the bell, and the hand goes up to the carriage
var taps: Array = []      # [when, left hand?, how far along the keys]


func _keys() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1964
	var t := 0.25
	var left := false
	while t < BELL - 0.1:
		taps.append([t, left, r.randf_range(-0.04, 0.04)])
		left = not left if r.randf() < 0.78 else left
		t += r.randf_range(0.10, 0.19)
		if r.randf() < 0.14:
			t += r.randf_range(0.18, 0.42)    # the end of a word, or a thought
	t = 8.35
	while t < 8.9:
		taps.append([t, left, r.randf_range(-0.04, 0.04)])
		left = not left
		t += r.randf_range(0.12, 0.18)


func _type(t: float) -> Vector3:
	var over := smoothstep(BELL + 0.05, BELL + 0.35, t) * (1.0 - smoothstep(BELL + 0.75, BELL + 1.15, t))   # the left hand off the keys
	var push := smoothstep(BELL + 0.38, BELL + 0.70, t)
	var notes := smoothstep(2.6, 2.9, t) * (1.0 - smoothstep(3.7, 4.0, t)) + smoothstep(5.2, 5.5, t) * (1.0 - smoothstep(6.0, 6.3, t))
	var breath := 0.008 * sin(TAU * t / 3.0)
	var hip := Vector3(0, SEAT, 0)
	var nod := 0.0
	var drop := [0.0, 0.0]
	var along := [0.0, 0.0]
	for k: Array in taps:
		var i := 0 if k[1] else 1
		var b := _bump(t, k[0], 0.075, 0.07)
		drop[i] = maxf(drop[i], b)
		nod = maxf(nod, b)
		var near := _bump(t, k[0], 0.16, 0.16)
		along[i] = lerpf(along[i], k[2], near)
	_start(hip, Vector3(-0.10, 0, 0), Vector3(-0.17 + breath, 0.05 * over - 0.05 * notes, 0.03 * over),
		Vector3(-0.20 - 0.10 * notes - 0.012 * nod, -0.42 * notes + 0.16 * over + 0.05 * sin(TAU * t / 9.0), 0.0))
	_sit()
	var keys_l := Vector3(-0.085 + along[0], 0.945 - 0.022 * drop[0], -0.335)
	var lever := Vector3(-0.27 + 0.20 * push, 1.03, -0.42)
	var at_l := keys_l.lerp(lever, over) + Vector3(0, 0.05 * sin(PI * over), 0)
	_hand(true, at_l, Vector3(0.18, -0.42, -1.0).lerp(Vector3(0.9, -0.05, -0.7), over), Vector3(-0.1, 1, 0).lerp(Vector3(-0.8, 0.5, -0.3), over), hip)
	_hand(false, Vector3(0.085 + along[1], 0.945 - 0.022 * drop[1], -0.335), Vector3(-0.18, -0.42, -1.0), Vector3(0.1, 1, 0), hip)
	return hip


# ---------------------------------------------------------------- on the telephone

func _phone(t: float) -> Vector3:
	var hip := Vector3(0, SEAT, 0)
	var w := TAU * t / 8.0
	var write := smoothstep(1.2, 1.6, t) * (1.0 - smoothstep(4.4, 4.9, t))
	var nod := _bump(t, 5.4, 0.18, 0.25) + _bump(t, 6.1, 0.18, 0.28) * 0.7
	_start(hip, Vector3(-0.04, 0, 0), Vector3(-0.10 - 0.06 * write + 0.01 * sin(w * 2.0), 0.10 * sin(w), -0.03),
		Vector3(-0.05 - 0.26 * write - 0.12 * nod, 0.16 * sin(w + 0.8) * (1.0 - write), -0.14))
	_sit(0.16)
	# The receiver: the hand by the ear, going wherever the head goes
	var head: Transform3D = Transform3D(Basis(m._gq[m.B_HEAD]), m._gp[m.B_HEAD])
	_places(hip)
	head = Transform3D(Basis(m._gq[m.B_HEAD]), m._gp[m.B_HEAD])
	_hand(false, head * Vector3(0.150, 0.045, -0.035), Vector3(-0.16, 1.0, 0.10), Vector3(1, 0.1, 0.0), hip)
	var scribble := Vector3(0.012 * sin(t * 21.0) + 0.05 * fposmod(t, 1.6) / 1.6, 0.006 * absf(sin(t * 16.0)), 0.008 * sin(t * 13.0))
	var rest := Vector3(-0.24, 0.86, -0.33) + Vector3(0.015 * sin(w), 0.0, 0.0)
	_hand(true, rest.lerp(Vector3(-0.13, 0.865, -0.36) + scribble, write), Vector3(0.45, -0.25, -1.0), Vector3(-0.3, 1, 0), hip)
	return hip


# ---------------------------------------------------------------- on their feet, at a desk

const TOP := 0.775       # a desk's top, and how far in front its edge is
const EDGE := -0.27

## Standing with the feet apart and the knees a little soft.
func _stand(sway := 0.0) -> void:
	for left in [true, false]:
		var s := -1.0 if left else 1.0
		var leg: int = m.B_LEG_L if left else m.B_LEG_R
		var hips_inv := q[m.B_HIPS].inverse()
		var soft := 0.05 + maxf(0.0, s * sway) * 1.6
		var thigh := Quaternion.from_euler(Vector3(soft + 0.02, -s * 0.10, s * 0.055 - sway))
		q[leg] = hips_inv * thigh
		var shin := Quaternion.from_euler(Vector3(-soft, -s * 0.10, s * 0.055 - sway))
		q[leg + 1] = thigh.inverse() * shin
		q[leg + 2] = shin.inverse() * Quaternion.from_euler(Vector3(0.0, -s * 0.16, 0.0))


func _lean(t: float) -> Vector3:
	var w := TAU * t / 8.0
	var hip := Vector3(0.022 * sin(w), -0.020 - 0.004 * cos(w * 2.0), 0.055)
	_start(hip, Vector3(-0.20, 0.03 * sin(w), 0.0), Vector3(-0.26 + 0.012 * sin(w * 3.0), 0.05 * sin(w), -0.035 * sin(w)),
		Vector3(0.40 + 0.02 * sin(w * 2.0 + 1.0), -0.04 * sin(w), 0.03 * sin(w)))
	_stand(0.022 * sin(w))
	for left in [true, false]:
		var s := -1.0 if left else 1.0
		_hand(left, Vector3(s * 0.31, TOP + 0.045, EDGE - 0.10), Vector3(s * 0.25, -0.25, -1.0), Vector3(0, 1, 0), hip)
	return hip


func _tap(t: float) -> Vector3:
	var w := TAU * t / 6.0
	var down := 0.0
	for at: float in [0.55, 0.95, 1.40, 3.35, 3.75]:
		down = maxf(down, _bump(t, at, 0.16, 0.13))
	var open := smoothstep(1.75, 2.10, t) * (1.0 - smoothstep(2.65, 3.05, t)) + smoothstep(4.10, 4.45, t) * (1.0 - smoothstep(5.2, 5.75, t))
	var hip := Vector3(-0.030, -0.014, 0.035)
	_start(hip, Vector3(-0.13, -0.04, 0.0), Vector3(-0.20 - 0.03 * down + 0.05 * open, 0.10 - 0.16 * open, 0.05),
		Vector3(0.24 - 0.05 * down, -0.06 + 0.12 * open, -0.03 + 0.02 * sin(w)))
	_stand(-0.03)
	_hand(true, Vector3(-0.30, TOP + 0.045, EDGE - 0.10), Vector3(-0.25, -0.25, -1.0), Vector3(0, 1, 0), hip)
	var over := Vector3(0.12, TOP + 0.17 - 0.095 * down, EDGE - 0.14)
	var wide := Vector3(0.36, 1.05 + 0.02 * sin(w * 3.0), -0.30)
	_hand(false, over.lerp(wide, open), Vector3(-0.15, -0.75, -1.0).lerp(Vector3(0.45, 0.15, -1.0), open), Vector3(0.3, 1, -0.4).lerp(Vector3(0.2, -1.0, 0.1), open), hip)
	return hip


func _offer(t: float) -> Vector3:
	var out := smoothstep(0.0, 0.75, t) * (1.0 - smoothstep(2.4, 3.3, t))
	var hip := Vector3(0.012 * out, -0.004 * out, 0)
	_start(hip, Vector3(-0.03 * out, 0, 0), Vector3(-0.08 * out, -0.10 * out, 0.0), Vector3(-0.20 * out, -0.10 * out, 0.0))
	_stand(0.012 * out)
	_hand(true, Vector3(-0.25, 0.79, -0.04), Vector3(0.0, -1.0, -0.06), Vector3(-1, 0, 0), hip)
	_hand(false, Vector3(0.25, 0.79, -0.04).lerp(Vector3(0.21, 1.04, -0.40), out), Vector3(0.0, -1.0, -0.06).lerp(Vector3(-0.05, -0.10, -1.0), out),
		Vector3(1, 0, 0).lerp(Vector3(0.35, -1.0, 0.0), out), hip)
	return hip


# ---------------------------------------------------------------- making a note (the left arm only)

func _note(t: float) -> Vector3:
	var hip := Vector3.ZERO
	_start(hip, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	# The notebook stands where the bent right arm holds it (character_model.gd _bend_arm)
	var line := fposmod(t, 2.0)
	var writing := 1.0 - smoothstep(1.45, 1.6, line)
	var at := Vector3(0.050 + 0.050 * minf(line / 1.45, 1.0) * writing + 0.05 * smoothstep(1.6, 1.95, line) * 0.0, 1.075, -0.355)
	at += Vector3(0.006 * sin(t * 23.0), 0.008 * sin(t * 17.0), 0.004 * sin(t * 29.0)) * writing
	at += Vector3(-0.02, 0.0, 0.02) * (1.0 - writing)
	_hand(true, at, Vector3(0.75, 0.15, -0.55), Vector3(-0.4, 0.2, -1.0), hip)
	return hip


# ---------------------------------------------------------------- over the man in the East Hallway

## A leg to an ankle in the model's space, the knee forward. `foot` is how the foot is turned.
func _foot(left: bool, ankle: Vector3, foot: Vector3, hip: Vector3) -> void:
	_places(hip)
	var leg: int = m.B_LEG_L if left else m.B_LEG_R
	var s := -1.0 if left else 1.0
	var thigh := Quaternion.from_euler(Vector3(1.0, -s * 0.12, 0.0))
	var shin := Quaternion.from_euler(Vector3(-0.6, -s * 0.12, 0.0))
	m._reach_for(m._gp[leg], thigh, shin, m._rest[leg + 1] - m._rest[leg], m._rest[leg + 2] - m._rest[leg + 1], ankle, -1.0)
	q[leg] = q[m.B_HIPS].inverse() * m._solved[0]
	q[leg + 1] = (m._solved[0] as Quaternion).inverse() * m._solved[1]
	q[leg + 2] = (m._solved[1] as Quaternion).inverse() * Quaternion.from_euler(foot)


## `up` from 0, down on the right knee and bent over him, to 1, standing.
func _over(up: float, t: float, work: float) -> Vector3:
	var w := TAU * t / 7.0
	var ankle: float = m._rest[m.B_LEG_L + 2].y
	var bow := sin(PI * up)
	var hip := Vector3(0.0, -0.44, 0.02).lerp(Vector3.ZERO, up) + Vector3(0, 0, -0.10 * bow)
	hip += Vector3(0.012 * sin(w * 2.0), 0.006 * sin(w * 3.0), -0.012 * sin(w * 2.0)) * work
	var bent := 1.0 - up
	_start(hip, Vector3(-0.42 * bent - 0.22 * bow, 0.05 * sin(w * 2.0) * work, 0.0),
		Vector3(-0.58 * bent - 0.16 * bow, 0.07 * sin(w * 2.0 + 0.6) * work, 0.04 * sin(w * 3.0) * work),
		Vector3(0.16 * bent + 0.10 * bow + 0.05 * sin(w * 2.0) * work, 0.08 * sin(w) * work, 0.0))
	# The left foot flat in front; the right knee on the floor, its foot back on the toes
	var x: float = absf(m._rest[m.B_LEG_L].x)
	_foot(true, Vector3(-x - 0.05 * bent, ankle, -0.27 * bent), Vector3(0, 0.10, 0), hip)
	var back := smoothstep(0.35, 0.95, up)
	_foot(false, Vector3(x + 0.02, ankle + 0.05 * bent + 0.07 * sin(PI * back), 0.40 * (1.0 - back)), Vector3(-0.85 * (1.0 - back), -0.10, 0), hip)
	return hip


func _crouch(t: float) -> Vector3:
	var hip := _over(0.0, t, 1.0)
	# One hand holds the coat open; the other goes in, feels about, and comes out with something
	var dig := smoothstep(0.6, 1.1, t) * (1.0 - smoothstep(3.0, 3.5, t)) + smoothstep(4.3, 4.8, t) * (1.0 - smoothstep(6.0, 6.5, t))
	var feel := Vector3(0.035 * sin(t * 7.3), 0.012 * sin(t * 9.1), 0.03 * sin(t * 5.7)) * dig
	_hand(false, Vector3(0.13, 0.42, -0.46).lerp(Vector3(0.03, 0.27, -0.60), dig) + feel, Vector3(-0.15, -0.75, -0.8), Vector3(0.5, 0.6, -0.4), hip)
	_hand(true, Vector3(-0.16, 0.33, -0.52) + Vector3(0.012 * sin(TAU * t / 3.5), 0.010 * sin(TAU * t / 3.5 + 1.0), 0.0), Vector3(0.25, -0.75, -0.8), Vector3(-0.4, 0.7, -0.3), hip)
	return hip


## Not a finger moves; only the breath.
func _still(t: float) -> Vector3:
	var hip := _over(0.0, 0.0, 0.0)
	var breath := 0.004 * sin(TAU * t / 4.0)
	_hand(false, Vector3(0.05, 0.29 + breath, -0.58), Vector3(-0.15, -0.75, -0.8), Vector3(0.5, 0.6, -0.4), hip)
	_hand(true, Vector3(-0.16, 0.33 + breath, -0.52), Vector3(0.25, -0.75, -0.8), Vector3(-0.4, 0.7, -0.3), hip)
	return hip


func _rise(t: float) -> Vector3:
	var up := smoothstep(0.15, 1.75, t)
	var hip := _over(up, 0.0, 0.0)
	# A hand on the raised knee to push up with, then both down the front of the robe
	var wipe := smoothstep(1.55, 1.95, t) * (1.0 - smoothstep(3.1, 3.75, t))
	var down := smoothstep(2.05, 2.75, t)
	for left in [true, false]:
		var s := -1.0 if left else 1.0
		var low := Vector3(-0.16, 0.33, -0.52) if left else Vector3(0.13, 0.42, -0.46)
		var side := Vector3(s * 0.25, 0.79, -0.04)
		var at := low.lerp(side, up) + Vector3(0, 0, -0.10 * sin(PI * up))
		var front := Vector3(s * 0.13, lerpf(1.10, 0.80, down), -0.185)
		at = at.lerp(front, wipe)
		_hand(left, at, Vector3(-s * 0.2, -0.75, -0.8).lerp(Vector3(0, -1.0, -0.06), up).lerp(Vector3(-s * 0.35, -1.0, -0.05), wipe),
			Vector3(s * 0.4, 0.7, -0.3).lerp(Vector3(s, 0, 0), up).lerp(Vector3(s * 0.3, 0.1, -1.0), wipe), hip)
	return hip


# ---------------------------------------------------------------- small things, for what the lines say they do

const REST_L := Vector3(-0.25, 0.79, -0.04)
const REST_R := Vector3(0.25, 0.79, -0.04)
const DOWN := Vector3(0.0, -1.0, -0.06)

func _plain(lean := 0.0) -> Vector3:
	var hip := Vector3.ZERO
	_start(hip, Vector3.ZERO, Vector3(-lean, 0, 0), Vector3.ZERO)
	_stand()
	return hip


## The left arm under the open ledger.
func _ledger(hip: Vector3, breath: float) -> void:
	_hand(true, Vector3(-0.07, 1.035 + breath, -0.33), Vector3(0.55, 0.05, -1.0), Vector3(-0.15, -1.0, -0.05), hip)


func _book_hold(t: float) -> Vector3:
	var hip := _plain()
	var b := 0.004 * sin(TAU * t / 5.0)
	_ledger(hip, b)
	_hand(false, Vector3(0.15, 1.10 + b, -0.30), Vector3(-0.60, -0.35, -0.7), Vector3(0.5, 0.8, -0.2), hip)
	return hip


func _book_write(t: float) -> Vector3:
	var hip := _plain()
	_ledger(hip, 0.0)
	var on := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(2.75, 3.15, t))
	var along := clampf((t - 0.35) / 2.3, 0.0, 1.0)
	var at := Vector3(-0.02 + 0.10 * along, 1.095, -0.36) + Vector3(0.005 * sin(t * 23.0), 0.004 * absf(sin(t * 17.0)), 0.007 * sin(t * 19.0))
	_hand(false, Vector3(0.15, 1.10, -0.30).lerp(at, on), Vector3(-0.60, -0.35, -0.7).lerp(Vector3(-0.55, -0.55, -0.7), on), Vector3(0.5, 0.8, -0.2), hip)
	return hip


func _page(t: float) -> Vector3:
	var hip := _plain()
	_ledger(hip, 0.0)
	var on := smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(1.25, 1.65, t))
	var over := smoothstep(0.45, 1.05, t)
	var at := Vector3(0.10 - 0.20 * over, 1.085 + 0.09 * sin(PI * over), -0.37)
	_hand(false, Vector3(0.15, 1.10, -0.30).lerp(at, on), Vector3(-0.60, -0.35, -0.7).lerp(Vector3(-0.75, -0.15, -0.7), on), Vector3(0.5, 0.8, -0.2), hip)
	return hip


func _point(t: float) -> Vector3:
	var hip := _plain()
	var up := smoothstep(0.0, 0.55, t) * (1.0 - smoothstep(1.45, 1.95, t))
	var low := smoothstep(1.45, 1.95, t) * (1.0 - smoothstep(2.75, 3.35, t))
	_hand(true, REST_L, DOWN, Vector3(-1, 0, 0), hip)
	var at := REST_R.lerp(Vector3(0.20, 1.46, -0.30), up).lerp(Vector3(0.20, 0.98, -0.40), low)
	var fingers := DOWN.lerp(Vector3(-0.05, 1.0, -0.30), up).lerp(Vector3(0.0, -1.0, -0.45), low)
	_hand(false, at, fingers, Vector3(1, 0, 0).lerp(Vector3(0.9, 0.0, -0.3), up), hip)
	return hip


func _pin(t: float) -> Vector3:
	var hip := _plain()
	_hand(true, REST_L, DOWN, Vector3(-1, 0, 0), hip)
	var on := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(1.6, 2.15, t))
	var rub := 0.012 * sin(t * 13.0) * on
	_hand(false, REST_R.lerp(Vector3(0.20, 1.27 + rub, -0.215), on), DOWN.lerp(Vector3(-0.75, 0.55, 0.05), on), Vector3(1, 0, 0).lerp(Vector3(0.15, 0.2, -1.0), on), hip)
	return hip


## A pole gripped upright runs along the hand's own z.
func _pole_hold(t: float) -> Vector3:
	var hip := _plain()
	var b := 0.004 * sin(TAU * t / 5.0)
	_hand(true, REST_L, DOWN, Vector3(-1, 0, 0), hip)
	_hand(false, Vector3(0.29, 1.07 + b, -0.25), Vector3(-0.25, 0.05, -1.0), Vector3(1, 0, -0.25), hip)
	return hip


func _pole_work(t: float) -> Vector3:
	var w := TAU * t / 2.6
	var pull := 0.5 - 0.5 * cos(w)          # 0 reached out, 1 drawn back
	var lift := maxf(0.0, -sin(w)) * 0.05   # off the ground on the way out
	var hip := Vector3(0, -0.035, 0.03 * pull)
	_start(hip, Vector3(-0.16 + 0.05 * pull, -0.10, 0), Vector3(-0.24 + 0.12 * pull, -0.10 + 0.08 * pull, 0), Vector3(-0.12, 0.10, 0))
	_stand(0.0)
	# The pole slopes down and away; the right hand has the top of it, the left is lower down
	var top := Vector3(0.13, 0.98 + lift, -0.16 + 0.10 * pull)
	var along := Vector3(-0.10, -0.86 - 0.05 * pull, -0.55 + 0.16 * pull).normalized()
	for left in [false, true]:
		# The pole is held to run along the hand's z, whatever way it slopes
		var f := Vector3(0.75 if left else -0.75, -0.2, -0.35)
		f = (f - along * f.dot(along)).normalized()
		var x := (-f).cross(along)
		_hand(left, top + along * (0.36 if left else 0.0) + Vector3(0.0, 0.0, 0.03), f, -x if left else x, hip)
	return hip


# ---------------------------------------------------------------- a man carried between two

## Both hands under him: the grip at the floor, and where the weight hangs once they're up.
const GRIP := Vector3(0.15, 0.17, -0.50)
const HANG := Vector3(0.15, 0.60, -0.42)

func _haul(down: float, held: float, t: float) -> Vector3:
	var ankle: float = m._rest[m.B_LEG_L + 2].y
	var x: float = absf(m._rest[m.B_LEG_L].x)
	var hip := Vector3(0.0, -0.33 * down, 0.13 * down + 0.03 * held)
	_start(hip, Vector3(-0.50 * down + 0.03 * held, 0, 0), Vector3(-0.62 * down + 0.08 * held, 0, 0), Vector3(0.45 * down - 0.16 * held, 0, 0))
	_foot(true, Vector3(-x - 0.05, ankle, -0.10 * down), Vector3(0, 0.12, 0), hip)
	_foot(false, Vector3(x + 0.05, ankle, 0.08 * down), Vector3(0, -0.12, 0), hip)
	var b := 0.005 * sin(TAU * t / 4.0) * held
	for left in [true, false]:
		var s := -1.0 if left else 1.0
		var side := REST_L if left else REST_R
		var up := Vector3(s * HANG.x, HANG.y + b, HANG.z)
		var at := side.lerp(Vector3(s * GRIP.x, GRIP.y, GRIP.z), down).lerp(up.lerp(Vector3(s * GRIP.x, GRIP.y, GRIP.z), down), held)
		_hand(left, at, DOWN.lerp(Vector3(-s * 0.35, -0.5, -0.8), maxf(down, held)), Vector3(s, 0, 0).lerp(Vector3(s * 0.7, -0.6, 0.1), maxf(down, held)), hip)
	return hip


func _haul_lift(t: float) -> Vector3:
	var down := smoothstep(0.0, 0.95, t) * (1.0 - smoothstep(1.5, 2.6, t))
	return _haul(down, smoothstep(1.0, 1.4, t), 0.0)


func _haul_hold(t: float) -> Vector3:
	return _haul(0.0, 1.0, t)


# ---------------------------------------------------------------- the Stringer, turned

## A body bent `bend` over (0 upright), its hips `low` down, turned `twist` at the waist, the head
## `up`; the arms are set after it. Legs a little apart, one foot ahead.
func _tall(bend: float, low: float, twist := 0.0, up := 0.0, side := 0.0) -> Vector3:
	var ankle: float = m._rest[m.B_LEG_L + 2].y
	var x: float = absf(m._rest[m.B_LEG_L].x)
	var hip := Vector3(0.02 * side, -low, 0.10 * bend)
	_start(hip, Vector3(-0.22 * bend, twist * 0.35, 0), Vector3(-0.62 * bend, twist * 0.65, 0.10 * side), Vector3(0.62 * bend + up, -twist * 0.7, 0.16))
	_foot(true, Vector3(-x - 0.05, ankle, -0.12), Vector3(0, 0.15, 0), hip)
	_foot(false, Vector3(x + 0.05, ankle, 0.10), Vector3(0, -0.20, 0), hip)
	return hip


## An arm by its own angles: `out` from the side, `ahead` round toward the front, and the elbow.
func _swing_arm(left: bool, out: float, ahead: float, elbow: float) -> void:
	var s := -1.0 if left else 1.0
	q[m.B_ARM_L if left else m.B_ARM_R] = Quaternion(Vector3.UP, s * ahead) * Quaternion(Vector3.BACK, s * out)
	q[m.B_FORE_L if left else m.B_FORE_R] = Quaternion.from_euler(Vector3(elbow, 0, 0))
	q[m.B_HAND_L if left else m.B_HAND_R] = Quaternion.IDENTITY


func _hung(t: float, amount := 1.0) -> void:
	_swing_arm(false, 0.34 + 0.03 * sin(TAU * t / 4.0) * amount, 0.55, 0.30)
	_swing_arm(true, 0.30 + 0.02 * sin(TAU * t / 4.0 + 1.0) * amount, 0.45, 0.12)


func _tall_idle(t: float) -> Vector3:
	var b := 0.02 * sin(TAU * t / 4.0)
	var hip := _tall(0.80 + b, 0.05, 0.05 * sin(TAU * t / 4.0), 0.0, sin(TAU * t / 4.0))
	_hung(t)
	return hip


## Up out of the water bent double. He stands. Then he goes on standing up.
func _tall_rise(t: float) -> Vector3:
	var a := smoothstep(0.0, 1.3, t)
	var b := smoothstep(1.7, 2.7, t)
	var c := smoothstep(2.9, 3.6, t)
	var bend := lerpf(lerpf(lerpf(1.75, 1.15, a), 0.10, b), 0.80, c)
	var hip := _tall(bend, lerpf(lerpf(0.30, 0.14, a), 0.0, b) + 0.05 * c, 0.0, -0.45 * (1.0 - b) + 0.18 * b * (1.0 - c))
	_hung(t)
	return hip


## His head comes up and round to you; the arms go back, out of the picture.
func _tall_look(t: float) -> Vector3:
	var u := smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(1.75, 2.2, t))
	var pop := _bump(t, 1.42, 0.05, 0.30)
	var hip := _tall(lerpf(0.80, 0.18, u) - 0.12 * pop, 0.05 * (1.0 - u), 0.0, 0.16 * u + 0.10 * pop)
	_swing_arm(false, lerpf(0.34, 0.62, u), lerpf(0.55, -0.75, u), lerpf(0.30, 0.10, u))
	_swing_arm(true, lerpf(0.30, 0.55, u), lerpf(0.45, -0.65, u), 0.12)
	return hip


## Back behind him till 0.85, then all the way across.
func _tall_sweep(t: float) -> Vector3:
	var back := smoothstep(0.0, 0.7, t)
	var over := smoothstep(0.85, 1.12, t)
	var home := smoothstep(1.45, 2.3, t)
	var twist := lerpf(lerpf(-0.75 * back, 0.95, over), 0.0, home)
	var hip := _tall(lerpf(0.80, 0.55, back * (1.0 - home)) + 0.15 * over * (1.0 - home), 0.05 + 0.08 * over * (1.0 - home), twist)
	_swing_arm(false, lerpf(lerpf(lerpf(0.34, 1.25, back), 1.05, over), 0.34, home), lerpf(lerpf(lerpf(0.55, -0.70, back), 1.75, over), 0.55, home), lerpf(0.30, 0.08, back * (1.0 - home)))
	_swing_arm(true, 0.45, lerpf(0.45, -0.3, over * (1.0 - home)), 0.12)
	return hip


## Up over his head till 1.05, and down in front of him. It takes him a while to get it up again.
func _tall_club(t: float) -> Vector3:
	var up := smoothstep(0.0, 0.9, t)
	var down := smoothstep(1.05, 1.22, t)
	var home := smoothstep(2.1, 2.9, t)
	var bend := lerpf(lerpf(lerpf(0.80, -0.10, up), 1.35, down), 0.80, home)
	var hip := _tall(bend, 0.05 + 0.16 * down * (1.0 - home), 0.25 * up * (1.0 - down))
	q[m.B_ARM_L] = Quaternion.from_euler(Vector3(lerpf(lerpf(lerpf(0.5, 2.75, up), 1.15, down), 0.5, home), 0, -0.22))
	q[m.B_FORE_L] = Quaternion.from_euler(Vector3(lerpf(lerpf(0.12, 0.55, up), 0.05, down), 0, 0))
	q[m.B_HAND_L] = Quaternion.IDENTITY
	_swing_arm(false, 0.5, lerpf(0.55, -0.4, up * (1.0 - home)), 0.3)
	return hip


func _tall_short(t: float) -> Vector3:
	var k := sin(TAU * t * 9.0)
	var j := sin(TAU * t * 7.0 + 1.0)
	var hip := _tall(-0.18 + 0.05 * k, 0.07 + 0.012 * j, 0.06 * j, 0.42 + 0.07 * k, k)
	_swing_arm(false, 0.72 + 0.07 * j, 0.15 + 0.06 * k, 0.45 + 0.10 * j)
	_swing_arm(true, 0.66 + 0.06 * k, 0.10 + 0.06 * j, 0.35 + 0.08 * k)
	return hip


func _tall_sink(t: float) -> Vector3:
	var knees := smoothstep(0.3, 1.2, t)
	var over := smoothstep(2.0, 3.6, t)
	var ankle: float = m._rest[m.B_LEG_L + 2].y
	var x: float = absf(m._rest[m.B_LEG_L].x)
	var bend := lerpf(lerpf(0.80, 0.35, knees), 1.9, over)
	var hip := Vector3(0, -0.47 * knees - 0.10 * over, 0.10 * knees)
	_start(hip, Vector3(-0.25 * bend, 0, 0), Vector3(-0.60 * bend, 0, 0.08 * knees), Vector3(0.55 * bend * (1.0 - over) + 0.15 * knees - 0.4 * over, 0, 0.16))
	_foot(true, Vector3(-x - 0.05, ankle + 0.04 * knees, 0.42 * knees - 0.12 * (1.0 - knees)), Vector3(-1.2 * knees, 0.10, 0), hip)
	_foot(false, Vector3(x + 0.05, ankle + 0.04 * knees, 0.46 * knees + 0.10 * (1.0 - knees)), Vector3(-1.2 * knees, -0.10, 0), hip)
	_hung(t, 0.0)
	return hip

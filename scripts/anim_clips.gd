extends RefCounted
## The animation clips people move with: walks, runs, swings, shots, blows, the Kept's shamble.
##
## They are authored clips (the Mesh2Motion human set, CC0, most of it by Quaternius), baked
## onto P.M.'s own rig by tools/anim/bake_clips.gd into data/anim/clips.bin: for every frame, how
## each bone is turned against its parent, and where the hips are. character_model.gd plays them.
## docs/animation.md has the list and how to add one.

const PATH := "res://data/anim/clips.bin"
const TRACKS := 15   # the rig's 13 bones, then the two hands (character_model.gd B_ constants)

## Each bone's opposite number, for playing a clip left for right.
const OPPOSITE: Array[int] = [0, 1, 2, 5, 6, 3, 4, 10, 11, 12, 7, 8, 9, 14, 13]

static var _swap: Array[Quaternion] = []
static var _clips := {}       # name -> {frames, fps, loop, stride, q: Array[Quaternion], hip: PackedVector3Array, ...}
static var _loaded := false


static func _load() -> void:
	_loaded = true
	var bytes := FileAccess.get_file_as_bytes(PATH)
	if bytes.size() < 8 or bytes.slice(0, 4).get_string_from_ascii() != "PMA1":
		push_error("animation clips missing: " + PATH)
		return
	var head_len := bytes.decode_u32(4)
	var head: Dictionary = JSON.parse_string(bytes.slice(8, 8 + head_len).get_string_from_utf8())
	var data := bytes.slice(8 + head_len).to_float32_array()
	var per := TRACKS * 4 + 3
	for name_: String in head.clips:
		var c: Dictionary = head.clips[name_]
		var frames := int(c.frames)
		var q: Array[Quaternion] = []
		q.resize(frames * TRACKS)
		var hip := PackedVector3Array()
		hip.resize(frames)
		var at := int(c.at)
		for f in frames:
			var o := at + f * per
			for b in TRACKS:
				q[f * TRACKS + b] = Quaternion(data[o], data[o + 1], data[o + 2], data[o + 3])
				o += 4
			hip[f] = Vector3(data[o], data[o + 1], data[o + 2])
		c.frames = frames
		c.q = q
		c.hip = hip
		c.length = frames / float(c.fps) if c.loop else maxf(0.0, (frames - 1) / float(c.fps))
		_clips[name_] = c


static func has(clip: String) -> bool:
	if not _loaded:
		_load()
	return _clips.has(clip)


static func names() -> Array:
	if not _loaded:
		_load()
	return _clips.keys()


## How long a clip runs, in seconds (a looping clip: one time round).
static func length(clip: String) -> float:
	return float(_clips[clip].length) if has(clip) else 0.0


## How far a body of height 1 travels in one time round a walk or a run, in metres.
static func stride(clip: String) -> float:
	return float(_clips[clip].stride) if has(clip) else 0.0


## A number the baker kept for this clip (tools/anim/clips.json), like "hit": the moment a blow lands.
static func mark(clip: String, key: String, fallback := 0.0) -> float:
	return float(_clips[clip].get(key, fallback)) if has(clip) else fallback


## The moments a clip keeps for its sounds: the keys of a typewriter going down ("taps").
static func marks(clip: String, key: String) -> Array:
	return _clips[clip].get(key, []) if has(clip) else []


## The pose `t` seconds into a clip, written into `out` (TRACKS quaternions): returns where the
## hips are, off their standing place, for a body of height 1. Looping clips wrap; the others hold
## their first or last frame. `tracks`: 13 leaves the hands out. `mirror`: left for right.
static func sample(clip: String, t: float, out: Array[Quaternion], tracks := TRACKS, mirror := false) -> Vector3:
	if mirror:
		# The same motion, left for right: every bone takes its opposite's turn, seen in a mirror
		if _swap.is_empty():
			_swap.resize(TRACKS)
		var h := sample(clip, t, _swap)
		for b in tracks:
			var q := _swap[OPPOSITE[b]]
			out[b] = Quaternion(q.x, -q.y, -q.z, q.w)
		return Vector3(-h.x, h.y, h.z)
	if not _loaded:
		_load()
	var c: Dictionary = _clips.get(clip, {})
	if c.is_empty():
		for b in tracks:
			out[b] = Quaternion.IDENTITY
		return Vector3.ZERO
	var frames: int = c.frames
	var x := t * float(c.fps)
	var a := 0
	var b2 := 0
	if c.loop:
		x = fposmod(x, float(frames))
		a = int(x)
		b2 = (a + 1) % frames
	else:
		x = clampf(x, 0.0, float(frames - 1))
		a = int(x)
		b2 = mini(a + 1, frames - 1)
	var w := x - float(a)
	var q: Array[Quaternion] = c.q
	var ia := a * TRACKS
	var ib := b2 * TRACKS
	if w < 0.001:
		for b in tracks:
			out[b] = q[ia + b]
		return c.hip[a]
	for b in tracks:
		out[b] = q[ia + b].slerp(q[ib + b], w)
	var hip: PackedVector3Array = c.hip
	return hip[a].lerp(hip[b2], w)

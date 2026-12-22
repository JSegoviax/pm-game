extends SceneTree
## Bakes authored animation clips onto P.M.'s own 13 bone rig and writes them to one small file,
## data/anim/clips.bin, which scripts/anim_clips.gd reads when the game starts.
##
## The clips are the Mesh2Motion human set (github.com/Mesh2Motion/mesh2motion-app, folder
## static/assets/human/animations; CC0, most of them made by Quaternius). They are not in this
## repository: see docs/animation.md for where they come from and how to get them ready.
##   godot --headless --path . -s tools/anim/bake_clips.gd -- <folder of .glb clips>
## Which clips are baked, and under what names, is tools/anim/clips.json.
##
## Each frame holds, for every bone of our rig, how it is turned against its parent, plus where
## the hips are. A clip made for a 66 bone skeleton in a T pose lands on ours like this: for each
## of our bones, take how far the matching bone has turned from its own rest (in the world), and
## turn our bone the same way from its rest. Our arms hang down at rest and theirs are held out,
## so the arms get one more fixed turn that lines the two rests up.

const FPS := 24.0
## Our bones, in the order of character_model.gd's B_ constants, then the two hands (which our
## rig doesn't bend, but something held in a hand follows them).
const TARGET := ["hips", "chest", "head", "arm_l", "fore_l", "arm_r", "fore_r",
	"leg_l", "shin_l", "foot_l", "leg_r", "shin_r", "foot_r", "hand_l", "hand_r"]
const PARENT := [-1, 0, 1, 1, 3, 1, 5, 0, 7, 8, 0, 10, 11, 4, 6]
const SOURCE := ["pelvis", "spine_03", "head", "upperarm_l", "lowerarm_l", "upperarm_r", "lowerarm_r",
	"thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r", "hand_l", "hand_r"]
## Bones whose rests differ between the two rigs, and the child bone that shows which way each points.
const AIMED := {"upperarm_l": "lowerarm_l", "lowerarm_l": "hand_l", "upperarm_r": "lowerarm_r",
	"lowerarm_r": "hand_r", "hand_l": "middle_01_l", "hand_r": "middle_01_r"}
## Where our joints sit, standing, for a body of height 1 (character_model.gd _make_rig).
const REF := {"hips": Vector3(0, 0.90, 0), "chest": Vector3(0, 1.00, 0), "head": Vector3(0, 1.48, 0),
	"arm_l": Vector3(-0.24, 1.38, 0), "fore_l": Vector3(-0.24, 1.07, 0), "arm_r": Vector3(0.24, 1.38, 0),
	"fore_r": Vector3(0.24, 1.07, 0), "leg_l": Vector3(-0.085, 0.90, 0), "shin_l": Vector3(-0.085, 0.47, 0),
	"foot_l": Vector3(-0.085, 0.08, 0), "leg_r": Vector3(0.085, 0.90, 0), "shin_r": Vector3(0.085, 0.47, 0),
	"foot_r": Vector3(0.085, 0.08, 0), "hand_l": Vector3(-0.24, 0.80, 0), "hand_r": Vector3(0.24, 0.80, 0)}

var _flip := false   # their people face +z, ours -z


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("give the folder the .glb clips are in")
		quit(1)
		return
	var src: String = args[0]
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/anim/clips.json"))
	var index := {}
	var data := PackedFloat32Array()
	var names: Array = want.clips.keys()
	names.sort()
	for name_: String in names:
		var spec: Dictionary = want.clips[name_]
		var path := src.path_join(str(spec.file) + ".glb")
		if not FileAccess.file_exists(path):
			push_error("no such clip: " + path)
			quit(1)
			return
		var baked := _bake_beast(path, spec) if spec.get("beast", false) else _bake(path, spec)
		if baked.is_empty():
			push_error("could not bake " + path)
			quit(1)
			return
		var entry := {"at": data.size(), "frames": int(baked.frames), "fps": FPS, "loop": bool(spec.get("loop", false)),
			"stride": snappedf(float(baked.stride), 0.001)}
		entry["hit"] = snappedf(float(spec.get("hit", baked.fastest)), 0.001)
		index[name_] = entry
		data.append_array(baked.data)
		print("%-22s %-28s %3d frames  stride %.2f m  hand fastest at %.2f s" % [name_, spec.file, baked.frames, baked.stride, baked.fastest])
	var head := JSON.stringify({"tracks": TARGET.size(), "clips": index}).to_utf8_buffer()
	DirAccess.make_dir_recursive_absolute("res://data/anim")
	var f := FileAccess.open("res://data/anim/clips.bin", FileAccess.WRITE)
	f.store_buffer("PMA1".to_ascii_buffer())
	f.store_32(head.size())
	f.store_buffer(head)
	f.store_buffer(data.to_byte_array())
	f.close()
	print("wrote data/anim/clips.bin: %d clips, %d KB" % [index.size(), (data.size() * 4 + head.size()) / 1024])
	quit()


## Swings limb `bone` (and `chain`, everything that hangs from it) in toward the body: the part of
## its direction that points out to its own `side`, seen from `base`, is cut to `keep`. Only a limb
## that hangs is touched: fully from `full` down, not at all above `none`.
func _bring_in(global: Array, base: int, bone: int, chain: Array, side: float, keep: float, none: float, full: float) -> void:
	var frame := global[base] as Quaternion
	var dir := frame.inverse() * ((global[bone] as Quaternion) * Vector3.DOWN)
	var out := dir.x * side
	var w := clampf((-dir.y - none) / (full - none), 0.0, 1.0)
	if out <= 0.0 or w <= 0.0:
		return
	var to := Vector3(dir.x * lerpf(1.0, keep, w), dir.y, dir.z).normalized()
	var turn := Quaternion(frame * dir, frame * to)
	for b: int in chain:
		global[b] = (turn * (global[b] as Quaternion)).normalized()


## How thick the body is round each joint (a body of height 1), and how far past the last joint a
## head, a hand and a foot go on: enough to lay it on a floor without anything going through.
const THICK := {0: 0.115, 1: 0.115, 2: 0.10, 4: 0.05, 6: 0.05, 8: 0.06, 11: 0.06, 9: 0.05, 12: 0.05, 13: 0.035, 14: 0.035}
const PAST := {2: Vector3(0, 0.12, 0), 13: Vector3(0, -0.10, 0), 14: Vector3(0, -0.10, 0), 9: Vector3(0, -0.06, -0.12), 12: Vector3(0, -0.06, -0.12)}


## A body going down, lying or getting up ("lie": true): the lowest part of it is on the floor,
## whichever part that is.
func _rest_on_floor(at: Array, global: Array) -> void:
	var low := INF
	for b: int in THICK:
		low = minf(low, (at[b] as Vector3).y - float(THICK[b]))
		if PAST.has(b):
			low = minf(low, ((at[b] as Vector3) + (global[b] as Quaternion) * (PAST[b] as Vector3)).y - (0.02 if b != 2 else float(THICK[b])))
	for b in at.size():
		at[b] = (at[b] as Vector3) - Vector3(0, low, 0)


func _find(n: Node, type: String) -> Node:
	if n.is_class(type):
		return n
	for c in n.get_children():
		var got := _find(c, type)
		if got != null:
			return got
	return null


func _conv_q(q: Quaternion) -> Quaternion:
	return Quaternion(-q.x, q.y, -q.z, q.w) if _flip else q


func _conv_v(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, -v.z) if _flip else v


func _bake(path: String, spec: Dictionary) -> Dictionary:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		return {}
	var scene := doc.generate_scene(st)
	var skel := _find(scene, "Skeleton3D") as Skeleton3D
	var player := _find(scene, "AnimationPlayer") as AnimationPlayer
	if skel == null or player == null:
		return {}
	var anim: Animation = player.get_animation(player.get_animation_list()[0])
	# The skeleton's place in the file's world (it may sit under a turned or scaled node)
	var world := Transform3D.IDENTITY
	var up: Node = skel
	while up != null and up is Node3D:
		world = (up as Node3D).transform * world
		up = up.get_parent()
	var wq := world.basis.orthonormalized().get_rotation_quaternion()
	var scale := world.basis.get_scale().y
	var rot_track := {}
	var pos_track := {}
	for t in anim.get_track_count():
		var bone := str(anim.track_get_path(t)).get_slice(":", 1)
		match anim.track_get_type(t):
			Animation.TYPE_ROTATION_3D: rot_track[bone] = t
			Animation.TYPE_POSITION_3D: pos_track[bone] = t
	var count := skel.get_bone_count()
	var bi := {}
	for i in count:
		bi[skel.get_bone_name(i)] = i
	for s in SOURCE:
		if not bi.has(s):
			push_error("the clip's skeleton has no bone " + s)
			return {}
	skel.reset_bone_poses()
	var rest_t := {}
	for name_ in bi:
		rest_t[name_] = world * skel.get_bone_global_rest(bi[name_])
	_flip = ((rest_t["ball_l"] as Transform3D).origin - (rest_t["foot_l"] as Transform3D).origin).z > 0.0
	var rest_q := {}
	var fix := {}
	for s: String in SOURCE:
		rest_q[s] = (rest_t[s] as Transform3D).basis.orthonormalized().get_rotation_quaternion()
		fix[s] = Quaternion.IDENTITY
		if AIMED.has(s):
			var dir: Vector3 = _conv_v(((rest_t[AIMED[s]] as Transform3D).origin - (rest_t[s] as Transform3D).origin).normalized())
			fix[s] = Quaternion(Vector3.DOWN, dir)
	var rest_chord := _conv_v(((rest_t["neck_01"] as Transform3D).origin - (rest_t["spine_01"] as Transform3D).origin).normalized())
	var src_hip: float = (rest_t["pelvis"] as Transform3D).origin.y
	var src_ankle: float = minf((rest_t["foot_l"] as Transform3D).origin.y, (rest_t["foot_r"] as Transform3D).origin.y)
	var k := REF["hips"].y / src_hip   # their metres to ours, for a body of height 1

	var from := float(spec.get("from", 0.0))
	var to := float(spec.get("to", anim.length))
	var frames := maxi(int(round((to - from) * FPS)) + 1, 1)
	var out := PackedFloat32Array()
	var foot_z := [[], []]
	var hand_at := []
	for f in frames:
		var t := minf(from + f / FPS, anim.length)
		# Every bone where the clip puts it at this moment (a skeleton outside the scene tree
		# doesn't work this out by itself)
		var pose := {}
		for name_: String in bi:
			var i: int = bi[name_]
			var local := skel.get_bone_rest(i)
			if rot_track.has(name_):
				local.basis = Basis(anim.rotation_track_interpolate(rot_track[name_], t))
			if pos_track.has(name_):
				local.origin = anim.position_track_interpolate(pos_track[name_], t)
			pose[i] = local
		var posed := {}
		for name_: String in bi:
			var i: int = bi[name_]
			var g: Transform3D = pose[i]
			var up_i := skel.get_bone_parent(i)
			while up_i >= 0:
				g = (pose[up_i] as Transform3D) * g
				up_i = skel.get_bone_parent(up_i)
			posed[name_] = world * g
		var global := []
		var src_low := INF
		for b in TARGET.size():
			var s: String = SOURCE[b]
			var now: Transform3D = posed[s]
			var q := now.basis.orthonormalized().get_rotation_quaternion()
			var turned := _conv_q(q * (rest_q[s] as Quaternion).inverse())
			global.append((turned * (fix[s] as Quaternion)).normalized())
			if s.begins_with("foot_"):
				src_low = minf(src_low, now.origin.y)
		# Our chest is one bone from the waist to the shoulders where theirs is three, each bent a
		# little more than the last: turned like their top one, the whole trunk would lean as far
		# as their shoulders do. So it is tipped back to point the way their spine runs end to end.
		var chord := _conv_v(((posed["neck_01"] as Transform3D).origin - (posed["spine_01"] as Transform3D).origin).normalized())
		var chest_up: Vector3 = (global[1] as Quaternion) * rest_chord
		global[1] = (Quaternion(chest_up.normalized(), chord) * (global[1] as Quaternion)).normalized()
		# Their build is broader than ours: arms that hang clear of a gym-built chest stand out from
		# our narrow coats like a gunslinger's, and feet under wide hips straddle. A hanging arm is
		# brought in toward the side it hangs by ("tuck": how much of the spread stays), and a
		# standing leg under its own hip ("narrow"), the foot kept flat.
		var tuck := float(spec.get("tuck", 0.45))
		if tuck < 1.0:
			for a: int in [3, 5]:
				_bring_in(global, 1, a, [a, a + 1, 13 if a == 3 else 14], -1.0 if a == 3 else 1.0, tuck, 0.35, 0.75)
		var narrow := float(spec.get("narrow", 1.0))
		if narrow < 1.0:
			for l: int in [7, 10]:
				_bring_in(global, 0, l, [l, l + 1], -1.0 if l == 7 else 1.0, narrow, 0.5, 0.85)
		var pelvis: Transform3D = posed["pelvis"]
		var hip := _conv_v(pelvis.origin - (rest_t["pelvis"] as Transform3D).origin) * k
		# Where our own joints land with these turns (a body of height 1)
		var at := []
		for b in TARGET.size():
			var p: int = PARENT[b]
			if p < 0:
				at.append((REF["hips"] as Vector3) + hip)
			else:
				var off: Vector3 = (REF[TARGET[b]] as Vector3) - (REF[TARGET[p]] as Vector3)
				at.append((at[p] as Vector3) + (global[p] as Quaternion) * off)
		# The lower ankle sits as high off the floor as theirs does
		if spec.get("ground", true):
			var want_low := (src_low - src_ankle) * k + REF["foot_l"].y
			var have_low := minf((at[9] as Vector3).y, (at[12] as Vector3).y)
			hip.y += want_low - have_low
			for b in TARGET.size():
				at[b] = (at[b] as Vector3) + Vector3(0, want_low - have_low, 0)
		if spec.get("lie", false):
			_rest_on_floor(at, global)
			hip.y = (at[0] as Vector3).y - REF["hips"].y
		hand_at.append(at[14])
		# The ball of each foot, against the hips: the part that stays on the floor longest
		var ball := Vector3(0, -0.08, -0.12)
		for side in 2:
			var b_at: Vector3 = (at[9 + side * 3] as Vector3) + (global[9 + side * 3] as Quaternion) * ball
			foot_z[side].append(Vector3(0, b_at.y, b_at.z - (at[0] as Vector3).z))   # how high off the floor, how far ahead of the hips
		for b in TARGET.size():
			var p: int = PARENT[b]
			var local: Quaternion = global[b] if p < 0 else ((global[p] as Quaternion).inverse() * (global[b] as Quaternion))
			local = local.normalized()
			out.append_array([local.x, local.y, local.z, local.w])
		out.append_array([hip.x, hip.y, hip.z])
	scene.free()
	return _tidy(spec, frames, out, foot_z, hand_at)


## The end of a bake: a loop is closed on itself, and what the game asks of a clip is measured.
func _tidy(spec: Dictionary, frames: int, out: PackedFloat32Array, foot_z: Array, hand_at: Array) -> Dictionary:
	if spec.get("loop", false) and frames > 2:
		# Most loops end on a copy of their first frame, which is dropped so the frame isn't shown
		# twice going round. Some end one step short of it instead: those keep their last frame.
		var per := TARGET.size() * 4 + 3
		var inside := 0.0
		var round_ := 0.0
		for f in frames:
			var g := (f + 1) % frames
			for b in 13:
				var qa := Quaternion(out[f * per + b * 4], out[f * per + b * 4 + 1], out[f * per + b * 4 + 2], out[f * per + b * 4 + 3])
				var qb := Quaternion(out[g * per + b * 4], out[g * per + b * 4 + 1], out[g * per + b * 4 + 2], out[g * per + b * 4 + 3])
				if g == 0:
					round_ = maxf(round_, qa.angle_to(qb))
				else:
					inside = maxf(inside, qa.angle_to(qb))
		if round_ < inside * 0.25 + 0.01:
			frames -= 1
			out.resize(frames * per)
			foot_z[0].resize(frames)
			foot_z[1].resize(frames)
			hand_at.resize(frames)
		elif round_ > inside * 1.5 + 0.05:
			print("   %s doesn't close: %.2f rad round, %.2f inside" % [spec.file, round_, inside])
	# How far one time round carries the body: while a foot is on the floor it slides back under
	# the hips as fast as the body goes forward. That speed, times how long the clip takes.
	var stride := 0.0
	if spec.get("loop", false):
		var sum := 0.0
		var n := 0
		for side in 2:
			for f in frames:
				var g := (f + 1) % frames
				var a: Vector3 = foot_z[side][f]
				var b: Vector3 = foot_z[side][g]
				if a.y < 0.035 and b.y < 0.035:
					sum += (b.z - a.z) * FPS
					n += 1
		if n > 0:
			stride = absf(sum / n) * frames / FPS   # (a walk backwards slides them the other way)
	stride = float(spec.get("stride", stride))   # a gallop is off the floor too much to measure
	# When the right hand is moving fastest: for a swing, about when it lands
	var fastest := 0.0
	var best := 0.0
	for f in range(1, frames):
		var v := ((hand_at[f] as Vector3) - (hand_at[f - 1] as Vector3)).length() * FPS
		if v > best:
			best = v
			fastest = (f - 0.5) / FPS
	return {"frames": frames, "data": out, "stride": stride, "fastest": fastest}


# ---------------------------------------------------------------- the Tireless, on all fours

## The set has a fox with the gaits of an animal, and the Tireless is a man-shaped thing that runs
## like one ("beast": true). Nothing about a fox's bones fits a person's, so its joints aren't
## copied: its trunk gives the line of the back, its head the way the head turns, and each paw
## the place where a hand or a foot goes. The arms and legs are then bent to get there, knees
## forward and elbows up and out, higher than the back.
const BEAST_SCALE := 0.70     # the fox's metres to ours, for a body of height 1
const BEAST_ARM := [0.40, 0.55]    # shoulder to elbow, elbow to the end of the nails
const BEAST_LEG := [0.43, 0.39]    # hip to knee, knee to ankle

func _bake_beast(path: String, spec: Dictionary) -> Dictionary:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		return {}
	var scene := doc.generate_scene(st)
	var skel := _find(scene, "Skeleton3D") as Skeleton3D
	var player := _find(scene, "AnimationPlayer") as AnimationPlayer
	if skel == null or player == null:
		return {}
	var anim: Animation = player.get_animation(player.get_animation_list()[0])
	_flip = true   # the fox faces +z too
	var rest := {}
	for i in skel.get_bone_count():
		rest[skel.get_bone_name(i)] = skel.get_bone_global_rest(i)
	var from := float(spec.get("from", 0.0))
	var to := float(spec.get("to", anim.length))
	var frames := maxi(int(round((to - from) * FPS)) + 1, 1)
	var out := PackedFloat32Array()
	var foot_z := [[], []]
	var hand_at := []
	var s := BEAST_SCALE * float(spec.get("scale", 1.0))
	for f in frames:
		var t := minf(from + f / FPS, anim.length)
		var posed := _pose_at(skel, anim, t)
		var p := func(bone: String) -> Vector3: return _conv_v((posed[bone] as Transform3D).origin)
		# The line of the back: the loins, then the ribs, which a gallop bends against each other
		var hip_mid: Vector3 = (p.call("back_leg_upper_l") + p.call("back_leg_upper_r")) * 0.5
		var arm_mid: Vector3 = (p.call("front_leg_upper_l") + p.call("front_leg_upper_r")) * 0.5
		var waist: Vector3 = p.call("spine_2")
		var loin := (waist - p.call("hips")).normalized() as Vector3
		var ribs := ((arm_mid + p.call("spine_3") as Vector3) * 0.5 - waist).normalized() as Vector3
		var hips_q := Quaternion(Vector3.UP, loin)
		var chest_q := Quaternion(Vector3.UP, ribs)
		var turned: Quaternion = ((posed["head"] as Transform3D).basis.orthonormalized().get_rotation_quaternion()
			* (rest["head"] as Transform3D).basis.orthonormalized().get_rotation_quaternion().inverse())
		var head_q := _conv_q(turned)
		var hip := Vector3(hip_mid.x * s, hip_mid.y * s, (hip_mid.z - _conv_v((rest["hips"] as Transform3D).origin).z) * s * 0.6)
		var global := [hips_q, chest_q, head_q]
		var at := [hip, hip + hips_q * Vector3(0, 0.10, 0)]
		at.append((at[1] as Vector3) + chest_q * Vector3(0, 0.48, 0))
		for side in ["l", "r"]:
			var x := -1.0 if side == "l" else 1.0
			var sh: Vector3 = (at[1] as Vector3) + chest_q * Vector3(0.24 * x, 0.38, 0)
			var paw: Vector3 = p.call("front_leg_tip_" + side)
			var off: Vector3 = paw - p.call("front_leg_upper_" + side)
			var hand := Vector3(sh.x + off.x * s + 0.05 * x, maxf(0.0, (paw.y - 0.03) * s), sh.z + off.z * s)
			var bent := _bend(sh, hand, BEAST_ARM, Vector3(0.7 * x, 0.55, 0.45), true)
			global.append_array([bent[0], bent[1]])
			at.append_array([sh, bent[2]])
		for side in ["l", "r"]:
			var x := -1.0 if side == "l" else 1.0
			var root_: Vector3 = hip + hips_q * Vector3(0.085 * x, 0, 0)
			var paw: Vector3 = p.call("back_leg_foot_" + side)
			var tip: Vector3 = p.call("back_leg_tip_" + side)
			var off: Vector3 = paw - p.call("back_leg_upper_" + side)
			# Up on the balls of the feet, the heels never down
			var ankle := Vector3(root_.x + off.x * s + 0.03 * x, maxf(0.0, (paw.y - 0.12) * s) + 0.17, root_.z + off.z * s)
			var bent := _bend(root_, ankle, BEAST_LEG, Vector3(0.55 * x, 0.25, -1.0), false)
			var toe := (tip - paw).normalized()
			global.append_array([bent[0], bent[1], Quaternion(Vector3.RIGHT, clampf(asin(clampf(toe.y, -1.0, 1.0)) * 0.9, -1.2, 0.3))])
			at.append_array([root_, bent[2], bent[3]])
			foot_z[0 if side == "l" else 1].append(Vector3(0, maxf(0.0, (paw.y - 0.12) * s), (bent[3] as Vector3).z - hip.z))
		global.append_array([global[4], global[6]])   # its hands are one with its forearms
		var lift := 0.0
		if spec.get("lie", false):
			var low := 0.0
			for i in [0, 1, 2]:
				low = minf(low, (at[i] as Vector3).y - 0.10)
			lift = -low
		hand_at.append((at[5] as Vector3))
		for b in TARGET.size():
			var up: int = PARENT[b]
			var local: Quaternion = global[b] if up < 0 else ((global[up] as Quaternion).inverse() * (global[b] as Quaternion))
			local = local.normalized()
			out.append_array([local.x, local.y, local.z, local.w])
		out.append_array([hip.x, hip.y - 0.90 + lift, hip.z])
	scene.free()
	return _tidy(spec, frames, out, foot_z, hand_at)


## Bends a two-bone limb from `root_` to `goal`: [upper turn, lower turn, where the joint is, where
## the end is]. `pole`: the way the joint sticks out. `back`: an elbow, which folds the other way.
func _bend(root_: Vector3, goal: Vector3, bones: Array, pole: Vector3, back: bool) -> Array:
	var l1: float = bones[0]
	var l2: float = bones[1]
	var to := goal - root_
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.005)
	var dir := to.normalized()
	var side := (pole - dir * pole.dot(dir)).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var joint := root_ + dir * a + side * sqrt(maxf(0.0, l1 * l1 - a * a))
	var end := root_ + dir * d
	var x := dir.cross(side).normalized() * (-1.0 if back else 1.0)
	var out := []
	for seg: Vector3 in [joint - root_, end - joint]:
		var y := -seg.normalized()
		var basis := Basis(x, y, x.cross(y).normalized())
		out.append(basis.orthonormalized().get_rotation_quaternion())
	out.append_array([joint, end])
	return out


## Every bone of a skeleton where its clip puts it at `t`, in the skeleton's own space.
func _pose_at(skel: Skeleton3D, anim: Animation, t: float) -> Dictionary:
	var local := []
	for i in skel.get_bone_count():
		local.append(skel.get_bone_rest(i))
	for track in anim.get_track_count():
		var i := skel.find_bone(str(anim.track_get_path(track)).get_slice(":", 1))
		if i < 0:
			continue
		var xf: Transform3D = local[i]
		match anim.track_get_type(track):
			Animation.TYPE_ROTATION_3D: xf.basis = Basis(anim.rotation_track_interpolate(track, t))
			Animation.TYPE_POSITION_3D: xf.origin = anim.position_track_interpolate(track, t)
		local[i] = xf
	var out := {}
	var all := []
	for i in skel.get_bone_count():
		var up := skel.get_bone_parent(i)
		all.append(local[i] if up < 0 else (all[up] as Transform3D) * (local[i] as Transform3D))
		out[skel.get_bone_name(i)] = all[i]
	return out

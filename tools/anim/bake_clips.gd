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
		var baked := _bake(path, spec)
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
	# When the right hand is moving fastest: for a swing, about when it lands
	var fastest := 0.0
	var best := 0.0
	for f in range(1, frames):
		var v := ((hand_at[f] as Vector3) - (hand_at[f - 1] as Vector3)).length() * FPS
		if v > best:
			best = v
			fastest = (f - 0.5) / FPS
	scene.free()
	return {"frames": frames, "data": out, "stride": stride, "fastest": fastest}

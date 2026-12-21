extends "res://scripts/character_model.gd"
## The two things in P.M. that were never quite people, built the same PS1 way as everyone
## else: a skinned body and a head on one rig, with a texture painted in code.
##
## The Tireless: what Perennial's endurance trial made. Bone-white, long-limbed, it runs on all
## fours and never gets tired. Its arms hang to the floor; three long nails on each hand.
##
## The Keeper: the compound's oldest Kept. Very tall and very broad, in the rust-brown habit of
## the first congregation, an iron collar round his neck, his mouth wired shut, and a ring of
## keys to every door in the building in his right hand. You hear the keys before you see him.

const BONE := Color(0.82, 0.80, 0.72)
const VEIN := Color(0.24, 0.42, 0.20)
const HABIT := Color(0.36, 0.20, 0.12)
const IRON := Color(0.22, 0.21, 0.20)
const KEY_BRASS := Color(0.62, 0.50, 0.26)

var crouch := 0.0     # how far the Tireless is leaning over: 0 upright, 1 on all fours
var _arm_len := 0.0


## The Tireless's elbows are far down its long arms.
func _elbow() -> float:
	return -0.40 * _h if kind == "tireless" else super._elbow()


## The Tireless. `seed_text` varies it a little, so two never look exactly alike.
func build_tireless(seed_text := "") -> void:
	kind = "tireless"
	var r := RandomNumberGenerator.new()
	r.seed = hash("pm-look:tireless:%s" % seed_text)
	var h := r.randf_range(1.06, 1.14)
	var w := r.randf_range(0.78, 0.86)
	var skin := BONE.lerp(Color(0.74, 0.78, 0.70), r.randf() * 0.5)
	look = {"skin": skin, "hair": "bald", "turned": true}
	_begin(h, w)
	_swing = 1.1
	# Bare, wasted legs, feet black from running on the tile, the tonic showing green in the veins
	_legs(skin.darkened(0.08), Color(0.12, 0.10, 0.08), true)
	for y in range(3, R_LEG.size.y - 9):
		_pp(R_LEG, 15 + (1 if y % 7 > 3 else 0), y, VEIN, 0.75)
	_shade(R_LEG, 10, 20, 21, 23, 0.14)   # knees like knots
	# Ribs you can count, under skin stretched thin. Only the trial shorts left of what they wore.
	_torso(skin, Color(0.52, 0.56, 0.54))
	var R := R_TORSO
	for i in 6:
		var row := _torso_row(_shoulder_y - 0.085 - i * 0.055)
		var half := 9 - i / 2
		_pr(R, 32 - half, row, 31 + half, row, skin.darkened(0.30))
		_shade(R, 32 - half, row - 1, 31 + half, row - 1, -0.07)
		_pr(R, 31, row, 32, row, skin.darkened(0.12))   # the breastbone
	var belly := _torso_row(_shoulder_y - 0.44)
	_shade(R, 25, belly, 38, belly + 3, 0.16)           # hollow under the ribs
	# Green veins up the chest: the tonic, still running
	for x0 in [26, 37]:
		for y in range(_torso_row(_shoulder_y - 0.05), _torso_row(_shoulder_y - 0.32)):
			_pp(R, x0 + (1 if y % 5 > 2 else 0), y, VEIN, 0.8)
	# The back (the texture's two edges): the spine showing, the ports where the trial fed it
	var top := _torso_row(_shoulder_y - 0.02)
	var low := _torso_row(_hip_y + 0.12)
	for y in range(top, low):
		var knob := (y - top) % 4 < 2
		_pp(R, 0, y, skin.darkened(0.25) if knob else skin.lightened(0.08))
		_pp(R, 63, y, skin.darkened(0.25) if knob else skin.lightened(0.08))
		if (y - top) % 8 == 5:
			_pr(R, 1, y, 2, y, Color(0.55, 0.58, 0.60))
			_pr(R, 61, y, 62, y, Color(0.55, 0.58, 0.60))
	# Its trial number, stencilled across the shoulder blades: 7
	var n := _torso_row(_shoulder_y - 0.12)
	var ink := Color(0.10, 0.10, 0.10)
	_pr(R, 54, n, 59, n, ink)
	for k in 7:
		_pp(R, 59 - (k + 1) / 2, n + 1 + k, ink)
	# Arms far too long: the hands hang past the knees, and drag on the floor when it runs
	_arm_len = 0.86 * _h
	_cloth(R_ARM, skin, 51, 0.03)
	_shade(R_ARM, 0, 0, 2, 47, 0.14)
	_shade(R_ARM, 29, 0, 31, 47, 0.14)
	for y in range(4, 44):
		_pp(R_ARM, 16 + (1 if y % 6 > 2 else 0), y, VEIN, 0.8)
	_shade(R_ARM, 6, 22, 25, 25, 0.16)   # the elbow, a knot of bone
	_cloth(R_HAND, skin.darkened(0.06), 53, 0.025)
	for x in [3, 7, 11]:
		_shade(R_HAND, x, 8, x, 15, 0.25)
	var el := _elbow()
	var wrist := -0.76 * _h
	for side in ["left", "right"]:
		var left: bool = side == "left"
		var g := "arm_l" if left else "arm_r"
		var o: Vector3 = _pivot(g)
		var b0 := B_ARM_L if left else B_ARM_R
		var b1 := b0 + 1
		var rings := [
			_ring(0.022, 0.014, 0.020, 0.022, 0.0, [b0, 1.0], 0.0),
			_ring(-0.02, 0.040, 0.042, 0.044, 0.0, [b0, 1.0]),
			_ring(el * 0.5, 0.032, 0.034, 0.036, 0.0, [b0, 1.0]),
			_ring(el + 0.045, 0.029, 0.030, 0.032, 0.0, [b0, 0.85, b1, 0.15]),
			_ring(el, 0.036, 0.037, 0.043, 0.002, [b0, 0.5, b1, 0.5]),
			_ring(el - 0.045, 0.029, 0.030, 0.032, 0.0, [b0, 0.15, b1, 0.85]),
			_ring((el + wrist) * 0.5, 0.027, 0.029, 0.030, -0.002, [b1, 1.0]),
			_ring(wrist, 0.024, 0.026, 0.028, -0.004, [b1, 1.0], 1.0),
		]
		rings[0]["x"] = 0.022 if left else -0.022
		_set_v(rings)
		_tube(g, o, rings, 7, R_ARM, Color.WHITE, 3, 0.88)
		_force_bone = b1
		_box_rect = R_HAND
		_box(g, Vector3(0, -0.80 * _h, -0.012), Vector3(0.066, 0.085, 0.058), Color.WHITE, Vector2(1.2, 0.85))
		_box_rect = R_WHITE
		# Three nails, long and yellow, like surgical hooks
		for k in [-1, 0, 1]:
			_box(g, Vector3(k * 0.022, -0.80 * _h - 0.09, -0.03), Vector3(0.012, 0.13, 0.012), Color(0.80, 0.72, 0.42), Vector2(0.4, 0.4), Vector2(0, -0.03))
		if left:
			# The trial wristband, still on
			_box(g, Vector3(0, -0.735 * _h, -0.004), Vector3(0.062, 0.03, 0.066), Color(0.95, 0.90, 0.35))
		_force_bone = -1
	# The head: hairless, the skull too long, the jaw hanging open on too many teeth
	_head += Vector3(0, -0.03, -0.06)
	_head_and_face(skin, skin.darkened(0.35), false, "none", 0.0, true)
	var hc := _head
	var H := R_HEAD
	# No lids: small round eyes, pale, that never close
	for x0 in [26, 34]:
		_pr(H, x0 - 1, 13, x0 + 4, 18, skin.darkened(0.48))
		_pr(H, x0, 14, x0 + 3, 17, Color(0.92, 0.95, 0.80))
		_pr(H, x0 + 1, 15, x0 + 2, 16, Color(0.05, 0.05, 0.05))
		_pr(H, x0 - 1, 11, x0 + 4, 12, skin)   # and no brows
	# The mouth, wide open, dark red inside, rows of small teeth
	_pr(H, 25, 26, 38, 35, Color(0.30, 0.03, 0.04))
	_pr(H, 27, 29, 36, 33, Color(0.16, 0.01, 0.02))
	for x in range(26, 38):
		_pp(H, x, 27, Color(0.92, 0.90, 0.78) if x % 2 == 0 else Color(0.70, 0.66, 0.54))
		_pp(H, x, 34, Color(0.92, 0.90, 0.78) if x % 2 == 1 else Color(0.70, 0.66, 0.54))
	_pr(H, 37, 35, 37, 39, TONIC)
	# The long skull, and the jaw hanging off its hinges
	_blob("head", hc + Vector3(0, 0.045, 0.085), Vector3(0.078, 0.082, 0.105), R_WHITE, skin.darkened(0.04), B_HEAD)
	_force_bone = B_HEAD
	_box("body", hc + Vector3(0, -0.135, -0.045), Vector3(0.10, 0.03, 0.12), skin.darkened(0.10), Vector2(0.85, 0.9), Vector2.ZERO, Vector3(0.38, 0, 0))
	_force_bone = -1
	_head_skin = skin
	_finish()


## The Keeper.
func build_keeper() -> void:
	kind = "keeper"
	var skin := Color(0.62, 0.62, 0.56)   # grey, and old
	look = {"skin": skin, "hair": "bald", "turned": true}
	_begin(1.24, 1.38)
	_swing = 0.45
	_legs(HABIT.darkened(0.3), Color(0.08, 0.06, 0.05))
	_torso(HABIT, HABIT)
	_shell(HABIT.darkened(0.08), 0.03)
	_skirt(HABIT, 0.06 * _h, 1.25)
	_hem(HABIT.darkened(0.45), 0.06 * _h, 1.25)
	# The rope belt of the first congregation, its knots, and their old ring sigil, faded
	_belt(Color(0.50, 0.44, 0.30), _hip_y + 0.10, 0.04)
	for i in 3:
		_skirt_panel(0.07, 0.035, _hip_y - 0.15 - i * 0.12, _hip_y - 0.11 - i * 0.12, Color(0.50, 0.44, 0.30), 0.006)
	_sigil(HABIT.lightened(0.18), _shoulder_y - 0.2, 0.16)
	# Patches and stains where a hundred years of doors have rubbed
	_skirt_panel(-0.12 * _w, 0.08, 0.45, 0.6, HABIT.darkened(0.25), 0.002)
	# Arms like beams. The right hand holds the ring of keys out in front.
	_bent["right"] = true
	_arms(HABIT.darkened(0.08), skin, true, 1.35)
	var ring := Vector3(0, -0.06, 0)
	for i in 10:
		var a := TAU * i / 10.0
		_hand_item("right", Vector3(0.02, 0.02, 0.02), IRON.lightened(0.15), ring + Vector3(cos(a) * 0.08, sin(a) * 0.08 - 0.06, 0))
	for i in 7:
		var a := PI * (0.15 + 0.7 * i / 6.0)
		var at := ring + Vector3(cos(a) * 0.08, -sin(a) * 0.08 - 0.06, 0)
		_hand_item("right", Vector3(0.016, 0.10, 0.006), KEY_BRASS if i % 2 == 0 else IRON.lightened(0.3), at + Vector3(0, -0.06, 0))
		_hand_item("right", Vector3(0.03, 0.02, 0.006), KEY_BRASS if i % 2 == 0 else IRON.lightened(0.3), at + Vector3(0.006, -0.10, 0))
	# The iron collar, and the chain that hangs from it to the belt
	_box("body", Vector3(0, _shoulder_y + 0.07, 0), Vector3(0.17, 0.06, 0.17), IRON, Vector2(0.95, 0.95))
	var y := _shoulder_y + 0.03
	while y > _hip_y + 0.12:
		_box("body", Vector3(0.06, y, _surface_z(y) - 0.016), Vector3(0.022, 0.04, 0.012), IRON.lightened(0.1))
		y -= 0.055
	# The head: bald, scarred, the smile they all wear, but his is wired shut
	_head_and_face(skin, skin.darkened(0.3), true, "none", 1.25, true)
	var hc := _head
	for i in 5:
		_box("body", hc + Vector3(-0.05 + i * 0.025, -0.062, -0.117), Vector3(0.006, 0.04, 0.006), IRON.lightened(0.35))
	# Old wax over the eyes, from the candles the first congregation kept
	for x in [-0.045, 0.045]:
		_box("body", hc + Vector3(x, 0.018, -0.118), Vector3(0.042, 0.03, 0.008), Color(0.90, 0.86, 0.72))
	_box("body", hc + Vector3(0.04, 0.10, -0.06), Vector3(0.05, 0.012, 0.06), skin.darkened(0.25))
	_finish()


## The Tireless's gait: a gallop on all fours when `crouch` is up, hands thrown forward with
## the legs. `phase` advances with distance, `crouch` 0..1, `reach` 0..1 (claws up to strike).
func gallop(phase: float, moving: bool, reach: float, delta: float) -> void:
	# The body pitches forward about the hips, the legs angle back like a sprinter's in the
	# blocks, and the long arms reach down to the floor in front: it runs on its knuckles.
	var lean := crouch * 1.15
	var back := crouch * 0.75                    # how far the legs angle back from the hips
	var hip_h := _hip_y * cos(back)
	rotation.x = -lean
	# Keep the hips at hip_h, straight over the root, whatever the lean
	position.y = hip_h - _hip_y * cos(lean)
	position.z = _hip_y * sin(lean)
	var s := sin(phase)
	var pull := minf(1.0, delta * 14.0)
	for side: int in [-1, 1]:
		var leg: Node3D = leg_l if side < 0 else leg_r
		# Upright the legs alternate; down on all fours both drive together, like a dog's hind legs
		var t := s * (float(-side) if crouch < 0.5 else 1.0)
		var world := -back + (t * 0.55 * _swing if moving else 0.0)
		leg.rotation.x = lerpf(leg.rotation.x, world + lean, pull)
		# The knee folds as the leg comes forward and snaps straight as it drives back
		var fold := maxf(0.0, cos(phase) * (float(-side) if crouch < 0.5 else 1.0)) if moving else 0.0
		var shin: Node3D = shin_l if side < 0 else shin_r
		shin.rotation.x = lerpf(shin.rotation.x, -1.15 * fold, pull)
	# Where the hands meet the floor: the angle that puts them on it from the shoulders
	var sh := hip_h + (_shoulder_y - _hip_y) * cos(lean)
	var plant := acos(clampf(sh / maxf(0.1, _arm_len + 0.08), 0.0, 1.0)) * crouch
	for side: String in ["left", "right"]:
		var a: Node3D = arm_l if side == "left" else arm_r
		var t := -s if crouch < 0.5 and side == "left" else s
		var gait := (t * 0.6 if moving else 0.0)
		var world := lerpf(plant + gait, 1.5, reach)  # 1.5: claws thrown out level in front
		a.rotation.x = lerpf(a.rotation.x, world + lean, pull)
		a.rotation.z = (-0.05 if side == "left" else 0.05) * (1.0 + reach * 3.0)
		# And the elbow, as the hand comes off the floor to be thrown forward again
		var up := maxf(0.0, cos(phase) * (-1.0 if crouch < 0.5 and side == "left" else 1.0)) if moving else 0.0
		var fore: Node3D = fore_l if side == "left" else fore_r
		fore.rotation.x = lerpf(fore.rotation.x, 0.7 * up * (1.0 - reach), pull)


## The Keeper's walk: slow, heavy, the keys swinging out in front.
func lumber(phase: float, moving: bool, raised: float, delta: float) -> void:
	animate(phase, moving, false, delta)
	# A heavy sway from side to side as each foot comes down
	rotation.z = sin(phase) * 0.05 if moving else lerpf(rotation.z, 0.0, delta * 4.0)
	# Raising the key ring over his head to bring it down on you
	var k := clampf(raised, 0.0, 1.0)
	arm_r.rotation.x = lerpf(arm_r.rotation.x, 2.7, k)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, 1.1, k)

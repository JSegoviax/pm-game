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
	beast_gait()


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


# ---------------------------------------------------------------- the Tireless, on all fours

## It moves with an animal's clips, fitted to its long arms and its own legs (tools/anim/bake_clips.gd
## "beast"): a gallop, a bow before it springs, the spring itself.
func beast_gait() -> void:
	gait = {"idle": "beast_idle", "walk": "beast_sneak", "run": "beast_run", "back": "beast_walk", "stretch": 1.15}
	free_hands = true


## Drops flat, `seconds` from now, and stays there: about to leap.
func drop_flat(seconds: float) -> void:
	play("beast_bow", {"land": [1.25, maxf(0.05, seconds)], "speed": 0.5, "to": 2.3, "hold": true, "fade": 0.06})


## Off the floor, stretched right out, until land_from_leap().
func spring() -> void:
	play("beast_run", {"from": 0.0, "to": 0.02, "hold": true, "fade": 0.09})


## Down again out of a leap: on its feet, or (`missed`) skidding, and shaking its head clear.
func land_from_leap(missed: bool) -> void:
	if missed:
		play("beast_shake", {"from": 0.3, "to": 2.2, "speed": 1.5, "fade": 0.14, "out": 0.3})
	else:
		stop(0.18)


## One long arm thrown out over the head and down, landing `seconds` from now. From the left if `mirror`.
func slash(seconds: float, mirror := false) -> void:
	play("zombie_scratch", {"parts": "arms", "land": [CLIPS.mark("zombie_scratch", "hit"), maxf(0.05, seconds)],
		"to": 1.0, "speed": 1.4, "mirror": mirror, "fade": 0.08, "out": 0.25})


# ---------------------------------------------------------------- the Keeper

## The Keeper's walk: slow, heavy, the keys swinging out in front, a sway as each foot comes down.
func lumber(phase: float, moving: bool, delta: float) -> void:
	animate(phase, moving, false, delta)
	rotation.z = lerpf(rotation.z, sin(phase) * 0.04 if moving else 0.0, minf(1.0, delta * 8.0))


## The ring of keys up over his head and down, landing `seconds` from now. Both hands on it, and
## all of him behind it; the ring stays on the floor in front of him while he gets it up again.
func bring_down(seconds: float, after := 1.0) -> void:
	play("slam_two", {"land": [CLIPS.mark("slam_two", "hit"), maxf(0.1, seconds)], "speed": after, "free": true, "fade": 0.2, "out": 0.5})


# ---------------------------------------------------------------- the Stringer, turned

const SLICKER := Color(0.56, 0.43, 0.10)      # it was brighter when he came in
const DROWNED := Color(0.55, 0.61, 0.56)

## The Stringer (stringer_boss.gd): what the bath made of the Gazette's man. The slicker has split
## down the front and gone on being worn. He had his camera up to his eye when they put him under,
## and he has grown round it: under the hood there's the flash pan, and no face. One arm has run on
## like something poured; the other is all sleeve, swollen to a club with what he soaked up.
func build_stringer() -> void:
	kind = "stringer"
	var skin := DROWNED
	look = {"skin": skin, "hair": "bald", "turned": true}
	_begin(1.30, 1.16)
	_swing = 0.8
	_legs(Color(0.12, 0.12, 0.14), Color(0.07, 0.06, 0.05))
	_torso(skin, Color(0.12, 0.12, 0.14))
	# The coat, open from the collar down: the paint of it leaves the drowned chest showing
	_shell(SLICKER, 0.045)
	var R := R_TORSO
	var low := _torso_row(_hip_y - 0.02)
	for y in range(0, low):
		var k := float(y) / float(low)
		var wide := int(round(lerpf(2.0, 9.0, sin(k * PI) * 0.8 + k * 0.35)))
		var jag := (y * 7) % 3 - 1
		_pr(R, 32 - wide + jag, y, 31 + wide - jag, y, skin.darkened(0.10 + 0.05 * (y % 2)))
		_pp(R, 31 - wide + jag, y, SLICKER.darkened(0.55))
		_pp(R, 32 + wide - jag, y, SLICKER.darkened(0.55))
		if y % 5 == 2 and y > 6:      # ribs, and between them the tonic, still lit
			_pr(R, 33 - wide, y, 30 + wide, y, skin.darkened(0.38))
		if y % 5 == 4 and y > 8:
			_pr(R, 30, y, 33, y, VEIN.lightened(0.25))
	for x in [26, 37, 29]:
		for y in range(5, low):
			_pp(R, x + (1 if y % 6 > 2 else 0), y, VEIN, 0.7)
	_skirt(SLICKER, 0.50 * _h, 1.55)
	var S := R_SKIRT
	for x in range(26, 38):          # open below, too, and torn up from the hem
		for y in range(0, S.size.y):
			_pp(S, x, y, Color(0.09, 0.09, 0.10))
	for x in 64:
		var tear := int(6 + 7 * absf(sin(x * 1.7)) + 5 * absf(sin(x * 0.61)))
		for y in range(S.size.y - tear, S.size.y):
			_pp(S, x, y, SLICKER.darkened(0.62), 0.85)
	# The badge, still pinned to what's left of the lapel
	_patch(-0.145, _shoulder_y - 0.20, 0.075, 0.055, Color(0.92, 0.90, 0.82))
	_patch(-0.145, _shoulder_y - 0.19, 0.055, 0.012, Color(0.62, 0.10, 0.08))
	_stringer_arms(skin)
	for r: Rect2i in [R_TORSO, R_SKIRT, R_ARM]:
		_run_down(r)
	_stringer_head(skin)
	_head_skin = skin
	_finish()
	_stringer_eye()
	_stringer_lids()


## Black mould and the bath's own green, run down the cloth in streaks.
func _run_down(r: Rect2i) -> void:
	for x in r.size.x:
		var n := absf(sin(x * 2.399 + r.position.y))
		if n < 0.45:
			continue
		var from := int(fposmod(x * 7.31, float(r.size.y) * 0.7))
		var to := mini(r.size.y - 1, from + int(6 + n * 22.0))
		for y in range(from, to):
			_pp(r, x, y, Color(0.07, 0.08, 0.04) if x % 3 != 0 else Color(0.10, 0.20, 0.07), 0.55 * (1.0 - float(y - from) / float(to - from) * 0.6))


## The left is the club, the right the long one (his right: the side the picture sees on the left).
func _stringer_arms(skin: Color) -> void:
	_cloth(R_ARM, SLICKER, 51, 0.05)
	_shade(R_ARM, 0, 0, 2, 47, 0.14)
	_shade(R_ARM, 29, 0, 31, 47, 0.14)
	for y in [9, 17, 26, 34, 41]:
		_shade(R_ARM, 0, y, 31, y, 0.16)
		_shade(R_ARM, 0, y + 1, 31, y + 1, -0.08)
	_cloth(R_HAND, skin, 53, 0.03)
	var el := _elbow()
	# The club: the sleeve full of water, tied off by its own cuff, and what's left of the hand
	var o: Vector3 = _pivot("arm_l")
	var b := B_ARM_L
	var club := [
		_ring(0.05, 0.05, 0.06, 0.06, 0.0, [b, 1.0], 0.0),
		_ring(-0.03, 0.095, 0.10, 0.10, 0.0, [b, 1.0]),
		_ring(el * 0.6, 0.085, 0.09, 0.09, 0.0, [b, 1.0]),
		_ring(el, 0.10, 0.11, 0.10, 0.0, [b, 0.5, b + 1, 0.5]),
		_ring(el * 1.5, 0.145, 0.155, 0.15, -0.01, [b + 1, 1.0]),
		_ring(el * 1.95, 0.165, 0.175, 0.17, -0.015, [b + 1, 1.0]),
		_ring(el * 2.25, 0.105, 0.11, 0.11, -0.01, [b + 1, 1.0], 1.0),
	]
	_set_v(club)
	_tube("arm_l", o, club, 9, R_ARM, Color.WHITE, 3, 0.9)
	_force_bone = b + 1
	for k in 4:
		_box("arm_l", Vector3(-0.055 + k * 0.036, el * 2.33, -0.03 + 0.02 * (k % 2)), Vector3(0.030, 0.12, 0.034), skin.darkened(0.12), Vector2(0.6, 0.6))
	_force_bone = -1
	# The long one: out of the sleeve at the elbow, bare from there, and a second elbow below it
	o = _pivot("arm_r")
	b = B_ARM_R
	var sleeve := [
		_ring(0.05, 0.045, 0.055, 0.055, 0.0, [b, 1.0], 0.0),
		_ring(-0.03, 0.078, 0.08, 0.08, 0.0, [b, 1.0]),
		_ring(el * 0.7, 0.066, 0.07, 0.07, 0.0, [b, 1.0]),
		_ring(el * 1.02, 0.088, 0.09, 0.09, 0.0, [b, 0.5, b + 1, 0.5], 1.0),
	]
	_set_v(sleeve)
	_tube("arm_r", o, sleeve, 8, R_ARM, Color.WHITE, 3, 0.9)
	var bare := [
		_ring(el * 0.95, 0.044, 0.046, 0.046, 0.0, [b + 1, 1.0], 0.0),
		_ring(el * 1.6, 0.036, 0.040, 0.040, 0.0, [b + 1, 1.0]),
		_ring(el * 1.75, 0.056, 0.058, 0.064, 0.0, [b + 1, 1.0]),
		_ring(el * 1.9, 0.038, 0.040, 0.040, 0.0, [b + 1, 1.0]),
		_ring(el * 2.7, 0.034, 0.036, 0.036, -0.01, [b + 1, 1.0], 1.0),
	]
	_set_v(bare)
	_tube("arm_r", o, bare, 7, R_WHITE, skin, 3, 0.9)
	_force_bone = b + 1
	_box("arm_r", Vector3(0, el * 2.78, -0.015), Vector3(0.085, 0.09, 0.05), skin.darkened(0.05))
	for k in 5:      # fingers as long as pencils, black at the ends from a thousand typed pages
		var x := -0.044 + k * 0.022
		_box("arm_r", Vector3(x, el * 2.78 - 0.13, -0.02), Vector3(0.020, 0.22, 0.022), skin, Vector2(0.8, 0.8), Vector2(x * 0.4, -0.02))
		_box("arm_r", Vector3(x * 1.35, el * 2.78 - 0.30, -0.035), Vector3(0.017, 0.14, 0.018), Color(0.07, 0.07, 0.08), Vector2(0.5, 0.5), Vector2(0, -0.012))
	_force_bone = -1


const LID := 0.066               # wider than the glass, so nothing shows round it
const LID_MEET := 0.62           # how far down the upper one comes: an eyelid does most of it
var _lens := Vector3.ZERO        # the front of his glass eye, standing
var _lids: Array[MeshInstance3D] = []
var _lid_t: Tween


## The glass itself, round, with a ring of steel, a dark eye in it and a light on that. One mesh.
func _stringer_eye() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steel := Color(0.36, 0.39, 0.40)
	# Rings from the outside in: how wide, how far out in front, and what colour
	var rings := [[0.054, 0.000, steel.darkened(0.4)], [0.050, 0.014, steel], [0.040, 0.014, steel.lightened(0.12)], [0.032, 0.004, steel.darkened(0.6)],
		[0.032, 0.004, Color(0.20, 0.33, 0.34)], [0.015, 0.008, Color(0.09, 0.16, 0.18)], [0.015, 0.008, Color(0.01, 0.01, 0.015)], [0.0, 0.009, Color(0.01, 0.01, 0.015)]]
	var n := 12
	for k in rings.size() - 1:
		var a: Array = rings[k]
		var b: Array = rings[k + 1]
		if a[0] == b[0]:
			continue
		for i in n:
			var u := TAU * i / n
			var v := TAU * (i + 1) / n
			var p := [Vector3(cos(u) * a[0], sin(u) * a[0], -a[1]), Vector3(cos(v) * a[0], sin(v) * a[0], -a[1]),
				Vector3(cos(v) * b[0], sin(v) * b[0], -b[1]), Vector3(cos(u) * b[0], sin(u) * b[0], -b[1])]
			var face: Vector3 = (p[1] - p[0]).cross(p[3] - p[0])
			if face.length() < 0.0000001:
				continue
			face = face.normalized() * (-1.0 if face.z > 0.0 else 1.0)
			for q: Array in [[0, a[2]], [1, a[2]], [2, b[2]], [0, a[2]], [2, b[2]], [3, b[2]]]:
				st.set_normal(face)
				st.set_color(q[1])
				st.add_vertex(p[q[0]])
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_normal(Vector3(0, 0, -1))
		st.set_color(Color(0.85, 0.95, 0.90))
		st.add_vertex(Vector3(-0.022 + q.x * 0.010, 0.010 + q.y * 0.010, -0.0105))
	var eye := MeshInstance3D.new()
	eye.name = "Eye"
	eye.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.4
	eye.material_override = m
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wear_on_head(eye, _lens)


## The two leaves of the shutter, over the glass. Out of sight while it's open, so they cost nothing.
func _stringer_lids() -> void:
	for i in 2:
		var h := LID * (LID_MEET if i == 0 else 1.0 - LID_MEET)
		var pivot := Node3D.new()
		wear_on_head(pivot, _lens + Vector3(0, LID * 0.5 * (1.0 if i == 0 else -1.0), -0.0125))
		var lid := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(LID, h, 0.003)
		lid.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.50, 0.53, 0.50) if i == 0 else Color(0.40, 0.43, 0.41)
		m.roughness = 0.55
		m.metallic = 0.2
		lid.material_override = m
		lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lid.position.y = -h * 0.5 * (1.0 if i == 0 else -1.0)
		pivot.add_child(lid)
		pivot.scale.y = 0.02      # a hair of it from the start, so a browser has what it needs before he blinks
		_lids.append(lid)


## 0 open, 1 shut.
func lids(k: float) -> void:
	for lid in _lids:
		var pivot := lid.get_parent() as Node3D
		pivot.visible = k > 0.02
		pivot.scale.y = clampf(k, 0.02, 1.0)


## The shutter goes down over the glass and up again, the way an eyelid does: down faster than up.
## `seconds` for the whole of it.
func blink(seconds := 0.36) -> void:
	open_eye()
	_lid_t = create_tween()
	_lid_t.tween_method(lids, 0.0, 1.0, seconds * 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_lid_t.tween_interval(seconds * 0.24)
	_lid_t.tween_method(lids, 1.0, 0.0, seconds * 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func open_eye() -> void:
	if _lid_t != null:
		_lid_t.kill()
	lids(0.0)


func lens_point() -> Vector3:
	return head_node.global_transform * (_lens - _rest[B_HEAD])


## The hood up, the press camera where the face was, and the pan of its flash.
func _stringer_head(skin: Color) -> void:
	_head += Vector3(0, -0.05, -0.13)
	_head_and_face(skin, skin.darkened(0.3), true, "none", 0.0, true)
	var hc := _head
	var black := Color(0.07, 0.07, 0.08)
	var steel := Color(0.70, 0.73, 0.74)
	_force_bone = B_HEAD
	# The hood, stretched over it: a peak in front, and the back of it run down into the shoulders
	_box("body", hc + Vector3(0, 0.085, 0.045), Vector3(0.36, 0.30, 0.34), SLICKER, Vector2(0.50, 0.62), Vector2(-0.03, 0.05))
	_box("body", hc + Vector3(0, -0.11, 0.13), Vector3(0.40, 0.28, 0.22), SLICKER.darkened(0.18), Vector2(0.90, 1.0))
	_box("body", hc + Vector3(-0.170, -0.05, -0.12), Vector3(0.030, 0.36, 0.15), SLICKER.darkened(0.10), Vector2(1.0, 0.55), Vector2(0.01, 0.04), Vector3(0, -0.14, 0.04))
	_box("body", hc + Vector3(0.175, -0.10, -0.09), Vector3(0.030, 0.26, 0.10), SLICKER.darkened(0.22), Vector2(1.0, 0.4), Vector2(0, 0.04), Vector3(0, 0.2, -0.08))
	_box("body", hc + Vector3(-0.01, 0.20, -0.12), Vector3(0.33, 0.026, 0.20), SLICKER.darkened(0.05), Vector2(0.7, 0.75), Vector2.ZERO, Vector3(-0.30, 0, 0.06))
	_box("body", hc + Vector3(0, 0.02, -0.055), Vector3(0.29, 0.30, 0.02), Color(0.025, 0.025, 0.02))   # the dark in it
	# The camera, sunk in where the eyes were, its one glass eye in front, and the skin run up over it
	_box("body", hc + Vector3(-0.03, 0.02, -0.115), Vector3(0.20, 0.18, 0.12), black)
	_box("body", hc + Vector3(-0.03, 0.02, -0.205), Vector3(0.105, 0.105, 0.09), black.lightened(0.07), Vector2(0.92, 0.92))
	_lens = hc + Vector3(-0.03, 0.02, -0.252)      # (the glass itself is _stringer_eye)
	for q: Array in [[Vector3(-0.115, -0.045, -0.135), 0.5], [Vector3(0.055, -0.060, -0.140), -0.4], [Vector3(-0.105, 0.085, -0.13), 1.1], [Vector3(0.050, 0.10, -0.12), -1.0]]:
		_box("body", hc + q[0], Vector3(0.06, 0.09, 0.09), skin.darkened(0.05), Vector2(0.5, 0.4), Vector2.ZERO, Vector3(0, 0, q[1]))
	# The flash gun up the side of it: the battery tube, and on top the pan, bent, as wide as the head
	_box("body", hc + Vector3(0.125, -0.02, -0.17), Vector3(0.042, 0.30, 0.042), steel.darkened(0.35))
	var c := hc + Vector3(0.150, 0.165, -0.22)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var out := 0.112 if i not in [2, 3] else 0.098      # where it hit something
		_box("body", c + Vector3(cos(a) * out, sin(a) * out, -0.020), Vector3(0.064, 0.034, 0.030), steel.darkened(0.10 + 0.30 * (0.5 - 0.5 * sin(a))), Vector2.ONE, Vector2.ZERO, Vector3(0, 0, a + PI / 2))
	for i in 2:
		_box("body", c + Vector3(0, 0, 0.006), Vector3(0.165, 0.165, 0.012), steel.darkened(0.05), Vector2.ONE, Vector2.ZERO, Vector3(0, 0, PI / 4 * i))
	_box("body", c + Vector3(0, 0, -0.030), Vector3(0.050, 0.058, 0.060), Color(0.98, 0.97, 0.86), Vector2(0.8, 0.8))
	# Under it, the jaw: down on his chest, and what they filled him with running out of it
	_box("body", hc + Vector3(-0.01, -0.160, -0.075), Vector3(0.135, 0.20, 0.09), Color(0.17, 0.02, 0.03), Vector2(1.0, 0.9))
	_box("body", hc + Vector3(-0.01, -0.275, -0.095), Vector3(0.150, 0.045, 0.14), skin.darkened(0.08), Vector2(0.9, 0.9), Vector2.ZERO, Vector3(0.30, 0, 0))
	for k in 6:
		_box("body", hc + Vector3(-0.064 + k * 0.022, -0.240, -0.150), Vector3(0.011, 0.036, 0.010), Color(0.88, 0.85, 0.70))
	_box("body", hc + Vector3(0.02, -0.36, -0.165), Vector3(0.022, 0.18, 0.012), TONIC.darkened(0.1), Vector2(0.6, 1.0))
	_force_bone = -1

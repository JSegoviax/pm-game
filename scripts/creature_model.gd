extends "res://scripts/character_model.gd"
## The two things in P.M. that were never quite people, built the same PS1 way as everyone
## else: flat-shaded, vertex-coloured blocks merged into five meshes on one material.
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
	# Bare, wasted legs, feet black from running on the tile
	_legs(skin.darkened(0.08), Color(0.12, 0.10, 0.08), true)
	for side in [-1, 1]:
		var g := "leg_l" if side < 0 else "leg_r"
		_box(g, Vector3(0.03 * side, -0.30 * _h, -0.072), Vector3(0.008, 0.30 * _h, 0.006), VEIN)
	# Ribs you can count, under skin stretched thin. Only the trial shorts left of what they wore.
	_box("body", Vector3(0, _hip_y + 0.01, 0), Vector3(0.24 * _w, 0.16, 0.16), Color(0.52, 0.56, 0.54))
	var bottom := _hip_y + 0.08
	_box("body", Vector3(0, (bottom + _shoulder_y) * 0.5, 0), Vector3(0.22 * _w, _shoulder_y - bottom, 0.15), skin, Vector2(1.5, 1.2))
	_box("body", Vector3(0, _shoulder_y + 0.01, 0), Vector3(0.36 * _w, 0.05, 0.16), skin, Vector2(0.7, 0.85))
	for i in 5:
		var y := _shoulder_y - 0.09 - i * 0.065
		_box("body", Vector3(0, y, -0.078), Vector3(0.18 * _w, 0.014, 0.008), skin.darkened(0.28))
	# The spine shows, and the ports where the trial fed it, all the way down
	for i in 6:
		var y := _shoulder_y - 0.03 - i * 0.075
		_box("body", Vector3(0, y, 0.078), Vector3(0.03, 0.03, 0.012), skin.darkened(0.2) if i % 2 == 0 else Color(0.55, 0.58, 0.60))
	# Green veins up the chest: the tonic, still running
	for x in [-0.06, 0.05]:
		_box("body", Vector3(x, _shoulder_y - 0.18, -0.079), Vector3(0.01, 0.26, 0.006), VEIN, Vector2.ONE, Vector2.ZERO, Vector3(0, 0, x * 2.0))
	# Its trial number, stencilled on the back: 7
	_box("body", Vector3(0, _shoulder_y - 0.14, 0.079), Vector3(0.08, 0.016, 0.006), Color(0.10, 0.10, 0.10))
	_box("body", Vector3(0.022, _shoulder_y - 0.20, 0.079), Vector3(0.016, 0.11, 0.006), Color(0.10, 0.10, 0.10), Vector2.ONE, Vector2.ZERO, Vector3(0, 0, -0.35))
	# Arms far too long: the hands hang past the knees, and drag on the floor when it runs
	_arm_len = 0.86 * _h
	for side in ["left", "right"]:
		var g := "arm_l" if side == "left" else "arm_r"
		_box(g, Vector3(0, -0.20 * _h, 0), Vector3(0.075, 0.40 * _h, 0.08), skin, Vector2(1.1, 1.1))
		_box(g, Vector3(0, -0.40 * _h, -0.005), Vector3(0.07, 0.06, 0.075), skin.darkened(0.12))
		_box(g, Vector3(0, -0.60 * _h, -0.01), Vector3(0.062, 0.38 * _h, 0.068), skin, Vector2(0.85, 0.85))
		_box(g, Vector3(0, -0.60 * _h, -0.045), Vector3(0.008, 0.30 * _h, 0.006), VEIN)
		_box(g, Vector3(0, -0.80 * _h, -0.015), Vector3(0.08, 0.07, 0.07), skin.darkened(0.05))
		# Three nails, long and yellow, like surgical hooks
		for k in [-1, 0, 1]:
			_box(g, Vector3(k * 0.025, -0.80 * _h - 0.09, -0.03), Vector3(0.012, 0.13, 0.012), Color(0.80, 0.72, 0.42), Vector2(0.4, 0.4), Vector2(0, -0.03))
	# The trial wristband, still on
	_box("arm_l", Vector3(0, -0.74 * _h, -0.015), Vector3(0.075, 0.03, 0.08), Color(0.95, 0.90, 0.35))
	# The head: hairless, the skull too long, the jaw hanging open on too many teeth
	_head += Vector3(0, -0.03, -0.06)
	var hc := _head
	_box("body", Vector3(0, _shoulder_y + 0.05, -0.03), Vector3(0.08, 0.10, 0.09), skin, Vector2.ONE, Vector2.ZERO, Vector3(-0.5, 0, 0))
	_box("body", hc + Vector3(0, 0.05, 0.03), Vector3(0.16, 0.14, 0.24), skin, Vector2(0.85, 0.8))
	_box("body", hc + Vector3(0, -0.05, -0.03), Vector3(0.13, 0.06, 0.16), skin.darkened(0.04))
	_box("body", hc + Vector3(0, -0.11, -0.05), Vector3(0.11, 0.035, 0.13), skin.darkened(0.08), Vector2(1.2, 1.1), Vector2.ZERO, Vector3(0.35, 0, 0))
	var fz := -0.105
	# The mouth, wide open, dark red inside, rows of small teeth
	_box("body", hc + Vector3(0, -0.075, fz - 0.005), Vector3(0.10, 0.05, 0.01), Color(0.30, 0.03, 0.04))
	for row in [-0.056, -0.094]:
		_box("body", hc + Vector3(0, row, fz - 0.010), Vector3(0.09, 0.009, 0.006), Color(0.92, 0.90, 0.78))
	_box("body", hc + Vector3(0.03, -0.12, fz - 0.006), Vector3(0.014, 0.04, 0.006), TONIC)
	# No lids: small round eyes, pale, that never close
	for x in [-0.04, 0.04]:
		_box("body", hc + Vector3(x, 0.025, fz - 0.004), Vector3(0.05, 0.034, 0.01), skin.darkened(0.45))
		_box("body", hc + Vector3(x, 0.025, fz - 0.009), Vector3(0.026, 0.026, 0.008), Color(0.92, 0.95, 0.80))
		_box("body", hc + Vector3(x, 0.025, fz - 0.013), Vector3(0.008, 0.008, 0.004), Color(0.05, 0.05, 0.05))
	_box("body", hc + Vector3(0, -0.01, fz - 0.010), Vector3(0.03, 0.03, 0.02), skin.darkened(0.3))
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


## The Keeper's walk: slow, heavy, the keys swinging out in front.
func lumber(phase: float, moving: bool, raised: float, delta: float) -> void:
	animate(phase, moving, false, delta)
	# A heavy sway from side to side as each foot comes down
	rotation.z = sin(phase) * 0.05 if moving else lerpf(rotation.z, 0.0, delta * 4.0)
	# Raising the key ring over his head to bring it down on you
	var k := clampf(raised, 0.0, 1.0)
	arm_r.rotation.x = lerpf(arm_r.rotation.x, 2.7, k)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, 1.1, k)

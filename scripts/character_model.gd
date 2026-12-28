extends Node3D
## One of the people in P.M., built in code the way a late PS1 model was: a low-poly skin over a
## small skeleton, wrapped in a tiny texture painted here, pixel by pixel.
##
## The body is a handful of lofted tubes (torso, limbs, head, skirt) plus blocks for the hard things
## people wear and carry, skinned to sixteen bones, so knees, elbows, waist and neck bend without
## gaps. Each person has one 128x128 texture of their own (face, cloth, hair, shoes) and one material,
## and is two meshes: the body, and the head from the jaw up (so a shotgun can take it). Two draw
## calls a person.
##
## Outside this file nobody touches the skeleton. Every bone has a plain node (`leg_l`, `shin_l`,
## `arm_r`, `fore_r`, `hips`, `chest`, `head_node`...) that anyone may turn; the model copies them
## onto the bones each frame. animate() walks, runs, stands and turns; floor_pose() takes a body
## down to the floor and back up in stages.
##
## Reporters are dressed from their number: coat, colours, hair, hat, build and the things they carry
## all come from it, so every reporter looks different, and the reporter you meet in Cold Storage
## looks exactly like the one you played the night before.

## Everyone the game can build.
const KINDS := ["reporter", "member", "benefactor", "worshipper", "nurse", "sleeper", "subject",
	"june", "tom", "observer", "choir", "founder", "editor", "staff"]

const SKIN_TONES := [
	Color(0.96, 0.82, 0.70), Color(0.90, 0.72, 0.58), Color(0.80, 0.60, 0.45),
	Color(0.66, 0.46, 0.32), Color(0.50, 0.33, 0.22), Color(0.36, 0.24, 0.16),
]
const HAIR_COLORS := [
	Color(0.07, 0.06, 0.05), Color(0.20, 0.13, 0.08), Color(0.35, 0.22, 0.12),
	Color(0.55, 0.26, 0.12), Color(0.80, 0.66, 0.38), Color(0.55, 0.53, 0.50),
	Color(0.13, 0.10, 0.09),
]
## Reporter coats: [name, colour]. Picked in a cycle, so two reporters in a row never share one.
const COATS := [
	["tan trench coat", Color(0.62, 0.52, 0.36)],
	["navy raincoat", Color(0.14, 0.18, 0.30)],
	["yellow rain slicker", Color(0.80, 0.66, 0.16)],
	["charcoal overcoat", Color(0.20, 0.20, 0.22)],
	["olive field jacket", Color(0.34, 0.36, 0.22)],
	["oxblood coat", Color(0.40, 0.12, 0.12)],
	["brown leather jacket", Color(0.32, 0.20, 0.13)],
	["grey-blue anorak", Color(0.36, 0.44, 0.52)],
	["camel duffel coat", Color(0.70, 0.55, 0.36)],
	["black peacoat", Color(0.08, 0.08, 0.10)],
	["forest green parka", Color(0.14, 0.26, 0.18)],
]
const SHIRTS := [Color(0.86, 0.85, 0.80), Color(0.55, 0.66, 0.78), Color(0.25, 0.25, 0.28),
	Color(0.62, 0.20, 0.18), Color(0.75, 0.72, 0.60), Color(0.32, 0.42, 0.30)]
const TROUSERS := [Color(0.16, 0.16, 0.18), Color(0.13, 0.16, 0.26), Color(0.30, 0.26, 0.20),
	Color(0.52, 0.46, 0.34), Color(0.26, 0.30, 0.38), Color(0.09, 0.09, 0.09)]
const BAGS := [Color(0.36, 0.22, 0.12), Color(0.16, 0.12, 0.10), Color(0.30, 0.32, 0.24),
	Color(0.50, 0.40, 0.26)]
const HAIR_STYLES := ["short", "long", "bob", "ponytail", "curly", "bun", "buzz", "bald", "side part"]
const HATS := ["none", "none", "fedora", "flat cap", "beanie", "none"]

const TONIC := Color(0.35, 0.85, 0.25)
const TURNED_GREY := Color(0.52, 0.56, 0.50)

## The texture every person carries: its size, and where each thing is painted on it.
const ATLAS := 128
const R_TORSO := Rect2i(0, 0, 64, 48)     # shirt or coat, wrapped round the chest (the middle is the front)
const R_SKIRT := Rect2i(0, 48, 64, 40)    # a coat's skirt, a robe, a dress
const R_HAIR := Rect2i(0, 88, 64, 24)
const R_HEAD := Rect2i(64, 0, 64, 40)     # the face in the middle, the back of the head at the edges
const R_LEG := Rect2i(64, 40, 32, 48)
const R_ARM := Rect2i(96, 40, 32, 48)
const R_SHOE := Rect2i(64, 88, 32, 16)
const R_HAND := Rect2i(96, 88, 16, 16)
const R_PAPER := Rect2i(112, 88, 16, 16)
const R_BAG := Rect2i(64, 104, 32, 16)
const R_WHITE := Rect2i(120, 120, 8, 8)   # plain white: blocks coloured by their vertices alone

## The bones, in the order they are made.
const B_HIPS := 0
const B_CHEST := 1
const B_HEAD := 2
const B_ARM_L := 3
const B_FORE_L := 4
const B_ARM_R := 5
const B_FORE_R := 6
const B_LEG_L := 7
const B_SHIN_L := 8
const B_FOOT_L := 9
const B_LEG_R := 10
const B_SHIN_R := 11
const B_FOOT_R := 12
const B_HAND_L := 13
const B_HAND_R := 14
const BONES := 15     # what a clip moves
const B_JAW := 15     # and one more no clip knows about: the chin (scripts/face.gd)

const CLIPS := preload("res://scripts/anim_clips.gd")
const FACE := preload("res://scripts/face.gd")
## The clips a body gets about with (scripts/anim_clips.gd). "stretch": how much longer its
## stride is taken to be than the clip's own, so a brisk walk doesn't turn into a scurry.
const GAIT := {"idle": "idle", "walk": "walk", "run": "run", "back": "walk_back", "stretch": 1.2}

var kind := ""
var jointed := false   # kept for whoever sets it: everybody bends at the knees and elbows now
## Whether this person breathes and shifts their weight standing still. Only the reporter you play
## does: a body that never stops moving makes its room's shadowed light redraw every frame (about
## 100 more draw calls a frame on the Deck), and at 320x240 a breath is less than a pixel.
var idle_life := false
var look := {}
var char_material: StandardMaterial3D
var char_texture: ImageTexture
## A node for every bone. Turn these; the skin follows.
var hips: Node3D
var chest: Node3D
var head_node: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var fore_l: Node3D   # forearm and hand, from the elbow
var fore_r: Node3D
var shin_l: Node3D   # shin, from the knee
var shin_r: Node3D
var foot_l: Node3D   # shoe, from the ankle
var foot_r: Node3D
var jaw: Node3D
## The mouth, the eyelids and the brows (scripts/face.gd). Null for a body with no painted face.
var face: FACE

var _parts := {}     # mesh name -> its triangles so far (see _part)
var _bent := {}      # arms that hold something in front of the body stay bent
var _bent_rot := {}  # ... and how their forearm is turned to hold it
var _unbend := {}    # ... and the way back from that pose to the arm hanging straight
var _swing := 1.0    # how far the legs swing (long robes swing less)
var _reach := 0.0    # 0 arms down, 1 arms out in front
var _go := 0.0       # 0 standing, 1 in full stride
var _clock := 0.0
var _turn := 0.0     # how fast the body is being turned, -1 to 1
var _last_yaw := 0.0
var _has_yaw := false
var _quirk := 0.0    # this person's own offset, so a crowd doesn't breathe in step
var _posed := false  # a floor pose holds the body; animate() keeps off
var _hand_drop := 0.0       # (_clear_floor) elbow to the end of the hand, and ankle to the sole
var _sole_drop := 0.0
var _down := 0.0            # (floor_pose) 0 with the hips at standing height .. 1 flat on the floor
var _prone_fix := INF       # (floor_pose) how far to lift the body lying flat so it rests on the floor
var _floor_cache := {}
var _h := 1.0
var _w := 1.0
var _hip_y := 0.9
var _shoulder_y := 1.4
var _head := Vector3.ZERO
var _shell_pad := 0.0
var _shell_col := Color(0, 0, 0, 0)
var _skirt_top := -1.0
var _skirt_hem := 0.0
var _skirt_flare := 1.0
var _torso_done := false
var _v_low := -1     # where the V of a coat's neck ends, in rows of the torso's cloth
var _v_half := 0
var _head_skin := Color.WHITE
var _face_args: Array = []   # skin, brows, turned, half the grin: for the face once it's painted
var _split_head := true   # the head (from the jaw up) is a mesh of its own, so a shotgun can take it
var _img: Image
var _rig: Skeleton3D
var _skin: Skin
var _nodes: Array[Node3D] = []
var _rest: Array[Vector3] = []     # where each bone sits, standing, in the model's space
var _sent_p: Array[Vector3] = []
var _sent_q: Array[Quaternion] = []
var _force_bone := -1
var _box_rect := R_WHITE
var _held_item := false
var _target := ""

## Which clips this body idles, walks, runs and backs away with (see GAIT). Anyone may swap it:
## the Kept shamble, the Keeper lumbers.
var gait: Dictionary = GAIT.duplicate()
var backing := false     # walking backwards: whoever carries the body says so
## A clip the body holds in place of its idle and its walk, like a weapon raised. "" for none.
var stance := ""
## Standing still with idle_life off, the body holds one frame of its idle. With this above 0 it
## moves on that many times a second instead (the way the PS1's people did), which costs a room's
## shadows that many redraws a second, not sixty.
var idle_fps := 0.0
var free_hands := false  # an arm that holds something in front (the notebook) is let go: a weapon is out
var hand_l: Node3D
var hand_r: Node3D
var _pose: Array[Quaternion] = []    # this frame's pose, bone by bone
var _mix: Array[Quaternion] = []     # a second pose, for blending
var _from: Array[Quaternion] = []    # the pose a change of clip fades out of
var _from_hip := Vector3.ZERO
var _fade := 1.0                     # 0 just changed .. 1 all the new clip
var _fade_time := 0.15
var _source := ""                    # what chose the pose last frame: a change starts a fade
var _act := {}                       # the clip playing once over everything else ({} for none)
var _still := false                  # standing with nothing changing: animate() has nothing to do
var _held: Node3D                    # something in the right hand (hold_item)
var _held_grip := Transform3D.IDENTITY
var _fall_mix := 0.0                 # (floor_pose) how much of the pose it fell out of is left


# ---------------------------------------------------------------- looks

## The look of reporter number `n`. The same number always gives the same reporter.
static func reporter_look(n: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("pm-reporter:%d" % n)
	var coat_i := posmod(3 + n * 4, COATS.size())   # 4 and 11 share nothing: a full cycle
	var style := posmod(n * 5 + r.randi_range(0, 1), HAIR_STYLES.size())
	var look := {
		"number": n,
		"coat": COATS[coat_i][0],
		"coat_color": COATS[coat_i][1],
		"long_coat": coat_i in [0, 1, 2, 3, 5, 8],
		"belt": coat_i in [0, 5],
		"hood": coat_i in [2, 7, 10],
		"skin": SKIN_TONES[r.randi_range(0, SKIN_TONES.size() - 1)],
		"hair": HAIR_STYLES[style],
		"hair_color": HAIR_COLORS[r.randi_range(0, HAIR_COLORS.size() - 1)],
		"shirt": SHIRTS[r.randi_range(0, SHIRTS.size() - 1)],
		"tie": r.randf() < 0.35,
		"trousers": TROUSERS[r.randi_range(0, TROUSERS.size() - 1)],
		"shoes": [Color(0.10, 0.08, 0.07), Color(0.30, 0.18, 0.10), Color(0.75, 0.73, 0.70)][r.randi_range(0, 2)],
		"bag": BAGS[r.randi_range(0, BAGS.size() - 1)],
		"bag_side": "left" if r.randf() < 0.5 else "right",
		"hat": HATS[r.randi_range(0, HATS.size() - 1)],
		"hat_color": [Color(0.22, 0.18, 0.14), Color(0.12, 0.12, 0.14), Color(0.45, 0.12, 0.12), Color(0.40, 0.38, 0.34)][r.randi_range(0, 3)],
		"glasses": r.randf() < 0.35,
		"scarf": r.randf() < 0.3,
		"scarf_color": [Color(0.60, 0.15, 0.12), Color(0.80, 0.75, 0.60), Color(0.20, 0.30, 0.45), Color(0.30, 0.45, 0.30)][r.randi_range(0, 3)],
		"camera": r.randf() < 0.3,
		"facial_hair": ["none", "none", "none", "stubble", "mustache", "beard"][r.randi_range(0, 5)],
		"height": r.randf_range(0.93, 1.07),
		"width": r.randf_range(0.90, 1.14),
	}
	if look.hair in ["long", "ponytail", "bun", "bob"]:
		look.facial_hair = "none" if r.randf() < 0.8 else look.facial_hair
	# A hat hides most hairstyles: keep it off the ones you'd want to see
	if look.hat != "none" and look.hair in ["ponytail", "bun", "curly"]:
		look.hat = "none"
	return look


## What sets two reporters apart, as one string (used by the tests).
static func signature(l: Dictionary) -> String:
	return "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%.2f|%.2f" % [l.coat, l.hair, l.hair_color.to_html(false),
		l.skin.to_html(false), l.hat, l.glasses, l.scarf, l.camera, l.facial_hair,
		l.trousers.to_html(false), l.height, l.width]


# ---------------------------------------------------------------- building

## Builds the reporter with number `n`. `turned`: one who came before you and took the tonic.
func build_reporter(n: int, turned := false, wearing := {}) -> void:
	look = reporter_look(n)
	look.merge(wearing, true)   # someone who isn't one of the numbered ones (stringer.gd)
	look.turned = turned
	kind = "reporter"
	_begin(look.height, look.width)
	var coat: Color = look.coat_color
	if turned:
		coat = coat.darkened(0.25)   # soaked through
	var skin: Color = look.skin
	_legs(look.trousers, look.shoes)
	_torso(look.shirt, look.trousers)
	# The coat: body, sleeves, skirt, lapels and the dark line where it closes
	_shell(coat, 0.015)
	var hem := 0.50 * _h if look.long_coat else _hip_y - 0.10
	_skirt(coat, hem, 1.18)
	_front_strip(look.shirt, _shoulder_y - 0.16, 0.07)
	if look.tie:
		_front_strip(Color(0.45, 0.10, 0.10) if look.shirt.v > 0.5 else Color(0.70, 0.66, 0.55), _shoulder_y - 0.24, 0.025, -0.004)
	_lapels(coat.lightened(0.12))
	_skirt_panel(0.0, 0.012, hem + 0.01, _hip_y + 0.1, coat.darkened(0.45))
	if look.belt:
		_belt(coat.darkened(0.3), _hip_y + 0.12)
	if look.hood:
		_hood_down(coat)
	_bent["right"] = true   # the notebook arm: set before the arms are built, so its forearm points forward
	_arms(coat, skin, true)
	# Press badge on the left lapel
	_box("body", Vector3(-0.10 * _w, _shoulder_y - 0.13, _surface_z(_shoulder_y - 0.13) - 0.008), Vector3(0.05, 0.035, 0.01), Color(0.94, 0.94, 0.88))
	_head_and_face(skin, look.hair_color, turned, look.facial_hair)
	_hair(look.hair, look.hair_color)
	if look.glasses:
		_glasses(Color(0.06, 0.06, 0.06))
	_hat(look.hat, look.hat_color)
	if look.scarf:
		_scarf(look.scarf_color)
	if look.get("bandana", false):
		_bandana(0.022 if look.hair == "curly" else 0.0)
	if look.get("plate", false):
		_plate(0.015)
	_satchel(look.bag, look.bag_side)
	if look.camera:
		_camera()
	# The notebook, held up in front: you can always tell which way the reporter faces. It is a
	# mesh of its own, so it can be put away when a weapon is in that hand (show_part).
	_target = "book"
	_hand_item("right", Vector3(0.13, 0.17, 0.025), Color(0.88, 0.85, 0.72))
	_hand_item("right", Vector3(0.012, 0.15, 0.01), Color(0.10, 0.10, 0.12), Vector3(0.06, 0.02, -0.02))  # pencil
	_target = ""
	_finish()


## Builds the body over again (something put on or taken off) in the middle of a night: the new
## meshes are drawn by the same rooms' cameras and lamps as the old ones.
func rebuild(build: Callable) -> void:
	var was := {}
	for n in ["Mesh", "Head", "Book"]:
		if has_node(n):
			was[n] = (get_node(n) as VisualInstance3D).layers
	build.call()
	for n: String in was:
		if has_node(n):
			(get_node(n) as VisualInstance3D).layers = was[n]


## Builds one of the compound's people. `seed_text` keeps the same resident looking the same every
## night; `she` picks from longer hairstyles.
func build_kind(what: String, seed_text := "", she := false) -> void:
	kind = what
	var r := RandomNumberGenerator.new()
	r.seed = hash("pm-look:%s:%s" % [what, seed_text])
	var skin: Color = SKIN_TONES[r.randi_range(0, SKIN_TONES.size() - 1)]
	var hair_c: Color = HAIR_COLORS[r.randi_range(0, HAIR_COLORS.size() - 1)]
	var hair: String = (["long", "bob", "bun", "ponytail"] if she else ["short", "side part", "buzz", "curly", "short"])[r.randi_range(0, 3)]
	var h := r.randf_range(0.95, 1.04)
	var w := r.randf_range(0.92, 1.10) * (0.94 if she else 1.0)
	var turned := true
	look = {"skin": skin, "hair": hair, "hair_color": hair_c, "turned": turned}
	match what:
		"member":
			_begin(h, w)
			var robe := Color(0.72, 0.70, 0.64).lerp(Color(0.66, 0.62, 0.52), r.randf())
			_swing = 0.55
			_legs(Color(0.62, 0.58, 0.50), Color(0.40, 0.28, 0.16))
			_torso(robe, robe)
			_skirt(robe, 0.12 * h, 1.25)
			_hem(robe.darkened(0.4), 0.12 * h, 1.25)
			_belt(Color(0.55, 0.45, 0.28), _hip_y + 0.10, 0.025)
			_sigil(Color(0.55, 0.06, 0.06))
			_hood_down(robe)
			_arms(robe, skin, false, 1.25)
			_head_and_face(skin, hair_c, turned, "stubble" if r.randf() < 0.3 else "none")
			_hair(hair, hair_c)
		"benefactor":
			_begin(h, w * 1.05)
			var suit := Color(0.12, 0.11, 0.14)
			skin = SKIN_TONES[r.randi_range(0, 2)]
			turned = false   # kept lucid
			_legs(suit, Color(0.04, 0.04, 0.04))
			_torso(Color(0.92, 0.92, 0.90), suit)
			_shell(suit, 0.015)
			_skirt(suit, _hip_y - 0.10, 1.05)
			_front_strip(Color(0.92, 0.92, 0.90), _shoulder_y - 0.18, 0.07)
			_front_strip(Color(0.42, 0.06, 0.10), _shoulder_y - 0.26, 0.028, -0.004)
			_lapels(suit.lightened(0.08))
			_arms(suit, skin, false)
			# The gold pin of the inner circle, and a white pocket square
			_box("body", Vector3(0.12 * _w, _shoulder_y - 0.12, _surface_z(_shoulder_y - 0.12) - 0.012), Vector3(0.05, 0.05, 0.02), Color(1.0, 0.82, 0.30))
			_box("body", Vector3(-0.12 * _w, _shoulder_y - 0.16, _surface_z(_shoulder_y - 0.16) - 0.008), Vector3(0.06, 0.03, 0.01), Color(0.95, 0.95, 0.95))
			_head_and_face(skin, Color(0.75, 0.74, 0.72), false, "none")
			_hair("slick", Color(0.78, 0.77, 0.74))
		"worshipper":
			_begin(h, w)
			var red := Color(0.55, 0.12, 0.10)
			_swing = 0.5
			_legs(red.darkened(0.3), Color(0.15, 0.10, 0.08))
			_torso(red, red)
			_skirt(red, 0.10 * h, 1.3)
			_hem(Color(0.85, 0.72, 0.35), 0.10 * h, 1.3)
			# The white stole hanging from the shoulders
			for x in [-0.075, 0.075]:
				var top := _shoulder_y + 0.02
				_box("body", Vector3(x * _w, (top + _hip_y + 0.1) * 0.5, _surface_z(_hip_y + 0.3) - 0.008), Vector3(0.05, top - _hip_y - 0.1, 0.012), Color(0.92, 0.90, 0.84), Vector2(1.0, 1.0), Vector2(0, -0.012))
				_skirt_panel(x * _w, 0.05, 0.42 * _h, _hip_y + 0.1, Color(0.92, 0.90, 0.84))
			_sigil(Color(0.90, 0.75, 0.30))
			_hood_down(red)
			_arms(red, skin, false, 1.3)
			_head_and_face(skin, hair_c, turned, "none")
			_hair(hair, hair_c)
		"nurse":
			_begin(h, w)
			var white := Color(0.82, 0.84, 0.86)
			_legs(Color(0.88, 0.86, 0.82), Color(0.90, 0.90, 0.88))   # white stockings and shoes
			_torso(white, white)
			_skirt(white, 0.47 * h, 1.15)
			# The apron, with a tonic stain
			_skirt_panel(0.0, 0.22 * _w, 0.52 * _h, _hip_y + 0.1, Color(0.96, 0.96, 0.95))
			_skirt_panel(0.05, 0.07, _hip_y - 0.12, _hip_y - 0.06, TONIC.darkened(0.3), 0.004)
			_belt(Color(0.30, 0.32, 0.40), _hip_y + 0.12, 0.03)
			_arms(white, skin, false)
			_head_and_face(skin, hair_c, turned, "none")
			_hair("bun" if r.randf() < 0.6 else hair, hair_c)
			# The cap, with Perennial's green cross
			_box("body", _head + Vector3(0, 0.165, -0.025), Vector3(0.19, 0.075, 0.14), Color(0.97, 0.97, 0.97), Vector2(0.85, 0.8))
			_box("body", _head + Vector3(0, 0.168, -0.098), Vector3(0.05, 0.016, 0.01), TONIC.darkened(0.2))
			_box("body", _head + Vector3(0, 0.168, -0.099), Vector3(0.016, 0.05, 0.01), TONIC.darkened(0.2))
			# A full syringe, ready
			_bent["right"] = true
			_hand_item("right", Vector3(0.025, 0.025, 0.16), Color(0.85, 0.90, 0.88))
			_hand_item("right", Vector3(0.018, 0.018, 0.10), TONIC, Vector3(0, 0, -0.01))
			_hand_item("right", Vector3(0.006, 0.006, 0.08), Color(0.75, 0.75, 0.78), Vector3(0, 0, -0.12))
		"sleeper":
			_begin(h, w)
			var pj: Color = [Color(0.55, 0.58, 0.62), Color(0.62, 0.56, 0.48), Color(0.45, 0.52, 0.50)][r.randi_range(0, 2)]
			_legs(pj, skin.darkened(0.1))   # barefoot
			_torso(pj, pj)
			_collar(pj.darkened(0.35))
			# Buttons down the pyjama top
			for i in 4:
				var y := _shoulder_y - 0.08 - i * 0.1
				_box("body", Vector3(0, y, _surface_z(y) - 0.008), Vector3(0.02, 0.02, 0.01), pj.darkened(0.5))
			_arms(pj, skin, false)
			_head_and_face(skin, hair_c, turned, "stubble" if not she and r.randf() < 0.5 else "none")
			_hair("curly" if hair in ["short", "side part"] else hair, hair_c)   # slept on
		"subject":
			_begin(h, w * 0.95)
			var gown := Color(0.70, 0.80, 0.86)
			skin = skin.lerp(Color(0.85, 0.85, 0.82), 0.3)
			_legs(skin, skin.darkened(0.15), true)   # bare legs, bare feet
			_torso(gown, gown)
			_skirt(gown, 0.55 * h, 1.1)
			# The gown's ties, a wristband and the dressing where the drip went in
			_box("body", Vector3(0, _shoulder_y - 0.02, _surface_z(_shoulder_y) - 0.008), Vector3(0.14 * _w, 0.03, 0.01), gown.darkened(0.3))
			_arms(gown, skin, false, 1.0, true)
			_box("arm_l", Vector3(0, -0.40 * _h, 0), Vector3(0.10, 0.07, 0.105), Color(0.95, 0.95, 0.92))
			_box("arm_r", Vector3(0, -0.56 * _h, 0), Vector3(0.095, 0.03, 0.10), Color(0.95, 0.90, 0.35))
			_head_and_face(skin, hair_c, turned, "none")
			_hair("buzz" if r.randf() < 0.7 else "bald", hair_c.lerp(Color(0.5, 0.5, 0.5), 0.3))
		"june", "tom":
			# The two on Trial Nine's chart with names. June Hadley, Subject 13, still herself: a
			# month down here, dark hair growing out of its cut, tired eyes, no smile. Tom Garrow,
			# Subject 12, out of a cold drawer: grey, frost in his hair, and nothing on his face.
			var is_june := what == "june"
			turned = false
			look.turned = false
			h = 0.96 if is_june else 1.02
			_begin(h, 0.90 if is_june else 0.96)
			var gown := Color(0.70, 0.80, 0.86) if is_june else Color(0.62, 0.72, 0.80)
			hair_c = Color(0.16, 0.10, 0.07) if is_june else Color(0.42, 0.34, 0.26)
			skin = Color(0.86, 0.74, 0.66) if is_june else Color(0.66, 0.72, 0.74)
			_legs(skin, skin.darkened(0.15), true)
			_torso(gown, gown)
			_skirt(gown, 0.55 * h, 1.1)
			_box("body", Vector3(0, _shoulder_y - 0.02, _surface_z(_shoulder_y) - 0.008), Vector3(0.14 * _w, 0.03, 0.01), gown.darkened(0.3))
			_arms(gown, skin, false, 1.0, true)
			_box("arm_l", Vector3(0, -0.40 * _h, 0), Vector3(0.10, 0.07, 0.105), Color(0.95, 0.95, 0.92))
			_box("arm_r", Vector3(0, -0.56 * _h, 0), Vector3(0.095, 0.03, 0.10), Color(0.95, 0.90, 0.35))
			_head_and_face(skin, hair_c, false, "none" if is_june else "stubble", 1.0, true)
			_hair("bob" if is_june else "short", hair_c)
			if not is_june:
				# Frost along the brow and on the stubble
				for x in range(24, 40, 2):
					_pp(R_HEAD, x, 8 + (x / 2) % 2, Color(0.90, 0.95, 0.97), 0.8)
					_pp(R_HEAD, x, 34 + (x / 2) % 2, Color(0.88, 0.93, 0.95), 0.55)
		"observer_inverted", "observer_bandana":
			# The Observer in the compound turned over (overturned.gd): what was up for him still is,
			# so his hair, his tie and his coat's collar hang toward the floor he used to stand on.
			# No glasses, the green in his eyes and up his neck. "_bandana": he still has it on.
			_begin(1.0, 1.0)
			skin = Color(0.70, 0.74, 0.62)
			var damp := Color(0.44, 0.50, 0.42)
			_legs(Color(0.13, 0.14, 0.14), skin.darkened(0.2))   # his shoes are somewhere on the ceiling
			_torso(Color(0.50, 0.56, 0.52), Color(0.13, 0.14, 0.14))
			_shell(damp, 0.015)
			_skirt(damp, 0.58, 1.2)
			_front_strip(Color(0.50, 0.56, 0.52), _shoulder_y - 0.24, 0.10)
			_lapels(damp.lightened(0.14))
			# Tonic down the front of the coat, and the tail of it gone black
			_patch(0.06, _shoulder_y - 0.26, 0.09, 0.22, TONIC.darkened(0.35), 0.85)
			_patch(-0.08, 0.80, 0.12, 0.24, TONIC.darkened(0.5), 0.8)
			for x in [-0.12, -0.02, 0.09]:
				_patch(x, 0.60, 0.05, 0.10, Color(0.06, 0.08, 0.05), 0.9)
			_arms(damp, skin, false)
			_head_and_face(skin, Color(0.72, 0.74, 0.68), true, "none", 0.55, true)
			_hair("balding", Color(0.74, 0.76, 0.70))
			# Green eyes, lit from behind, and the veins of it up the side of his face
			for x0 in [26, 34]:
				_pr(R_HEAD, x0, 15, x0 + 3, 16, TONIC.lightened(0.25))
				_pp(R_HEAD, x0 + 1, 15, Color(0.92, 1.0, 0.80))
			for p: Array in [[22, 34], [22, 31], [23, 28], [22, 25], [23, 22], [41, 34], [42, 30], [41, 27], [42, 24]]:
				_pr(R_HEAD, p[0], p[1] - 2, p[0], p[1], TONIC.darkened(0.25), 0.8)
			var hair_up := Color(0.80, 0.82, 0.76)
			for i in 11:
				# Round the back of the head from ear to ear, each lock its own length
				var a := PI * (-0.05 + 1.10 * i / 10.0)
				var tall: float = [0.17, 0.22, 0.15, 0.25, 0.19, 0.27, 0.17, 0.24, 0.15, 0.21, 0.18][i]
				_box("head", _head + Vector3(cos(a) * 0.092, 0.0 + tall * 0.5, 0.032 + sin(a) * 0.078), Vector3(0.056, tall, 0.050), hair_up.darkened(0.06 * (i % 3)),
					Vector2(0.45, 0.45), Vector2.ZERO, Vector3(sin(a) * 0.10, 0, -cos(a) * 0.12))
			# The tie, straight up past his ear
			var tie := Color(0.16, 0.20, 0.36)
			_box("body", Vector3(0.045, _shoulder_y + 0.03, _surface_z(_shoulder_y) - 0.004), Vector3(0.036, 0.15, 0.014), tie, Vector2(1.15, 1.0), Vector2.ZERO, Vector3(0, 0, -0.45))
			_box("head", _head + Vector3(0.098, 0.035, -0.112), Vector3(0.042, 0.29, 0.014), tie, Vector2(1.45, 1.0), Vector2.ZERO, Vector3(0, 0, -0.10))
			_collar(damp.lightened(0.10))
			if what == "observer_bandana":
				_bandana(0.012, true)
		"observer":
			_begin(1.0, 1.04)
			skin = Color(0.88, 0.76, 0.66)
			var coat := Color(0.93, 0.93, 0.92)
			_legs(Color(0.22, 0.22, 0.24), Color(0.08, 0.07, 0.07))
			_torso(Color(0.62, 0.72, 0.82), Color(0.22, 0.22, 0.24))
			_shell(coat, 0.015)
			_skirt(coat, 0.48, 1.12)
			_front_strip(Color(0.62, 0.72, 0.82), _shoulder_y - 0.20, 0.08)
			_front_strip(Color(0.15, 0.18, 0.28), _shoulder_y - 0.26, 0.028, -0.004)
			_lapels(Color(0.98, 0.98, 0.97))
			_skirt_panel(0.0, 0.012, 0.49, _hip_y + 0.1, Color(0.72, 0.72, 0.72))
			# Pens in the breast pocket, and his ID badge
			for i in 3:
				_box("body", Vector3(-0.12 + i * 0.02, _shoulder_y - 0.09, _surface_z(_shoulder_y - 0.1) - 0.008), Vector3(0.012, 0.07, 0.012), [Color(0.1, 0.1, 0.4), Color(0.6, 0.1, 0.1), Color(0.1, 0.1, 0.1)][i])
			_box("body", Vector3(0.11, _shoulder_y - 0.18, _surface_z(_shoulder_y - 0.18) - 0.008), Vector3(0.06, 0.08, 0.01), Color(0.85, 0.85, 0.78))
			_arms(coat, skin, false)
			_head_and_face(skin, Color(0.6, 0.6, 0.58), true, "none", 0.4)
			_hair("balding", Color(0.62, 0.61, 0.58))
			_glasses(Color(0.15, 0.12, 0.08))
			# The clipboard with the night's sheet on it
			_bent["left"] = true
			_hand_item("left", Vector3(0.18, 0.24, 0.015), Color(0.45, 0.32, 0.18))
			_hand_item("left", Vector3(0.15, 0.19, 0.005), Color(0.92, 0.92, 0.88), Vector3(0, -0.01, -0.01))
		"choir":
			_begin(h, w)
			var robe := Color(0.28, 0.05, 0.07)
			_swing = 0.35
			_legs(robe.darkened(0.4), Color(0.05, 0.04, 0.04))
			_torso(robe, robe)
			# The white surplice over the robe: loose on the shoulders, its hem in points over the hips
			var linen := Color(0.88, 0.86, 0.80)
			_shell(linen, 0.014)
			_skirt(robe, 0.03, 1.3)
			var waist := _torso_row(_hip_y + 0.08)
			for y in range(waist, R_TORSO.size.y):
				for x in R_TORSO.size.x:
					_pp(R_TORSO, x, y, linen.darkened(0.05 if (x + y) % 2 == 0 else 0.0))
			var hem := _skirt_row(_hip_y - 0.07)
			for x in R_SKIRT.size.x:
				var point := hem + (2 - absi(x % 8 - 4) / 2)
				_pr(R_SKIRT, x, 0, x, point, linen.darkened(0.04 if x % 2 == 0 else 0.0))
				_pp(R_SKIRT, x, point + 1, robe.darkened(0.45))
				if x % 8 == 4:
					_pp(R_SKIRT, x, point - 1, Color(0.62, 0.50, 0.26))   # a little gold at each point
			_shade(R_TORSO, 27, 0, 36, 3, 0.16)   # the open neck
			_arms(robe, skin, false, 1.35)
			_head_and_face(skin, hair_c, turned, "none")
			_hair(hair, hair_c)
			_hood_up(robe)
			# The hymnal, open
			_bent["right"] = true
			_hand_item("right", Vector3(0.16, 0.02, 0.12), Color(0.08, 0.06, 0.06))
			_hand_item("right", Vector3(0.14, 0.01, 0.10), Color(0.85, 0.80, 0.66), Vector3(0, 0.015, 0))
		"founder":
			_begin(1.05, 0.88)
			skin = Color(0.86, 0.84, 0.80)   # very old, and very pale
			var black := Color(0.06, 0.06, 0.07)
			_swing = 0.3
			_legs(black, Color(0.03, 0.03, 0.03))
			_torso(black, black)
			_skirt(black, 0.03, 1.22)
			# The buttons down the cassock, the white tab of his collar and Perennial's ring
			var y := _shoulder_y - 0.06
			while y > 0.12:
				if y > _skirt_top:
					_box("body", Vector3(0, y, _surface_z(y) - 0.008), Vector3(0.018, 0.018, 0.012), Color(0.20, 0.20, 0.22))
				else:
					_skirt_panel(0.0, 0.01, y - 0.004, y + 0.004, Color(0.20, 0.20, 0.22))   # on the cloth, so they go where it goes
				y -= 0.09
			_collar(black.lightened(0.05))
			_box("body", Vector3(0, _shoulder_y + 0.04, -0.06), Vector3(0.045, 0.035, 0.01), Color(0.97, 0.97, 0.97))
			_sigil(Color(0.85, 0.68, 0.28), _shoulder_y - 0.25, 0.09)
			_arms(black, skin, false, 1.2)
			_head += Vector3(0, -0.02, -0.035)   # stooped: the head hangs forward
			_head_and_face(skin, Color(0.9, 0.9, 0.88), false, "beard", 0.0, true)
			_hair("long", Color(0.92, 0.92, 0.90))
		"editor":
			# Frank Dunleavy, the Courier's city editor (the intro, scripts/intro.gd): shirt sleeves
			# rolled, a loosened tie, braces, reading glasses and grey hair. Sixty-odd, and heavy.
			_begin(0.98, 1.12)
			skin = Color(0.90, 0.74, 0.62)
			turned = false
			var shirt := Color(0.86, 0.84, 0.76)
			var slacks := Color(0.24, 0.22, 0.20)
			_legs(slacks, Color(0.18, 0.10, 0.06))
			_torso(shirt, slacks)
			_belt(Color(0.12, 0.08, 0.05), _hip_y + 0.10)
			# Braces over the shoulders
			for x in [-0.09, 0.09]:
				_skirt_panel(x * _w, 0.025, _hip_y + 0.12, _shoulder_y + 0.02, Color(0.30, 0.12, 0.10), 0.004)
			_open_collar(shirt, skin, Color(0.40, 0.12, 0.10))
			_arms(shirt, skin, false, 1.0, true)   # sleeves rolled to the elbow
			_head_and_face(skin, Color(0.62, 0.60, 0.56), false, "mustache", 0.3)
			_hair("balding", Color(0.70, 0.69, 0.66))
			_glasses(Color(0.10, 0.08, 0.06))
		"staff":
			# The Courier's night desk (the intro): people at work, coats off, at the end of a long day
			_begin(h, w)
			turned = false
			var shirt: Color = [Color(0.80, 0.80, 0.76), Color(0.58, 0.68, 0.78), Color(0.78, 0.72, 0.56), Color(0.70, 0.56, 0.54)][r.randi_range(0, 3)]
			var slacks: Color = TROUSERS[r.randi_range(0, 4)]
			var over: Color = [Color(0.30, 0.34, 0.26), Color(0.42, 0.26, 0.20), Color(0.24, 0.28, 0.38), Color(0.46, 0.40, 0.30)][r.randi_range(0, 3)]
			_legs(slacks, Color(0.16, 0.10, 0.07))
			_torso(shirt, slacks)
			if she or r.randf() < 0.35:
				# A cardigan, open down the front
				_shell(over, 0.010)
				_skirt(over, _hip_y - 0.04, 1.04)
				_front_strip(shirt, _shoulder_y - 0.30, 0.075)
				_skirt_panel(0.0, 0.03, _hip_y - 0.04, _hip_y + 0.10, shirt.darkened(0.05))
				_arms(over, skin, true)
			else:
				_belt(Color(0.10, 0.07, 0.05), _hip_y + 0.10)
				_open_collar(shirt, skin, [Color(0.16, 0.22, 0.34), Color(0.44, 0.30, 0.10), Color(0, 0, 0, 0)][r.randi_range(0, 2)])
				_arms(shirt, skin, false, 1.0, true)
			_head_and_face(skin, hair_c, false, "none" if she else ["none", "none", "mustache", "stubble"][r.randi_range(0, 3)])
			_hair(hair, hair_c)
			if r.randf() < 0.4:
				_glasses(Color(0.08, 0.07, 0.06))
	look.skin = skin
	look.turned = turned
	_finish()


## Burned: the body goes black.
func scorch() -> void:
	char_material.albedo_color = Color(0.10, 0.09, 0.08)


# ---------------------------------------------------------------- moving

## Moves the body for this frame. `phase` is where the stride is (TAU for each time round: owners
## advance it with distance, see stride_rate), `moving` whether it is walking, `run` 0 to 1 how
## much of a run it is, `reach` holds the arms out in front (someone carrying, or reaching).
##
## The motion is authored clips (scripts/anim_clips.gd), in layers:
##   1. getting about: an idle, a walk, a run and a walk backwards (`gait`), or a pose held in
##      their place (`stance`, a weapon raised). `carry` gives the arms something of their own to
##      do meanwhile (a shotgun held across the body).
##   2. one clip at a time played over it (`play`: a swing, a shot, a blow taken).
##   3. a change from one to another fades over a moment.
## What a clip can't know is worked out on top, in _live(): the give of a blow (`flinch`), the lean
## into a start, a stop or a turn, the eyes on something (`look_at_point`), the gun on its mark
## (`aim_at_point`), the second hand on a long weapon, and feet that stay where they were put
## down, on whatever is drawn under them, until they are picked up again.
## Nothing here depends on the frame rate.
func animate(phase: float, moving: bool, reach := false, delta := 0.016, run := 0.0) -> void:
	if hips == null or _posed:
		return
	_ready_poses()
	_go = move_toward(_go, 1.0 if moving else 0.0, delta * 5.0)
	_reach = move_toward(_reach, 1.0 if reach else 0.0, delta * 4.0)
	var near := idle_life or idle_fps > 0.0   # someone is there to see it: the finer things are worth doing
	var resting := _act.is_empty() and stance == "" and _go <= 0.0 and _reach <= 0.0 and _fade >= 1.0 and not _swinging()
	# Someone standing about moves on `idle_fps` times a second, all of them at once
	if resting and near and not idle_life:
		_tick += delta
		if _tick < 1.0 / idle_fps - 0.001:
			return
		delta = _tick
	_tick = 0.0
	_clock += delta
	# Standing with nobody to see it: one frame of the idle, held. Nothing is sent to the bones,
	# so nothing is redrawn (see idle_life).
	var quiet := resting and not near
	if quiet and _still:
		return
	_still = false
	_follow_carrier(delta)
	_face_tick(delta, near)
	var go := _go * _go * (3.0 - 2.0 * _go)
	var r := clampf(run, 0.0, 1.0) if moving else 0.0
	var flip: bool = gait.get("mirror", false)

	# An action runs out by itself, unless it holds its last frame
	if not _act.is_empty():
		_act.t = float(_act.t) + delta
		if not _act.hold and _act_at() >= float(_act.end):
			_fade_time = float(_act.out)
			_act = {}

	# 1. The gait, or the stance held in its place
	var hip := Vector3.ZERO
	var source := ""
	var cyc := fposmod(phase / TAU, 1.0)
	if stance != "" and CLIPS.has(stance):
		hip = CLIPS.sample(stance, _clock, _pose, BONES, stance_mirror)
		source = "s:" + stance
	else:
		var walk: String = gait.back if backing else gait.walk
		source = "g:" + walk + str(gait.idle)
		var idle_t := _clock * float(gait.get("breath", 1.0)) + _quirk if near else _quirk
		if go <= 0.0:
			hip = CLIPS.sample(gait.idle, idle_t, _pose, BONES, flip)
		else:
			# A limp hurries off the bad leg: one step of the two is shorter in time
			var limp := float(gait.get("limp", 0.0))
			var at := fposmod(cyc + limp * sin(TAU * cyc) / TAU, 1.0) if limp > 0.0 else cyc
			hip = CLIPS.sample(walk, at * CLIPS.length(walk), _pose, BONES, flip)
			if r > 0.0 and not backing:
				var run_clip: String = gait.run
				var run_hip := CLIPS.sample(run_clip, at * CLIPS.length(run_clip), _mix, BONES, flip)
				hip = _blend(_pose, hip, _mix, run_hip, r)
				if limp > 0.0:
					hip.y -= 0.035 * r * limp * maxf(0.0, sin(TAU * at))   # and dips over it
			if go < 1.0:
				var idle_hip := CLIPS.sample(gait.idle, idle_t, _mix, BONES, flip)
				hip = _blend(_mix, idle_hip, _pose, hip, go)
				for i in BONES:
					_pose[i] = _mix[i]
		if not carry.is_empty():
			_carry_arms(cyc, r)
			source += "c:" + str(carry.idle)

	# 2. The action over it
	var act_source := ""
	var act_bones: Array[int] = []
	if not _act.is_empty():
		var act_hip := CLIPS.sample(_act.clip, _act_at(), _mix, BONES, _act.mirror)
		act_source = str(_act.clip) + str(_act.id)
		if PARTS.has(_act.parts):
			act_bones.assign(PARTS[_act.parts])
			for i: int in act_bones:
				_pose[i] = _mix[i]
		else:
			act_bones = ALL
			for i in BONES:
				_pose[i] = _mix[i]
			hip = act_hip

	# 3. A change of clip fades out of the pose the body was in: all of it, or only the part an
	# action took over, so the legs under a reload don't miss a step
	if source != _source or act_source != _act_source:
		if _source != "":
			_freeze(_fade_time, ALL if source != _source else (act_bones if act_bones.size() > _act_bones.size() else _act_bones))
		_source = source
		_act_source = act_source
		_act_bones = act_bones
		_fade_time = 0.15
	if _fade < 1.0:
		_fade = minf(1.0, _fade + delta / maxf(0.01, _fade_span))
		var w := _fade * _fade * (3.0 - 2.0 * _fade)
		for i: int in _fade_bones:
			_pose[i] = _from[i].slerp(_pose[i], w)
		if _fade_bones.size() == BONES:
			hip = _from_hip.lerp(hip, w)
	for i in BONES:
		_base[i] = _pose[i]
	_base_hip = hip

	# 4. What the clips don't know about this body
	if _swing < 1.0 and act_bones.size() < BONES:
		# Long robes: the legs swing less under them, and the hips come up by what that lost them
		var before := _lowest_ankle()
		var keep := lerpf(_swing, 1.0, 0.45)
		for i: int in [B_LEG_L, B_SHIN_L, B_LEG_R, B_SHIN_R]:
			_pose[i] = Quaternion.IDENTITY.slerp(_pose[i], keep)
		hip.y += before - _lowest_ankle()
	if not free_hands:
		# An arm that holds something up in front (a notebook, a tray, a ring of keys) keeps it there
		for side: String in _bent_rot:
			var left := side == "left"
			var a := B_ARM_L if left else B_ARM_R
			if act_bones.has(a) and _act.get("free", false):
				continue   # it's what the blow is struck with
			_pose[a] = Quaternion.IDENTITY.slerp(_pose[a], 0.3)
			var held: Vector3 = _bent_rot[side]
			_pose[a + 1] = Quaternion.from_euler(held + Vector3(0.03 * sin(_clock * 1.7 + _quirk), 0.0, 0.0))
			_pose[B_HAND_L if left else B_HAND_R] = Quaternion.IDENTITY
	if _reach > 0.0:
		for side in 2:
			var a := B_ARM_L if side == 0 else B_ARM_R
			if _bent_rot.has("left" if side == 0 else "right") and not free_hands:
				continue
			_pose[a] = _pose[a].slerp(Quaternion.from_euler(Vector3(1.35, 0.0, -0.05 if side == 0 else 0.05)), _reach)
			_pose[a + 1] = _pose[a + 1].slerp(Quaternion.from_euler(Vector3(0.1, 0.0, 0.0)), _reach)

	# 5. And what no clip could: where this body is, and what is happening to it
	var walking := go > 0.0 and stance == "" or act_bones.size() == BONES
	hip = _live(hip, delta, near, walking)

	for i in BONES:
		_nodes[i].quaternion = _pose[i]
	hips.position = _rest[B_HIPS] + hip * _h
	if quiet:
		_still = true


## The face, the jaw under it, and what a voice does to the rest of the body (_live).
func _face_tick(delta: float, near: bool) -> void:
	if face == null:
		return
	if not near and not face.speaking():
		if _voice > 0.0 or face.shape != "" or face.open > 0.0:
			_shut_face()
		return
	var was: String = face.shape
	if face.tick(delta) and face.shape != was:
		var flat := get_node_or_null("NoSmile") as Node3D
		if flat != null:
			flat.visible = face.shape == "" and has_head()
	_put_jaw()
	_voice = move_toward(_voice, 1.0 if face.speaking() else 0.0, delta * 3.0)
	_beat = lerpf(_beat, face.stress, 1.0 - exp(-delta * 15.0))
	if _nod >= 0.0:
		_nod += delta * 1.9
		if _nod >= _nods:
			_nod = -1.0


func _put_jaw() -> void:
	jaw.rotation.x = -0.09 * face.open
	jaw.position = _rest[B_JAW] - _rest[B_HEAD] + Vector3(0, -0.018 * _h * face.open, 0)


## The mouth shut and the eyes open, at once: a body going down, or one nobody can see any more.
func _shut_face() -> void:
	if face == null:
		return
	face.settle()
	_voice = 0.0
	_beat = 0.0
	_nod = -1.0
	_put_jaw()


var _voice := 0.0      # 0 quiet .. 1 speaking
var _beat := 0.0       # the stress of a word, as the head takes it
var _nod := -1.0       # nodding along: how far through, in nods
var _nods := 1


## Says a line: the mouth goes with the words, and the head with the mouth. Only what stands
## between quote marks is said. Returns how long it takes, in seconds.
func speak(text: String) -> float:
	_still = false
	return face.speak(text) if face != null and has_head() else 0.0


func hush() -> void:
	if face != null:
		face.hush()


## Has a sheet of paper in the right hand, held up to be read (someone built with nothing in it).
func hold_paper(on := true) -> void:
	drop_item()
	if not on:
		return
	var sheet := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.21, 0.28, 0.006)
	sheet.mesh = box
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.90, 0.88, 0.80)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	sheet.material_override = m
	var holder := Node3D.new()
	holder.add_child(sheet)
	sheet.position = Vector3(-0.07, -0.05, -0.12)
	sheet.rotation = Vector3(-1.05, 0.0, 0.0)
	hold_item(holder, Transform3D(Basis.IDENTITY, Vector3(0, -0.06 * _h, 0)))


func speaking() -> bool:
	return face != null and face.speaking()


## Opens or shuts the eyes of someone who does nothing else (Tom Garrow in his drawer, puzzles.gd).
func eyes(wide: bool) -> void:
	if face != null:
		face.closed = not wide
		face._show("", 0 if wide else 2, 0)


## Someone listening nods along.
func nod(times := 1) -> void:
	_nod = 0.0
	_nods = times
	_still = false


## The next change of idle, stance or carry takes this long, instead of the usual moment.
func ease_next(seconds: float) -> void:
	_fade_time = seconds


## The bones a clip played with "parts" takes over.
const PARTS := {"upper": [B_CHEST, B_HEAD, B_ARM_L, B_FORE_L, B_ARM_R, B_FORE_R, B_HAND_L, B_HAND_R],
	"arms": [B_ARM_L, B_FORE_L, B_ARM_R, B_FORE_R, B_HAND_L, B_HAND_R],
	"right": [B_ARM_R, B_FORE_R, B_HAND_R], "left": [B_ARM_L, B_FORE_L, B_HAND_L]}
const ALL: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
const UP_FROM: Array[int] = [-1, 0, 1, 1, 3, 1, 5, 0, 7, 8, 0, 10, 11, 4, 6]   # each bone's parent


func _ready_poses() -> void:
	if not _pose.is_empty():
		return
	for a: Array in [_pose, _mix, _from, _base, _gq]:
		a.resize(BONES)
		for i in BONES:
			a[i] = Quaternion.IDENTITY
	_gp.resize(BONES)


## `a` and `b` blended into `a`, `w` of the way to `b`; returns the hips' place blended the same.
func _blend(a: Array[Quaternion], a_hip: Vector3, b: Array[Quaternion], b_hip: Vector3, w: float) -> Vector3:
	for i in BONES:
		a[i] = a[i].slerp(b[i], w)
	return a_hip.lerp(b_hip, w)


## The arms' own business while the legs get about: `carry` is {"idle": a clip, "run": a clip that
## keeps the stride, "parts": which bones, "lower": how far to let them down (radians), "loose": how
## much of them goes back to the run's own swing at a run}.
func _carry_arms(cyc: float, r: float) -> void:
	var bones: Array = PARTS[carry.get("parts", "arms")]
	var own: Array[Quaternion] = []   # what the clip of the walk or the run had them do
	for i: int in bones:
		own.append(_pose[i])
	CLIPS.sample(carry.idle, _clock, _mix)
	var lower := Quaternion(Vector3.RIGHT, -float(carry.get("lower", 0.0)))
	for i: int in bones:
		_pose[i] = lower * _mix[i] if i == B_ARM_L or i == B_ARM_R else _mix[i]
	var loose := float(carry.get("loose", 0.0)) * r
	if loose > 0.0:
		for i: int in bones:
			_pose[i] = _pose[i].slerp(own[bones.find(i)], loose)
	if r > 0.0 and carry.has("run"):
		CLIPS.sample(carry.run, cyc * CLIPS.length(carry.run), _mix)
		for i: int in bones:
			_pose[i] = _pose[i].slerp(_mix[i], r)


## How far below the hips the lower ankle hangs in the pose as it stands.
func _lowest_ankle() -> float:
	var low := INF
	for leg: int in [B_LEG_L, B_LEG_R]:
		var thigh := _pose[B_HIPS] * _pose[leg]
		low = minf(low, (thigh * Vector3(0, -0.43, 0) + thigh * _pose[leg + 1] * Vector3(0, -0.39, 0)).y)
	return low


# ---------------------------------------------------------------- what no clip could know

## Something the eyes stay on, in the world (INF for nothing), and how far round the neck will go
## for it, in radians. Past that, or behind them, they face front again.
var look_at_point := Vector3.INF
var look_reach := 1.25
## What a raised weapon is turned on, in the world (INF for straight ahead): the trunk bends to it.
var aim_at_point := Vector3.INF
## Where on the thing in the right hand (hold_item) the left hand goes, in the item's own space.
## INF: the left hand is its own. `two_hands` lets go of it for a while (loading it).
var second_grip := Vector3.INF
var two_hands := true
## The arms do this while the legs walk (see _carry_arms). {} for nothing in particular.
var carry := {}
var stance_mirror := false
## Whatever is drawn under a foot, for the feet to stand on (surface_under), looked for once in a while.
const SURFACE_GROUP := "lie_surface"

var _base: Array[Quaternion] = []    # the pose the clips gave, before anything below touched it
var _base_hip := Vector3.ZERO
var _gq: Array[Quaternion] = []      # every bone's turn and place in the model's own space
var _gp: Array[Vector3] = []
var _act_source := ""
var _act_bones: Array[int] = []
var _fade_bones: Array[int] = []
var _tick := 0.0
var _give := Vector3.ZERO            # the give of a blow: how far the trunk is bent, as a turn
var _give_v := Vector3.ZERO
var _whip := Vector3.ZERO            # the head and arms come after it
var _lean := Vector2.ZERO            # forward (or back), and to the side
var _look := Vector3.ZERO            # yaw, pitch, and how much of it
var _aim := Vector3.ZERO
var _second := 0.0
var _second_at := Vector3.ZERO
var _at := Vector3.ZERO              # where the carrier was last frame
var _has_at := false
var _going := Vector3.ZERO           # how fast it goes, smoothed
var _foot_on := [false, false]       # planted
var _foot_at := [Vector3.ZERO, Vector3.ZERO]      # where, in the world
var _foot_yaw := [0.0, 0.0]          # which way the body faced when it was put down
var _foot_off := [Vector3.ZERO, Vector3.ZERO]     # how far that is from where the clip has it now
var _foot_step := [-1.0, -1.0]       # on its way to a new place: 0..1
var _foot_from := [Vector3.ZERO, Vector3.ZERO]
var _foot_up := [0.0, 0.0]           # how far what's under it stands above the floor the body is on
var _feet_live := false
var _drop := 0.0
var _unsettled := 0.0
var _stairs_near := false
var _stairs_t := 0.0


## A blow, from `from` (in the world): the trunk gives way from it and springs back, the head and
## the arms after it. `power` about 1 for a fist, 2.5 for a shotgun. `twist` spins the shoulders.
func flinch(from: Vector3, power := 1.0, twist := 0.0) -> void:
	if not is_inside_tree():
		return
	var way := (global_transform.basis.inverse() * (global_position - from))
	way.y = 0.0
	way = way.normalized() if way.length() > 0.01 else Vector3.BACK
	var axis := Vector3.UP.cross(way)   # tips the top of the body the way the blow goes
	_give_v += (axis + Vector3.UP * twist) * power * 7.0
	_still = false


## Whatever give is left from the last blow, dropped: the next one starts clean.
func still_give() -> void:
	_give_v = Vector3.ZERO


## On the floor and about to get up: someone on their back puts an arm up, `u` of the way.
func stir(u: float) -> void:
	_stir = 0.0 if _lie.is_empty() or _lie.front else clampf(u, 0.0, 1.0)


var _stir := 0.0


func _swinging() -> bool:
	return _give_v.length_squared() > 0.0004 or _give.length_squared() > 0.00002


## Where whoever carries this body has gone since last frame: how fast it turns and travels.
func _follow_carrier(delta: float) -> void:
	var turn_now := 0.0
	var carrier := get_parent() as Node3D
	if carrier != null and carrier.is_inside_tree() and delta > 0.0:
		var yaw := carrier.global_rotation.y
		var at := carrier.global_position
		if _has_yaw:
			turn_now = clampf(angle_difference(_last_yaw, yaw) / delta / 2.6, -1.0, 1.0)
		if _has_at:
			var v := (at - _at) / delta
			if (at - _at).length() > 0.7:
				v = Vector3.ZERO   # put somewhere else (a door): not a step
				_going = Vector3.ZERO
				_feet_live = false
			var here := carrier.global_basis.inverse()
			var push := here * (v - _going)   # what it gains or loses just now
			var target := Vector2(clampf(push.z * 0.085, -0.16, 0.16) - float(gait.get("slump", 0.0)), clampf(_turn * (here * _going).length() * 0.035, -0.10, 0.10))
			_lean = _lean.lerp(target, 1.0 - exp(-delta * 8.0))
			_going = _going.lerp(v, 1.0 - exp(-delta * 7.0))
		_at = at
		_has_at = true
		_last_yaw = yaw
		_has_yaw = true
	_turn = lerpf(_turn, turn_now, 1.0 - exp(-delta * 9.0))


## The layer over the clips. Returns where the hips go (for a body of height 1).
func _live(hip: Vector3, delta: float, near: bool, walking: bool) -> Vector3:
	# The spring: quick out, over, and back
	var left := minf(delta, 0.1)
	while left > 0.0 and _swinging():
		var dt := minf(left, 0.012)
		left -= dt
		_give_v += (_give * -150.0 - _give_v * 11.0) * dt
		_give += _give_v * dt
		_whip = _whip.lerp(_give, 1.0 - exp(-dt * 13.0))
	if _give.length() > 1.1:
		_give = _give.normalized() * 1.1
	var lag := _whip - _give

	var qh := _pose[B_HIPS]
	if near:
		var sway := Vector3(_give.x * 0.22 + _lean.x * 0.35, 0.0, _give.z * 0.22 + _lean.y * 0.4)
		qh = _turn_of(sway) * qh
		_pose[B_HIPS] = qh
	# The trunk: the blow, the lean, and the gun on its mark
	var bend := _turn_of(Vector3(_give.x * 0.85 + _lean.x, _give.y, _give.z * 0.85 + _lean.y * 0.6))
	var qc := bend * qh * _pose[B_CHEST]
	_aim_tick(delta, hip)
	if _aim.z > 0.001:
		qc = _turn_of(Vector3(_aim.y * _aim.z, 0, 0)) * Quaternion(Vector3.UP, _aim.x * _aim.z) * qc
	# The head: it lags behind a blow, leads a turn, and stays on what it's looking at
	var qn := _turn_of(lag * 0.9) * qc * _pose[B_HEAD]
	if absf(_turn) > 0.01:
		qn = Quaternion(Vector3.UP, 0.30 * _turn) * qn
	_look_tick(delta, hip, qc)
	if _look.z > 0.001:
		var part := _look.z
		qc = Quaternion(Vector3.UP, _look.x * 0.22 * part) * qc
		var on := Quaternion(Vector3.UP, _look.x) * Quaternion(Vector3.RIGHT, _look.y)
		qn = qn.slerp(on, part * 0.85)
	if _voice > 0.0 or _nod >= 0.0:
		# A voice moves the head: down on the beat of a word, round and over between them. The
		# shoulders go a little of the way with it.
		var v := _voice * _voice * (3.0 - 2.0 * _voice)
		var t := _clock + _quirk
		var down := (0.10 * _beat + 0.025 * sin(t * 2.3)) * v
		if _nod >= 0.0:
			down += 0.13 * pow(sin(PI * fposmod(_nod, 1.0)), 2.0)
		var turn := (0.075 * sin(t * 1.31) + 0.045 * sin(t * 2.17 + 1.0)) * v
		qn = qn * Quaternion.from_euler(Vector3(-down, turn, 0.05 * sin(t * 0.93 + 2.0) * v))
		qc = Quaternion.from_euler(Vector3(-0.022 * _beat * v, turn * 0.3, 0.0)) * qc
	_pose[B_CHEST] = qh.inverse() * qc
	_pose[B_HEAD] = qc.inverse() * qn
	if lag.length_squared() > 0.00001:
		var fling := qc.inverse() * _turn_of(lag * 1.3) * qc
		_pose[B_ARM_L] = fling * _pose[B_ARM_L]
		_pose[B_ARM_R] = fling * _pose[B_ARM_R]

	if near and is_inside_tree():
		_pose_places(hip)
		hip = _feet(hip, delta, walking)
	else:
		_feet_live = false
	if second_grip != Vector3.INF:
		# It slides along to a new place on it, and lets go of the old one from where it was
		_second_at = second_grip if _second <= 0.0 else _second_at.lerp(second_grip, 1.0 - exp(-delta * 12.0))
	_second = move_toward(_second, 1.0 if second_grip != Vector3.INF and two_hands and held_item() != null else 0.0, delta * 7.0)
	if _second > 0.0 and held_item() != null:
		_pose_places(hip)
		_left_hand()
	return hip


## A turn about `v`, as far as `v` is long.
static func _turn_of(v: Vector3) -> Quaternion:
	var a := v.length()
	return Quaternion(v / a, a) if a > 0.0001 else Quaternion.IDENTITY


## Works out where every bone is, in the model's space, with the pose as it stands.
func _pose_places(hip: Vector3) -> void:
	_gq[0] = _pose[0]
	_gp[0] = _rest[0] + hip * _h
	for i in range(1, BONES):
		var up := UP_FROM[i]
		_gq[i] = _gq[up] * _pose[i]
		_gp[i] = _gp[up] + _gq[up] * (_rest[i] - _rest[up])


func _aim_tick(delta: float, hip: Vector3) -> void:
	var want := Vector3.ZERO
	if aim_at_point != Vector3.INF and is_inside_tree():
		var from := _rest[B_ARM_R] + hip * _h
		from.x = 0.0
		var to := global_transform.affine_inverse() * aim_at_point - from
		var flat := Vector2(to.x, to.z).length()
		if to.z < 0.0 and flat > 0.05:
			want = Vector3(clampf(atan2(-to.x, -to.z), -0.5, 0.5), clampf(atan2(to.y, flat), -0.85, 0.4), 1.0)
	var k := 1.0 - exp(-delta * 11.0)
	if want.z > 0.0:
		if _aim.z < 0.02:
			_aim = Vector3(want.x, want.y, _aim.z)
		_aim.x = lerp_angle(_aim.x, want.x, k)
		_aim.y = lerpf(_aim.y, want.y, k)
	_aim.z = lerpf(_aim.z, want.z, k)


func _look_tick(delta: float, hip: Vector3, qc: Quaternion) -> void:
	var want := Vector3(0, 0, 0)
	if look_at_point != Vector3.INF and is_inside_tree():
		var chest_at := _rest[B_CHEST] + hip * _h
		var from := chest_at + qc * (_rest[B_HEAD] - _rest[B_CHEST])
		var to := global_transform.affine_inverse() * look_at_point - from
		var flat := Vector2(to.x, to.z).length()
		var yaw := atan2(-to.x, -to.z)
		if flat > 0.15 and absf(yaw) < look_reach + 0.75:
			want = Vector3(clampf(yaw, -look_reach, look_reach), clampf(atan2(to.y, flat), -0.9, 0.55), 1.0)
	var k := 1.0 - exp(-delta * 5.5)
	if want.z > 0.0:
		if _look.z < 0.02:
			_look = Vector3(want.x * 0.3, want.y * 0.3, _look.z)
		_look.x = lerpf(_look.x, want.x, k)
		_look.y = lerpf(_look.y, want.y, k)
	_look.z = lerpf(_look.z, want.z, k)
	if _look.z < 0.002 and want.z == 0.0:
		_look = Vector3.ZERO


## Feet that stay put. Walking, a foot is held where it comes down until the clip picks it up, so
## none slides under a body whose stride isn't quite the clip's. Standing, both are held, and when
## the body has turned or been shoved too far from one of them, that one takes a step after it.
## On something drawn above (or below) the floor the body walks on, like the steps on a ramp, each
## foot stands on what is under it. The hips come down to what the legs can reach.
func _feet(hip: Vector3, delta: float, walking: bool) -> Vector3:
	var xf := global_transform
	var inv := xf.affine_inverse()
	var yaw := xf.basis.get_euler().y
	var stand := 0.08 * _h
	var ankles: Array[int] = [B_FOOT_L, B_FOOT_R]
	var now: Array[Vector3] = [xf * _gp[B_FOOT_L], xf * _gp[B_FOOT_R]]
	if not _feet_live:
		_feet_live = true
		_drop = 0.0
		for s in 2:
			_foot_on[s] = false
			_foot_off[s] = Vector3.ZERO
			_foot_step[s] = -1.0
			_foot_yaw[s] = yaw
			_foot_up[s] = 0.0
		_stairs_t = 0.0
	_stairs_t -= delta
	if _stairs_t <= 0.0:
		_stairs_t = 0.4
		_stairs_near = surface_under(self, xf.origin) > -INF or surface_under(self, xf.origin - xf.basis.z * 0.8) > -INF or surface_under(self, xf.origin + xf.basis.z * 0.8) > -INF
	var lift: Array[float] = [0.0, 0.0]
	if walking:
		_unsettled = 0.3
		for s in 2:
			_foot_step[s] = -1.0
			if _gp[ankles[s]].y < stand + 0.035 * _h:
				if not _foot_on[s]:
					_foot_on[s] = true
					_foot_at[s] = now[s] + _foot_off[s]
					_foot_yaw[s] = yaw
				var off: Vector3 = _foot_at[s] - now[s]
				off.y = 0.0
				if off.length() > 0.2:
					off = off.normalized() * 0.2
					_foot_at[s] = now[s] + off
				_foot_off[s] = off
			else:
				_foot_on[s] = false
				_foot_off[s] = (_foot_off[s] as Vector3) * exp(-delta * 11.0)
				_foot_yaw[s] = yaw + angle_difference(yaw, _foot_yaw[s]) * exp(-delta * 11.0)
	else:
		var speed := Vector2(_going.x, _going.z).length()
		var err: Array[float] = [0.0, 0.0]
		for s in 2:
			if not _foot_on[s]:
				_foot_on[s] = true
				_foot_at[s] = now[s] + _foot_off[s]
			var d: Vector3 = _foot_at[s] - now[s]
			d.y = 0.0
			err[s] = d.length() + absf(angle_difference(yaw, _foot_yaw[s])) * 0.17
			if d.length() > 1.2:
				_foot_at[s] = now[s]   # left behind altogether: it's just there
				err[s] = 0.0
		_unsettled = 0.3 if absf(_turn) > 0.15 or speed > 0.25 else maxf(0.0, _unsettled - delta)
		var worst := 0 if err[0] >= err[1] else 1
		var other := 1 - worst
		if _foot_step[worst] < 0.0 and (err[worst] > 0.15 or (_unsettled <= 0.0 and err[worst] > 0.05)) \
				and (_foot_step[other] < 0.0 or (err[worst] > 0.30 and _foot_step[other] > 0.55)):
			_foot_step[worst] = 0.0
			_foot_from[worst] = _foot_at[worst]
		for s in 2:
			if _foot_step[s] >= 0.0:
				_foot_step[s] += delta / clampf(0.30 - speed * 0.06 - err[s] * 0.1, 0.13, 0.30)
				var u := minf(1.0, _foot_step[s])
				var ahead := now[s] + Vector3(_going.x, 0, _going.z) * 0.10
				_foot_at[s] = (_foot_from[s] as Vector3).lerp(ahead, u * u * (3.0 - 2.0 * u))
				lift[s] = sin(PI * u) * (0.035 + minf(0.05, err[s] * 0.15)) * _h
				_foot_yaw[s] = lerp_angle(_foot_yaw[s], yaw, u)
				if u >= 1.0:
					_foot_step[s] = -1.0
			var off: Vector3 = _foot_at[s] - now[s]
			off.y = 0.0
			_foot_off[s] = off
	# What each foot stands on
	var low := 0.0
	for s in 2:
		var up := 0.0
		if _stairs_near:
			var top := surface_under(self, now[s] + _foot_off[s] - xf.basis.z * 0.05)
			if top > -INF:
				up = clampf(top - xf.origin.y, -0.4, 0.5)
		_foot_up[s] = move_toward(_foot_up[s], up, delta * 2.6)
	low = minf(_foot_up[0], _foot_up[1])
	# The hips come down (or up, on a step) to where both legs reach
	var long := 0.815 * _h
	var need := 0.0
	for s in 2:
		var root_ := _gp[ankles[s] - 2] + Vector3(0, low, 0)
		var goal: Vector3 = inv * (now[s] + _foot_off[s]) + Vector3(0, _foot_up[s] + lift[s], 0)
		var across := Vector2(root_.x - goal.x, root_.z - goal.z).length()
		if across < long:
			need = maxf(need, root_.y - goal.y - sqrt(long * long - across * across))
	_drop = lerpf(_drop, low - clampf(need, 0.0, 0.25), 1.0 - exp(-delta * 16.0))
	if absf(_drop) > 0.0005:
		hip.y += _drop / _h
	for s in 2:
		var off: Vector3 = _foot_off[s]
		var twist := clampf(angle_difference(yaw, _foot_yaw[s]), -0.9, 0.9)
		var up: float = float(_foot_up[s]) + lift[s]
		if off.length_squared() < 0.00001 and absf(up) < 0.0005 and absf(_drop) < 0.0005 and absf(twist) < 0.01:
			continue
		var leg := ankles[s] - 2
		var root_ := _gp[leg] + Vector3(0, _drop, 0)
		var goal := inv * (now[s] + off) + Vector3(0, up, 0)
		var foot := Quaternion(Vector3.UP, twist) * _gq[leg + 2]
		_reach_for(root_, _gq[leg], _gq[leg + 1], _rest[leg + 1] - _rest[leg], _rest[leg + 2] - _rest[leg + 1], goal, -1.0)
		_pose[leg] = _gq[B_HIPS].inverse() * _solved[0]
		_pose[leg + 1] = _solved[0].inverse() * _solved[1]
		_pose[leg + 2] = _solved[1].inverse() * foot
	return hip


## The left hand goes to its place on what the right one holds.
func _left_hand() -> void:
	var item := Transform3D(Basis(_gq[B_HAND_R]), _gp[B_HAND_R]) * _held_grip
	var goal := item * _second_at
	var palm := _gq[B_HAND_L] * Vector3(0, -0.055 * _h, 0)
	var w := _second * _second * (3.0 - 2.0 * _second)
	goal = _gp[B_HAND_L].lerp(goal - palm, w)
	_reach_for(_gp[B_ARM_L], _gq[B_ARM_L], _gq[B_FORE_L], _rest[B_FORE_L] - _rest[B_ARM_L], _rest[B_HAND_L] - _rest[B_FORE_L], goal, 1.0)
	_pose[B_ARM_L] = _gq[B_CHEST].inverse() * _solved[0]
	_pose[B_FORE_L] = _solved[0].inverse() * _solved[1]


var _solved: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]

## Bends a limb of two bones so its end gets to `goal`, leaving it otherwise as the clip had it.
## `root_`: where it starts. `q1`, `q2`: how its bones are turned. `b1`, `b2`: from one joint to the
## next, at rest. `fold`: -1 for a knee, 1 for an elbow, which only go one way. Into `_solved`.
func _reach_for(root_: Vector3, q1: Quaternion, q2: Quaternion, b1: Vector3, b2: Vector3, goal: Vector3, fold: float) -> void:
	var l1 := b1.length()
	var l2 := b2.length()
	var to := goal - root_
	var d := clampf(to.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var a := q1 * b1
	var b := q2 * b2
	var hinge := q1 * Vector3(fold, 0, 0)
	var axis := a.cross(b)
	if axis.length() < 0.02 * l1 * l2 or axis.dot(hinge) < 0.0:
		axis = hinge
	axis = axis.normalized()
	var bent := PI - acos(clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0))
	var was := a.signed_angle_to(b, axis)
	q2 = Quaternion(axis, bent - was) * q2
	var end := a + q2 * b2
	var turn := Quaternion.IDENTITY
	if end.length() > 0.001 and to.length() > 0.001:
		turn = Quaternion(end.normalized(), to.normalized())
	_solved[0] = (turn * q1).normalized()
	_solved[1] = (turn * q2).normalized()


## The top of whatever is drawn under `p` and marked as something to stand or lie on (the steps of
## the Basement Stairs, main.gd _build_stairs), or -INF where nothing is.
static func surface_under(who: Node, p: Vector3) -> float:
	var best := -INF
	if not who.is_inside_tree():
		return best
	for n in who.get_tree().get_nodes_in_group(SURFACE_GROUP):
		var box := n as Node3D
		if box == null or not box.has_meta("lie_half"):
			continue
		var half: Vector3 = box.get_meta("lie_half")
		var local := p - box.global_position
		if absf(local.x) > half.x + half.z or absf(local.z) > half.x + half.z:
			continue
		local = box.global_transform.affine_inverse() * p
		if absf(local.x) > half.x or absf(local.z) > half.z:
			continue
		var top := box.global_position.y + half.y
		if top > p.y - 2.0 and top < p.y + 1.6 and top > best:
			best = top
	return best


var _fade_span := 0.15

## Whatever pose the body is in now becomes the pose the next one fades out of, over `seconds`.
func _freeze(seconds: float, bones: Array[int] = ALL, from_nodes := false) -> void:
	if _from.is_empty():
		return
	for i in BONES:
		_from[i] = _nodes[i].quaternion if from_nodes else _base[i]
	_from_hip = (hips.position - _rest[B_HIPS]) / maxf(0.01, _h) if from_nodes else _base_hip
	_fade_bones = bones
	_fade = 0.0
	_fade_span = maxf(0.01, seconds)
	_still = false


var _act_n := 0

## Plays a clip once over whatever the body is doing: a swing, a shot, a blow taken.
##   parts: "all" (the whole body), "upper" (the legs keep walking), "arms", "right" or "left"
##   mirror: left for right;  free: the arm that holds something up strikes with it
##   speed: how fast it plays (1)
##   fade: seconds to get into it (0.08);  out: seconds to get back out of it (0.2)
##   hold: stays on its last frame until stop() or the next play()
##   from, to: the part of the clip to play, in the clip's own seconds
##   land: [clip seconds, real seconds]: the clip is hurried or slowed so that its moment (say,
##         where the blade lands) comes exactly this long after it starts; after it, `speed`
func play(clip: String, opts := {}) -> void:
	if not CLIPS.has(clip) or hips == null:
		return
	_act_n += 1
	_act = {"clip": clip, "id": _act_n, "t": 0.0, "speed": float(opts.get("speed", 1.0)),
		"parts": str(opts.get("parts", "all")), "out": float(opts.get("out", 0.2)), "hold": bool(opts.get("hold", false)),
		"mirror": bool(opts.get("mirror", false)), "free": bool(opts.get("free", false)),
		"from": float(opts.get("from", 0.0)), "end": float(opts.get("to", CLIPS.length(clip))), "land": opts.get("land", [])}
	_fade_time = float(opts.get("fade", 0.08))
	_still = false


## Ends the action early (or lets go of one that holds its last frame).
func stop(fade := 0.2) -> void:
	if _act.is_empty():
		return
	_act = {}
	_fade_time = fade
	_still = false


## Whether the action playing has the legs too, so the body can't get about while it does.
func whole_action() -> bool:
	return not _act.is_empty() and not PARTS.has(_act.parts)


## The clip playing over the body just now, or "".
func playing() -> String:
	return str(_act.get("clip", ""))


## Where in its clip the action is, in the clip's own seconds.
func _act_at() -> float:
	var t := float(_act.t)
	var from := float(_act.from)
	var land: Array = _act.land
	if land.size() == 2 and float(land[1]) > 0.0:
		var mark := float(land[0]) - from
		if t < float(land[1]):
			return from + t / float(land[1]) * mark
		return minf(float(_act.end), float(land[0]) + (t - float(land[1])) * float(_act.speed))
	return minf(float(_act.end), from + t * float(_act.speed))


## How much of `phase` one metre of ground turns, so the feet keep up with the floor: a body's
## owner adds speed * delta * stride_rate() to its phase. `run` 0 walking .. 1 running.
func stride_rate(run := 0.0) -> float:
	var stretch := float(gait.get("stretch", 1.0))
	var walk: String = gait.back if backing else gait.walk
	var rate := TAU / maxf(0.2, CLIPS.stride(walk) * _h * (1.0 if backing else stretch))
	if run > 0.0 and not backing:
		rate = lerpf(rate, TAU / maxf(0.2, CLIPS.stride(gait.run) * _h), clampf(run, 0.0, 1.0))
	return rate


## Puts something in the right hand (a weapon): it follows the hand through every clip. `grip`
## is how it sits in the hand: the hand's own space has -y along the fingers and -z out of the palm's
## front (the way the body faces with the arm hanging).
func hold_item(thing: Node3D, grip := Transform3D.IDENTITY) -> void:
	drop_item()
	if thing == null or hand_r == null:
		return
	_held = thing
	_held_grip = grip
	if thing.get_parent() != null:
		thing.get_parent().remove_child(thing)
	hand_r.add_child(thing)
	thing.transform = grip
	_still = false


## Shows or hides one of the body's meshes by name ("Book": the reporter's notebook).
func show_part(mesh_name: String, on: bool) -> void:
	var mi := get_node_or_null(mesh_name) as MeshInstance3D
	if mi != null:
		mi.visible = on


## Takes it out of the hand again (and frees it).
func drop_item() -> void:
	if _held != null and is_instance_valid(_held):
		_held.queue_free()
	_held = null


func held_item() -> Node3D:
	return _held if _held != null and is_instance_valid(_held) else null


## The clips carry their own rise and fall and their own lean now; these stay for whoever asks.
func stride_bob(_phase: float, _run := 0.0) -> float:
	return 0.0


static func run_lean(_run: float) -> float:
	return 0.0


# ---------------------------------------------------------------- on the floor

## The ways a body gets up off the floor. Each is a list of [time, pose]: time runs from 0 (face
## down on the floor) to 1 (standing), and a pose is what _key() returns.
##   push:  hands under the shoulders, up onto hands and knees, one foot under, then stand
##   pike:  the hips come up first, hands and feet on the floor, and the body unrolls, head last
##   kneel: up onto the knees, upright, as if at prayer, then one foot and stand
##   fall:  the way down (played backwards from 1): the knees go, then the hands, then the face
const FLOOR_STYLES := ["push", "pike", "kneel"]

## Poses the whole body on its way between the floor and standing: `t` 0 lying face down, head
## away along -z with the feet where the body stands, 1 upright. `style` is one of FLOOR_STYLES or
## "fall"; `twitch` shakes the hands and head a little (something on the floor coming back).
## While a floor pose holds, animate() leaves the body alone; stand_clear() hands it back.
func floor_pose(t: float, style := "push", twitch := 0.0) -> void:
	if hips == null:
		return
	if style == "beast" and _lie.is_empty():
		_ready_poses()
		_lie = _lie_of("beast_death", 1.3, false)
	if not _lie.is_empty() and not _measuring and style != "fall":
		_from_lie(t, style, twitch)
		return
	if not _posed and style == "fall" and t > 0.5 and not _pose.is_empty() and not _measuring:
		# Going down out of a walk or a blow: the fall starts from that pose, not from attention
		for i in BONES:
			_from[i] = _nodes[i].quaternion
		_fall_mix = 1.0
	_posed = true
	_still = false
	_act = {}
	_source = "floor"
	_act_source = ""
	if face != null and (face.shape != "" or face.lids != 0 or face.open > 0.0 or face.speaking()):
		_shut_face()
	hand_l.quaternion = Quaternion.IDENTITY
	hand_r.quaternion = Quaternion.IDENTITY
	var keys := _floor_keys(style)
	t = clampf(t, 0.0, 1.0)
	var a: Array = keys[0]
	var b: Array = keys[keys.size() - 1]
	for i in keys.size() - 1:
		if t >= float(keys[i][0]) and t <= float(keys[i + 1][0]):
			a = keys[i]
			b = keys[i + 1]
			break
	var span := maxf(0.0001, float(b[0]) - float(a[0]))
	var u := clampf((t - float(a[0])) / span, 0.0, 1.0)
	u = lerpf(u, u * u * (3.0 - 2.0 * u), 0.7)   # each stage eases in and out, but never stops dead
	var pa: Dictionary = a[1]
	var pb: Dictionary = b[1]
	var nodes := {"hips": hips, "chest": chest, "head": head_node, "arm_l": arm_l, "arm_r": arm_r,
		"fore_l": fore_l, "fore_r": fore_r, "leg_l": leg_l, "leg_r": leg_r, "shin_l": shin_l,
		"shin_r": shin_r, "foot_l": foot_l, "foot_r": foot_r}
	for n in nodes:
		var va: Vector3 = pa[n]
		var vb: Vector3 = pb[n]
		(nodes[n] as Node3D).rotation = va.lerp(vb, u)
	var at: Vector3 = (pa["at"] as Vector3).lerp(pb["at"], u)
	hips.position = Vector3(0.0, at.y, at.z)
	if _prone_fix == INF:
		_prone_fix = _measure_prone()
		floor_pose(t, style, twitch)
		return
	# Flat out, the lowest point of the body rests on the floor, whatever this person wears
	_down = clampf(1.0 - (at.y - 0.11) / maxf(0.01, _hip_y - 0.11), 0.0, 1.0)
	hips.position.y += _prone_fix * _down
	if t > 0.0 and t < 1.0:
		_clear_floor()
	if twitch != 0.0:
		fore_l.rotation.z += twitch * 0.5
		fore_r.rotation.x += twitch * 0.8
		head_node.rotation.y += twitch * 0.6
		shin_r.rotation.x -= absf(twitch) * 0.6
	if _fall_mix > 0.0 and not _measuring:
		if style != "fall":
			_fall_mix = 0.0
		else:
			var w := _fall_mix * _fall_mix * (3.0 - 2.0 * _fall_mix)
			for i in BONES:
				_nodes[i].quaternion = _nodes[i].quaternion.slerp(_from[i], w)
			_fall_mix = maxf(0.0, _fall_mix - 0.1)


## Going down the way a clip has it (fall_kneel, fall_back, ...), and lying however that left them.
## {"q": every bone's turn, "hip": where the hips are, "front": face down}. {} for the lie of the
## hand-keyed poses, face down with the arms up by the head.
var _lie := {}
var _fall_clip := ""
var _fall_span := Vector2.ZERO
var _fall_flip := false
## How thick the body is round each joint, and how far past the last joint a head, a hand and a
## foot go on (a body of height 1): what has to stay above the floor (tools/anim/bake_clips.gd).
const THICK := {B_HIPS: 0.115, B_CHEST: 0.115, B_HEAD: 0.10, B_FORE_L: 0.05, B_FORE_R: 0.05, B_SHIN_L: 0.06, B_SHIN_R: 0.06,
	B_FOOT_L: 0.05, B_FOOT_R: 0.05, B_HAND_L: 0.035, B_HAND_R: 0.035}
const PAST := {B_HEAD: Vector3(0, 0.12, 0), B_HAND_L: Vector3(0, -0.10, 0), B_HAND_R: Vector3(0, -0.10, 0),
	B_FOOT_L: Vector3(0, -0.06, -0.12), B_FOOT_R: Vector3(0, -0.06, -0.12)}


## Falls whose clip stops as they land, limbs still in the air: how they come to rest after it
## ([clip, the moment of it they lie as, how much of the fall the first clip takes]).
const RESTS := {"fall_blown": ["fall_back", 2.10, 0.62]}


## Starts a fall that follows `clip` from `span.x` to `span.y` seconds of it: fall_at() takes it there.
func start_fall(clip: String, span: Vector2, mirror := false) -> void:
	if hips == null or not CLIPS.has(clip):
		return
	_ready_poses()
	for i in BONES:
		_from[i] = _nodes[i].quaternion
	_from_hip = (hips.position - _rest[B_HIPS]) / maxf(0.01, _h)
	_fall_clip = clip
	_fall_span = span
	_fall_flip = mirror
	_lie = _lie_of(clip, span.y, mirror)
	if RESTS.has(clip):
		var slack := _lie_of(RESTS[clip][0], RESTS[clip][1], mirror)
		slack.hip = Vector3(_lie.hip.x, slack.hip.y, _lie.hip.z)
		_lie = slack
	_shut_face()
	_posed = true
	_still = false
	_act = {}
	_source = "floor"
	_act_source = ""


## Lying as `clip` ends, straight away (someone who was already on the floor).
func lie_as(clip: String, at: float, mirror := false) -> void:
	if hips == null or not CLIPS.has(clip):
		return
	_ready_poses()
	_lie = _lie_of(clip, at, mirror)
	floor_pose(0.0)


## Someone lying face down, picked up by the shoulders and the shins: `u` from 0, as they lie, to 1,
## hanging between the two, `up` metres off the floor. The arms and the head hang; the middle sags.
func hang(u: float, up: float, sway := 0.0) -> void:
	if _lie.is_empty():
		return
	var q: Array[Quaternion] = []
	q.append_array(_lie.q)
	var flat: Quaternion = _lie.q[B_HIPS]
	var yaw := Basis(Vector3.UP, 0.0)
	var along := flat * Vector3.UP               # from the hips to the head, as they lie
	yaw = Basis.looking_at(Vector3(along.x, 0, along.z).normalized(), Vector3.UP)
	var level := (yaw * Basis(Vector3.RIGHT, -PI / 2)).get_rotation_quaternion()
	q[B_HIPS] = level * Quaternion.from_euler(Vector3(-0.12, 0, sway))
	q[B_CHEST] = Quaternion.from_euler(Vector3(0.30, 0, 0))
	q[B_HEAD] = Quaternion.from_euler(Vector3(-0.55, 0.25, sway))
	var trunk := q[B_HIPS] * q[B_CHEST]
	for left in [true, false]:
		var a := B_ARM_L if left else B_ARM_R
		var s := -1.0 if left else 1.0
		q[a] = trunk.inverse() * (yaw.get_rotation_quaternion() * Quaternion.from_euler(Vector3(0.20 + sway * 2.0, 0, s * 0.10)))
		q[a + 1] = Quaternion.from_euler(Vector3(0.12, 0, 0))
		q[B_HAND_L if left else B_HAND_R] = Quaternion.IDENTITY
		var l := B_LEG_L if left else B_LEG_R
		q[l] = Quaternion.from_euler(Vector3(0.20, 0, s * 0.03))
		q[l + 1] = Quaternion.from_euler(Vector3(-0.16, 0, 0))
		q[l + 2] = Quaternion.from_euler(Vector3(-0.5, 0, 0))
	for i in BONES:
		q[i] = (_lie.q[i] as Quaternion).slerp(q[i], u)
	_put(q, (_lie.hip as Vector3) + Vector3(0, up, 0))
	_posed = true
	_still = false


## How a body lies at the end of a clip, brought to rest on the floor whatever it wears.
func _lie_of(clip: String, at: float, mirror: bool) -> Dictionary:
	var hip := CLIPS.sample(clip, at, _mix, BONES, mirror)
	var q: Array[Quaternion] = []
	q.append_array(_mix)
	var was: Array[Quaternion] = []
	for n in _nodes:
		was.append(n.quaternion)
	var was_at := hips.position
	var place := _rest[B_HIPS] + hip * _h
	_put(q, place)
	_lay_held_flat(q)
	var low := INF
	for p in posed_points():
		low = minf(low, p.y)
	if low != INF:
		place.y += 0.004 - low
	_put(was, was_at)
	# Face down if the front of the chest looks at the floor
	var front := ((q[B_HIPS] * q[B_CHEST]) * Vector3.FORWARD).y < 0.0
	return {"q": q, "hip": place, "front": front}


## What someone lying down still has in a hand (a clipboard, a notebook) lies flat by them, the
## forearm rolled over with it; on its edge it held the whole body up off the floor.
func _lay_held_flat(q: Array[Quaternion]) -> void:
	for fore: int in _in_hand:
		var mi := get_node_or_null(str(_in_hand[fore][0])) as MeshInstance3D
		if mi == null or not mi.visible:
			continue
		var was := q[fore]
		var best := -INF
		for step in range(-9, 10):
			var roll := deg_to_rad(15.0 * step)
			var turned := was * Quaternion(Vector3.UP, roll)
			_nodes[fore].quaternion = turned
			_pose_bone(fore)
			var low := INF
			for at: Vector3 in _in_hand[fore][1]:
				low = minf(low, (_bone_now * at).y)
			low -= absf(roll) * 0.01   # no further than it has to
			if low > best:
				best = low
				q[fore] = turned
		_nodes[fore].quaternion = q[fore]


var _in_hand := {}    # forearm: [the mesh it is part of, its corners], for what is built into a hand
var _bone_now := Transform3D.IDENTITY


## Where bone `b` takes a corner of the body, with the nodes as they are.
func _pose_bone(b: int) -> void:
	var t := Transform3D.IDENTITY
	var n: Node3D = _nodes[b]
	while n != self:
		t = n.transform * t
		n = n.get_parent()
	_bone_now = t * _skin.get_bind_pose(b)


func _put(q: Array[Quaternion], at: Vector3) -> void:
	for i in BONES:
		_nodes[i].quaternion = q[i]
	hips.position = at


## `u` of the way down (0 on its feet .. 1 lying), out of whatever it was doing.
func fall_at(u: float) -> void:
	if _fall_clip == "" or _lie.is_empty():
		return
	u = clampf(u, 0.0, 1.0)
	var part := float(RESTS[_fall_clip][2]) if RESTS.has(_fall_clip) else 1.0
	var c := minf(u / part, 1.0)
	var hip := CLIPS.sample(_fall_clip, lerpf(_fall_span.x, _fall_span.y, c), _pose, BONES, _fall_flip)
	var w := smoothstep(0.0, 0.22, c)
	for i in BONES:
		_pose[i] = _from[i].slerp(_pose[i], w)
	hip = _from_hip.lerp(hip, w)
	for b: int in _in_hand:
		_pose[b] = _pose[b].slerp(_lie.q[b], smoothstep(0.55, 1.0, u))
	if u > part:
		var slack := smoothstep(part, 1.0, u)
		for i in BONES:
			_pose[i] = _pose[i].slerp(_lie.q[i], slack)
		hip = hip.lerp(((_lie.hip as Vector3) - _rest[B_HIPS]) / _h, slack)
	_lay(_rest[B_HIPS] + hip * _h, u)


## Puts `_pose` on the body with the hips at `at`, and nothing of it under the floor: near the end
## (`rest` to 1) that is the exact measure of what this one wears, before it the joints' thickness.
func _lay(at: Vector3, rest: float) -> void:
	_pose_places((at - _rest[B_HIPS]) / _h)
	var low := 0.0
	for b: int in THICK:
		var y := _gp[b].y
		low = minf(low, y - float(THICK[b]) * _h)
		if PAST.has(b):
			low = minf(low, y + (_gq[b] * (PAST[b] as Vector3)).y * _h - (float(THICK[b]) * _h if b == B_HEAD else 0.02))
	at.y -= low
	if rest > 0.6:
		at.y = lerpf(at.y, (_lie.hip as Vector3).y, smoothstep(0.6, 1.0, rest))
	_put(_pose, at)
	_down = clampf(1.0 - (at.y - 0.11) / maxf(0.01, _hip_y - 0.11), 0.0, 1.0)
	if rest >= 1.0:
		_down = 1.0


## The ways up for someone lying on their back: [clip, from, to]. "grave": an arm goes up first,
## then the rest of them after it.
const RISES := {"grave": ["rise_grave", 1.10, 3.6], "back": ["rise_back", 0.0, 1.54]}

## Up from however the fall left them (floor_pose, when there was one). Someone face down gets up the
## hand-keyed way, out of the way they lay; someone on their back has clips for it.
func _from_lie(t: float, style: String, twitch: float) -> void:
	_posed = true
	_still = false
	_act = {}
	_source = "floor"
	_act_source = ""
	var q: Array[Quaternion] = []
	q.append_array(_lie.q)
	var at: Vector3 = _lie.hip
	var way: Array = RISES[style if RISES.has(style) else ("back" if style == "pike" else "grave")]
	if _stir > 0.0 and not _lie.front:
		CLIPS.sample(way[0], lerpf(0.0, way[1], _stir), _mix)
		var up := smoothstep(0.0, 1.0, _stir)
		for i: int in PARTS.arms + [B_HEAD]:
			q[i] = q[i].slerp(_mix[i], up)
	if t <= 0.0:
		_put(q, at)
		_down = 1.0
	elif style == "beast":
		# Over onto its front and up on its hands in one roll: low, then on all fours
		var hip := CLIPS.sample("beast_bow", lerpf(1.6, CLIPS.length("beast_bow"), smoothstep(0.3, 1.0, t)), _pose, BONES)
		var w := smoothstep(0.0, 0.6, t)
		for i in BONES:
			_pose[i] = q[i].slerp(_pose[i], w)
		_lay(at.lerp(_rest[B_HIPS] + hip * _h, w), 0.0)
	elif not _lie.front:
		var hip := CLIPS.sample(way[0], lerpf(way[1], way[2], t), _pose, BONES, _lie.get("flip", false))
		var w := smoothstep(0.0, 0.25, t)
		for i in BONES:
			_pose[i] = q[i].slerp(_pose[i], w)
		_lay(at.lerp(_rest[B_HIPS] + hip * _h, w), 0.0)
	else:
		var keep := _lie
		_lie = {}
		floor_pose(t, style if style in FLOOR_STYLES else "push")
		_lie = keep
		var w := 1.0 - smoothstep(0.0, 0.24, t)
		if w > 0.0:
			for i in BONES:
				_nodes[i].quaternion = _nodes[i].quaternion.slerp(q[i], w)
			hips.position = hips.position.lerp(at, w)
	if twitch != 0.0:
		fore_l.rotation.z += twitch * 0.5
		fore_r.rotation.x += twitch * 0.8
		head_node.rotation.y += twitch * 0.6
		shin_r.rotation.x -= absf(twitch) * 0.6


## Where the hips are at the start of `clip`, in the model's space.
func hips_of(clip: String) -> Vector3:
	return _rest[B_HIPS] + CLIPS.sample(clip, 0.0, _mix, BONES) * _h


## Where the feet and the top of the head are along the body, lying as it does (z, in the model's space).
func lie_span() -> Vector2:
	if _lie.is_empty():
		return Vector2(0.0, -1.75)
	_pose.assign(_lie.q)
	_pose_places(((_lie.hip as Vector3) - _rest[B_HIPS]) / _h)
	return Vector2((_gp[B_FOOT_L].z + _gp[B_FOOT_R].z) * 0.5, (_gp[B_HEAD] + _gq[B_HEAD] * Vector3(0, 0.25 * _h, 0)).z)


## Moves the place the body lies, against the root it hangs from (whoever carries it has moved the
## other way), and turns it round if `about`.
func shift_lie(by: Vector3, about := false) -> void:
	if _lie.is_empty():
		return
	if about:
		var half := Quaternion(Vector3.UP, PI)
		_lie.q[0] = (half * (_lie.q[0] as Quaternion)).normalized()
		_lie.hip = half * (_lie.hip as Vector3)
	_lie.hip = (_lie.hip as Vector3) + by


## Nothing goes through the floor on the way down or up: a hand or a foot the pose would push
## under it is turned back at the shoulder or the ankle until it clears, and if a knee or an
## ankle is still under, the whole body comes up by that much.
func _clear_floor() -> void:
	if not is_inside_tree():
		return
	if _hand_drop == 0.0:
		_measure_limbs()
	var inv := global_transform.affine_inverse()
	var hand := Vector3(0, -_hand_drop, 0)
	var toe := Vector3(0, -_sole_drop, -0.15)
	var heel := Vector3(0, -_sole_drop, 0.05)
	var jobs := [[fore_l, hand, arm_l], [fore_r, hand, arm_r], [foot_l, toe, foot_l], [foot_r, toe, foot_r],
		[foot_l, heel, foot_l], [foot_r, heel, foot_r]]
	var held := Vector3(0, -_hand_drop, -0.14)   # whatever a bent arm holds sticks out past the hand
	if _bent_rot.has("left"):
		jobs.append([fore_l, held, arm_l])
	if _bent_rot.has("right"):
		jobs.append([fore_r, held, arm_r])
	for job in jobs:
		var node: Node3D = job[0]
		var point: Vector3 = job[1]
		var joint: Node3D = job[2]
		for n in 5:
			var y := (inv * node.global_transform * point).y
			if y >= 0.0:
				break
			var step := clampf(-y / 0.3, 0.02, 0.4)
			joint.rotation.x += step
			if (inv * node.global_transform * point).y <= y:
				joint.rotation.x -= step * 2.0
				if (inv * node.global_transform * point).y <= y:
					joint.rotation.x += step
					break
	var low := 0.0
	for job in jobs:
		low = minf(low, (inv * (job[0] as Node3D).global_transform * (job[1] as Vector3)).y)
	for joint: Node3D in [shin_l, shin_r, foot_l, foot_r, fore_l, fore_r]:
		low = minf(low, (inv * joint.global_position).y - 0.055)
	hips.position.y -= low


## How far below the elbow the hand ends, and below the ankle the sole.
func _measure_limbs() -> void:
	_hand_drop = 0.3
	_sole_drop = 0.08
	if _skin == null:
		return
	var elbow := _skin.get_bind_pose(B_FORE_L).affine_inverse().origin.y
	var ankle := _skin.get_bind_pose(B_FOOT_L).affine_inverse().origin.y
	var mi := get_node_or_null("Mesh") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var arrays := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var lowest := elbow
	for v in verts.size():
		if bones[v * 4] == B_FORE_L or bones[v * 4] == B_HAND_L:
			lowest = minf(lowest, verts[v].y)
	_hand_drop = maxf(0.1, elbow - lowest)
	_sole_drop = maxf(0.02, ankle)


## How far the body has to come up, lying flat, for its lowest point to touch the floor.
func _measure_prone() -> float:
	_prone_fix = 0.0
	_measuring = true
	floor_pose(0.0, "push")
	_measuring = false
	var low := INF
	for p in posed_points():
		low = minf(low, p.y)
	return 0.0 if low == INF else 0.004 - low


var _measuring := false


## Back on its feet: animate() takes the body again.
func stand_clear() -> void:
	if not _posed:
		return
	_posed = false
	_down = 0.0
	_go = 0.0
	_stir = 0.0
	_lie = {}
	_feet_live = false
	if not _pose.is_empty():
		_freeze(0.3, ALL, true)   # the walk takes the body back over a moment, not in one frame
		_source = "floor"


## Whoever posed the nodes by hand is done: animate() goes on from there, over `seconds`.
func take_over(seconds := 0.3) -> void:
	_ready_poses()
	_freeze(seconds, ALL, true)
	_source = "by hand"
	_act_source = ""
	_feet_live = false


## 0 standing .. 1 flat on the floor, from where the hips are (for whoever needs to know).
func floor_amount() -> float:
	if hips == null:
		return 0.0
	return _down if _posed else 0.0


func _floor_keys(style: String) -> Array:
	if _floor_cache.has(style):
		return _floor_cache[style]
	var h := _h
	var side := 1.0 if _quirk > PI else -1.0   # which cheek is on the floor
	var low := 0.105 + _shell_pad
	var L := 0.43 * h    # thigh
	var z0 := Vector3.ZERO
	# Face down: arms up by the head, one knee a little bent, the head turned to one side
	var prone := _key(low, -_hip_y, -PI / 2, 0.0, Vector3(0.0, 1.15 * side, 0.0),
		Vector3(0.1, 0, -1.25), Vector3(0.2, 0, -1.45), Vector3(0.05, 0, 1.0), Vector3(0.3, 0, 1.7),
		Vector3(0, 0, -0.10), -0.05, -0.9, Vector3(0.0, 0, 0.16), -0.22, -0.9)
	# Hands flat by the shoulders, elbows up, the chest just off the floor
	var hands := _key(low + 0.01, -_hip_y, -PI / 2, 0.28, Vector3(0.55, 0.3 * side, 0.0),
		Vector3(-0.55, 0, -0.45), Vector3(2.0, 0, 0.0), Vector3(-0.55, 0, 0.45), Vector3(2.0, 0, 0.0),
		Vector3(0, 0, -0.08), -0.05, 0.5, Vector3(0, 0, 0.10), -0.08, 0.5)
	# On hands and knees
	var fours := _key(L + 0.06, -_hip_y + L, -1.31, 0.0, Vector3(0.85, 0.0, 0.0),
		Vector3(1.31, 0, -0.06), Vector3(0.06, 0, 0), Vector3(1.31, 0, 0.06), Vector3(0.06, 0, 0),
		Vector3(1.31, 0, -0.05), -PI / 2, 0.6, Vector3(1.31, 0, 0.05), -PI / 2, 0.6)
	# One foot under, the other knee still down, a hand on the knee
	var lunge := _key(0.47 * h, -0.30 * h, -0.50, 0.05, Vector3(0.40, 0.0, 0.0),
		Vector3(0.70, 0, -0.10), Vector3(0.25, 0, 0), Vector3(1.20, 0, 0.12), Vector3(0.55, 0, 0),
		Vector3(0.19, 0, -0.04), -1.26, -0.6, Vector3(1.75, 0, 0.04), -2.11, 0.86)
	# Most of the way up, still bent over the front leg
	var rise := _key(0.78 * h, -0.10 * h, -0.28, 0.06, Vector3(0.22, 0.0, 0.0),
		Vector3(0.35, 0, -0.08), Vector3(0.30, 0, 0), Vector3(0.45, 0, 0.08), Vector3(0.35, 0, 0),
		Vector3(0.10, 0, 0), -0.55, 0.25, Vector3(0.80, 0, 0), -0.95, 0.40)
	var stand := _key(_hip_y, 0.0, 0.0, 0.0, z0, Vector3(0, 0, -0.05), Vector3(0.1, 0, 0),
		Vector3(0, 0, 0.05), Vector3(0.1, 0, 0), z0, 0.0, 0.0, z0, 0.0, 0.0)
	for arm in ["fore_l", "fore_r"]:
		if _bent_rot.has("left" if arm == "fore_l" else "right"):
			stand[arm] = _bent_rot["left" if arm == "fore_l" else "right"]
	var keys := []
	match style:
		"pike":
			# Hips up first, hands and feet on the floor; then the hands leave and the body unrolls
			# from the waist, arms hanging, and the head comes up last of all
			var tucked: Dictionary = hands.duplicate()
			tucked["foot_l"] = Vector3(0.7, 0, 0)
			tucked["foot_r"] = Vector3(0.7, 0, 0)
			var pike := _key(0.78 * h, -0.36 * h, -2.2, 0.0, Vector3(-0.35, 0.0, 0.0),
				Vector3(2.85, 0, -0.08), Vector3(0.05, 0, 0), Vector3(2.85, 0, 0.08), Vector3(0.05, 0, 0),
				Vector3(1.72, 0, -0.03), -0.05, 0.48, Vector3(1.72, 0, 0.03), -0.05, 0.48)
			var hang := _key(0.87 * h, -0.07 * h, -1.15, -0.25, Vector3(-0.55, 0.0, 0.0),
				Vector3(1.40, 0, -0.05), Vector3(0.10, 0, 0), Vector3(1.40, 0, 0.05), Vector3(0.10, 0, 0),
				Vector3(1.05, 0, 0), -0.10, 0.10, Vector3(1.05, 0, 0), -0.10, 0.10)
			var droop := _key(0.895 * h, 0.0, -0.22, -0.12, Vector3(-0.50, 0.0, 0.0),
				Vector3(0.34, 0, -0.05), Vector3(0.10, 0, 0), Vector3(0.34, 0, 0.05), Vector3(0.10, 0, 0),
				Vector3(0.22, 0, 0), -0.04, 0.0, Vector3(0.22, 0, 0), -0.04, 0.0)
			keys = [[0.0, prone], [0.14, tucked], [0.42, pike], [0.68, hang], [0.88, droop], [1.0, stand]]
		"kneel":
			# Up onto the knees and upright, hands hanging, looking at you
			var knees := _key(L + 0.06, -_hip_y + L, -0.06, 0.0, Vector3(0.18, 0.0, 0.0),
				Vector3(0.0, 0, -0.08), Vector3(0.25, 0, 0), Vector3(0.0, 0, 0.08), Vector3(0.25, 0, 0),
				Vector3(0.06, 0, -0.05), -PI / 2, -0.7, Vector3(0.06, 0, 0.05), -PI / 2, -0.7)
			var up: Dictionary = lunge.duplicate()
			up["hips"] = Vector3(-0.15, 0, 0)
			up["leg_l"] = Vector3(-0.16, 0, -0.04)
			up["leg_r"] = Vector3(1.40, 0, 0.04)
			up["arm_l"] = Vector3(0.10, 0, -0.08)
			up["arm_r"] = Vector3(0.95, 0, 0.12)
			keys = [[0.0, prone], [0.13, hands], [0.31, fours], [0.52, knees], [0.72, up], [0.87, rise], [1.0, stand]]
		"fall":
			# The knees go and the hands come out: down onto them, then flat
			var buckle := _key(0.50 * h, -0.20 * h, -0.55, 0.10, Vector3(0.30, 0.0, 0.0),
				Vector3(1.05, 0, -0.25), Vector3(0.45, 0, 0), Vector3(1.20, 0, 0.20), Vector3(0.35, 0, 0),
				Vector3(0.95, 0, -0.04), -1.95, -0.5, Vector3(1.10, 0, 0.04), -2.05, -0.5)
			keys = [[0.0, prone], [0.25, hands], [0.62, buckle], [1.0, stand]]
		_:
			keys = [[0.0, prone], [0.20, hands], [0.45, fours], [0.70, lunge], [0.86, rise], [1.0, stand]]
	_floor_cache[style] = keys
	return keys


## One floor pose: where the hips are (height, and how far along -z... +z), how they pitch, the
## chest's arch, the head, then each arm and forearm, then each leg, knee and foot.
func _key(hip_y: float, hip_z: float, pitch: float, arch: float, head: Vector3,
		al: Vector3, fl: Vector3, ar: Vector3, fr: Vector3,
		ll: Vector3, sl: float, tl: float, lr: Vector3, sr: float, tr: float) -> Dictionary:
	return {"at": Vector3(0.0, hip_y, hip_z), "hips": Vector3(pitch, 0, 0), "chest": Vector3(arch, 0, 0),
		"head": head, "arm_l": al, "fore_l": fl, "arm_r": ar, "fore_r": fr,
		"leg_l": ll, "shin_l": Vector3(sl, 0, 0), "foot_l": Vector3(tl, 0, 0),
		"leg_r": lr, "shin_r": Vector3(sr, 0, 0), "foot_r": Vector3(tr, 0, 0)}


## The box round the whole body as it is posed right now, in the model's own space. (A skinned
## mesh's own box is the standing one, whatever the pose.) Slow: for tests and for laying a body
## on the floor, not for every frame.
func posed_aabb() -> AABB:
	var pts := posed_points()
	if pts.is_empty():
		return AABB()
	var box := AABB(pts[0], Vector3.ZERO)
	for at in pts:
		box = box.expand(at)
	return box


## Every corner of the body as it is posed right now, in the model's own space (the graphics card
## does this bending when it draws; this does the same sum by hand, for tests).
func posed_points() -> PackedVector3Array:
	sync()
	var out := PackedVector3Array()
	var bone_xf: Array[Transform3D] = []
	for i in _nodes.size():
		bone_xf.append(_rig.get_bone_global_pose(i) * _skin.get_bind_pose(i))
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", false, false):
		if not mi.visible or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var arrays := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		for v in verts.size():
			var at := Vector3.ZERO
			for j in 4:
				var w := weights[v * 4 + j]
				if w > 0.0:
					at += (bone_xf[bones[v * 4 + j]] * verts[v]) * w
			out.append(at)
	return out


## How many triangles this person is made of.
func triangle_count() -> int:
	var n := 0
	for mi in find_children("*", "MeshInstance3D", true, false):
		n += (mi as MeshInstance3D).mesh.get_faces().size() / 3
	return n


# ---------------------------------------------------------------- the rig

func _begin(h: float, w: float) -> void:
	severed = []
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_parts = {}
	_bent = {}
	_bent_rot = {}
	_in_hand = {}
	_unbend = {}
	_floor_cache = {}
	_swing = 1.0
	_shell_pad = 0.0
	_shell_col = Color(0, 0, 0, 0)
	_skirt_top = -1.0
	_torso_done = false
	_v_low = -1
	_posed = false
	_act = {}
	_source = ""
	_act_source = ""
	_fade = 1.0
	_still = false
	_held = null
	face = null
	_face_args = []
	stance = ""
	carry = {}
	second_grip = Vector3.INF
	_feet_live = false
	_give = Vector3.ZERO
	_give_v = Vector3.ZERO
	_lie = {}
	_h = h
	_w = w
	_hip_y = 0.90 * h
	_shoulder_y = _hip_y + 0.50 * h
	_head = Vector3(0, _shoulder_y + 0.20, 0)
	_quirk = fposmod(float(hash("%s:%.3f:%.3f:%s" % [kind, h, w, str(look.get("number", look.get("hair", "")))]) % 6283) / 1000.0, TAU)
	_img = Image.create(ATLAS, ATLAS, false, Image.FORMAT_RGBA8)
	_img.fill(Color.WHITE)
	_make_rig()


## The skeleton, and a plain node for every bone. Everything outside this file (and animate)
## turns the nodes; sync() copies them onto the bones, which carry the skin.
func _make_rig() -> void:
	_rig = Skeleton3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	_skin = Skin.new()
	_nodes = []
	_rest = []
	_sent_p = []
	_sent_q = []
	var sx := 0.20 * _w + 0.04
	var sy := _shoulder_y - 0.02
	var lx := 0.085 * _w
	hips = _bone("Hips", null, Vector3(0, _hip_y, 0))
	chest = _bone("Chest", hips, Vector3(0, _hip_y + 0.10, 0))
	head_node = _bone("Neck", chest, Vector3(0, _shoulder_y + 0.08, 0))
	arm_l = _bone("ArmL", chest, Vector3(-sx, sy, 0))
	fore_l = _bone("ForeL", arm_l, Vector3(-sx, sy + _elbow(), 0))
	arm_r = _bone("ArmR", chest, Vector3(sx, sy, 0))
	fore_r = _bone("ForeR", arm_r, Vector3(sx, sy + _elbow(), 0))
	leg_l = _bone("LegL", hips, Vector3(-lx, _hip_y, 0))
	shin_l = _bone("ShinL", leg_l, Vector3(-lx, _hip_y + _knee(), 0))
	foot_l = _bone("FootL", shin_l, Vector3(-lx, _hip_y + _ankle(), 0))
	leg_r = _bone("LegR", hips, Vector3(lx, _hip_y, 0))
	shin_r = _bone("ShinR", leg_r, Vector3(lx, _hip_y + _knee(), 0))
	foot_r = _bone("FootR", shin_r, Vector3(lx, _hip_y + _ankle(), 0))
	var wrist := -0.565 * _h if _elbow() > -0.35 * _h else _elbow() * 1.9
	hand_l = _bone("HandL", fore_l, Vector3(-sx, sy + wrist, 0))
	hand_r = _bone("HandR", fore_r, Vector3(sx, sy + wrist, 0))
	jaw = _bone("Jaw", head_node, _head + Vector3(0, -0.015, 0.02))
	arm_l.rotation.z = -0.05
	arm_r.rotation.z = 0.05


func _bone(bone_name: String, parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = bone_name
	var pi := -1 if parent == null else _nodes.find(parent)
	n.position = at - (Vector3.ZERO if pi < 0 else _rest[pi])
	(self if parent == null else parent).add_child(n)
	var i := _rig.add_bone(bone_name)
	_rig.set_bone_parent(i, pi)
	_rig.set_bone_rest(i, Transform3D(Basis.IDENTITY, n.position))
	_rig.set_bone_pose_position(i, n.position)
	_skin.add_bind(i, Transform3D(Basis.IDENTITY, -at))
	_nodes.append(n)
	_rest.append(at)
	_sent_p.append(n.position)
	_sent_q.append(Quaternion.IDENTITY)
	return n


func _process(_delta: float) -> void:
	sync()


## Copies the nodes onto the bones (only the ones that moved) and returns how many it sent. A
## body that sends none costs nothing: its mesh isn't bent again and no shadow is redrawn for it.
func sync() -> int:
	if _rig == null:
		return 0
	var sent := 0
	for i in _nodes.size():
		var n: Node3D = _nodes[i]
		var p := n.position
		if not p.is_equal_approx(_sent_p[i]):
			_sent_p[i] = p
			_rig.set_bone_pose_position(i, p)
			sent += 1
		var q := n.quaternion
		if absf(q.dot(_sent_q[i])) < 0.9999995:
			_sent_q[i] = q
			_rig.set_bone_pose_rotation(i, q)
			sent += 1
	return sent


## Hangs something (a blindfold, a lantern) on the head, so it follows when the head moves. `at`
## is where it sits in the model's own space, standing.
func wear_on_head(thing: Node3D, at: Vector3) -> void:
	wear(thing, at, "head")


## The same for something worn on the chest (a clock face, a lantern at the belt), so it bends
## with the body when it falls and gets up. `part`: "head" or "chest".
func wear(thing: Node3D, at: Vector3, part := "chest") -> void:
	if thing.get_parent() != null:
		thing.get_parent().remove_child(thing)
	var on: Node3D = head_node if part == "head" else chest
	on.add_child(thing)
	thing.position = at - _rest[B_HEAD if part == "head" else B_CHEST]


## Where the knee sits below the hip, the ankle below that, and the elbow below the shoulder pivot.
func _knee() -> float:
	return -0.43 * _h


func _ankle() -> float:
	return -0.82 * _h


func _elbow() -> float:
	return -0.31 * _h


# ---------------------------------------------------------------- the body

## How far in front of the centre the chest is at height `y`.
func _front(y: float) -> float:
	var k := clampf((y - (_hip_y + 0.08)) / (_shoulder_y - _hip_y - 0.08), 0.0, 1.0)
	return lerpf(0.09, 0.104, k)


func _legs(trousers: Color, shoes: Color, bare := false) -> void:
	# The cloth: a pressed crease down the front, seams at the sides, wrinkles behind the knee
	var R := R_LEG
	var c := trousers if not bare else trousers.darkened(0.03)
	_cloth(R, c, 21, 0.03 if bare else 0.05)
	_shade(R, 0, 0, 3, 47, 0.14)
	_shade(R, 28, 0, 31, 47, 0.14)
	if bare:
		_shade(R, 14, 24, 17, 27, -0.10)   # the kneecap
		_shade(R, 13, 28, 18, 28, 0.12)
		_shade(R, 15, 30, 16, 44, -0.06)   # the shin
	else:
		_shade(R, 15, 2, 16, 44, -0.10)
		_shade(R, 7, 0, 7, 47, 0.16)
		_shade(R, 24, 0, 24, 47, 0.16)
		for row in [23, 25, 27]:
			_shade(R, 10 + (row % 3), row, 21 - (row % 2), row, 0.13)
		_shade(R, 0, 44, 31, 47, 0.22)     # the turn-up at the ankle
		_shade(R, 0, 43, 31, 43, -0.08)
	_cloth(R_SHOE, shoes, 23, 0.04)
	if bare:
		_shade(R_SHOE, 0, 0, 31, 15, 0.04)
	else:
		_shade(R_SHOE, 0, 12, 31, 15, 0.45)   # the sole
		_shade(R_SHOE, 0, 0, 31, 2, -0.14)    # light on the toe cap
		for x in [6, 9, 12]:
			_pp(R_SHOE, x, 5, shoes.lightened(0.35), 0.7)   # laces
	var kn := _knee()
	var an := _ankle()
	var tw := (0.066 if not bare else 0.056) * _w
	for side in [-1, 1]:
		var g := "leg_l" if side < 0 else "leg_r"
		var o: Vector3 = _pivot(g)
		var b0 := B_LEG_L if side < 0 else B_LEG_R
		var b1 := b0 + 1
		var slim := 0.88 if bare else 1.0
		var rings := [
			_ring(0.03, tw, 0.074 * slim, 0.076 * slim, 0.0, [b0, 1.0], 0.0),
			_ring(-0.10 * _h, tw, 0.074 * slim, 0.078 * slim, 0.0, [b0, 1.0]),
			_ring(kn + 0.06 * _h, 0.058 * slim, 0.060 * slim, 0.062 * slim, 0.0, [b0, 0.85, b1, 0.15]),
			_ring(kn, 0.054 * slim, 0.062 * slim, 0.056 * slim, -0.004, [b0, 0.5, b1, 0.5]),
			_ring(kn - 0.05 * _h, 0.051 * slim, 0.054 * slim, 0.058 * slim, 0.0, [b0, 0.15, b1, 0.85]),
			_ring(kn - 0.17 * _h, 0.052 * slim, 0.052 * slim, 0.064 * slim, 0.004, [b1, 1.0]),
			_ring(an + 0.02 * _h, 0.042 * slim, 0.044 * slim, 0.048 * slim, 0.0, [b1, 1.0], 1.0),
		]
		_set_v(rings)
		_tube(g, o, rings, 7, R, Color.WHITE, 3, 0.85)
		# The shoe (or the bare foot), on the ankle's own bone so it can roll
		_force_bone = b0 + 2
		_box_rect = R_SHOE
		var fy := -0.86 * _h
		if bare:
			_box(g, Vector3(0, fy - 0.012 * _h, -0.04), Vector3(0.085, 0.055 * _h, 0.215), Color.WHITE, Vector2(0.8, 0.6), Vector2(0, 0.035))
		else:
			_box(g, Vector3(0, fy, -0.035), Vector3(0.108, 0.08 * _h, 0.235), Color.WHITE, Vector2(0.85, 0.62), Vector2(0, 0.036))
		_box_rect = R_WHITE
		_force_bone = -1


func _torso(top: Color, hips_c: Color) -> void:
	var R := R_TORSO
	_cloth(R, top, 31, 0.045)
	var waist := _torso_row(_hip_y + 0.08)
	for y in range(waist, R.size.y):
		for x in R.size.x:
			_pp(R, x, y, hips_c.darkened(0.04 if (x + y) % 2 == 0 else 0.0))
	_torso_shading()
	_torso_done = true


## A garment worn over the torso (a coat or a jacket).
func _shell(color: Color, pad: float) -> void:
	_shell_pad = pad
	_shell_col = color
	var R := R_TORSO
	var low := _torso_row(_hip_y - 0.02)
	var keep := Image.create(ATLAS, ATLAS, false, Image.FORMAT_RGBA8)
	keep.blit_rect(_img, Rect2i(R.position.x, R.position.y + low, R.size.x, R.size.y - low), Vector2i(0, 0))
	_cloth(R, color, 37, 0.05)
	_img.blit_rect(keep, Rect2i(0, 0, R.size.x, R.size.y - low), Vector2i(R.position.x, R.position.y + low))
	_torso_shading()
	# Shoulder seams, and the seam down the back
	_shade(R, 15, 0, 15, 6, 0.18)
	_shade(R, 48, 0, 48, 6, 0.18)
	_shade(R, 0, 0, 0, low - 1, 0.20)
	_shade(R, 63, 0, 63, low - 1, 0.10)


## Shade painted into the torso: under the arms, down the sides, a little under the chest.
func _torso_shading() -> void:
	var R := R_TORSO
	for x in [14, 15, 16, 17, 47, 48, 49, 50]:
		_shade(R, x, 8, x, R.size.y - 1, 0.10 + (0.06 if x in [15, 16, 48, 49] else 0.0))
	_shade(R, 0, R.size.y - 6, 63, R.size.y - 1, 0.08)
	_shade(R, 22, 16, 41, 16, 0.05)
	_shade(R, 20, 2, 43, 4, -0.05)   # light on the shoulders


const LINING := 0.004   # how far inside a skirt's cloth its lining is

## A coat's or robe's skirt from the waist down to `hem`.
func _skirt(color: Color, hem: float, flare: float) -> void:
	var top := _hip_y + 0.10
	_skirt_top = top
	_skirt_hem = hem
	_skirt_flare = flare
	var R := R_SKIRT
	_cloth(R, color, 41, 0.05)
	# Folds: the cloth hangs in long shadows, deeper toward the hem
	var folds := RandomNumberGenerator.new()
	folds.seed = 97
	for x in [4, 11, 19, 26, 37, 44, 52, 59]:
		var start := folds.randi_range(2, 10)
		_shade(R, x, start, x, R.size.y - 1, 0.13)
		_shade(R, x + 1, start + 3, x + 1, R.size.y - 1, -0.06)
	_shade(R, 0, R.size.y - 2, 63, R.size.y - 1, 0.18)
	_shade(R, 0, 0, 63, 1, 0.10)
	_shade(R, 0, 0, 0, R.size.y - 1, 0.25)   # the vent at the back
	var pad := _shell_pad
	var long := clampf((top - hem) / (0.8 * _h), 0.0, 1.0)
	var rx0 := 0.150 * _w + pad + 0.006
	var rx1 := 0.165 * _w * flare
	var rings := [
		_ring(top, rx0, 0.092 + pad + 0.006, 0.090 + pad + 0.006, 0.0, [B_HIPS, 0.5, B_CHEST, 0.5], 0.0),
		_ring(lerpf(top, hem, 0.28), lerpf(rx0, rx1, 0.45), lerpf(0.10, 0.11 * flare, 0.5), lerpf(0.10, 0.11 * flare, 0.5), 0.003, [B_HIPS, 1.0], 0.28),
	]
	rings[1]["legs"] = 0.15
	if long > 0.45:
		var mid := _ring(lerpf(top, hem, 0.64), lerpf(rx0, rx1, 0.8), 0.11 * lerpf(1.0, flare, 0.8) + 0.008, 0.11 * lerpf(1.0, flare, 0.8), 0.005, [B_HIPS, 1.0], 0.64)
		mid["legs"] = 0.6
		rings.append(mid)
	var last := _ring(hem, rx1, 0.11 * flare + (0.010 if long > 0.45 else 0.0), 0.11 * flare, 0.005, [B_HIPS, 1.0], 1.0)
	last["legs"] = lerpf(0.2, 0.92, long)   # the cloth goes with the knee under it, or the knee comes through
	if hem < _hip_y + _knee() - 0.05:
		# A long robe's hem goes with the shins, so it lies along them when they kneel
		last["legs"] = 0.85
		last["shins"] = true
	rings.append(last)
	_tube("body", Vector3.ZERO, rings, 10, R, Color.WHITE, 0, 0.8)
	# Dark inside, so you don't see through to the room: a lining from the hem up to the ring above
	# it, closed there. It hangs from the same bones as the cloth it lines, so it goes where that
	# goes; carried by the hips alone it stayed behind when the legs lifted (tests/test_movement.gd)
	var lining := []
	for ring: Dictionary in [rings[rings.size() - 1], rings[rings.size() - 2]]:
		var in_it := ring.duplicate()
		for k in ["rx", "rzf", "rzb"]:
			in_it[k] = float(ring[k]) - LINING
		in_it["v"] = 0.5
		lining.append(in_it)
	_tube("body", Vector3.ZERO, lining, 10, R_WHITE, color.darkened(0.75), 2, 0.8, true)


## A darker band at the bottom of a robe: the hem drags on the floor.
func _hem(color: Color, _hem_y: float, _flare: float) -> void:
	var R := R_SKIRT
	for y in range(R.size.y - 4, R.size.y):
		for x in R.size.x:
			_pp(R, x, y, color.darkened(0.06 if (x + y) % 2 == 0 else 0.0))
	_shade(R, 0, R.size.y - 5, 63, R.size.y - 5, 0.2)


## Where the front of whatever is outermost sits (chest, coat or skirt) at height `y`.
func _surface_z(y: float) -> float:
	if _skirt_top < 0.0 or y > _skirt_top or y < _skirt_hem:
		return -(_front(y) + _shell_pad)
	var k := clampf((_skirt_top - y) / maxf(0.01, _skirt_top - _skirt_hem), 0.0, 1.0)
	return 0.005 - lerpf(0.11, 0.11 * _skirt_flare, k)


## A flat panel on the front between `low` and `high` (an apron, a stole, a seam, braces),
## painted onto the cloth.
func _skirt_panel(x: float, width: float, low: float, high: float, color: Color, _out := 0.0) -> void:
	_patch(x, (low + high) * 0.5, width, high - low, color)


## Paints a patch of `color` on the front of the body: `x`, `y` its middle (in metres, as the body
## stands), `w` by `h` its size. It lands on the coat, the shirt or the skirt, whichever is there.
func _patch(x: float, y: float, w: float, h: float, color: Color, alpha := 1.0) -> void:
	var cx := _col(x)
	var half := maxi(1, roundi(w / 0.0135)) * 0.5
	var x0 := roundi(cx - half)
	var x1 := maxi(x0, roundi(cx + half) - 1)
	var top := y + h * 0.5
	var bottom := y - h * 0.5
	if _skirt_top > 0.0 and bottom < _skirt_top:
		var r0 := _skirt_row(minf(top, _skirt_top))
		var r1 := maxi(r0, _skirt_row(maxf(bottom, _skirt_hem)) - (1 if h > 0.03 else 0))
		_pr(R_SKIRT, x0, r0, x1, r1, color, alpha)
	if _skirt_top < 0.0 or top > _skirt_top:
		var r0 := _torso_row(top)
		var r1 := maxi(r0, _torso_row(maxf(bottom, _skirt_top if _skirt_top > 0.0 else bottom)) - (1 if h > 0.03 else 0))
		_pr(R_TORSO, x0, r0, x1, r1, color, alpha)


## The shirt showing at the neck of a coat (a V down to `low`), or a tie down the middle of it.
func _front_strip(color: Color, low: float, width: float, _out := 0.0) -> void:
	var R := R_TORSO
	var r1 := _torso_row(low)
	if width < 0.05:
		# A tie: the knot, then the blade
		_pr(R, 31, 5, 32, r1, color)
		_pr(R, 30, 5, 33, 6, color.lightened(0.12))
		_shade(R, 32, 7, 32, r1, 0.15)
		return
	var hw := maxi(4, roundi(width / 0.0135 * 0.5) + 1)
	_v_low = r1
	_v_half = hw
	for y in range(3, r1 + 1):
		var k := 1.0 - float(y - 3) / maxf(1.0, float(r1 - 3))
		var half := maxi(1, roundi(hw * k))
		_pr(R, 32 - half, y, 31 + half, y, color.darkened(0.05 if y % 2 == 0 else 0.0))
	_shade(R, 32, 7, 32, r1, 0.10)   # the placket
	for y in range(8, r1, 4):
		_pp(R, 32, y, color.darkened(0.45))   # shirt buttons


func _lapels(color: Color) -> void:
	var R := R_TORSO
	if _v_low < 0:
		return
	for y in range(2, _v_low + 3):
		var k := 1.0 - float(y - 3) / maxf(1.0, float(_v_low - 3))
		var half := maxi(0, roundi(_v_half * clampf(k, 0.0, 1.0)))
		var wide := 3 if y < _v_low - 2 else 2
		for side in [-1, 1]:
			for i in wide:
				var x: int = 32 + side * (half + i + 1) - (1 if side > 0 else 0)
				_pp(R, x, y, color if i < wide - 1 else color.darkened(0.45))


func _belt(color: Color, y: float, height := 0.05) -> void:
	var rows := maxi(2, roundi(height / 0.013))
	if _skirt_top > 0.0 and y <= _skirt_top + 0.03:
		_pr(R_SKIRT, 0, 0, 63, rows - 1, color)
		_shade(R_SKIRT, 0, rows - 1, 63, rows - 1, 0.25)
		_shade(R_SKIRT, 0, rows, 63, rows, 0.2)
		_pr(R_SKIRT, 30, 0, 33, rows - 1, color.lightened(0.35))
		_pr(R_SKIRT, 31, 0, 32, maxi(0, rows - 2), color.darkened(0.3))
		var r0 := _torso_row(_skirt_top) - 1
		_pr(R_TORSO, 0, r0, 63, r0 + 1, color.darkened(0.1))
		return
	var r := _torso_row(y + height * 0.5)
	_pr(R_TORSO, 0, r, 63, r + rows - 1, color)
	_shade(R_TORSO, 0, r + rows - 1, 63, r + rows - 1, 0.25)
	_pr(R_TORSO, 30, r, 33, r + rows - 1, color.lightened(0.35))
	_pr(R_TORSO, 31, r, 32, r + rows - 2, color.darkened(0.3))


## A shirt worn all day: the top button undone, the points of the collar lying flat, and the tie
## pulled loose, its knot low and a little to one side (`tie` with no alpha: none).
func _open_collar(shirt: Color, skin: Color, tie: Color) -> void:
	var R := R_TORSO
	for y in range(0, 9):
		var half := maxi(0, roundi((8.0 - y) * 0.55))
		_pr(R, 32 - half, y, 31 + half, y, skin.darkened(0.10 + 0.012 * y))
		# The collar's two points, turned down along the opening, with their shadow under them
		for side in [-1, 1]:
			for i in 4:
				var x: int = 32 + side * (half + i + 1) - (1 if side > 0 else 0)
				if i < 3 - (y / 4):
					_pp(R, x, y, shirt.lightened(0.10))
				elif i == 3 - (y / 4):
					_pp(R, x, y, shirt.darkened(0.30))
	if tie.a <= 0.0:
		_shade(R, 32, 9, 32, 30, 0.12)
		for y in range(11, 30, 4):
			_pp(R, 32, y, shirt.darkened(0.45))
		return
	var end := _torso_row(_hip_y + 0.17)
	for y in range(12, end + 1):
		# The blade, widening on its way down to a blunt point
		var wide := 0 if y < 19 or y == end else 1
		_pr(R, 31 - wide, y, 32 + wide, y, tie if y % 6 != 0 else tie.lightened(0.14))
		_pp(R, 32 + wide, y, tie.darkened(0.22))
	_pr(R, 31, 9, 32, 11, tie.lightened(0.10))       # the knot
	_pr(R, 31, 12, 32, 12, tie.darkened(0.35))


## A collar standing round the neck.
func _collar(color: Color) -> void:
	var y := _shoulder_y + 0.035
	_tube("body", Vector3.ZERO, [
		_ring(y - 0.02, 0.080, 0.078, 0.080, 0.0, [B_CHEST, 1.0], 0.0),
		_ring(y + 0.035, 0.066, 0.064, 0.070, 0.0, [B_CHEST, 1.0], 1.0),
	], 8, R_WHITE, color, 0, 0.9)
	_tube("body", Vector3.ZERO, [_ring(y + 0.03, 0.062, 0.060, 0.066, 0.0, [B_CHEST, 1.0], 0.5)], 8, R_WHITE, color.darkened(0.6), 2, 0.9)


func _sigil(color: Color, y := -1.0, size := 0.12) -> void:
	if y < 0.0:
		y = _shoulder_y - 0.17
	# A ring of eight marks, like the ring painted on the compound's walls
	var row := _torso_row(y)
	var rad := maxf(3.0, size * 0.5 / 0.013)
	for i in 8:
		var a := TAU * i / 8.0
		var x := 32.0 + cos(a) * rad - 0.5
		var yy := float(row) + sin(a) * rad
		_pr(R_TORSO, floori(x), floori(yy), floori(x) + (1 if rad > 4.0 else 0), floori(yy) + (1 if rad > 4.0 else 0), color)


func _arms(sleeve: Color, skin: Color, cuffs: bool, flare := 1.0, short := false) -> void:
	var R := R_ARM
	_cloth(R, sleeve, 51, 0.05)
	_shade(R, 0, 0, 2, 47, 0.14)
	_shade(R, 29, 0, 31, 47, 0.14)
	_shade(R, 8, 0, 8, 47, 0.10)       # the seam
	var elbow_row := 28
	for row in [elbow_row - 2, elbow_row, elbow_row + 2]:
		_shade(R, 11 + row % 3, row, 22 - row % 2, row, 0.12)
	if short:
		# Bare from the elbow, the sleeve rolled or cut there
		for y in range(elbow_row - 1, 48):
			for x in 32:
				_pp(R, x, y, skin.darkened(0.03 if (x + y) % 2 == 0 else 0.0))
		_pr(R, 0, elbow_row - 3, 31, elbow_row - 2, sleeve.darkened(0.22))
		_shade(R, 0, elbow_row - 1, 2, 47, 0.12)
		_shade(R, 29, elbow_row - 1, 31, 47, 0.12)
	elif cuffs:
		_pr(R, 0, 42, 31, 47, sleeve.darkened(0.25))
		_shade(R, 0, 41, 31, 41, 0.3)
		_pp(R, 22, 44, sleeve.lightened(0.3))   # the cuff's button
	else:
		_shade(R, 0, 45, 31, 47, 0.2)
	# Hands: knuckles, and the lines between the fingers
	_cloth(R_HAND, skin, 53, 0.025)
	_shade(R_HAND, 0, 9, 15, 9, 0.15)
	for x in [3, 7, 11]:
		_shade(R_HAND, x, 10, x, 15, 0.22)
	_shade(R_HAND, 0, 0, 15, 1, 0.1)
	var el := _elbow()
	var wrist := -0.565 * _h
	var hand_c := Vector3(0, -0.625 * _h, -0.008)
	for side in ["left", "right"]:
		var left: bool = side == "left"
		var g := "arm_l" if left else "arm_r"
		var o: Vector3 = _pivot(g)
		var b0 := B_ARM_L if left else B_ARM_R
		var b1 := b0 + 1
		var f := flare
		var rings := [
			_ring(0.026, 0.014, 0.022, 0.024, 0.0, [b0, 1.0], 0.0),
			_ring(0.012, 0.036, 0.044, 0.046, 0.0, [b0, 1.0]),
			_ring(-0.030, 0.048, 0.053, 0.055, 0.0, [b0, 1.0]),
			_ring(-0.14 * _h, 0.047, 0.050, 0.052, 0.0, [b0, 1.0]),
			_ring(el + 0.05 * _h, 0.044, 0.046, 0.048, 0.0, [b0, 0.85, b1, 0.15]),
			_ring(el, 0.043 * lerpf(1.0, f, 0.2), 0.045, 0.049, 0.002, [b0, 0.5, b1, 0.5]),
			_ring(el - 0.05 * _h, 0.042 * lerpf(1.0, f, 0.4), 0.044 * lerpf(1.0, f, 0.4), 0.046 * lerpf(1.0, f, 0.4), 0.0, [b0, 0.15, b1, 0.85]),
			_ring(wrist, (0.036 if not short else 0.031) * f, (0.038 if not short else 0.032) * f, (0.040 if not short else 0.034) * f, -0.004, [b1, 1.0], 1.0),
		]
		rings[0]["x"] = 0.022 if left else -0.022   # the top of the sleeve leans in to the shoulder
		rings[1]["x"] = 0.010 if left else -0.010
		_set_v(rings)
		_tube(g, o, rings, 7, R, Color.WHITE, 3 if f <= 1.05 else 1, 0.88)
		if f > 1.05:
			# A wide sleeve: dark inside its mouth
			_tube(g, o, [_ring(wrist + 0.006, 0.036 * f - 0.004, 0.038 * f - 0.004, 0.040 * f - 0.004, -0.004, [b1, 1.0], 0.5)], 7, R_WHITE, sleeve.darkened(0.7), 2, 0.88)
		_force_bone = B_HAND_L if left else B_HAND_R
		_box_rect = R_HAND
		_box(g, hand_c, Vector3(0.036, 0.105, 0.078), Color.WHITE, Vector2(1.25, 0.9), Vector2(0, 0.004))
		_box(g, hand_c + Vector3(0.0, 0.012, -0.045), Vector3(0.026, 0.05, 0.022), Color.WHITE, Vector2(1.0, 1.2))   # thumb
		_box_rect = R_WHITE
		_force_bone = -1
		if _bent.get(side, false):
			_bend_arm(side)


## This arm holds something up in front: the forearm points forward and in a little. The arm is
## built hanging straight; the bend is only how its forearm is turned.
func _bend_arm(side: String) -> void:
	if _bent_rot.has(side):
		return
	var left := side == "left"
	var el := _elbow()
	var inward := 0.35 if left else -0.35
	var held := Vector3(inward * 0.32, -0.29 * _h, -0.2656) - Vector3(0, el, 0)
	var d := held.normalized()
	var bend := acos(clampf(-d.y, -1.0, 1.0))
	var turn := atan2(-d.x, -d.z)
	_bent_rot[side] = Vector3(bend, turn, 0.0)
	var e := Vector3(0, el, 0)
	_unbend[side] = Transform3D(Basis.IDENTITY, e) * Transform3D(Basis.from_euler(_bent_rot[side]).inverse(), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -e)
	(fore_l if left else fore_r).rotation = _bent_rot[side]


## Something held in a bent arm's hand. `offset` moves it from the middle of the hand.
func _hand_item(side: String, size: Vector3, color: Color, offset := Vector3.ZERO, rect := R_WHITE) -> void:
	var g := "arm_l" if side == "left" else "arm_r"
	var inward := 0.35 if side == "left" else -0.35
	var hand := Vector3(inward * 0.27 + inward * 0.05, -0.29 * _h + 0.05, -0.24 * 0.94 - 0.06)
	_bent[side] = true
	_bend_arm(side)
	_held_item = true
	_box_rect = rect
	_box(g, hand + offset, size, color)
	_box_rect = R_WHITE
	_held_item = false


# ---------------------------------------------------------------- heads

## The head and face. Turned residents are grey, with dark sunken eyes and a fixed smile.
## `grin` scales that smile (0 for none). `gaunt`: hollow cheeks.
func _head_and_face(skin: Color, brow_c: Color, turned: bool, facial_hair: String, grin := 1.0, gaunt := false) -> void:
	var s := skin
	if turned:
		s = skin.lerp(TURNED_GREY, 0.45).darkened(0.05)
	_head_skin = s
	_face_args = [s, brow_c, turned, roundi(6.0 * grin) + 1 if turned and grin > 0.0 else 0]
	var hc := _head
	var R := R_HEAD
	_paint_hair_swatch(brow_c)
	# Skin: light on the brow, cheekbones and nose, shade under the jaw and in the temples
	_cloth(R, s, 61, 0.02)
	_shade(R, 0, 33, 63, 39, 0.10)
	_shade(R, 0, 36, 63, 39, 0.10)
	_shade(R, 18, 8, 21, 32, 0.07)
	_shade(R, 42, 8, 45, 32, 0.07)
	_shade(R, 25, 4, 38, 8, -0.05)
	_shade(R, 24, 19, 27, 21, -0.05)
	_shade(R, 36, 19, 39, 21, -0.05)
	_shade(R, 0, 0, 12, 39, 0.08)
	_shade(R, 51, 0, 63, 39, 0.08)
	var dark := s.darkened(0.55).lerp(Color(0.25, 0.10, 0.08), 0.3)
	var socket := s.darkened(0.42) if turned or gaunt else s.darkened(0.16)
	for x0 in [26, 34]:
		var inner: int = x0 + 3 if x0 < 32 else x0
		var outer: int = x0 if x0 < 32 else x0 + 3
		_pr(R, x0 - 1, 14, x0 + 4, 17, socket, 0.75 if turned or gaunt else 0.5)
		if turned:
			# Sunken, black, with one wet point of light
			_pr(R, x0 - 1, 13, x0 + 4, 18, socket, 0.5)
			_pr(R, x0, 15, x0 + 3, 16, Color(0.03, 0.03, 0.03))
			_pp(R, x0 + 1 if x0 < 32 else x0 + 2, 15, Color(0.70, 0.78, 0.60))
		else:
			_pr(R, x0, 15, x0 + 3, 15, dark)                         # the lid
			_pr(R, x0, 16, x0 + 3, 16, Color(0.92, 0.90, 0.85))      # the white
			_pr(R, x0 + 1, 16, x0 + 2, 16, Color(0.10, 0.07, 0.05))  # the iris
			_pp(R, outer, 16, s.darkened(0.25))
			_shade(R, x0, 17, x0 + 3, 17, 0.10)
		# The brow, lower toward the nose
		_pr(R, x0 - 1 if x0 < 32 else x0, 12, x0 + 3 if x0 < 32 else x0 + 4, 12, brow_c.darkened(0.25))
		_pp(R, outer, 13, brow_c.darkened(0.25), 0.6)
		_pp(R, inner, 11, brow_c.darkened(0.25), 0.0)
	# Nose: a shadow down one side, the nostrils, the shade beneath
	_shade(R, 33, 15, 33, 23, 0.16)
	_shade(R, 30, 15, 30, 23, -0.04)
	_pp(R, 30, 24, dark, 0.7)
	_pp(R, 33, 24, dark, 0.7)
	_shade(R, 30, 25, 33, 25, 0.12)
	if turned and grin > 0.0:
		# The smile they all wear, too wide, with the teeth showing
		var half := roundi(6.0 * grin) + 1
		_pr(R, 32 - half, 27, 31 + half, 29, Color(0.40, 0.04, 0.05))
		_pp(R, 32 - half - 1, 27, Color(0.40, 0.04, 0.05))
		_pp(R, 31 + half + 1, 27, Color(0.40, 0.04, 0.05))
		for x in range(32 - half + 1, 31 + half):
			_pp(R, x, 28, Color(0.90, 0.88, 0.76) if x % 2 == 0 else Color(0.74, 0.70, 0.58))
		# Tonic at the corner of the mouth
		_pr(R, 31 + half - 1, 30, 31 + half - 1, 33, TONIC)
		_pp(R, 31 + half, 30, TONIC, 0.7)
	else:
		_pr(R, 29, 28, 34, 28, dark)
		_pr(R, 30, 29, 33, 29, s.lerp(Color(0.62, 0.30, 0.28), 0.35))
		_pp(R, 28, 28, dark, 0.4)
		_pp(R, 35, 28, dark, 0.4)
		_shade(R, 30, 31, 33, 31, 0.08)
	if gaunt:
		_shade(R, 22, 19, 25, 30, 0.25)
		_shade(R, 38, 19, 41, 30, 0.25)
		_shade(R, 26, 20, 28, 26, 0.10)
		_shade(R, 35, 20, 37, 26, 0.10)
	match facial_hair:
		"stubble":
			for y in range(23, 39):
				for x in range(19, 45):
					if (y in [28, 29] and x >= 29 and x <= 34) or (y < 26 and absi(x * 2 - 63) > 9 and absi(x * 2 - 63) < 21):
						continue
					_pp(R, x, y, brow_c, 0.30 if (x + y) % 2 == 0 else 0.18)
		"mustache":
			_pr(R, 28, 26, 35, 26, brow_c)
			_pr(R, 27, 27, 36, 27, brow_c.darkened(0.1))
		"beard":
			for y in range(23, 40):
				for x in range(17, 47):
					if (y in [28, 29] and x >= 29 and x <= 34) or (y < 27 and absi(x * 2 - 63) > 9 and absi(x * 2 - 63) < 19):
						continue
					_pp(R, x, y, brow_c.darkened(0.12 if x % 3 == 0 else 0.0))
			_pr(R, 28, 26, 35, 27, brow_c)
	# Neck, with a shadow under the chin
	_tube("body", Vector3.ZERO, [
		_ring(_shoulder_y + 0.02, 0.050, 0.050, 0.052, 0.0, [B_CHEST, 1.0], 0.0),
		_ring(hc.y - 0.085, 0.045, 0.047, 0.050, -0.006, [B_CHEST, 0.3, B_HEAD, 0.7], 1.0),
	], 7, R_WHITE, s.darkened(0.14), 0, 0.95)
	if turned and grin > 0.0:
		# Dark veins up the neck
		for x in [-0.025, 0.03]:
			_box("body", Vector3(x, _shoulder_y + 0.055, -0.049), Vector3(0.008, 0.06, 0.006), Color(0.18, 0.22, 0.15))
	# The skull: chin, jaw, cheekbones, brow, crown
	var b := [B_HEAD, 1.0]
	var thin := 0.92 if gaunt else 1.0
	var rings := [
		_ring(hc.y - 0.132, 0.036, 0.058, 0.012, -0.022, b),
		_ring(hc.y - 0.108, 0.064 * thin, 0.090, 0.052, -0.004, b),
		_ring(hc.y - 0.062, 0.082 * thin, 0.102, 0.086, 0.0, b),
		_ring(hc.y - 0.012, 0.093, 0.106, 0.102, 0.0, b),
		_ring(hc.y + 0.040, 0.095, 0.103, 0.108, 0.0, b),
		_ring(hc.y + 0.086, 0.086, 0.090, 0.100, 0.002, b),
		_ring(hc.y + 0.112, 0.054, 0.054, 0.066, 0.004, b),
	]
	rings[0]["jaw"] = 1.0     # the chin goes with the jaw; the line of the mouth is just above it
	rings[1]["jaw"] = 0.9
	for ring: Dictionary in rings:
		ring["z"] = float(ring["z"]) + hc.z
		ring["v"] = clampf((hc.y + 0.118 - float(ring["y"])) / 0.253, 0.0, 1.0)
	_tube("head", Vector3.ZERO, rings, 10, R, Color.WHITE, 3, 0.9)
	# The nose stands out from the face; the ears from the sides
	_box("head", hc + Vector3(0, -0.018, -0.112), Vector3(0.030, 0.052, 0.030), s.darkened(0.03), Vector2(0.55, 0.35), Vector2(0, 0.008))
	for x in [-0.097, 0.097]:
		_box("head", hc + Vector3(x, 0.0, 0.012), Vector3(0.018, 0.052, 0.034), s.darkened(0.10), Vector2(0.8, 0.8))
	if facial_hair == "beard":
		_box_rect = R_HAIR
		# It hangs from the chin and goes with it: full at the jaw, thinning to a blunt end
		var j := [B_JAW, 1.0]
		_tube("head", Vector3.ZERO, [
			_ring(hc.y - 0.098, 0.060, 0.090, 0.010, hc.z - 0.008, j, 0.0),
			_ring(hc.y - 0.140, 0.061, 0.088, 0.000, hc.z - 0.014, j),
			_ring(hc.y - 0.190, 0.049, 0.062, 0.006, hc.z - 0.028, j),
			_ring(hc.y - 0.232, 0.026, 0.028, 0.004, hc.z - 0.044, j, 1.0),
		].map(func(ring: Dictionary) -> Dictionary:
			if float(ring["v"]) < 0.0:
				ring["v"] = 0.4 if float(ring["y"]) > hc.y - 0.15 else 0.75
			return ring), 7, R_HAIR, Color.WHITE, 3, 0.9)
		_box_rect = R_WHITE


## The hair swatch every bit of hair is cut from: strands, with a band of shine.
func _paint_hair_swatch(c: Color) -> void:
	var R := R_HAIR
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for x in R.size.x:
		var streak := rng.randf_range(-0.10, 0.10)
		for y in R.size.y:
			var k := 1.0 + streak + (0.10 if y in [4, 5] else 0.0) - 0.012 * float(y) + rng.randf_range(-0.03, 0.03)
			_img.set_pixel(R.position.x + x, R.position.y + y, Color(c.r * k, c.g * k, c.b * k))


## Paints hair onto the scalp itself: everything above the hairline, the back and the sides.
func _paint_scalp(c: Color, alpha: float, top := true) -> void:
	var R := R_HEAD
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	for x in R.size.x:
		var d := absf(float(x) - 31.5)          # 0 at the middle of the face, 32 at the back
		var low := 6                             # the hairline over the forehead
		if d > 18.0:
			low = 27                             # the back of the head, down to the nape
		elif d > 13.0:
			low = 15                             # the temples, down to the ears
		elif d > 10.0:
			low = 8
		var streak := rng.randf_range(-0.08, 0.08)
		for y in range(0 if top else 9, low + 1):
			if not top and d < 14.0:
				continue
			_pp(R, x, y, Color(c.r * (1.0 + streak), c.g * (1.0 + streak), c.b * (1.0 + streak)), alpha)


func _hair(style: String, c: Color) -> void:
	var hc := _head
	_paint_hair_swatch(c)
	match style:
		"bald":
			return
		"buzz":
			_paint_scalp(c, 0.55)
			return
		"balding":
			_paint_scalp(c, 1.0, false)
			# What's left of it: a fringe round the back, from one ear to the other (the front of the
			# ring is inside the skull)
			var back := [B_HEAD, 1.0]
			_tube("head", Vector3.ZERO, [
				_ring(hc.y - 0.066, 0.088, 0.02, 0.070, hc.z + 0.034, back, 1.0),
				_ring(hc.y - 0.020, 0.103, 0.02, 0.090, hc.z + 0.034, back, 0.7),
				_ring(hc.y + 0.030, 0.105, 0.02, 0.092, hc.z + 0.034, back, 0.35),
				_ring(hc.y + 0.058, 0.094, 0.02, 0.080, hc.z + 0.034, back, 0.1),
			], 10, R_HAIR, Color.WHITE, 3, 0.9)
			return
	_paint_scalp(c, 1.0)
	# Every other style starts with a cap of hair over the top and back of the head
	var big := 0.022 if style == "curly" else 0.0
	var b := [B_HEAD, 1.0]
	var edge := _ring(hc.y + 0.004, 0.101 + big, 0.106 + big, 0.116 + big, hc.z, b, 1.0)
	edge["yf"] = 0.066 if style != "slick" else 0.078
	edge["yb"] = -0.078 if style != "slick" else -0.05
	edge["ys"] = 0.030
	var mid := _ring(hc.y + 0.072, 0.101 + big, 0.104 + big, 0.118 + big, hc.z, b, 0.5)
	mid["yf"] = 0.022
	mid["yb"] = -0.012
	var up := _ring(hc.y + 0.110 + big * 0.5, 0.084 + big, 0.086 + big, 0.100 + big, hc.z + 0.002, b, 0.2)
	var crown := _ring(hc.y + 0.130 + big, 0.045 + big, 0.046 + big, 0.056 + big, hc.z + 0.004, b, 0.0)
	_tube("head", Vector3.ZERO, [edge, mid, up, crown], 10, R_HAIR, Color.WHITE, 2, 0.9)
	_box_rect = R_HAIR
	match style:
		"long":
			_box("head", hc + Vector3(0, -0.10, 0.092), Vector3(0.19, 0.26, 0.05), Color.WHITE, Vector2(1.0, 1.0))
			for x in [-0.098, 0.098]:
				_box("head", hc + Vector3(x, -0.07, 0.035), Vector3(0.024, 0.20, 0.10), Color.WHITE)
		"bob":
			for x in [-0.100, 0.100]:
				_box("head", hc + Vector3(x, -0.035, 0.005), Vector3(0.026, 0.13, 0.16), Color.WHITE)
			_box("head", hc + Vector3(0, -0.045, 0.092), Vector3(0.20, 0.12, 0.05), Color.WHITE)
		"ponytail":
			_blob("head", hc + Vector3(0, 0.035, 0.122), Vector3(0.032, 0.032, 0.030), R_HAIR, Color.WHITE, B_HEAD)
			_box("head", hc + Vector3(0, -0.07, 0.145), Vector3(0.046, 0.18, 0.04), Color.WHITE, Vector2(1.4, 1.2))
		"bun":
			_blob("head", hc + Vector3(0, 0.070, 0.128), Vector3(0.050, 0.046, 0.044), R_HAIR, Color.WHITE, B_HEAD)
		"curly":
			_box("head", hc + Vector3(0, -0.03, 0.105), Vector3(0.22, 0.12, 0.06), Color.WHITE)
	_box_rect = R_WHITE


func _hat(style: String, c: Color) -> void:
	var hc := _head
	match style:
		"fedora":
			_box("body", hc + Vector3(0, 0.108, 0.0), Vector3(0.34, 0.02, 0.33), c)
			_box("body", hc + Vector3(0, 0.160, 0.005), Vector3(0.225, 0.09, 0.24), c, Vector2(0.85, 0.75))
			_box("body", hc + Vector3(0, 0.130, 0.005), Vector3(0.23, 0.025, 0.245), c.darkened(0.5))
		"flat cap":
			_box("body", hc + Vector3(0, 0.142, 0.01), Vector3(0.235, 0.065, 0.255), c, Vector2(0.95, 0.85))
			_box("body", hc + Vector3(0, 0.112, -0.13), Vector3(0.18, 0.02, 0.07), c.darkened(0.15))
		"beanie":
			_box("body", hc + Vector3(0, 0.118, 0.008), Vector3(0.235, 0.10, 0.25), c, Vector2(0.8, 0.8))
			_box("body", hc + Vector3(0, 0.076, 0.008), Vector3(0.24, 0.03, 0.255), c.darkened(0.2))


## The bandana (overturned.gd): a red band round the brow, over the hair, knotted at the back with
## its two tails hanging. `out`: how much further out the hair pushes it. `up`: they hang upward.
const BANDANA := Color(0.72, 0.06, 0.05)

func _bandana(out: float, up := false) -> void:
	var hc := _head
	var b := [B_HEAD, 1.0]
	_tube("head", Vector3.ZERO, [
		_ring(hc.y + 0.030, 0.107 + out, 0.112 + out * 0.6, 0.123 + out, hc.z, b, 0.0),
		_ring(hc.y + 0.074, 0.107 + out, 0.112 + out * 0.6, 0.123 + out, hc.z, b, 1.0),
	], 10, R_WHITE, BANDANA, 0, 0.9)
	var back := hc + Vector3(0, 0.052, 0.128 + out)
	var way := -1.0 if up else 1.0
	_box("head", back, Vector3(0.045, 0.040, 0.035), BANDANA.darkened(0.2))
	_box("head", back + Vector3(-0.032, -0.105 * way, 0.016), Vector3(0.036, 0.20, 0.010), BANDANA, Vector2(0.7, 1.0), Vector2.ZERO, Vector3(-0.16, 0, -0.16) * way)
	_box("head", back + Vector3(0.036, -0.085 * way, 0.020), Vector3(0.036, 0.16, 0.010), BANDANA.darkened(0.12), Vector2(0.7, 1.0), Vector2.ZERO, Vector3(-0.22, 0, 0.24) * way)


## The Keeper's plate (keeper.gd), over the coat: black iron edged in silver. A breastplate with a
## ridge down it, three lames over each shoulder, a gorget, tassets at the hip and a gauntlet each.
const PLATE_BLACK := Color(0.12, 0.12, 0.15)
const PLATE_SILVER := Color(0.76, 0.79, 0.86)

func _plate(pad: float) -> void:
	var top := _shoulder_y - 0.005
	var low := _hip_y + 0.13
	var r := 0.150 * _w + pad
	var w := [B_CHEST, 1.0]
	_tube("body", Vector3.ZERO, [
		_ring(low, r + 0.004, 0.106 + pad, 0.104 + pad, 0.0, [B_CHEST, 0.6, B_HIPS, 0.4], 0.0),
		_ring(low + 0.09, r + 0.010, 0.118 + pad, 0.108 + pad, 0.0, w),
		_ring(lerpf(low, top, 0.66), r + 0.026, 0.146 + pad, 0.116 + pad, 0.0, w),
		_ring(top - 0.02, r + 0.016, 0.122 + pad, 0.110 + pad, 0.0, w),
		_ring(top + 0.015, r * 0.66, 0.092 + pad, 0.092 + pad, 0.0, w, 1.0),
	], 10, R_WHITE, PLATE_BLACK, 3, 0.75)
	# Silver along its edges, the ridge, and the old ring of the first congregation on the chest
	for band: Array in [[low + 0.004, 0.008, 0.111], [top - 0.030, 0.020, 0.128]]:
		_tube("body", Vector3.ZERO, [
			_ring(float(band[0]) - 0.011, r + float(band[1]) + 0.003, float(band[2]) + pad, 0.112 + pad, 0.0, w, 0.0),
			_ring(float(band[0]) + 0.011, r + float(band[1]) + 0.003, float(band[2]) + pad, 0.112 + pad, 0.0, w, 1.0),
		], 10, R_WHITE, PLATE_SILVER, 3, 0.75)
	var mid := lerpf(low, top, 0.55)
	var z := -(0.146 + pad)
	_box("body", Vector3(0, mid - 0.05, z + 0.004), Vector3(0.018, 0.24, 0.022), PLATE_SILVER, Vector2(0.6, 0.6), Vector2(0, -0.008))
	for side: float in [-1.0, 1.0]:
		_box("body", Vector3(side * 0.050, mid + 0.075, z + 0.002), Vector3(0.075, 0.018, 0.014), PLATE_SILVER, Vector2.ONE, Vector2.ZERO, Vector3(0, 0, side * 0.55))
		_box("body", Vector3(side * 0.075, low - 0.065, -0.128 - pad), Vector3(0.115, 0.13, 0.018), PLATE_BLACK, Vector2(1.1, 1.0), Vector2(0, 0.012))
		_box("body", Vector3(side * 0.075, low - 0.125, -0.132 - pad), Vector3(0.115, 0.016, 0.020), PLATE_SILVER)
	# The gorget round the neck
	_tube("body", Vector3.ZERO, [
		_ring(_shoulder_y + 0.010, 0.094, 0.092, 0.094, 0.0, w, 0.0),
		_ring(_shoulder_y + 0.060, 0.078, 0.076, 0.080, 0.0, w, 1.0),
	], 8, R_WHITE, PLATE_BLACK.lightened(0.10), 0, 0.9)
	for g in ["arm_l", "arm_r"]:
		var out := -1.0 if g == "arm_l" else 1.0
		for i in 3:
			var y := 0.030 - i * 0.052
			var k := 1.0 - i * 0.10
			_box(g, Vector3(out * (0.012 + i * 0.004), y, 0), Vector3(0.142 * k, 0.052, 0.156 * k), PLATE_BLACK.lightened(0.05 * (2 - i)), Vector2(0.80 if i == 0 else 0.92, 0.80 if i == 0 else 0.92))
			_box(g, Vector3(out * (0.012 + i * 0.004), y - 0.022, 0), Vector3(0.147 * k, 0.012, 0.161 * k), PLATE_SILVER)
		var wrist := -0.50 * _h
		_box(g, Vector3(0, wrist, 0), Vector3(0.100, 0.13 * _h, 0.108), PLATE_BLACK, Vector2(1.18, 1.18))
		_box(g, Vector3(0, wrist + 0.066 * _h, 0), Vector3(0.122, 0.014, 0.130), PLATE_SILVER)


## Glasses, painted on: two frames, the bridge, and the arms back to the ears.
func _glasses(c: Color) -> void:
	var R := R_HEAD
	for x0 in [25, 33]:
		_pr(R, x0, 14, x0 + 5, 14, c)
		_pr(R, x0, 18, x0 + 5, 18, c)
		_pr(R, x0, 14, x0, 18, c)
		_pr(R, x0 + 5, 14, x0 + 5, 18, c)
		_shade(R, x0 + 1, 15, x0 + 4, 17, -0.10)   # glass
	_pr(R, 31, 15, 32, 15, c)
	_pr(R, 16, 15, 24, 15, c)
	_pr(R, 39, 15, 47, 15, c)


func _scarf(c: Color) -> void:
	var y := _shoulder_y + 0.045
	_tube("body", Vector3.ZERO, [
		_ring(y - 0.035, 0.088, 0.086, 0.086, 0.0, [B_CHEST, 1.0], 0.0),
		_ring(y + 0.005, 0.092, 0.092, 0.090, 0.0, [B_CHEST, 1.0], 0.5),
		_ring(y + 0.04, 0.070, 0.072, 0.070, 0.0, [B_CHEST, 1.0], 1.0),
	], 8, R_WHITE, c, 2, 0.95)
	_box("body", Vector3(0.05, _shoulder_y - 0.08, _surface_z(_shoulder_y) - 0.012), Vector3(0.05, 0.22, 0.02), c.darkened(0.08))
	_box("body", Vector3(0.05, _shoulder_y - 0.20, _surface_z(_shoulder_y) - 0.013), Vector3(0.052, 0.012, 0.022), c.darkened(0.4))


func _hood_down(c: Color) -> void:
	_blob("body", Vector3(0, _shoulder_y + 0.005, 0.085 + _shell_pad), Vector3(0.125, 0.075, 0.062), R_WHITE, c.darkened(0.14), B_CHEST)


func _hood_up(c: Color) -> void:
	var hc := _head
	_box("body", hc + Vector3(0, 0.05, 0.025), Vector3(0.26, 0.23, 0.26), c, Vector2(0.75, 0.85))
	_box("body", hc + Vector3(0, -0.06, 0.08), Vector3(0.27, 0.20, 0.14), c)
	for x in [-0.125, 0.125]:
		_box("body", hc + Vector3(x, -0.02, -0.06), Vector3(0.025, 0.20, 0.10), c)


func _satchel(c: Color, side: String) -> void:
	var sx := -1.0 if side == "left" else 1.0
	var hip_x := sx * (0.20 * _w + 0.035)
	# Leather: the flap, its stitching and the buckle
	_cloth(R_BAG, c, 81, 0.06)
	_pr(R_BAG, 0, 6, 31, 6, c.darkened(0.45))
	_shade(R_BAG, 0, 0, 31, 5, 0.18)
	for x in range(1, 31, 3):
		_pp(R_BAG, x, 4, c.lightened(0.3))
	_pr(R_BAG, 14, 5, 17, 8, Color(0.75, 0.70, 0.50))
	_pr(R_BAG, 15, 6, 16, 7, c.darkened(0.5))
	_shade(R_BAG, 0, 13, 31, 15, 0.2)
	_box_rect = R_BAG
	_box("body", Vector3(hip_x, _hip_y - 0.02, 0.02), Vector3(0.07, 0.21, 0.28), Color.WHITE, Vector2(0.9, 0.97))
	_box_rect = R_WHITE
	# The strap, over the other shoulder and across the chest and back, painted on the coat
	var strap := c.darkened(0.15)
	var top := _torso_row(_shoulder_y + 0.0)
	var bottom := _torso_row(_hip_y + 0.09)
	for front in [true, false]:
		for row in range(top, bottom + 1):
			var k := float(row - top) / maxf(1.0, float(bottom - top))
			var x := lerpf(-sx * 0.13 * _w, hip_x * 0.72, k)
			var col := _col(x) if front else 32.0 - _col(x)
			var x0 := floori(col) - 1
			_pp(R_TORSO, x0 - 1, row, strap.darkened(0.55), 0.6)
			_pr(R_TORSO, x0, row, x0 + 1, row, strap if row % 4 != 0 else strap.lightened(0.12))
			_pp(R_TORSO, x0 + 2, row, strap.darkened(0.55), 0.6)


func _camera() -> void:
	var y := _shoulder_y - 0.24
	var z := _surface_z(y) - 0.008
	_box("body", Vector3(0, y, z), Vector3(0.12, 0.075, 0.06), Color(0.08, 0.08, 0.09))
	_box("body", Vector3(0.015, y, z - 0.045), Vector3(0.05, 0.05, 0.04), Color(0.15, 0.15, 0.16))
	_box("body", Vector3(0.015, y, z - 0.066), Vector3(0.03, 0.03, 0.005), Color(0.35, 0.40, 0.50))
	_box("body", Vector3(-0.04, y + 0.045, z + 0.01), Vector3(0.025, 0.015, 0.03), Color(0.6, 0.6, 0.62))
	# The strap round the neck, painted on the coat
	for x in [-0.045, 0.045]:
		_patch(x, (y + _shoulder_y + 0.05) * 0.5, 0.012, _shoulder_y + 0.05 - y, Color(0.1, 0.1, 0.1))


# ---------------------------------------------------------------- paint

## The row of the torso's cloth at height `y`, and of the skirt's.
func _torso_row(y: float) -> int:
	var top := _shoulder_y + 0.05
	var bottom := _hip_y - 0.07
	return clampi(floori((top - y) / (top - bottom) * R_TORSO.size.y), 0, R_TORSO.size.y - 1)


func _skirt_row(y: float) -> int:
	return clampi(floori((_skirt_top - y) / maxf(0.01, _skirt_top - _skirt_hem) * R_SKIRT.size.y), 0, R_SKIRT.size.y - 1)


## The column of the cloth at `x` across the front of the body (32 is the middle).
func _col(x: float) -> float:
	var k := clampf(x / (0.165 * _w), -1.0, 1.0)
	return 32.0 - signf(k) * asin(pow(absf(k), 1.25)) / TAU * 64.0


func _pp(r: Rect2i, x: int, y: int, c: Color, a := 1.0) -> void:
	if y < 0 or y >= r.size.y or a <= 0.0:
		return
	var px := r.position.x + posmod(x, r.size.x)
	var py := r.position.y + y
	_img.set_pixel(px, py, c if a >= 1.0 else _img.get_pixel(px, py).lerp(c, a))


func _pr(r: Rect2i, x0: int, y0: int, x1: int, y1: int, c: Color, a := 1.0) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_pp(r, x, y, c, a)


## Darkens (or, with a negative amount, lightens) what is already painted.
func _shade(r: Rect2i, x0: int, y0: int, x1: int, y1: int, amount: float) -> void:
	for y in range(maxi(0, y0), mini(r.size.y - 1, y1) + 1):
		for x in range(x0, x1 + 1):
			var px := r.position.x + posmod(x, r.size.x)
			var py := r.position.y + y
			var c := _img.get_pixel(px, py)
			_img.set_pixel(px, py, c.darkened(amount) if amount >= 0.0 else c.lightened(-amount))


## Fills a patch with cloth: the colour, a faint weave and a little grain.
func _cloth(r: Rect2i, c: Color, seed_n: int, grain := 0.05) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	for y in r.size.y:
		for x in r.size.x:
			var k := 1.0 + rng.randf_range(-grain, grain) - (0.035 if (x + y) % 2 == 0 else 0.0)
			_img.set_pixel(r.position.x + x, r.position.y + y, Color(c.r * k, c.g * k, c.b * k))


# ---------------------------------------------------------------- meshes

func _pivot(g: String) -> Vector3:
	match g:
		"arm_l": return _rest[B_ARM_L]
		"arm_r": return _rest[B_ARM_R]
		"leg_l": return _rest[B_LEG_L]
		"leg_r": return _rest[B_LEG_R]
	return Vector3.ZERO


func _part(g: String) -> Dictionary:
	if not _parts.has(g):
		_parts[g] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(),
			"uv": PackedVector2Array(), "b": PackedInt32Array(), "w": PackedFloat32Array()}
	return _parts[g]


func _vert(p: Dictionary, v: Vector3, n: Vector3, col: Color, uv: Vector2, bones: Array) -> void:
	p.v.append(v)
	p.n.append(n)
	p.c.append(col)
	p.uv.append(uv)
	for i in 4:
		if i * 2 < bones.size():
			p.b.append(int(bones[i * 2]))
			p.w.append(float(bones[i * 2 + 1]))
		else:
			p.b.append(0)
			p.w.append(0.0)


## A rounded lump (a bun of hair, a hood thrown back), on one bone.
func _blob(g: String, at: Vector3, radii: Vector3, rect: Rect2i, tint: Color, bone: int) -> void:
	var rings := []
	for step: Array in [[-1.0, 0.30], [-0.62, 0.80], [0.0, 1.0], [0.62, 0.80], [1.0, 0.30]]:
		var k: float = step[1]
		rings.append(_ring(at.y + radii.y * float(step[0]), radii.x * k, radii.z * k, radii.z * k, at.z, [bone, 1.0], 0.5 + 0.5 * float(step[0])))
	_tube(g, Vector3(at.x, 0, 0), rings, 6, rect, tint, 3, 1.0)


## One ring of a tube: height `y`, half-width `rx`, how far it reaches in front (`rzf`) and behind
## (`rzb`), its centre slid along z, the bones that carry it ([bone, weight, ...]) and how far down
## its patch of cloth it sits (`v`, 0 to 1; left at -1 it is set from the height by _set_v).
func _ring(y: float, rx: float, rzf: float, rzb: float, z: float, bones: Array, v := -1.0) -> Dictionary:
	return {"y": y, "rx": rx, "rzf": rzf, "rzb": rzb, "z": z, "w": bones, "v": v}


## Spreads a tube's cloth evenly by height, from its first ring (v 0 or 1) to its last.
func _set_v(rings: Array) -> void:
	var a: Dictionary = rings[0]
	var b: Dictionary = rings[rings.size() - 1]
	var va := float(a["v"])
	var vb := float(b["v"])
	for ring: Dictionary in rings:
		if float(ring["v"]) < 0.0:
			ring["v"] = lerpf(va, vb, (float(ring["y"]) - float(a["y"])) / (float(b["y"]) - float(a["y"])))


## A lofted tube: rings of `sides` points, skinned to their bones, smooth-shaded, wrapped in the
## patch `rect` of the atlas (the seam runs down the back, the middle of the patch is the front).
## `caps`: 1 closes the first ring, 2 the last. `power` below 1 squares the rings off. `inside`: seen
## from within (a lining).
func _tube(g: String, origin: Vector3, rings: Array, sides: int, rect: Rect2i, tint := Color.WHITE, caps := 3, power := 1.0, inside := false) -> void:
	var p := _part(g)
	var cols := sides + 1
	var n_rings := rings.size()
	var pos: Array[Vector3] = []
	var ctr: Array[Vector3] = []
	var wts: Array = []
	var uvs: Array[Vector2] = []
	for ring: Dictionary in rings:
		var c: Vector3 = origin + Vector3(float(ring.get("x", 0.0)), float(ring["y"]), float(ring["z"]))
		ctr.append(c)
		var legs := float(ring.get("legs", 0.0))
		for i in cols:
			var a := TAU * float(i % sides) / float(sides)
			var sx := signf(sin(a)) * pow(absf(sin(a)), power)
			var cz := signf(cos(a)) * pow(absf(cos(a)), power)
			var rz := float(ring["rzb"]) if cz > 0.0 else float(ring["rzf"])
			var lift := lerpf(float(ring.get("yb", 0.0)), float(ring.get("yf", 0.0)), (1.0 - cos(a)) * 0.5) \
				+ float(ring.get("ys", 0.0)) * sin(a) * sin(a)
			var at := c + Vector3(sx * float(ring["rx"]), lift, cz * rz)
			pos.append(at)
			var u := float(i) / float(sides)
			var v := clampf(float(ring["v"]), 0.0, 1.0)
			uvs.append(Vector2((rect.position.x + u * rect.size.x) / float(ATLAS),
				(rect.position.y + lerpf(0.3, rect.size.y - 0.3, v)) / float(ATLAS)))
			var w: Array = ring["w"]
			if legs > 0.0:
				# A skirt's cloth goes partly with the thigh on its side
				var left := clampf(0.5 - sx * 1.5, 0.0, 1.0)
				var out := []
				for j in range(0, w.size(), 2):
					out.append(w[j])
					out.append(float(w[j + 1]) * (1.0 - legs))
				var shins := bool(ring.get("shins", false))
				if left > 0.0:
					out.append(B_SHIN_L if shins else B_LEG_L)
					out.append(legs * left)
				if left < 1.0:
					out.append(B_SHIN_R if shins else B_LEG_R)
					out.append(legs * (1.0 - left))
				w = out
			if ring.has("jaw"):
				# The front of the ring goes with the jaw, the nape stays with the skull
				var on := float(ring["jaw"]) * smoothstep(0.30, 0.75, (1.0 - cos(a)) * 0.5)
				if on > 0.0:
					w = [B_HEAD, 1.0 - on, B_JAW, on]
			wts.append(w)
	# Smooth normals from the surface itself
	var nor: Array[Vector3] = []
	for j in n_rings:
		for i in cols:
			var ii := i % sides
			var here := pos[j * cols + ii]
			var out := here - ctr[j]
			out.y = 0.0
			var n := out
			if n_rings > 1:
				var pu := pos[j * cols + (ii + 1) % sides] - pos[j * cols + (ii + sides - 1) % sides]
				var pv := pos[mini(j + 1, n_rings - 1) * cols + ii] - pos[maxi(j - 1, 0) * cols + ii]
				var cr := pu.cross(pv)
				if cr.length() > 1e-9:
					n = cr if cr.dot(out) >= 0.0 else -cr
			nor.append((n.normalized() if n.length() > 1e-9 else Vector3.UP) * (-1.0 if inside else 1.0))
	var mesh_g := "head" if g == "head" else "body"
	if _target != "":
		mesh_g = _target
	p = _part(mesh_g)
	for j in n_rings - 1:
		for i in sides:
			var q := [j * cols + i, j * cols + i + 1, (j + 1) * cols + i + 1, (j + 1) * cols + i]
			_tri(p, pos, nor, uvs, wts, tint, q[0], q[1], q[2])
			_tri(p, pos, nor, uvs, wts, tint, q[0], q[2], q[3])
	for cap in [1, 2]:
		if caps & cap == 0:
			continue
		var j := 0 if cap == 1 else n_rings - 1
		var away := Vector3.DOWN if cap == 1 else Vector3.UP
		if n_rings > 1:
			away = (ctr[j] - ctr[1 if cap == 1 else n_rings - 2]).normalized()
		if inside:
			away = -away
		var mid := Vector3.ZERO
		var sum := {}   # the middle goes with the whole ring, so a cap on two legs doesn't tear
		for i in sides:
			mid += pos[j * cols + i]
			var w: Array = wts[j * cols + i]
			for k in range(0, w.size(), 2):
				sum[w[k]] = float(sum.get(w[k], 0.0)) + float(w[k + 1]) / float(sides)
		mid /= float(sides)
		var mid_w := []
		for b: int in sum:
			mid_w.append_array([b, sum[b]])
		for i in sides:
			var a := j * cols + i
			var b := j * cols + i + 1
			var tri: Array[Vector3] = [pos[a], pos[b], mid]
			var gn := (tri[1] - tri[0]).cross(tri[2] - tri[0])
			var order := [0, 1, 2] if gn.dot(away) <= 0.0 else [0, 2, 1]
			var ns := [nor[a].lerp(away, 0.5).normalized(), nor[b].lerp(away, 0.5).normalized(), away]
			var us := [uvs[a], uvs[b], (uvs[a] + uvs[b]) * 0.5]
			var ws := [wts[a], wts[b], mid_w]
			for o in order:
				_vert(p, tri[o], ns[o], tint, us[o], ws[o])


## One triangle of a tube, wound so that it faces out.
func _tri(p: Dictionary, pos: Array[Vector3], nor: Array[Vector3], uvs: Array[Vector2], wts: Array, tint: Color, a: int, b: int, c: int) -> void:
	var gn := (pos[b] - pos[a]).cross(pos[c] - pos[a])
	if gn.length() < 1e-12:
		return
	var out := nor[a] + nor[b] + nor[c]
	# Godot draws clockwise triangles as the front: the winding's normal points inward
	var order := [a, b, c] if gn.dot(out) <= 0.0 else [a, c, b]
	for i in order:
		_vert(p, pos[i], nor[i], tint, uvs[i], wts[i])


## Adds a block to a group: `size` at the bottom, the top scaled by `top` (x, z) and slid by `shift`,
## turned by `rot`, centred on `c`. Blocks are for the hard things people wear and carry; the body
## itself is tubes (_tube). A block goes with the bone it sits on.
func _box(g: String, c: Vector3, size: Vector3, col: Color, top := Vector2.ONE, shift := Vector2.ZERO, rot := Vector3.ZERO) -> Dictionary:
	var mesh_g := "body"
	var bone := B_CHEST
	var origin := Vector3.ZERO
	var xf := Transform3D.IDENTITY
	match g:
		"head":
			mesh_g = "head"
			bone = B_HEAD
		"body":
			# Everything on the body from the jaw up goes on the head's own mesh (see lose_head)
			if _split_head and c.y >= _shoulder_y + 0.07:
				mesh_g = "head"
				bone = B_HEAD
			elif c.y < _hip_y + 0.10:
				bone = B_HIPS
		"leg_l", "leg_r":
			origin = _pivot(g)
			bone = B_LEG_L if g == "leg_l" else B_LEG_R
			if c.y < _ankle():
				bone += 2
			elif c.y < _knee():
				bone += 1
		"arm_l", "arm_r":
			origin = _pivot(g)
			bone = B_ARM_L if g == "arm_l" else B_ARM_R
			var side := "left" if g == "arm_l" else "right"
			if _held_item and _unbend.has(side):
				# Given where the bent arm holds it; stored where it is with the arm straight
				xf = _unbend[side]
				bone += 1
			elif c.y < _elbow():
				bone += 1
	if _force_bone >= 0:
		bone = _force_bone
	if _target != "":
		mesh_g = _target
	var p := _part(mesh_g)
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var tx := hx * top.x
	var tz := hz * top.y
	var basis := Basis.from_euler(rot)
	var q := [
		Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz),
		Vector3(-tx + shift.x, hy, -tz + shift.y), Vector3(tx + shift.x, hy, -tz + shift.y),
		Vector3(tx + shift.x, hy, tz + shift.y), Vector3(-tx + shift.x, hy, tz + shift.y),
	]
	for i in q.size():
		q[i] = xf * (basis * q[i] + c) + origin
	var centre := xf * c + origin
	var faces := [[0, 1, 2, 3], [7, 6, 5, 4], [4, 5, 1, 0], [6, 7, 3, 2], [5, 6, 2, 1], [7, 4, 0, 3]]
	var r := _box_rect
	var corner := [Vector2(r.position.x + 0.3, r.position.y + 0.3), Vector2(r.end.x - 0.3, r.position.y + 0.3),
		Vector2(r.end.x - 0.3, r.end.y - 0.3), Vector2(r.position.x + 0.3, r.end.y - 0.3)]
	var bones := [bone, 1.0]
	var start: int = p.v.size()
	for f in faces:
		var a: Vector3 = q[f[0]]
		var b: Vector3 = q[f[1]]
		var cc: Vector3 = q[f[2]]
		var d: Vector3 = q[f[3]]
		var mid := (a + b + cc + d) * 0.25
		var n := (b - a).cross(cc - a)
		if n.length() < 1e-9:
			n = (cc - a).cross(d - a)
		if n.length() < 1e-9:
			continue
		n = n.normalized()
		var out := mid - centre
		# Godot draws clockwise triangles as the front: the winding's normal points inward
		var tris := [[0, 1, 2], [0, 2, 3]]
		if n.dot(out) > 0.0:
			tris = [[0, 2, 1], [0, 3, 2]]
		else:
			n = -n
		var pts := [a, b, cc, d]
		for t in tris:
			for i: int in t:
				_vert(p, pts[i], n, col, corner[i] / float(ATLAS), bones)
	if _held_item:
		if not _in_hand.has(bone):
			_in_hand[bone] = [{"head": "Head", "book": "Book"}.get(mesh_g, "Mesh"), q]
		else:
			_in_hand[bone][1].append_array(q)
	return {"group": mesh_g, "from": start, "to": int(p.v.size())}


## The torso itself, built last, once it's known what is worn over it.
func _emit_torso() -> void:
	var pad := _shell_pad
	var w := _w
	var sy := _shoulder_y
	var mid := _hip_y + 0.26 * _h
	var rings := [
		_ring(_hip_y - 0.07, 0.120 * w, 0.078, 0.084, 0.0, [B_HIPS, 1.0]),
		_ring(_hip_y + 0.01, 0.150 * w + pad * 0.5, 0.094 + pad * 0.5, 0.100 + pad * 0.5, 0.0, [B_HIPS, 1.0]),
		_ring(_hip_y + 0.10, 0.140 * w + pad, 0.090 + pad, 0.088 + pad, 0.0, [B_HIPS, 0.5, B_CHEST, 0.5]),
		_ring(mid, 0.156 * w + pad, _front(mid) + pad, 0.092 + pad, 0.0, [B_CHEST, 1.0]),
		_ring(sy - 0.065, 0.200 * w + pad, 0.104 + pad, 0.098 + pad, 0.0, [B_CHEST, 1.0]),
		_ring(sy + 0.004, 0.200 * w + pad, 0.086 + pad, 0.088 + pad, 0.0, [B_CHEST, 1.0]),
		_ring(sy + 0.036, 0.110 * w + pad, 0.064 + pad, 0.070 + pad, 0.0, [B_CHEST, 1.0]),
		_ring(sy + 0.05, 0.052, 0.052, 0.054, 0.0, [B_CHEST, 1.0]),
	]
	for ring: Dictionary in rings:
		ring["v"] = float(_torso_row_f(float(ring["y"])))
	_tube("body", Vector3.ZERO, rings, 10, R_TORSO, Color.WHITE, 1, 0.78)
	if _shell_col.a > 0.0:
		_collar(_shell_col.lightened(0.10))


func _torso_row_f(y: float) -> float:
	var top := _shoulder_y + 0.05
	var bottom := _hip_y - 0.07
	return clampf((top - y) / (top - bottom), 0.0, 1.0)


func _finish() -> void:
	if _torso_done:
		_emit_torso()
	char_texture = ImageTexture.create_from_image(_img)
	char_material = StandardMaterial3D.new()
	char_material.vertex_color_use_as_albedo = true
	char_material.albedo_texture = char_texture
	char_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	char_material.roughness = 1.0
	char_material.metallic_specular = 0.0
	char_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	for g in ["body", "head", "book"]:
		if _parts.has(g):
			_mesh(_parts[g], {"head": "Head", "book": "Book"}.get(g, "Mesh"))
	_parts = {}
	if not _face_args.is_empty():
		face = FACE.new()
		face.setup(_img, char_texture, _face_args[0], _face_args[1], _face_args[2], _face_args[3], _quirk)
	sync()


## A skinned mesh of its own, from one part's triangles.
func _mesh(part: Dictionary, mesh_name: String) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = part.v
	arrays[Mesh.ARRAY_NORMAL] = part.n
	arrays[Mesh.ARRAY_COLOR] = part.c
	arrays[Mesh.ARRAY_TEX_UV] = part.uv
	arrays[Mesh.ARRAY_BONES] = part.b
	arrays[Mesh.ARRAY_WEIGHTS] = part.w
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = mesh
	mi.material_override = char_material
	mi.skin = _skin
	# A fixed box round anywhere the body can be (standing, lying, mid fall), so a camera that
	# can't see this person skips them without the bones being asked where they are
	mi.custom_aabb = AABB(Vector3(-1.2, -0.3, -2.0), Vector3(2.4, 2.6, 4.0))
	add_child(mi)
	mi.skeleton = mi.get_path_to(_rig)
	return mi


## The smile goes (R06, "He stops smiling"): the grin is painted out, and a thin flat mouth put in
## its place. (A small mesh named NoSmile is kept for the story's scripts to find.)
func stop_smiling() -> void:
	if get_node_or_null("NoSmile") != null or not bool(look.get("turned", false)):
		return
	if face != null:
		face.settle()
	var R := R_HEAD
	_pr(R, 23, 26, 40, 33, _head_skin)
	_shade(R, 24, 27, 39, 27, 0.06)
	_pr(R, 29, 28, 34, 28, Color(0.22, 0.07, 0.07))
	_shade(R, 30, 30, 33, 30, 0.08)
	char_texture.update(_img)
	if face != null:
		face.smile = false
		face.at_rest()
	_parts = {}
	_target = "nosmile"
	_force_bone = B_HEAD
	_box("body", _head + Vector3(0, -0.066, -0.104), Vector3(0.05, 0.006, 0.004), Color(0.22, 0.07, 0.07))
	_target = ""
	_force_bone = -1
	var mi := _mesh(_parts["nosmile"], "NoSmile")
	mi.layers = (get_node("Head") as MeshInstance3D).layers if has_node("Head") else 1
	_parts = {}


## A smile of their own: a plain mouth turns up at the corners (June, in the morning). Nothing like the other one.
func smile() -> void:
	if bool(look.get("turned", false)):
		return
	if face != null:
		face.settle()
	var R := R_HEAD
	var lip := Color(0.30, 0.10, 0.09)
	_pr(R, 28, 26, 36, 31, _head_skin)
	_pr(R, 29, 29, 34, 29, lip)
	for x: int in [28, 35]:
		_pp(R, x, 28, lip)
	for x: int in [27, 36]:
		_pp(R, x, 27, lip, 0.9)
		_shade(R, x - 1, 24, x + 1, 25, -0.10)   # the cheeks go up with it
	_pr(R, 30, 30, 33, 30, _head_skin.lerp(Color(0.66, 0.30, 0.28), 0.5))
	_shade(R, 30, 32, 33, 32, 0.08)
	char_texture.update(_img)
	if face != null:
		face.at_rest()


## The shotgun took the head (main.gd _blow_head_off): the head's mesh goes, and a ragged stump
## is left at the neck. Returns false for a body built without a head of its own.
func lose_head() -> bool:
	var head := get_node_or_null("Head") as MeshInstance3D
	if head == null:
		return false
	head.visible = false
	var smile := get_node_or_null("NoSmile") as Node3D
	if smile:
		smile.visible = false
	if get_node_or_null("Stump") != null:
		return true
	_parts = {}
	_target = "stump"
	_force_bone = B_CHEST
	var top := _shoulder_y + 0.10
	_box("body", Vector3(0, top, 0), Vector3(0.11, 0.035, 0.11), Color(0.36, 0.05, 0.05))
	_box("body", Vector3(0, top + 0.03, 0.0), Vector3(0.045, 0.04, 0.045), Color(0.85, 0.80, 0.70))   # bone
	for x in [-0.04, 0.04]:
		_box("body", Vector3(x, top + 0.02, -0.03), Vector3(0.03, 0.03, 0.025), Color(0.5, 0.06, 0.06))
	_box("body", Vector3(0, _shoulder_y - 0.02, -0.115 - _shell_pad), Vector3(0.12, 0.14, 0.01), Color(0.38, 0.04, 0.04))   # down the front
	_target = ""
	_force_bone = -1
	var mi := _mesh(_parts["stump"], "Stump")
	mi.layers = head.layers
	_parts = {}
	return true


func has_head() -> bool:
	var head := get_node_or_null("Head") as Node3D
	return head != null and head.visible


## Where the head is, in the world (wherever the body has put it).
func head_point() -> Vector3:
	if head_node == null or not head_node.is_inside_tree():
		return to_global(_head)
	return head_node.global_transform * (_head - _rest[B_HEAD])


# ---------------------------------------------------------------- taken off by a blade

## What Dracula's Sword can take off a body (main.gd _dismember): each part's bones, and the joint
## it comes away at.
const LIMBS := {"arm_l": [[B_ARM_L, B_FORE_L, B_HAND_L], B_ARM_L], "arm_r": [[B_ARM_R, B_FORE_R, B_HAND_R], B_ARM_R],
	"leg_l": [[B_LEG_L, B_SHIN_L, B_FOOT_L], B_LEG_L], "leg_r": [[B_LEG_R, B_SHIN_R, B_FOOT_R], B_LEG_R], "head": [[B_HEAD, B_JAW], B_HEAD]}
const SEVERED := preload("res://scripts/severed.gd")
var severed: Array = []      # what's gone from this body


## Whether `part` can come off this body: it's still on, and it shows. A leg under a robe that
## reaches the floor doesn't.
func can_sever(part: String) -> bool:
	if not LIMBS.has(part) or severed.has(part) or get_node_or_null("Mesh") == null:
		return false
	if part == "head":
		return has_head()
	return not part.begins_with("leg") or _skirt_top < 0.0 or _skirt_hem > 0.35 * _h


## Takes `part` off: its triangles leave the body's mesh and a red stump with the bone in it is left.
## Returns the piece as a mesh of its own, standing where it was in the world and not yet in the
## tree, or null. With `keep` false nothing is made of it (a body that was cut on an earlier visit).
func sever(part: String, keep := true) -> MeshInstance3D:
	if not can_sever(part):
		return null
	severed.append(part)
	var bones: Array = LIMBS[part][0]
	var joint: int = LIMBS[part][1]
	var at: Transform3D = _nodes[joint].global_transform if is_inside_tree() else Transform3D.IDENTITY
	var piece: MeshInstance3D = null
	if part == "head":
		var head := get_node("Head") as MeshInstance3D
		if keep:
			piece = _piece([head.mesh.surface_get_arrays(0)], joint)
			for thing in head_node.get_children():
				if thing != jaw:   # a blindfold goes with the head
					head_node.remove_child(thing)
					piece.add_child(thing)
		else:
			for thing in head_node.get_children():
				if thing != jaw:
					(thing as Node3D).visible = false
		lose_head()
	else:
		var body := get_node("Mesh") as MeshInstance3D
		var cut := _split(body.mesh.surface_get_arrays(0), bones, part.begins_with("leg"))
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cut[0])
		body.mesh = mesh
		if keep:
			piece = _piece([cut[1]], joint)
		var hand: Node3D = {"arm_l": hand_l, "arm_r": hand_r}.get(part)
		if hand != null:
			for thing in hand.get_children():
				(thing as Node3D).visible = false
		var book := get_node_or_null("Book") as MeshInstance3D
		if book != null and part == "arm_r":
			book.visible = false
		_stump(part)
	if piece != null:
		piece.set_meta("at", at)
	return piece


## A body's triangles in two: [what stays, what goes with `bones`]. A coat's skirt hangs partly from
## the thighs, so for a leg only its own cloth and shoe go (they have their own patches of the texture).
func _split(arrays: Array, bones: Array, leg: bool) -> Array:
	var out := []
	for i in 2:
		out.append({"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "b": PackedInt32Array(), "w": PackedFloat32Array()})
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var b: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var cloth := [Rect2(R_LEG).grow(0.5), Rect2(R_SHOE).grow(0.5)]
	for t in range(0, v.size(), 3):
		var on := 0.0
		for k in 3:
			for j in 4:
				if bones.has(b[(t + k) * 4 + j]):
					on += w[(t + k) * 4 + j]
		var goes := on > 1.8
		if goes and leg:
			var px := (uv[t] + uv[t + 1] + uv[t + 2]) / 3.0 * float(ATLAS)
			goes = cloth.any(func(r: Rect2) -> bool: return r.has_point(px))
		var p: Dictionary = out[1 if goes else 0]
		for k in 3:
			p.v.append(v[t + k])
			p.n.append(n[t + k])
			p.c.append(c[t + k])
			p.uv.append(uv[t + k])
			for j in 4:
				p.b.append(b[(t + k) * 4 + j])
				p.w.append(w[(t + k) * 4 + j])
	return out.map(func(p: Dictionary) -> Array:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p.v
		a[Mesh.ARRAY_NORMAL] = p.n
		a[Mesh.ARRAY_COLOR] = p.c
		a[Mesh.ARRAY_TEX_UV] = p.uv
		a[Mesh.ARRAY_BONES] = p.b
		a[Mesh.ARRAY_WEIGHTS] = p.w
		return a)


## The piece itself: a plain mesh about its joint, hanging straight, raw at the end it was cut.
func _piece(from: Array, joint: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for arrays: Array in from:
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in v.size():
			st.set_normal(arrays[Mesh.ARRAY_NORMAL][i])
			st.set_color(arrays[Mesh.ARRAY_COLOR][i])
			st.set_uv(arrays[Mesh.ARRAY_TEX_UV][i])
			st.add_vertex(v[i] - _rest[joint])
	# The cut end: red, with the bone showing. (The last corner of the texture is plain white.)
	var white := (Vector2(R_WHITE.position) + Vector2(4, 4)) / float(ATLAS)
	var end := Vector3(0, 0.02 if joint != B_HEAD else -0.02, 0)
	var wide := 0.055 if joint == B_HEAD else 0.065
	for block: Array in [[wide, 0.02, Color(0.42, 0.04, 0.04)], [0.022, 0.035, Color(0.85, 0.80, 0.70)]]:
		var box := BoxMesh.new()
		box.size = Vector3(float(block[0]) * 1.4, float(block[1]) * 2.0, float(block[0]) * 1.4)
		var a := box.surface_get_arrays(0)
		for i: int in a[Mesh.ARRAY_INDEX]:
			st.set_normal(a[Mesh.ARRAY_NORMAL][i])
			st.set_color(block[2])
			st.set_uv(white)
			st.add_vertex((a[Mesh.ARRAY_VERTEX][i] as Vector3) + end)
	var mi: MeshInstance3D = SEVERED.new()
	mi.name = "Severed"
	mi.mesh = st.commit()
	mi.material_override = char_material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## What's left on the body where an arm or a leg was.
func _stump(part: String) -> void:
	var arm := part.begins_with("arm")
	_parts = {}
	_target = "stump"
	_force_bone = B_CHEST if arm else B_HIPS
	var at: Vector3 = _rest[LIMBS[part][1]]
	var in_ := 1.0 if part.ends_with("_l") else -1.0
	if arm:
		_box("body", at + Vector3(0.022 * in_, -0.02, 0), Vector3(0.05, 0.12, 0.10), Color(0.36, 0.05, 0.05))
		_box("body", at + Vector3(-0.006 * in_, -0.015, 0), Vector3(0.03, 0.04, 0.04), Color(0.85, 0.80, 0.70))
		_box("body", at + Vector3(0.03 * in_, -0.20, -0.02), Vector3(0.03, 0.26, 0.07), Color(0.34, 0.03, 0.03))   # down the side
	else:
		_box("body", at + Vector3(0, -0.05, 0), Vector3(0.12, 0.06, 0.12), Color(0.36, 0.05, 0.05))
		_box("body", at + Vector3(0, -0.09, 0), Vector3(0.045, 0.05, 0.045), Color(0.85, 0.80, 0.70))
	_target = ""
	_force_bone = -1
	var mi := _mesh(_parts["stump"], "Stump_" + part)
	mi.layers = (get_node("Mesh") as MeshInstance3D).layers
	_parts = {}

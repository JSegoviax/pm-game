extends Node3D
## One of the people in P.M., built in code from chunky, flat-shaded blocks, the way PS1 models were.
##
## Every block is vertex-coloured and merged into five meshes (body, two arms, two legs) that share one
## material, so a person costs five draw calls. Arms and legs hang from shoulder and hip pivots, so
## they can swing when walking and reach out when one of the turned comes for you. A `jointed` person
## (the reporter you play) also bends at the knees and elbows, each lower half its own mesh, so they
## can run with knees driving and arms pumping: eight draw calls instead of five.
##
## Reporters are dressed from their number: coat, colours, hair, hat, build and the things they carry
## all come from it, so every reporter looks different, and the reporter you meet in Cold Storage
## looks exactly like the one you played the night before.

## Everyone the game can build.
const KINDS := ["reporter", "member", "benefactor", "worshipper", "nurse", "sleeper", "subject",
	"observer", "choir", "founder", "editor"]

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

var kind := ""
var jointed := false   # set before building: knees and elbows bend (for whoever runs)
var look := {}
var char_material: StandardMaterial3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var fore_l: Node3D   # forearm and hand, hung from the elbow (null when the arm holds something bent)
var fore_r: Node3D
var shin_l: Node3D   # shin and shoe, hung from the knee
var shin_r: Node3D

var _parts := {}     # group name -> {"v": PackedVector3Array, "n": PackedVector3Array, "c": PackedColorArray}
var _bent := {}      # arms that hold something in front of the body stay bent
var _swing := 1.0    # how far the legs swing (long robes swing less)
var _reach := 0.0    # 0 arms down, 1 arms out in front
var _h := 1.0
var _w := 1.0
var _hip_y := 0.9
var _shoulder_y := 1.4
var _head := Vector3.ZERO
var _shell_pad := 0.0
var _skirt_top := -1.0
var _skirt_hem := 0.0
var _skirt_flare := 1.0
var _head_skin := Color.WHITE
var _split_head := true   # the head (from the jaw up) is a mesh of its own, so a shotgun can take it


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
func build_reporter(n: int, turned := false) -> void:
	look = reporter_look(n)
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
	_satchel(look.bag, look.bag_side)
	if look.camera:
		_camera()
	# The notebook, held up in front: you can always tell which way the reporter faces
	_hand_item("right", Vector3(0.13, 0.17, 0.025), Color(0.88, 0.85, 0.72))
	_hand_item("right", Vector3(0.012, 0.15, 0.01), Color(0.10, 0.10, 0.12), Vector3(0.06, 0.02, -0.02))  # pencil
	_finish()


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
			_skirt(robe, 0.03, 1.3)
			# The white surplice over the robe
			var top := _shoulder_y + 0.02
			var low := _hip_y - 0.05
			_box("body", Vector3(0, (top + low) * 0.5, 0), Vector3(0.36 * _w, top - low, 0.25), Color(0.88, 0.86, 0.80), Vector2(1.1, 1.0))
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
				_box("body", Vector3(0, y, _surface_z(y) - 0.008), Vector3(0.018, 0.018, 0.012), Color(0.20, 0.20, 0.22))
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
			_shell(shirt, 0.012)
			_belt(Color(0.12, 0.08, 0.05), _hip_y + 0.12)
			# The tie, pulled loose: the knot sits low and a little to one side
			_box("body", Vector3(0.015, _shoulder_y - 0.08, _surface_z(_shoulder_y - 0.08) - 0.012), Vector3(0.05, 0.045, 0.02), Color(0.40, 0.12, 0.10))
			_front_strip(Color(0.40, 0.12, 0.10), _shoulder_y - 0.36, 0.04, -0.006)
			# Braces over the shoulders
			for x in [-0.09, 0.09]:
				_skirt_panel(x * _w, 0.025, _hip_y + 0.12, _shoulder_y + 0.02, Color(0.30, 0.12, 0.10), 0.004)
			_arms(shirt, skin, false, 1.0, true)   # sleeves rolled to the elbow
			_head_and_face(skin, Color(0.62, 0.60, 0.56), false, "mustache", 0.3)
			_hair("balding", Color(0.70, 0.69, 0.66))
			_glasses(Color(0.10, 0.08, 0.06))
	look.skin = skin
	look.turned = turned
	_finish()



## Burned: the body goes black.
func scorch() -> void:
	char_material.albedo_color = Color(0.10, 0.09, 0.08)


## Moves the limbs. `phase` advances while walking; `moving` false lets the limbs settle;
## `reach` raises the arms in front (the turned reaching for you, or the reporter aiming).
## `run` (0 to 1) blends the walk into a run: longer, higher-kneed strides, the back foot kicking up
## behind, elbows bent at about a right angle and pumping. Lean and bounce are `run_lean()` and
## `stride_bob()`, so the owner can mix them with its own poses.
func animate(phase: float, moving: bool, reach := false, delta := 0.016, run := 0.0) -> void:
	_reach = move_toward(_reach, 1.0 if reach else 0.0, delta * 4.0)
	var r := clampf(run, 0.0, 1.0) if moving else 0.0
	var s := sin(phase)
	for side: int in [-1, 1]:
		# Left leg leads with +sin, right with -sin. A leg is swinging forward while its angle grows.
		var t := s * float(-side)
		var drive := maxf(0.0, cos(phase + 0.5) * float(-side))   # heel kick, just after the toe leaves
		var walk_thigh := t * 0.55
		var run_thigh := t * 0.78 + 0.16
		var thigh := lerpf(walk_thigh, run_thigh, r) * _swing if moving else 0.0
		var knee := -lerpf(0.06 + 0.40 * drive, 0.30 + 1.55 * drive, r) * _swing if moving else 0.0
		var leg: Node3D = leg_l if side < 0 else leg_r
		var shin: Node3D = shin_l if side < 0 else shin_r
		leg.rotation.x = lerpf(leg.rotation.x, thigh, 0.5)
		if shin != null:
			shin.rotation.x = lerpf(shin.rotation.x, knee, 0.5)
	for side: String in ["left", "right"]:
		var a: Node3D = arm_l if side == "left" else arm_r
		var fore: Node3D = fore_l if side == "left" else fore_r
		# Arms swing against the legs: the left arm comes forward with the right leg
		var t := -s if side == "left" else s
		var swing := lerpf(t * 0.35, t * 0.72 + 0.12, r) if moving else 0.0
		swing *= 1.0 - _reach
		var target := swing + 1.35 * _reach   # positive x rotation points the arm forward (-z)
		if _bent.get(side, false):
			target = swing * lerpf(0.3, 0.55, r) + 0.25 * _reach
		a.rotation.x = lerpf(a.rotation.x, target, 0.5)
		if fore != null:
			# Elbows: nearly straight walking, about a right angle running, a little more on the way up
			var elbow := lerpf(0.12, 1.35 + 0.25 * maxf(0.0, t), r) if moving else 0.08
			fore.rotation.x = lerpf(fore.rotation.x, elbow * (1.0 - _reach), 0.5)


## How high the body rides at this point of the stride. Walking rides highest as the legs pass;
## running sinks as the legs pass (the knee takes the landing) and floats with the legs apart.
func stride_bob(phase: float, run := 0.0) -> float:
	var s := absf(sin(phase))
	return lerpf(0.03 * (1.0 - s), lerpf(-0.012, 0.065, s), clampf(run, 0.0, 1.0))


## How far forward a runner leans, from the ankles (negative x rotation tips forward).
static func run_lean(run: float) -> float:
	return -0.16 * clampf(run, 0.0, 1.0)


## How many triangles this person is made of.
func triangle_count() -> int:
	var n := 0
	for mi in find_children("*", "MeshInstance3D", true, false):
		n += (mi as MeshInstance3D).mesh.get_faces().size() / 3
	return n


# ---------------------------------------------------------------- the body

func _begin(h: float, w: float) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_parts = {}
	_bent = {}
	_swing = 1.0
	_shell_pad = 0.0
	_skirt_top = -1.0
	_h = h
	_w = w
	_hip_y = 0.90 * h
	_shoulder_y = _hip_y + 0.50 * h
	_head = Vector3(0, _shoulder_y + 0.20, 0)


## How far in front of the centre the chest is at height `y`.
func _front(y: float) -> float:
	var k := clampf((y - (_hip_y + 0.08)) / (_shoulder_y - _hip_y - 0.08), 0.0, 1.0)
	return lerpf(0.09, 0.104, k)


func _legs(trousers: Color, shoes: Color, bare := false) -> void:
	for side in [-1, 1]:
		var g := "leg_l" if side < 0 else "leg_r"
		var thigh_w := 0.13 * _w if not bare else 0.11 * _w
		_box(g, Vector3(0, -0.215 * _h, 0), Vector3(thigh_w, 0.43 * _h, 0.14), trousers, Vector2(1.15, 1.1))
		_box(g, Vector3(0, -0.625 * _h, 0.005), Vector3(0.10, 0.39 * _h, 0.11), trousers if not bare else trousers.darkened(0.05), Vector2(1.15, 1.1))
		# The knee: a block on the joint, so a bent knee shows no gap
		if jointed:
			_box(g, Vector3(0, _knee() - 0.001, 0.0), Vector3(0.105 if not bare else 0.095, 0.10, 0.12), trousers if not bare else trousers.darkened(0.05))
		_box(g, Vector3(0, -0.86 * _h, -0.035), Vector3(0.11, 0.08 * _h, 0.23), shoes, Vector2(0.95, 0.8))


func _torso(top: Color, hips: Color) -> void:
	_box("body", Vector3(0, _hip_y + 0.01, 0), Vector3(0.30 * _w, 0.16, 0.19), hips)
	var bottom := _hip_y + 0.08
	_box("body", Vector3(0, (bottom + _shoulder_y) * 0.5, 0), Vector3(0.29 * _w, _shoulder_y - bottom, 0.18), top, Vector2(1.38, 1.15))
	# Shoulders, rounded off
	_box("body", Vector3(0, _shoulder_y + 0.015, 0), Vector3(0.40 * _w, 0.05, 0.19), top, Vector2(0.7, 0.85))


## A garment worn over the torso (a coat or a jacket).
func _shell(color: Color, pad: float) -> void:
	var bottom := _hip_y - 0.02
	_shell_pad = pad
	_box("body", Vector3(0, (bottom + _shoulder_y + 0.04) * 0.5, 0), Vector3(0.31 * _w + pad * 2, _shoulder_y + 0.04 - bottom, 0.19 + pad * 2), color, Vector2(1.34, 1.12))


## A coat's or robe's skirt from the waist down to `hem`.
func _skirt(color: Color, hem: float, flare: float) -> void:
	var top := _hip_y + 0.10
	var size := Vector3(0.33 * _w * flare, top - hem, 0.22 * flare)
	_skirt_top = top
	_skirt_hem = hem
	_skirt_flare = flare
	_box("body", Vector3(0, (top + hem) * 0.5, 0.005), size, color, Vector2(1.0 / flare, 1.0 / flare))


## A darker band at the bottom of a robe: the hem drags on the floor.
func _hem(color: Color, hem: float, flare: float) -> void:
	var size := Vector3(0.33 * _w * flare + 0.012, 0.06, 0.22 * flare + 0.012)
	_box("body", Vector3(0, hem + 0.03, 0.005), size, color, Vector2(0.98, 0.98))


## Where the front of whatever is outermost sits (chest, coat or skirt) at height `y`.
func _surface_z(y: float) -> float:
	if _skirt_top < 0.0 or y > _skirt_top or y < _skirt_hem:
		return -(_front(y) + _shell_pad)
	var k := clampf((_skirt_top - y) / maxf(0.01, _skirt_top - _skirt_hem), 0.0, 1.0)
	return 0.005 - lerpf(0.11, 0.11 * _skirt_flare, k)


## A flat panel lying on the skirt's front between `low` and `high` (an apron, a stole, a seam).
func _skirt_panel(x: float, width: float, low: float, high: float, color: Color, out := 0.0) -> void:
	var zb := _surface_z(low) - 0.006 - out
	var zt := _surface_z(high) - 0.006 - out
	_box("body", Vector3(x, (low + high) * 0.5, zb), Vector3(width, high - low, 0.01), color, Vector2.ONE, Vector2(0, zt - zb))


func _front_strip(color: Color, low: float, width: float, out := 0.0) -> void:
	var top := _shoulder_y + 0.02
	_box("body", Vector3(0, (low + top) * 0.5, _surface_z(top) - 0.008 + out), Vector3(width, top - low, 0.012), color, Vector2(1.4, 1.0))


func _lapels(color: Color) -> void:
	for side in [-1, 1]:
		var y := _shoulder_y - 0.08
		_box("body", Vector3(side * 0.07 * _w, y, _surface_z(y) - 0.008), Vector3(0.05, 0.20, 0.012), color, Vector2(1.6, 1.0), Vector2.ZERO, Vector3(0, 0, side * 0.35))


func _belt(color: Color, y: float, height := 0.05) -> void:
	_box("body", Vector3(0, y, 0.0), Vector3(0.34 * _w, height, 0.235), color)
	_box("body", Vector3(0, y, -0.125), Vector3(0.05, height + 0.01, 0.012), color.lightened(0.3))


func _collar(color: Color) -> void:
	_box("body", Vector3(0, _shoulder_y + 0.05, 0), Vector3(0.13, 0.05, 0.13), color)


func _sigil(color: Color, y := -1.0, size := 0.12) -> void:
	if y < 0.0:
		y = _shoulder_y - 0.17
	var z := _surface_z(y) - 0.008
	# A ring of eight short bars, like the ring painted on the compound's walls
	var r := size * 0.5
	for i in 8:
		var a := TAU * i / 8.0
		_box("body", Vector3(cos(a) * r, y + sin(a) * r, z), Vector3(size * 0.17, size * 0.44, 0.01), color, Vector2.ONE, Vector2.ZERO, Vector3(0, 0, a))


func _arms(sleeve: Color, skin: Color, cuffs: bool, flare := 1.0, short := false) -> void:
	for side in ["left", "right"]:
		var g := "arm_l" if side == "left" else "arm_r"
		_box(g, Vector3(0, -0.15 * _h, 0), Vector3(0.095, 0.31 * _h, 0.10), sleeve, Vector2(1.1, 1.1))
		var fore := skin if short else sleeve
		if _bent.get(side, false):
			# Forearm pointing forward and in a little, hand out in front of the body
			var inward := 0.35 if side == "left" else -0.35
			var tip := Vector3(inward * 0.27, -0.29 * _h, -0.24 * 0.94)
			_box(g, Vector3(tip.x * 0.5, tip.y, tip.z * 0.5), Vector3(0.085 * flare, 0.085 * flare, 0.25), fore, Vector2.ONE, Vector2.ZERO, Vector3(0, -inward, 0))
			if cuffs:
				_box(g, Vector3(tip.x * 0.92, tip.y, tip.z * 0.92), Vector3(0.095, 0.095, 0.03), sleeve.darkened(0.25), Vector2.ONE, Vector2.ZERO, Vector3(0, -inward, 0))
			_box(g, tip + Vector3(inward * 0.05, 0, -0.04), Vector3(0.07, 0.075, 0.08), skin)
		else:
			# The elbow: a block on the joint, so a bent arm shows no gap
			if jointed:
				_box(g, Vector3(0, _elbow() - 0.001, -0.008), Vector3(0.09, 0.09, 0.095), sleeve if not short else skin)
			_box(g, Vector3(0, -0.44 * _h, -0.015), Vector3(0.085, 0.27 * _h, 0.09), fore, Vector2(1.0 / flare, 1.0 / flare))
			if cuffs:
				_box(g, Vector3(0, -0.57 * _h, -0.02), Vector3(0.093, 0.03, 0.098), sleeve.darkened(0.25))
			_box(g, Vector3(0, -0.625 * _h, -0.02), Vector3(0.07, 0.09, 0.08), skin, Vector2(0.9, 0.9))


## Something held in a bent arm's hand. `offset` moves it from the middle of the hand.
func _hand_item(side: String, size: Vector3, color: Color, offset := Vector3.ZERO) -> void:
	var g := "arm_l" if side == "left" else "arm_r"
	var inward := 0.35 if side == "left" else -0.35
	var hand := Vector3(inward * 0.27 + inward * 0.05, -0.29 * _h + 0.05, -0.24 * 0.94 - 0.06)
	_box(g, hand + offset, size, color)


# ---------------------------------------------------------------- heads

## The head and face. Turned residents are grey, with dark sunken eyes and a fixed smile.
## `grin` scales that smile (0 for none). `gaunt`: hollow cheeks.
func _head_and_face(skin: Color, brow_c: Color, turned: bool, facial_hair: String, grin := 1.0, gaunt := false) -> void:
	var s := skin
	if turned:
		s = skin.lerp(TURNED_GREY, 0.45).darkened(0.05)
	var hc := _head
	# Neck
	_box("body", Vector3(0, _shoulder_y + 0.06, 0), Vector3(0.095, 0.085, 0.095), s)
	# Skull and jaw
	_box("body", hc + Vector3(0, 0.035, 0), Vector3(0.19, 0.15, 0.21), s, Vector2(0.92, 0.92))
	_box("body", hc + Vector3(0, -0.07, -0.01), Vector3(0.17, 0.08, 0.18), s, Vector2(1.12, 1.15))
	_box("body", hc + Vector3(0, -0.125, -0.02), Vector3(0.11, 0.035, 0.12), s if not gaunt else s.darkened(0.1), Vector2(1.45, 1.4))
	# Ears
	for x in [-0.1, 0.1]:
		_box("body", hc + Vector3(x, 0.0, 0.01), Vector3(0.02, 0.05, 0.035), s.darkened(0.08))
	var fz := -0.105
	# Brows, eyes, nose, mouth
	var socket := s.darkened(0.35) if turned or gaunt else s.darkened(0.08)
	for x in [-0.045, 0.045]:
		_box("body", hc + Vector3(x, 0.018, fz - 0.002), Vector3(0.06, 0.04, 0.01), socket)
		var eye := Vector3(0.026, 0.016, 0.01) if not turned else Vector3(0.032, 0.024, 0.01)
		if not turned:
			_box("body", hc + Vector3(x, 0.018, fz - 0.006), Vector3(0.038, 0.016, 0.006), Color(0.92, 0.90, 0.86))
		_box("body", hc + Vector3(x, 0.018, fz - 0.009), eye, Color(0.03, 0.03, 0.03))
		_box("body", hc + Vector3(x, 0.052, fz - 0.006), Vector3(0.05, 0.012, 0.012), brow_c.darkened(0.2))
	_box("body", hc + Vector3(0, -0.015, fz - 0.012), Vector3(0.032, 0.05, 0.03), s.darkened(0.06), Vector2(0.7, 0.6))
	if turned and grin > 0.0:
		# The smile they all wear, too wide, with the teeth showing
		_box("body", hc + Vector3(0, -0.062, fz - 0.004), Vector3(0.12 * grin + 0.02, 0.026, 0.01), Color(0.40, 0.04, 0.05), Vector2(1.15, 1.0))
		_box("body", hc + Vector3(0, -0.058, fz - 0.008), Vector3(0.10 * grin + 0.01, 0.01, 0.006), Color(0.90, 0.88, 0.76))
		# Tonic at the corner of the mouth
		_box("body", hc + Vector3(0.04, -0.085, fz - 0.004), Vector3(0.015, 0.03, 0.006), TONIC)
		# Dark veins up the neck
		for x in [-0.03, 0.035]:
			_box("body", Vector3(x, _shoulder_y + 0.06, -0.05), Vector3(0.008, 0.07, 0.006), Color(0.18, 0.22, 0.15))
	else:
		_box("body", hc + Vector3(0, -0.062, fz - 0.004), Vector3(0.06, 0.014, 0.01), s.darkened(0.35).lerp(Color(0.5, 0.2, 0.2), 0.3))
	if gaunt:
		for x in [-0.07, 0.07]:
			_box("body", hc + Vector3(x, -0.05, fz + 0.012), Vector3(0.03, 0.05, 0.01), s.darkened(0.25))
	match facial_hair:
		"stubble":
			_box("body", hc + Vector3(0, -0.095, -0.005), Vector3(0.175, 0.07, 0.19), brow_c.lerp(s, 0.55), Vector2(1.12, 1.12))
		"mustache":
			_box("body", hc + Vector3(0, -0.042, fz - 0.012), Vector3(0.075, 0.02, 0.012), brow_c)
		"beard":
			_box("body", hc + Vector3(0, -0.10, -0.02), Vector3(0.18, 0.09, 0.18), brow_c, Vector2(1.08, 1.12))
			_box("body", hc + Vector3(0, -0.20, -0.06), Vector3(0.12, 0.14, 0.08), brow_c, Vector2(1.4, 1.5))
			_box("body", hc + Vector3(0, -0.042, fz - 0.012), Vector3(0.08, 0.02, 0.012), brow_c)
	_head_skin = s


func _hair(style: String, c: Color) -> void:
	var hc := _head
	var top := hc + Vector3(0, 0.115, 0.005)
	match style:
		"bald":
			return
		"buzz":
			_box("body", hc + Vector3(0, 0.085, 0.01), Vector3(0.196, 0.06, 0.216), c.lerp(_head_skin, 0.45))
			return
		"balding":
			_box("body", hc + Vector3(0, 0.02, 0.045), Vector3(0.20, 0.09, 0.13), c)
			for x in [-0.098, 0.098]:
				_box("body", hc + Vector3(x, 0.02, 0.0), Vector3(0.012, 0.07, 0.12), c)
			return
	# Every other style starts with a cap of hair over the top and back of the head
	var cap_h := 0.055 if style != "curly" else 0.085
	var cap_w := 0.205 if style != "curly" else 0.245
	_box("body", top + Vector3(0, cap_h * 0.3, 0), Vector3(cap_w, cap_h, cap_w + 0.02), c, Vector2(0.85, 0.85))
	_box("body", hc + Vector3(0, 0.015, 0.088), Vector3(cap_w - 0.005, 0.15, 0.05), c)
	for x in [-1, 1]:
		_box("body", hc + Vector3(x * (cap_w * 0.5 - 0.005), 0.045, 0.02), Vector3(0.015, 0.09, 0.15), c)
	# A fringe at the front
	_box("body", hc + Vector3(0.02 if style == "side part" else 0.0, 0.085, -0.1), Vector3(0.15 if style != "side part" else 0.17, 0.03, 0.02), c)
	match style:
		"long":
			_box("body", hc + Vector3(0, -0.10, 0.09), Vector3(0.20, 0.26, 0.05), c, Vector2(0.95, 1.0))
			for x in [-0.1, 0.1]:
				_box("body", hc + Vector3(x, -0.06, 0.03), Vector3(0.022, 0.20, 0.10), c)
		"bob":
			for x in [-0.102, 0.102]:
				_box("body", hc + Vector3(x, -0.03, 0.0), Vector3(0.025, 0.13, 0.17), c)
			_box("body", hc + Vector3(0, -0.04, 0.09), Vector3(0.21, 0.12, 0.05), c)
		"ponytail":
			_box("body", hc + Vector3(0, 0.02, 0.13), Vector3(0.05, 0.05, 0.04), c)
			_box("body", hc + Vector3(0, -0.08, 0.145), Vector3(0.045, 0.18, 0.04), c, Vector2(1.4, 1.2))
		"bun":
			_box("body", hc + Vector3(0, 0.07, 0.13), Vector3(0.09, 0.08, 0.07), c, Vector2(0.75, 0.75))
		"curly":
			_box("body", hc + Vector3(0, -0.02, 0.1), Vector3(0.23, 0.14, 0.06), c)
		"slick":
			_box("body", hc + Vector3(0, 0.06, 0.06), Vector3(0.20, 0.07, 0.15), c.darkened(0.1))


func _hat(style: String, c: Color) -> void:
	var hc := _head
	match style:
		"fedora":
			_box("body", hc + Vector3(0, 0.105, 0.0), Vector3(0.34, 0.02, 0.33), c)
			_box("body", hc + Vector3(0, 0.155, 0.005), Vector3(0.21, 0.09, 0.22), c, Vector2(0.85, 0.75))
			_box("body", hc + Vector3(0, 0.125, 0.005), Vector3(0.215, 0.025, 0.225), c.darkened(0.5))
		"flat cap":
			_box("body", hc + Vector3(0, 0.135, 0.01), Vector3(0.22, 0.065, 0.24), c, Vector2(0.95, 0.85))
			_box("body", hc + Vector3(0, 0.105, -0.13), Vector3(0.18, 0.02, 0.07), c.darkened(0.15))
		"beanie":
			_box("body", hc + Vector3(0, 0.11, 0.008), Vector3(0.215, 0.10, 0.23), c, Vector2(0.8, 0.8))
			_box("body", hc + Vector3(0, 0.07, 0.008), Vector3(0.22, 0.03, 0.235), c.darkened(0.2))


func _glasses(c: Color) -> void:
	var hc := _head
	for x in [-0.045, 0.045]:
		var p := hc + Vector3(x, 0.018, -0.119)
		_box("body", p + Vector3(0, 0.02, 0), Vector3(0.052, 0.008, 0.006), c)
		_box("body", p + Vector3(0, -0.02, 0), Vector3(0.052, 0.008, 0.006), c)
		_box("body", p + Vector3(x * 0.5, 0, 0), Vector3(0.008, 0.04, 0.006), c)
	_box("body", hc + Vector3(0, 0.025, -0.119), Vector3(0.04, 0.006, 0.006), c)
	for x in [-0.1, 0.1]:
		_box("body", hc + Vector3(x, 0.03, -0.05), Vector3(0.006, 0.006, 0.12), c)


func _scarf(c: Color) -> void:
	_box("body", Vector3(0, _shoulder_y + 0.05, 0), Vector3(0.16, 0.06, 0.16), c)
	_box("body", Vector3(0.05, _shoulder_y - 0.08, _surface_z(_shoulder_y) - 0.008), Vector3(0.05, 0.22, 0.02), c)


func _hood_down(c: Color) -> void:
	_box("body", Vector3(0, _shoulder_y + 0.02, 0.10), Vector3(0.22, 0.12, 0.08), c.darkened(0.12), Vector2(1.2, 1.0))


func _hood_up(c: Color) -> void:
	var hc := _head
	_box("body", hc + Vector3(0, 0.04, 0.025), Vector3(0.25, 0.22, 0.25), c, Vector2(0.75, 0.85))
	_box("body", hc + Vector3(0, -0.06, 0.08), Vector3(0.26, 0.20, 0.14), c)
	for x in [-0.12, 0.12]:
		_box("body", hc + Vector3(x, -0.02, -0.06), Vector3(0.025, 0.20, 0.10), c)


func _satchel(c: Color, side: String) -> void:
	var sx := -1.0 if side == "left" else 1.0
	var hip_x := sx * (0.20 * _w + 0.035)
	_box("body", Vector3(hip_x, _hip_y - 0.02, 0.02), Vector3(0.07, 0.21, 0.28), c)
	_box("body", Vector3(hip_x + sx * 0.008, _hip_y + 0.05, 0.02), Vector3(0.065, 0.09, 0.285), c.darkened(0.25))
	_box("body", Vector3(hip_x + sx * 0.04, _hip_y + 0.02, 0.02), Vector3(0.008, 0.03, 0.04), Color(0.75, 0.70, 0.50))
	# The strap, over the other shoulder and across the chest and back
	for face in [-1, 1]:
		var a := Vector3(-sx * 0.15 * _w, _shoulder_y + 0.02, face * (_front(_shoulder_y) + _shell_pad + 0.012))
		var b := Vector3(hip_x * 0.85, _hip_y + 0.08, face * (_front(_hip_y) + _shell_pad + 0.02))
		var mid := (a + b) * 0.5
		var length := Vector2(b.x - a.x, b.y - a.y).length()
		var angle := atan2(b.x - a.x, a.y - b.y)
		_box("body", mid, Vector3(0.035, length, 0.012), c.darkened(0.15), Vector2.ONE, Vector2.ZERO, Vector3(0, 0, angle))


func _camera() -> void:
	var y := _shoulder_y - 0.24
	var z := _surface_z(y) - 0.008
	_box("body", Vector3(0, y, z), Vector3(0.12, 0.075, 0.06), Color(0.08, 0.08, 0.09))
	_box("body", Vector3(0.015, y, z - 0.045), Vector3(0.05, 0.05, 0.04), Color(0.15, 0.15, 0.16))
	_box("body", Vector3(0.015, y, z - 0.066), Vector3(0.03, 0.03, 0.005), Color(0.35, 0.40, 0.50))
	_box("body", Vector3(-0.04, y + 0.045, z + 0.01), Vector3(0.025, 0.015, 0.03), Color(0.6, 0.6, 0.62))
	for x in [-0.055, 0.055]:
		_box("body", Vector3(x, (y + _shoulder_y + 0.05) * 0.5, _surface_z(_shoulder_y) - 0.008), Vector3(0.012, _shoulder_y + 0.05 - y, 0.01), Color(0.1, 0.1, 0.1))


# ---------------------------------------------------------------- meshes

## Adds a block to a group: `size` at the bottom, the top scaled by `top` (x, z) and slid by `shift`,
## turned by `rot`, centred on `c`. Returns a handle used to light it up.
func _box(g: String, c: Vector3, size: Vector3, col: Color, top := Vector2.ONE, shift := Vector2.ZERO, rot := Vector3.ZERO) -> Dictionary:
	# Everything on the body from the jaw up goes on the head's own mesh (see lose_head)
	if g == "body" and _split_head and c.y >= _shoulder_y + 0.07:
		g = "head"
	# Anything on a limb below the knee or a straight arm's elbow goes on the lower half,
	# measured from that joint
	if not jointed:
		pass
	elif g.begins_with("leg_") and c.y < _knee():
		g = "shin_" + g.right(1)
		c.y -= _knee()
	elif g.begins_with("arm_") and c.y < _elbow() and not _bent.get("left" if g == "arm_l" else "right", false):
		g = "fore_" + g.right(1)
		c.y -= _elbow()
	if not _parts.has(g):
		_parts[g] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray()}
	var p: Dictionary = _parts[g]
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
		q[i] = basis * q[i] + c
	var centre := c
	var faces := [[0, 1, 2, 3], [7, 6, 5, 4], [4, 5, 1, 0], [6, 7, 3, 2], [5, 6, 2, 1], [7, 4, 0, 3]]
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
		var tris := [[a, b, cc], [a, cc, d]]
		if n.dot(out) > 0.0:
			tris = [[a, cc, b], [a, d, cc]]
		else:
			n = -n
		for t in tris:
			for v in t:
				p.v.append(v)
				p.n.append(n)
				p.c.append(col)
	return {"group": g, "from": start, "to": int(p.v.size())}


## Where the knee sits below the hip, and the elbow below the shoulder pivot.
func _knee() -> float:
	return -0.43 * _h


func _elbow() -> float:
	return -0.31 * _h


func _finish() -> void:
	char_material = StandardMaterial3D.new()
	char_material.vertex_color_use_as_albedo = true
	char_material.roughness = 1.0
	char_material.metallic_specular = 0.0
	char_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var pivots := {
		"body": [null, Vector3.ZERO],
		"head": [null, Vector3.ZERO],
		"arm_l": ["arm_l", Vector3(-(0.20 * _w + 0.05), _shoulder_y - 0.02, 0)],
		"arm_r": ["arm_r", Vector3(0.20 * _w + 0.05, _shoulder_y - 0.02, 0)],
		"leg_l": ["leg_l", Vector3(-0.085 * _w, _hip_y, 0)],
		"leg_r": ["leg_r", Vector3(0.085 * _w, _hip_y, 0)],
		"fore_l": ["arm_l", Vector3(0, _elbow(), 0)],
		"fore_r": ["arm_r", Vector3(0, _elbow(), 0)],
		"shin_l": ["leg_l", Vector3(0, _knee(), 0)],
		"shin_r": ["leg_r", Vector3(0, _knee(), 0)],
	}
	fore_l = null
	fore_r = null
	shin_l = null
	shin_r = null
	for g in pivots:
		var holder: Node3D = self
		if pivots[g][0] != null:
			var lower: bool = pivots[g][0] != g
			if lower and not _parts.has(g):
				continue   # a bent arm keeps its forearm on the upper arm
			holder = Node3D.new()
			holder.name = g.capitalize().replace(" ", "")
			holder.position = pivots[g][1]
			(get(pivots[g][0]) as Node3D if lower else self).add_child(holder)
			set(g, holder)
		if not _parts.has(g):
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _parts[g].v
		arrays[Mesh.ARRAY_NORMAL] = _parts[g].n
		arrays[Mesh.ARRAY_COLOR] = _parts[g].c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.name = "Head" if g == "head" else "Mesh"
		mi.mesh = mesh
		mi.material_override = char_material
		holder.add_child(mi)
	arm_l.rotation.z = -0.05
	arm_r.rotation.z = 0.05
	_parts = {}


## The smile goes (R06, "He stops smiling"): a patch of skin over the turned grin and a thin flat
## mouth in its place. The face is part of the body mesh, so this lays a small mesh over it.
func stop_smiling() -> void:
	if get_node_or_null("NoSmile") != null or not bool(look.get("turned", false)):
		return
	var keep := _parts
	_parts = {}
	_split_head = false
	var fz := -0.105
	_box("body", _head + Vector3(0, -0.062, fz - 0.012), Vector3(0.16, 0.036, 0.008), _head_skin)
	_box("body", _head + Vector3(0, -0.066, fz - 0.017), Vector3(0.075, 0.009, 0.004), Color(0.22, 0.07, 0.07))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _parts.body.v
	arrays[Mesh.ARRAY_NORMAL] = _parts.body.n
	arrays[Mesh.ARRAY_COLOR] = _parts.body.c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "NoSmile"
	mi.mesh = mesh
	mi.material_override = char_material
	add_child(mi)
	_parts = keep
	_split_head = true


## The shotgun took the head (main.gd _blow_head_off): the head's mesh goes, and a ragged stump
## is left at the neck. Returns false for a body built without a head of its own.
func lose_head() -> bool:
	var head := get_node_or_null("Head") as MeshInstance3D
	if head == null:
		return false
	head.visible = false
	var smile := get_node_or_null("NoSmile")
	if smile:
		smile.visible = false
	if get_node_or_null("Stump") != null:
		return true
	var keep := _parts
	_parts = {}
	_split_head = false
	var top := _shoulder_y + 0.10
	_box("body", Vector3(0, top, 0), Vector3(0.11, 0.035, 0.11), Color(0.36, 0.05, 0.05))
	_box("body", Vector3(0, top + 0.03, 0.0), Vector3(0.045, 0.04, 0.045), Color(0.85, 0.80, 0.70))   # bone
	for x in [-0.04, 0.04]:
		_box("body", Vector3(x, top + 0.02, -0.03), Vector3(0.03, 0.03, 0.025), Color(0.5, 0.06, 0.06))
	_box("body", Vector3(0, _shoulder_y - 0.02, -0.11), Vector3(0.12, 0.14, 0.01), Color(0.38, 0.04, 0.04))   # down the front
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _parts.body.v
	arrays[Mesh.ARRAY_NORMAL] = _parts.body.n
	arrays[Mesh.ARRAY_COLOR] = _parts.body.c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Stump"
	mi.mesh = mesh
	mi.material_override = char_material
	mi.layers = head.layers
	add_child(mi)
	_parts = keep
	_split_head = true
	return true


func has_head() -> bool:
	var head := get_node_or_null("Head") as Node3D
	return head != null and head.visible


## Where the head is, in the world.
func head_point() -> Vector3:
	return to_global(_head)

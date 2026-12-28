extends RefCounted
## How an item is shown in a slot: as an icon, not as a small 3D model (v0.9.37).
##
## The PlayStation Resident Evils kept a hand-drawn picture of every item for the slots and
## the 3D model only for Examine, because a model shrunk to 50 pixels is a smudge. P.M. gets
## its icons from its own models, but by an icon's rules:
##  - a flat (orthographic) camera, so the item fills the slot edge to edge with no perspective
##    spending pixels on depth;
##  - one pose chosen for each item, the angle that shows its outline best (a key lies diagonal
##    with its bit up and to the right, a bottle stands, a box is seen from above its corner);
##  - a one-pixel dark outline round the whole thing, so it stands off the slot whatever
##    colour it is, and its colours snapped to the PlayStation's 15 bits.
## The item screen, the item box and the pick-up picture all use this, so an item looks the
## same wherever its icon is.

const TO_CAMERA := Vector3(0, 0.35, 1.0)

## pitch tips the top of the item towards you, yaw turns it on the floor, roll turns the whole
## picture on the screen (positive: the +x end rises).
const FLAT := [1.12, 0.0, 0.50]      # things that lie flat and are long: keys, blades
const POSES := {
	"key_keycard": [1.05, 0.0, 0.30],
	"key_crypt": [1.12, 0.0, 0.42],
	"pipe": [1.05, 0.0, 0.52],
	"letter_opener": [1.10, 0.0, 0.60],
	"fire_axe": [1.12, 0.0, 0.55],
	"clock_hand": [1.12, 0.0, 0.50],
	"dracula_sword": [1.12, 0.0, 0.50],
	"revolver": [1.16, 0.0, 0.10],
	"shotgun": [1.16, 0.0, 0.42],
	"rounds": [0.86, 0.45, 0.0],
	"shells": [0.86, 0.45, 0.0],
	"rounds_box": [0.62, 0.62, 0.0],
	"shells_box": [0.62, 0.62, 0.0],
	"bandages": [0.50, -0.55, 0.0],
	"field_dressing": [0.70, 0.55, 0.0],
	"tonic": [0.22, -0.35, 0.18],
	"iodine": [0.24, -0.35, 0.12],
	"lamp_oil": [0.28, -0.50, 0.0],
	"flash_gun": [1.00, 0.0, 0.45],
	"friction_tape": [0.80, 0.30, 0.0],
	"satchel": [0.78, 0.35, 0.0],
	"hammer_spring": [0.80, 0.50, 0.0],
	"seal_word": [0.95, 0.0, 0.0],
	"seal_blood": [0.95, 0.0, 0.0],
	"seal_bone": [0.95, 0.0, 0.0],
	"ink_ribbon": [0.86, 0.30, 0.0],
	"observer_lenses": [0.95, 0.0, 0.15],
	"bandana": [1.00, 0.0, 0.12],
	"keepers_plate": [1.05, 0.0, 0.0],
	"pocket_hymnal": [0.80, 0.50, 0.0],
	"bellringer_note": [1.00, 0.0, 0.0],
}
## Items not remade yet keep the three-quarter view they always had.
const OLD := [0.85, 0.55, 0.0]

const SHADER := "
shader_type canvas_item;
// An icon's dark outline, from the item's own shape, and PlayStation colour depth.
uniform vec4 line : source_color = vec4(0.03, 0.02, 0.025, 1.0);
uniform float levels = 31.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	if (c.a < 0.5) {
		float n = max(max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
		// A softer step of shadow below and to the right, so the icon sits on the slot
		float s = texture(TEXTURE, UV - vec2(px.x, px.y) * 2.0).a;
		COLOR = n >= 0.5 ? line : vec4(0.0, 0.0, 0.0, s >= 0.5 ? 0.45 : 0.0);
	} else {
		COLOR = vec4(floor(c.rgb * levels + 0.5) / levels, 1.0);
	}
}
"

static var _material: ShaderMaterial


## The material a slot's picture is drawn with (put it on the SubViewportContainer).
static func material() -> ShaderMaterial:
	if _material == null:
		var sh := Shader.new()
		sh.code = SHADER
		_material = ShaderMaterial.new()
		_material.shader = sh
	return _material


static func has_pose(id: String, kind: String) -> bool:
	return POSES.has(id) or kind == "key"


## How the item sits in its icon.
static func pose(id: String, kind: String) -> Basis:
	var p: Array = POSES.get(id, FLAT if kind == "key" else OLD)
	return Basis(TO_CAMERA.normalized(), p[2]) * Basis(Vector3.RIGHT, p[0]) * Basis(Vector3.UP, p[1])


## Sets a flat camera so that `box` (the model's bounds as the camera sees them: x across,
## y up) fills a picture `px` pixels in size, with a pixel or two spare for the outline.
static func fit(cam: Camera3D, base: Transform3D, box: AABB, px: Vector2, margin := 3.0) -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var use := Vector2(maxf(px.x - margin * 2.0, 4.0), maxf(px.y - margin * 2.0, 4.0))
	# size is how much the camera sees top to bottom
	var tall := box.size.y * px.y / use.y
	var wide := box.size.x * px.x / use.x
	cam.size = maxf(maxf(tall, wide * px.y / px.x), 0.01)
	var c := box.get_center()
	cam.transform = base.translated_local(Vector3(c.x, c.y, 0.0))

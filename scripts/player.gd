extends CharacterBody3D
## The reporter. Classic tank controls: turn in place, walk where you face. With a controller the
## left stick can instead move the reporter the way you push it on screen ("Direct", a setting):
## the D-pad and keyboard stay tank. The right stick turns in place (and turns your aim), and a
## flick down on it is the quick 180.

signal hurt(health: int)
signal healed(health: int)
signal died

const WALK_SPEED := 1.6
const RUN_SPEED := 3.2
const BACK_SPEED := 1.0
const TURN_SPEED := 2.6  # radians per second
const GRAVITY := 9.8
const QUICK_TURN_TIME := 0.35
const MAX_HEALTH := 5
const SHOVE_COOLDOWN := 4.0

const MODEL := preload("res://scripts/character_model.gd")
const ITEM_MODELS := preload("res://scripts/item_models.gd")

## How the reporter holds and uses each weapon. `ready`: the pose with it raised (Aim held).
## `use`: the clip of a swing or a shot, and `speed` how fast its follow-through plays (`from`
## and `to` pick one kick out of a clip that fires several times).
## `load`: the clip of loading it. `grip`: where on the item's model the hand closes (item
## models lie along x, the end you hold at -x), and `angle` how far it stands off the line of
## the forearm, in degrees: a pistol nearly along it, a club nearly square to it.
const ARMS := {
	"revolver": {"ready": "pistol_aim", "use": "pistol_fire", "from": 0.08, "to": 0.4, "speed": 1.0, "load": "pistol_reload", "grip": Vector3(-0.066, 0.016, 0.055), "angle": 2.0},
	"shotgun": {"ready": "rifle_aim", "use": "rifle_fire", "from": 0.0, "to": 0.3, "speed": 0.8, "load": "rifle_reload", "grip": Vector3(-0.15, 0.03, 0.045), "angle": 2.0},
	"pipe": {"ready": "melee_idle", "use": "swing_a", "speed": 1.0, "grip": Vector3(-0.22, 0.027, 0.0), "angle": 78.0},
	"letter_opener": {"ready": "melee_idle", "use": "stab", "speed": 1.6, "grip": Vector3(-0.06, 0.008, 0.0), "angle": 78.0},
	"fire_axe": {"ready": "polearm_idle", "use": "swing_two", "speed": 1.7, "grip": Vector3(-0.28, 0.02, 0.0), "angle": 78.0},
	"clock_hand": {"ready": "polearm_idle", "use": "swing_two", "speed": 1.7, "grip": Vector3(-0.30, 0.012, 0.0), "angle": 78.0},
	"dracula_sword": {"ready": "sword_idle", "use": "sword_attack", "speed": 1.6, "grip": Vector3(-0.19, 0.012, 0.0), "angle": 78.0},
}

const AIM_TURN_SPEED := 1.9
const SWING_TIME := 0.45
## A swing winds up before it lands: this long after the button, the blow is decided.
const SWING_HIT := 0.16
## After a blow lands on the reporter, nothing else can for this long: one mistake costs one
## piece of health, not three.
const MERCY_TIME := 1.0
const RUN_BLEND_TIME := 0.25   # seconds to go from a walk into a full run, or back
## Direct movement: how fast the reporter turns to face where you push, and how far the stick may
## swing after a camera cut before the new camera's view takes over.
const DIRECT_TURN := 11.0
const CUT_HOLD := 40.0   # degrees

var frozen := false
var aiming := false     # holding Aim with a weapon ready: feet planted, turning only
var attack_cd := 0.0
var health := MAX_HEALTH
var running := false
var shove_cd := 0.0
var _stagger := 0.0
var _mercy := 0.0
var _knock := Vector3.ZERO
var _quick_turning := false
var _body: Node3D
var _walk := 0.0
var _run := 0.0     # 0 walking, 1 running: eases between the two so the change isn't a snap
## Direct movement keeps using the view of the camera you started walking in until you change
## direction or let go, so a camera cut doesn't send you back the way you came.
var _held_cam: Camera3D = null
var _held_basis := Basis()
var _held_stick := Vector2.ZERO
var _shown := "?"       # the weapon in the hand just now ("" for the notebook)
var _fallen := false    # the last blow landed: the body is on the floor


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)

	_body = MODEL.new()
	_body.name = "Model"
	_body.jointed = true   # the reporter runs, so bends at the knees and elbows
	_body.idle_life = true   # and breathes and shifts their weight standing still
	add_child(_body)
	dress(int(GameState.meta.reporter))


## Dresses the reporter as reporter number `n`: every reporter looks different.
func dress(n: int) -> void:
	_body.build_reporter(maxi(1, n))
	_shown = "?"      # a new body: whatever was in its hand is put there again
	_fallen = false


func _process(delta: float) -> void:
	if _shown != GameState.equipped:
		_show_weapon(GameState.equipped)
	var speed := Vector2(velocity.x, velocity.z).length()
	var moving := speed > 0.2 and _stagger <= 0.0
	_run = move_toward(_run, 1.0 if running and moving else 0.0, delta / RUN_BLEND_TIME)
	# Backing away: going against the way the body faces
	_body.backing = moving and velocity.dot(-global_basis.z) < -0.1
	_walk += delta * speed * _body.stride_rate(_run)
	_body.stance = str(ARMS.get(_shown, {}).get("ready", "")) if aiming else ""
	_body.animate(_walk, moving, false, delta, _run)
	if _fallen:
		_rest_on_floor()


## Puts the weapon the reporter has ready in their right hand (the notebook goes away), or the
## notebook back when nothing is ready.
func _show_weapon(id: String) -> void:
	_shown = id
	_body.show_part("Book", id == "")
	_body.free_hands = id != ""
	if id == "" or not ARMS.has(id):
		_body.drop_item()
		return
	var holder := Node3D.new()
	holder.name = "Held"
	if not ITEM_MODELS.build(holder, id, str(GameState.ITEMS[id].kind)):
		holder.free()
		_body.drop_item()
		return
	ITEM_MODELS.weld_plain(holder)
	var arm: Dictionary = ARMS[id]
	# In the hand's own space the fingers point down (-y), the thumb forward (-z), and the little
	# finger back (+z): the item's length (its x) goes `angle` off the fingers toward the thumb,
	# and its underside (its z: a gun's grip, an axe's edge) toward the little finger
	var a := deg_to_rad(float(arm.angle))
	var along := Vector3(0, -cos(a), -sin(a))
	var under := Vector3(0, -sin(a), cos(a))
	var basis := Basis(along, under.cross(along), under)
	var palm := Vector3(0, -0.06 * float(_body.look.get("height", 1.0)), -0.012)
	_body.hold_item(holder, Transform3D(basis, palm) * Transform3D(Basis.IDENTITY, -(arm.grip as Vector3)))


## The clip of loading the weapon in hand, hurried or slowed to take `seconds` (main.gd's reloads).
func load_motion(seconds: float) -> void:
	var clip := str(ARMS.get(_shown, {}).get("load", ""))
	if clip == "" or seconds <= 0.0:
		return
	_body.play(clip, {"parts": "upper", "speed": MODEL.CLIPS.length(clip) / seconds, "fade": 0.12, "out": 0.2})


## A small thing done with the free hand while the feet carry on: "pick_table" (taking something),
## "interact" (a switch, a latch), "consume" (something drunk or bound on).
func gesture(clip: String, speed := 1.0) -> void:
	if health <= 0 or _body.playing() != "":
		return
	_body.play(clip, {"parts": "upper", "speed": speed, "fade": 0.12, "out": 0.25})


## Lying where the last blow put them: nothing of the body under the floor.
func _rest_on_floor() -> void:
	var low := 0.0
	for p: Vector3 in _body.posed_points():
		low = minf(low, p.y)
	if low < 0.0:
		_body.hips.position.y -= low


func _physics_process(delta: float) -> void:
	shove_cd = maxf(0.0, shove_cd - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	_mercy = maxf(0.0, _mercy - delta)
	running = false
	var want_aim := Input.is_action_pressed("aim") and GameState.equipped != "" and not frozen and _stagger <= 0.0 and health > 0
	if want_aim != aiming:
		aiming = want_aim
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	if _stagger > 0.0:
		_stagger -= delta
		_knock = _knock.move_toward(Vector3.ZERO, delta * 8.0)
		velocity.x = _knock.x
		velocity.z = _knock.z
		move_and_slide()
		return

	if frozen or _quick_turning:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if aiming:
		rotation.y += Input.get_axis("turn_right", "turn_left") * AIM_TURN_SPEED * delta
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	# Quick turn: hold back and tap run, like the originals' 180, or flick the right stick down.
	# With direct movement the left stick pulled down means "walk toward the camera", so there
	# back-and-run is just a run.
	var stick := Input.get_vector("stick_left", "stick_right", "stick_up", "stick_down")
	var direct: bool = GameState.settings.get("direct_move", false) and stick != Vector2.ZERO
	var back_run := Input.is_action_pressed("move_back") and Input.is_action_just_pressed("run") and not direct
	if back_run or Input.is_action_just_pressed("quick_turn"):
		_held_cam = null
		_quick_turn()
		return

	if direct:
		_direct(stick, delta)
		return
	_held_cam = null

	var turn := Input.get_axis("turn_right", "turn_left")
	rotation.y += turn * TURN_SPEED * delta

	var forward := Input.get_axis("move_back", "move_forward")
	var speed := BACK_SPEED
	if forward > 0.0:
		speed = RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
		running = speed == RUN_SPEED
	var dir := -global_transform.basis.z * forward * speed
	velocity.x = dir.x
	velocity.z = dir.z
	move_and_slide()


## Moves the way the stick points on screen. Across a camera cut the old view holds until the stick
## swings more than CUT_HOLD degrees or is let go.
func _direct(stick: Vector2, delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		if _held_cam == null or not is_instance_valid(_held_cam):
			_held_cam = cam
		if cam == _held_cam:
			_held_basis = cam.global_basis
			_held_stick = stick
		elif rad_to_deg(absf(stick.angle_to(_held_stick))) > CUT_HOLD:
			_held_cam = cam
			_held_basis = cam.global_basis
			_held_stick = stick
	var fwd := -_held_basis.z
	fwd.y = 0.0
	if GameState.mode == "overturned":
		fwd = -fwd   # the cameras hang upside down there: the far side of the room is at the bottom of the screen
	var right := _held_basis.x
	right.y = 0.0
	if fwd.length() < 0.01 or right.length() < 0.01:
		fwd = Vector3.FORWARD
		right = Vector3.RIGHT
	var dir := (right.normalized() * stick.x - fwd.normalized() * stick.y).normalized()
	var target := atan2(-dir.x, -dir.z)
	rotation.y = rotate_toward(rotation.y, target, DIRECT_TURN * delta)
	var push := minf(1.0, stick.length())
	var speed := RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED * clampf(push / 0.8, 0.4, 1.0)
	running = speed == RUN_SPEED
	# Turn first, then walk: no sliding sideways
	var facing := maxf(0.0, cos(angle_difference(rotation.y, target)))
	var v := -global_transform.basis.z * speed * facing
	velocity.x = v.x
	velocity.z = v.z
	move_and_slide()


func _quick_turn() -> void:
	_quick_turning = true
	var tween := create_tween()
	tween.tween_property(self, "rotation:y", rotation.y + PI, QUICK_TURN_TIME)
	tween.finished.connect(func() -> void: _quick_turning = false)


func face(yaw: float) -> void:
	rotation.y = yaw


func face_point(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)


func can_act() -> bool:
	return not frozen and _stagger <= 0.0 and not _quick_turning and health > 0


func shove(at: Vector3) -> void:
	shove_cd = SHOVE_COOLDOWN
	face_point(at)
	# Both hands out and the weight behind them, landing at once
	_body.play("blast_two", {"land": [MODEL.CLIPS.mark("blast_two", "hit"), 0.07], "speed": 0.8, "fade": 0.04, "out": 0.3})


## The swing or shot animation. Damage is decided by the level, which knows who's in front.
func attack_motion(gun: bool) -> void:
	attack_cd = 0.7 if gun else SWING_TIME + 0.15
	var arm: Dictionary = ARMS.get(GameState.equipped, ARMS["revolver" if gun else "pipe"])
	var clip: String = arm.use
	if gun:
		# The kick of it, straight away
		_body.play(clip, {"speed": float(arm.speed), "from": float(arm.get("from", 0.0)), "to": float(arm.get("to", MODEL.CLIPS.length(clip))),
			"fade": 0.03, "out": 0.25})
	else:
		# The clip's own wind-up is hurried so the blow lands when the level decides it does
		# (SWING_HIT after the button), then the follow-through plays out
		_body.play(clip, {"land": [MODEL.CLIPS.mark(clip, "hit"), SWING_HIT], "speed": float(arm.speed), "fade": 0.05, "out": 0.25})


## Whether a blow would be shrugged off right now (just hit, or still reeling).
func safe() -> bool:
	return _stagger > 0.0 or _mercy > 0.0


func heal(amount: int) -> void:
	health = mini(MAX_HEALTH, health + amount)
	GameState.health = health
	healed.emit(health)
	gesture("consume", 1.2)


func take_hit(from: Vector3, amount := 1) -> void:
	if health <= 0 or _stagger > 0.0 or _mercy > 0.0:
		return
	_mercy = MERCY_TIME
	health = maxi(0, health - amount)
	GameState.health = health
	var away := global_position - from
	away.y = 0.0
	_knock = away.normalized() * 3.0 if away.length() > 0.01 else Vector3.ZERO
	_stagger = 0.6
	hurt.emit(health)
	if health <= 0:
		frozen = true
		# Down for good: forward if it came from behind, onto the back otherwise
		var behind := to_local(from).z > 0.2
		_body.stance = ""
		_body.play("death_b" if behind else "death_d", {"hold": true, "fade": 0.06})
		_fallen = true
		died.emit()
	else:
		# Struck: the head snaps or the chest caves, by turns
		_body.play("hit_head" if health % 2 == 0 else "hit_chest", {"speed": 0.8, "fade": 0.12, "out": 0.25})


func condition() -> String:
	if health >= 4:
		return "Fine"
	if health >= 2:
		return "Caution"
	return "Danger"

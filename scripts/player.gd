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

const WAYS := preload("res://scripts/ways.gd")
const MODEL := preload("res://scripts/character_model.gd")
const ITEM_MODELS := preload("res://scripts/item_models.gd")

## How the reporter holds and uses each weapon. `ready`: the pose with it raised (Aim held).
## `uses`: the swings or shots, taken by turns: the clip, how fast its follow-through plays
## (`speed`), and the part of it to play (`from`, `to`: one kick out of a clip that fires several).
## `load`: the clip of loading it. `carry`: what the arms do with it while the legs get about
## (character_model.gd carry). `finish`: the blow for a body on the floor. `grip`: where on the
## item's model the hand closes (item models lie along x, the end you hold at -x), and `angle` how
## far it stands off the line of the forearm, in degrees: a pistol nearly along it, a club nearly
## square to it. `second`: where the left hand goes on it, for what takes both,
## and `raised` where it goes while the thing is up or swung (on its own: only then).
const ARMS := {
	"revolver": {"ready": "pistol_aim", "uses": [{"clip": "pistol_fire", "from": 0.08, "to": 0.4, "speed": 1.0}], "load": "pistol_reload",
		"carry": {"idle": "pistol_aim", "lower": 0.95, "parts": "arms", "loose": 0.75}, "grip": Vector3(-0.066, 0.016, 0.055), "angle": 2.0, "raised": Vector3(-0.038, -0.024, 0.060)},
	"shotgun": {"ready": "rifle_aim", "uses": [{"clip": "rifle_fire", "from": 0.0, "to": 0.3, "speed": 0.8}], "load": "rifle_reload",
		"carry": {"idle": "rifle_carry", "run": "rifle_run", "parts": "arms"}, "grip": Vector3(-0.15, 0.03, 0.045), "angle": 2.0, "second": Vector3(0.12, 0.03, 0.03)},
	"pipe": {"ready": "axe_ready", "uses": [{"clip": "axe_swing", "speed": 1.4}, {"clip": "swing_two", "from": 0.2, "to": 1.2, "speed": 1.5}],
		"grip": Vector3(-0.17, 0.027, 0.0), "angle": 78.0, "raised": Vector3(-0.29, 0.027, 0.0)},
	"letter_opener": {"ready": "knife_ready", "uses": [{"clip": "knife_thrust", "speed": 1.4}, {"clip": "zombie_scratch", "from": 0.2, "to": 1.2, "speed": 1.5}],
		"grip": Vector3(-0.06, 0.008, 0.0), "angle": 50.0},
	"fire_axe": {"ready": "axe_ready", "uses": [{"clip": "axe_swing", "speed": 1.3}, {"clip": "swing_two", "from": 0.2, "to": 1.3, "speed": 1.4}],
		"finish": {"clip": "slam_two", "from": 0.35, "to": 1.4, "speed": 1.0}, "carry": {"idle": "rifle_carry", "run": "rifle_run", "parts": "arms"},
		"grip": Vector3(-0.13, 0.02, 0.0), "angle": 78.0, "second": Vector3(0.10, 0.02, 0.0), "raised": Vector3(-0.32, 0.02, 0.0)},
	"clock_hand": {"ready": "axe_ready", "uses": [{"clip": "swing_two", "from": 0.2, "to": 1.3, "speed": 1.4}, {"clip": "axe_swing", "speed": 1.3}],
		"carry": {"idle": "rifle_carry", "run": "rifle_run", "parts": "arms"}, "grip": Vector3(-0.14, 0.012, 0.0), "angle": 78.0, "second": Vector3(0.08, 0.012, 0.0), "raised": Vector3(-0.32, 0.012, 0.0)},
	"dracula_sword": {"ready": "fence_ready", "uses": [{"clip": "sword_attack", "from": 0.15, "speed": 1.5}],
		"finish": {"clip": "slam_two", "from": 0.35, "to": 1.4, "speed": 1.0}, "grip": Vector3(-0.19, 0.012, 0.0), "angle": 78.0},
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
const CUT_HOLD_KEYS := 60.0   # keys only go by 45: adding one for a diagonal keeps the old view, a new direction takes the new one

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
var _walk_in := INF      # through a door with the direction still held: walk on the way you came in, till it's let go
var _shown := "?"       # the weapon in the hand just now ("" for the notebook)
var _fallen := false    # the last blow landed: the body is on the floor
## What has the reporter's attention, in the world (INF: nothing): main.gd says who is near, what is
## in reach. The head goes to it. `mark_point`: what the raised weapon is on.
var interest := Vector3.INF
var mark_point := Vector3.INF
var cold := false       # in the cold store: arms in, shivering, for as long as they stand still
var _low_mark := 0.0    # a blow or a shot into something on the floor: the aim stays down this long
var _uses := 0          # swings so far, so no two running are the same
var _hurt_gait := ""    # how badly they walk just now (condition())
var _still_for := 0.0   # how long they've stood about
var _fidgets := 0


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
	var on := {"bandana": GameState.worn("bandana"), "plate": GameState.worn("keepers_plate")}
	_body.rebuild(func() -> void: _body.build_reporter(maxi(1, n), false, on))
	_shown = "?"      # a new body: whatever was in its hand is put there again
	_fallen = false


func _process(delta: float) -> void:
	_animate(delta)


## The body alone, while the game waits (main.gd _live_on: a line on screen, something picked up).
func live_on(delta: float) -> void:
	_animate(delta, true)


func _animate(delta: float, waiting := false) -> void:
	if _shown != GameState.equipped:
		_show_weapon(GameState.equipped)
	var speed := 0.0 if waiting else Vector2(velocity.x, velocity.z).length()
	var moving := speed > 0.2 and _stagger <= 0.0
	_run = move_toward(_run, 1.0 if running and moving else 0.0, delta / RUN_BLEND_TIME)
	# Backing away: going against the way the body faces
	_body.backing = moving and velocity.dot(-global_basis.z) < -0.1
	_walk += delta * speed * _body.stride_rate(_run)
	var how := condition() + (" cold" if cold else "")
	if health > 0 and _hurt_gait != how:
		_walk_hurt(how)
	var arm: Dictionary = ARMS.get(_shown, {})
	_body.stance = str(arm.get("ready", "")) if aiming else ""
	if _body.speaking() != _talking and health > 0:
		_talking = not _talking
		_body.ease_next(0.4)
		_set_carry()
	var act: String = _body.playing()
	if moving and act != "" and _body.whole_action():
		_body.stop(0.2)   # off again before the swing had played out: the legs don't wait for it
	_body.two_hands = act == "" or act != str(arm.get("load", ""))
	if health > 0:
		_body.second_grip = arm.get("raised" if arm.has("raised") and (aiming or _body.whole_action()) else "second", Vector3.INF)
	_low_mark = maxf(0.0, _low_mark - delta)
	if health > 0:
		_body.aim_at_point = mark_point if aiming or _low_mark > 0.0 else Vector3.INF
		_attend(delta, moving)
	_body.animate(_walk, moving, false, delta, _run)
	if _fallen:
		_rest_on_floor()


## Where the eyes go: to what main.gd says is worth looking at, or, stood about with nothing near,
## over one shoulder and then the other. Left long enough, they shake the cold out of their arms.
func _attend(delta: float, moving: bool) -> void:
	var on := interest
	if aiming:
		on = mark_point if mark_point != Vector3.INF else to_global(Vector3(0, 1.35, -4.0))   # down the sights, or past the swing
	if moving or _stagger > 0.0 or _body.playing() != "" or on != Vector3.INF:
		_still_for = 0.0
	else:
		_still_for += delta
		var beat := fmod(_still_for, 13.0)
		if beat > 5.0 and beat < 6.6 or beat > 7.4 and beat < 9.2:
			on = to_global(Vector3(-2.2 if beat < 7.0 else 2.4, 1.35, -1.6))
		if _still_for > 21.0 and _shown == "" and condition() == "Fine" and not cold:
			_still_for = 0.0
			_fidgets += 1
			_body.play("idle_shake", {"fade": 0.4, "out": 0.5})
	_body.look_at_point = on


## The hurt shows in how they get about: a hand to the ribs and the shoulders down, then a limp.
## No slower: it says how they are, it doesn't make it worse.
func _walk_hurt(how: String) -> void:
	_hurt_gait = how
	var g: Dictionary = _body.GAIT.duplicate()
	if cold and condition() != "Danger":
		g.idle = "shiver"
	if condition() == "Caution":
		g.slump = 0.07
		g.breath = 1.35
	elif condition() == "Danger":
		g.idle = "idle_hurt"
		g.slump = 0.15
		g.limp = 0.55
		g.breath = 1.7
	_body.gait = g
	_set_carry()


## Says `line` out loud: the mouth goes with the words, and a free hand (main.gd _voice).
func speak(line: String) -> void:
	if line == "" or health <= 0:
		_body.hush()
	else:
		_body.speak(line)


var _talking := false

## What the arms do while the legs walk: carry the weapon, or hold where it hurts.
func _set_carry() -> void:
	var c: Dictionary = ARMS.get(_shown, {}).get("carry", {})
	if c.is_empty() and health < 4 and health > 0:
		c = {"idle": "idle_hurt", "parts": "left"}
	if c.is_empty() and _talking:
		c = {"idle": "idle_talk", "parts": "left"}   # the notebook is in the other hand
	_body.carry = c


## Puts the weapon the reporter has ready in their right hand (the notebook goes away), or the
## notebook back when nothing is ready.
func _show_weapon(id: String) -> void:
	_shown = id
	_body.show_part("Book", id == "")
	_body.free_hands = id != ""
	_set_carry()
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


## A hand out to a door, there before the screen has gone dark (`fade` seconds).
func try_door(fade: float) -> void:
	if health <= 0 or _body.whole_action():
		return
	_body.play("interact", {"parts": "upper", "land": [0.72, clampf(fade * 0.7, 0.12, 0.3)], "fade": 0.08, "out": 0.25})


## Somewhere else now, the far side of a door: whatever the hands were doing is over.
func settle() -> void:
	if health > 0:
		_body.stop(0.0)


## Reaching for something that lies at `p`: down to the floor for it, or out over a table.
func reach_for(p: Vector3) -> void:
	if health <= 0 or _body.playing() != "":
		return
	if p.y - global_position.y < 0.4:
		_body.play("pick_floor", {"land": [MODEL.CLIPS.mark("pick_floor", "hit"), 0.22], "speed": 1.2, "fade": 0.08, "out": 0.3, "to": 1.9})
	else:
		gesture("pick_table", 1.1)


## Something done to a body on the floor at `p`, with what's in the reporter's hands: "blow" (the
## axe, the sword), "shot", or "pour" (the oil and a match).
func finish_motion(how: String, p: Vector3) -> void:
	if health <= 0:
		return
	mark_point = p
	_low_mark = 1.0
	if how == "pour":
		_low_mark = 0.0
		_body.play("pour", {"from": 0.4, "to": 3.2, "speed": 1.3, "fade": 0.25, "out": 0.4})
	elif how == "shot":
		attack_motion(true)
	else:
		var f: Dictionary = ARMS.get(GameState.equipped, {}).get("finish", {})
		if not f.is_empty():
			_play_use(f, SWING_HIT)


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

	var push := direct_input()
	if push == Vector2.ZERO:
		_held_cam = null
		_walk_in = INF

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
	# With direct movement the left stick pulled down (or S) means "walk toward the camera", so
	# there back-and-run is just a run.
	var direct := push != Vector2.ZERO
	var back_run := Input.is_action_pressed("move_back") and Input.is_action_just_pressed("run") and not direct
	if back_run or Input.is_action_just_pressed("quick_turn"):
		_held_cam = null
		_walk_in = INF
		_quick_turn()
		return

	if direct:
		_direct(push, delta)
		return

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
	if dir != Vector3.ZERO:
		WAYS.free_feet(self)


var _by_keys := false   # the last direct_input() came from the keyboard

## Which way the reporter is told to walk on the screen (x right, y down), or zero when nobody says
## or when it's tank controls: the left stick with Stick movement on Direct, and the keyboard with
## WASD on Regular. The d-pad (and the web build's on-screen one) is always tank.
func direct_input() -> Vector2:
	if GameState.settings.get("direct_move", false):
		var stick := Input.get_vector("stick_left", "stick_right", "stick_up", "stick_down")
		if stick != Vector2.ZERO:
			_by_keys = false
			return stick
	if GameState.settings.get("direct_keys", false):
		var k := Input.get_vector("key_left", "key_right", "key_up", "key_down")
		_by_keys = k != Vector2.ZERO
		return k
	return Vector2.ZERO


## Comes in through a door facing `yaw`. A direction held since before the door goes on meaning
## "walk in", whichever way the new room's camera looks: nobody turns round and walks back out.
func arrive(yaw: float) -> void:
	face(yaw)
	_walk_in = yaw if _held_cam != null and direct_input() != Vector2.ZERO else INF


## Moves the way the stick or the keys point on screen. Across a camera cut the old view holds
## until the direction swings more than CUT_HOLD degrees or is let go.
func _direct(stick: Vector2, delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		if _held_cam == null or not is_instance_valid(_held_cam):
			_held_cam = cam
		var swing := rad_to_deg(absf(stick.angle_to(_held_stick)))
		if cam == _held_cam and _walk_in == INF:
			_held_basis = cam.global_basis
			_held_stick = stick
		elif swing > (CUT_HOLD_KEYS if _by_keys else CUT_HOLD):
			_walk_in = INF
			_held_cam = cam
			_held_basis = cam.global_basis
			_held_stick = stick
	var fwd := -_held_basis.z
	fwd.y = 0.0
	var right := _held_basis.x
	right.y = 0.0
	if fwd.length() < 0.01 or right.length() < 0.01:
		fwd = Vector3.FORWARD
		right = Vector3.RIGHT
	var dir := (right.normalized() * stick.x - fwd.normalized() * stick.y).normalized()
	var target := atan2(-dir.x, -dir.z) if _walk_in == INF else _walk_in - _held_stick.angle_to(stick)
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
	if facing > 0.1:
		WAYS.free_feet(self)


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
	var uses: Array = arm.uses
	_play_use(uses[_uses % uses.size()], 0.0 if gun else SWING_HIT)
	_uses += 1


## Plays one of the ARMS uses. The clip's own wind-up is hurried so that the blow lands when the
## level decides it does (`land` seconds after the button), then the follow-through plays out; a
## shot (0) kicks straight away.
func _play_use(use: Dictionary, land: float) -> void:
	var clip: String = use.clip
	var opts := {"speed": float(use.speed), "from": float(use.get("from", 0.0)), "to": float(use.get("to", MODEL.CLIPS.length(clip))),
		"fade": 0.05 if land > 0.0 else 0.03, "out": 0.28}
	if land > 0.0:
		opts.land = [MODEL.CLIPS.mark(clip, "hit"), land]
	_body.play(clip, opts)


## Whether a blow would be shrugged off right now (just hit, or still reeling).
func safe() -> bool:
	return _stagger > 0.0 or _mercy > 0.0


func heal(amount: int) -> void:
	health = mini(MAX_HEALTH, health + amount)
	GameState.health = health
	healed.emit(health)
	gesture("consume", 1.2)


func take_hit(from: Vector3, amount := 1) -> void:
	if GameState.debug.no_hurt:
		return   # Debug > Can't be hurt
	if health <= 0 or _stagger > 0.0 or _mercy > 0.0:
		return
	_mercy = MERCY_TIME
	var through := GameState.through_armor(amount)
	if through < amount:
		Sfx.play_at("impact", global_position, -4.0, 1.7)   # the Keeper's plate rings
	health = maxi(0, health - through)
	GameState.health = health
	var away := global_position - from
	away.y = 0.0
	_knock = away.normalized() * 3.0 if away.length() > 0.01 else Vector3.ZERO
	_stagger = 0.6
	hurt.emit(health)
	var local := to_local(from)
	var side := 1.0 if local.x >= 0.0 else -1.0
	if health <= 0:
		frozen = true
		# Down for good, the way the blow sends them: onto the knees and over if it came from
		# behind, off their feet and onto the back otherwise
		_body.stance = ""
		_body.carry = {}
		_body.second_grip = Vector3.INF
		_body.look_at_point = Vector3.INF
		_body.aim_at_point = Vector3.INF
		_body.free_hands = true
		var clip := "fall_kneel" if local.z > 0.2 else "fall_back"
		_body.play(clip, {"hold": true, "fade": 0.1, "from": 1.3 if clip == "fall_kneel" else 0.55, "mirror": side < 0.0})
		_fallen = true
		died.emit()
	else:
		# Struck: the trunk gives the way the blow goes, the head snaps or the chest caves, and the
		# feet find the floor again under them (character_model.gd _feet)
		_body.flinch(from, 1.5 + 0.4 * amount, side * 0.8)
		_body.play("hit_head" if health % 2 == 0 else "hit_chest", {"parts": "upper", "speed": 0.7, "fade": 0.06, "out": 0.3, "mirror": side < 0.0})


func condition() -> String:
	if health >= 4:
		return "Fine"
	if health >= 2:
		return "Caution"
	return "Danger"

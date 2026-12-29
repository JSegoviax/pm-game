extends "res://scripts/resident.gd"
## The Stringer, turned: what the bath made of the man in the raincoat (stringer.gd), and the one
## fight in the game that is held in a room of its own (bath_hall.gd). Jaime, Dec 28: "the boss battle
## is against Stringer from the gazette. he turns and becomes a monster".
##
## He took pictures for a living and he's still at it. Three things he does, each with its own tell:
##   The flash   He stops, his head comes up and his arms go back, and something whines, higher and
##               higher: "Look this way." Turn your back on it, or have a pillar between you. Look at
##               it and the picture goes white, and he's on his way to you before it comes back.
##   The sweep   The long arm goes back behind him, then all the way across. One piece of health.
##               Step back: it reaches further than anyone's, and not one step further than that.
##   The club    The swollen arm goes up over his head and comes straight down. Two pieces. Step to
##               the side; it takes him a while to get it up again, and that's when to hit him.
## Between them the shutter over his lens goes down and up again, like an eyelid: a habit, and no
## warning of anything (Jaime, Dec 28: "something like the shutters are moving like eyelids"). It
## clicks once, softly, and never while the flash is on its way.
## He keeps to the bath until he has lost half of what he has (or has blinded you). Then he climbs
## out, comes faster, and leaves water wherever he goes.
##
## Water is what's wrong with him. Throw one of the room's two switches while he stands in any and the
## current goes through him: it hurts, it holds him still, and while it does everything else hurts
## more. It'll do the same to you. The switches alone are enough to beat him.
##
## He's shot, struck and aimed at like the Kept, but he doesn't stagger, can't be shoved, and there's
## no body to finish: when he goes down he's gone, and his coat is left.
##
## Bullets are the long way round (Jaime, Dec 28: "Yes, make him tougher"): about thirty rounds or
## twenty shells, and every few that hit bring him out of the water for whoever is shooting. One
## switch is worth five rounds. However he's hit he doesn't go down before he has climbed out.

const CREATURE := preload("res://scripts/creature_model.gd")

const HP := 108
const SHOCK := 16                 # what a switch takes from him
const GUNS := ["revolver", "shotgun"]
const BY_HAND := 2.25             # what's in the hand counts for more than a bullet: you had to get that close
const GUNS_SHORT := 1.5           # and while the current holds him, a bullet this much more than usual (anything else, twice)
const TEMPER := {"revolver": 4, "shotgun": 2}   # this many hits from it and he comes for whoever is shooting
const SHORT_TIME := 3.0           # how long it holds him
const WADE := 0.85                # in the bath, up to his ankles
const WALK := 1.42                # out of it: you walk at 1.6 and run at 3.2
const RUSH := 2.6                 # after the flash, while you can't see
const RUSH_TIME := 2.4
const COMES_FOR := 3.4             # and how long he comes for, then
const COMING := 0.55              # the scream before it, when it's being shot at that brings it on
const LEASH := 0.35               # how far past the bath's edge he goes while he keeps to it
const FLASH_EVERY := [9.0, 7.0]   # seconds from one flash to the next, before and after he climbs out
const FLASH_AT := 1.42            # the whine lasts this long (anim_clips tall_look)
const FLASH_MIN := 2.2            # not at arm's length
const SWEEP_AT := 0.95            # when it comes across (tall_sweep)
const SWEEP_REACH := 2.35
const CLUB_AT := 1.18             # when it lands (tall_club)
const CLUB_REACH := 1.95
const CLUB_WIDE := 0.62
const BLINKS := [4.2, 6.9, 5.1, 8.3, 3.4]   # seconds from one blink to the next, round and round
const TELL_SPEED := [1.0, 1.15]   # his blows, before and after

enum Doing { WAITING, RISING, WALKING, FLASH, SWEEP, CLUB, SHORT, CLIMBING, SINKING, GONE }

var hall: Node                    # bath_hall.gd
var doing := Doing.WAITING
var stage := 0                    # 0 in the bath, 1 out of it
var _t := 0.0                     # into what he's doing
var _struck := false              # this blow has had its moment
var _next_flash := 4.0
var _rush := 0.0
var _last := Doing.WALKING        # the last blow, so the same one doesn't come three times over
var _run_of := 0
var _pan: OmniLight3D             # the light in the pan of his flash
var _step := 0.0
var _said := {}
var _shot := 0.0                  # how near he is to having had enough of being shot at (1 is enough)
var _coming := 0.0                # he has had enough: this long and he's on his way
var hits := 0                     # with anything but the current
var shocks := 0
var _hinted := false
var _next_blink := 3.0
var blinks := 0


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 2.2
	cs.shape = cap
	cs.position.y = 1.1
	add_child(cs)
	_body = CREATURE.new()
	_body.name = "Model"
	add_child(_body)
	_body.build_stringer()
	_body.gait.idle = "tall_idle"
	_body.gait.walk = "zombie_walk_2"
	_body.idle_life = true
	hp = HP
	_pan = OmniLight3D.new()
	_pan.light_color = Color(0.92, 0.96, 1.0)
	_pan.light_energy = 0.0
	_pan.omni_range = 7.0
	_pan.shadow_enabled = false
	_pan.visible = false
	add_child(_pan)


func _width() -> float:
	return 0.42


func can_talk() -> bool:
	return false


func can_finish() -> bool:
	return false


func can_lose_head() -> bool:
	return false


func wants_you() -> bool:
	return true


func start_hostile() -> void:
	pass


func hear(_from: Vector3) -> void:
	pass


func is_hostile() -> bool:
	return doing in [Doing.WALKING, Doing.FLASH, Doing.SWEEP, Doing.CLUB, Doing.SHORT, Doing.CLIMBING]


func is_target() -> bool:
	return doing in [Doing.WALKING, Doing.FLASH, Doing.SWEEP, Doing.CLUB, Doing.SHORT]


func cut_down(from: Vector3) -> bool:
	damage(18, from)
	return false


## Said when something has hit him and he's still coming: that it does nothing, twice; then what
## might. With a switch thrown already, or once it's said, nothing more.
func hit_line() -> String:
	hits += 1
	var each := 2 if struck_by == "shotgun" else 1
	if hits <= 2:
		return "It doesn't slow him."
	if shocks == 0 and hits * each in [7, 8] and not _hinted:
		_hinted = true
		return hall.main.story.line("stringer.boss.water")
	if shocks == 0 and hits * each in [14, 15]:
		hall.main.hud.flash_hint("He's standing in water. The switches on the walls put a current through it.", 7.0)
	return ""


## Nobody pushes him about.
func stagger(from: Vector3, _seconds := STUN_TIME) -> void:
	if is_target() and doing != Doing.SHORT:
		_body.flinch(from, 0.7)


func hit_pose(_weapon: String, from: Vector3) -> void:
	stagger(from)


func damage_with(amount: int, from: Vector3, weapon: String) -> bool:
	if not is_target():
		return false
	if not weapon in GUNS:
		amount = ceili(amount * BY_HAND)
	elif doing != Doing.SHORT:
		_shot += 1.0 / float(TEMPER[weapon])
	return _hurt(roundi(amount * ((GUNS_SHORT if weapon in GUNS else 2.0) if doing == Doing.SHORT else 1.0)), from)


func damage(amount: int, from: Vector3) -> bool:
	if not is_target():
		return false
	return _hurt(amount * (2 if doing == Doing.SHORT else 1), from)


func _hurt(amount: int, from: Vector3) -> bool:
	if stage == 0:
		# Nothing takes him past half while he's in the bath: he climbs out first, whatever hits him,
		# and that's as much as hitting him in there can do
		amount = clampi(amount, 0, maxi(0, hp - HP / 2))
	hp -= amount
	provoked = true
	stagger(from)
	if stage == 0 and hp <= HP / 2 and doing == Doing.SHORT:
		_climb_out()
		return false
	if hp <= 0:
		_sink()
		return true
	return false


## The current, through the water he's standing in.
func shock() -> void:
	if not is_target():
		return
	shocks += 1
	_shot = 0.0
	hp -= SHOCK
	GameState.log_event("stringer_shock", {"hp": maxi(hp, 0)})
	if hp <= 0:
		_sink()
		return
	_do(Doing.SHORT)
	_body.play("tall_short", {"hold": true, "to": SHORT_TIME + 1.0, "fade": 0.08, "out": 0.4})


# ---------------------------------------------------------------- what he does

func _do(what: Doing) -> void:
	doing = what
	_t = 0.0
	_struck = false
	_glow(0.0)
	match what:
		Doing.SHORT: state = State.STUNNED
		Doing.FLASH, Doing.SWEEP, Doing.CLUB: state = State.WINDUP
		Doing.WALKING, Doing.CLIMBING: state = State.STALKING
		Doing.SINKING, Doing.GONE: state = State.DEAD
		_: state = State.IDLE


## Up out of the water. bath_hall.gd lifts him; this is only how he holds himself while it does.
func rise() -> void:
	_do(Doing.RISING)
	_body.play("tall_rise", {"fade": 0.0, "out": 0.5})


func begin() -> void:
	provoked = true
	_next_flash = 5.0
	_do(Doing.WALKING)
	turned_hostile.emit()


func _pace() -> float:
	if _rush > 0.0:
		return RUSH
	return WALK if stage == 1 else WADE


func _process(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var moving := doing in [Doing.WALKING, Doing.CLIMBING] and speed > 0.1
	if moving:
		_walk += delta * speed * _body.stride_rate(0.0)
		_step += delta * speed
		if _step > 0.85:
			_step = 0.0
			Sfx.play_at("wade" if hall.wet(global_position, 0.4) else "keeper_step", global_position, -5.0)
	_body.look_at_point = target.global_position + Vector3(0, 1.4, 0) if target != null and doing in [Doing.WALKING, Doing.FLASH] else Vector3.INF
	_body.animate(_walk, moving, false, delta, 0.0)
	_next_blink -= delta
	if _next_blink <= 0.0 and doing == Doing.WALKING:
		blink()
	if _pan.visible:
		_pan.global_position = _body.head_point() + global_basis * Vector3(0.12, 0.15, -0.45)


## Once, slowly, when he looks at you for the first time (bath_hall.gd); after that only in passing.
func blink(seconds := 0.36) -> void:
	_next_blink = BLINKS[blinks % BLINKS.size()]
	blinks += 1
	_body.blink(seconds)
	Sfx.play_at("shutter" if seconds > 0.6 else "shutter_soft", _body.lens_point(), 4.0 if seconds > 0.6 else -9.0)


func _glow(energy: float) -> void:
	if _pan == null:
		return
	_pan.visible = energy > 0.0
	_pan.light_energy = energy


func _physics_process(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	velocity.x = 0.0
	velocity.z = 0.0
	if target == null or doing in [Doing.WAITING, Doing.RISING, Doing.GONE]:
		return   # bath_hall.gd has him
	_t += delta
	_rush = maxf(0.0, _rush - delta)
	if _coming > 0.0:
		_coming -= delta
		if _coming <= 0.0 and doing == Doing.WALKING:
			_rush = COMES_FOR
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	match doing:
		Doing.WALKING:
			_next_flash -= delta
			var home: Vector3 = hall.nearest_in_bath(global_position, LEASH)
			var strayed := stage == 0 and _rush <= 0.0 and home.distance_to(global_position) > 0.3
			_face(to, delta * 0.8)
			if _shot >= 1.0 and _rush <= 0.0 and not held_off():
				_had_enough()
			if held_off() or _coming > 0.0:
				pass
			elif dist < SWEEP_REACH - 0.25 and _ahead(to) > 0.3:
				_blow(dist, to)
			elif strayed:
				var back: Vector3 = home + (hall.nearest_in_bath(global_position, -0.4) - home) - global_position   # back into the water
				_face(back, delta)
				_go_to(back * Vector3(1, 0, 1), 9.0, delta)
			elif _next_flash <= 0.0 and dist > FLASH_MIN and _rush <= 0.0:
				_look_this_way()
			else:
				_go_to(to, dist, delta)
		Doing.FLASH:
			_face(to, delta * 1.2)
			_glow(0.15 + 2.6 * pow(clampf(_t / FLASH_AT, 0.0, 1.0), 3.0) if _t < FLASH_AT else maxf(0.0, 6.0 * (1.0 - (_t - FLASH_AT) / 0.5)))
			if not _struck and _t >= FLASH_AT:
				_struck = true
				_pop()
			if _t >= 2.2:
				_do(Doing.WALKING)
		Doing.SWEEP:
			var at: float = SWEEP_AT / TELL_SPEED[stage]
			if _t < at * 0.75:
				_face(to, delta * 0.6)
			elif not _struck and _t >= at:
				_struck = true
				Sfx.play_at("keeper_swing", global_position, -2.0)
				if dist < SWEEP_REACH and _ahead(to) > -0.25:
					blow = 1
					hit_player.emit()
			if _t >= 2.3 / TELL_SPEED[stage]:
				_do(Doing.WALKING)
		Doing.CLUB:
			var at: float = CLUB_AT / TELL_SPEED[stage]
			if _t < at * 0.70:
				_face(to, delta * 0.7)      # then he has picked his spot
			elif not _struck and _t >= at:
				_struck = true
				Sfx.play_at("slam", global_position, 0.0, 0.8)
				var local := global_basis.inverse() * to
				if -local.z < CLUB_REACH and -local.z > -0.2 and absf(local.x) < CLUB_WIDE:
					blow = 2
					hit_player.emit()
			if _t >= 2.9 / TELL_SPEED[stage]:
				_do(Doing.WALKING)
		Doing.SHORT:
			_glow(0.5 + 0.5 * sin(_t * 9.0))
			if _t >= SHORT_TIME:
				_body.stop(0.4)
				_do(Doing.WALKING)
		Doing.CLIMBING:
			# Straight for you, over the edge and out
			if _t > 1.0:
				_face(to, delta)
				_go_to(to, dist, delta)
			if _t > 2.2 or (_t > 1.0 and dist < SWEEP_REACH):
				_do(Doing.WALKING)
	if doing in [Doing.WALKING] and stage == 0 and hp <= HP / 2:
		_climb_out()
	move_and_slide()
	if stage == 0 and _rush <= 0.0:
		_keep_in(delta)
	hall.he_is_at(global_position, stage)


## 1 straight in front of him, -1 behind.
func _ahead(to: Vector3) -> float:
	return (-global_basis.z).dot(to.normalized())


func _go_to(to: Vector3, dist: float, delta: float) -> void:
	if dist < 1.2:
		return
	var dir := _way_round(to.normalized(), dist, delta)
	var v := dir * _pace()
	velocity.x = v.x
	velocity.z = v.z


## While he keeps to the bath he doesn't come past its edge.
func _keep_in(delta: float) -> void:
	var in_: Vector3 = hall.nearest_in_bath(global_position, LEASH)
	if in_.distance_to(global_position) < 0.3:
		global_position = in_


func _blow(dist: float, to: Vector3) -> void:
	# The club when you're right in front of him, the sweep for anywhere else he can reach; and
	# never the same one three times running
	var what := Doing.CLUB if dist < CLUB_REACH - 0.2 and _ahead(to) > 0.85 else Doing.SWEEP
	if what == _last and _run_of >= 2:
		what = Doing.SWEEP if what == Doing.CLUB or dist > CLUB_REACH else Doing.CLUB
	_run_of = _run_of + 1 if what == _last else 1
	_last = what
	_do(what)
	Sfx.play_at("breath", global_position, -4.0, 0.7)
	_body.play("tall_club" if what == Doing.CLUB else "tall_sweep", {"speed": TELL_SPEED[stage], "fade": 0.15, "out": 0.3})
	GameState.log_event("stringer_blow", {"what": "club" if what == Doing.CLUB else "sweep"})


## Shot at once too often from where it's safe: his head snaps up, he screams, and he comes, out of
## the bath and faster than you walk. Run.
func _had_enough() -> void:
	_shot = 0.0
	_coming = COMING
	Sfx.play_at("screech", global_position, -1.0, 0.75)
	_body.flinch(target.global_position, 1.6)
	GameState.log_event("stringer_rush", {})


func _look_this_way() -> void:
	_do(Doing.FLASH)
	_body.open_eye()      # wide open for this one
	_next_flash = FLASH_EVERY[stage]
	_body.play("tall_look", {"fade": 0.2, "out": 0.35})
	Sfx.play_at("pan_whine", global_position, 0.0)
	_say_once("look", "stringer.boss.look", 1.6)


## Whether the reporter has it in their eyes: facing him, and nothing solid between.
func caught() -> bool:
	var eyes := target.global_position + Vector3(0, 1.5, 0)
	var pan: Vector3 = _body.head_point()
	var way := (pan - eyes) * Vector3(1, 0, 1)
	if (-target.global_basis.z).dot(way.normalized()) < 0.0:
		return false
	var ray := PhysicsRayQueryParameters3D.create(pan, eyes)
	ray.exclude = [get_rid(), (target as CollisionObject3D).get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _pop() -> void:
	Sfx.play_at("pan_pop", global_position, 0.0)
	var hit := caught() and not held_off()
	GameState.log_event("stringer_flash", {"caught": hit})
	hall.flash(hit)
	if hit:
		_rush = RUSH_TIME
		_say_once("one_more", "stringer.boss.caught", 2.4)
		if not GameState.meta.get("hint_stringer", false):
			GameState.meta["hint_stringer"] = true
			hall.main.hud.flash_hint("Turn your back on the flash, or put a pillar between you and it.", 7.0)


func _climb_out() -> void:
	stage = 1
	_next_flash = 5.0
	_do(Doing.CLIMBING)
	_body.play("tall_look", {"fade": 0.2, "out": 0.4, "to": 1.2})
	Sfx.play_at("screech", global_position, -2.0, 0.55)
	GameState.log_event("stringer_climbs_out", {})
	_say_once("still", "stringer.boss.climbs", 2.6)


func _say_once(key: String, line: String, seconds: float) -> void:
	if _said.get(key, 0) >= 2:
		return
	_said[key] = int(_said.get(key, 0)) + 1
	hall.voice(line, seconds)


func _sink() -> void:
	hp = 0
	_do(Doing.SINKING)
	collision_layer = 0
	velocity = Vector3.ZERO
	_body.look_at_point = Vector3.INF
	_body.play("tall_sink", {"hold": true, "fade": 0.15})
	hall.beaten()

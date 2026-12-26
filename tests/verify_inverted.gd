extends "verify_play.gd"   # beside this file: the packed game has no tests in it
## The verify step's play-through of the Inverted Compound (scripts/overturned.gd): from Father
## Ashgrove seen through the spectacles to the credits of its ending, by itself.
##
## A reporter who has got to the Sanctum (its doors open, one lead not yet sent) looks at him, keeps
## looking, and goes on from there with real key presses, on their feet: the view turns upright, the
## upside-down dispatch and the lead go out from a typewriter, the Observer gives the bandana, the
## five the green light is in are cut down, the Keeper is killed when he comes and his plate put on,
## and Father Ashgrove is fought. Unlike verify_play.gd it fights, with the sword.
##
##   godot --main-pack PM.pck --fixed-fps 20 -s /full/path/to/tests/verify_inverted.gd -- [--seed N] [--out FILE]
## Exits 0 if the ending's credits were reached and the title came back, 1 if not.

const REACH := 2.0        # how close to walk up to someone who isn't coming
const SWING_AT := 2.25    # someone coming is swung at from here: the cut lands a third of a second later
const SHOT := 9.0         # and from this near they're shot at, once there are rounds without end
const SEEN := 6.0         # someone this near who is after you is waited for, sword up, not run past
const KEEPER_WAIT := 90.0 # seconds to stand about for the Keeper, if he hasn't come by the time the five are down

var _chase := {}          # someone being walked up to, as if they were a thing to use
var _swings := 0
var _shots := 0
var _killed := 0
var _boss_cuts := 0
var _gave_up_on_keeper := false


func _play() -> void:
	if not await _until(func() -> bool: return _menu() == "P.M.", 30.0):
		_stop("the title screen never came up")
		return
	load("res://scripts/intro.gd").forced = false
	gs.force_seed = seed_
	gs.meta.tutorial_done = true
	await _choose("New Game")
	if not await _until(func() -> bool: return _fresh_night(), 240.0):
		_stop("the night never started")
		return
	main = current_scene
	await _settle()
	# As it stands for someone who has got as far as the Sanctum
	for d in main.doors:
		if d.flag != "":
			gs.remember(d.flag)
	for f in ["lift_powered", "sanctum_open", "been_below", "knows_founder"]:
		gs.remember(f)
	gs.flags["met_founder"] = true
	gs.add_item("observer_lenses")
	gs.add_lead("lead_trial")
	var spot: Dictionary = main.debug_room_spots()["Ashgrove's Sanctum"]
	await main._travel(spot.pos, spot.yaw, spot.room)
	await _settle()
	_step("Father Ashgrove, with the spectacles in hand")
	var f = _founder()
	if f == null or not await _use(func(it): return it.pos.call().distance_to(f.global_position) < 0.01, "Father Ashgrove"):
		_stop("couldn't talk to Father Ashgrove")
		return
	var story_night := current_scene
	if not await _until(func() -> bool: return gs.mode == "overturned" and current_scene != null and current_scene != story_night, 60.0):
		_stop("the compound never turned over (menu \"%s\")" % _menu())
		return
	while fail == "":
		if not await _until(func() -> bool: return _fresh_night(), 240.0):
			_stop("the night in there never started")
			return
		main = current_scene
		_grids.clear()
		_step("Upside down")
		if not await _until(func() -> bool: return not main.overturned.turning, 30.0):
			_stop("the view never came upright")
			return
		if absf(main.get_viewport().get_camera_3d().global_basis.y.y) < 0.2 or main.get_viewport().get_camera_3d().global_basis.y.y < 0.0:
			_stop("the view is still upside down")
			return
		_step("The view is upright")
		await _night()
		if fail != "":
			return
		if gs.meta.get("ending", "") == "overturned" or load("res://scripts/endings.gd").found().has("overturned"):
			break
		if deaths.size() >= most_reporters:
			_stop("%d reporters went in and none finished" % deaths.size())
			return
	if not await _until(func() -> bool: return not is_instance_valid(main) or main.endings.get_child_count() > 0, 60.0):
		_stop("he was cut down but no front page came up")
		return
	await _tick(150)
	_step("The front page")
	if not await _until(func() -> bool: return _menu() == "POST-MORTEM", 400.0, true):
		_stop("the credits never ended")
		return
	_step("The last page of the file")
	await _choose("Close the file")
	if not await _until(func() -> bool: return _menu() == "P.M.", 60.0):
		_stop("the title never came back after the credits")
		return
	if not load("res://scripts/endings.gd").found().has("overturned"):
		_stop("the ending wasn't recorded")
		return
	_step("Back at the title, the ending recorded")
	print("PLAY FOUGHT %d swings, %d shots, %d of the Kept put down, %d cuts for Father Ashgrove" % [_swings, _shots, _killed, _boss_cuts])


func _night() -> void:
	var from := frames
	while fail == "":
		await _tick()
		await _settle()
		if not _playing():
			await _after_night()
			return
		if gs.meta.get("ending", "") == "overturned":
			return
		if (frames - from) / 60.0 > 1500.0:
			_stop("the night in there went on and on (in %s, %d left, %s)" % [main._room, main.overturned.left(), _last_shot])
			return
		await _next()


## After this many are lost the rest is played with Debug's Can't be hurt on, and the result says so:
## the bot is a poor fighter, and what this is for is whether everything in there works.
const MORTAL := 4

func _after_night() -> void:
	if gs.meta.get("ending", "") == "overturned" or load("res://scripts/endings.gd").found().has("overturned"):
		return
	await super()
	if deaths.size() >= MORTAL and not gs.debug.no_hurt:
		gs.debug.no_hurt = true
		_step("look: %d lost, so the rest is played with Can't be hurt on" % deaths.size())


## What there is to do in here, in order.
func _next() -> void:
	if load("res://scripts/overturned.gd").can_wire() or not gs.sendable().is_empty():
		var at := _typewriter()
		if at != "" and await _go_to(at) and await _use(func(it): return it.get("map", "") == "save", "the typewriter"):
			await _settle()
			if _playing():
				_step("Word sent home: the compound is upside down")
		return
	if not gs.worn("bandana"):
		await _talk_to("observer", "Monitor Room")
		if gs.worn("bandana"):
			await _tick(200)
			_step("The Observer's bandana")
		return
	var plate = _lying("keepers_plate")
	if plate != null:
		await _take("keepers_plate")
		if gs.worn("keepers_plate"):
			await _tick(120)
			_step("The Keeper's Plate is on")
		return
	var hosts: Array = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and main.overturned.is_host(r) and r.kind != "founder" and not r.is_dead())
	if not hosts.is_empty():
		hosts.sort_custom(func(a, b) -> bool: return _route(main._room, a.home_room).size() < _route(main._room, b.home_room).size())
		var h: Node3D = hosts[0]
		var was: int = main.overturned.left()
		await _hunt(h, h.home_room)
		if fail == "" and _playing() and main.overturned.left() < was:
			_step("%d of the five left" % main.overturned.left() if main.overturned.left() > 0 else "The last of the five")
		return
	if not gs.world("keeper_slain") and not _gave_up_on_keeper:
		var from := frames
		while _playing() and not gs.world("keeper_slain") and (frames - from) / 60.0 < KEEPER_WAIT:
			await _settle()
			if not _playing() or await _fend_off():
				from = maxi(from, frames - int(KEEPER_WAIT * 40.0))
				continue
			await _tick(4)
		_gave_up_on_keeper = not gs.world("keeper_slain")
		if _gave_up_on_keeper:
			_step("look: the Keeper never came to be killed")
		return
	var f = _founder()
	if f == null or f.is_dead():
		await _tick(30)
		return
	if main._room != "Ashgrove's Sanctum":
		if await _go_to("Ashgrove's Sanctum"):
			_step("Father Ashgrove is on his feet")
		return
	await _hunt(f, "Ashgrove's Sanctum")


func _typewriter() -> String:
	var best := ""
	var best_n := 1000
	for it in main.interactables:
		if it.get("map", "") == "save":
			var room: String = main._room_at(it.pos.call())
			var way := _route(main._room, room)
			if (room == main._room or not way.is_empty()) and way.size() < best_n:
				best = room
				best_n = way.size()
	return best


func _talk_to(kind: String, room: String) -> void:
	if not await _go_to(room):
		return
	for r in main.residents:
		if is_instance_valid(r) and r.kind == kind:
			if await _use(func(it): return it.pos.call().distance_to(r.global_position) < 0.01, "the " + kind):
				await _until(func() -> bool: return not _playing() or not main.overturned._talking, DRY_SECONDS)
			return


## Finds `r` and cuts until they're down for good.
func _hunt(r: Node3D, room: String) -> void:
	var from := frames
	while fail == "" and is_instance_valid(r) and not r.is_dead():
		await _settle()
		if not _playing():
			break
		if (frames - from) / 60.0 > 240.0:
			_stop("couldn't put down %s in %s (he's at %s, reporter at %s in %s): %s" % [r.resident_id, room, r.global_position, _at(), main._room, _last_shot])
			break
		var there: String = main._room_at(r.global_position)
		if there == "":
			there = room
		if main._room != there:
			if not await _go_to(there):
				break
			continue
		if await _fend_off():
			continue
		if r.is_down() and r.global_position.distance_to(main.player.global_position) < 2.6:
			await _tick(30)   # the sword finishes what it cuts down by itself; what was shot needs doing
			if is_instance_valid(r) and r.is_down() and not r.is_dead():
				await _finish_him(r)
			continue
		_chase = {"pos": func() -> Vector3: return r.global_position, "range": REACH, "prompt": func() -> String: return "them"}
		await _walk_towards(_chase)
		_chase = {}
		await _tick()
	_chase = {}


func _nearest(at := Vector3.INF):
	if not _chase.is_empty() and at != Vector3.INF:
		var q: Vector3 = _chase.pos.call()
		return _chase if Vector2(at.x - q.x, at.z - q.z).length() <= REACH else null
	return super(at)


## Whoever is after the reporter in here and near enough to matter, the nearest first.
func _threat() -> Node3D:
	var p: Vector3 = main.player.global_position
	var best: Node3D = null
	var best_d := SEEN if not gs.worn("bandana") or not gs.has_item("revolver") else SHOT
	for r in main.residents:
		if not is_instance_valid(r) or not r.visible or not r.is_target() or main._room_at(r.global_position) != main._room:
			continue
		var d := Vector2(r.global_position.x - p.x, r.global_position.z - p.z).length()
		if d < best_d and (r.is_hostile() or (d < SWING_AT and (r.wants_you() or main.overturned.is_host(r)))) and main._clear_line(p, r.global_position):
			best = r
			best_d = d
	return best


## Anyone after the reporter is waited for and cut down as they come; the Keeper on his knee is finished. True if it swung.
func _fend_off() -> bool:
	for r in main.residents:
		if is_instance_valid(r) and r.kind == "keeper" and r.visible and r.is_down() and r.can_finish() and not r.is_dead() and r.global_position.distance_to(main.player.global_position) < 3.0:
			return await _finish_him(r)
	var r := _threat()
	if r == null:
		return false
	if gs.equipped != "dracula_sword":
		gs.equipped = "dracula_sword"
	_hold("move_forward", false)
	_hold("run", false)
	_hold("aim", true)
	await _tick(4)   # the button does something else until the sword is up
	var waited := 0
	var did := false
	while _playing() and not main._busy and waited < 90:
		r = _threat()
		if r == null:
			break
		var p: Vector3 = main.player.global_position
		main.player.face_point(r.global_position)
		var near: bool = r.global_position.distance_to(p) <= SWING_AT + 0.6
		var shoot: bool = not near and gs.worn("bandana") and gs.has_item("revolver")
		if gs.equipped != ("revolver" if shoot else "dracula_sword"):
			gs.equipped = "revolver" if shoot else "dracula_sword"
			await _tick(6)
			continue
		if (shoot or r.global_position.distance_to(p) <= SWING_AT) and main.player.aiming and main.player.can_act() and main.player.attack_cd <= 0.0:
			var hp: int = r.hp
			await _tap("interact")
			if shoot:
				_shots += 1
			else:
				_swings += 1
			await _tick(22)
			if is_instance_valid(r):
				if r.kind == "founder" and (r.hp < hp or r.is_down()):
					_boss_cuts += 1
				did = r.hp < hp or r.is_down() or r.is_dead()   # a miss: move on, and try from nearer
				if r.is_down() or r.is_dead():
					_killed += 1
					if r.kind == "keeper":
						_step("The Keeper goes down on one knee")
			break
		await _tick(1)
		waited += 1
	_hold("aim", false)
	gs.equipped = "dracula_sword"
	await _heal_up()
	return did


func _heal_up() -> void:
	if _playing() and main.player.health <= 3 and gs.inventory.any(func(id) -> bool: return gs.ITEMS[id].kind == "heal" and not gs.ITEMS[id].get("costs_name", false)):
		var was: int = main.player.health
		await _tap("quick_heal")
		await _settle()
		if _playing() and main.player.health > was:
			heals += 1


func _finish_him(r: Node3D) -> bool:
	_chase = {"pos": func() -> Vector3: return r.global_position, "range": 1.5, "prompt": func() -> String: return "him"}
	for i in 40:
		if not _playing() or not r.is_down() or r.is_dead():
			break
		if main.hud._prompt.text.contains("Finish with") and main.player.can_act():
			_chase = {}
			await _tap("interact")
			await _tick(150)
			if r.is_dead() and r.kind == "keeper":
				_step("The Keeper is dead")
			break
		main.player.face_point(r.global_position)
		_hold("move_forward", true)
		await _tick(6)
		_hold("move_forward", false)
	_chase = {}
	return true


func _answer() -> void:
	var opts: Array = current_scene.hud._options
	for o in opts:
		if str(o) in ["Send word home", "Look at him through the spectacles", "Keep looking"] or str(o).begins_with("Send evidence home"):
			await _choose(str(o))
			return
	await super()


func _finish() -> void:
	gs.debug.no_hurt = false
	super()


func _on_log(e: Dictionary) -> void:
	super(e)
	if OS.has_environment("PLAY_TRACE"):
		print("TRACE %d %s" % [frames / 60, JSON.stringify(e)])
	if e.type == "hurt" and main != null and is_instance_valid(main):
		var near: Array = main.residents.filter(func(r) -> bool: return is_instance_valid(r) and r.is_hostile() and r.global_position.distance_to(main.player.global_position) < 3.5)
		print("PLAY    hit in %s, %d left: %s" % [main._room, int(e.health), ", ".join(near.map(func(r) -> String: return "%s %s %.1f" % [r.kind, r.state_name(), r.global_position.distance_to(main.player.global_position)]))])

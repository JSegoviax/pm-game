extends Node
## What the night sounds like. Owned by main.gd.
##
## Listens to the night's event log (GameState.logged) for things that happen once: doors,
## pickups, the typewriter, blows. Watches the reporter for footsteps and a heartbeat when
## hurt, and the residents in the same room for when they stir, turn, lunge, fall and rise.
## It only plays sounds; it never changes the game.

var main: Node   # set by main.gd

const STRIDE_WALK := 0.62    # metres between footsteps
const STRIDE_RUN := 0.95
## Floors by area. The crypt is old stone; the wooden rooms upstairs creak.
const FLOOR := {
	"Ossuary": "stone", "Choir Nave": "stone", "Ashgrove's Sanctum": "stone", "Basement Stairs": "stone",
	"Chapel": "wood", "Dormitory": "wood", "Welcome Hall": "wood",
}
const LAB := ["Lab Corridor", "Trial Ward", "Monitor Room", "Staff Lounge", "Cold Storage", "Bath Hall"]

var _last_pos := Vector3.ZERO
var _walked := 0.0
var _beat_t := 0.0
var _states := {}   # resident id -> last state name heard


func _ready() -> void:
	GameState.logged.connect(_on_event)


func _exit_tree() -> void:
	if GameState.logged.is_connected(_on_event):
		GameState.logged.disconnect(_on_event)


func _sfx(name: String, db := 0.0, pitch := 1.0) -> void:
	Sfx.play(name, db, pitch)


# ---------------------------------------------------------------- things that happen once

func _on_event(e: Dictionary) -> void:
	if main == null or not main._started:
		return
	match str(e.type):
		"interact":
			_on_interact(str(e.get("prompt", "")))
		"opened":
			pass   # the unlock sound already played on the interact
		"pickup":
			var kind: String = GameState.ITEMS.get(str(e.get("id", "")), {}).get("kind", "")
			_sfx("key" if kind == "key" else "item")
		"lead_found":
			_sfx("paper")
		"dispatch":
			_sfx("typewriter")
		"healed":
			_sfx("bandage")
		"hurt":
			_sfx("hurt")
			GameState.rumble(0.6, 0.9, 0.35)
		"shot":
			GameState.rumble(0.8, 1.0, 0.2)
			if str(e.get("hit", "")) != "":
				_later("impact", 0.05, -2.0)
		"dry_fire":
			_sfx("door_locked", -12.0, 2.0)
		"swing":
			# The whoosh plays when the swing starts (main.gd); this is the moment it lands
			if str(e.get("hit", "")) != "":
				_sfx("impact")
				GameState.rumble(0.5, 0.5, 0.14)
		"shove":
			_sfx("shove")
			GameState.rumble(0.3, 0.5, 0.15)
		"broke":
			_sfx("break")
		"finished":
			var how := str(e.get("how", ""))
			if how not in ["shotgun", "shot"]:   # a shot into the body is its own sound (main.gd)
				_sfx("burn" if how == "burned" else "chop")
		"alert":
			_later("bell" if int(e.get("level", 0)) == 1 else "speaker", 1.2, -2.0)
		"choir_called":
			_sfx("sting", -2.0, 0.8)
		"missing":
			_sfx("death")
			GameState.rumble(1.0, 1.0, 0.6)


## Doors, locks and the lift, from what the prompt said.
func _on_interact(prompt: String) -> void:
	if prompt == "Examine door":
		Sfx.play_at("door_locked", _nearest_door_pos())
		return
	if prompt.begins_with("Use ") and (prompt.ends_with("Key") or prompt.ends_with("Keycard")):
		Sfx.play_at("unlock", _nearest_door_pos())
		return
	if prompt.contains("lift"):
		_sfx("lift")
		return
	if prompt.contains("chain") or prompt.contains("gate"):
		_sfx("chain")
		return
	if prompt.begins_with("Open") or prompt.begins_with("Go ") or prompt.begins_with("Enter") or prompt.begins_with("Climb") or prompt.begins_with("Go down"):
		var to := _nearest_door_room()
		if to in LAB or main._room in LAB:
			_sfx("steel_door", -4.0)
		else:
			_sfx("door_open")
			_later("door_close", 1.25, -4.0)


func _nearest_door_pos() -> Vector3:
	var best: Vector3 = main.player.global_position
	var best_d := INF
	for d in main.doors:
		var dist: float = main.player.global_position.distance_to(d.pos)
		if dist < best_d:
			best_d = dist
			best = d.pos
	return best


func _nearest_door_room() -> String:
	var best := ""
	var best_d := INF
	for d in main.doors:
		var dist: float = main.player.global_position.distance_to(d.pos)
		if dist < best_d:
			best_d = dist
			best = str(d.to_room)
	return best


func _later(name: String, seconds: float, db := 0.0) -> void:
	await get_tree().create_timer(seconds, false).timeout
	_sfx(name, db)


# ---------------------------------------------------------------- the reporter and the residents

func _physics_process(delta: float) -> void:
	if main == null or not main._started or main.player == null or get_tree().paused:
		return
	var p: Node3D = main.player
	# Footsteps, by distance walked, so they keep time with any speed
	var step := Vector2(p.global_position.x - _last_pos.x, p.global_position.z - _last_pos.z).length()
	_last_pos = p.global_position
	if step > 1.0:
		_walked = 0.0   # a door or a lift moved us
	elif step > 0.0005 and not main._busy:
		_walked += step
		var running: bool = p.get("running") == true
		if _walked >= (STRIDE_RUN if running else STRIDE_WALK):
			_walked = 0.0
			_sfx("step_" + str(FLOOR.get(main._room, "tile")), -3.0 if running else -8.0)
	# A heartbeat when you're badly hurt: faster the closer to the end
	var hp: int = int(p.get("health"))
	if hp > 0 and hp <= 2 and not main._dead:
		_beat_t -= delta
		if _beat_t <= 0.0:
			_beat_t = 0.75 if hp == 1 else 1.05
			_sfx("heartbeat", -2.0 if hp == 1 else -6.0)
			if hp == 1:
				GameState.rumble(0.15, 0.0, 0.12)
	# The residents in this room: what changed since last frame
	var box: AABB = main._bounds.get(main._room, AABB())
	for r in main.residents:
		if not is_instance_valid(r):
			continue
		var st: String = r.state_name()
		var last: String = _states.get(r.resident_id, st)
		_states[r.resident_id] = st
		if st == last or not box.has_point(r.global_position + Vector3(0, 0.5, 0)):
			continue
		var near: float = r.global_position.distance_to(p.global_position)
		var db := clampf(-near * 1.2, -16.0, 0.0)
		var at: Vector3 = r.global_position
		match st:
			"stirring":
				Sfx.play_at("stir", at, db)
			"stalking":
				if last in ["idle", "talking", "asleep", "stirring"]:
					_sfx("sting", -3.0)
					Sfx.play_at("groan", at, db)
			"windup":
				Sfx.play_at("groan", at, db, 1.15)
			"lunge":
				Sfx.play_at("lunge", at, db)
			"down":
				Sfx.play_at("body_fall", at, db)
			"rising":
				Sfx.play_at("rise", at, db)

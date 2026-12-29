extends Node
## Somebody to fight the Stringer (scripts/stringer_boss.gd) with, by the game's own buttons: used by
## tests/test_stringer_fight.gd, the film of the fight and tests/verify_play.gd. It keeps out of his
## reach and off the wet floor, turns its back on the flash, throws whichever switch is ready while he
## stands in water, and, if `guns`, shoots him when there's room to. It turns at a person's speed.

const CELL := 0.4
const TURN := 9.0

var main: Node
var gs: Node
var guns := false
var press: Callable           # (action, down)
var weapon := "revolver"
## "": switches when they're ready, bullets between. "gun_first": bullets as long as there are any and
## switches after. "stand": stands where they are and shoots, whatever comes.
var style := ""
var thrown := 0
var shots := 0
var _held := {}
var _grid: AStarGrid2D
var _path: PackedVector2Array
var _think := 0
var _tap := 0


func _init(m: Node, with_guns := false, how := Callable()) -> void:
	main = m
	gs = m.get_node("/root/GameState")
	guns = with_guns
	press = how if how.is_valid() else func(action: String, down: bool) -> void:
		if down:
			Input.action_press(action)
		else:
			Input.action_release(action)


func _exit_tree() -> void:
	let_go()


func let_go() -> void:
	for a in _held.keys():
		_hold(a, false)


func _hold(action: String, down: bool) -> void:
	if bool(_held.get(action, false)) != down:
		_held[action] = down
		press.call(action, down)


func _still() -> void:
	for a in ["move_forward", "run", "aim", "fire", "interact"]:
		_hold(a, false)


func _turn(to: Vector3, delta: float) -> float:
	var p: Node3D = main.player
	var want := atan2(-to.x, -to.z)
	p.rotation.y = rotate_toward(p.rotation.y, want, TURN * delta)
	return absf(angle_difference(p.rotation.y, want))


func _physics_process(delta: float) -> void:
	var h = main.bath
	var b = h.boss
	var p: Node3D = main.player
	if not h.fighting or b == null or not is_instance_valid(b) or p.frozen or main._busy or p.health <= 0 or not b.is_target() and b.doing != b.Doing.CLIMBING:
		let_go()
		return
	if _tap > 0:
		_tap -= 1
		return
	_hold("interact", false)
	_hold("fire", false)
	var to: Vector3 = (b.global_position - p.global_position) * Vector3(1, 0, 1)
	var dist := to.length()
	var can_fire: bool = guns and p.can_act() and gs.can_fire(weapon)
	if style == "stand" and guns and gs.can_fire(weapon):
		_shoot(to, delta)
		return
	# The flash: back to it, and wait
	if b.doing == b.Doing.FLASH and b._t < b.FLASH_AT + 0.05:
		_hold("aim", false)
		if b._t > 0.45:
			_hold("run", false)
			_hold("move_forward", dist < 2.0)
			_turn(-to, delta)
			return
	if p.health <= 2 and dist > 3.0:
		_still()
		press.call("quick_heal", true)
		await get_tree().physics_frame
		await get_tree().physics_frame
		press.call("quick_heal", false)
		return
	# A switch, if one is ready and he's in the wet: go and throw it
	var dry: bool = not h.wet(p.global_position)
	var wet: bool = h.wet(b.global_position, 0.4)
	var best := -1
	var best_d := 99.0
	for i in 2:
		var ready: float = float(h._ready_at[i]) - gs.night_time
		var s: Vector3 = h.AT + h.SWITCHES[i]
		var d := Vector2(s.x - p.global_position.x, s.z - p.global_position.z).length()
		var cost := d + maxf(0.0, ready) * 1.2
		if cost < best_d:
			best_d = cost
			best = i
	var at: Vector3 = h.AT + h.SWITCHES[best]
	var near := Vector2(at.x - p.global_position.x, at.z - p.global_position.z).length()
	if wet and dry and not (style == "gun_first" and can_fire and near > 0.0 and dist > 2.6) and near < 1.2 and h._can_throw(best) and b.doing != b.Doing.SHORT and p.can_act():
		_still()
		if _turn(at - p.global_position, delta) < 0.3:
			_hold("interact", true)
			_tap = 3
			thrown += 1
		return
	# Room to shoot: while he can't move, or from well off
	if can_fire and (b.doing == b.Doing.SHORT or dist > (2.8 if style == "gun_first" or weapon == "shotgun" else 3.4)) and dist < 7.0:
		_shoot(to, delta)
		return
	_hold("aim", false)
	_go(at, b, h, delta)


func _shoot(to: Vector3, delta: float) -> void:
	var p: Node3D = main.player
	_hold("move_forward", false)
	_hold("run", false)
	_hold("aim", true)
	if _turn(to, delta) < 0.12 and p.attack_cd <= 0.0 and p.aiming:
		_hold("fire", true)
		_tap = 3
		shots += 1


func _go(at: Vector3, b: Node3D, h: Node, delta: float) -> void:
	var p: Vector3 = main.player.global_position
	_think -= 1
	if _think <= 0 or _path.is_empty():
		_think = 8
		_plan(b, h)
		var from := _cell(p, h)
		# As near to the switch as is out of his reach; past that, wherever that is
		var goal := _cell(at, h)
		var best := from
		var best_v := -INF
		for x in range(_grid.region.position.x, _grid.region.end.x):
			for y in range(_grid.region.position.y, _grid.region.end.y):
				var c := Vector2i(x, y)
				if _grid.is_point_solid(c):
					continue
				var off := Vector2(c - goal).length() * CELL
				var him := Vector2(x * CELL + h.AT.x - b.global_position.x, y * CELL + h.AT.z - b.global_position.z).length()
				var v := -off - 4.0 * maxf(0.0, 2.9 - him) - 0.15 * Vector2(c - from).length() * CELL
				if v > best_v:
					best_v = v
					best = c
		_path = _grid.get_point_path(from, best, true) if not _grid.is_point_solid(from) else PackedVector2Array([Vector2(best) * CELL])
		if _path.size() > 1:
			_path.remove_at(0)
	var next := Vector3(_path[0].x + h.AT.x, p.y, _path[0].y + h.AT.z) if not _path.is_empty() else p
	while _path.size() > 1 and Vector2(next.x - p.x, next.z - p.z).length() < 0.35:
		_path.remove_at(0)
		next = Vector3(_path[0].x + h.AT.x, p.y, _path[0].y + h.AT.z)
	var way := (next - p) * Vector3(1, 0, 1)
	if way.length() < 0.25:
		_hold("move_forward", false)
		_turn((b.global_position - p) * Vector3(1, 0, 1), delta)
		return
	var off := _turn(way, delta)
	_hold("move_forward", off < 0.9)
	_hold("run", true)


func _cell(p: Vector3, h: Node) -> Vector2i:
	return Vector2i(roundi((p.x - h.AT.x) / CELL), roundi((p.z - h.AT.z) / CELL))


func _plan(b: Node3D, h: Node) -> void:
	if _grid == null:
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(-14, -11, 29, 23)
		_grid.cell_size = Vector2(CELL, CELL)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		var mask: int = b.collision_layer
		b.collision_layer = 0
		for x in range(-14, 15):
			for y in range(-11, 12):
				_grid.set_point_solid(Vector2i(x, y), not main._free_spot(h.AT + Vector3(x * CELL, 0.05, y * CELL)))
		b.collision_layer = mask
	for x in range(-14, 15):
		for y in range(-11, 12):
			var q: Vector3 = h.AT + Vector3(x * CELL, 0, y * CELL)
			var him := Vector2(q.x - b.global_position.x, q.z - b.global_position.z).length()
			_grid.set_point_weight_scale(Vector2i(x, y), 1.0 + (3.0 if h.wet(q, 0.1) else 0.0) + 14.0 * maxf(0.0, 2.8 - him))

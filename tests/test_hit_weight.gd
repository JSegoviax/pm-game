extends SceneTree
## Headless test: hits have weight, and the game shows who a weapon would hit.
## A swing winds up before it lands (and a blow taken first breaks it); the two people in a hit
## freeze for a moment and the camera takes a knock; one of the Kept falls over rather than
## snapping flat; a shot that misses strikes the wall; the reporter can't be hit twice inside a
## second; a mark sits over whoever the raised weapon would hit, walls block it, and with aim
## assist a tap left or right goes to the next threat.
## Run: godot --headless --path . -s tests/test_hit_weight.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

var gs
var main


func _face(who: Node3D, at: Vector3) -> void:
	var d := at - who.global_position
	who.rotation.y = atan2(-d.x, -d.z)


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate(); root.add_child(main)
	await frames(30)
	gs.settings.aim_assist = false   # (after the first frames: the game reads its settings as it starts)
	var p = main.player
	var r = main.get_node("Resident_hall")
	var others: Array = main.residents.filter(func(x) -> bool: return x != r and x.kind == "member" or x.kind == "worshipper")
	var r2 = others[0]
	var home: Vector3 = r.global_position
	# Stand them still: nobody chases anybody unless the test says so
	r.target = null
	r2.target = null
	r2.bounds = r.bounds
	r2.global_position = home + Vector3(0, 0, 30)   # out of the way for now (still in nobody's reach)
	p.global_position = home + Vector3(0, 0.05, 1.3)
	_face(p, home)
	main._update_camera(true)
	await frames(5)

	# --- a swing winds up
	gs.add_item("pipe")
	gs.equipped = "pipe"
	var hp0: int = r.hp
	var kicks0: int = main.kicks
	main._attack()
	check(r.hp == hp0, "a swing doesn't land the instant the button goes down")
	await frames(5)
	check(r.hp == hp0, "it's still winding up a moment later")
	var landed := false
	for i in 20:
		await physics_frame
		if r.hp < hp0:
			landed = true
			break
	check(landed, "then it lands (%d to %d)" % [hp0, r.hp])
	check(not r.is_physics_processing() and not p.is_physics_processing(), "the two of them freeze for a moment on the hit")
	check(main.kicks == kicks0 + 1, "and the camera takes a knock")
	await frames(12)
	check(r.is_physics_processing() and p.is_physics_processing(), "then both move again")
	await frames(20)
	var cam: Camera3D = root.get_viewport().get_camera_3d() if root.get_viewport() else null
	check(cam == null or (absf(cam.h_offset) < 0.001 and absf(cam.v_offset) < 0.001), "the camera settles back where it was")

	# --- a blow taken first breaks the swing
	await frames(40)
	p.attack_cd = 0.0
	p._mercy = 0.0
	hp0 = r.hp
	main._attack()
	await frames(2)
	p.take_hit(p.global_position + Vector3(0, 0, 1))
	await frames(30)
	check(r.hp == hp0 and gs.count_events("swing_broken") == 1, "get hit during the wind-up and the swing never lands")

	# --- the reporter can't be hit twice inside a second
	await frames(90)
	p.health = 5
	p._stagger = 0.0
	p._mercy = 0.0
	p.global_position = home + Vector3(0, 0.05, 1.3)
	p.take_hit(p.global_position + Vector3(0, 0, 1))
	check(p.health == 4, "a blow takes one piece of health")
	await frames(45)   # the 0.6 s stagger is over, the second isn't
	p.take_hit(p.global_position + Vector3(0, 0, 1))
	check(p.health == 4 and p.safe(), "a second blow inside the same second doesn't land")
	await frames(30)
	p.take_hit(p.global_position + Vector3(0, 0, 1))
	check(p.health == 3, "after the second is up, the next one does")
	await frames(90)

	# --- the Kept fall; they don't snap flat
	p.global_position = home + Vector3(0, 0.05, 1.3)
	_face(p, home)
	r.global_position = home
	r.hp = 1
	var down: bool = r.damage(3, p.global_position)
	check(down and r.is_down(), "a last blow puts him down")
	check(r._body.rotation.x > -0.5, "he's still upright the moment it lands (%.2f)" % r._body.rotation.x)
	await frames(10)
	check(r.lying() > 0.02 and r.lying() < 0.95, "a moment later he's on the way down (%.2f of the way)" % r.lying())
	await frames(60)   # going down takes up to a second (resident.gd FALLS)
	var rest := _rest(r)
	check(r.lying() > 0.99 and rest > -0.01 and rest < 0.03, "then flat on the floor, resting on it: not sunk in, not hovering (%.3f m above)" % rest)
	check(r.global_position.distance_to(home) > 0.05, "carried a little way by the blow (%.2f m)" % r.global_position.distance_to(home))
	check(not main._aim_target(3.0, 0.0) == r, "a body on the floor isn't a target")
	r2.start_dead("axe")
	rest = _rest(r2)
	check(r2.lying() > 0.99 and rest > -0.01 and rest < 0.03, "a body that was already there when the night resumed lies flat on the floor at once (%.3f m above)" % rest)

	# --- the mark, and walls
	var third: Array = main.residents.filter(func(x) -> bool: return x != r and x != r2 and x.is_target() and x.kind in ["member", "worshipper", "nurse", "sleeper"])
	var a = third[0]
	var b = third[1]
	for x in [a, b]:
		x.target = null
		x.bounds = r.bounds
		x.start_hostile()
		x.collision_layer = 1
	if a.state != a.State.STALKING: a.state = a.State.STALKING
	if b.state != b.State.STALKING: b.state = b.State.STALKING
	a._body.rotation = Vector3.ZERO; a._body.position = Vector3.ZERO
	b._body.rotation = Vector3.ZERO; b._body.position = Vector3.ZERO
	# The two bodies from above go out of the way: with a loaded revolver a body on the floor within
	# a couple of metres is something to aim at (the finishing shot), and on some nights the first
	# one fell right where the reporter turns to aim at nobody
	for x in [r, r2]:
		x.set_physics_process(false)
		x.global_position += Vector3(0, -60, 0)
	var along: Vector3 = Vector3(1, 0, 0) if r.bounds.size.x > r.bounds.size.z else Vector3(0, 0, 1)
	var side: Vector3 = Vector3(along.z, 0, -along.x)
	var mid: Vector3 = r.bounds.get_center()
	mid.y = home.y
	p.global_position = mid - along * 3.0 + Vector3(0, 0.05, 0)
	a.global_position = mid + along * 1.0 + side * 0.9
	b.global_position = mid + along * 1.0 - side * 0.9
	gs.add_item("revolver")
	gs.add_item("rounds")
	gs.load_from_bag("revolver")   # loaded, as from the rounds' Load
	gs.equipped = "revolver"
	_face(p, a.global_position)
	Input.action_press("aim")
	await frames(6)
	check(p.aiming and main.marked == a and main._aim_mark.visible, "with the gun raised, a mark sits over the one it would hit")
	var head: float = main._aim_mark.global_position.y - a.global_position.y
	check(head > 1.7 and head < 2.3, "over their head (%.2f m up)" % head)
	p.face(p.rotation.y + PI / 2)
	await frames(3)
	check(main.marked == null and not main._aim_mark.visible, "aim at nobody and there's no mark ")
	check(main._clear_line(p.global_position, a.global_position), "a clear line across the room counts")
	var far: Vector3 = main.FOYER + Vector3(0, 0, 1)
	check(not main._clear_line(p.global_position, far), "a wall in the way doesn't")

	# --- a shot that misses strikes something
	p.attack_cd = 0.0
	main._attack()
	check(main.last_miss != Vector3.INF, "a shot at nobody lands on the wall")
	check(r.bounds.grow(0.6).has_point(main.last_miss), "the wall of this room (%s)" % str(main.last_miss))
	await frames(40)
	_face(p, a.global_position)
	await frames(3)
	p.attack_cd = 0.0
	var ahp: int = a.hp
	main._attack()
	check(a.hp < ahp and not a.is_physics_processing(), "a shot that hits stops them dead for a moment")
	Input.action_release("aim")
	await frames(60)

	# --- aim assist: on by default for new settings, snaps on raising, a tap goes to the next
	check(load("res://scripts/game_state.gd").new().settings.aim_assist == true, "aim assist is on unless you turn it off")
	gs.settings.aim_assist = true
	for x in [a, b]:
		x.state = x.State.STALKING
		x._body.rotation = Vector3.ZERO
	a.global_position = mid + along * 1.0 + side * 0.9
	b.global_position = mid + along * 1.0 - side * 0.9
	p.global_position = mid - along * 3.0 + Vector3(0, 0.05, 0)
	_face(p, mid + along * 1.0 + side * 0.5)   # between them, nearer a's side
	await frames(3)
	Input.action_press("aim")
	await frames(20)
	var first: Node3D = main.marked
	check(first == a or first == b, "raising the weapon turns you onto one of them")
	var other: Node3D = b if first == a else a
	# Which way is the other one?
	var to: Vector3 = other.global_position - p.global_position
	var turn: float = angle_difference(p.rotation.y, atan2(-to.x, -to.z))
	var action := "turn_left" if turn > 0.0 else "turn_right"
	Input.action_press(action); await frames(2); Input.action_release(action)
	await frames(15)
	check(main.marked == other, "a tap toward the other one jumps to them")
	Input.action_release("aim")
	await frames(5)
	gs.settings.aim_assist = false

	gs.reset_all()
	print("\nDONE: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)


## How far the lowest point of a body is above the floor it stands or lies on.
func _rest(r: Node) -> float:
	var low := INF
	for p in r._body.posed_points():
		low = minf(low, (r._body.global_transform * p).y)
	return low - r.global_position.y

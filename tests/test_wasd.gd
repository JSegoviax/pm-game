extends SceneTree
## Headless test: regular WASD (Settings > WASD: Regular, the way it starts). W, A, S, D and the
## arrows walk the way you press on the screen, diagonals too; across a camera cut and through a
## door a key that's still held keeps its direction; Tank brings the old turning back. And a door
## only takes the button from somebody turned to it.
## Run: godot --headless --path . -s tests/test_wasd.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

var main
var p
var gs

## The screen's right and up, on the floor.
func axes(cam: Camera3D = null) -> Array:
	var c := cam if cam else root.get_viewport().get_camera_3d()
	return [flat(c.global_basis.x).normalized(), flat(-c.global_basis.z).normalized()]

## The night's own scenes hold him still now and then: reads them away first.
func free_him() -> void:
	for i in 80:
		if not main._busy and not p.frozen and not paused: return
		key(KEY_E, true); await frames(3); key(KEY_E, false); await frames(6)

func stand(yaw := 0.0) -> void:
	await free_him()
	p.global_position = main.FOYER + Vector3(0.5, 0.05, 1.2)
	p.rotation.y = yaw
	p.velocity = Vector3.ZERO
	await frames(4)

## Holds `keys` for `n` frames from the middle of the Foyer: how far, and which way.
func walk(keys: Array, n := 22) -> Vector3:
	var went := Vector3.ZERO
	for go in 4:
		await stand()
		_ax = axes()   # (the Foyer has more than one camera)
		for k in keys: key(k, true)
		await frames(8)   # time to turn round
		var from: Vector3 = p.global_position
		var held := false
		for i in n:
			await physics_frame
			held = held or main._busy or p.frozen or paused
		went = flat(p.global_position - from)
		for k in keys: key(k, false)
		await frames(3)
		if not held: break   # one of the night's scenes stopped him: walk it again
	return went

var _ax: Array = []

## `way` is on the screen: x right, y up.
func goes(keys: Array, way: Vector2, what: String) -> void:
	var w: Vector3 = await walk(keys)
	var want: Vector3 = _ax[0] * way.x + _ax[1] * way.y
	check(w.length() > 0.3 and w.normalized().dot(want.normalized()) > 0.9, "%s (%.2f m, %.2f)" % [what, w.length(), w.normalized().dot(want.normalized())])


func _initialize() -> void:
	gs = root.get_node("GameState")
	var kept: Dictionary = gs.settings.duplicate(true)
	gs.reset_all()
	gs.tutorial_seen = true
	gs.pending = "night"
	gs.force_seed = 20261228
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 1500:
		if main._started: break
		await process_frame
	await frames(40)
	p = main.player
	main.hud.pad = false
	check(gs.settings.direct_keys == true, "regular WASD is how it starts")
	main._busy = false
	p.frozen = false
	for r in main.residents:   # nobody walks into the test
		if is_instance_valid(r): r.set_physics_process(false)

	# ---- each key, and two at once
	var a := axes()
	var right: Vector3 = a[0]
	var up: Vector3 = a[1]
	await goes([KEY_W], Vector2(0, 1), "W walks up the screen")
	await goes([KEY_S], Vector2(0, -1), "S walks down it")
	await goes([KEY_A], Vector2(-1, 0), "A walks left")
	await goes([KEY_D], Vector2(1, 0), "D walks right")
	await goes([KEY_UP], Vector2(0, 1), "the up arrow is W")
	await goes([KEY_RIGHT], Vector2(1, 0), "the right arrow is D")
	await goes([KEY_W, KEY_D], Vector2(1, 1), "W and D together walk the diagonal")
	await goes([KEY_S, KEY_A], Vector2(-1, -1), "S and A too")
	var straight: Vector3 = await walk([KEY_D], 30)
	var diagonal: Vector3 = await walk([KEY_W, KEY_D], 30)
	check(absf(straight.length() - diagonal.length()) < 0.12, "a diagonal is no faster (%.2f and %.2f m)" % [straight.length(), diagonal.length()])
	var ran: Vector3 = await walk([KEY_D, KEY_SHIFT], 30)
	check(ran.length() > straight.length() * 1.3, "Shift runs (%.2f against %.2f m)" % [ran.length(), straight.length()])
	var opposite: Vector3 = await walk([KEY_A, KEY_D], 20)
	check(opposite.length() < 0.05, "A and D at once cancel out")

	# ---- S and Shift is a run toward the camera, not the 180
	await stand()
	key(KEY_S, true); await frames(12)
	key(KEY_SHIFT, true); await frames(3)
	check(not p._quick_turning and p.running, "Shift while walking down the screen runs, it doesn't spin round")
	key(KEY_SHIFT, false); key(KEY_S, false); await frames(3)

	# ---- aiming: he stands still and A and D turn the weapon
	gs.add_item("revolver")
	gs.equipped = "revolver"
	var assist = gs.settings.aim_assist
	gs.settings.aim_assist = false
	await stand()
	key(KEY_Q, true); await frames(4)
	check(p.aiming, "Q raises the weapon")
	var at: Vector3 = p.global_position
	var yaw: float = p.rotation.y
	key(KEY_D, true); await frames(20); key(KEY_D, false); await frames(2)
	check(p.rotation.y < yaw - 0.2 and flat(p.global_position - at).length() < 0.05, "D turns the aim right and he stands still (%.2f)" % (p.rotation.y - yaw))
	key(KEY_Q, false); await frames(30)
	gs.settings.aim_assist = assist
	gs.equipped = ""

	# ---- a camera cut mid-walk
	await stand()
	a = axes()
	right = a[0]
	up = a[1]
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	key(KEY_D, true); await frames(10)
	var other := Camera3D.new()
	main.add_child(other)
	other.global_transform = Transform3D(Basis(Vector3.UP, PI) * cam.global_basis, p.global_position + Vector3(0, 2, 0))
	other.make_current()
	var from: Vector3 = p.global_position
	await frames(14)
	check(root.get_viewport().get_camera_3d() == other, "the view has cut to the other side of the room")
	check(flat(p.global_position - from).normalized().dot(right) > 0.9, "D still held: he keeps going the same way")
	other.make_current()
	key(KEY_W, true); await frames(8)
	from = p.global_position
	await frames(8)
	check(flat(p.global_position - from).normalized().dot((up + right).normalized()) > 0.8, "adding W for a diagonal bends his way, it doesn't turn him about")
	key(KEY_W, false); key(KEY_D, false); await frames(3)
	var b := axes(other)
	await stand()
	other.make_current()
	key(KEY_D, true); await frames(8)
	from = p.global_position
	await frames(14)
	check(flat(p.global_position - from).normalized().dot(b[0]) > 0.9, "let go and pressed again, D is the new view's right")
	key(KEY_D, false); await frames(3)
	other.queue_free()
	main._update_camera(true)
	await frames(3)

	# ---- through a door with the key held, and the button after it
	var d: Dictionary = {}
	for x in main.door_dicts:
		if str(x.get("_from", "")) == "Foyer" and not x.has("key") and not x.has("bar") and not x.has("puzzle") and not x.has("shut"):
			d = x
	check(not d.is_empty(), "the Foyer has an open door")
	var beyond := str(d.room)
	var inward: Vector3 = d._inward
	p.global_position = Vector3(d.pos.x, p.global_position.y, d.pos.z) + inward * 1.0
	p.face(atan2(inward.x, inward.z))    # turned to it
	await frames(4)
	check(main.hud._prompt.text.contains("Open door"), "turned to the door: the prompt offers it (%s)" % main.hud._prompt.text)
	p.face(atan2(-inward.x, -inward.z))  # and away from it
	await frames(4)
	check(not main.hud._prompt.text.contains("Open door"), "turned away from it: no door on the button (%s)" % main.hud._prompt.text)
	p.face(atan2(inward.x, inward.z) + 1.2)
	await frames(4)
	check(main.hud._prompt.text.contains("Open door"), "half turned to it is enough")
	p.face(atan2(inward.x, inward.z))
	await frames(4)
	# whichever key walks him into it
	var ax := axes()
	var best := KEY_W
	var most := -2.0
	for k in [[KEY_W, ax[1]], [KEY_S, -ax[1]], [KEY_A, -ax[0]], [KEY_D, ax[0]]]:
		if (k[1] as Vector3).dot(-inward) > most:
			most = (k[1] as Vector3).dot(-inward)
			best = k[0]
	key(best, true); await frames(6)
	main._ui_cd = 0.0
	key(KEY_E, true); await frames(3); key(KEY_E, false)
	for i in 600:
		await physics_frame
		if main._room == beyond and not p.frozen and not main._busy: break
	check(main._room == beyond, "E goes through (%s)" % main._room)
	var in_way := Vector3(-sin(d.yaw), 0, -cos(d.yaw))
	from = p.global_position
	await frames(30)
	check(flat(p.global_position - from).dot(in_way) > 0.3, "the key still held walks him on into the room (%.2f m)" % flat(p.global_position - from).dot(in_way))
	key(best, false); await frames(3)

	# The playtester's case: just in, a line on the screen, E to be rid of it
	var back: Dictionary = {}
	for x in main.door_dicts:
		if str(x.room) == "Welcome Hall" and not x.has("ride"): back = x
	await main._travel(back.to, back.yaw, "Welcome Hall")
	for i in 60:
		if not main._busy and not p.frozen: break
		await physics_frame
	for i in 4:
		main._ui_cd = 0.0
		if main.hud._choice_active or paused: break
		key(KEY_E, true); await frames(3); key(KEY_E, false); await frames(12)
	await frames(60)
	check(main._room == "Welcome Hall", "E just inside the Welcome Hall doesn't send him back (%s)" % main._room)

	# ---- tank controls, picked in Settings
	gs.settings.direct_keys = false
	await stand()
	yaw = p.rotation.y
	key(KEY_D, true); await frames(20); key(KEY_D, false); await frames(2)
	check(p.rotation.y < yaw - 0.4, "Tank: D turns him in place")
	from = p.global_position
	var fwd: Vector3 = flat(-p.global_basis.z)
	key(KEY_W, true); await frames(20); key(KEY_W, false); await frames(2)
	check(flat(p.global_position - from).normalized().dot(fwd) > 0.95, "Tank: W walks the way he faces")
	yaw = p.rotation.y
	key(KEY_S, true); await frames(3); key(KEY_SHIFT, true); await frames(40); key(KEY_SHIFT, false); key(KEY_S, false); await frames(2)
	check(absf(angle_difference(p.rotation.y, yaw + PI)) < 0.15, "Tank: back and Shift is the quick turn")

	gs.settings = kept
	gs.save_settings()
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)

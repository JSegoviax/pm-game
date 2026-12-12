extends SceneTree
## Headless test: sounds with a place in the world come from that side of the screen, and dulled
## through a wall. Sounds without a place (menus, the reporter's own) stay in the middle.
## Run: godot --headless --path . -s tests/test_sound_direction.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame


func _effect(bus: String, kind) -> AudioEffect:
	var b := AudioServer.get_bus_index(bus)
	for i in AudioServer.get_bus_effect_count(b):
		if is_instance_of(AudioServer.get_bus_effect(b, i), kind):
			return AudioServer.get_bus_effect(b, i)
	return null


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	var sfx = root.get_node("Sfx")
	await process_frame

	# ---- the buses
	var all_there := true
	for far in [false, true]:
		for pan in sfx.PANS:
			var bus: String = sfx.bus_for(pan, far)
			var i := AudioServer.get_bus_index(bus)
			all_there = all_there and i != -1
			if i == -1:
				continue
			var to := str(AudioServer.get_bus_send(i))
			if bus != "SFX":
				check(to == ("SFX Far" if far else "SFX"), "%s feeds %s, so the volume setting covers it" % [bus, to])
			var p: AudioEffectPanner = _effect(bus, AudioEffectPanner)
			check((pan == 0.0 and p == null) or (p != null and is_equal_approx(p.pan, pan)), "%s sits at %.1f" % [bus, pan])
	check(all_there, "there's a bus for each of five positions, clear and dulled")
	var dull: AudioEffectLowPassFilter = _effect("SFX Far", AudioEffectLowPassFilter)
	check(dull != null and dull.cutoff_hz < 2000.0, "the far bus takes the top off the sound")
	check(str(AudioServer.get_bus_send(AudioServer.get_bus_index("SFX Far"))) == "SFX", "and feeds SFX too")
	check(sfx.bus_for(-1.0, false) == "SFX -2" and sfx.bus_for(1.0, false) == "SFX 2" and sfx.bus_for(0.1, false) == "SFX", "hard left, hard right and the middle pick the right bus")
	check(sfx.bus_for(0.45, true) == "SFX Far 1", "a dulled sound a little to the right has its own")

	# With no level up, a placed sound just plays in the middle
	sfx.play_at("groan", Vector3(50, 0, 50))
	check(sfx.last_bus == "SFX", "with no level to ask, a placed sound plays in the middle")

	# ---- in a night
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	await frames(40)
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	check(cam != null and sfx.place.is_valid(), "the night tells the sounds where things are")
	var p = main.player
	var right: Vector3 = cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var mid: Vector3 = p.global_position
	var w_mid: Dictionary = main.sound_place(mid)
	var w_left: Dictionary = main.sound_place(mid - right * 2.0)
	var w_right: Dictionary = main.sound_place(mid + right * 2.0)
	check(w_left.pan < w_mid.pan and w_mid.pan < w_right.pan, "further right on screen is further right in the ears (%.2f, %.2f, %.2f)" % [w_left.pan, w_mid.pan, w_right.pan])
	check(not w_mid.far, "something in the room is heard clear")
	sfx.play_at("groan", mid + right * 6.0)
	check(sfx.last_bus.ends_with(" 1") or sfx.last_bus.ends_with(" 2"), "a groan well to the right goes to a right-hand bus (%s)" % sfx.last_bus)
	sfx.play_at("groan", mid - right * 6.0)
	check(sfx.last_bus.ends_with("-1") or sfx.last_bus.ends_with("-2"), "one well to the left goes left (%s)" % sfx.last_bus)
	var behind_cam: Vector3 = cam.global_position + cam.global_transform.basis.z * 3.0 + cam.global_transform.basis.x * 2.0
	check(absf(main.sound_place(behind_cam).pan) == 1.0, "something behind the camera is all the way to its side")
	var elsewhere: Vector3 = mid + Vector3(60, 0, 60)
	check(main.sound_place(elsewhere).far, "something outside the room is behind a wall")
	sfx.play_at("claws", elsewhere)
	check(sfx.last_bus.begins_with("SFX Far"), "so it plays dulled (%s)" % sfx.last_bus)
	sfx.play_at("keys", mid, -6.0, 1.0, true)
	check(sfx.last_bus.begins_with("SFX Far"), "the Keeper's keys on the far side of the door are dulled even at the door (%s)" % sfx.last_bus)
	sfx.play("ui_move")
	check(sfx.last_bus == "SFX", "a menu sound stays in the middle")
	sfx.play_at("no_such_sound", mid)
	check(true, "a sound that doesn't exist is no trouble")

	# A Kept's own sounds come from where it stands
	var r = null
	for x in main.residents:
		if is_instance_valid(x) and x.can_finish():
			r = x
			break
	if r != null:
		var box: AABB = main._bounds.get(main._room, AABB())
		var inside: bool = box.has_point(r.global_position + Vector3(0, 0.5, 0))
		sfx.play_at("groan", r.global_position)
		check(sfx.last_bus.begins_with("SFX Far") == (not inside), "a Kept in %s is heard %s" % ["this room" if inside else "another room", "clear" if inside else "dulled"])

	main.queue_free()
	await frames(4)
	check(not sfx.place.is_valid(), "when the night ends, the sounds stop asking it")
	sfx.play_at("groan", Vector3.ZERO)
	check(sfx.last_bus == "SFX", "and play in the middle again")
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

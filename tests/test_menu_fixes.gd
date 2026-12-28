extends SceneTree
## Headless test: the small control and menu fixes. Holding a direction runs through a menu and
## a slider; Q aims and no longer also cancels; X (H on a keyboard) uses the best medicine
## carried; the quick turn is taught the first time something is close behind the reporter;
## the title has the compound's skyline behind it.
## Run: godot --headless --path . -s tests/test_menu_fixes.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func tap(a: String) -> void:
	Input.action_press(a); await frames(2); Input.action_release(a); await frames(2)


func _keys(action: String) -> Array:
	var out := []
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			out.append(e.physical_keycode)
	return out


func _buttons(action: String) -> Array:
	var out := []
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			out.append(e.button_index)
	return out


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.reset_all()

	# ---- the bindings
	check(KEY_Q in _keys("aim") and not (KEY_Q in _keys("cancel")), "Q raises a weapon and no longer also cancels")
	check(KEY_ESCAPE in _keys("cancel") and JOY_BUTTON_B in _buttons("cancel"), "Esc and B still cancel")
	check(JOY_BUTTON_X in _buttons("quick_heal") and KEY_H in _keys("quick_heal"), "X on a pad and H on a keyboard are the quick heal")
	for a in InputMap.get_actions():
		if str(a).begins_with("ui_") or a == "quick_heal":
			continue
		check(not (JOY_BUTTON_X in _buttons(a)), "X does nothing else (%s)" % a) if JOY_BUTTON_X in _buttons(a) else null

	# ---- the title
	gs.pending = ""
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	await frames(20)
	var hud = main.hud
	check(hud._choice_active and hud._skyline.visible, "the title has the compound's skyline behind it")

	# Holding down runs through the title's options and stops at the last one
	var n: int = hud._options.size()
	check(n >= 3 and hud._sel == 0, "the title menu is up (%d options)" % n)
	Input.action_press("move_back")
	await frames(4)
	check(hud._sel == 1, "a press moves one step")
	await frames(15)
	check(hud._sel == 1, "a short hold doesn't run away")
	await create_timer(1.6).timeout
	check(hud._sel == n - 1, "holding runs down the list and stops at the end (%d of %d)" % [hud._sel, n - 1])
	Input.action_release("move_back")
	await frames(3)
	await tap("move_back")
	check(hud._sel == 0, "a tap at the end still wraps to the top")
	await tap("move_forward")
	check(hud._sel == n - 1, "and a tap at the top wraps to the bottom")

	# A slider in Settings moves while left or right is held
	var kept_settings: Dictionary = gs.settings.duplicate(true)
	hud._sel = hud._options.find("Settings")
	hud._refresh_menu()
	await tap("interact")
	await frames(10)
	var row := -1
	for i in hud._options.size():
		if str(hud._options[i]).to_lower().contains("volume"):
			row = i
			break
	check(row >= 0 and hud.adjuster.is_valid(), "Settings has a volume slider (%s)" % str(hud._options))
	if row >= 0:
		hud._sel = row
		hud._refresh_menu()
		var start := str(hud._options[row])
		Input.action_press("turn_left")
		await frames(4)
		var one := str(hud._options[row])
		await create_timer(1.2).timeout
		Input.action_release("turn_left")
		await frames(3)
		var many := str(hud._options[row])
		check(one != start, "a press moves the slider one step (%s -> %s)" % [start, one])
		check(many != one, "holding keeps it moving (%s)" % many)
		Input.action_press("turn_right")
		await create_timer(2.5).timeout
		Input.action_release("turn_right")
		await frames(3)
	gs.settings = kept_settings
	gs.save_settings()
	main.queue_free()
	await frames(5)

	# ---- a night
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	await frames(40)
	hud = main.hud
	var p = main.player
	check(not hud._skyline.visible, "the skyline is only on the title")

	# The quick heal
	gs.inventory.clear()
	check(main.quick_heal() == "" and hud._message.text.contains("don't need"), "at full health X says you don't need it")
	p.health = 2; gs.health = 2
	check(main.quick_heal() == "" and hud._message.text.contains("Nothing"), "with nothing to use it says so")
	gs.inventory.assign(["bandages", "field_dressing", "iodine"])
	p.health = 4; gs.health = 4
	check(main.quick_heal() == "iodine" and p.health == 5, "one short: it uses the iodine, not the dressing")
	p.health = 3; gs.health = 3
	check(main.quick_heal() == "bandages" and p.health == 5, "two short: the bandages are enough")
	p.health = 1; gs.health = 1
	check(main.quick_heal() == "field_dressing" and p.health == 5, "badly hurt: the field dressing")
	check(gs.inventory.is_empty(), "each use takes the item")
	gs.inventory.assign(["iodine", "bandages"])
	p.health = 1; gs.health = 1
	check(main.quick_heal() == "bandages" and p.health == 3, "when nothing is enough it uses the most there is")
	main._ui_cd = 0.0
	p.health = 4; gs.health = 4
	await tap("quick_heal")
	check(p.health == 5 and gs.inventory.is_empty(), "the button itself does it in play")
	check(gs.events.any(func(e) -> bool: return e.type == "use" and e.get("quick", false)), "and the night's record says it was the quick heal")

	# Raising a weapon never uses a heal, even with the heal pressed while it's up
	gs.inventory.assign(["bandages"])
	gs.equipped = "pipe"
	p.health = 3; gs.health = 3
	main._ui_cd = 0.0
	Input.action_press("aim"); await frames(3)
	check(p.aiming, "a weapon is raised")
	await tap("quick_heal")
	check(p.health == 3 and gs.inventory.has("bandages"), "X while a weapon is raised uses nothing")
	Input.action_release("aim"); await frames(3)
	main._ui_cd = 0.0
	await tap("quick_heal")
	check(p.health == 5 and not gs.inventory.has("bandages"), "lowered, X heals again")
	gs.equipped = ""
	gs.inventory.clear()

	# The quick turn lesson
	gs.meta.erase("hint_quick_turn")
	var r = null
	for x in main.residents:
		if is_instance_valid(x) and x.can_finish() and x.bounds.has_point(p.global_position + Vector3(0, 0.5, 0)):
			r = x
			break
	if r == null:
		for x in main.residents:
			if is_instance_valid(x) and x.can_finish():
				r = x
				break
	check(r != null, "there's a Kept to test with")
	hud._hint_temp_t = 0.0
	main._quick_turn_lesson()
	check(not gs.meta.get("hint_quick_turn", false), "nothing behind the reporter: no lesson")
	# Put the reporter in the Kept's room, facing away from it, and turn it hostile
	var back: Vector3 = Vector3(0, 0, 1.6)
	r.state = r.State.STUNNED   # (after the reporter, but in no state to start a conversation or a lunge)
	r._timer = 5.0
	p.global_position = r.global_position + back
	p.face(0.0)
	await frames(2)
	var fwd: Vector3 = -p.global_transform.basis.z
	if fwd.dot((r.global_position - p.global_position).normalized()) > 0.0:
		p.face(PI)
		await frames(2)
	r.state = r.State.STUNNED
	main._quick_turn_lesson()
	check(not gs.meta.get("hint_quick_turn", false), "a Kept that's reeling isn't a reason to turn")
	r.state = r.State.STALKING
	main._quick_turn_lesson()
	check(not gs.meta.get("hint_quick_turn", false), "with regular WASD, S turns round: no lesson")
	gs.settings.direct_keys = false
	main._quick_turn_lesson()
	check(gs.meta.get("hint_quick_turn", false) and hud._hint_temp.contains("turn around"), "a Kept close behind teaches the quick turn (%s)" % hud._hint_temp)
	hud._hint_temp = ""
	main._quick_turn_lesson()
	check(hud._hint_temp == "", "and only once")
	gs.settings.direct_keys = true
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

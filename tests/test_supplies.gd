extends SceneTree
## Headless test: extra supplies on unlucky nights (scripts/supplies.gd). On many built nights:
##   1. the revolver is in the house, with loose rounds for it in the open house;
##   2. every stretch of the night holds enough to put down everyone in it, whichever way you go;
##   3. extras lie inside a room, off the hour keys' side of any door, and none on another item;
##   4. the keycard is still in an open lab room;
##   5. a paused night comes back with the same extras in the same places, picked-up ones gone;
##   6. nothing extra on an awake night or in the Randomizer.
## And the sum's own numbers are fought for real: how many blows put one of the Kept down.
## Run: godot --headless --path . -s tests/test_supplies.gd   (SUPPLY_NIGHTS=60 for a longer look)
var fails := 0
var gs
var main
var S

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

func build(pending := "night") -> void:
	if main != null and is_instance_valid(main):
		main.queue_free()
		await process_frame
		await process_frame
	paused = false
	gs.pending = pending
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
		r.process_mode = Node.PROCESS_MODE_DISABLED

func night(seed: int, fresh := true) -> void:
	if fresh:
		gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = seed
	await build()

func extras() -> Array:
	return gs.flags.get("supplies", [])


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	gs = root.get_node("GameState")
	S = load("res://scripts/supplies.gd")
	await process_frame
	var nights := int(OS.get_environment("SUPPLY_NIGHTS")) if OS.get_environment("SUPPLY_NIGHTS") != "" else 12
	var bad := {"gun": [], "loose": [], "short": [], "place": [], "card": []}
	var topped := 0
	var topped_seed := 0
	for k in nights:
		var seed: int = 515151 + k * 6007
		await night(seed)
		var s = S.new(main)
		var at := {}
		var loose := false
		for it in s._lying():
			at[it[0]] = it[1]
			loose = loose or (S.LOOSE_ROUNDS.has(it[0]) and (s._needs.get(it[1], ["?"]) as Array).is_empty())
		if not s._lying().any(func(it) -> bool: return it[0] == "revolver" and it[1] in ["Welcome Hall", "Dormitory"]):
			bad.gun.append(seed)
		if not loose:
			bad.loose.append(seed)
		if not s.on_the_road(at.get("key_keycard", "")) or s.part_of(at.get("key_keycard", "")) != "lab":
			bad.card.append("%d: %s" % [seed, at.get("key_keycard", "")])
		for st in S.stretches():
			var c: Dictionary = s.count(st[0], st[1])
			if c.can < c.there:
				bad.short.append("%d %s: %.1f for %d" % [seed, st, c.can, c.there])
		var ex := extras()
		if not ex.is_empty():
			topped += 1
			topped_seed = seed
		for e in ex:
			var p := Vector3(e[2], e[3], e[4])
			var near: int = main.interactables.filter(func(x) -> bool: return x.has("item") and (x.pos.call() as Vector3).distance_to(p) < 0.3).size()
			if main._room_at(p) != e[1] or not s.on_the_road(e[1]) or near != 1:
				bad.place.append("%d %s" % [seed, e])
	check(bad.gun.is_empty(), "%d nights: the revolver is in the Welcome Hall or the Dormitory %s" % [nights, bad.gun])
	check(bad.loose.is_empty(), "with loose rounds for it in the open house %s" % [bad.loose])
	check(bad.short.is_empty(), "every stretch of the night holds enough for everyone in it, both ways through %s" % [bad.short.slice(0, 4)])
	check(bad.place.is_empty(), "extras lie in open rooms, on a spot of their own %s" % [bad.place.slice(0, 4)])
	check(bad.card.is_empty(), "the Trial Keycard is in an open lab room %s" % [bad.card])
	check(topped > 0 and topped < nights, "some nights needed extras and some didn't (%d of %d)" % [topped, nights])

	# A paused night: pick one up, save, come back
	await night(topped_seed)
	var before: Array = extras().duplicate(true)
	check(not before.is_empty(), "the same seed is topped up again (%d extras)" % before.size())
	gs.flags["picked_" + str(before[0][0])] = true
	check(gs.save_game(main.player.global_position, 0.0, 5), "the night is paused at a typewriter")
	await build("continue")
	var after: Array = extras()
	check(str(after) == str(before) or JSON.stringify(after) == JSON.stringify(before), "a paused night keeps the same extras")
	var lying := func(e) -> bool:
		return main.interactables.any(func(x) -> bool: return x.has("item") and (x.pos.call() as Vector3).distance_to(Vector3(e[2], e[3], e[4])) < 0.05)
	check(not lying.call(before[0]) and before.slice(1).all(lying), "the one picked up is gone and the rest are where they were")

	# Not on the hard nights, nor in the Randomizer
	gs.reset_all()
	gs.meta.world["story_printed"] = true
	await night(topped_seed, false)
	check(main.awake() and extras().is_empty(), "no extras on a night the Kept are awake")
	var guns: int = S.new(main)._lying().filter(func(it) -> bool: return it[0] == "revolver" and it[1] in ["Welcome Hall", "Dormitory"]).size()
	check(guns == 1, "but the revolver is in the house on those too (%d)" % guns)

	# The sum's numbers, fought: a resident stood in front of the reporter
	await night(topped_seed)
	main.head_odds = 0.0
	main.keeper.process_mode = Node.PROCESS_MODE_DISABLED
	for w in ["pipe", "fire_axe", "revolver", "shotgun"]:
		var want: int = {"pipe": 2, "fire_axe": 2, "revolver": 2, "shotgun": 1}[w]
		var n: int = await blows(w)
		check(n == want, "%s: %d to put one of the Kept down, as the sum has it (%d)" % [w, n, want])
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


func blows(w: String) -> int:
	for q in main.residents:
		if is_instance_valid(q): q.global_position.y = -90.0
	main._spawn_resident({"id": "t_" + w, "kind": "member", "room": "East Hallway", "threshold": 0, "turn": ""}, main.HALL + Vector3(0, 0.05, 0), 0.0)
	var r = main.residents[-1]
	r.say_line = func(_t, _who = null): pass
	r.start_hostile()
	gs.inventory.clear(); gs.packs = []; gs.ammo = 0; gs.shells = 0
	gs.add_item(w)
	gs.equipped = w
	if w in ["revolver", "shotgun"]: gs.set_loaded(w, 6)
	var pl = main.player
	var dist := 1.4 if w in ["pipe", "fire_axe"] else 2.5
	pl.attack_cd = 0.0
	var n := 0
	for i in 600:
		paused = false
		main._busy = false
		pl.health = 5; pl._mercy = 9.0; pl._stagger = 0.0; pl.aiming = true
		pl.global_position = main.HALL + Vector3(0, 0.05, dist)
		pl.rotation.y = 0.0
		r.global_position = main.HALL + Vector3(0, r.global_position.y - main.HALL.y, 0)
		if r.is_down(): break
		if pl.attack_cd <= 0.0:
			main._attack()
			n += 1
		await physics_frame
	return n

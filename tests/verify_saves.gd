extends SceneTree
## Picks up every autosave a whole play-through made, one after another, as if the game had been
## closed at each: verify_play.gd makes them, this comes back to them.
##   godot --headless --path . --fixed-fps 20 -s tests/verify_play.gd -- --modern --keep-saves /tmp/saves
##   godot --headless --path . --fixed-fps 60 -s tests/verify_saves.gd -- /tmp/saves [every Nth]
## Exits 0 if each one comes back to the same room and spot, on its feet, with nobody on top of it.

const LOOK := 2.0   # seconds stood there once the picture is up

var gs: Node


func _initialize() -> void:
	await process_frame
	gs = root.get_node("GameState")
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0]
	var every := int(args[1]) if args.size() > 1 else 1
	var names := Array(DirAccess.get_directories_at(dir))
	names.sort()
	gs.tutorial_seen = true
	gs.settings.autosave = true
	var bad := 0
	var n := 0
	for i in range(0, names.size(), every):
		n += 1
		for f in ["save.json", "meta.json"]:
			DirAccess.copy_absolute(dir.path_join(names[i]).path_join(f), ProjectSettings.globalize_path("user://" + f))
		var wrong := await _come_back()
		print("%s %s  %s" % ["PASS" if wrong == "" else "FAIL", names[i], wrong])
		bad += int(wrong != "")
	print("SAVES %d picked up, %d wrong" % [n, bad])
	gs.settings.autosave = false
	gs.reset_all()
	quit(1 if bad > 0 or n == 0 else 0)


func _come_back() -> String:
	var save: Dictionary = gs.SAFE.read(gs.SAVE_PATH)
	gs.load_meta()
	gs.pending = "continue"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 4000:
		await physics_frame
		if main._started:
			break
	var said := []
	var at := Vector3(save.pos[0], save.pos[1], save.pos[2])
	var hunted: bool = main.hostile_here()
	if not main._started:
		said.append("never started")
	if gs.night_seed != int(save.night_seed):
		said.append("another night")
	if main._room != str(save.auto.room):
		said.append("in %s, not %s" % [main._room, save.auto.room])
	if Array(gs.inventory) != Array(save.inventory):
		said.append("other things in the case")
	var near := INF
	var who := ""
	for r in main.residents:
		if is_instance_valid(r) and r.visible and not r.is_down() and not r.is_dead() and (r.is_hostile() or r.wants_you()) and main._room_at(r.global_position) == main._room:
			var gap := Vector2(r.global_position.x - at.x, r.global_position.z - at.z).length()
			if gap < near:
				near = gap
				who = "%s, %s, %s" % [r.resident_id, r.kind, r.state_name()]
	if near < 2.0:
		said.append("%s, %.1f m off" % [who, near])
	for i in 1200:
		if not paused and not main._busy:
			break
		if main.hud.talking:   # somebody in there has something to say, as they would to anyone
			Input.action_press("interact")
			await physics_frame
			Input.action_release("interact")
		await physics_frame
	if paused or main._busy:
		said.append("held still for good (%s)" % main.hud._menu_title.text)
	var down := {}
	for k in save.flags:
		if str(k).begins_with("down_") and save.flags[k] is Dictionary and float(save.flags[k].t) > 5.0:
			down[str(k).trim_prefix("down_")] = true
	for r in main.residents:
		if is_instance_valid(r) and down.has(str(r.resident_id)) and not r.is_down():
			said.append("%s got up" % r.resident_id)
	for i in int(LOOK * 60):
		await physics_frame
	if main.player.global_position.distance_to(at) > 0.6:
		said.append("moved %.1f m" % main.player.global_position.distance_to(at))
	if not main.player.is_on_floor():
		said.append("not on the floor")
	if main.player.health < int(save.health):
		said.append("hurt at once, by %s, who was %.1f m off" % [who, near])
	if main.autosave.saves > 0:
		said.append("saved again by itself")
	main.queue_free()
	paused = false
	for i in 3:
		await physics_frame
	var out := ", ".join(said)
	if out == "" and hunted:
		print("     (hunted here: %s, %.1f m)" % [who, near])
	return out

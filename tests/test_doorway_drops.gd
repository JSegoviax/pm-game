extends SceneTree
## Headless test: what falls from someone never shuts a door. With full hands an item on the floor
## can only be swapped, so one lying in a doorway keeps the action button for good. The Keeper goes
## down just inside every door of the compound, and each door can still be used.
## Run: godot --headless --path . -s tests/test_doorway_drops.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

var gs
var main


func _initialize() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.reset_all()
	load("res://scripts/story_events.gd").muted = true
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	for i in 20: await process_frame
	main._tut_step = -1
	paused = false

	var K = main.keeper
	var shut := {"in front of him": [], "behind him": []}
	var tried := 0
	for finish: bool in [false, true]:
		gs.mode = "overturned" if finish else gs.mode
		if finish:
			gs.flags["worn_bandana"] = true
		for d in main.doors:
			var room := _room_of(d)
			if room == "":
				continue
			tried += 1
			for turn: float in [0.0, PI]:
				K.room = room
				K.global_position = Vector3(d.pos.x, main._bounds[room].position.y, d.pos.z) + d.inward * 0.7
				var floor_y: float = _floor_under(K.global_position + Vector3(0, 1.2, 0))
				K.global_position.y = floor_y if floor_y > -INF else K.global_position.y
				K.rotation.y = atan2(-d.inward.x, -d.inward.z) + turn
				K.force_update_transform()
				var at: Vector3 = K.drop_spot()
				if not _usable(d, at):
					shut["behind him" if finish else "in front of him"].append("%s to %s, %.1f m from the door" % [room, d.to_room, Vector2(d.pos.x - at.x, d.pos.z - at.z).length()])
				if not main._bounds[room].grow(0.1).has_point(at + Vector3(0, 0.5, 0)):
					shut["behind him" if finish else "in front of him"].append("%s: it falls outside the room" % room)
	check(tried > 150, "he goes down inside every door there is (%d tries)" % tried)
	for k in shut:
		check(shut[k].is_empty(), "what falls %s leaves every door usable %s" % [k, shut[k].slice(0, 8)])

	# A night paused before v0.9.67 with something already lying in a doorway: it's moved as the night is put back
	var bad := []
	for d in main.doors:
		var room := _room_of(d)
		if room == "":
			continue
		var floor_y := _floor_under(d.pos + d.inward * 0.7 + Vector3(0, 1.2, 0))
		for off: float in [-0.3, 0.2, 0.5, 0.9]:
			var lay: Vector3 = main._out_of_doorway(Vector3(d.pos.x, (floor_y if floor_y > -INF else d.pos.y) + 0.02, d.pos.z) + d.inward * off)
			if not _usable(d, lay) or main._room_at(lay) == "":
				bad.append("%s to %s, %.1f" % [room, d.to_room, off])
	check(bad.is_empty(), "a night paused with something in a doorway opens with it moved %s" % [bad.slice(0, 8)])
	var spot: Vector3 = main._bounds["Foyer"].get_center()
	spot.y = main._bounds["Foyer"].position.y + 0.05
	check(main._out_of_doorway(spot) == spot, "what lies out on the floor stays where it was left")
	var corridor: Dictionary = main.doors.filter(func(d) -> bool: return _room_of(d) == "Lab Corridor")[0]
	var at: Vector3 = corridor.pos + corridor.inward * 0.4
	gs.flags["keeper_dropped_rounds#keeper1"] = [at.x, at.y, at.z]
	main._spawn_dropped()
	var it: Dictionary = main.interactables.filter(func(i) -> bool: return str(i.get("item", "")).begins_with("rounds"))[-1]
	check(_usable(corridor, it.pos.call()), "the rounds he dropped by a Lab Corridor door come back clear of it")
	print("%d failures" % fails)
	quit(1 if fails else 0)


func _room_of(d: Dictionary) -> String:
	var p: Vector3 = d.pos + d.inward * 0.7
	for r: String in main._bounds:
		if main._bounds[r].has_point(p + Vector3(0, 0.6, 0)):
			return r
	return ""


func _floor_under(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 4, 0))
	q.exclude = [main.keeper.get_rid(), main.player.get_rid()]
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if not hit.is_empty() else -INF


## Is there somewhere to stand where the door is nearer than what fell at `item`?
func _usable(d: Dictionary, item: Vector3) -> bool:
	var across: Vector3 = d.inward.cross(Vector3.UP)
	for off: float in [0.45, 0.6, 0.8, 1.0]:
		for side: float in [0.0, -0.3, 0.3, -0.6, 0.6]:
			var p: Vector3 = d.pos + d.inward * off + across * side
			var to_door := Vector2(p.x - d.pos.x, p.z - d.pos.z).length()
			if to_door < main.DOOR_REACH and to_door < Vector2(p.x - item.x, p.z - item.z).length() - 0.05:
				return true
	return false

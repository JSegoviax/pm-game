extends SceneTree
## Headless test: nightly layouts, the lab and the crypt. Every layout each room can draw is
## framed by its cameras, keys and evidence always land where they can be reached, the lift and
## the gate work, and Father Ashgrove's conversation ends the way the evidence says.
## Run: godot --headless --path . -s tests/test_lab_and_crypt.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const VARIANTS := {
	"Foyer": 3, "East Hallway": 2, "Records Room": 2, "Welcome Hall": 2, "Chapel": 3,
	"Infirmary": 2, "Dormitory": 2,
	"Lab Corridor": 3, "Trial Ward": 3, "Monitor Room": 2, "Staff Lounge": 2,
	"Cold Storage": 2, "Ossuary": 2, "Choir Nave": 2,
}
const BELOW := ["Lab Corridor", "Trial Ward", "Monitor Room", "Staff Lounge", "Cold Storage", "Ossuary", "Choir Nave", "Ashgrove's Sanctum"]

var gs
var rec

## A fresh night on `seed`, with every room built and framed.
func night(seed: int) -> Node:
	gs.force_seed = seed
	gs.pending = "night"
	gs.meta.world["stringer_beaten"] = true   # or the keycard is on him, from the second reporter on (tests/test_stringer_fight.gd)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(5)
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
	return main

func gone(main: Node) -> void:
	main.queue_free()
	await process_frame
	await process_frame

func sees(main: Node, cam: Camera3D, p: Vector3) -> bool:
	if cam == null or cam.is_position_behind(p):
		return false
	var vp := Vector2(320, 240)
	var sp := cam.unproject_position(p)
	if sp.x < vp.x * 0.04 or sp.x > vp.x * 0.96 or sp.y < vp.y * 0.04 or sp.y > vp.y * 0.96:
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, p)
	q.exclude = [main.player.get_rid()]
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.position.distance_to(p) <= 0.35

## Share of the room's floor where the reporter is on screen, and the doors nobody can see.
func framing(main: Node, room: String) -> Array:
	var pts: Array = main._floor_points(room)
	var seen := 0
	for p in pts:
		var cam: Camera3D = main._camera_for(p)
		if cam != null and main._cam_sees(cam, p + Vector3(0, 1.0, 0)):
			seen += 1
	var hidden := []
	for d in main.doors:
		if d.hidden: continue
		var stand: Vector3 = d.pos + d.inward * 1.1 + Vector3(0, 0.05, 0)
		if not main._bounds[room].has_point(stand): continue
		var cam: Camera3D = main._camera_for(stand)
		if not (sees(main, cam, d.pos + Vector3(0, 1.3, 0) + d.inward * 0.12) or sees(main, cam, d.pos + Vector3(0, 2.6, 0) + d.inward * 0.12)):
			hidden.append(d.to_room)
	return [float(seen) / maxf(1, pts.size()), hidden]

func marker(main: Node, id: String) -> Dictionary:
	for m in main.markers:
		if m.id == id: return m
	return {}

## The interactable in `room` whose prompt starts with `text`.
func find(main: Node, room: String, text: String):
	for it in main.interactables:
		if main._bounds[room].has_point(it.pos.call()) and str(it.prompt.call()).begins_with(text):
			return it
	return null

## Uses an interactable the way the reporter would and waits for the trip.
func use(main: Node, it) -> void:
	main._busy = false
	it.action.call()
	await frames(150)

func _initialize() -> void:
	gs = root.get_node("GameState")
	rec = root.get_node("Recorder")
	gs.reset_all(); gs.tutorial_seen = true

	# 1. Every layout of every room, over as many nights as it takes to draw them all
	var want: int = VARIANTS.values().reduce(func(a, b): return a + b, 0)
	var seen := {}
	var orders := {}
	var bad_frames := []
	var bad_items := []
	var seed := 101
	var nights := 0
	var main = null
	while true:
		main = await night(seed)
		nights += 1
		orders[main._layout["slots"]] = true
		for room in VARIANTS:
			var key := "%s:%s" % [room, main._layout[room]]
			if seen.has(key): continue
			seen[key] = true
			var f: Array = framing(main, room)
			if f[0] < 0.95 or not f[1].is_empty():
				bad_frames.append("%s %d%% hidden doors %s" % [key, int(f[0] * 100), f[1]])
		if not seen.has("Ashgrove's Sanctum"):
			seen["Ashgrove's Sanctum"] = true
			var f: Array = framing(main, "Ashgrove's Sanctum")
			if f[0] < 0.95 or not f[1].is_empty():
				bad_frames.append("Sanctum %d%% hidden doors %s" % [int(f[0] * 100), f[1]])
		# Tonight's keys and evidence
		var p: Dictionary = rec.placed
		var ke := marker(main, p.get("key_east", ""))
		# The infirmary key waits in the chapel's reliquary until the hymn board is set
		if ke.is_empty() or not ke.needs.is_empty() or p.has("key_infirmary"):
			bad_items.append("seed %d upstairs keys at %s, %s" % [seed, p.get("key_east"), p.get("key_infirmary")])
		if not str(p.get("lead_batch", "")).begins_with("infirmary_"):
			bad_items.append("seed %d batch label at %s" % [seed, p.get("lead_batch")])
		var kc := marker(main, p.get("key_keycard", ""))
		if kc.is_empty() or kc.needs.has(main.LOCK_MONITOR) or kc.needs.has(main.LOCK_CRYPT) or not kc.needs.has("lab"):
			bad_items.append("seed %d keycard at %s" % [seed, p.get("key_keycard")])
		for k in gs.HourKeys.KEYS:   # the notebook says one of the open rooms: not behind an hour key's door
			for d in gs.HourKeys.KEYS[k].opens:
				if not kc.is_empty() and kc.needs.has(d.flag):
					bad_items.append("seed %d keycard behind the %s door at %s" % [seed, k, p.get("key_keycard")])
		if not str(p.get("key_crypt", "")).begins_with("monitor_desk"):
			bad_items.append("seed %d iron key at %s" % [seed, p.get("key_crypt")])
		if not str(p.get("lead_trial", "")).begins_with("ward_"):
			bad_items.append("seed %d consent form at %s" % [seed, p.get("lead_trial")])
		if not str(p.get("lead_tapes", "")).begins_with("monitor_"):
			bad_items.append("seed %d tapes at %s" % [seed, p.get("lead_tapes")])
		# Trial subjects start asleep on a gurney and stay there
		for r in main.residents:
			if r.kind != "subject": continue
			var on_one: bool = main._spots["Trial Ward"].any(func(s) -> bool: return Vector2(s[0].x, s[0].z).distance_to(Vector2(r.global_position.x, r.global_position.z)) < 0.2)
			if r.state_name() != "asleep" or not on_one:
				bad_items.append("seed %d %s %s at %s, not asleep on a gurney" % [seed, r.resident_id, r.state_name(), r.global_position.snapped(Vector3.ONE * 0.1)])
		if (seen.size() >= want + 1 and nights >= 12) or nights >= 120:
			break
		await gone(main)
		seed += 7919
	check(seen.size() == want + 1, "drew all %d room layouts in %d nights" % [want, nights])
	check(orders.size() >= 6, "the corridor doors led somewhere different on %d of %d nights" % [orders.size(), nights])
	check(bad_frames.is_empty(), "every layout keeps the reporter and its doors on screen %s" % [bad_frames])
	check(bad_items.is_empty(), "%d nights: upstairs keys reachable, keycard in the open lab, iron key on the monitor desk, forms in the ward, tapes in the monitor room, subjects asleep on gurneys %s" % [nights, bad_items.slice(0, 4)])

	# 2. Same seed, same night
	var before: String = str(main._layout)
	var placed_before: String = str(rec.placed)
	await gone(main)
	main = await night(seed)
	check(str(main._layout) == before and str(rec.placed) == placed_before, "the same seed rebuilds the same layouts and items")

	# 3. A paused night comes back the same
	gs.save_game(main.START_POS, 0.0, 6)
	await gone(main)
	gs.pending = "continue"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(5)
	for r in main.residents: r.say_line = func(_t, _who = null): pass
	check(str(main._layout) == before, "a paused night rebuilds the same layouts")

	# 4. The lift: down from the infirmary and back
	gs.remember("lift_powered")   # its fuse has a test of its own (tests/test_lift_fuse.gd)
	var lift = find(main, "Infirmary", "Ride the lift")
	check(lift != null, "the infirmary has a lift")
	if lift != null:
		await use(main, lift)
		await frames(120)   # the first ride also has a line about who got it running
		check(main._room == "Lab Corridor", "the lift goes down to the lab (%s)" % main._room)
		var up = find(main, "Lab Corridor", "Ride the lift")
		if up != null:
			await use(main, up)
		check(main._room == "Infirmary", "and back up (%s)" % main._room)

	# 5. The gate: lift the chain in cold storage, then it's a shortcut both ways
	gs.meta.world.erase("gate_open")
	var stairs_gate = find(main, "Basement Stairs", "")
	var chain = find(main, "Cold Storage", "Lift the chain off")
	check(chain != null, "cold storage has the chained gate")
	if chain != null:
		await use(main, chain)
		check(gs.world("gate_open"), "lifting the chain opens the gate for good")
		var through = find(main, "Cold Storage", "Go through the gate")
		check(through != null, "the gate is a door now")
		if through != null:
			await use(main, through)
			check(main._room == "Basement Stairs", "the gate leads to the basement stairs (%s)" % main._room)
		var back = find(main, "Basement Stairs", "Go through the gate")
		check(back != null, "the stairs side opens too")
		if back != null:
			await use(main, back)
			check(main._room == "Cold Storage", "and back to cold storage (%s)" % main._room)

	# 6. The lounge is a safe room with a telex
	check(find(main, "Staff Lounge", "Use telex") != null, "the staff lounge has a telex")
	check(main.SAFE_ROOMS.has("Staff Lounge"), "the staff lounge counts as a safe room")

	# 7. The monitor screens only run while you're in the monitor room
	main._room = "Lab Corridor"
	main._update_feeds(0.1)
	var idle: bool = main._feeds.all(func(f) -> bool: return f.vp.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	main._room = "Monitor Room"
	main._update_feeds(5.0)
	var live: bool = main._feeds.all(func(f) -> bool: return f.vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	check(main._feeds.size() == 2 and idle and live, "two monitor feeds, live only in the monitor room")

	# 8. The Observer only watches, and Father Ashgrove can't be hurt
	var obs = main.get_node_or_null("Resident_observer")
	check(obs != null, "the Observer is in the monitor room")
	gs.flags["alert"] = 2
	if obs != null:
		check(not obs.wants_you(), "the Observer won't attack, even when the compound is roused")
	var fa = main.get_node_or_null("Resident_founder")
	check(fa != null and not fa.is_target(), "Father Ashgrove is there and can't be hit")
	check(main._resident_prompt(fa) in ["Talk to the old man", "Talk to Father Ashgrove"], "he's someone you talk to (%s)" % main._resident_prompt(fa))

	# 9. What he does depends on what the office has
	var cases := [
		[[], "offer"],
		[["lead_reel"], "offer"],
		[["lead_trial"], "choir"],
		[["lead_trial", "lead_tapes"], "choir"],
		[["lead_trial", "lead_tapes", "lead_reel"], "expose"],
		[["lead_trial", "lead_tapes", "lead_founding"], "expose"],
	]
	var wrong := []
	for c in cases:
		gs.meta.sent = c[0].duplicate()
		var v: String = main._founder_verdict()
		if v != c[1]: wrong.append("%s gave %s" % [c[0], v])
	check(wrong.is_empty(), "his answer follows the evidence: offers his story, calls the choir, or gives up %s" % [wrong])
	gs.meta.sent = []
	main._call_choir()
	var choir: Array = main.residents.filter(func(r) -> bool: return r.kind == "choir")
	check(not choir.is_empty() and choir.all(func(r) -> bool: return r.wants_you()), "ringing the bell sets the choir on you (%d singers)" % choir.size())
	_finish()


func _finish() -> void:
	gs.reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails else 0)

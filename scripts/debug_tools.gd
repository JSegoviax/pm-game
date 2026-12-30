extends RefCounted
## The debug menu's newer switches (main.gd _debug_menu; Jaime, 26 Dec: "we should add a debug mode so
## that I can test easily"): nothing can hurt you, an enemy of your choice in front of you, and the
## Inverted Compound's own list: how the sword's next kills look, the bandana, the plate, the sword,
## and the way to the Observer and to the last fight. Only where the debug menu is (GameState.debug_tools).

## Name in the menu -> what to spawn. The Keeper is himself: there's one of him.
const ENEMIES := [
	["A member", {"kind": "member"}],
	["A nurse", {"kind": "nurse"}],
	["A worshipper", {"kind": "worshipper", "she": true}],
	["A man with a gold pin", {"kind": "benefactor"}],
	["A Listener", {"kind": "listener"}],
	["A Tireless", {"kind": "tireless"}],
	["One of the choir", {"kind": "choir"}],
	["The Penitent", {"kind": "penitent"}],
	["The Keeper", {"kind": "keeper"}],
]
const CUTS := [["Left to chance", ""], ["An arm", "arm"], ["A leg", "leg"], ["The head comes off", "head"], ["The head bursts", "burst"], ["Nothing comes off", "none"]]
const AHEAD := 3.2   # metres in front of you
const SANCTUM := "Ashgrove's Sanctum"

var main: Node
var _n := 0


func _init(m: Node) -> void:
	main = m


static func on_off(on: bool) -> String:
	return "ON" if on else "OFF"


## Debug > Put an enemy in front of me. True once there's one (the menu closes on it).
func pick_enemy() -> bool:
	var names := ENEMIES.map(func(e) -> String: return e[0])
	var i: int = await main.hud.choose("Put an enemy in front of me", names + ["Back"], true, "On its feet and after you, as soon as you close the menu.")
	if i < 0 or i >= ENEMIES.size():
		return false
	put_enemy(ENEMIES[i][1])
	return true


## One of the Kept `what`, awake, in front of the reporter (or as near to that as there's floor).
func put_enemy(what: Dictionary) -> Node3D:
	var at := _floor_ahead()
	var p: Node3D = main.player
	var yaw := atan2(at.x - p.global_position.x, at.z - p.global_position.z)
	GameState.log_event("debug", {"enemy": what.kind, "room": main._room})
	if what.kind == "keeper":
		return _put_keeper(at, yaw)
	_n += 1
	var c := {"id": "debug_%d" % _n, "room": main._room, "chance": 1.0, "threshold": 0, "turn": ""}
	c.merge(what)
	main._spawn_resident(c, at, yaw)
	var r: Node3D = main.residents[-1]
	if main.overturned.on():
		main.overturned.toughen(r)
	r.threshold = 0
	r.provoked = true
	r.start_hostile()
	return r


## The Keeper, here and now. If he was killed for good, that is taken back.
func _put_keeper(at: Vector3, yaw: float) -> Node3D:
	var k: Node3D = main.keeper
	if k == null:
		return null
	if k.is_dead() or k.slain():
		GameState.meta.world.erase("keeper_slain")
		for f in ["keeper_fell", "dead_keeper"]:
			GameState.flags.erase(f)
		k.finished_by = ""
		k.state = k.State.IDLE
		k._body.stand_clear()
	k.release_now(60.0)
	if k.hunt >= 0 and str(k.HUNTS[k.hunt].closes) != "":
		GameState.flags["keeper_" + str(k.HUNTS[k.hunt].closes)] = false   # a stretch that's over would send him straight off again
	k._track_room = main._room
	k._arrive_room = main._room
	k._appear(main._room, at, yaw)
	k.hp = k.max_hp()
	k.where = k.Where.HERE
	return k


func _floor_ahead() -> Vector3:
	var p: Node3D = main.player
	var fwd := -p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var room: AABB = main._bounds.get(main._room, AABB())
	for d: float in [AHEAD, 2.6, 2.0]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
			var at := p.global_position + fwd.rotated(Vector3.UP, turn) * d
			if room.grow(-0.5).has_point(at + Vector3(0, 0.5, 0)) and main._free_spot(at) and main._clear_line(p.global_position, at):
				return at + Vector3(0, 0.05, 0)
	return p.global_position + fwd * 1.2 + Vector3(0, 0.05, 0)


## Debug > The Stringer's fight: straight into Bath No. 3 with him in the water, as often as you like.
## False when tonight's compound has no Bath No. 3 (the Monitor Room was open before he came, or it isn't
## the story).
func stringer() -> bool:
	var h: Node = main.bath
	GameState.log_event("debug", {"stringer": "fight"})
	if h.room == null or h.fighting:
		return false
	h._be("below")
	h.refill()
	main.get_tree().paused = false
	main._busy = false
	main._travel(h.AT + h.ENTRY, PI / 2, h.NAME)
	return true


## Debug > The Inverted Compound. True when it has already taken you somewhere.
## Debug > Try an ending: straight to the end of any of the three, from wherever you stand. True once
## it's on its way (the menu closes on it).
func endings_menu() -> bool:
	var picks := ["The story runs: the walk out", "You write his story: the walk out", "The bell: talk to him, with the Lauds Key", "Back"]
	var i: int = await main.hud.choose("Try an ending", picks, true,
		"It counts, as if you'd got there yourself. The compound remembers it.")
	if i < 0 or i > 2 or GameState.mode == "overturned":
		return false
	await try_ending(["expose", "his_story", "morning"][i])
	return true


func try_ending(which: String) -> void:
	GameState.log_event("debug", {"ending": which})
	var walk = main.last_walk
	if str(walk.kind) != "":
		return   # already on the way out
	main.get_tree().paused = false
	main._busy = false
	GameState.remember("sanctum_open")
	var alone: bool = main.awake()   # the story ran already: nobody's at the desk, and the bell can just be rung
	if which == "morning":
		if not GameState.has_item("key_lauds"):
			GameState.add_item("key_lauds")
		if not GameState.flags.has("files"):
			GameState.flags["files"] = []
		if not walk.knows_why():
			GameState.flags.files.append("bell_tag")
	if which == "morning" and alone:
		await main._travel(walk.BELFRY_AT + Vector3(1.0, 0.05, 1.0), 0.0, walk.BELFRY)
	else:
		await main._travel(main.SANCTUM + Vector3(0, 0.05, -0.6), 0.0, SANCTUM)
	main._ui_cd = 0.3
	if which == "expose":
		walk.begin(which, main._ending_expose)
	elif which == "his_story":
		walk.begin(which, main._ending_his_story)


func inverted_menu() -> bool:
	var note := ""
	var sel := 0
	while true:
		var cut := str(GameState.debug.get("sword_cut", ""))
		var cut_name := str((CUTS.filter(func(c) -> bool: return c[1] == cut)[0] as Array)[0])
		var opts := [
			"The sword's next kills: " + cut_name,
			"Bandana: " + on_off(GameState.worn("bandana")),
			"The Keeper's Plate: " + on_off(GameState.worn("keepers_plate")),
			"Hand me Dracula's Sword",
			"Go to the Observer",
			"Go to the last fight",
			"Back"]
		var why := "What's worn works anywhere. The Observer's gift and the last fight are in there: from the story, these take you in first."
		sel = await main.hud.choose_at("The Inverted Compound", opts, true, note if note != "" else why, sel)
		note = ""
		match sel:
			0:
				var i: int = await main.hud.choose("The sword's next kills", CUTS.map(func(c) -> String: return c[0]), true, "Every kill from now on, till you change it back.")
				if i >= 0:
					GameState.debug.sword_cut = CUTS[i][1]
					GameState.log_event("debug", {"sword_cut": CUTS[i][1]})
			1:
				_toggle("bandana")
			2:
				_toggle("keepers_plate")
			3:
				note = give_sword()
			4, 5:
				await go("observer" if sel == 4 else "fight")
				return true
			_:
				return false
	return false


func _toggle(id: String) -> void:
	GameState.flags["worn_" + id] = not GameState.worn(id)
	GameState.log_event("debug", {id: GameState.worn(id)})
	main.player.dress(int(GameState.meta.reporter))


func give_sword() -> String:
	if not GameState.has_item("dracula_sword") and not GameState.add_item("dracula_sword"):
		return "Your hands are full: drop something first."
	GameState.equipped = "dracula_sword"
	GameState.log_event("debug", {"sword": "given"})
	return "Dracula's Sword is in your hand."


## Takes you to the Observer or to the last fight, turning the compound over first if it isn't.
func go(where: String) -> void:
	GameState.log_event("debug", {"inverted": where})
	main._busy = false
	main.get_tree().paused = false
	if not main.overturned.on():
		GameState.debug["then"] = where   # picked up again once the view is upright (overturned.gd)
		await main._debug_turn_over()
		return
	await arrive(where)


func arrive(where: String) -> void:
	if where == "fight":
		main.overturned.skip_to_last()
	var ob: Node3D = null
	for r in main.residents:
		if is_instance_valid(r) and r.kind == "observer":
			ob = r
	var room: String = SANCTUM if where == "fight" else "Monitor Room"
	var spots: Dictionary = main.debug_room_spots()
	if not spots.has(room):
		return
	var spot: Dictionary = spots[room]
	if where == "observer" and ob != null:
		spot.yaw = atan2(spot.pos.x - ob.global_position.x, spot.pos.z - ob.global_position.z)
	await main._travel(spot.pos, spot.yaw, room)
	main._ui_cd = 0.3

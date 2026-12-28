extends SceneTree
## Headless test: coming back up from below is clear and fair (v0.9.33).
## - R11_nothing_comes_back_up: the first time the reporter comes back up from below on a roused
##   night, Father Ashgrove says on the speakers that the doorkeeper's rule is older than his, and
##   only then is the Keeper let loose (flag keeper_loose). He waits until then.
## - The house stretch needs the reporter to have been below tonight (flag below_tonight).
## - The Roused ripple: residents who wait for Roused turn one room further per 20 s on that floor.
## - The reporter's next lead (scripts/next_lead.gd) follows the road through the compound.
## Run: godot --headless --path . -s tests/test_return_from_below.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

var NextLead   # loaded once the autoloads are up (next_lead.gd names GameState)

var gs
var main


func _night(mute: bool) -> void:
	if main:
		main.queue_free()
		await frames(3)
	load("res://scripts/story_events.gd").muted = mute
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	await frames(20)
	main._tut_step = -1
	paused = false
	# Nobody else gets in the way: this checks the Keeper, the speakers and the ripple
	for r in main.residents:
		if r != main.keeper and r.has_method("can_finish") and r.can_finish():
			r.start_dead("burned")


## Answers the speakers the way a player would, for up to n frames, until `done` holds.
func _talk_until(n: int, done: Callable) -> bool:
	for i in n:
		await physics_frame
		if done.call():
			return true
		if main.hud.talking and i % 10 == 0:
			Input.action_press("interact"); await physics_frame; Input.action_release("interact")
	return done.call()


func _lead() -> String:
	return str(NextLead.next(main).get("key", ""))


func _initialize() -> void:
	await process_frame
	gs = root.get_node("GameState")
	NextLead = load("res://scripts/next_lead.gd")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.remember("been_below")
	gs.remember("keeper_met")
	await _night(false)
	var K = main.keeper
	var story = main.story
	check(K != null and story != null, "a night with the Keeper and the story runner")
	check(not story.event("R11_nothing_comes_back_up").is_empty(), "R11_nothing_comes_back_up is in the story data")
	main.player.health = 99

	# ------------------------------------------------------------ the Keeper waits for the rule
	gs.flags["alert"] = 2
	await frames(40)
	check(K.where == K.Where.DORMANT and not gs.flags.get("keeper_loose", false),
		"roused, but the reporter hasn't been below tonight: he stays where he is")
	gs.flags["below_tonight"] = true   # as if the reporter had just come back up the lift
	await frames(10)
	check(K.where == K.Where.DORMANT, "back up from below: he doesn't come before the speakers have said why")
	var fired: bool = await _talk_until(600, func() -> bool: return story.fired_tonight("R11_nothing_comes_back_up"))
	check(fired, "the speakers give the doorkeeper's rule when the reporter comes back up")
	var loose: bool = await _talk_until(1500, func() -> bool: return gs.flags.get("keeper_loose", false))
	check(loose, "once the rule is said, he's let loose")
	check(gs.world("keeper_rule_heard"), "and the compound remembers the reporter was told")
	var coming: bool = await _talk_until(300, func() -> bool: return K.where != K.Where.DORMANT)
	check(coming and K.hunt == 0, "then his first stretch opens (%d, %d)" % [K.where, K.hunt])
	check(NextLead.keeper_key(main) == "lead.keeper.house" and NextLead.keeper_text(main).contains("below"),
		"while he hunts, the notebook says where and what loses him (%s)" % NextLead.keeper_text(main))

	# ------------------------------------------------------------ put down, he's done for the stretch (RE3)
	K.eta = 0.1
	var here: bool = await _talk_until(120, func() -> bool: return K.where == K.Where.HERE)
	check(here, "he comes into the room")
	K.state = K.State.STALKING
	K.damage(999, main.player.global_position)
	await frames(2)
	check(K.is_down(), "and goes down on one knee")
	var p_at: Vector3 = main.player.global_position
	K._player_moved(main._room, p_at, "East Hallway", main.HALL, 0.0)
	check(K.hunt == -1 and K.where == K.Where.DORMANT and gs.flags.get("keeper_beaten_house", false),
		"leave while he's down and he doesn't follow: the house stretch is over")
	await frames(30)
	check(K.where == K.Where.DORMANT and NextLead.keeper_key(main) == "", "he stays gone, and the notebook stops warning")

	# ------------------------------------------------------------ every typewriter room is safe
	var safe: Array = main.safe_rooms()
	check(safe.has("Records Room") and safe.has("Staff Lounge"), "the Records Room and the Staff Lounge are safe")
	var typed := 0
	for e in main.interactables:
		if e.action is Callable and (e.action as Callable).get_method() == "_save_prompt":
			typed += 1
			var r: String = main._room_at((e.pos as Callable).call())
			check(main.is_safe_room(r), "the typewriter room %s is a safe room" % r)
	print("  typewriters found: %d, safe rooms: %s" % [typed, ", ".join(safe)])
	check(not main.is_safe_room("Foyer") and not main.is_safe_room(""), "the Foyer isn't")
	var extra: Array = safe.filter(func(r) -> bool: return not r in main.SAFE_ROOMS)
	if not extra.is_empty():
		K.release_now(0.1)
		await frames(5)
		K._player_moved("Foyer", main.player.global_position, str(extra[0]), main.player.global_position, 0.0)
		check(K.where == K.Where.WAITING, "he won't follow into %s" % extra[0])
	else:
		print("SKIP no random typewriter room tonight")
	check(story.line("ashgrove.below.first").contains("You know his law"), "a reporter who's been told before hears the short line (%s)" % story.line("ashgrove.below.first"))

	# ------------------------------------------------------------ the ripple
	main._start_ripple("Infirmary")
	var hops: Dictionary = gs.flags.get("ripple_hops", {})
	check(hops.get("Infirmary", -1) == 0 and int(hops.get("Foyer", 0)) >= 2,
		"the ripple counts doors from where the compound woke (Foyer %s)" % str(hops.get("Foyer")))
	check(int(hops.get("Lab Corridor", 0)) >= 1, "and reaches the lab through the lift (%s)" % str(hops.get("Lab Corridor")))
	check(main.ripple_reached("Infirmary"), "the room that woke it turns at once")
	check(not main.ripple_reached("Foyer"), "rooms further off haven't heard yet")
	gs.flags["ripple_above"] = int(hops.get("Foyer", 0)) * main.RIPPLE_STEP
	check(main.ripple_reached("Foyer"), "they turn once it has had time to reach them")
	check(not main.ripple_reached("Lab Corridor"), "time spent above doesn't wake the rooms below")
	check(main.is_below("Trial Ward") and main.is_below("Staff Lounge") and not main.is_below("Chapel"),
		"which rooms count as below")
	# A resident who waits for Roused, in a room the ripple hasn't reached
	main._start_ripple("Infirmary")
	var far = null
	for r in main.residents:
		if is_instance_valid(r) and r != K and r.threshold == 2 and not r.provoked and r.home_room != "" \
				and int(hops.get(r.home_room, 3)) >= 1:
			far = r
			break
	if far != null:
		check(not far.wants_you(), "a resident a room away doesn't turn yet (%s)" % far.home_room)
		var k: String = "ripple_below" if main.is_below(far.home_room) else "ripple_above"
		gs.flags[k] = 10.0 * main.RIPPLE_STEP
		check(far.wants_you(), "and turns once the ripple reaches their room")
	else:
		print("SKIP no resident waiting for Roused tonight")
	main.player.health = 5

	# ------------------------------------------------------------ what the seals and the rings are for
	for sid in ["seal_word", "seal_blood", "seal_bone"]:
		check(str(gs.ITEMS[sid].desc).contains("Sanctum door") and str(gs.ITEMS[sid].desc).contains("Choir Nave"),
			"the %s says it's for the Sanctum door in the Choir Nave" % sid)
	check(str(gs.ITEMS["ring_silas"].desc).contains("tall clock in the Welcome Hall"), "the gold ring points to the tall clock")
	check(str(gs.ITEMS["ring_ada"].desc).contains("tall clock"), "and so does the small one")

	# ------------------------------------------------------------ the next lead
	gs.reset_all()
	gs.tutorial_seen = true
	await _night(true)
	var road := []
	var want := [
		["lead.next.hymns", "Chapel", func(): gs.remember("hymns_set")],
		["lead.next.reliquary", "Chapel", func(): gs.inventory.append("key_infirmary")],
		["lead.next.infirmary_door", "Chapel", func(): gs.remember("door_infirmary_open")],
		["lead.next.records_key", "East Hallway", func(): gs.inventory.append("key_east")],
		["lead.next.records_door", "Records Room", func(): gs.inventory.erase("key_east"); gs.remember("door_records_open")],
		["lead.next.fuse", "Basement Stairs", func(): gs.inventory.append("lift_fuse")],
		["lead.next.fuse_in", "Infirmary", func(): gs.inventory.erase("lift_fuse"); gs.remember("lift_powered")],
		["lead.next.lift", "Infirmary", func(): gs.flags["below_tonight"] = true],
		["lead.next.forms", "Trial Ward", func(): gs.leads.append("lead_trial")],
		["lead.next.keycard", "Lab Corridor", func(): gs.inventory.append("key_keycard")],
		["lead.next.tapes", "Monitor Room", func(): gs.leads.append("lead_tapes")],
		["lead.next.iron_key", "Monitor Room", func(): gs.inventory.append("key_crypt")],
		["lead.next.who", "Ossuary", func(): gs.leads.append("lead_founding")],
		["lead.next.seal_word", "Welcome Hall", func(): gs.remember("seal_word_set")],
	]
	for w in want:
		var l: Dictionary = NextLead.next(main)
		road.append(str(l.get("key", "")))
		check(l.get("key", "") == w[0] and l.get("room", "") == w[1], "next lead: %s in the %s (%s, %s)" % [w[0], w[1], l.get("key"), l.get("room")])
		check(NextLead.text(main) != "", "with words to read (%s)" % NextLead.text(main))
		w[2].call()
	check(_lead() in ["lead.next.seal_blood", "lead.next.seal_bone"], "the seals left are below (%s)" % _lead())
	gs.remember("seal_blood_set")
	gs.remember("seal_bone_set")
	check(_lead() == "lead.next.send_above" and NextLead.next(main).room == "Records Room",
		"upstairs with unsent evidence: send it from the Records Room first (%s)" % _lead())
	gs.send_leads()
	check(_lead() == "lead.next.sanctum_door", "then the Sanctum door (%s)" % _lead())
	gs.remember("sanctum_open")
	check(_lead() == "lead.next.ashgrove", "then him (%s)" % _lead())
	var plain: String = NextLead.text(main)
	gs.inventory.append("key_lauds")
	var with_key: String = NextLead.text(main)
	gs.meta["files"] = ["bell_tag"]
	var told: String = NextLead.text(main)
	check(not plain.contains("Lauds") and with_key.contains("Chapel") and told.contains("his daughter"),
		"with the Lauds Key the notebook says what it opens, and once you know why, to tell him")
	gs.inventory.erase("key_lauds")
	gs.mode = "long_night"
	check(NextLead.next(main).is_empty(), "no lead on a Long Night")
	check(NextLead.keeper_key(main) == "" or main.keeper.hunt >= 0, "no Keeper line while he isn't hunting")
	gs.mode = "story"
	gs.leads.clear()
	print("  road: ", ", ".join(road))

	load("res://scripts/story_events.gd").muted = false
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)

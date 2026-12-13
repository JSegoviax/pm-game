extends SceneTree
## Headless test: Jaime's answers to the story spec's decisions (12 Dec 2026).
## Run: godot --headless --path . -s tests/test_decisions.gd
##
##   Clara's last letter stays unspoken: the founder has no line for it, and the letter is still
##   slit open.
##   The last reporter's evidence: a reporter who goes missing is the one in Cold Storage the next
##   night, and putting them down gives back everything they carried. What doesn't fit is left on
##   the floor beside them. It happens once a night.
##   Lenore at the wellhead (L08_her_water): the Well Shaft is in the Crypt every night, with her chair, her
##   shoes and the cups. Leaning over the rim, a child is heard humming, then glimpsed in the water.
##   The tonic: a full heal that costs the reporter their name. X never takes it; the item screen
##   asks once before it's drunk; the reporter is a number from then on.
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const Regions := preload("res://scripts/regions.gd")

var gs


func night(seed: int, reporter_before: int, history: Array, extra := {}) -> Node:
	gs.reset_all()
	gs.tutorial_seen = true
	for k in extra:
		gs.meta[k] = extra[k]
	gs.meta.reporter = reporter_before
	gs.meta.history = history
	gs.save_meta()   # the night reads the compound's memory back from disk as it starts
	gs.force_seed = seed
	gs.pending = "night"
	paused = false
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3000:
		await physics_frame
		if main._started: break
	return main


func said(text: String) -> bool:
	return gs.events.any(func(e) -> bool: return e.type == "message" and str(e.get("text", "")).contains(text))


func end(main: Node) -> void:
	main.queue_free()
	await frames(4)


func _initialize() -> void:
	gs = root.get_node("GameState")

	# ---- Clara's letter: unspoken
	var lines: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/lines.json")).lines
	check(not lines.any(func(l) -> bool: return str(l.id).begins_with("ashgrove.sanctum")), "the founder has no line for Clara's letter")
	check(not lines.any(func(l) -> bool: return str(l.text).contains("I only opened it")), "no line admits he opened it")
	var letters: String = load("res://scripts/lore.gd").FILES.clara_letters.text
	check(letters.contains("slit the last one open"), "the letters still show the last one slit open")

	# ---- the wellhead is in the Crypt every night
	var tpls: Array = []
	for f in ["rooms_crypt"]:
		tpls.append_array(load("res://scripts/%s.gd" % f).TEMPLATES)
	var every := true
	for seed in 300:
		var r := RandomNumberGenerator.new()
		r.seed = seed
		var p: Dictionary = Regions.plan(r, tpls, "crypt")
		if not p.rooms.any(func(x) -> bool: return str(x.tpl.id) == "well_shaft"):
			every = false
			print("  no wellhead on seed %d" % seed)
			break
	check(every, "the Well Shaft is planned in the Crypt on 300 seeds out of 300")

	# ---- the last reporter: what goes missing with them is recorded
	gs.reset_all()
	gs.meta.reporter = 3
	gs.inventory.assign(["revolver", "bandages"])
	gs.ammo = 5
	gs.leads.assign(["lead_ledger"])
	gs.end_night("caught in Chapel")
	var lc: Dictionary = gs.meta.get("last_carried", {})
	check(int(lc.get("reporter", 0)) == 3 and (lc.leads as Array).has("lead_ledger") and (lc.stacks as Array).size() == 3,
		"a reporter caught keeps what they carried, for the next night: %s" % str(lc))
	gs.meta.reporter = 4
	gs.end_night("saw the dawn")
	check(not gs.meta.has("last_carried"), "a reporter who gets out leaves nothing in Cold Storage")

	# ---- the next night: put them down and take it all back
	var hist := [{"reporter": 1, "rooms": ["Foyer", "Cold Storage"], "sent": [], "lost": [], "cause": "caught in Cold Storage"}]
	var lc1 := {"reporter": 1, "leads": ["lead_ledger"],
		"stacks": [{"id": "revolver"}, {"id": "rounds", "n": 6}, {"id": "bandages"}, {"id": "fire_axe", "wear": 3}]}
	var main = await night(4242, 1, hist, {"last_carried": lc1})
	var former = null
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == "former":
			former = r
	check(former != null, "with things on them, the last reporter is always in Cold Storage")
	check(gs.last_carried_waiting(), "with things on them, they're waiting")
	# Fill all but two slots, so some of it has to stay on the floor
	gs.inventory.assign(["pipe", "letter_opener"])
	while gs.inventory.size() < gs.MAX_SLOTS - 2:
		gs.inventory.append("iodine")
	gs.ammo = 0
	var before_drop: int = gs.dropped.size()
	if former != null:
		main._on_finished(former)   # what happens when they're put down for good
	check(gs.leads.has("lead_ledger"), "the evidence they never sent is the reporter's again")
	check(gs.inventory.has("revolver") and gs.inventory.has("rounds"), "the revolver and its rounds come back: %s" % str(gs.inventory))
	check(gs.ammo == 6, "all six rounds (%d)" % gs.ammo)
	check(gs.dropped.size() - before_drop == 2, "the two that don't fit are left on the floor (%d)" % (gs.dropped.size() - before_drop))
	for i in 60 * 6:
		await physics_frame
		if said("never let go"):
			break
	var name1: String = gs.reporter_name(1)
	check(said(name1 + " never let go of any of it."), "the reporter hears whose things they are")
	check(said("Your hands are full. You leave the"), "and what's left on the floor")
	var n_got: int = gs.leads.size()
	gs.recover_last_carried()
	check(gs.leads.size() == n_got and not gs.last_carried_waiting(), "it happens once a night")
	await end(main)

	# ---- the wellhead: heard, then glimpsed
	main = await night(777, 2, [])
	check(main.random_rooms.has("Well Shaft"), "the Well Shaft is in tonight's Crypt")
	var wells: Array = main.get_tree().get_nodes_in_group("wellhead")
	check(wells.size() == 1, "the wellhead's water is marked (%d)" % wells.size())
	var heard := false
	var glimpsed := false
	if wells.size() == 1:
		var w: Node3D = wells[0]
		main.player.global_position = w.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.2)
		main._room = "Well Shaft"
		for i in 60 * 14:
			await physics_frame
			if said("a little girl is humming"):
				heard = true
			if gs.events.any(func(e) -> bool: return e.type == "glimpsed"):
				glimpsed = true
			if heard and glimpsed and said("small and pale"):
				break
	check(heard, "leaning over the rim, a child is heard humming far down")
	check(glimpsed and said("Something small and pale turns over in the black water"), "then something is glimpsed in the water, and is gone")
	await frames(90)
	var left: bool = main.get_tree().get_nodes_in_group("wellhead").all(func(w) -> bool: return w.get_child_count() == 0)
	check(left, "nothing is left in the water afterwards")
	# Once a reporter
	var n_glimpses: int = gs.events.filter(func(e) -> bool: return e.type == "glimpsed").size()
	main.player.global_position += Vector3(0, 0, 3.0)
	await frames(10)
	main.player.global_position -= Vector3(0, 0, 3.0)
	await frames(60 * 8)
	check(gs.events.filter(func(e) -> bool: return e.type == "glimpsed").size() == n_glimpses, "once a reporter")

	# ---- the tonic
	var tonic: Dictionary = gs.ITEMS.tonic
	check(tonic.kind == "heal" and tonic.get("costs_name", false), "the tonic is a heal that costs a name")
	gs.inventory.assign(["bandages", "tonic"])
	main.player.health = 1
	gs.health = 1
	var used: String = main.quick_heal()
	check(used == "bandages", "X takes the bandages, never the tonic (%s)" % used)
	main.player.health = 1
	gs.health = 1
	gs.inventory.assign(["tonic"])
	check(main.quick_heal() == "" and gs.inventory.has("tonic"), "with only the tonic, X takes nothing")
	var name2: String = gs.reporter_name()
	var inv = main.inventory_ui
	inv.open()
	inv._sel = 0
	inv._use()
	check(gs.inventory.has("tonic") and main.player.health == 1, "the first Use only reads the label")
	inv._use()
	check(not gs.inventory.has("tonic") and main.player.health == main.player.MAX_HEALTH, "the second drinks it: every hurt is gone")
	check(gs.reporter_name() == "Number 3", "the reporter is a number now (%s)" % gs.reporter_name())
	check(gs.reporter_name(2) != "Number 2" and name2 != "Number 3", "earlier reporters keep their names")
	check(gs.events.any(func(e) -> bool: return e.type == "tonic" and str(e.get("name", "")) == name2), "the name given up is logged")
	inv.visible = false
	paused = false
	await end(main)
	# Placed in the Lab on some nights, every awake night
	var placed := 0
	for seed in [11, 12, 13, 14, 15, 16]:
		main = await night(seed, 0, [])
		if root.get_node("Recorder").placed.has("tonic"):
			placed += 1
		await end(main)
	check(placed >= 1 and placed <= 6, "the tonic is in the Lab on some nights (%d of 6)" % placed)

	print("RESULT: %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)

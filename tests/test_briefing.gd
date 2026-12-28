extends SceneTree
## Headless test: the briefing and the reactive lines (story spec, package 5).
## Run: godot --headless --path . -s tests/test_briefing.gd
##
##   X01  the evidence board: what the true ending still needs, in the reporter's papers, under
##        the press pass, and on the "Before you left" screen. It agrees with the founder's verdict.
##   X02  the post-mortem names the reporter and lists what they had on them.
##   The seed lines (27 of the 28) are in the line table, and the reactive ones are said when they should
##   be: the members (a clock, hurt, Uneasy, running), Brother Ames (reporter two, three on, the
##   ledger, turning after the Records Room), Sister Kell with her key, the benefactor, the
##   founder's silence on Clara's letter, and Y01_my_gate, his line when the chain comes off the gate.
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

## The spec's 28 seed lines, as written there (placeholders as the table fills them), less the
## founder's line on Clara's letter: Jaime chose to leave it unspoken (12 Dec). The founder's
## lines are in his own voice since Dec 19 (Jaime: the old wording didn't sound like a man of a
## hundred who leads a church), so his four are as rewritten, with the same facts.
## Two say it is never morning in there since Dec 22 (Jaime: it's always 11:52).
const SEED := [
	"Have you had your cup? There's plenty.",
	"You'll stay until morning. It hasn't come yet.",
	"Mind the stair. It's the same stair as yesterday.",
	"We don't wind them. You'll get used to the quiet.",
	"Father says we may talk to you. Isn't that nice.",
	"You look tired. It's the drive. Sit, if you like.",
	"You've been in the files. He'll want to hear what you thought.",
	"Walk, please.",
	"Another from the Courier. The last one signed the book too.",
	"I've stopped putting the pen away.",
	"You've read our accounts. They balance. They always balance.",
	"You've opened the files. He'll have heard that.",
	"You're not on the rota.",
	"That's mine. I'll want it back before the next cup.",
	"I gave a great deal for my seat. I'd keep yours near the door.",
	"wrote a clean hand and went no further than the {last_room}. You may go further. I should like you to.",
	"You have found the forms. Paper, child. Ink upon paper. Come down, and look upon the hand that signed them.",
	"Someone has lifted the chain from my gate. Let it stand open. A house ought to keep a way back up",
	"You have been talking with Thirteen. Let her be. She is very nearly ready, and you will tire her.",
	"RECEIVED. FIRST COPY OUT OF THAT PLACE SINCE 1964. KEEP TYPING. F.D.",
	"RECEIVED LEDGER. FOLLOW THE MONEY DOWNSTAIRS. F.D.",
	"GOT LESS THAN THIS OUT. GO FURTHER. F.D.",
	"RECEIVED FORMS. LEGAL SAYS WE NEED THE MAN HIMSELF ON RECORD. F.D.",
	"RECEIVED. WHAT YOU HAVE NOT SENT DOES NOT EXIST. F.D.",
	"Thirteen. Yes, Father.",
	"June. Yes. June Hadley. Carrow, nineteen sixty-one. Write that down. Please write it down.",
	"You came back. It's a different coat. It's always a different coat.",
]

var gs


func night(seed: int, reporter_before: int, history: Array, sent := [], dispatches := []) -> Node:
	gs.reset_all()
	gs.tutorial_seen = true
	gs.meta.reporter = reporter_before
	gs.meta.history = history
	gs.meta.sent = sent
	gs.meta.dispatches = dispatches
	gs.force_seed = seed
	gs.pending = "night"
	paused = false
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		await physics_frame
		if main._started: break
	return main


func said(text: String) -> bool:
	return gs.events.any(func(e) -> bool: return e.type == "message" and str(e.get("text", "")).contains(text))


## The resident with this id, or null.
func resident(main, id: String) -> Node:
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == id:
			return r
	return null


func _initialize() -> void:
	gs = root.get_node("GameState")

	# ---- the table: the seed lines, and every line passes the validator
	var all_text := []
	for l in JSON.parse_string(FileAccess.get_file_as_string("res://data/story/lines.json")).lines:
		all_text.append(str(l.text))
	var missing := SEED.filter(func(t) -> bool: return not all_text.any(func(x) -> bool: return str(x).contains(t)))
	check(missing.is_empty(), "the line table holds the 27 seed lines still wanted %s" % str(missing))

	# ---- reporter one: the board is in the papers and comes up after the press pass
	var main = await night(5150, 0, [])
	var s = main.story
	check(s.validate().is_empty(), "the story data passes the validator %s" % str(s.validate()))
	check(main.lore.folder().has("evidence_board"), "a reporter arrives with the evidence board in their papers")
	var board: String = main.lore.text("evidence_board")
	check(board.count("NOT YET") == 3 and board.contains("Don't go down to him with less"),
		"with nothing sent, the board shows all three missing and F.D.'s warning:\n%s" % board)
	var shown := false
	for i in 60 * 40:
		await physics_frame
		if main.hud.talking and i % 6 == 0:
			Input.action_press("interact"); await physics_frame; Input.action_release("interact")
		if said("The board at the office:"):
			shown = true
			break
	check(shown, "after the press pass and the editor's note, the board comes up without stopping the night")
	check(said("Consent forms, not yet. Trial tapes, not yet. Who he is, not yet."), "it says what's missing in a line")

	# The board and the founder's verdict agree, whatever reached the office
	var agree := true
	var leads := ["lead_trial", "lead_tapes", "lead_reel", "lead_founding", "lead_congregation"]
	for mask in 32:
		gs.meta.sent = []
		for k in leads.size():
			if mask & (1 << k):
				gs.meta.sent.append(leads[k])
		var all_in: bool = s.board_in() == 3
		if all_in != (main._founder_verdict() == "expose"):
			agree = false
			print("  disagree: ", gs.meta.sent)
	check(agree, "the board shows all three in exactly when the founder can't use the story")
	gs.meta.sent = ["lead_trial"]
	check(main.lore.text("evidence_board").contains("Half a trial is a libel suit"), "part of the trial: the board warns that half is not enough")
	gs.meta.sent = ["lead_trial", "lead_tapes", "lead_founding"]
	check(main.lore.text("evidence_board").count("IN") >= 3 and main.lore.text("evidence_board").contains("get the man himself on the record"),
		"all three in: the board sends the reporter down")
	gs.meta.sent = []

	# ---- the reactive lines
	var bene = load("res://scripts/resident.gd").new()
	bene.resident_id = "benefactor"
	bene.kind = "benefactor"
	check(s.react(bene, "talk").contains("I'd keep yours near the door"), "the benefactor's line")
	bene.free()
	var hall = resident(main, "hall")
	check(hall != null, "Brother Ames keeps the East Hallway")
	check(s.speaker_of(hall) == "ames", "the hallway member is Ames to the line table")
	var own: String = s.react(hall, "talk")
	check(own == "", "reporter one, nothing sent: Ames says his own lines (reporter %d, sent %s, got %s)" % [int(gs.meta.get("reporter", 1)), str(gs.meta.sent), own])
	# A member: hurt, by a clock
	var fake = load("res://scripts/resident.gd").new()
	fake.resident_id = "wander_x"
	fake.kind = "member"
	main.player.health = main.player.MAX_HEALTH - 2
	check(s.react(fake, "notice").contains("You look tired"), "a calm member notices the reporter is hurt")
	main.player.health = main.player.MAX_HEALTH
	var clocks: Array = get_nodes_in_group("wall_clock")
	check(clocks.size() >= 8, "the wall clocks are marked (%d)" % clocks.size())
	var c: Node3D = clocks[0]
	var room := ""
	for r in main._bounds:
		if (main._bounds[r] as AABB).grow(0.3).has_point(c.global_position):
			room = r
	main.player.global_position = Vector3(c.global_position.x, 0.05, c.global_position.z) + (main._bounds[room] as AABB).get_center().direction_to(c.global_position) * -1.5
	main._room = room
	check(s.holds({"near_clock": true}) and s.react(fake, "notice").contains("We don't wind them"),
		"by a clock (%s), a calm member says they don't wind them" % room)
	main.player.global_position = (main._bounds[room] as AABB).get_center() + Vector3(0, 0, 40)
	check(not s.holds({"near_clock": true}), "away from the clocks, no clock line")
	# Uneasy: the files, and running
	main.eggs.stringer.skip()
	main._rouse(1, "test")
	check(gs.alert() >= 1, "the compound is Uneasy")
	check(s.react(fake, "notice").contains("You've been in the files"), "Uneasy: a member mentions the files")
	main.player.running = true
	check(s.react(fake, "notice") == "\"Walk, please.\"", "Uneasy and running: \"Walk, please.\"")
	main.player.running = false
	# Ames turning after the Records Room
	gs.events.append({"type": "room", "room": "Records Room"})
	check(hall._turn_words().contains("You've opened the files"), "after the Records Room, Ames says so as he turns")
	hall.turn_line = ""
	check(hall._turn_words() == "", "an event that blanked his turn line (R06) keeps it blank")
	# Kell and her key
	var kell = load("res://scripts/resident.gd").new()
	kell.resident_id = "kell"
	kell.kind = "nurse"
	check(s.react(kell, "talk") == "", "Kell: no key, no line")
	gs.inventory.append("key_infirmary")
	check(s.react(kell, "talk").contains("That's mine"), "Kell sees her key on the reporter")
	gs.inventory.erase("key_infirmary")
	kell.free()
	fake.free()
	# Talking: the reactive line comes after the reporter's opener
	var heard := []
	hall.say_line = func(t: String, _who = null) -> void: heard.append(t)
	gs.meta.sent = ["lead_ledger"]
	hall.state = hall.State.IDLE
	hall.held_until = 0.0
	hall.engage(true)
	await frames(3)
	# First talk: the reporter's question, Ames's answer, then the ledger line in the parting's place
	check(heard.size() >= 3 and str(heard[2]).contains("They balance"),
		"the office has the ledger: Ames answers with it, after the reporter speaks %s" % str(heard))
	gs.meta.sent = []
	# Clara's last letter stays unspoken: no founder line for it, even once it has gone home
	gs.meta.files = ["clara_letters"]
	check(s.line("ashgrove.sanctum") == "", "the founder never speaks of Clara's letter")
	gs.meta.files = []
	# June's lines wait for package 6
	gs.flags["june_called_name"] = true
	check(s.line("june").contains("June Hadley"), "June's line for her name is in the table, for package 6")
	gs.flags.erase("june_called_name")
	# Y01_my_gate: the chain comes off from the Cold Storage side
	main._room = "Cold Storage"
	main.story._last_fired_at = -1000.0
	main._use_door(main.GATE_LOCK.duplicate())
	var heard_gate := false
	for i in 60 * 60:   # it waits its turn behind the events the test set off above (R04, R03)
		await physics_frame
		if main.hud.talking and i % 6 == 0:
			Input.action_press("interact"); await physics_frame; Input.action_release("interact")
		if said("Someone has lifted the chain from my gate"):
			heard_gate = true
			break
	check(gs.world("gate_open") and heard_gate and s.fired_ever("Y01_my_gate"),
		"Y01_my_gate: lifting the chain, then the founder on the speakers")
	main.queue_free()
	await frames(3)

	# ---- reporter two: Ames, the board on the briefing screen
	var main2 = await night(5151, 1, [{"reporter": 1, "rooms": ["Foyer"], "cause": "caught", "time": 300.0, "sent": ["Consent form"]}],
		["lead_trial"], [{"reporter": 1, "header": "", "lines": ["CONSENT FORMS SIGNED BY TRIAL SUBJECTS"]}])
	var screen := ""
	for i in 60 * 12:
		await physics_frame
		if main2.hud._choice_active:
			screen = main2.hud._menu_sub.text
			Input.action_press("interact"); await physics_frame; await physics_frame; Input.action_release("interact")
			break
	check(screen.contains("The board at the office:") and screen.contains("Consent forms, in."),
		"reporter two's briefing screen shows the board:\n%s" % screen)
	var s2 = main2.story
	var hall2 = resident(main2, "hall")
	check(hall2 != null and s2.react(hall2, "talk").contains("The last one signed the book too"), "reporter two: Ames remembers the last one")
	gs.meta.reporter = 3
	check(s2.react(hall2, "talk").begins_with("\"Number 3."), "reporter three: Ames says the number")
	gs.meta.reporter = 2

	# ---- X02: the post-mortem names them and lists what they had on them
	gs.inventory.clear()
	gs.inventory.append("key_infirmary")
	gs.leads.append("lead_ledger")
	var summary: Dictionary = gs.end_night("caught in the Chapel")
	var pm: String = main2._post_mortem_text(summary)
	check(pm.begins_with(gs.reporter_name(2)), "the post-mortem names the reporter")
	check(pm.contains("On them when they went missing: Infirmary Key."), "and lists what they had on them:\n%s" % pm)
	check(pm.contains("Donation ledger"), "the leads they never sent are still listed as lost")
	main2.queue_free()
	await frames(3)

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

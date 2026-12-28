extends SceneTree
## Headless test: the residents' talk lines (chat.<speaker>.<part>.* in data/story/lines.json).
## Run: godot --headless --path . -s tests/test_talk_lines.gd
##
## Jaime on the Deck (v0.9.25): "the dialog for the cultist, it's pretty repetitive". Every member
## said the same three lines, every time, all over the compound. Now:
##   - the first talk is a question and an answer from a pool, often with a parting line
##   - talking again gives one short line, never the same twice in a row
##   - nobody repeats a line anyone said tonight until the whole pool has been heard
##   - the lines depend on the room and region, the alert, and the reporter's number
##   - the same seed says the same things in the same order
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

var gs


func night(seed: int, reporter_before := 0) -> Node:
	gs.reset_all()
	gs.tutorial_seen = true
	gs.meta.reporter = reporter_before
	gs.force_seed = seed
	gs.pending = "night"
	paused = false
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		await physics_frame
		if main._started: break
	return main


func done(main) -> void:
	main.queue_free()
	await physics_frame
	await physics_frame


## A resident to talk to, standing in `room`, who isn't in the world (the runner only reads it).
func fake(kind: String, id: String, room: String, she := false) -> Node:
	var r = load("res://scripts/resident.gd").new()
	r.kind = kind
	r.resident_id = id
	r.home_room = room
	r.she = she
	return r


## Talks to `r` as the reporter would: the lines, and one more conversation on the count.
func talk(s, r) -> PackedStringArray:
	var said: PackedStringArray = s.chat(r, "talk")
	r.talks += 1
	return said


## What six members say, one after another, on a fresh night.
func seq(s) -> Array:
	var out := []
	for i in 6:
		var m = fake("member", "seed_%d" % i, "East Hallway")
		out.append_array(talk(s, m))
		out.append_array(talk(s, m))
		m.free()
	return out


func ids_in(s, sp: String, part: String, ctx := {}) -> Array:
	return s.chat_pool(sp, part, ctx).map(func(l) -> String: return str(l.id))


func _initialize() -> void:
	gs = root.get_node("GameState")
	var main = await night(5150)
	var s = main.story
	check(s.validate().is_empty(), "the story data passes the validator %s" % str(s.validate()))
	var seq_a := seq(s)

	# ---- in the game: talking to Ames shows the reporter's question, then his answer
	var hall = null
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == "hall":
			hall = r
	check(hall != null and hall.home_room == "East Hallway", "Ames knows his room")
	hall.held_until = -1.0
	main.player.global_position = hall.global_position + Vector3(0, 0, 1.6)
	var said_before: int = gs.events.size()
	main._resident_action(hall)
	var lines_shown := []
	for i in 60 * 10:
		await physics_frame
		if main.hud.talking and i % 6 == 0:
			lines_shown.append(main.hud._message.text)
			Input.action_press("interact"); await physics_frame; Input.action_release("interact")
		if not main.hud.talking and hall.state != hall.State.TALKING and i > 30:
			break
	check(lines_shown.size() >= 2 and str(lines_shown[0]).begins_with("\""),
		"talking to Ames in the game shows the reporter's question, then his answer: %s" % str(lines_shown))
	check(hall.talks == 1, "he counts the conversation")
	check(gs.events.slice(said_before).any(func(e) -> bool: return e.type == "talk"), "the talk goes in the play log")

	# ---- the table
	var table: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/lines.json")).lines
	var chat_lines := table.filter(func(l) -> bool: return str(l.id).begins_with("chat."))
	check(chat_lines.size() >= 150, "the residents have a wide set of talk lines (%d)" % chat_lines.size())
	for sp in s.CHAT_SPEAKERS:
		var firsts := chat_lines.filter(func(l) -> bool: return str(l.id).begins_with("chat.%s.first." % sp)).size()
		var agains := chat_lines.filter(func(l) -> bool: return str(l.id).begins_with("chat.%s.again." % sp)).size()
		check(firsts >= 2 and agains >= 2, "%s has first talks (%d) and talks after (%d)" % [sp, firsts, agains])
	# Every line reads cleanly once the pronouns are in, for a man and a woman
	var him = fake("member", "wander_he", "East Hallway")
	var her = fake("member", "wander_she", "East Hallway", true)
	var left := []
	for l in chat_lines:
		for t in [str(l.text), str(l.get("ask", ""))]:
			if him.words(s._fill(t)).contains("{") or her.words(s._fill(t)).contains("{"):
				left.append(l.id)
	check(left.is_empty(), "no line leaves a {placeholder} unfilled %s" % str(left))
	check(her.words("{He} keeps smiling. {He} hasn't blinked once.") == "She keeps smiling. She hasn't blinked once.",
		"a woman's lines say she")
	var long_ := chat_lines.filter(func(l) -> bool: return str(l.text).length() > 110 or str(l.get("ask", "")).length() > 110)
	check(long_.is_empty(), "every line fits the bottom of the screen in two rows %s" % str(long_.map(func(l): return l.id)))

	# ---- Brother Ames: a question and an answer, then never the same words twice running
	var ames = fake("member", "hall", "East Hallway")
	var first := talk(s, ames)
	check(first.size() >= 2 and first[0].begins_with("You: \""), "the first talk opens with the reporter's question: %s" % str(first))
	var ames_firsts := ids_in(s, "ames", "first", {"room": "East Hallway"}).map(func(id): return s.lines.filter(func(l): return l.id == id)[0].text)
	check(ames_firsts.has(first[1]), "and Ames answers it from his own lines")
	var seen := []
	var repeats := 0
	var back_to_back := 0
	var last := ""
	hall.carrying = false   # with R02's tray in his hands he leaves out the lines about his book
	for i in 24:
		var again := talk(s, hall)
		if i == 0:
			check(again.size() == 1, "talking again is one short line")
		var t := again[0] if again.size() > 0 else ""
		if t == last:
			back_to_back += 1
		if seen.has(t) and seen.size() < ids_in(s, "ames", "again", {"room": "East Hallway"}).size():
			repeats += 1
		seen.append(t)
		last = t
	check(back_to_back == 0, "24 talks with Ames: never the same line twice in a row")
	check(repeats == 0, "and nothing comes back until he has said every line he has")

	# ---- members all over the house don't share one script
	var heard := {}
	var dup := 0
	for i in 8:
		var m = fake("member", "wander_%d" % i, "East Hallway", i % 2 == 1)
		var said := talk(s, m)
		var answer := said[1] if said.size() > 1 else ""
		if answer == "" or heard.has(answer):
			dup += 1
		heard[answer] = true
		m.free()
	ames.free()
	check(dup == 0, "eight members in a row each answer with something different")

	# ---- where they are changes what they say
	var grounds := ""
	var lab := ""
	var crypt := ""
	for name_ in main.random_rooms:
		match str(main.random_rooms[name_].region):
			"grounds": grounds = name_
			"lab": lab = name_
			"crypt": crypt = name_
	check(s.region_of("East Hallway") == "residence" and s.region_of("Trial Ward") == "lab" and s.region_of("Ossuary") == "crypt",
		"the story rooms know their region")
	if grounds != "":
		check(s.region_of(grounds) == "grounds", "a random room knows its region (%s)" % grounds)
		var g := ids_in(s, "member", "first", {"room": grounds})
		check(g.has("chat.member.first.raking") and not g.has("chat.member.first.red_lamps"),
			"out in the grounds a member talks about the grounds, not the red lamps")
	check(ids_in(s, "member", "first", {"room": "East Hallway"}).has("chat.member.first.red_lamps"), "in the house, the red lamps")
	check(ids_in(s, "nurse", "first", {"room": "Trial Ward"}).has("chat.nurse.first.pryce"), "a nurse in the lab talks about Dr. Pryce")
	check(not ids_in(s, "nurse", "first", {"room": "Infirmary"}).has("chat.nurse.first.pryce"), "the Infirmary's nurse doesn't")
	check(ids_in(s, "worshipper", "first", {"room": "Ossuary"}).has("chat.worshipper.first.first_eight"), "a worshipper in the crypt talks about the first eight")
	check(ids_in(s, "worshipper", "first", {"room": "Chapel"}).has("chat.worshipper.first.hymns"), "the Chapel's worshipper talks about the hymn board")
	check(ids_in(s, "member", "first", {"room": "Kitchen"}).has("chat.member.first.kitchen"), "a member in the kitchen talks about the soup")
	# Sister Kell has her own lines and the nurses' too
	var kell_first := ids_in(s, "kell", "first", {"room": "Chapel"})
	check(kell_first.has("chat.kell.first.kell") and kell_first.has("chat.nurse.first.patient"), "Sister Kell has her own lines and the nurses'")

	# ---- the night changes what they say
	check(not ids_in(s, "member", "first").has("chat.member.first.walk_back"), "while Calm, no Uneasy lines")
	check(not ids_in(s, "member", "first").has("chat.member.first.before"), "reporter one: nobody mentions the last reporter")
	gs.inventory.append("revolver")
	check(ids_in(s, "member", "first").has("chat.member.first.revolver"), "carrying the revolver, a member tells you to put it away")
	gs.inventory.erase("revolver")
	main.eggs.stringer.skip()
	main._rouse(1, "test")
	check(ids_in(s, "member", "first").has("chat.member.first.walk_back"), "Uneasy: a member says they'll walk you back")
	check(not ids_in(s, "member", "first").has("chat.member.first.revolver"), "the calm revolver line waits for a calm night")

	# ---- speaking first: a line, and often what you see them do
	var n = fake("member", "wander_notice", "East Hallway")
	var noticed := 0
	var with_tell := 0
	for i in 20:
		var said: PackedStringArray = s.chat(n, "notice")
		if said.size() >= 1:
			noticed += 1
		if said.size() == 2:
			with_tell += 1
	check(noticed == 20 and with_tell > 0 and with_tell < 20, "a member who speaks first says a line, sometimes with a tell (%d of 20)" % with_tell)
	n.free()
	# The choir only sings: no question first
	var ch = fake("choir", "choir_x", "Choir Nave", true)
	var sung := talk(s, ch)
	check(sung.size() >= 1 and not sung[0].begins_with("\"Excuse"), "the choir sings, nobody asks them anything: %s" % str(sung))
	ch.free()
	# Kinds without talk lines say their own (the observer, the reporter before you)
	var obs = fake("observer", "observer", "Monitor Room")
	check(s.chat(obs, "talk").is_empty(), "the Observer keeps his own lines")
	obs.free()
	him.free()
	her.free()

	await done(main)

	# ---- the same seed says the same things
	main = await night(5150)
	s = main.story
	var seq_b := seq(s)
	check(seq_a.size() >= 12 and seq_a == seq_b, "the same night says the same lines in the same order")
	await done(main)

	await later_reporters()

	print("\n%s: %d failure(s)" % ["OK" if fails == 0 else "FAILED", fails])
	quit(1 if fails else 0)


## The line pass (story spec, package 10): the later reporters hear new lines, the residents have
## something to say about everything the office holds, and nobody says any of it twice in a night.
func later_reporters() -> void:
	var main = await night(6201)
	var s = main.story
	var leads: Array = gs.LEADS.keys()
	check(leads.size() >= 15, "%d kinds of evidence" % leads.size())
	for id in leads:
		var it := {"office_has": id}
		check(s.lines.any(func(l) -> bool: return str(l.id).begins_with("talk.member.") and l.get("when", {}) == it), "a member has something to say about %s" % gs.item_name(id))
		check(s.lines.any(func(l) -> bool: return str(l.id).begins_with("telex.reply.") and l.get("when", {}) == {"dispatch_has": id}), "  and Frank wires back about it")
	# A welcome over the speakers, a word at his desk and Brother Ames's line, new for every reporter
	for key in ["ashgrove.speakers.guest", "talk.ames", "ashgrove.desk", "intro.newsroom.short.others"]:
		var heard := {}
		for n in range(4, 11):
			gs.meta.reporter = n
			heard[s.line(key)] = true
		check(heard.size() == 7 and not heard.has(""), "%s: reporters four to ten each hear a new one" % key)
	# One long night with everything in the office: nobody repeats a reactive line, and nobody says more than two
	gs.meta.reporter = 7
	gs.meta["sent"] = leads.duplicate()
	var said := {}
	var twice := []
	var kinds := ["member", "member", "member", "nurse", "worshipper", "benefactor", "member", "member", "nurse", "worshipper"]
	var reacts: Array = s.lines.filter(func(l) -> bool: return str(l.id).begins_with("talk.")).map(func(l) -> String: return s._fill(str(l.text), {}))
	var most := 0
	for i in kinds.size():
		var r = fake(kinds[i], "late_%d" % i, "Chapel")
		var mine := 0
		for k in 5:
			for l in talk(s, r):
				if l in reacts:
					mine += 1
					if said.has(l):
						twice.append(l)
					said[l] = true
		most = maxi(most, mine)
		r.free()
	check(twice.is_empty(), "nobody repeats what somebody else said about it: %s" % [twice])
	check(said.size() >= 14 and most <= 2, "ten residents say %d different things about it, two each at most (%d)" % [said.size(), most])
	await done(main)

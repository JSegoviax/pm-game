extends SceneTree
## The first reporter has no colleagues before them (Jaime, Dec 26: "I'm the first one the courier
## sent"). Walter Penn went up in 1964 and is part of the story; nobody else has been. So nothing
## Number 1 can hear or read may speak of reporters sent before them, and Father Ashgrove can only
## have read what they sent themselves.
## - what he says he has read was really sent, by whoever he says sent it, for a first and a later
##   reporter, whether anything went home or not;
## - every line in the line table that speaks of an earlier reporter waits for the second one;
## - every other string that does is on the list below, with why Number 1 never sees it;
## - every file and room find, as Number 1 reads it, has none.
## Run: godot --headless --path . -s tests/test_first_reporter.gd

## Words that speak of a reporter sent before this one (in lower case).
const EARLIER := ["colleague", "the last one in", "the last one signed", "the last one asked", "the last one sat", "the last one wrote",
	"the last one came", "the last one went", "the last one never", "the last reporter", "reporter before you", "reporters before you",
	"another from the courier", "another one with a notebook", "read the others", "reporters' numbers",
	"our reporters one after", "reporters one after another", "our stringer", "courier badge", "came through here before you",
	"got this running before you", "never once failed", "we've sent", "of us has the courier sent", "signed the book before me",
	"found us again", "kept your place", "different coat", "with the coats", "reporters have gone in", "atlas city courier. the photograph"]
## Blanks that are filled with the reporter before.
const EARLIER_BLANKS := ["{n_prev}", "{prev_name}", "{prev_surname_caps}", "{last_room}"]
## Lines with no condition of their own, played only by code that waits for the second reporter.
const LINES_OK := {
	"former.recovered": "the turned reporter in Cold Storage, from reporter two",
	"june.named.again": "only in a compound where June was named by a reporter before",
	"intro.newsroom.short.gone": "the short intro, from reporter two",
	"intro.gate.short.welcome.place": "the short intro, from reporter two",
	"intro.gate.short.welcome.again": "the short intro, from reporter two",
}
## Strings in the scripts that may say it: [part of the words, why Number 1 never sees them].
const STRINGS_OK := [
	["The last reporter's notebook", "a file from the second reporter on (when: fresh_later)"],
	["we let the last one in too", "the front desk log; Number 1's own words are in its 'first'"],
	["only reporters' numbers", "the trunk's label; Number 1's own words are in its 'first'"],
	["ATLAS CITY COURIER. The photograph", "the bone pit; Number 1's own words are in its 'first'"],
	["still clipped to the pocket. ATLAS CITY COURIER.", "the words the bone pit's 'first' swaps out"],
	["we've sent. The", "the assignment sheet's line about the lost, from the second reporter"],
	["The reporter before you", "who left the notebook in Cold Storage, from the second reporter"],
	["The last reporter never came back.", "'Before you left', from the second reporter"],
	["reporters have gone in. None came back.", "'Before you left', from the second reporter"],
	["Someone got this running before you", "a lock opened on an earlier night, from the second reporter"],
	["Someone came through here before you", "a lock opened on an earlier night, from the second reporter"],
	["The Courier has never once failed", "main._founder_next_one, from the second reporter"],
	["sent home by the reporters before you", "main.credits_closing, from the second reporter"],
	["reporters one after another", "main.expose_story, from the second reporter"],
	["colleague", "main.founder_opening, from the second reporter"],
]

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1


func speaks_of_earlier(t: String) -> String:
	var low := t.to_lower()
	for p in EARLIER:
		if low.contains(p):
			return p
	return ""


## Every string in the game's scripts: [where, words].
func strings() -> Array:
	var out := []
	var rx := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd"):
			continue
		var n := 0
		for line in FileAccess.get_file_as_string("res://scripts/" + f).split("\n"):
			n += 1
			if line.strip_edges().begins_with("#"):
				continue
			for m in rx.search_all(line):
				out.append(["%s:%d" % [f, n], m.get_string(1)])
	return out


## A compound where reporter `n` meets Father Ashgrove, after `before` sent something (or not) and
## they did (or not).
func night(gs, n: int, before: bool, mine: bool) -> void:
	gs.reset_all()
	gs.meta.reporter = n
	gs.events = []
	gs.meta.dispatches = []
	gs.meta.files = []
	if before:
		gs.meta.dispatches.append({"reporter": n - 1, "header": "", "lines": ["TONIC BOTTLED HERE IN TWO GRADES STOP"], "ids": ["lead_batch"]})
		gs.meta.sent.append("lead_batch")
	if mine:
		gs.leads.assign(["lead_founding"])
		gs.send_leads()


func _initialize() -> void:
	var gs = root.get_node("GameState")
	load("res://scripts/story_events.gd").muted = true
	gs.reset_all()
	gs.force_seed = 41
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame

	# ---- what Father Ashgrove says he has read
	night(gs, 1, false, true)
	var t: String = main.founder_opening()
	check(t.contains("Number 1. Sit down, child. I have read everything you have sent back for publishing") and t.contains("I cannot wait for the story to run"),
		"Number 1, who sent something: he has read it, and can't wait for the story to run")
	check(t.contains("FELLOWSHIP FOUNDED 1931 BY FATHER SILAS ASHGROVE STOP") and t.contains("one of your lines"), "and recites one of their own lines")
	check(speaks_of_earlier(t) == "", "and no colleagues")
	night(gs, 1, false, false)
	t = main.founder_opening()
	check(t.contains("Not one line of yours") and t.contains("I cannot wait for the story to run") and not t.contains("I have read") and not t.contains("recites") and speaks_of_earlier(t) == "",
		"Number 1, who sent nothing: he has read nothing, and still can't wait")
	gs.meta.files = ["desk_log"]
	gs.log_event("files_sent", {"ids": ["desk_log"]})
	t = main.founder_opening()
	check(t.contains("I have read everything you have sent") and not t.contains("recites"), "Number 1, who sent only copies of the files: he has read those")
	night(gs, 2, true, false)
	t = main.founder_opening()
	check(t.contains("I have read every word your colleague sent home.\"") and t.contains("TONIC BOTTLED HERE"), "Number 2: he has read their one colleague, and recites them")
	night(gs, 3, true, true)
	t = main.founder_opening()
	check(t.contains("every word your colleagues sent home, and every word of yours"), "Number 3, who sent something too: he has read them all")
	night(gs, 3, false, true)
	t = main.founder_opening()
	check(t.contains("Your colleagues sent nothing home. You have, and I have read every word of it.") and t.contains("FELLOWSHIP FOUNDED"), "Number 3, the first to get anything out: he says so")
	night(gs, 3, false, false)
	t = main.founder_opening()
	check(t.contains("Your colleagues sent nothing home. Nor have you") and not t.contains("I have read") and not t.contains("recites"), "Number 3, and nobody has sent a word: he has read nothing")

	# He can recite any telegram: the longest still shows whole, on the Deck and on a 4:3 screen
	var longest := ""
	for id in gs.LEADS:
		if str(gs.LEADS[id].words).length() > longest.length():
			longest = str(gs.LEADS[id].words)
	for n in [1, 3]:
		night(gs, n, n > 1, true)
		gs.meta.dispatches[-1].lines = [longest + " STOP"]
		for scr in [Vector2(426, 266), Vector2(320, 240)]:
			check(main.hud.page_fits("Father Silas Ashgrove", main.founder_opening(), ["Go on"], scr), "his greeting to Number %d fits a %dx%d screen" % [n, scr.x, scr.y])

	# ---- what comes after him
	gs.meta.reporter = 1
	for w in [["the next one", main._founder_next_one()], ["the story that runs", main.expose_story(1)], ["the credits", main.credits_closing()]]:
		check(speaks_of_earlier(w[1]) == "", "%s, for Number 1: no reporters before them" % w[0])
	gs.meta.reporter = 4
	check(main._founder_next_one().contains("never once failed") and main.expose_story(4).contains("reporters one after another") and main.credits_closing().contains("reporters before you"),
		"and for a later reporter there are")

	# ---- the line table
	var bad := []
	var n_lines := 0
	for l in JSON.parse_string(FileAccess.get_file_as_string("res://data/story/lines.json")).lines:
		var words := str(l.get("text", "")) + " " + str(l.get("ask", ""))
		var why := speaks_of_earlier(words)
		for b in EARLIER_BLANKS:
			if words.contains(b):
				why = b
		if why == "":
			continue
		n_lines += 1
		var when: Dictionary = l.get("when", {})
		if int(when.get("reporter_at_least", 0)) < 2 and int(when.get("reporter_is", 0)) < 2 and not LINES_OK.has(str(l.id)):
			bad.append("%s (%s)" % [l.id, why])
	check(n_lines >= 10, "the lines about earlier reporters are found (%d)" % n_lines)
	check(bad.is_empty(), "every line about an earlier reporter waits for the second one (\"reporter_at_least\": 2) %s" % str(bad))

	# ---- every other string
	bad = []
	for w in strings():
		var why := speaks_of_earlier(w[1])
		if why != "" and not STRINGS_OK.any(func(o) -> bool: return str(w[1]).contains(o[0])):
			bad.append("%s (%s)" % [w[0], why])
	check(bad.is_empty(), "no other string speaks of an earlier reporter to Number 1 %s" % str(bad))

	# ---- the files and the rooms, as Number 1 reads them
	gs.reset_all()
	gs.meta.reporter = 1
	bad = []
	var lore = main.lore
	for id in lore.all_files():
		var f: Dictionary = lore.info(id)
		if str(f.get("when", "")).ends_with("later"):
			continue
		if f.has("first"):
			check(str(f.text).contains(str(f.first[0])), "%s: the words its 'first' swaps are in it" % id)
		var why := speaks_of_earlier(lore.text(id))
		if why != "":
			bad.append("%s (%s)" % [id, why])
	check(bad.is_empty(), "no file Number 1 can read speaks of an earlier reporter %s" % str(bad))
	bad = []
	var finds = main.finds
	for id in finds.FINDS:
		var all := "\n".join(finds.FINDS[id].pages)
		if finds.FINDS[id].has("first"):
			check(all.contains(str(finds.FINDS[id].first[0])), "%s: the words its 'first' swaps are in it" % id)
		var why := speaks_of_earlier(finds.text(id, all))
		if why != "":
			bad.append("%s (%s)" % [id, why])
	check(bad.is_empty(), "no room find does either %s" % str(bad))
	check(lore.text("desk_log").contains("the man from the Gazette"), "the front desk log names the man from the Gazette to Number 1")
	gs.meta.reporter = 2
	check(lore.text("desk_log").contains("we let the last one in too"), "and the last one to Number 2")

	gs.reset_all()
	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)

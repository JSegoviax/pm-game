extends SceneTree
## Headless test: reporter names (story spec, work package 3).
## Run: godot --headless --path . -s tests/test_names.gd
##
## Every reporter gets a name from the name table (data/story/names.json), keeps it, and never
## shares it. The Courier uses the name: the press pass, the assignment, the post-mortem, the
## credits, the true ending's byline, the roll and the gate book. The Fellowship only ever says
## the number: no Fellowship line, in the line table or in the scripts, contains a reporter's name.
var fails := 0
var gs
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

## Functions allowed to say a reporter's name: the Courier's papers, the press pass, the
## post-mortem and credits, the roll and the gate book (the reporters sign it), and the plumbing.
const NAME_OK := {
	"game_state.gd": ["new_night", "reporter_name", "lost_names", "end_night",
		"drink_tonic", "recover_last_carried"],   # the press pass after the tonic; the turned reporter's things
	"main.gd": ["_night_intro_text", "_notebook_text", "_who", "front_page_byline", "_post_mortem_text", "_post_mortem_pages", "_on_player_died",
		"_long_night_dawn", "_ending_expose", "_ending_his_story"],
	"endings.gd": ["reporter_lines"],
	"last_walk.gd": ["_morning_over", "post_mortem"],   # Lenore's post-mortem, which the Courier files
	"inventory_ui.gd": ["_refresh"],
	"voices.gd": ["name_of"],   # over the reporter's own lines
	"lore.gd": ["text", "_last_by", "_notebook", "_gate", "_roll"],
	"easter_eggs.gd": ["filed_page", "_open_satchel"],
	"story_events.gd": ["_fill"],
	"overturned.gd": ["_ending"],   # the Courier's front page and the post-mortem of the upside-down ending
}
## Who speaks for the Fellowship in the scripts: these never name a reporter.
const FELLOWSHIP := {
	"main.gd": ["_observer_lines", "_founder_talk"],
	"lore.gd": ["_observer"],
}
const NAME_CALLS := ["reporter_name(", "_who(", "front_page_byline(", "lost_names("]   # lore's {name} is checked on its own


func _initialize() -> void:
	gs = root.get_node("GameState")
	gs.reset_all()
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/names.json"))

	# ---- the table: a name for every reporter, kept, never shared
	var names := []
	for n in range(1, 31):
		names.append(gs.reporter_name(n))
	check(names.all(func(x) -> bool: return str(x).split(" ").size() == 2), "every reporter gets a first name and a surname: %s" % [names.slice(0, 5)])
	var surnames := names.map(func(x) -> String: return str(x).split(" ")[1])
	check(_unique(names) == 30 and _unique(surnames) == 30, "thirty reporters, thirty names, no surname twice")
	check(names.all(func(x) -> bool: return table.last.has(str(x).split(" ")[1])), "every name comes from the name table")
	check(gs.reporter_name(4) == names[3] and gs.meta.names.has("4"), "a reporter keeps their name")
	var CM = load("res://scripts/character_model.gd")
	var bearded := range(1, 31).filter(func(n) -> bool: return CM.reporter_look(n).facial_hair != "none")
	check(bearded.all(func(n) -> bool: return table.men.has(gs.reporter_name(n).split(" ")[0])), "a bearded face gets a man's name (%d of 30)" % bearded.size())
	gs.save_meta()
	var kept: Dictionary = gs.meta.names.duplicate()
	gs.load_meta()
	check(gs.meta.names == kept, "names are kept with the compound's memory")
	gs.meta.names = {}
	gs._names_table = {}
	check(gs.reporter_name(7) == names[6], "the same number gives the same name, whatever order they're asked in")
	gs.reset_all()
	check(gs.reporter_name(0) == "" and gs.reporter_name(1) != "", "nobody is reporter 0")

	# ---- no surname in the table belongs to anyone else in the game
	var game_text := _game_text()
	var clashes := (table.last as Array).filter(func(s) -> bool: return RegEx.create_from_string("\\b%s\\b" % s).search(game_text) != null)
	check(clashes.is_empty(), "no surname in the table is a character's: %s" % [clashes])

	# ---- the Fellowship says numbers: the line table
	var story = load("res://scripts/story_events.gd").new()
	root.add_child(story)
	await frames(2)
	check(story.validate().is_empty(), "the line table passes the validator")
	var probe: Array = story.check_data([], [
		{"id": "probe.ashgrove", "speaker": "ashgrove", "text": "Welcome, {name}."},
		{"id": "probe.member", "speaker": "member", "text": "Mr" + "." + " " + str(table.last[0]) + ", your cup."},
		{"id": "probe.editor", "speaker": "editor", "text": "{name}, come back."},
	])
	var joined := "\n".join(probe)
	check(joined.contains("probe.ashgrove gives the reporter's name"), "the validator stops Ashgrove saying {name}")
	check(joined.contains("probe.member has member say a reporter's name"), "the validator stops a resident saying a name outright")
	check(not joined.contains("probe.editor"), "the editor may use the name")
	for l in story.lines:
		var sp := str(l.get("speaker", ""))
		if not sp in story.COURIER_SPEAKERS:
			check(not str(l.text).contains("{name}"), "line %s (%s) says the number, not the name" % [l.id, sp])
	story.queue_free()

	# ---- the Fellowship says numbers: the scripts
	var misplaced := []
	var fellowship_named := []
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd"):
			continue
		var funcs := _functions(FileAccess.get_file_as_string("res://scripts/" + f))
		for fn in funcs:
			var body: String = funcs[fn]
			var calls: bool = NAME_CALLS.any(func(c) -> bool: return body.contains(c)) and fn != "_all_table_names"
			if calls and not _allowed(f, fn):
				misplaced.append("%s %s" % [f, fn])
			if FELLOWSHIP.has(f) and fn in FELLOWSHIP[f] and calls:
				fellowship_named.append("%s %s" % [f, fn])
	check(misplaced.is_empty(), "only the Courier's papers ask for a reporter's name: %s" % [misplaced])
	check(fellowship_named.is_empty(), "the Observer and the Founder never name a reporter: %s" % [fellowship_named])
	var lore_src := FileAccess.get_file_as_string("res://scripts/lore.gd")
	var LORE = load("res://scripts/lore.gd")
	var named_files := (LORE.FILES as Dictionary).keys().filter(func(k) -> bool: return str(LORE.FILES[k].get("text", "")).contains("{name}"))
	check(named_files.all(func(k) -> bool: return str(LORE.FILES[k].get("by", "")).contains("city editor")), "only the editor's papers fill in {name}: %s" % [named_files])
	check(lore_src.contains("Number %d got as far as"), "the Observer still counts by number")

	# ---- in a real night: reporter 3, after two the compound kept
	gs.reset_all(); gs.tutorial_seen = true
	gs.meta.reporter = 2
	gs.meta.history = [
		{"reporter": 1, "time": 252.0, "cause": "caught in Chapel", "rooms": ["Foyer", "Chapel"]},
		{"reporter": 2, "time": 400.0, "cause": "kept by Father Ashgrove", "rooms": ["Foyer"]},
	]
	gs.force_seed = 4242
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 600:
		if main._started: break
		await process_frame
	await frames(5)
	var me: String = gs.reporter_name()
	var lost := [gs.reporter_name(1), gs.reporter_name(2)]
	check(int(gs.meta.reporter) == 3 and me != "" and not me in lost, "tonight's reporter has a name of their own (%s)" % me)
	var intro: String = main._night_intro_text()
	check(intro.contains("PRESS") and intro.contains(me) and not intro.contains("#"), "the press pass carries the name: %s" % intro.replace("\n", " / "))
	var lore = main.lore
	check(lore.text("assignment").contains(me.to_upper()) and lore.text("assignment").contains("REPORTER #3"), "the editor's assignment has the name and the count")
	var roll: String = lore.text("kept_roll")
	check(lost.all(func(x) -> bool: return roll.contains(x)) and not roll.contains("Reporter #"), "the roll of the Kept ends with their names (X04)")
	check(lore.text("gate_book").contains(lost[0]) and lore.text("gate_book").contains(me), "each reporter signs the gate book by name")
	var obs: String = lore.text("observer_log")
	check(obs.contains("Number 1") and not lost.any(func(x) -> bool: return obs.contains(x)) and not obs.contains(me), "the Observer's log keeps to numbers")
	var founder: Array = main._observer_lines()
	check(not founder.any(func(x) -> bool: return str(x).contains(me)), "the Observer says no name to your face")
	var summary := {"reporter": 3, "name": me, "time": 125.0, "cause": "caught in Chapel", "sent": [], "lost": [], "rooms": ["Foyer"],
		"hits": 0, "shoves": 0, "found": 0, "opened": [], "night_seed": 4242}
	var pm: String = main._post_mortem_text(summary)
	check(pm.begins_with(me + " went missing"), "the post-mortem names the reporter: %s" % pm.substr(0, 60))
	check(main._who({"reporter": 2}) == lost[1], "an old summary without a name still gets one")
	check(main.front_page_byline(summary) == "By %s, with %s and %s" % [me, lost[0], lost[1]], "the true ending's byline lists every reporter lost: %s" % main.front_page_byline(summary))
	var E = load("res://scripts/endings.gd")
	var credits: Array = E.reporter_lines()
	check(credits.size() == 2 and credits[0].begins_with(lost[0]), "the credits name the reporters: %s" % [credits])
	main.queue_free(); await frames(3)

	gs.reset_all()
	print("\n%s: %d failed" % ["OK" if fails == 0 else "FAILED", fails])
	quit(1 if fails > 0 else 0)


func _unique(a: Array) -> int:
	var d := {}
	for x in a:
		d[x] = true
	return d.size()


## Every function in a script, by name, with its body.
func _functions(src: String) -> Dictionary:
	var out := {}
	var name := ""
	var body := PackedStringArray()
	for line in src.split("\n"):
		if line.begins_with("func ") or line.begins_with("static func "):
			if name != "":
				out[name] = "\n".join(body)
			name = line.trim_prefix("static ").trim_prefix("func ").get_slice("(", 0)
			body = PackedStringArray()
		elif name != "":
			if line != "" and not line.begins_with("\t") and not line.begins_with("#"):
				out[name] = "\n".join(body)
				name = ""
				continue
			body.append(line)
	if name != "":
		out[name] = "\n".join(body)
	return out


func _allowed(file: String, fn: String) -> bool:
	if not NAME_OK.has(file):
		return false
	for pat in NAME_OK[file]:
		if fn.matchn(pat):
			return true
	return false


## All the words the game shows, but for the name table: script strings and the lore files.
func _game_text() -> String:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			out.append(FileAccess.get_file_as_string("res://scripts/" + f))
	out.append(FileAccess.get_file_as_string("res://data/story/lines.json"))
	return "\n".join(out)

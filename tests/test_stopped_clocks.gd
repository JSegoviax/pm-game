extends SceneTree
## It's always 11:52 in the compound (Jaime, Dec 22: "Yes, always 11:52"). The Founder stopped every
## clock at the minute his daughter died, so it's always the Quiet Hour in there. Time goes on only
## outside the walls: the newsroom, the road, the gate, and how long the office says a night took.
## This reads every word in the game and looks for a clock, a file or a member that says otherwise:
## - the item screen, the pause menu, the wires home and the reports say 11:52 however late it is;
## - no other time of day is written anywhere but in the intro, before the front doors;
## - nobody says the Quiet Hour is still to come, or that an hour has passed;
## - the wall clocks' picture has its hands at 11:52.
## Run: godot --headless --path . -s tests/test_stopped_clocks.gd

## Before the front doors, where a clock still runs.
const OUTSIDE := ["intro.newsroom.caption", "intro.road.caption", "intro.gate.caption"]
## Words that would set the time moving inside. ("tomorrow", dates and "every night" are fine: the
## calendar goes on, the hour doesn't.)
const MOVING := ["nearly the quiet hour", "almost the quiet hour", "at the quiet hour", "until the quiet hour",
	"before the quiet hour", "through the quiet hour", "before the hour", "before the morning", "since the morning",
	"at dawn", "before dawn", "o'clock", "past midnight", "ended at", "home at six"]
## Where those words are right: the credits, the endgame's Long Night, the paper after it's over.
const MOVING_OK := ["Also past midnight", "came out the front doors at dawn"]

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1


## Every string in the game's scripts and every line in the line table: [where, words].
func words() -> Array:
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
	for l in JSON.parse_string(FileAccess.get_file_as_string("res://data/story/lines.json")).lines:
		for k in ["text", "ask"]:
			if l.has(k):
				out.append([str(l.id), str(l[k])])
	return out


func _initialize() -> void:
	var gs = root.get_node("GameState")
	gs.reset_all()
	await process_frame

	# ---- the clocks on the screens
	var seen := {}
	for t in [0.0, 59.0, 480.0, 1326.0, 40000.0]:
		gs.night_time = t
		seen[gs.clock_time()] = true
	check(seen.keys() == ["11:52 P.M."], "the compound's clock says 11:52 however long the night is %s" % str(seen.keys()))
	gs.night_time = 22 * 60 + 6
	gs.add_lead("lead_batch")
	var wire: Array = gs.send_leads()
	check(str(wire[0]).ends_with("11:52 P.M."), "a wire home is timed 11:52 (%s)" % wire[0])
	check(gs.minutes_of(12.0) == "less than a minute" and gs.minutes_of(80.0) == "a minute" and gs.minutes_of(1326.0) == "22 minutes",
		"the office still says how long it really was")

	# ---- the words
	var all := words()
	check(all.size() > 2000, "every string is read (%d)" % all.size())
	var rx := RegEx.create_from_string("(?<![\\d.%])\\b([01]?\\d|2[0-3]):([0-5]\\d)\\b")
	var rx_at := RegEx.create_from_string("(?i)\\bat (one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|noon|midnight)( in the (morning|afternoon|evening|night)|[.,;!\"\\\\]|$)")
	var times := []
	var moving := []
	for w in all:
		var t: String = w[1]
		if not OUTSIDE.has(w[0]):
			for m in rx.search_all(t):
				if m.get_string() != "11:52":
					times.append("%s: %s" % [w[0], m.get_string()])
			for m in rx_at.search_all(t):
				times.append("%s: %s" % [w[0], m.get_string()])
		if MOVING_OK.any(func(x) -> bool: return t.contains(x)):
			continue
		for p in MOVING:
			if t.to_lower().contains(p):
				moving.append("%s: %s" % [w[0], p])
	check(times.is_empty(), "no time of day but 11:52 past the front doors %s" % str(times))
	check(moving.is_empty(), "nobody says an hour has passed or is still to come %s" % str(moving))

	# ---- the wall clocks' picture: dark along the hands at 11:52, bare where they were
	var img := Image.load_from_file("res://data/tex/clock.png")
	var hour := _along(img, 356.0, 0.30)
	var minute := _along(img, 312.0, 0.48)
	var empty := minf(_along(img, 83.0, 0.30), _along(img, 180.0, 0.40))
	check(hour < 0.3 and minute < 0.3 and empty > 0.4, "the wall clocks' hands stand at 11:52 (%.2f, %.2f, bare %.2f)" % [hour, minute, empty])

	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)


## How light the clock's face is `r` of the way out from its middle, at `deg` clockwise from twelve.
func _along(img: Image, deg: float, r: float) -> float:
	var half := img.get_width() / 2.0
	var a := deg_to_rad(deg)
	return img.get_pixel(int(half + sin(a) * r * half), int(half - cos(a) * r * half)).get_luminance()

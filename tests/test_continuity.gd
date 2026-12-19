extends SceneTree
## Headless test: the story's names and dates agree everywhere a player can read them.
## Reads every string in the scripts (the 67 lore files, the Easter eggs, items, messages) and
## the story's line table, and checks the facts the story spine depends on.
## Run: godot --headless --path . -s tests/test_continuity.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

## Every string literal in a script, with the file name for messages.
func strings_in(path: String) -> Array:
	var src := FileAccess.get_file_as_string(path)
	var out := []
	var rx := RegEx.create_from_string("\"((?:[^\"\\\\\\n]|\\\\.)*)\"")
	for line in src.split("\n"):
		var code := line
		var hash_at := _comment_start(line)
		if hash_at >= 0:
			code = line.substr(0, hash_at)
		for m in rx.search_all(code):
			out.append(m.get_string(1).replace("\\n", "\n").replace("\\\"", "\""))
	return out

## Where a line's comment starts, outside any string (-1 if none).
func _comment_start(line: String) -> int:
	var in_str := false
	var i := 0
	while i < line.length():
		var c := line[i]
		if c == "\\" and in_str:
			i += 2
			continue
		if c == "\"":
			in_str = not in_str
		elif c == "#" and not in_str:
			return i
		i += 1
	return -1

func _initialize() -> void:
	var texts: Array = []   # [file, text]
	var dir := DirAccess.open("res://scripts")
	for f in dir.get_files():
		if f.ends_with(".gd"):
			for t in strings_in("res://scripts/" + f):
				texts.append([f, t])
	var lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/lines.json"))
	for l in lines.lines:
		texts.append(["lines.json", str(l.text)])
	var lore = load("res://scripts/lore.gd")
	check(lore.FILES.size() == 72, "the 72 lore files are all read, the evidence board and the Book of Hours too (%d)" % lore.FILES.size())
	for id in lore.FILES:
		texts.append(["lore " + id, str(lore.FILES[id].get("text", ""))])
		texts.append(["lore " + id, str(lore.FILES[id].get("date", ""))])

	var bad := func(rx_src: String, flags := "") -> Array:
		var rx := RegEx.create_from_string(flags + rx_src)
		var hits := []
		for t in texts:
			var m := rx.search(t[1])
			if m:
				hits.append("%s: \"%s\"" % [t[0], m.get_string()])
		return hits

	# The founder's wife is Clara, everywhere
	var ada: Array = bad.call("\\b(Ada|ADA)\\b")
	check(ada.is_empty(), "nothing calls the founder's wife Ada %s" % str(ada))
	check(not bad.call("SILAS AND CLARA ASHGROVE").is_empty(), "the clock plate names Silas and Clara")
	# The Fellowship is the Fellowship of the Quiet Hour
	var per: Array = bad.call("perennial fellowship", "(?i)")
	check(per.is_empty(), "nothing says Perennial Fellowship %s" % str(per))
	var rx_fel := RegEx.create_from_string("(?i)fellowship of the ([a-z]+ [a-z]+)")
	var other := []
	for t in texts:
		for m in rx_fel.search_all(t[1]):
			if m.get_string(1).to_lower() != "quiet hour":
				other.append("%s: %s" % [t[0], m.get_string()])
	check(other.is_empty(), "every \"Fellowship of the ...\" is the Quiet Hour %s" % str(other))
	# The wedding comes before Lenore, born 1921; Clara was born in 1893
	var rx_ring := RegEx.create_from_string("\\b([SC])\\. TO ([SC])\\. (\\d{4})")
	var rings := []
	for t in texts:
		for m in rx_ring.search_all(t[1]):
			rings.append([m.get_string(1), m.get_string(2), int(m.get_string(3))])
	check(rings.size() == 2, "both wedding rings are engraved (%d)" % rings.size())
	check(rings.all(func(r) -> bool: return r[2] >= 1912 and r[2] < 1921),
		"the rings' year is before Lenore's birth in 1921 and after Clara turned 19 %s" % str(rings))
	check(rings.all(func(r) -> bool: return r[0] != r[1]), "each ring is from one of them to the other")
	# The Fellowship was founded in 1931
	var rx_found := RegEx.create_from_string("(?i)founded (\\d{4})")
	var years := []
	for t in texts:
		for m in rx_found.search_all(t[1]):
			years.append(int(m.get_string(1)))
	check(not years.is_empty() and years.all(func(y) -> bool: return y == 1931), "every founding date is 1931 %s" % str(years))
	# Lenore: born 1921, died at nine in 1930
	var lf: Dictionary = lore.FILES
	var stone := ""
	var journal := ""
	for id in lf:
		if str(lf[id].get("title", "")) == "Lenore's headstone":
			stone = str(lf[id].get("date", ""))
		if str(lf[id].get("text", "")).begins_with("Lenore died tonight"):
			journal = str(lf[id].text)
	check(stone == "1930", "Lenore's headstone says 1930 (%s)" % stone)
	check(journal.contains("She was nine"), "the founder's journal says she was nine")
	var by_lenore := []
	for id in lf:
		if str(lf[id].get("by", "")).contains("Lenore"):
			by_lenore.append(int(str(lf[id].get("date", "0")).left(4)))
	check(by_lenore.all(func(y) -> bool: return y >= 1921 and y <= 1930), "anything Lenore wrote is dated while she lived %s" % str(by_lenore))
	# Clara: 1893 to 1961, sixty-eight in her last letter
	var letters := ""
	for id in lf:
		if str(lf[id].get("title", "")).begins_with("Clara's letters"):
			letters = str(lf[id].get("text", "")) + " " + str(lf[id].get("date", ""))
	check(letters.contains("1961") and letters.contains("sixty-eight"), "Clara's last letter is 1961, at sixty-eight")
	# The clocks stopped at 11:52
	var rx_clock := RegEx.create_from_string("(?i)stopped (?:them all )?at (\\d{1,2}:\\d\\d)")
	var stops := []
	for t in texts:
		for m in rx_clock.search_all(t[1]):
			stops.append(m.get_string(1))
	check(not stops.is_empty() and stops.all(func(s) -> bool: return s == "11:52"), "every stopped clock reads 11:52 %s" % str(stops))
	# The roll: Walter Penn 1964, Thomas Garrow and June Hadley 1993
	var roll := "\n".join(texts.map(func(t) -> String: return str(t[1])))
	check(roll.contains("Walter Penn, 1964") or roll.contains("Walter Penn 1964"), "Walter Penn went in in 1964")
	check(roll.contains("June Hadley, 1993") or roll.contains("June Hadley 1993"), "June Hadley went in in 1993")

	print("DONE: %d failed" % fails)
	quit(1 if fails > 0 else 0)

extends SceneTree
## The town is Atlas City (Jaime, Dec 26: "lets change the name of the city ... Atlas City"), and
## no sign, paper or line may go back to the name it had before.
## - nothing the game reads or shows has the old name in it: scripts, story data, scenes, the
##   words the sign painter is given, the names of the textures, the README and the docs;
## - the new names are where they belong: the Courier's sign, the road sign, the gate book, the
##   intro's cards, and the files that name the town, the river and the springs.
## Run: godot --headless --path . -s tests/test_town_name.gd

const OLD := "lis" + "le"   # in two halves, so this file doesn't find itself
const READ := ["gd", "json", "tscn", "tres", "cfg", "godot", "md", "py", "sh", "gdshader", "vdf", "txt", "yml", "import", "html", "csv"]
const SKIP := ["res://addons", "res://.godot", "res://.git", "res://build", "res://ci-logs", "res://screenshots", "res://reports"]

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1


## Every file of the project under `dir` (the engine's own folders and the add-ons left out).
func files(dir: String, out: Array) -> Array:
	var d := DirAccess.open(dir)
	d.include_hidden = true
	for f in d.get_files():
		out.append(dir.path_join(f))
	for sub in d.get_directories():
		var p := dir.path_join(sub)
		if not p in SKIP:
			files(p, out)
	return out


func _initialize() -> void:
	# ---- the old name is nowhere
	var all := files("res://", [])
	var named := []
	var said := []
	var article := []
	var a_atlas := RegEx.create_from_string("(?i)\\ba atlas\\b")   # "a" was right before the old name; it's "an" now
	var read := 0
	for f in all:
		if str(f).get_file().to_lower().contains(OLD):
			named.append(f)
		if not str(f).get_extension() in READ:
			continue
		read += 1
		var n := 0
		for line in FileAccess.get_file_as_string(f).split("\n"):
			n += 1
			if line.to_lower().contains(OLD):
				said.append("%s:%d" % [f, n])
			if a_atlas.search(line) and not str(f).ends_with("test_town_name.gd"):
				article.append("%s:%d" % [f, n])
	check(read > 150, "the project's words were read (%d files)" % read)
	check(named.is_empty(), "no file is named after the old town %s" % str(named))
	check(said.is_empty(), "no line, sign or paper says the old town's name %s" % str(said))

	check(article.is_empty(), "it's \"an Atlas City\" paper, never \"a\" %s" % str(article))

	# ---- the new one is where it belongs
	var LORE = load("res://scripts/lore.gd")
	var F: Dictionary = LORE.FILES
	check(str(F.nell_letter.text).ends_with("Nell Garrow, Atlas City"), "Nell's letter comes from Atlas City")
	var clippings := ""
	var brochure := ""
	var slip := ""
	for id in F:
		var t := str(F[id].text)
		if t.contains("COURIER MAN MISSING"): clippings = t
		if t.contains("The cold-water cure for nerves"): brochure = t
		if t.contains("a book on mineral springs"): slip = t
	check(clippings.contains("ATLAS SPRINGS SANATORIUM CLOSES") and clippings.contains("found in the Atlas River"), "the clippings have the springs and the river")
	check(brochure.contains("ATLAS SPRINGS SANATORIUM, above the Atlas River"), "so does the brochure of 1902")
	check(slip.contains("The Waters of Atlas Springs"), "the book is The Waters of Atlas Springs")
	var table := FileAccess.get_file_as_string("res://data/story/lines.json")
	for words in ["The Atlas City Courier. Front Street.", "The Atlas City road.", "The old sanatorium at Atlas Springs.", "ATLAS SPRINGS. THE FELLOWSHIP OF THE QUIET HOUR."]:
		check(table.contains(words), "the line table says \"%s\"" % words)
	var painter := FileAccess.get_file_as_string("res://tools/textures/library.py")
	check(painter.contains("\"THE ATLAS CITY COURIER\"") and painter.contains("\"ATLAS SPRINGS\""), "the sign painter is given the new names")
	for key in ["sign_courier", "sign_springs"]:
		check(ResourceLoader.exists("res://data/tex/%s.png" % key), "%s is painted" % key)

	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)

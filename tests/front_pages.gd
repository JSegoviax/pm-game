extends RefCounted
## Every front page the game can print, for test_front_page.gd and render_front_page.gd: the words
## come from the scripts that print them, so a longer story is tested as it stands.

const MAIN := preload("res://scripts/main.gd")


## [{name, headline, subhead, body, lost}]: `lost` is how many reporters went before this one.
func cases(tree: SceneTree) -> Array:
	var over = load("res://scripts/overturned.gd")
	var eggs = load("res://scripts/easter_eggs.gd")
	var out := []
	var main = MAIN.new()   # only for its story; never in the tree
	for lost in [0, 3, 12, 40]:
		var e := _printed("_ending_expose")
		out.append({"name": "true-%d" % lost, "headline": e[0], "subhead": e[1], "body": main.expose_story(lost + 1), "lost": lost})
		out.append({"name": "overturned-%d" % lost, "headline": over.HEADLINE, "subhead": over.SUBHEAD, "body": over.STORY, "lost": lost})
	main.free()
	var walk = load("res://scripts/last_walk.gd")
	var w = walk.new()   # only for its story
	for n in [1, 13]:
		out.append({"name": "morning-%d" % n, "headline": walk.HEADLINE, "subhead": walk.SUBHEAD, "body": w.story_text(n), "lost": n - 1})
	w.free()
	var his := _printed("_ending_his_story")
	out.append({"name": "his", "headline": his[0], "subhead": his[1], "body": his[2], "lost": -1})
	# The one with the photograph on it: the picture leaves room for two lines
	var pic := _printed("_ending_his_story", "PHOTO_SCRIPT")
	out.append({"name": "his-photo", "headline": pic[0], "subhead": pic[1], "body": pic[2], "lost": -1, "photo": true})
	for who in eggs.LAST:
		var run: Dictionary = eggs.LAST[who]
		out.append({"name": "last-" + who, "headline": run.headline, "subhead": run.subhead, "body": run.body, "lost": -1})
	return out


## The headline, subhead and story main.gd hands to front_page() in `func_name`.
func _printed(func_name: String, after := "") -> Array:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var from := src.find("func %s(" % func_name)
	if after != "":
		from = src.find(after, from)
	else:
		from = maxi(from, src.find("\n	else:", from)) if func_name == "_ending_his_story" else from
	var at := src.find("endings.front_page(", from)
	var re := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var out := []
	for m in re.search_all(src.substr(at, 3000)).slice(0, 3):
		out.append(m.get_string(1).c_unescape())
	return out


## Puts the page up on its own. Returns the endings layer it's on.
func open(tree: SceneTree, c: Dictionary) -> CanvasLayer:
	var gs = tree.root.get_node("GameState")
	gs.reset_all()
	gs.meta.reporter = maxi(0, c.lost) + 1
	gs.meta.history = range(1, maxi(0, c.lost) + 1).map(func(n: int) -> Dictionary: return {"reporter": n, "time": 300.0, "cause": "caught in Chapel"})
	var e: CanvasLayer = load("res://scripts/endings.gd").new()
	tree.root.add_child(e)
	var main = MAIN.new()   # only for its byline; never in the tree
	var s := {"reporter": int(gs.meta.reporter), "name": gs.reporter_name()}
	var line := func(n: int) -> String: return main.front_page_byline(s, n)
	if c.has("photo"):
		e.front_page(c.headline, c.subhead, c.body, 6, "", Callable(), ImageTexture.create_from_image(Image.create(136, 68, false, Image.FORMAT_RGB8)), "Father Ashgrove, with friends from the press.")
	elif c.lost < 0:
		e.front_page(c.headline, c.subhead, c.body, 1)
	else:
		e.front_page(c.headline, c.subhead, c.body, int(gs.meta.reporter), main.front_page_byline(s), line)
	await tree.process_frame
	main.free()
	return e

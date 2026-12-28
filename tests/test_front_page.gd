extends SceneTree
## Every front page the Courier can print keeps its words on the paper, clear of each other, however
## many reporters share the byline (until v0.9.52 the true ending's last lines ran off the bottom).
## Run: godot --headless --path . -s tests/test_front_page.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1


func _initialize() -> void:
	await process_frame
	var pages = load("res://tests/front_pages.gd").new()
	var cases: Array = pages.cases(self)
	check(cases.size() >= 11 and cases.all(func(c) -> bool: return (c.has("photo") or c.body.length() > 200) and c.headline != ""), "%d front pages to check" % cases.size())
	for c in cases:
		var e = await pages.open(self, c)
		var page: Control = e.find_child("FrontPage", true, false)
		for i in 3:
			await process_frame
		var paper := Rect2(Vector2.ZERO, page.size)
		var off := []
		var boxes := []
		var said := ""
		for l: Label in page.get_children().filter(func(n) -> bool: return n is Label and n.text != ""):
			var lines := l.get_line_count()
			var h := lines * l.get_line_height() + (lines - 1) * l.get_theme_constant("line_spacing")
			var box := Rect2(l.position, Vector2(l.custom_minimum_size.x, h))
			if l.text == "THE COURIER":
				box = box.grow_individual(-3, 0, -3, -6)   # the masthead has no tails: its box stands lower than its ink
			if not paper.grow(-3).encloses(box):
				off.append("%s ends at %d of %d" % [l.text.left(20), box.end.y, page.size.y])
			for b in boxes:
				if b.grow(-1).intersects(box.grow(-1)):
					off.append("%s lies over another line" % l.text.left(20))
			boxes.append(box)
			said += l.text + " "
		check(off.is_empty(), "%s: every word is on the paper %s" % [c.name, off])
		check(c.body.replace("\n", " ") in said, "%s: the whole story is there" % c.name)
		if c.lost > 0:
			var gs = root.get_node("GameState")
			check(gs.reporter_name() in said and gs.reporter_name(1) in said, "%s: the byline names tonight's reporter and the first one lost" % c.name)
		e.queue_free()
		await process_frame
	root.get_node("GameState").reset_all()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)

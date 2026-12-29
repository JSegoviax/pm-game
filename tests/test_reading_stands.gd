extends SceneTree
## Headless test: every lectern and reading stand comes down toward whoever reads at it, with its ledge
## on their side (a playtest, Dec 29: "minor pedestal is backwards").
## Run: godot --headless --path . -s tests/test_reading_stands.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1


func tops(n: Node) -> Array:
	var out: Array = n.get_meta("reading_tops", []).map(func(t: Dictionary) -> Dictionary:
		return {"up": (n as Node3D).global_basis * (t.up as Vector3), "reader": (n as Node3D).global_basis * (t.reader as Vector3), "on": n.name})
	for c in n.get_children():
		out.append_array(tops(c))
	return out


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	# Tonight's own, and one of each builder's from every side
	var at := Vector3(-600, 0, -600)
	var room := Node3D.new()
	main.add_child(room)
	room.position = at
	for front: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		main._lectern(room, front * 3.0, Vector3(0.6, 1.1, 0.5), front)
		check((room.get_meta("reading_tops")[-1].reader as Vector3).dot(front) > 0.99, "a lectern facing %s is read from there" % front)
		var stand: Node3D = main.lore._build("stand", "crypt", at + front * 6.0, front, "Ossuary")
		check((tops(stand)[0].reader as Vector3).dot(front) > 0.99, "and so is a stone stand")
	var all := tops(main)
	check(all.size() >= 9, "the house has lecterns (%d)" % all.size())
	var backwards := all.filter(func(t: Dictionary) -> bool: return (t.up as Vector3).dot(t.reader) < 0.1)
	check(backwards.is_empty(), "every one of them slopes toward its reader (%s)" % str(backwards.map(func(t: Dictionary) -> String: return str(t.on))))
	gs.reset_all()
	print("RESULT: %s" % ("ALL PASSED" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)

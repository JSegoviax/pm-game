extends SceneTree
## The browser's way of building a night (main.gd _breath): a little at a time, with a frame
## between, so the page never stops answering. v0.9.56 built it in one go and Chrome offered to
## close the page. The night must come out exactly as it does in one go.
##   godot --headless --path . -s tests/test_web_build.gd

const SEEDS := [20261228, 77]
const LONGEST := 900   # ms without a frame, on a slow test machine

var fails := 0
var MAIN: GDScript


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


## Where everything is, to the millimetre: what lies where, who stands where, every camera.
func _night(main: Node) -> Dictionary:
	var out := {"things": [], "people": [], "cameras": [], "meshes": 0}
	for it: Dictionary in main.interactables:
		var at := Vector3.ZERO
		if it.get("node") is Node3D and is_instance_valid(it.node):
			at = (it.node as Node3D).global_position
		elif it.get("pos") is Vector3:
			at = it.pos
		out.things.append("%s %s %s" % [it.get("kind", ""), it.get("id", it.get("label", "")), at.snapped(Vector3.ONE * 0.001)])
	for r in main.residents:
		out.people.append("%s %s" % [r.name, Vector2(r.global_position.x, r.global_position.z).snapped(Vector2.ONE)])
	for z: Dictionary in main.zones:
		out.cameras.append("%s %s %s %.1f" % [z.room, z.box, (z.camera as Camera3D).global_transform, z.camera.fov])
	for mi: MeshInstance3D in main.find_children("Merged*", "MeshInstance3D", true, false):
		out.meshes += 1
	return out


func _build(seed_: int, in_breaths: bool) -> Array:
	var gs := root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = seed_
	gs.pending = "night"
	MAIN.in_breaths = in_breaths
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main._plan_cache.clear()
	root.add_child(main)
	var frames := 0
	var bars := []
	for i in 4000:
		await process_frame
		frames += 1
		var bar: ColorRect = main.hud._card_fill if main.hud != null else null
		if bar != null and not main._started:
			bars.append(bar.size.x)
		if main._started:
			break
	check(main._started, "seed %d starts%s, %d frames, %d ms, longest %d ms at %.2f" % [seed_, " in breaths" if in_breaths else "", frames, main.build_ms, main.breath_longest, main.breath_worst])
	check(not paused, "and the game isn't left held")
	var night := _night(main)
	var longest: int = main.breath_longest
	main.queue_free()
	await process_frame
	await process_frame
	return [night, frames, bars, longest]


func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	MAIN = load("res://scripts/main.gd")
	var D: GDScript = load("res://scripts/dressing.gd")
	await process_frame

	# --- the cylinders made here are Godot's own
	for want: Array in [[0.3, 0.3, 1.2, 6], [0.05, 0.02, 0.4, 8], [0.2, 0.0, 0.5, 5]]:
		var c := CylinderMesh.new()
		c.bottom_radius = want[0]
		c.top_radius = want[1]
		c.height = want[2]
		c.radial_segments = want[3]
		c.rings = 0
		var theirs := c.surface_get_arrays(0)
		var ours: Array = D.drum(want[0], want[1], want[2], want[3])
		var same := true
		for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TANGENT, Mesh.ARRAY_INDEX]:
			var ok: bool = ours[k].size() == theirs[k].size()
			for i in mini(ours[k].size(), theirs[k].size()):
				var a = ours[k][i]
				var b = theirs[k][i]
				if (absf(a - b) > 0.001) if (a is float or a is int) else ((a - b).length() > 0.001):
					ok = false
			if not ok:
				print("   array ", k, "\n   ", ours[k], "\n   ", theirs[k])
			same = same and ok
		check(same, "a cylinder made here is Godot's cylinder (%s)" % [want])

	for s: int in SEEDS:
		var whole: Array = await _build(s, false)
		var reads: int = D.card_reads
		var bit: Array = await _build(s, true)
		check(D.card_reads - reads < 20 and reads < 40, "the graphics card is hardly asked for meshes back (%d, then %d)" % [reads, D.card_reads - reads])
		D.card_reads = 0
		check(bit[1] > whole[1] + 20, "in breaths there are frames between (%d, against %d)" % [bit[1], whole[1]])
		check(bit[3] < LONGEST, "never longer than %d ms without one (%d)" % [LONGEST, bit[3]])
		var bars: Array = bit[2]
		var up := bars.size() > 5
		for i in range(1, bars.size()):
			up = up and bars[i] >= bars[i - 1]
		check(up and bars[-1] > 100.0, "the bar only fills (%s)" % [bars[-1] if not bars.is_empty() else "none"])
		for k: String in whole[0]:
			var a = whole[0][k]
			var b = bit[0][k]
			if a is Array:
				var off := 0
				for i in maxi(a.size(), b.size()):
					if i >= a.size() or i >= b.size() or a[i] != b[i]:
						off += 1
						if off < 4:
							print("   ", a[i] if i < a.size() else "-", "  |  ", b[i] if i < b.size() else "-")
				check(off == 0, "seed %d: the same %s (%d, %d differ)" % [s, k, a.size(), off])
			else:
				check(a == b, "seed %d: the same %s (%s, %s)" % [s, k, a, b])
	MAIN.in_breaths = false
	print("done, %d failed" % fails)
	quit(1 if fails > 0 else 0)

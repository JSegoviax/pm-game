extends SceneTree
## Headless test: the plants and other soft things (scripts/plants.gd) that replaced the flat green
## blocks. Every garden and every room that used a stand-in builds without one now, no plant grows
## over a spot where a pickup or a file lies, and a plant grows the same way every time.
## Run: godot --headless --path . -s tests/test_plants.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

const PL := preload("res://scripts/plants.gd")
## The rooms that had stand-in blocks, besides everything tagged garden
const ALSO := ["wine_cellar", "laundry", "bathroom", "stables", "root_tunnel", "cold_press", "boiler_room", "water_tower_base", "service_lane", "hedge_walk"]


func _initialize() -> void:
	var gs = root.get_node("GameState")
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	gs.meta.tutorial_done = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame

	# Same plant, same shape
	var a := Node3D.new()
	var b := Node3D.new()
	PL.shrub(a, Vector3.ZERO, 0.4, 0.9, 7, "broad")
	PL.shrub(b, Vector3.ZERO, 0.4, 0.9, 7, "broad")
	check(_verts(a) == _verts(b) and _verts(a) > 0, "a plant grows the same way every time")
	var c2 := Node3D.new()
	PL.shrub(c2, Vector3.ZERO, 0.4, 0.9, 8, "broad")
	check(_vert_sum(a) != _vert_sum(c2), "plants with different seeds differ")
	a.free(); b.free(); c2.free()
	var atlas: Image = PL.leaf_mat().albedo_texture.get_image()
	check(atlas.detect_alpha() != Image.ALPHA_NONE, "the leaf atlas is see-through between the leaves")

	var at := Vector3(9000, 0, 9000)
	var built := 0
	for kit in main.ROOM_KITS:
		for t: Dictionary in kit.TEMPLATES:
			if not ("garden" in t.get("tags", []) or t.id in ALSO):
				continue
			for v: String in t.variants:
				at += Vector3(60, 0, 0)
				var size: Vector2 = t.size
				var room: Node3D = main._room_shell("Plants", at, size.x, size.y, t.floor, t.wall, t.get("ceil", "ceil_plaster"), t.get("fixture", "pendant"))
				main._spots[t.name + "#plants"] = []
				var before: int = main.markers.size()
				kit.call(t.build, main, room, v, {"id": t.id, "name": t.name + "#plants", "center": at, "needs": []})
				var marks: Array = main.markers.slice(before)
				built += 1
				var blocks := []
				var covered := []
				for n in room.find_children("*", "MeshInstance3D", true, false):
					var mi := n as MeshInstance3D
					var m := mi.material_override as StandardMaterial3D
					if m == null or mi.mesh == null:
						continue
					var box := mi.global_transform * mi.mesh.get_aabb()
					# A stand-in: a plain-coloured lump of green, not a shard of glass or a skirting board
					var col := m.albedo_color
					if m.albedo_texture == null and col.g > col.r * 1.25 and col.g > col.b * 1.25 \
							and box.size.x * box.size.y * box.size.z > 0.004 and minf(box.size.x, minf(box.size.y, box.size.z)) > 0.08:
						blocks.append("%s %s at %s" % [col.to_html(false), box.size, (box.get_center() - at).snapped(Vector3.ONE * 0.01)])
					if m == PL.leaf_mat() or m == PL.leaf_mat(0.6) or m == PL.leaf_mat(0.5):
						for mk in marks:
							var p: Vector3 = mk.pos + Vector3(0, 0.08, 0)
							if box.grow(-0.05).has_point(p):
								covered.append(mk.id)
				check(blocks.is_empty(), "%s [%s] has no plain green blocks %s" % [t.id, v, blocks])
				check(covered.is_empty(), "%s [%s] keeps its pickup spots clear of leaves %s" % [t.id, v, covered])
				main.markers.resize(before)
				room.queue_free()
				await process_frame
	check(built >= 14, "checked %d garden and stand-in room layouts" % built)
	gs.reset_all()
	print("plants: %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _verts(n: Node3D) -> int:
	var total := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (c as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			total += (mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return total


func _vert_sum(n: Node3D) -> Vector3:
	var sum := Vector3.ZERO
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (c as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			for v in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				sum += v
	return sum

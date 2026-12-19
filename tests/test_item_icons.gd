extends SceneTree
## The item pictures: every item has a model built from flat-shaded parts, with and without its
## own glow; every item has an icon pose that fits it inside a slot; and the item screen's slots
## show wear as pips, the thing in hand with a READY tab, and how hurt you are as a pulse.
##   godot --headless --path . -s tests/test_item_icons.gd

const ItemModels := preload("res://scripts/item_models.gd")
const ItemIcon := preload("res://scripts/item_icon.gd")

var fails := 0


func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _meshes(n: Node) -> int:
	var c := 1 if n is MeshInstance3D else 0
	for ch in n.get_children():
		c += _meshes(ch)
	return c


## True when an item put down in the compound gets a model of one mesh.
func _pickups_welded(main: Node) -> bool:
	for id in ["revolver#t", "key_east#t", "ring_ada#t"]:
		main._pickup(id, Vector3(0, 5, 0))
		var node := main.get_child(main.get_child_count() - 1)
		var look := node.get_child(0)
		if not id.begins_with("ring_") and (look.get_child_count() != 1 or not (look.get_child(0) is MeshInstance3D)):
			return false
	return true


func _initialize() -> void:
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.force_seed = 20261211
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	var inv = main.inventory_ui

	# Every item builds a model of several parts, lit from inside (in the rooms) or not (on screens)
	var thin := []
	var no_pose := []
	var bad_fit := []
	var old_look := []
	for id in gs.ITEMS:
		var kind := str(gs.ITEMS[id].kind)
		for glow in [0.0, 0.45]:
			var look := Node3D.new()
			root.add_child(look)
			main._item_look(look, id, kind, 0, glow)
			if _meshes(look) < (1 if id.begins_with("ring_") else 4):
				thin.append("%s@%s" % [id, glow])
			look.free()
		# All but the wedding rings (one band, tests/test_ring_look.gd) come from item_models.gd
		var probe := Node3D.new()
		if not ItemModels.build(probe, id, kind, 0, 0.0) and not id.begins_with("ring_"):
			old_look.append(id)
		probe.free()
		if not ItemIcon.has_pose(id, kind) and not id.begins_with("ring_"):
			no_pose.append(id)
		# The icon camera frames the whole model inside a slot, with room for the outline
		var pivot := Node3D.new()
		root.add_child(pivot)
		var holder := Node3D.new()
		pivot.add_child(holder)
		main._item_look(holder, id, kind, 0, 0.0)
		pivot.basis = ItemIcon.pose(id, kind)
		var cam := Camera3D.new()
		root.add_child(cam)
		var base := Transform3D(Basis.IDENTITY, Vector3(0, 0, 3))
		var seen: AABB = inv._bounds(pivot, base.affine_inverse() * pivot.transform)
		ItemIcon.fit(cam, base, seen, Vector2(40, 34))
		# Orthographic, and the model's box on screen is no bigger than the slot less its margin
		var px_per_m := 34.0 / cam.size
		if cam.projection != Camera3D.PROJECTION_ORTHOGONAL or seen.size.x * px_per_m > 40.5 or seen.size.y * px_per_m > 34.5 \
				or maxf(seen.size.x * px_per_m / 40.0, seen.size.y * px_per_m / 34.0) < 0.6:
			bad_fit.append(id)
		pivot.free()
		cam.free()
	check("every item's model has several parts, glowing or not %s" % [thin], thin.is_empty())
	check("every item but the rings has the remade model %s" % [old_look], old_look.is_empty())
	check("every item but the rings has an icon pose of its own %s" % [no_pose], no_pose.is_empty())
	check("every icon fills its slot without spilling out %s" % [bad_fit], bad_fit.is_empty())

	# The leads lying in the rooms are remade too
	var lead := Node3D.new()
	check("a lead is two typed pages and a clip", ItemModels.build(lead, "", "lead") and _meshes(lead) >= 8)
	lead.free()

	# In a room a model is welded into one mesh, a surface per colour, the same size as before
	var worst := ""
	for id in gs.ITEMS:
		var loose := Node3D.new()
		root.add_child(loose)
		main._item_look(loose, id, str(gs.ITEMS[id].kind))
		var parts := _meshes(loose)
		var before: AABB = inv._bounds(loose, Transform3D.IDENTITY)
		ItemModels.weld(loose)
		var after: AABB = inv._bounds(loose, Transform3D.IDENTITY)
		var mi := loose.get_child(0) as MeshInstance3D
		if id.begins_with("ring_"):
			loose.free()
			continue   # the rings keep their band and its engraving
		if loose.get_child_count() != 1 or mi == null or mi.mesh.get_surface_count() > mini(parts, 12) \
				or not before.grow(0.002).encloses(after) or after.size.length() < before.size.length() * 0.8:
			worst += "%s (%d parts, %d surfaces) " % [id, parts, mi.mesh.get_surface_count() if mi else -1]
		loose.free()
	check("in a room every model is one mesh of at most 12 colours, the same size %s" % worst, worst == "")
	check("the pickups lying in the compound are welded", _pickups_welded(main))

	# More loose shells show more shells
	var few := Node3D.new()
	var many := Node3D.new()
	ItemModels.build(few, gs.SHELLS, "ammo", 2)
	ItemModels.build(many, gs.SHELLS, "ammo", 6)
	check("six shells show more than two", _meshes(many) > _meshes(few))
	few.free()
	many.free()

	# The slots: the icon is outlined by the shader; wear is pips; the weapon in hand says READY
	gs.inventory.clear()
	gs.add_item("pipe")
	gs.add_item("tonic")
	gs.equipped = "pipe"
	inv.open()
	for i in 6:
		await process_frame
	var s0: Dictionary = inv._slots[0]
	var s1: Dictionary = inv._slots[1]
	check("a slot's picture is drawn through the icon shader", (s0.view as CanvasItem).material is ShaderMaterial)
	check("a slot's camera is orthographic", (s0.cam as Camera3D).projection == Camera3D.PROJECTION_ORTHOGONAL)
	check("the pipe's wear is pips, not a number", int(s0.marks.pips_of) > 0 and str(s0.badge.text) == "")
	check("the pipe in hand says READY", str(s0.tag.text) == "READY" and float(s0.marks.tab_w) > 0.0)
	check("the tonic has no pips and no tab", int(s1.marks.pips_of) == 0 and float(s1.marks.tab_w) == 0.0)
	check("the pulse reads your condition", inv._pulse != null and str(inv._pulse.condition) != "")
	inv.close()

	# The wristwatch of the opening beat hides while the item screen is up
	var watch := Control.new()
	watch.name = "StoryWatch"
	main.hud.add_child(watch)
	inv.open()
	for i in 4:
		await process_frame
	check("the wristwatch hides under the item screen", not watch.visible)
	inv.close()
	for i in 4:
		await process_frame
	check("and comes back after", watch.visible)
	watch.free()

	print("FAILS: %d" % fails)
	gs.reset_all()
	quit(1 if fails > 0 else 0)

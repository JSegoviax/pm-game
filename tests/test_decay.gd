extends SceneTree
## Headless test: the compound is well kept at the front and falls apart further in. Every story
## room and every random room has a wear of its own (regions.gd DECAY and wear_in), it only grows on
## the way in, and the front rooms are built with sound walls and no marks on them.
## Run: godot --headless --path . -s tests/test_decay.gd
const Regions := preload("res://scripts/regions.gd")
const KITS := [preload("res://scripts/rooms_residence.gd"), preload("res://scripts/rooms_residence_2.gd"),
	preload("res://scripts/rooms_grounds.gd"), preload("res://scripts/rooms_lab.gd"), preload("res://scripts/rooms_lab_2.gd"),
	preload("res://scripts/rooms_crypt.gd")]
const SEEDS := 300

var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1


## The painted textures a room's meshes wear, by name.
func textures_in(n: Node) -> Dictionary:
	var out := {}
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is BaseMaterial3D and m.albedo_texture:
				out[m.albedo_texture.resource_path.get_file().get_basename()] = true
	return out


func _initialize() -> void:
	var gs = root.get_node("GameState")

	# The story rooms, in the order the night opens them up
	var way_in := ["Foyer", "Welcome Hall", "East Hallway", "Chapel", "Records Room", "Dormitory", "Infirmary", "Basement Stairs",
		"Lab Corridor", "Staff Lounge", "Monitor Room", "Trial Ward", "Bath Hall", "Cold Storage", "Ossuary", "Choir Nave", "Ashgrove's Sanctum"]
	check(way_in.size() == Regions.DECAY.size() and way_in.all(func(r) -> bool: return Regions.DECAY.has(r)), "every story room has its wear set")
	var grows := true
	for i in range(1, way_in.size()):
		grows = grows and Regions.DECAY[way_in[i]] >= Regions.DECAY[way_in[i - 1]]
	check(grows, "the story rooms only get worse on the way in")
	for r in ["Foyer", "Welcome Hall"]:
		check(Regions.DECAY[r] < Regions.KEPT, "%s is well kept" % r)

	# The random rooms between them, on many nights
	var tpls := []
	for k in KITS:
		tpls.append_array(k.TEMPLATES)
	var bad := []
	var rooms := 0
	for n in SEEDS:
		for region: String in Regions.REGIONS:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("%d %s" % [n, region])
			var plan: Dictionary = Regions.plan(rng, tpls, region)
			Regions.wear_in(plan)
			var last := {}
			for r: Dictionary in plan.rooms:
				rooms += 1
				var d: float = r.get("decay", -1.0)
				if d < 0.0 or d > 1.0:
					bad.append("seed %d %s: %s" % [n, r.name, d])
				if r.link != "":
					var l: Dictionary = Regions._link(r.link)
					var lo: float = minf(Regions.DECAY[l.a], Regions.DECAY[l.b])
					var hi: float = maxf(Regions.DECAY[l.a], Regions.DECAY[l.b])
					if r.tpl.region != "grounds" and (d < lo - 0.001 or d > hi + 0.001):
						bad.append("seed %d %s: %.2f is not between %s and %s" % [n, r.name, d, l.a, l.b])
				elif r.parent >= 0 and d < float(plan.rooms[r.parent].decay) - 0.001:
					bad.append("seed %d %s: better kept than the room before it" % [n, r.name])
	check(bad.is_empty(), "random rooms wear by where they sit (%d rooms on %d nights) %s" % [rooms, SEEDS, bad.slice(0, 3)])

	# A built night: what is on the walls
	gs.reset_all(); gs.pending = "night"; gs.tutorial_seen = true
	gs.force_seed = 20261211
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started: break
		await process_frame
	var by_room := {}
	for c in main.get_children():
		if c is Node3D and c.has_meta("decay"):
			by_room[main._room_at(c.global_position + Vector3(0, 1, 0))] = c
	for r in ["Foyer", "Welcome Hall"]:
		var room: Node3D = by_room.get(r)
		check(room != null, "%s is built" % r)
		if room == null: continue
		var tex := textures_in(room)
		var D = load("res://scripts/dressing.gd")
		var worn := tex.keys().filter(func(t) -> bool: return not D.about(t + "_kept").is_empty())
		check(worn.is_empty(), "%s wears no cracked or stained surface %s" % [r, worn])
		check(room.find_child("Wear", true, false) == null, "%s has no stains or cracks on its walls" % r)
	var deep: Node3D = by_room.get("Cold Storage")
	check(deep != null and deep.find_child("Wear", true, false) != null, "Cold Storage, far in, has its stains")
	gs.reset_all()
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)

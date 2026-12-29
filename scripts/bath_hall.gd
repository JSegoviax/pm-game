extends Node
## Bath No. 3: the old sanatorium's treatment bath, behind the door in the Lab Corridor marked OUT OF
## SERVICE, and what is in it. Jaime, Dec 28: "taking the body down to the lab. the player should then
## have to fight this npc in a boss battle". Two of the Kept carried the man in the raincoat down here
## (stringer_carry.gd) and put him in the water. He has the Trial Keycard on him, so there's no way on
## without him: the Monitor Room, the Iron Key and the crypt are all behind it.
##
## The room is here from the start of the first night, behind a door nobody can open. The compound
## remembers two things about it: "stringer_below", he's in there, and "stringer_beaten". A reporter
## who dies in there leaves him where he is for the next one. A compound where the Monitor Room is
## open already never had him: the keycard is where it always was, and the door stays shut for good.
##
## The fight: the door locks behind the reporter, he gets up (first time, all of it; after that, a
## short one), and stringer_boss.gd takes over. This has the water, the two switches, and what's left
## of him.

const D := preload("res://scripts/dressing.gd")
const P := preload("res://scripts/props.gd")
const MODEL := preload("res://scripts/character_model.gd")
const FITTINGS := preload("res://scripts/fittings.gd")

const NAME := "Bath Hall"
const AT := Vector3(120, 0, 120)
const SIZE := Vector2(12.0, 10.0)
const BELOW := "stringer_below"
const BEATEN := "stringer_beaten"
const KEYCARD := "key_keycard"
const BATH := Rect2(-3.4, -2.0, 5.4, 4.0)      # x and z, from the middle of the room
const PILLARS := [Vector3(2.75, 0, -3.0), Vector3(2.75, 0, 3.0), Vector3(-4.15, 0, -3.0), Vector3(-4.15, 0, 3.0)]
const SWITCHES := [Vector3(-0.7, 0, -4.94), Vector3(-0.7, 0, 4.94)]
const LIES := Vector3(-0.7, 0, 0)              # in the middle of the water
const ENTRY := Vector3(4.7, 0.05, 0)
const RECHARGE := 13.0                         # seconds before a switch can be thrown again
const THROW := 0.35                            # from the hand going up to the current
const SPILLS := 12                             # how many of his puddles there are at once
const SPILL_R := 0.62
const DARK := Color(0.004, 0.030, 0.014)
const TONIGHT := "bath"                        # GameState.flags: "below" or "beaten", as this night has it
const STORY := preload("res://scripts/story_events.gd")
const WEB_SOUND := preload("res://scripts/web_sound.gd")
const CREATURE := preload("res://scripts/creature_model.gd")
const FLASH_HOLDS := 4.5                       # how long the flashgun stops people for

var main: Node3D
var room: Node3D
var door := {}                     # the corridor's side of it
var boss: Node3D
var fighting := false
var _way_out := {}                 # and this side
var _him: Node3D                   # the man himself, face down in the water
var _water: StandardMaterial3D
var _ready_at := [0.0, 0.0]        # GameState.night_time when each switch is ready again
var _lamps := []
var _levers := []
var _spills: MultiMeshInstance3D
var _wet := []                     # where they are
var _next_spill := 0
var _coat: Node3D
var _rings := []                   # what his feet do to the water: two rings, spreading
var _ring_t := 0.0
var _arcs: MeshInstance3D          # the current running over the water
var _arc_t := 0.0
var _arc_n := 0
var _live := 0.0                   # how much longer the water is live, for the look of it


# ---------------------------------------------------------------- whether he's there

## Before anything is built. What the compound remembers is put right with the night: a night comes back
## from its typewriter as it was saved, even if he was carried down or beaten after that.
func settle(loaded: bool) -> void:
	if GameState.mode != "story" or GameState.last_edition != "":
		return
	var tonight := str(GameState.flags.get(TONIGHT, ""))
	if not loaded:
		tonight = ""
		if int(GameState.meta.reporter) > 1:
			# From the second reporter on they've put him down there, whether or not anybody saw. Not in
			# a compound that has the Monitor Room open already: it never had him, and never will
			if GameState.world(BEATEN):
				tonight = "beaten"
			elif not GameState.world("door_monitor_open") and not GameState.world("story_printed") and not STORY.muted:
				tonight = "below"
	_be(tonight)


func _be(tonight: String) -> void:
	if tonight == "":
		GameState.flags.erase(TONIGHT)
	else:
		GameState.flags[TONIGHT] = tonight
	for w: Array in [[BELOW, tonight != ""], [BEATEN, tonight == "beaten"]]:
		if w[1]:
			GameState.remember(w[0])
		elif GameState.world(w[0]):
			GameState.meta.world.erase(w[0])
			GameState.save_meta()


## Whether the room is part of the compound tonight.
static func here() -> bool:
	return GameState.mode == "story" and GameState.last_edition == "" and (GameState.world(BELOW) \
		or (int(GameState.meta.reporter) == 1 and not GameState.world("door_monitor_open") and not STORY.muted))


## He has the keycard. (It's anywhere in the lab's open rooms otherwise: main.gd _spawn_pickups.)
static func holds_card() -> bool:
	return here() and GameState.world(BELOW) and not GameState.world(BEATEN) and not GameState.world("door_monitor_open")


func door_lock() -> Dictionary:
	return {
		"key": "", "flag": BELOW, "style": "bath", "always": true,
		"label": "the door marked OUT OF SERVICE",
		"text": main.SEALED_LOCK.text,
		"before": main.story.line("stringer.sealed_door"),
	}


## They've just taken him down (stringer.gd). The card is on him now, not on the floor somewhere.
func he_is_below() -> void:
	if not here() or GameState.world(BELOW):
		return
	_be("below")
	if holds_card() and not GameState.has_item(KEYCARD):
		main.take_up(KEYCARD)
	_lay_him_in()


# ---------------------------------------------------------------- the room

func build() -> void:
	if not here():
		return
	room = main._room_shell("BathHall", AT, SIZE.x, SIZE.y, "floor_cold", "wall_cold", "ceil_lab", "fluoro", {}, 0.95)
	var tile := D.mat("wall_cold", Vector2(0.6, 4.0))
	var steel := D.mat("steel_dark")
	var copper := D.flat(Color(0.46, 0.26, 0.15))
	# The bath: level with the floor, a pale rim round it, and a hand's depth of water over the lot
	var rim := D.flat(Color(0.60, 0.66, 0.62))
	var c := Vector3(BATH.get_center().x, 0, BATH.get_center().y)
	for s in [-1.0, 1.0]:
		D.box(room, Vector3(BATH.size.x + 0.5, 0.035, 0.25), c + Vector3(0, 0.012, s * (BATH.size.y / 2 + 0.125)), rim)
		D.box(room, Vector3(0.25, 0.035, BATH.size.y), c + Vector3(s * (BATH.size.x / 2 + 0.125), 0.012, 0), rim)
	_water = (D.mat("floor_water", BATH.size) as StandardMaterial3D).duplicate()
	_water.albedo_color = Color(0.62, 0.86, 0.74)
	_water.roughness = 0.22
	_water.metallic = 0.25
	_water.emission_enabled = true
	_water.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	_water.emission_texture = null
	_water.emission_energy_multiplier = 1.0
	_water.emission = DARK
	D.box(room, Vector3(BATH.size.x, 0.03, BATH.size.y), c + Vector3(0, 0.03, 0), _water)
	# The tiled side of it, a hand's breadth down to the water, on the two far edges
	for s in [-1.0, 1.0]:
		D.box(room, Vector3(BATH.size.x, 0.02, 0.10), c + Vector3(0, 0.040, s * (BATH.size.y / 2 - 0.05)), D.flat(Color(0.20, 0.30, 0.27)))
		D.box(room, Vector3(0.10, 0.02, BATH.size.y), c + Vector3(s * (BATH.size.x / 2 - 0.05), 0.040, 0), D.flat(Color(0.20, 0.30, 0.27)))
	for i in 2:
		_rings.append(_ring())
	for p: Vector3 in PILLARS:
		main._solid(room, Vector3(0.6, 4.0, 0.6), p + Vector3(0, 2.0, 0))
		D.box(room, Vector3(0.6, 4.0, 0.6), p + Vector3(0, 2.0, 0), tile)
		D.box(room, Vector3(0.70, 0.22, 0.70), p + Vector3(0, 0.11, 0), steel)
	# Copper down from the ceiling to the bath's head, and the electrodes at both ends
	for z in [-0.9, 0.0, 0.9]:
		D.box(room, Vector3(0.09, 3.7, 0.09), Vector3(-5.86, 1.95, z), copper)
	D.box(room, Vector3(0.09, 0.09, 1.9), Vector3(-5.86, 3.2, 0), copper)
	for i in 2:
		var sw: Vector3 = SWITCHES[i]
		var s := signf(sw.z)
		D.box(room, Vector3(0.07, 0.07, absf(sw.z) - 2.0), Vector3(sw.x + 0.42, 0.05, s * (absf(sw.z) + 2.0) / 2), copper)
		D.box(room, Vector3(0.07, 1.0, 0.07), Vector3(sw.x + 0.42, 0.55, s * 4.93), copper)
		D.box(room, Vector3(0.9, 0.05, 0.10), Vector3(sw.x, 0.05, s * 2.02), D.mat("brass"))
		_switch(i, sw, -s)
	# Two old slipper baths against the far wall, and a bench by the door
	for z in [-3.9, 3.9]:
		main._solid(room, Vector3(1.5, 0.7, 0.8), Vector3(-5.1, 0.35, z))
		D.box(room, Vector3(1.5, 0.52, 0.8), Vector3(-5.1, 0.40, z), D.flat(Color(0.62, 0.64, 0.60)))
		D.box(room, Vector3(1.3, 0.04, 0.6), Vector3(-5.1, 0.655, z), D.flat(Color(0.10, 0.11, 0.10)))
		for x in [-5.7, -4.5]:
			D.box(room, Vector3(0.10, 0.16, 0.5), Vector3(x, 0.08, z), steel)
	main._solid(room, Vector3(1.7, 0.45, 0.45), Vector3(4.6, 0.22, -4.6))
	P.bench(room, Vector3(4.6, 0, -4.6), Vector3(1.7, 0.45, 0.45), "steel")
	P.W.paint(room, Vector3(-2.3, 2.85, -4.97), Vector3(0, 0, 1), ["BATH NO. 3"], 0.060, Color(0.03, 0.10, 0.12))
	P.W.paint(room, Vector3(1.0, 2.85, 4.97), Vector3(0, 0, -1), ["CURRENT", "KEEP DRY"], 0.055, Color(0.40, 0.05, 0.04))
	main._light(room, Vector3(-0.7, 3.4, 0), Color(0.78, 0.96, 0.88), 1.25, 9.5, true)
	main._light(room, Vector3(3.6, 3.4, 0), Color(0.80, 0.92, 0.95), 0.7, 6.0)
	# Two pictures for the whole fight, so it isn't cut to pieces: one from over the door, with the bath,
	# both switches and both lamps in it, and the same from the far end for the half by the door
	var over: Camera3D = main._camera(room, Vector3(5.6, 3.6, 0), Vector3(-1.9, 0.35, 0), 64.0)
	var door_cam: Camera3D = main._camera(room, Vector3(-5.6, 3.6, 0), Vector3(1.9, 0.35, 0), 64.0)
	main._zone(room, NAME, Vector3(-6, -1, -5), Vector3(0.1, 4, 5), over, true)
	for z: Array in [[-2.4, 2.4], [-5.0, -2.4], [2.4, 5.0]]:   # behind the pillars the planner finds one of its own
		main._zone(room, NAME, Vector3(0.1, -1, z[0]), Vector3(6, 4, z[1]), door_cam, true)
	main._bounds[NAME] = AABB(AT + Vector3(-6, -1, -5), Vector3(12, 5, 10))
	var back: Array = main._slot_return(NAME)
	_way_out = main._door(room, Vector3(5.94, 0, 0), back[0], back[1], "Lab Corridor", {"style": "steel"})
	if GameState.world(BEATEN):
		_drain(true)
		_leave_coat()
	elif GameState.world(BELOW):
		_lay_him_in()


## A knife switch on a steel board: up is off. Its lamp is green when it can be thrown.
func _switch(i: int, at: Vector3, into: float) -> void:
	D.box(room, Vector3(0.74, 1.0, 0.12), at + Vector3(0, 1.45, 0.06 * into), D.mat("steel_dark"))
	for x in [-0.12, 0.12]:
		D.box(room, Vector3(0.05, 0.26, 0.10), at + Vector3(x, 1.30, 0.15 * into), D.mat("brass"))
	var lever := Node3D.new()
	main.add_child(lever)
	lever.global_position = AT + at + Vector3(0, 1.22, 0.16 * into)
	for x in [-0.12, 0.12]:
		D.box(lever, Vector3(0.035, 0.44, 0.03), Vector3(x, 0.22, 0), D.flat(Color(0.62, 0.34, 0.18)))
	D.box(lever, Vector3(0.34, 0.06, 0.06), Vector3(0, 0.45, 0), D.flat(Color(0.10, 0.09, 0.09)))
	D.merge(lever)
	lever.rotation.x = 0.35 * into
	_levers.append([lever, into])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.25, 0.95, 0.35)
	var bulb := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.10, 0.10, 0.05)
	bulb.mesh = bm
	bulb.material_override = m
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(bulb)
	bulb.global_position = AT + at + Vector3(0, 1.84, 0.13 * into)
	_lamps.append(m)
	main._add_interactable(func() -> Vector3: return AT + at + Vector3(0, 0, 0.35 * into), 1.35,
		func() -> String: return "Throw the switch" if _can_throw(i) else ("Wait for the green lamp" if fighting else ""),
		func() -> void: throw(i))


# ---------------------------------------------------------------- the water

func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x - AT.x, p.z - AT.z)


## Whether someone standing at `p` has their feet in it: the bath, or one of the puddles he leaves.
func wet(p: Vector3, near := 0.0) -> bool:
	var q := _flat(p)
	if BATH.grow(near).has_point(q) and not GameState.world(BEATEN):
		return true
	return _wet.any(func(w: Vector2) -> bool: return w.distance_to(q) < SPILL_R)


func nearest_in_bath(p: Vector3, past := 0.0) -> Vector3:
	var b := BATH.grow(past)
	return Vector3(clampf(p.x - AT.x, b.position.x, b.end.x) + AT.x, p.y, clampf(p.z - AT.z, b.position.y, b.end.y) + AT.z)


## Out of the bath he drips a pool wherever he stands.
func he_is_at(p: Vector3, stage: int) -> void:
	var q := _flat(p)
	if stage == 0 or BATH.has_point(q) or _wet.any(func(w: Vector2) -> bool: return w.distance_to(q) < SPILL_R * 0.55):
		return
	if _spills == null:
		_spills = _puddles()
	if _wet.size() < SPILLS:
		_wet.append(q)
	else:
		_wet[_next_spill] = q
	var i := _next_spill
	_next_spill = (_next_spill + 1) % SPILLS
	_spills.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q.x * 3.0).scaled(Vector3(SPILL_R * 2.3, 1, SPILL_R * 2.3)), Vector3(p.x, AT.y + 0.024 + 0.0008 * i, p.z)))
	_spills.multimesh.visible_instance_count = _wet.size()


func _puddles() -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.orientation = PlaneMesh.FACE_Y
	var mat: StandardMaterial3D = (FITTINGS._puddle_mat() as StandardMaterial3D).duplicate()
	mat.albedo_color = Color(0.34, 0.52, 0.42)
	q.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = SPILLS
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.name = "BathSpills"
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(n)
	return n


func _can_throw(i: int) -> bool:
	return fighting and boss != null and boss.is_target() and GameState.night_time >= float(_ready_at[i])


## The switch goes over: a moment, and then everything standing in water has it.
func throw(i: int) -> void:
	if not _can_throw(i):
		if fighting:
			Sfx.play_at("ui_deny", AT + SWITCHES[i], -6.0)
		return
	_ready_at[i] = GameState.night_time + RECHARGE
	main.player.try_door(THROW)
	var l: Array = _levers[i]
	create_tween().tween_property(l[0], "rotation:x", 2.6 * float(l[1]), THROW * 0.8)
	Sfx.play_at("chain", AT + SWITCHES[i], -6.0)
	GameState.log_event("stringer_switch", {"which": i})
	await get_tree().create_timer(THROW, false).timeout
	if not fighting:
		return
	Sfx.play_at("shock", AT + SWITCHES[i], 0.0)
	_live = 1.3
	_arc_t = 0.0
	if boss != null and wet(boss.global_position, 0.45):
		boss.shock()
	if wet(main.player.global_position):
		main.player.take_hit(boss.global_position if boss != null else AT, 1)
	create_tween().tween_property(l[0], "rotation:x", 0.35 * float(l[1]), 2.0).set_delay(RECHARGE - 2.2)


func _process(delta: float) -> void:
	if room == null:
		return
	for i in _lamps.size():
		var c := Color(0.25, 0.95, 0.35) if GameState.night_time >= float(_ready_at[i]) else Color(0.75, 0.12, 0.08)
		if (_lamps[i] as StandardMaterial3D).albedo_color != c:
			(_lamps[i] as StandardMaterial3D).albedo_color = c
	_ripple(delta)
	if _live > 0.0:
		_live = maxf(0.0, _live - delta)
		# One long swell of light, not a flicker
		var u := sin(PI * clampf(_live / 1.3, 0.0, 1.0)) * (0.35 if GameState.settings.get("less_flash", false) else 1.0)
		_water.emission = DARK.lerp(Color(0.16, 0.34, 0.42), u)
		_arc(delta)


## Blue-white threads from the electrodes to whoever is standing in it, for as long as it's live. They
## jump a few times a second; with Settings > Reduce flashing on they're drawn once and fade.
func _arc(delta: float) -> void:
	_arc_t -= delta
	_make_arcs()
	_arcs.visible = _live > 0.12
	if _arc_t > 0.0 or not _arcs.visible:
		return
	_arc_t = 9.0 if GameState.settings.get("less_flash", false) else 0.14
	_arc_n += 1
	var im: ImmediateMesh = _arcs.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := AT.y + 0.06
	var to := AT + LIES
	if boss != null and wet(boss.global_position, 0.45):
		to = boss.global_position
	for i in 6:
		var h := absi(hash("arc%d:%d" % [_arc_n, i]))
		var from := AT + Vector3(LIES.x - 0.4 + 0.16 * (h % 6), 0, 1.95 * (1.0 if i % 2 == 0 else -1.0))
		var a := Vector3(from.x, y, from.z)
		for k in 6:
			var u := (k + 1) / 6.0
			var b := from.lerp(to, u) + (Vector3(((h >> k) % 7) - 3, 0, ((h >> (k + 3)) % 7) - 3) * 0.10 if k < 5 else Vector3.ZERO)
			b.y = y
			var side := (b - a).cross(Vector3.UP).normalized() * 0.022
			for v: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
				im.surface_add_vertex(v)
			a = b
	im.surface_end()


func _make_arcs() -> void:
	if _arcs != null:
		return
	_arcs = MeshInstance3D.new()
	_arcs.name = "BathArcs"
	_arcs.mesh = ImmediateMesh.new()
	_arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.80, 0.93, 1.0)
	_arcs.material_override = m
	main.add_child(_arcs)


## What nobody has seen yet, drawn once while the door locks behind the reporter: a few millimetres of
## the current, and under the floor his glass eye, the leaves of its shutter and a ring on the water. A browser stops to
## compile what each of them needs (half a second or more), and now it does that here, one at a time,
## and not when he looks at you or the first switch goes over. Gives back the one that stood in for
## him, hidden: what was compiled is kept only for as long as something uses it.
func _first_sight() -> Node3D:
	var tree := get_tree()
	_make_arcs()
	var im: ImmediateMesh = _arcs.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3.ZERO, Vector3(0.004, 0, 0), Vector3(0, 0, 0.004)]:
		im.surface_add_vertex(AT + LIES + Vector3(0, 0.047, 0) + v)
	im.surface_end()
	_arcs.visible = true
	await tree.process_frame
	await tree.process_frame
	_arcs.visible = false
	var him: Node3D = CREATURE.new()
	main.add_child(him)
	him.build_stringer()
	him.global_position = AT + LIES + Vector3(0, -2.6, 0)
	main.story.beats._share_layers(him)
	await tree.process_frame
	await tree.process_frame
	him.lids(1.0)
	await tree.process_frame
	await tree.process_frame
	him.visible = false
	var ring: MeshInstance3D = _rings[0]
	ring.global_position = AT + LIES + Vector3(0, -0.2, 0)
	ring.visible = true
	await tree.process_frame
	await tree.process_frame
	ring.visible = false
	return him


## One flat ring, a metre across, drawn on the water where he stands.
func _ring() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var a := TAU * i / 14.0
		var b := TAU * (i + 1) / 14.0
		var p := [Vector3(cos(a), 0, sin(a)), Vector3(cos(b), 0, sin(b))]
		for v: Vector3 in [p[0] * 0.5, p[1] * 0.5, p[1] * 0.44, p[0] * 0.5, p[1] * 0.44, p[0] * 0.44]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.55, 0.75, 0.68, 0.0)
	var n := MeshInstance3D.new()
	n.name = "BathRing"
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	main.add_child(n)
	return n


func _ripple(delta: float) -> void:
	var on: bool = boss != null and is_instance_valid(boss) and BATH.has_point(_flat(boss.global_position))
	_ring_t += delta * (1.0 if on and boss.velocity.length() > 0.1 else 0.45)
	for i in _rings.size():
		var n: MeshInstance3D = _rings[i]
		var u := fposmod(_ring_t / 1.6 + i * 0.5, 1.0)
		if u < float(n.get_meta("u", 1.0)):
			n.visible = on   # each ring starts where he is now, and stays there
			if on:
				n.global_position = Vector3(boss.global_position.x, AT.y + 0.052, boss.global_position.z)
		n.set_meta("u", u)
		if n.visible:
			n.scale = Vector3.ONE * (0.7 + 1.9 * u)
			(n.material_override as StandardMaterial3D).albedo_color.a = 0.30 * (1.0 - u)


## The flash went off (stringer_boss.gd). `hit`: into the reporter's eyes.
func flash(hit: bool) -> void:
	main.hud.white_out(1.0 if hit else 0.22, 2.3 if hit else 0.5)


# ---------------------------------------------------------------- the fight

## What he says. His own words, over the noise of it: nothing stops for them.
func voice(line: String, seconds: float) -> void:
	var t: String = main.story.line(line) if main.story != null else ""
	if t != "":
		main.hud.show_message(t, seconds, "stringer")


func on_room(name_: String) -> void:
	if name_ == NAME and room != null and GameState.world(BELOW) and not GameState.world(BEATEN) and not fighting:
		begin()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


const BLINK := 1.5   # seconds: the first one is slow enough to be looked at


func begin() -> void:
	fighting = true
	var pl: Node3D = main.player
	var beats: Node = main.story.beats
	var before: bool = GameState.world("stringer_met")
	GameState.remember("stringer_met")
	GameState.log_event("stringer_fight", {"again": before})
	while main._busy:
		await get_tree().process_frame
	pl.frozen = true
	main.shut_door(_way_out, "bath")
	WEB_SOUND.hold(get_tree(), 3.0)
	await _wait(0.4)
	var mid := AT + LIES
	if not before:
		beats.cut(mid + Vector3(2.7, 0.85, 1.9), mid + Vector3(0, 0.05, 0), 5.0, 46.0)
		main.hud.show_message(main.story.line("stringer.bath.first"), 3.2)
	var stand_in: Node3D = await _first_sight()
	WEB_SOUND.release(true, WEB_SOUND.SCENE, 1.0)
	Sfx.play_at("lock_turn", AT + Vector3(5.9, 1.2, 0), -2.0)
	if not before:
		await _wait(3.2)
	# Down he goes. Then the water comes up over something
	Sfx.play_at("well_splash", mid, -6.0)
	if _him != null:
		create_tween().tween_property(_him, "global_position:y", AT.y - 0.75, 1.1)
	await _wait(1.2)
	if _him != null:
		_him.queue_free()
		_him = null
	main._spawn_resident({"id": "stringer", "kind": "stringer", "room": NAME, "chance": 1.0, "threshold": 0, "turn": ""}, mid + Vector3(0, -2.6, 0), -PI / 2)
	main.interactables.pop_back()   # there's no talking to him, and no shoving him
	boss = main.residents[-1]
	boss.hall = self
	beats._share_layers(boss)
	stand_in.queue_free()
	boss.rise()
	Sfx.play_at("breath", mid, 0.0, 0.6)
	beats.cut(mid + Vector3(3.3, 0.75, 0.9), mid + Vector3(0, 1.25, 0), 6.0, 58.0)
	var up := create_tween()
	up.tween_property(boss, "global_position:y", AT.y + 0.02, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Sfx.play_at("well_splash", mid, 0.0, 0.7)
	if not before:
		await _wait(3.5)      # all the way up, and nobody says anything
		# Close, on the camera in his face. It blinks
		var face: Vector3 = boss._body.lens_point()
		var way: Vector3 = (-boss.global_basis.z).rotated(Vector3.UP, 0.22)
		beats.cut(face + way * 0.62 + Vector3(0, -0.07, 0), face, 6.0, 30.0)
		_eye_to_eye()
		await _wait(0.9)
		boss.blink(BLINK)
		await _wait(0.4)
		main.hud.show_message(main.story.line("stringer.bath.blinks"), 3.2)
		await _wait(2.7)
		main.hud.show_message(main.story.line("stringer.bath.wink"), 2.2, "reporter")
		await _wait(1.9)
		beats.cut(mid + Vector3(3.3, 0.75, 0.9), mid + Vector3(0, 1.45, 0), 3.0, 58.0)
	else:
		await _wait(1.7)
	voice("stringer.boss.first", 2.4)
	await _wait(0.9)
	beats.end_cut()
	pl.frozen = false
	GameState.hold_attacks(1.2)
	boss.begin()


## He sways. The close shot stays on his eye, so that it's the rest of him that moves.
func _eye_to_eye() -> void:
	var cam: Camera3D = main.story.beats._cut_cam
	var off: Vector3 = cam.global_position - boss._body.lens_point()
	var until: float = GameState.night_time + 5.9
	while boss != null and cam.current and GameState.night_time < until and boss.doing == boss.Doing.RISING:
		var eye: Vector3 = boss._body.lens_point()
		cam.global_position = cam.global_position.lerp(eye + off, 0.12)
		cam.look_at(eye + Vector3(0, -0.012, 0), Vector3.UP)
		await get_tree().process_frame


## He has had enough. He goes down where he stands, and the water has him.
func beaten() -> void:
	fighting = false
	_be("beaten")
	GameState.flags["picked_" + KEYCARD] = true   # it isn't anywhere else tonight
	GameState.log_event("stringer_beaten", {})
	var at := Vector3(boss.global_position.x, AT.y, boss.global_position.z)
	GameState.meta["stringer_coat"] = [snappedf(at.x, 0.01), snappedf(at.z, 0.01)]
	GameState.save_meta()
	var pl: Node3D = main.player
	pl.frozen = true
	await _wait(0.5)
	# Down on his knees, from as near to in front of him as the walls and pillars allow
	var way: Vector3 = ((AT + LIES - at) * Vector3(1, 0, 1)).normalized()
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0, -2.0]:
		var w: Vector3 = (-boss.global_basis.z).rotated(Vector3.UP, a)
		if (main._bounds[NAME] as AABB).grow(-0.4).has_point(at + w * 2.9 + Vector3(0, 1, 0)) and main._clear_line(at + w * 0.8, at + w * 2.9) \
				and w.angle_to((main.player.global_position - at) * Vector3(1, 0, 1)) > 0.35:   # and not from behind the reporter
			way = w
			break
	main.story.beats.cut(at + way * 2.9 + Vector3(0, 0.95, 0), at + Vector3(0, 0.95, 0), 6.0, 50.0)
	await _wait(1.0)
	voice("stringer.boss.last", 4.0)
	await _wait(2.2)
	Sfx.play_at("breath", at, -4.0, 0.8)
	var b := boss
	var t := create_tween()
	t.tween_property(b, "global_position:y", AT.y - 1.6, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished
	b.doing = b.Doing.GONE
	main.residents.erase(b)
	b.queue_free()
	boss = null
	_leave_coat()
	await _wait(0.5)
	main.story.beats.end_cut()
	pl.frozen = false
	_drain(false)
	# What he had on him
	for item in [KEYCARD, "flash_gun"]:
		if item == KEYCARD and (GameState.world("door_monitor_open") or GameState.has_item(KEYCARD)):
			continue
		var s := 1.0 if item == KEYCARD else -1.0
		var where: Vector3 = main.rest_spot(NAME, at, [Vector3(0.6 * s, 0, 0.35), Vector3(0.6 * s, 0, -0.6), Vector3(0.9 * s, 0, 0), Vector3(0, 0, 0.9 * s), Vector3(1.6 * s, 0, 0.8), Vector3(-1.6 * s, 0, 0.8)])
		where.y = AT.y + 0.06
		main._pickup("", where, Vector3.ZERO, GameState.leave_on_floor({"id": item}, where))
	await _wait(0.8)
	main.open_door(_way_out)
	Sfx.play_at("lock_turn", AT + Vector3(5.9, 1.2, 0), -2.0)
	main.hud.show_message(main.story.line("stringer.bath.over"), 4.0)


## The plug is out: the bath is empty tile, and the puddles dry.
func _drain(at_once: bool) -> void:
	_wet = []
	if _spills != null:
		_spills.multimesh.visible_instance_count = 0
	var dry := Color(0.16, 0.19, 0.17)
	if at_once:
		_water.albedo_color = dry
		_water.emission = Color(0, 0, 0)
		_water.metallic = 0.0
		_water.roughness = 0.9
		return
	var t := create_tween().set_parallel()
	t.tween_property(_water, "albedo_color", dry, 3.0)
	t.tween_property(_water, "emission", Color(0, 0, 0), 3.0)
	t.tween_property(_water, "metallic", 0.0, 3.0)
	t.tween_property(_water, "roughness", 0.9, 3.0)


# ---------------------------------------------------------------- his flashgun

## Used by the reporter: everyone hostile in the room stops where they stand.
func use_flash() -> void:
	var id := "flash_gun"
	GameState.wear[id] = int(GameState.wear.get(id, 1)) - 1
	var left := int(GameState.wear[id])
	if left <= 0:
		GameState.remove_item(id)
	var pl: Node3D = main.player
	Sfx.play_at("pan_pop", pl.global_position, 0.0)
	main.hud.white_out(0.55, 0.9)
	var n := 0
	for r in main.residents:
		if is_instance_valid(r) and r.is_hostile() and main._room_at(r.global_position) == main._room and r.has_method("stagger"):
			r.stagger(pl.global_position, FLASH_HOLDS)
			n += 1
	GameState.log_event("flash_gun", {"stopped": n, "bulbs": left})
	main.hud.show_message("White light, from wall to wall. %s" % ("Two bulbs left." if left == 2 else ("One bulb left." if left == 1 else "That was the last bulb.")), 2.5)


## What's in there to fight him with.
func stock() -> void:
	if room == null or GameState.world(BEATEN):
		return
	main._pickup("rounds#bath", AT + Vector3(4.3, 0.48, -4.6))
	main._pickup("bandages#bath", AT + Vector3(5.0, 0.48, -4.6))


## The bath drawn again and him back in it (Debug only: he's beaten once in a compound).
func refill() -> void:
	_water.albedo_color = Color(0.62, 0.86, 0.74)
	_water.emission = DARK
	_water.metallic = 0.25
	_water.roughness = 0.22
	_ready_at = [0.0, 0.0]
	if _coat != null:
		_coat.queue_free()
		_coat = null
		main.interactables.erase(main.eggs.entries.get("stringer_notes"))
		main.eggs.entries.erase("stringer_notes")
	_lay_him_in()


# ---------------------------------------------------------------- the man himself

func _lay_him_in() -> void:
	if room == null or _him != null or GameState.world(BEATEN):
		return
	_him = MODEL.new()
	_him.name = "InTheBath"
	main.add_child(_him)
	_him.build_reporter(0, false, {"coat": "yellow rain slicker", "coat_color": Color(0.74, 0.60, 0.14), "long_coat": true,
		"belt": false, "hood": true, "hat": "none", "hair": "short", "facial_hair": "stubble", "scarf": false, "camera": false})
	_him.show_part("Book", false)
	_him.rotation.y = 0.9
	_him.lie_as("fall_kneel", 4.4)
	var mid: Vector3 = (_him.hips.global_position + _him.head_point()) * 0.5
	_him.global_position += (AT + LIES - mid) * Vector3(1, 0, 1)
	_him.global_position.y = AT.y - 0.03


## His coat, where he went down, for good: and his notebook in the pocket of it.
func _leave_coat() -> void:
	var at: Array = GameState.meta.get("stringer_coat", [AT.x + LIES.x, AT.z + LIES.z])
	var p := Vector3(float(at[0]), AT.y, float(at[1]))
	_coat = Node3D.new()
	_coat.name = "StringersCoat"
	main.add_child(_coat)
	_coat.global_position = p
	var y := D.flat(Color(0.56, 0.43, 0.10))
	var dark := D.flat(Color(0.34, 0.26, 0.07))
	for q: Array in [[Vector3(0, 0.05, 0), Vector3(0.62, 0.07, 0.50), 0.3], [Vector3(0.16, 0.10, -0.08), Vector3(0.36, 0.07, 0.34), 0.9], [Vector3(-0.36, 0.04, 0.12), Vector3(0.46, 0.05, 0.16), -0.5],
			[Vector3(0.36, 0.04, 0.24), Vector3(0.44, 0.05, 0.15), 0.7], [Vector3(-0.05, 0.12, -0.24), Vector3(0.28, 0.10, 0.22), 0.1]]:
		D.box(_coat, q[1], q[0], y if (q[0] as Vector3).x < 0.2 else dark, Vector3(0, q[2], 0))
	D.box(_coat, Vector3(0.16, 0.11, 0.11), Vector3(0.02, 0.20, -0.02), D.flat(Color(0.07, 0.07, 0.08)))
	D.box(_coat, Vector3(0.055, 0.055, 0.05), Vector3(0.02, 0.20, -0.09), D.flat(Color(0.22, 0.30, 0.34)))
	D.box(_coat, Vector3(0.07, 0.012, 0.05), Vector3(-0.12, 0.10, 0.10), D.flat(Color(0.88, 0.86, 0.78)))
	D.merge(_coat)
	main.eggs._add("stringer_notes", p, 1.0, func() -> String: return "Search the raincoat", func() -> void:
		GameState.log_event("stringer_notes", {})
		await main.eggs._read("stringer_notes"))

extends "res://scripts/story_beats.gd"
## The longer beats of the Lab, the Crypt and the Grounds, and the compound's answer to a door left
## open (story spec, package 7). story_beats.gd holds the helpers and the house's beats; the runner
## makes one of these, which has both.
##
##   L01 going down        the floors pass, and the speakers give out half way
##   L02 on the screen     the Keeper walks through the room just left
##   L03 the red lamp      he turns a key behind a door, and the lamp over it goes red
##   L06 what you left     a typewriter with nobody's hurry in it, before the last reporter is seen
##   L07 ten is up         a strap gives, behind you, as the forms go in the notebook
##   C01 the skull         one falls across the room, and the blind ones go to it
##   C02, C03 the seals    the hymn drops a tone for each; at the third it stops, for one second
##   X03 the barred door   from reporter three: a door someone opened is barred from inside
##   G01 to G03            the river, the small stone and the bell rope

const FLOORS := 4                # lights that pass in the lift
const RIDE := 5.4                # seconds in the dark, with the ride's own fades around it
const SHUT_FOR := 40.0           # how long L03's door stays locked
const BARRED := "keeper_bar"     # tonight's barred door, in GameState.flags (so a paused night keeps it)

var _ride: Control
var _on_screen: Node3D           # L02's Keeper, while he's walking
var _shut: Dictionary = {}       # L03's door, while it's shut
var _shut_until := 0.0
var _keys_at := 0.0


func _process(delta: float) -> void:
	super(delta)
	if _on_screen != null and is_instance_valid(_on_screen):
		_walk_past(delta)
	if not _shut.is_empty() and GameState.night_time >= _shut_until:
		if str(_shut.get("shut", "")) == "keys":   # the way out may have shut it for good since (last_walk.gd)
			main.open_door(_shut)
		_shut = {}


# ---------------------------------------------------------------- L01 going down

## The first ride down in a night: the lights of the floors go up past the cage, and the voice that
## fills the house stops in the middle of a word. Below here nobody is pretending to be a church.
func beat_going_down(_s: Dictionary, _ctx: Dictionary) -> void:
	main.ride_hold = RIDE
	await _wait(0.5)   # the ride's own fade to black
	_ride = _Lift.new()
	_ride.name = "StoryRide"
	_ride.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ride.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud._fade.add_sibling(_ride)   # over the black, under the words
	_ride.modulate.a = 0.0
	_ride.create_tween().tween_property(_ride, "modulate:a", 1.0, 0.4)
	var t := _ride.create_tween()
	t.tween_property(_ride, "way", 1.0, RIDE - 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Sfx.play("speaker", -8.0)
	main.hud.show_message(_line("ashgrove.lift"), 2.3, "ashgrove_speakers")
	await _wait(2.4)
	Sfx.play("speaker_cut", 0.0)
	main.hud.show_message(_line("lift.quiet"), 2.4)
	await _wait(RIDE - 3.4)
	if is_instance_valid(_ride):
		var o := _ride.create_tween()
		o.tween_property(_ride, "modulate:a", 0.0, 0.4)
		o.tween_callback(_ride.queue_free)


## The cage from inside: brick going up past the bars, and a floor's light every so often.
class _Lift extends Control:
	var way := 0.0:
		set(v):
			way = v
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color.BLACK)
		var run := way * h * (FLOORS + 0.6)
		var course := h / 15.0
		for i in 17:
			var y := fposmod(i * course - run, h + course) - course
			var glow := 0.0
			for f in FLOORS:
				glow += maxf(0.0, 1.0 - absf(y - (h * (1.3 + f) - run)) / (h * 0.42))
			var c := Color(0.075, 0.06, 0.05).lerp(Color(0.42, 0.29, 0.15), clampf(glow, 0.0, 1.0))
			draw_rect(Rect2(w * 0.2, y, w * 0.6, course - 1.5), c)
		for f in FLOORS:
			# The light over each landing's gate: the lower ones are the lab's, white and cold
			var y := h * (1.3 + f) - run
			var lamp := Color(1.0, 0.78, 0.45) if f < 2 else Color(0.75, 0.92, 1.0)
			for k in 4:
				draw_rect(Rect2(w * 0.5 - 26 - k * 9, y - 5 - k * 5, 52 + k * 18, 10 + k * 10), Color(lamp, 0.16))
			draw_rect(Rect2(w * 0.5 - 20, y - 3, 40, 6), lamp)
		for i in 9:
			draw_rect(Rect2(w * (0.2 + i * 0.075) - 1.5, 0, 3, h), Color(0.02, 0.02, 0.02))
		draw_rect(Rect2(0, 0, w * 0.2, h), Color(0.012, 0.012, 0.014))
		draw_rect(Rect2(w * 0.8, 0, w * 0.2, h), Color(0.012, 0.012, 0.014))


# ---------------------------------------------------------------- L02 you're on the screen

## One screen shows the reporter. The other shows the Lab Corridor, which they've just left, and the
## Keeper walks down it with his keys. It isn't really him on the hunt: a figure, only on the glass.
func beat_on_the_screen(_s: Dictionary, ctx: Dictionary) -> void:
	var feeds: Array = main._feeds.filter(func(f) -> bool: return not f.you)
	var real: bool = main.keeper != null and is_instance_valid(main.keeper) and main.keeper.room == "Lab Corridor"
	var zone: Array = main.zones.filter(func(z) -> bool: return z.room == "Lab Corridor")
	if feeds.is_empty() or zone.is_empty() or real:
		return
	feeds[0]["held"] = _sees_the_walk(zone.map(func(z) -> Camera3D: return z.camera))
	_on_screen = Node3D.new()
	_on_screen.name = "OnTheScreen"
	main.add_child(_on_screen)
	_on_screen.global_position = main.LAB_HALL + Vector3(0.1, 0.02, 1.6)
	var body: Node3D = CREATURE.new()
	_on_screen.add_child(body)
	body.build_keeper()
	body.gait.walk = "walk_large"
	body.gait.stretch = 1.0
	_on_screen.rotation.y = 0.0   # down the corridor, toward the camera
	_keys_at = 0.0
	GameState.log_event("on_the_screen", {})
	await _wait(0.6)
	if str(main._room) == "Monitor Room" and not main.hostile_here():
		# The cut: the screen itself, close, past whoever sits in front of it
		var glass: Transform3D = feeds[0].glass
		var out := glass.basis.z.normalized()
		if out.dot(main.MONITOR - glass.origin) < 0.0:
			out = -out
		hold_player(3.0)
		cut(glass.origin + out * 1.12 + out.cross(Vector3.UP) * 0.3 + Vector3(0, 0.12, 0), glass.origin, 3.9, 46.0)
	main.hud.show_message(_line("screen.keeper"), 3.5)
	await _wait(3.4)
	var who := calm("observer", "Monitor Room")
	if who != null and str(main._room) == "Monitor Room":
		main.hud.show_message(_line("observer.keeper"), 4.5, "observer")
	await _wait(3.2)
	feeds[0].erase("held")
	if is_instance_valid(_on_screen):
		_on_screen.queue_free()
	_on_screen = null


## The corridor's camera that has the most of his walk in it: on some nights a door has one of its own,
## and that one would show an empty wall.
func _sees_the_walk(cams: Array) -> Camera3D:
	var best: Camera3D = cams[0]
	var most := -1.0
	for c: Camera3D in cams:
		var seen := 0.0
		for i in 6:
			var at: Vector3 = main.LAB_HALL + Vector3(0.1, 1.2, 1.6 - 1.1 * i)
			if main._cam_sees(c, at):
				seen += 1.0 + clampf(6.0 - c.global_position.distance_to(at), 0.0, 6.0) * 0.05   # and the nearer he comes, the better
		if seen > most:
			most = seen
			best = c
	return best


func _walk_past(delta: float) -> void:
	if str(main._room) == "Lab Corridor":
		_on_screen.queue_free()   # they've gone back out to look, and there's nobody there
		_on_screen = null
		return
	var body: Node3D = _on_screen.get_child(0)
	_on_screen.global_position.z -= delta * 1.38
	_on_screen.set_meta("w", float(_on_screen.get_meta("w", 0.0)) + delta * 1.38 * body.stride_rate())
	body.lumber(float(_on_screen.get_meta("w")), true, delta)
	_keys_at -= delta
	if _keys_at <= 0.0:
		_keys_at = 1.5
		Sfx.play("keys", -20.0)


# ---------------------------------------------------------------- L03 the red lamp

## Somewhere he hasn't caught up with yet, he turns a key: a door ahead of the reporter locks, the lamp over it goes
## red, and the keys move on behind it. There's always another way out of the room, and he takes the
## lock off again before long, so nobody is ever shut in.
func beat_red_lamp(_s: Dictionary, _ctx: Dictionary) -> void:
	var d := _door_to_shut()
	if d.is_empty():
		return
	Sfx.play_at("lock_turn", d.pos, 2.0)
	main.shut_door(d, "keys")
	_shut = d
	_shut_until = GameState.night_time + SHUT_FOR
	GameState.log_event("door_shut", {"room": str(main._room), "to": str(d.room)})
	await _wait(0.7)
	Sfx.play_at("keys", d.pos, -6.0)
	main.hud.show_message(_line("keeper.lamp"), 4.0)


## A door of this room he could lock: one that works, with no lock of its own to come, at least two
## metres off, and never the only way out. The farthest from the reporter: the way they were going.
func _door_to_shut() -> Dictionary:
	var room := str(main._room)
	var b: AABB = main._bounds.get(room, AABB())
	var p: Vector3 = main.player.global_position
	var open: Array = main.door_dicts.filter(func(d) -> bool:
		return b.has_point(d.pos + d._inward * 0.7 + Vector3(0, 0.5, 0)) and str(d.room) != "" and not d.has("shut") \
			and str(d.get("style", "")) not in ["hole", "lift", "gate", "sealed"] and not d.has("ride") \
			and (not d.has("flag") or GameState.world(str(d.flag))) and not d.get("hidden", false))
	if open.size() < 2:
		return {}
	var far := open.filter(func(d) -> bool: return (d.pos as Vector3).distance_to(p) > 2.0 and not main.is_safe_room(str(d.room)))
	far.sort_custom(func(x, y) -> bool: return (x.pos as Vector3).distance_to(p) > (y.pos as Vector3).distance_to(p))
	return far[0] if not far.is_empty() else {}


# ---------------------------------------------------------------- L06 what you left behind

## From reporter two: keys, one at a time, a long way apart. The last reporter is still writing it.
func beat_typing(_s: Dictionary, _ctx: Dictionary) -> void:
	for wait: float in [0.0, 0.9, 1.3, 0.7, 1.6]:
		await _wait(wait)
		Sfx.play("type_key", -13.0, 0.82)
	await _wait(0.8)
	Sfx.play("type_bell", -18.0, 0.9)


# ---------------------------------------------------------------- L07 ten is up

## The forms go in the notebook, and a strap gives. Heard first, then seen.
func beat_ten(_s: Dictionary, _ctx: Dictionary) -> void:
	var up: Array = residents_in("Trial Ward").filter(func(r) -> bool:
		return r.kind == "subject" and not r.is_hostile() and not r.is_down())
	if up.is_empty():
		return
	var p: Vector3 = main.player.global_position
	up.sort_custom(func(x, y) -> bool: return x.global_position.distance_to(p) > y.global_position.distance_to(p))
	var ten: Node3D = up[0]
	Sfx.play_at("strap", ten.global_position, 3.0)
	await _wait(0.8)
	main.hud.show_message(_line("ward.ten"), 3.5)
	await _wait(0.5)
	if is_instance_valid(ten) and not ten.is_hostile() and not ten.is_dead():
		ten.provoked = true
		ten._wake()   # up from the gurney first, and then he turns
		GameState.log_event("ten_is_up", {"who": str(ten.resident_id)})


# ---------------------------------------------------------------- C01 the skull

## A skull comes off its shelf, across the room from the reporter. Every blind one goes to it.
func beat_skull(_s: Dictionary, ctx: Dictionary) -> void:
	var room := str(ctx.get("room", main._room))
	var b: AABB = main._bounds.get(room, AABB())
	var p: Vector3 = main.player.global_position
	var from := Vector3.ZERO
	var best := -1.0
	var shelves: Array = []
	if room == "Ossuary":
		shelves = main.puzzles._niche_spots().map(func(s) -> Vector3: return s[0] + s[1] * 0.25)
	else:
		for f: Vector3 in main._floor_points(room):
			shelves.append(Vector3(f.x, b.position.y + 1.0, f.z))
	for at: Vector3 in shelves:
		var d := Vector2(at.x - p.x, at.z - p.z).length()
		if d > best and main._free_spot(Vector3(at.x, p.y, at.z) + (b.get_center() - at) * Vector3(0.12, 0, 0.12)):
			best = d
			from = at
	if best < 0.0:
		return
	var into: Vector3 = (b.get_center() - from) * Vector3(1, 0, 1)
	into = into.normalized() if into.length() > 0.1 else Vector3.FORWARD
	var skull := _skull()
	main.add_child(skull)
	skull.global_position = Vector3(from.x, p.y + 1.62, from.z)
	var down := skull.global_position + into * 0.35 - Vector3(0, 1.52, 0)
	var t := skull.create_tween()
	t.tween_property(skull, "global_position", down, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(skull, "rotation", Vector3(2.4, 0.3, 0.5), 0.34)
	t.tween_property(skull, "global_position", down + into * 0.9, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(skull, "rotation", Vector3(8.2, 0.9, 0.3), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _wait(0.34)
	Sfx.play_at("skull_roll", down, 2.0)
	for r in residents_in(room):
		if r.has_method("hear"):
			r.hear(down + into * 0.9)
	await _wait(0.5)
	main.hud.show_message(_line("skull.falls"), 4.5)
	GameState.log_event("skull_fell", {"room": room})
	await _wait(0.6)


func _skull() -> Node3D:
	var n := Node3D.new()
	var bone := D.mat("bone")
	var dark := D.flat(Color(0.04, 0.03, 0.02))
	D.cyl(n, 0.1, 0.15, Vector3(0, 0.02, 0), bone, 8, 0.075)
	D.box(n, Vector3(0.11, 0.08, 0.1), Vector3(0, -0.06, -0.05), bone)
	for s: int in [-1, 1]:
		D.box(n, Vector3(0.035, 0.035, 0.02), Vector3(s * 0.038, 0.01, -0.092), dark)
	D.box(n, Vector3(0.02, 0.03, 0.02), Vector3(0, -0.03, -0.1), dark)
	return n


# ---------------------------------------------------------------- C03 the door takes three

func beat_third_seal(_s: Dictionary, _ctx: Dictionary) -> void:
	await _wait(0.5)
	Music.hush_choir(1.0)
	GameState.log_event("choir_stopped", {})
	await _wait(1.0)


# ---------------------------------------------------------------- X03 the barred door

## From reporter three: the Infirmary has two doors, and both open with one key. On some nights the
## warden has let a bar down behind one of them, and pinned a card to it. The other is still open,
## so there's always a way round, and the bar lifts from inside. The first night it can, it does.
func place_bar() -> void:
	var tonight: Dictionary = GameState.flags.get(BARRED, {})
	if tonight.is_empty():
		tonight = {"at": ""}
		var can: bool = int(GameState.meta.get("reporter", 1)) >= 3 and GameState.world(main.LOCK_INFIRMARY) \
			and GameState.last_edition == "" and GameState.mode != "overturned"
		if can and (not GameState.world("keeper_barred") or GameState.rng("barred").randf() < 0.45):
			tonight.at = GameState.pick("barred", ["chapel_infirmary", "infirmary_dorm"])
			GameState.remember("keeper_barred")
		GameState.flags[BARRED] = tonight
	if str(tonight.at) == "":
		return
	var inside: Dictionary = main._link_doors[tonight.at]["b" if tonight.at == "chapel_infirmary" else "a"]
	var outside: Dictionary = main.far_side(inside)
	if outside.is_empty():
		return
	GameState.flags["bar_at_chapel" if tonight.at == "chapel_infirmary" else "bar_at_dorm"] = true
	main.shut_door(inside, "bar_here")
	main.shut_door(outside, "bar_there")
	# The bar on its brackets, and on the other side the card
	var bar := Node3D.new()
	bar.name = "KeepersBar"
	main.add_child(bar)
	bar.global_position = inside.pos + inside._inward * 0.16
	bar.rotation.y = atan2(inside._inward.x, inside._inward.z)
	D.box(bar, Vector3(1.7, 0.16, 0.09), Vector3(0, 1.15, 0), D.mat("wood_light"))
	for s: int in [-1, 1]:
		D.box(bar, Vector3(0.09, 0.26, 0.16), Vector3(s * 0.74, 1.1, 0), D.mat("iron"))
	inside["bar_node"] = bar
	var card := Node3D.new()
	card.name = "WardensCard"
	main.add_child(card)
	card.global_position = outside.pos + outside._inward * 0.13
	card.rotation.y = atan2(outside._inward.x, outside._inward.z)
	D.box(card, Vector3(0.26, 0.19, 0.01), Vector3(0.05, 1.62, 0), D.flat(Color(0.86, 0.80, 0.64)), Vector3(0, 0, -0.05))
	for i in 4:
		D.box(card, Vector3(0.19 - 0.03 * (i % 2), 0.014, 0.004), Vector3(0.04, 1.68 - i * 0.035, 0.007), D.flat(Color(0.12, 0.1, 0.1)), Vector3(0, 0, -0.05))
	inside["bar_card"] = card


## main.gd's _use_door comes here for any door that's shut (main.shut_door).
func shut_door_used(d: Dictionary) -> void:
	match str(d.shut):
		"keys":
			Sfx.play_at("door_locked", d.pos)
			main.hud.show_message(_line("keeper.lamp.tried"), 3.0)
		"bath":
			Sfx.play_at("door_locked", d.pos)
			main.hud.show_message(_line("stringer.bath.shut"), 2.5)
		"walk":
			main.hud.show_message(main.last_walk.not_that_way(), 3.5)
		"bar_there":
			Sfx.play_at("door_locked", d.pos)
			main.hud.show_message(_line("keeper.bar.card"), 8.0)
			GameState.log_event("read_note", {"what": "the warden's card"})
		"bar_here":
			var far: Dictionary = main.far_side(d)
			main.open_door(d)
			if not far.is_empty():
				main.open_door(far)
			GameState.flags[BARRED] = {"at": ""}
			for k in ["bar_node", "bar_card"]:
				if d.has(k) and is_instance_valid(d[k]):
					(d[k] as Node).queue_free()
				d.erase(k)
			Sfx.play_at("scrape", d.pos, -4.0)
			GameState.log_event("opened", {"what": "the warden's bar"})
			main.hud.show_message(_line("keeper.bar.lifted"), 3.5)


# ---------------------------------------------------------------- the Grounds

## G01. The warden let Walter Penn's car go off the landing in 1964. Its lamps still come on.
func beat_river(_s: Dictionary, _ctx: Dictionary) -> void:
	var room := main.get_node_or_null("Pier") as Node3D
	if room == null:
		return
	var car := Node3D.new()
	room.add_child(car)
	car.position = Vector3(3.1, 0.05, -4.2)
	car.rotation.y = -0.5
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(0.8, 0.9, 0.55, 0.0)
	for s: int in [-1, 1]:
		for k in 3:
			var disc := MeshInstance3D.new()
			var m := CylinderMesh.new()
			m.top_radius = 0.16 + k * 0.17
			m.bottom_radius = m.top_radius
			m.height = 0.004
			m.radial_segments = 10
			disc.mesh = m
			disc.material_override = glow
			disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			disc.position = Vector3(s * 0.62, k * 0.004, 0.0)
			disc.scale = Vector3(1.0, 1.0, 1.5)
			car.add_child(disc)
	_share_layers(car)
	var t := car.create_tween()
	t.tween_property(glow, "albedo_color:a", 0.34, 0.9)
	await _wait(0.7)
	main.hud.show_message(_line("river.lamps"), 4.5)
	await _wait(2.4)
	Sfx.play_at("drowned_horn", car.global_position, -3.0)
	await _wait(3.6)
	if not is_instance_valid(car):
		return
	var o := car.create_tween()
	for a: float in [0.08, 0.3, 0.02, 0.2, 0.0]:
		o.tween_property(glow, "albedo_color:a", a, 0.13)
	o.tween_callback(car.queue_free)
	await _wait(0.8)
	main.hud.show_message(_line("river.dark"), 4.0)


## G02. An old man on his knees at the smallest stone, with his back to the gate. When the lamp dips he
## isn't there, and the stone is wet and clean.
func beat_small_stone(_s: Dictionary, _ctx: Dictionary) -> void:
	var room := main.get_node_or_null("Graveyard") as Node3D
	if room == null:
		return
	var at: Vector3 = room.global_position + Vector3(1.6, 0, -1.2)
	var stone: Dictionary = main.lore.placed.get("lenore_stone", {}) if main.lore else {}
	if stone.has("node") and is_instance_valid(stone.node):
		var n: Vector3 = (stone.node as Node3D).global_position
		at = Vector3(n.x, room.global_position.y, n.z)
	if at.distance_to(main.player.global_position) < 2.2:
		return
	var man := MODEL.new()
	main.add_child(man)
	man.build_kind("founder")
	var side: Vector3 = (room.global_position - at) * Vector3(1, 0, 1)   # his back to the yard
	side = side.normalized() if side.length() > 0.3 else Vector3.BACK
	man.global_position = at + side * 0.7
	man.rotation.y = atan2(side.x, side.z)   # facing the stone
	man.play("kneel", {"hold": true, "speed": 40.0, "fade": 0.0})
	_share_layers(man)
	for i in 3:
		man.animate(0.0, false, false, 0.05)
	# The cut: from behind him and to one side, low, with the stone past his shoulder
	# (where no other stone stands in the way), and a little moon behind him, because his cassock is black
	var moon: OmniLight3D = null
	if not main.hostile_here():
		var eye := _clear_view(at, side)
		moon = OmniLight3D.new()
		main.add_child(moon)
		var past: Vector3 = (at + side * 0.7 - eye) * Vector3(1, 0, 1)   # it falls behind him, on the grass and the stone
		moon.global_position = at + side * 0.7 + past.normalized() * 1.3 + Vector3(0, 1.9, 0)
		moon.light_color = Color(0.62, 0.72, 1.0)
		moon.light_energy = 1.9
		moon.omni_range = 4.0
		moon.shadow_enabled = false
		hold_player(3.0)
		cut(eye, at + side * 0.35 + Vector3(0, 0.55, 0), 5.4, 44.0)
	await _wait(0.4)
	main.hud.show_message(_line("stone.kneels"), 3.6)
	var t0 := 0.0
	while t0 < 3.6 and is_instance_valid(man) and man.global_position.distance_to(main.player.global_position) > 1.8:
		man.animate(0.0, false, false, get_process_delta_time())
		t0 += get_process_delta_time()
		await get_tree().process_frame
	Sfx.play("hum", -14.0)
	main.lights_dip()
	await _wait(0.16)
	if is_instance_valid(man):
		man.queue_free()
	if moon != null:
		moon.queue_free()
	await _wait(1.1)
	main.hud.show_message(_line("stone.wet"), 4.5)


## A place to look at the kneeling man from: the first of a fan behind him with nothing standing
## between it and his head, his back or the stone.
func _clear_view(at: Vector3, side: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var first := at + side * 2.9 + side.cross(Vector3.UP) * 1.3 + Vector3(0, 1.35, 0)
	for up: float in [1.35, 1.8, 2.3]:
		for far: float in [2.9, 2.4, 2.0]:
			for turn: float in [1.15, -1.15, 1.4, -1.4, 0.95, -0.95, 0.7, -0.7, 0.42, -0.42, 0.15, -0.15]:
				var eye := at + side.rotated(Vector3.UP, turn) * far + Vector3(0, up, 0)
				var clear := true
				for p: Vector3 in [at + side * 0.7 + Vector3(0, 1.1, 0), at + side * 0.75 + Vector3(0, 0.5, 0), at + side * 0.25 + Vector3(0, 0.45, 0)]:
					for off: float in [-0.3, 0.0, 0.3]:   # the width of him
						var q := PhysicsRayQueryParameters3D.create(eye, p + side.cross(Vector3.UP) * off)
						q.exclude = [main.player.get_rid()]
						if not space.intersect_ray(q).is_empty():
							clear = false
							break
					if not clear:
						break
				if clear:
					return eye
	return first


## G03. Nobody has rung Lauds since 1930, and the rope is swinging.
func beat_bell_rope(_s: Dictionary, _ctx: Dictionary) -> void:
	var ropes := get_tree().get_nodes_in_group("bell_rope")
	if ropes.is_empty():
		return
	var rope := ropes[0] as Node3D
	Sfx.play_at("rope", rope.global_position - Vector3(0, 2, 0), -2.0)
	var t := rope.create_tween()
	for a: float in [0.13, -0.12, 0.1, -0.08, 0.06, -0.04, 0.0]:
		t.tween_property(rope, "rotation:z", a, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _wait(1.0)
	main.hud.show_message(_line("bell.rope"), 4.5)
	await _wait(1.5)
	Sfx.play_at("rope", rope.global_position - Vector3(0, 2, 0), -8.0, 0.9)

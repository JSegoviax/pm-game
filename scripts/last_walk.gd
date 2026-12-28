extends Node
## The way out of the story, and the third ending (story spec, packages 8 and 9).
##
## THE FOUNDER'S STAIR. A door behind his desk (the Lauds key) opens on the stair he takes to the
## Chapel, whose door up there is bolted from below: drawn once, it's a shortcut for good. Across
## the Chapel is the Belfry (the Lauds key again), where the bell and the tower clock have been
## tied off since the eleventh of November 1930.
##
## THE WALK OUT. Both of the endings that are a conversation end with a walk: up his stair, through
## the house and out of the front door, a minute or so, with nothing to fight. In the story he
## wanted they hold the doors and say good night, by number. In the story that ran they stand where
## they were when the singing stopped.
##
## THE MORNING RUNG IN. With the Lauds key in hand and something of Lenore's read, there's one more
## thing to say to him: "She wanted to ring Lauds." He rings for the choir and the Keeper. Get to
## the Belfry, untie the rope, pull the pin out of the clock, and ring. The clocks start (Jaime,
## 22 Dec: "always 11:52"; this is the one place they move), and the way out is a morning.
## Once the story has run he isn't there to be told, and the bell can be rung without him.

const D := preload("res://scripts/dressing.gd")
const P := preload("res://scripts/props.gd")
const MODEL := preload("res://scripts/character_model.gd")
const CREATURE := preload("res://scripts/creature_model.gd")
const AIR := preload("res://scripts/air.gd")
const HourKeys := preload("res://scripts/hour_keys.gd")

const STAIR := "The Founder's Stair"
const BELFRY := "The Belfry"
const STAIR_AT := Vector3(-70, 0, 130)   # both clear of every other room, by more than a room layer can share (test_room_layers.gd)
const BELFRY_AT := Vector3(-70, 0, 60)
const LOCK_BACK := "door_lauds_sanctum"
const LOCK_CHAPEL := "door_founders_stair"
const LOCK_BELFRY := "door_lauds_belfry"
const TOLD := "lauds_told"             # tonight's flag: he knows what you mean to do
const UNTIED := "lauds_untied"
const PINNED := "lauds_unpinned"
## What tells a reporter that she wanted to ring it: any one of these, read tonight or at the office.
const WHY := ["music_room", "hours_lauds", "bell_card", "bell_tag"]
const ENDING := "morning"
const NOTICE := 2.4                    # how close somebody on the walk is before they speak

var main: Node3D
var kind := ""                         # "", "his_story", "expose" or "morning": the walk going on
var route: Array = []                  # the rooms of the walk, in order
var people: Array = []                 # who stands along it: {node, room, line, by, face, said}
var env: Environment
var _done := Callable()                # what the front door does at the end of the walk
var _clock: Dictionary = {}            # the tower clock: {minute, hour, second}
var _clocks: Array = []                # the clocks along the way out, running
var _bell: Node3D
var _rope: Node3D
var _tick_t := 0.0
var _birds_t := 0.0
var _secs := 0.0
var _keeper_due := 0.0


# ---------------------------------------------------------------- the rooms

## Called by main.gd with the rest of the compound, before anything is laid in it.
func build() -> void:
	_build_stair()
	_build_belfry()
	_build_sanctum_door()
	_build_chapel_doors()
	_afterwards()


func _register(name_: String, room: Node3D, at: Vector3, size: Vector2, region: String, of: String, out: Vector3) -> void:
	main.random_rooms[name_] = {"region": region, "tags": ["annex"], "id": room.name.to_snake_case(), "index": -1, "annex_of": of, "out": out}
	main._spots[name_] = []
	main._layout[name_] = ""
	main._bounds[name_] = AABB(at + Vector3(-size.x / 2.0, -1, -size.y / 2.0), Vector3(size.x, 5, size.y))


## Behind the Sanctum: a narrow stone landing with the stair winding up out of it, a child's coat on
## a peg, and pencil marks on the plaster.
func _build_stair() -> void:
	var room: Node3D = main._room_shell("FoundersStair", STAIR_AT, 5.0, 8.0, "floor_stone", "wall_stairs", "ceil_plaster_dark", "none", {}, 0.7)
	# The stair, winding up in the corner; you go up it by the door at its foot
	var post := Vector3(-1.45, 0, -2.9)
	main._solid(room, Vector3(1.9, 3.6, 1.9), post + Vector3(0, 1.8, 0))
	D.cyl(room, 0.13, 3.6, post + Vector3(0, 1.8, 0), D.mat("stone"), 8)
	for i in 18:
		var a := i * 0.55 + 0.6
		var dir := Vector3(sin(a), 0, cos(a))
		D.box(room, Vector3(0.32, 0.18, 0.9), post + dir * 0.5 + Vector3(0, 0.09 + i * 0.2, 0), D.mat("stone"), Vector3(0, a, 0))
	# His evening things: a chair to change his shoes, a lamp, the peg rail
	main._chair(room, Vector3(1.9, 0, -2.9), -PI / 2, "velvet")
	D.box(room, Vector3(0.05, 0.1, 1.9), Vector3(2.46, 1.75, 0.4), D.mat("wood_dark"))
	for i in 4:
		D.box(room, Vector3(0.1, 0.035, 0.035), Vector3(2.4, 1.73, -0.35 + i * 0.5), D.mat("brass"))
	# Hers: a small red coat, on the lowest peg
	var red := D.flat(Color(0.42, 0.07, 0.06))
	D.box(room, Vector3(0.09, 0.5, 0.34), Vector3(2.38, 1.42, 0.65), red)
	for s: int in [-1, 1]:
		D.box(room, Vector3(0.08, 0.4, 0.09), Vector3(2.38, 1.42, 0.65 + s * 0.2), red, Vector3(s * 0.12, 0, 0))
	D.box(room, Vector3(0.1, 0.07, 0.2), Vector3(2.38, 1.68, 0.65), D.flat(Color(0.75, 0.70, 0.60)))
	for s: int in [-1, 1]:
		D.box(room, Vector3(0.22, 0.09, 0.09), Vector3(2.32, 0.045, 0.65 + s * 0.08), D.mat("leather"))
	# The marks: a ladder of pencil lines, close together, and on past where they should stop
	for i in 12:
		var y := 0.92 + i * 0.075
		D.box(room, Vector3(0.012, 0.012, 0.16 if i < 5 else 0.1), Vector3(-2.485, y, 0.9), D.flat(Color(0.12, 0.11, 0.12)))
	main._wall_candle(room, Vector3(-2.47, 1.6, 2.4), Vector3(1, 0, 0))
	main._wall_candle(room, Vector3(2.47, 2.1, -1.4), Vector3(-1, 0, 0))
	main._light(room, Vector3(0, 2.7, 1.2), Color(1.0, 0.72, 0.42), 0.9, 7.0, true)
	main._light(room, Vector3(-1.2, 3.1, -1.8), Color(0.55, 0.66, 1.0), 0.5, 5.0)
	var a: Camera3D = main._camera(room, Vector3(2.1, 3.3, 3.5), Vector3(-0.7, 0.8, -2.6), 60.0)
	var b: Camera3D = main._camera(room, Vector3(-1.9, 3.3, -1.4), Vector3(0.6, 0.6, 3.2), 60.0)
	main._zone(room, STAIR, Vector3(-2.5, -1, -4), Vector3(2.5, 4, 0.2), a)
	main._zone(room, STAIR, Vector3(-2.5, -1, 0.2), Vector3(2.5, 4, 4), b)
	_register(STAIR, room, STAIR_AT, Vector2(5, 8), "crypt", "Ashgrove's Sanctum", Vector3(1, 0, 0))
	var back: Dictionary = main._door(room, Vector3(0, 0, 3.94), main.SANCTUM + Vector3(2.5, 0.05, -3.9), PI, "Ashgrove's Sanctum",
		{"style": "crypt", "flag": LOCK_BACK, "bar": "Turn the latch", "text": "The latch turns from this side. The door gives, and there's candlelight past it."})
	back["_from"] = STAIR
	var up: Dictionary = main._door(room, Vector3(0.9, 0, -3.94), main.CHAPEL + Vector3(3.0, 0.05, -6.9), PI, "Chapel",
		{"flag": LOCK_CHAPEL, "bar": "Draw the bolts", "label": "the Founder's Stair", "prompt": "Climb to the Chapel",
			"text": "Two bolts, worn bright with use. Behind the door the stair goes up a long way, and comes out beside the altar."})
	up["_from"] = STAIR


func _build_sanctum_door() -> void:
	var lock := HourKeys.lock_for("key_lauds", "lauds_sanctum")
	lock["style"] = "crypt"
	lock["prompt"] = "Open door"
	var d: Dictionary = main._door(main.get_node("Sanctum"), Vector3(2.5, 0, -4.94), STAIR_AT + Vector3(0, 0.05, 3.0), 0.0, STAIR, lock)
	d["_from"] = "Ashgrove's Sanctum"


func _build_chapel_doors() -> void:
	var room: Node3D = main.get_node("Chapel")
	# In the wall behind the altar, clear of the hymn board on the east wall
	var d: Dictionary = main._door(room, Vector3(3.0, 0, -7.94), STAIR_AT + Vector3(0.9, 0.05, -3.0), PI, STAIR,
		{"flag": LOCK_CHAPEL, "label": "the Founder's Stair", "prompt": "Go down the Founder's Stair",
			"puzzle_prompt": func() -> String: return "Examine door",
			"puzzle": func() -> void: main.hud.show_message(main.story.line("stair.bolted"), 5.0)})
	d["_from"] = "Chapel"
	var lock := HourKeys.lock_for("key_lauds", "lauds_belfry")
	lock["prompt"] = "Climb to the belfry"
	var t: Dictionary = main._door(room, Vector3(-4.94, 0, -6.6), BELFRY_AT + Vector3(0, 0.05, 2.0), 0.0, BELFRY, lock)
	t["_from"] = "Chapel"


## The top of the tower: the bell in its frame, its rope tied off in black ribbon, and the tower
## clock's inside face, with the night through the glass and the hands at 11:52.
func _build_belfry() -> void:
	var room: Node3D = main._room_shell("Belfry", BELFRY_AT, 6.0, 6.0, "floor_boards_old", "wall_stairs", "ceil_beams", "none", {}, 0.8)
	# The clock's inside face: a disc of glass with the night behind it
	var face := Node3D.new()
	face.set_meta("keep", true)
	room.add_child(face)
	face.position = Vector3(0, 1.95, -2.94)
	D.cyl(face, 1.25, 0.06, Vector3.ZERO, D.mat("iron"), 20, -1.0, Vector3(PI / 2, 0, 0))
	var glass := D.flat(Color(0.52, 0.60, 0.74), 0.55)
	D.cyl(face, 1.12, 0.07, Vector3(0, 0, 0.01), glass, 20, -1.0, Vector3(PI / 2, 0, 0))
	for i in 12:
		var a := TAU * i / 12.0
		D.box(face, Vector3(0.05, 0.2 if i % 3 == 0 else 0.12, 0.02), Vector3(sin(a) * 0.95, cos(a) * 0.95, 0.055), D.flat(Color(0.03, 0.03, 0.04)), Vector3(0, 0, -a))
	for h in [["minute", 0.88, 0.055], ["hour", 0.56, 0.085], ["second", 0.9, 0.02]]:
		var hand := Node3D.new()
		face.add_child(hand)
		hand.position = Vector3(0, 0, 0.07)
		D.box(hand, Vector3(h[2], h[1], 0.02), Vector3(0, h[1] * 0.42, 0), D.flat(Color(0.03, 0.03, 0.04) if h[0] != "second" else Color(0.45, 0.08, 0.06)))
		_clock[h[0]] = hand
	_clock["glass"] = glass
	# The train of wheels under it, and the pin through them
	main._solid(room, Vector3(1.5, 0.75, 0.7), Vector3(0, 0.37, -2.55))
	D.box(room, Vector3(1.5, 0.12, 0.7), Vector3(0, 0.06, -2.55), D.mat("iron"))
	for i in 3:
		D.cyl(room, 0.3 - i * 0.06, 0.06, Vector3(-0.45 + i * 0.45, 0.42 + 0.06 * (i % 2), -2.5), D.mat("brass"), 12, -1.0, Vector3(PI / 2, 0, 0))
	for s: int in [-1, 1]:
		D.box(room, Vector3(0.1, 0.75, 0.6), Vector3(s * 0.7, 0.37, -2.55), D.mat("iron"))
	var pin := Node3D.new()
	pin.name = "Pin"
	pin.set_meta("keep", true)
	room.add_child(pin)
	pin.position = Vector3(0.05, 0.52, -2.2)
	D.box(pin, Vector3(0.035, 0.035, 0.6), Vector3.ZERO, D.mat("steel"))
	D.box(pin, Vector3(0.12, 0.07, 0.01), Vector3(0.03, -0.09, 0.28), D.flat(Color(0.86, 0.80, 0.64)))
	# The bell, in a timber frame you can walk round
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.55, 0.95]:
			D.box(room, Vector3(0.16, 3.1, 0.16), Vector3(x, 1.55, z), D.mat("wood_old"))
			main._solid(room, Vector3(0.2, 3.1, 0.2), Vector3(x, 1.55, z))
		D.box(room, Vector3(0.16, 0.16, 1.7), Vector3(x, 3.02, 0.2), D.mat("wood_old"))
	_bell = Node3D.new()
	_bell.set_meta("keep", true)
	room.add_child(_bell)
	_bell.position = Vector3(0, 3.02, 0.2)
	D.box(_bell, Vector3(2.0, 0.2, 0.22), Vector3.ZERO, D.mat("wood_dark"))
	D.cyl(_bell, 0.55, 0.85, Vector3(0, -0.56, 0), D.mat("brass"), 12, 0.32)
	D.cyl(_bell, 0.62, 0.1, Vector3(0, -1.0, 0), D.mat("brass"), 12)
	D.cyl(_bell, 0.07, 0.5, Vector3(0, -1.0, 0), D.mat("iron"), 6)
	# Its rope, looped up on the frame out of a child's reach and tied in black
	_rope = Node3D.new()
	_rope.set_meta("keep", true)
	room.add_child(_rope)
	_rope.position = Vector3(1.05, 1.45, 0.2)
	var hemp := D.mat("linen", Vector2.ONE, Color(0.7, 0.6, 0.45))
	D.cyl(_rope, 0.025, 1.6, Vector3(0, 0.75, 0), hemp, 6)
	for i in 3:
		D.cyl(_rope, 0.15, 0.035, Vector3(0, -0.06 + i * 0.05, 0), hemp, 8, -1.0, Vector3(PI / 2, 0.3 * i, 0))
	D.box(_rope, Vector3(0.06, 0.16, 0.4), Vector3(0.02, 0.0, 0), D.flat(Color(0.02, 0.02, 0.025)))
	D.box(_rope, Vector3(0.02, 0.34, 0.07), Vector3(0.04, -0.22, 0.06), D.flat(Color(0.02, 0.02, 0.025)), Vector3(0.15, 0, 0))
	# A box to stand on, at the rope's foot. It was put there for someone small
	main._solid(room, Vector3(0.6, 0.32, 0.5), Vector3(2.45, 0.16, 0.2))
	D.box(room, Vector3(0.6, 0.32, 0.5), Vector3(2.45, 0.16, 0.2), D.mat("crate", Vector2(0.6, 0.32)))
	main._light(room, Vector3(0, 2.2, -2.0), Color(0.62, 0.74, 1.0), 1.0, 7.0, true)
	main._light(room, Vector3(1.6, 2.5, 1.8), Color(1.0, 0.75, 0.45), 0.5, 5.0)
	var a: Camera3D = main._camera(room, Vector3(-2.6, 3.0, 2.6), Vector3(0.7, 1.0, -1.4), 66.0)
	main._zone(room, BELFRY, Vector3(-3, -1, -3), Vector3(3, 4, 3), a)
	_register(BELFRY, room, BELFRY_AT, Vector2(6, 6), "residence", "Chapel", Vector3(-1, 0, 0))
	var down: Dictionary = main._door(room, Vector3(0, 0, 2.94), main.CHAPEL + Vector3(-4.0, 0.05, -6.6), -PI / 2, "Chapel", {"prompt": "Go down to the Chapel"})
	down["_from"] = BELFRY
	_set_hands(11.0 + 52.0 / 60.0, 0.0)
	main._add_interactable(func() -> Vector3: return BELFRY_AT + Vector3(1.55, 0, 0.2), 1.25, _rope_prompt, _use_rope)
	main._add_interactable(func() -> Vector3: return BELFRY_AT + Vector3(0, 0, -1.9), 1.2, _pin_prompt, _use_pin)
	if GameState.flags.get(UNTIED, false):
		_let_down(true)
	if GameState.flags.get(PINNED, false):
		pin.visible = false


## The tower clock's hands, on the face it keeps inside for whoever rings the bell.
func _set_hands(hours: float, seconds: float) -> void:
	(_clock.hour as Node3D).rotation.z = -TAU * fposmod(hours, 12.0) / 12.0
	(_clock.minute as Node3D).rotation.z = -TAU * fposmod(hours, 1.0)
	(_clock.second as Node3D).rotation.z = -TAU * seconds / 60.0


## After the story has run: he's gone from the Sanctum, its clock has moved one minute, and there are
## wet footprints from his chair to the door behind it.
func _afterwards() -> void:
	if not GameState.world("story_printed") or GameState.mode == "overturned" or GameState.last_edition != "":
		return
	footprints(main.get_node("Sanctum"), [Vector3(0.4, 0, -4.2), Vector3(1.6, 0, -4.1), Vector3(2.5, 0, -4.5)])
	footprints(main.get_node("FoundersStair"), [Vector3(0.0, 0, 3.4), Vector3(0.4, 0, 0.5), Vector3(0.9, 0, -3.3)])


## Bare wet feet, an old man's, one after the other along `way`.
func footprints(room: Node3D, way: Array, color := Color(0.34, 0.38, 0.42, 0.5)) -> void:
	var wet := StandardMaterial3D.new()
	wet.albedo_color = color
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.15
	wet.metallic_specular = 0.8
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var foot := BoxMesh.new()
	foot.size = Vector3(0.1, 0.004, 0.26)
	mm.mesh = foot
	var at: Array[Transform3D] = []
	var side := 1.0
	for i in way.size() - 1:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		var dir := (b - a).normalized()
		var n := maxi(1, int(a.distance_to(b) / 0.42))
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n) + dir.cross(Vector3.UP) * 0.09 * side + Vector3(0, 0.03, 0)
			at.append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z) + side * 0.12), p))
			side = -side
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = wet
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	room.add_child(mi)


# ---------------------------------------------------------------- saying it to him

## Whether there's anything to say to him about the bell: the key in hand, and her in mind.
func can_say() -> bool:
	return GameState.has_item("key_lauds") and knows_why() and not GameState.flags.get(TOLD, false) and GameState.mode != "overturned"


func knows_why() -> bool:
	var read: Array = GameState.meta.get("files", []) + GameState.flags.get("files", [])
	return WHY.any(func(id) -> bool: return read.has(id))


## The conversation's one real turn. He doesn't stop the reporter. He rings for the others.
func tell(title: String) -> void:
	await main.hud.choose(title, ["Go on"], false, main.story.line("ashgrove.lauds.keep"))
	await main.hud.choose(title, ["Put the key on his desk"], false, main.story.line("lauds.show_key"))
	await main.hud.choose(title, ["Take the key", ], false, main.story.line("ashgrove.lauds.cannot"))
	GameState.flags[TOLD] = true
	GameState.log_event("told_him", {"what": "Lauds"})


## The run: the choir, the Keeper's last stretch, and two who have come up the other way.
func run() -> void:
	main._call_choir()
	main._rouse(2, "said her name to him")
	if main.keeper != null and is_instance_valid(main.keeper) and not main.keeper.held:
		main.keeper.last_stretch()   # the crypt's is over once you've been in the Sanctum
		main.keeper.release_now(9.0)
	for i in 2:
		var at: Vector3 = main.CHAPEL + Vector3(-0.6 + 1.2 * i, 0.05, 7.0)
		main._spawn_resident({"id": "lauds_%d" % i, "kind": "worshipper", "she": i == 1, "threshold": 0, "turn": "", "room": "Chapel"}, at, 0.0)
		main.residents[-1].start_hostile()
	await get_tree().create_timer(2.4, false).timeout
	main.hud.show_message(main.story.line("lauds.run"), 5.0)


# ---------------------------------------------------------------- the bell

## Once he's been told; or on any night after the story ran. (The compound turned over and the Last
## Edition count as such nights too, but they have endings of their own.)
func may_ring() -> bool:
	return GameState.flags.get(TOLD, false) or (main.awake() and GameState.mode != "overturned" and GameState.last_edition == "")


func _rope_prompt() -> String:
	if kind != "":
		return ""
	if not GameState.flags.get(UNTIED, false):
		return "Untie the bell rope" if may_ring() else "Look at the bell rope"
	return "Ring Lauds" if GameState.flags.get(PINNED, false) else "Pull the bell rope"


func _use_rope() -> void:
	if not may_ring():
		main.hud.show_message(main.story.line("belfry.rope.not_yet"), 6.0)
		return
	if not GameState.flags.get(UNTIED, false):
		GameState.flags[UNTIED] = true
		GameState.log_event("untied", {"what": "the bell rope"})
		Sfx.play("rope")
		_let_down()
		main.hud.show_message(main.story.line("belfry.rope.untied"), 4.5)
		_warden_comes()
		return
	if not GameState.flags.get(PINNED, false):
		Sfx.play("rope", -4.0, 1.2)
		main.hud.show_message(main.story.line("belfry.rope.stuck"), 4.0)
		return
	_ring()


func _pin_prompt() -> String:
	if kind != "" or GameState.flags.get(PINNED, false):
		return ""
	return "Pull the pin out of the clock" if may_ring() else "Look at the clock"


func _use_pin() -> void:
	if not may_ring():
		main.hud.show_message(main.story.line("belfry.clock.not_yet"), 5.0)
		return
	GameState.flags[PINNED] = true
	GameState.log_event("unpinned", {"what": "the tower clock"})
	var pin := main.get_node("Belfry/Pin") as Node3D
	Sfx.play("scrape", -4.0, 1.3)
	var t := pin.create_tween()
	t.tween_property(pin, "position:z", pin.position.z + 0.5, 0.35)
	t.tween_callback(func() -> void: pin.visible = false)
	main.hud.show_message(main.story.line("belfry.clock.free"), 4.5)
	_warden_comes()


## He's on the tower stair by the second thing touched, wherever he was.
func _warden_comes() -> void:
	var k = main.keeper
	if k == null or not is_instance_valid(k) or k.held or k.is_dead() or _keeper_due > 0.0:
		return
	_keeper_due = 1.0
	if k.where != k.Where.HERE:
		k.release_now(7.0)
		await get_tree().create_timer(4.6, false).timeout
		if kind == "":
			main.hud.show_message(main.story.line("belfry.warden"), 3.5)


func _let_down(at_once := false) -> void:
	for c in _rope.get_children().slice(1):
		c.queue_free()
	var line := _rope.get_child(0) as Node3D
	if at_once:
		line.position.y = 0.1
		return
	line.create_tween().tween_property(line, "position:y", 0.1, 0.5)


## Lauds. Everything in the compound stops, and then the minute does what it was never let do.
func _ring() -> void:
	kind = "morning"
	main._busy = true
	main.player.frozen = true
	GameState.log_event("rang_lauds", {})
	GameState.hold_attacks(60.0)
	_still_everyone(true)
	main.hud.show_message("", 0.1)
	var line := _rope.get_child(0) as Node3D
	line.create_tween().tween_property(line, "position:y", -0.35, 0.5).set_trans(Tween.TRANS_SINE)
	await _wait(0.5)
	line.create_tween().tween_property(line, "position:y", 0.1, 0.9).set_trans(Tween.TRANS_SINE)
	Sfx.play("great_bell", 2.0)
	GameState.rumble(0.6, 1.0, 1.2)
	main._camera_kick(0.22) if main.has_method("_camera_kick") else null
	var swing := _bell.create_tween()
	for a: float in [0.5, -0.42, 0.34, -0.26, 0.18, -0.1, 0.0]:
		swing.tween_property(_bell, "rotation:x", a, 0.9).set_trans(Tween.TRANS_SINE)
	await _wait(2.6)
	main.story.beats.cut(BELFRY_AT + Vector3(0.35, 1.45, -0.7), BELFRY_AT + Vector3(0, 1.93, -2.94), 6.0, 66.0)
	var sky := _clock.glass as StandardMaterial3D
	create_tween().tween_property(sky, "emission" if sky.emission_enabled else "albedo_color", Color(0.95, 0.66, 0.42), 9.0)
	for i in 8:
		Sfx.play("tick", 0.0)
		_set_hands(11.0 + 52.0 / 60.0, 52.0 + i)
		await _wait(0.5)
	_set_hands(11.0 + 53.0 / 60.0, 0.0)
	Sfx.play("chime", -2.0)
	main.hud.show_message(main.story.line("belfry.minute"), 5.0)
	await _wait(1.8)
	Sfx.play("great_bell", -3.0)
	await main.story.beats.cut_done()
	main._busy = false
	main.player.frozen = false
	begin("morning", _morning_over)
	await _wait(1.2)
	main.hud.show_message(main.story.line("belfry.warden.sits"), 5.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


# ---------------------------------------------------------------- the walk

## Starts the walk out from where the reporter stands. `then` is called at the front door.
func begin(which: String, then: Callable) -> void:
	kind = which
	_done = then
	main.story._queue.clear()   # nothing else speaks tonight (story_events.gd _blocked)
	GameState.flags["walking_out"] = which
	_still_everyone(false)
	route = way_out(str(main._room))
	_open_way()
	_place_people()
	if which == "morning":
		_break_day()
	if which != "his_story":
		Music.hush_choir(9999.0)
	main._add_interactable(func() -> Vector3: return main.FOYER + Vector3(0, 0, 4.6), 1.5,
		func() -> String: return "Go out" if kind != "" else "", _go_out)
	GameState.log_event("walk_out", {"how": which, "rooms": route})


## The rooms from `from` to the Foyer, through the Welcome Hall: the way visitors go out.
func way_out(from: String) -> Array:
	var up := _way(from, "Welcome Hall")
	return up + _way("Welcome Hall", "Foyer").slice(1) if not up.is_empty() else _way(from, "Foyer")


## The shortest way between two rooms, never by the lift or a tunnel; [] if there's none.
func _way(from: String, to: String) -> Array:
	var before := {from: ""}
	var todo := [from]
	while not todo.is_empty() and not before.has(to):
		var r: String = todo.pop_front()
		for d in main.door_dicts:
			if str(d.get("style", "")) in ["hole", "sealed"] or d.has("ride") or str(d.room) == "" or d.get("hidden", false):
				continue
			if before.has(str(d.room)) or main._room_at(d.pos + d._inward * 0.7) != r:
				continue
			before[str(d.room)] = r
			todo.append(str(d.room))
	var out := []
	var at := to
	while at != "" and before.has(at):
		out.push_front(at)
		at = before[at]
	return out


func _doors_of(room: String) -> Array:
	return main.door_dicts.filter(func(d) -> bool: return main._room_at(d.pos + d._inward * 0.7) == room)


## The doors along the way open, whatever was on them. Every other one's lamp goes red: that way
## isn't out.
func _open_way() -> void:
	for d in main.door_dicts:
		var from: String = main._room_at(d.pos + d._inward * 0.7)
		var i := route.find(from)
		var on_way: bool = i >= 0 and ((i + 1 < route.size() and str(d.room) == route[i + 1]) or (i > 0 and str(d.room) == route[i - 1]))
		main.open_door(d)
		if on_way:
			for k in ["key", "bar", "puzzle", "flag"]:
				d.erase(k)
			d._lamp["flag"] = ""
			if not str(d.get("prompt", "")).begins_with("Climb") and not str(d.get("prompt", "")).begins_with("Go "):
				d.erase("prompt")
		else:
			main.shut_door(d, "walk")


## Everyone in the compound is let go of: nobody comes for the reporter again tonight. They stay where
## they are (his ending turns them to look; the others leave them as they were).
func _still_everyone(only_stop: bool) -> void:
	for r in main.residents:
		if not is_instance_valid(r):
			continue
		r.velocity = Vector3.ZERO
		r.process_mode = Node.PROCESS_MODE_DISABLED
		if only_stop:
			continue
		if str(r.kind) == "keeper":
			r.visible = false
			r.position.y = -60.0
		elif r.is_hostile() and r._body.has_method("stop"):
			r._body.stop(0.3)
	if main.keeper != null and is_instance_valid(main.keeper) and not only_stop:
		main.keeper.held = true
	GameState.flags["alert"] = 0


# ---------------------------------------------------------------- who stands along it

## One person by each door on the way, and what they say as the reporter comes up to them.
const HOLDERS := {   # (the words say who is a woman and who is a man, so this does too)
	"his_story": ["worshipper", "member", "benefactor", "member", "nurse", "member", "worshipper"],
	"expose": ["worshipper", "member", "nurse", "benefactor", "member", "worshipper", "member"],
	"morning": ["worshipper", "member", "benefactor", "nurse", "member", "worshipper", "member"],
}
const WOMEN := ["worshipper", "nurse"]


func _place_people() -> void:
	var spoken := 0
	for i in route.size():
		var room: String = route[i]
		var last := room == "Foyer"
		# Somebody already standing in the doorway makes room for whoever holds it
		var next := Vector3.INF
		var inward := Vector3.ZERO
		if last:
			next = main.FOYER + Vector3(0, 0, 4.9)
			inward = Vector3(0, 0, -1)
		else:
			for d in _doors_of(room):
				if str(d.room) == str(route[i + 1]):
					next = d.pos
					inward = d._inward
		if next == Vector3.INF or (i == 0 and kind != "morning"):
			continue   # the room he let them out of
		if room in [STAIR, BELFRY]:
			if room == BELFRY:
				_place_warden()
			continue
		var side := inward.cross(Vector3.UP)
		var at := Vector3.INF
		for off: float in [1.15, -1.15, 1.5, -1.5]:
			var p := Vector3(next.x, main._bounds[room].position.y + 1.05, next.z) + inward * 0.75 + side * off
			if main._bounds[room].has_point(p + Vector3(0, 0.5, 0)) and main._free_spot(p):
				at = p
				break
		if at == Vector3.INF:
			at = Vector3(next.x, main._bounds[room].position.y + 1.05, next.z) + inward * 0.75 + side * 1.15
		_clear_round(room, at, next + inward)
		var who: String = "ames" if last else HOLDERS[kind][spoken % HOLDERS[kind].size()]
		var key := "walk.%s.%s" % [kind, "last" if last else str(spoken + 1)]
		_person(room, "member" if last else who, who in WOMEN, at, inward, key, who)
		spoken += 1
	if kind == "morning":
		_morning_people()


## Moves the compound's own people off the spot where someone is about to stand, and off the door.
func _clear_round(room: String, at: Vector3, door: Vector3) -> void:
	for r in main.residents:
		if is_instance_valid(r) and main._room_at(r.global_position) == room and str(r.kind) != "keeper" \
				and (r.global_position.distance_to(at) < 1.0 or r.global_position.distance_to(door) < 1.5):
			r.position.y = -60.0


func _person(room: String, look: String, she: bool, at: Vector3, face: Vector3, key: String, by: String, clip := "") -> Node3D:
	var body := MODEL.new()
	main.add_child(body)
	body.build_kind(look, "walk%s%d" % [room, people.size()], she)
	body.global_position = at
	body.rotation.y = atan2(-face.x, -face.z)
	if clip != "":
		body.play(clip, {"hold": true, "speed": 60.0, "fade": 0.0})
	if kind != "his_story":
		body.stop_smiling()   # nobody has told them to
	for i in 2:
		body.animate(0.0, false, false, 0.05)
	main.story.beats._share_layers(body)
	people.append({"node": body, "room": room, "key": key, "by": by, "said": false, "still": clip != "" or kind == "expose", "yaw": body.rotation.y})
	return body


## The Keeper, on the bottom stair with his keys beside him.
func _place_warden() -> void:
	var at: Vector3 = main.CHAPEL + Vector3(-3.7, 0.0, -5.2)
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = at
	n.rotation.y = -2.2
	var body: Node3D = CREATURE.new()
	n.add_child(body)
	body.build_keeper()
	body.play("kneel", {"hold": true, "speed": 40.0, "fade": 0.0})
	for i in 3:
		body.animate(0.0, false, false, 0.06)
	var keys := Node3D.new()
	n.add_child(keys)
	keys.position = Vector3(0.75, 0.02, -0.55)
	D.cyl(keys, 0.16, 0.02, Vector3.ZERO, D.mat("iron"), 10)
	D.cyl(keys, 0.12, 0.024, Vector3.ZERO, D.flat(Color(0.05, 0.04, 0.04)), 10)
	for i in 9:
		var a := i * 0.7
		D.box(keys, Vector3(0.03, 0.014, 0.17), Vector3(sin(a) * 0.23, 0.0, cos(a) * 0.23), D.mat("brass" if i % 3 == 0 else "iron"), Vector3(0, a, 0))
	main.story.beats._share_layers(n)
	people.append({"node": n, "room": "Chapel", "key": "walk.morning.warden", "by": "warden", "said": false, "still": true, "yaw": n.rotation.y})


## The longest kept lie down where they stood. June, if she held on to her name, is on her feet.
func _morning_people() -> void:
	var beds := 0
	for room in route:
		if room in [BELFRY, STAIR, "Foyer"]:
			continue
		var spots: Array = main._spots.get(room, []).filter(func(s) -> bool:
			return main._free_spot(s[0]) and people.all(func(p) -> bool: return (p.node as Node3D).global_position.distance_to(s[0]) > 1.3) \
				and _doors_of(room).all(func(d) -> bool: return (d.pos as Vector3).distance_to(s[0]) > 1.5))
		if spots.is_empty():
			continue
		var s: Array = spots[0]
		_clear_round(room, s[0], s[0])
		if room == "Welcome Hall" and GameState.june() >= 1:
			var wall := _by_the_wall(room)
			if wall.is_empty():
				wall = [s[0], Vector3(0, 0, -1).rotated(Vector3.UP, float(s[1]))]
			_clear_round(room, wall[0], wall[0])
			_person(room, "june", true, wall[0], wall[1], "walk.morning.june", "june").smile()
		elif beds < 2:
			_person(room, "worshipper", beds == 0, s[0], Vector3(0, 0, -1).rotated(Vector3.UP, float(s[1])), "walk.morning.asleep" if beds == 0 else "", "", "fall_back")
			beds += 1


## A clear spot close to one of the room's walls, as near the way through as can be, with nobody and no
## door beside it: [where, the way into the room], or [].
func _by_the_wall(room: String) -> Array:
	var b: AABB = main._bounds[room]
	var mid := b.get_center()
	var best := []
	var nearest := INF
	for wall: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var along := wall.cross(Vector3.UP)
		var half := absf(wall.x) * b.size.x / 2.0 + absf(wall.z) * b.size.z / 2.0
		var length := absf(along.x) * b.size.x / 2.0 + absf(along.z) * b.size.z / 2.0
		var t := -length + 0.8
		while t <= length - 0.8:
			var at := Vector3(mid.x, b.position.y + 1.05, mid.z) + wall * (half - 0.45) + along * t
			t += 0.4
			if not main._free_spot(at) or not main._free_spot(at - wall * 0.9):
				continue
			if people.any(func(p) -> bool: return p.room == room and (p.node as Node3D).global_position.distance_to(at) < 2.2):
				continue
			var from_doors := INF
			for d in _doors_of(room):
				from_doors = minf(from_doors, (d.pos as Vector3).distance_to(at))
			if from_doors > 1.5 and from_doors < nearest:
				nearest = from_doors
				best = [at, -wall]
	return best


# ---------------------------------------------------------------- morning

## First light through every window, the clocks along the way going, and his wet feet on the floor.
func _break_day() -> void:
	for we in main.get_children():
		if we is WorldEnvironment:
			env = we.environment
	if env != null:
		var t := create_tween().set_parallel()
		t.tween_property(env, "ambient_light_color", Color(0.86, 0.70, 0.58), 9.0)
		t.tween_property(env, "ambient_light_energy", 1.15, 9.0)
		t.tween_property(env, "fog_light_color", Color(0.30, 0.22, 0.17), 9.0)
		t.tween_property(env, "background_color", Color(0.42, 0.30, 0.24), 9.0)
	# Every pane in the house, and what comes in through it
	_panes = D.self_lit("glass_night", Vector2(1.0, 1.94), 1.5)
	if _panes != null:
		_panes.emission = Color(0.50, 0.33, 0.19)   # it's black at night: the picture on the glass is all there is
	AIR.dawn(true)
	for l in main.find_children("*", "Light3D", true, false):
		var c: Color = (l as Light3D).light_color
		if c.b > c.r + 0.08:
			(l as Light3D).light_color = Color(1.0, 0.76, 0.52)
	for m in get_tree().get_nodes_in_group("wall_clock"):
		if main._room_at((m as Node3D).global_position) in route or main._room_at((m as Node3D).global_position + (m.get_meta("front", Vector3.ZERO) as Vector3) * 0.4) in route:
			_clocks.append(_running_clock(m))
	var aisle := 4.55 if str(main._layout.get("Chapel", "")) == "aisle" else 3.4
	footprints(main.get_node("Chapel"), [Vector3(3.0, 0, -7.3), Vector3(aisle, 0, -5.0), Vector3(aisle, 0, 6.6), Vector3(0.5, 0, 7.3)])
	footprints(main.get_node("WelcomeHall"), [Vector3(0.4, 0, -5.4), Vector3(0.9, 0, -2.0), Vector3(0.9, 0, 3.5), Vector3(0.3, 0, 5.4)])


## A clock over the stopped one, with its hands going.
func _running_clock(mark: Node3D) -> Dictionary:
	var n := Node3D.new()
	mark.add_child(n)
	var front: Vector3 = mark.get_meta("front", Vector3(0, 0, 1))
	n.position = front * 0.012
	n.rotation.y = atan2(front.x, front.z)
	D.cyl(n, 0.2, 0.012, Vector3.ZERO, D.flat(Color(0.12, 0.08, 0.05)), 14, -1.0, Vector3(PI / 2, 0, 0))
	D.cyl(n, 0.175, 0.016, Vector3.ZERO, D.flat(Color(0.88, 0.84, 0.72)), 14, -1.0, Vector3(PI / 2, 0, 0))
	var out := {}
	for h in [["hour", 0.085, 0.02], ["minute", 0.14, 0.014], ["second", 0.15, 0.006]]:
		var hand := Node3D.new()
		n.add_child(hand)
		hand.position.z = 0.012
		D.box(hand, Vector3(h[2], h[1], 0.003), Vector3(0, h[1] * 0.42, 0), D.flat(Color(0.05, 0.05, 0.05) if h[0] != "second" else Color(0.5, 0.08, 0.06)))
		out[h[0]] = hand
	(out.hour as Node3D).rotation.z = -TAU * (11.0 + 53.0 / 60.0) / 12.0
	(out.minute as Node3D).rotation.z = -TAU * 53.0 / 60.0
	main.story.beats._share_layers(n)
	return out


var _panes: StandardMaterial3D        # the windows' glass, shared by every window in the game

func _exit_tree() -> void:
	if _panes != null:   # the next night starts dark
		_panes.emission = Color.BLACK
		AIR.dawn(false)


# ---------------------------------------------------------------- each frame

func _process(delta: float) -> void:
	if kind == "" or main == null or main.player == null:
		return
	if kind == "morning":
		_tick_t -= delta
		if _tick_t <= 0.0:
			_tick_t = 1.0
			_secs = fposmod(_secs + 1.0, 60.0)
			for c in _clocks:
				(c.second as Node3D).rotation.z = -TAU * _secs / 60.0
			if not _clocks.is_empty() and main.story._near_clock():
				Sfx.play("tick", -12.0)
		_birds_t -= delta
		if _birds_t <= 0.0:
			_birds_t = randf_range(1.6, 4.2)
			Sfx.play("bird", randf_range(-20.0, -13.0), randf_range(0.9, 1.15))
	var room := str(main._room)
	var here: Vector3 = main.player.global_position
	for p in people:
		if p.room != room or not is_instance_valid(p.node):
			continue
		var n: Node3D = p.node
		if not p.still:
			var to := here - n.global_position
			var want := atan2(-to.x, -to.z)
			if absf(angle_difference(float(p.yaw), want)) < 1.5:
				n.rotation.y = lerp_angle(n.rotation.y, want, minf(1.0, delta * 2.5))
			n.animate(0.0, false, false, delta)
		if not p.said and str(p.key) != "" and n.global_position.distance_to(here) < NOTICE and not main._busy:
			p.said = true
			var text: String = main.story.line(str(p.key))
			if text != "":
				main.Voices.learn(text)   # June says who she is, and is called it
				main.hud.show_message("", 0.0)   # one line at a time on the way out: there are faces to see
				main.hud.show_message(text, 5.5, main.story.last_speaker)
				_look_at(p)


## A look at whoever is speaking, from close by, before the reporter walks on: from the reporter's side
## of them, wherever nothing stands in between. Nowhere like that, and the room's own camera will do.
func _look_at(p: Dictionary) -> void:
	var n := (p.node as Node3D).global_position
	var lying: bool = str(p.key).ends_with("asleep")
	var low: bool = lying or p.by == "warden"
	var face := n + Vector3(0, 0.25 if lying else (1.15 if low else 1.5), 0)
	var dir: Vector3 = (main.player.global_position - n) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.2 else Vector3.BACK
	if lying:   # from past their feet, so the face is the top of the picture and the right way up
		var head: Vector3 = (p.node.head_node as Node3D).global_position
		var hips: Vector3 = (p.node.hips as Node3D).global_position
		dir = ((hips - head) * Vector3(1, 0, 1)).normalized()
		n = Vector3(head.x, n.y, head.z)
		face = head
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var box: AABB = main._bounds[p.room]
	for gap: float in [0.85, 0.45]:   # out of the reporter's way, or failing that not through their head
		for far: float in [2.3, 1.9, 2.7, 1.5]:
			for turn: float in [0.5, -0.5, 0.9, -0.9, 1.4, -1.4, 2.0, -2.0]:
				var eye := n + dir.rotated(Vector3.UP, turn) * far + Vector3(0, 1.9 if low else 1.55, 0)
				if not box.grow(-0.35).has_point(eye):
					continue
				var clear := true
				for to: Vector3 in [face, face - Vector3(0, 0.15 if low else 0.5, 0)]:
					var q := PhysicsRayQueryParameters3D.create(eye, to)
					q.exclude = [main.player.get_rid()]
					clear = clear and space.intersect_ray(q).is_empty()
				var past: Vector3 = main.player.global_position + Vector3(0, 1.4, 0)   # nor the back of the reporter's head
				if Geometry3D.get_closest_point_to_segment(past, eye, face).distance_to(past) < gap:
					clear = false
				if clear:
					main.story.beats.hold_player(LOOK)
					main.story.beats.cut(eye, face - Vector3(0, 0.0 if low else 0.18, 0), LOOK, 44.0)
					return


const LOOK := 2.8    # seconds: long enough to see who it is


## main.gd's shut doors come to story_beats_below.gd; the walk's say where the way is.
func not_that_way() -> String:
	return main.story.line("walk.%s.not_that_way" % kind)


func _go_out() -> void:
	if kind == "" or main._busy:
		return
	main._busy = true
	main.player.frozen = true
	Sfx.play("door_open")
	var then := _done
	then.call()


# ---------------------------------------------------------------- the third ending

const HEADLINE := "BELL RINGS AT ASHGROVE COMPOUND, FIRST SINCE 1930"
const SUBHEAD := "Lamps out and doors open; the founder is not found"
const DAWN_AT := Vector3(-60, 0, 200)


func story_text(n: int) -> String:
	return "The dawn bell at the Ashgrove compound had been tied off since the death of the founder's daughter, Lenore, nine, in November 1930. This morning our reporter untied it. By sunrise the doors stood open and two dozen of the Fellowship were in the drive in their night things, asking what day it was. %s Father Silas Ashgrove was not among them. His cassock was found folded in the yard." % [
		"Several gave names their families have waited years to hear." if GameState.june() < 1 else "June Hadley of Carrow gave her name before she was asked."]


func _morning_over() -> void:
	main._dead = true
	GameState.meta["ending"] = ENDING
	main.ENDINGS_SCRIPT.record(ENDING)
	if GameState.mode != "story":
		GameState.story_record(GameState.mode + "_won", true)
	if GameState.june() >= 1:
		GameState.flags["june_named"] = true   # she walked out with everybody else: she isn't lost tonight
	var summary: Dictionary = GameState.end_night("came back with the morning")
	Recorder.finish("ending_morning", summary)
	await main.hud.fade(1.0, 1.6).finished
	await _small_stone()
	get_tree().paused = true
	await main.endings.front_page(HEADLINE, SUBHEAD, story_text(int(summary.reporter)), int(summary.reporter), main.front_page_byline(summary),
		func(n: int) -> String: return main.front_page_byline(summary, n))
	await main.endings.credits(main.story.line("credits.morning"))
	main.hud.paper_next()
	await main.hud.choose("POST-MORTEM", ["Close the file"], false, post_mortem(summary))
	get_tree().paused = false
	if GameState.mode == "unbroken":
		GameState.erase_mode("unbroken")
	GameState.pending = ""
	get_tree().reload_current_scene()


## The last document: a post-mortem in the plain sense of the word, sixty-three years late.
func post_mortem(summary: Dictionary) -> String:
	return "\n".join([
		"LENORE ASHGROVE, aged nine.",
		"",
		"Died at 11:52 at night, the tenth of November, 1930, of diphtheria, at home.",
		"Recorded sixty-three years late. The family did not report it.",
		"",
		"What went well: she was read to, and she wasn't alone.",
		"What didn't: nobody would write it down.",
		"Action items: none. It's morning.",
		"",
		"Filed by %s, Atlas City Courier." % main._who(summary),
	])


## The yard at first light: the footprints cross the wet grass and stop at the smallest stone.
func _small_stone() -> void:
	var set_ := Node3D.new()
	main.add_child(set_)
	set_.global_position = DAWN_AT
	D.box(set_, Vector3(26, 0.1, 26), Vector3(0, -0.05, 0), D.mat("floor_grass", Vector2(26, 26)))
	# Dawn: a wide sky with the light low in it, and the trees black against it
	for i in 9:
		var y := 0.2 + i * 1.5
		var c := Color(1.0, 0.70, 0.42).lerp(Color(0.30, 0.36, 0.56), clampf(i / 7.0, 0.0, 1.0))
		D.box(set_, Vector3(60, 1.52, 0.1), Vector3(0, y, -14.0), D.flat(c, 0.75))
	for i in 11:
		var x := -13.0 + i * 2.6 + 0.7 * (i % 3)
		var tall := 2.2 + 0.9 * (i % 4)
		D.cyl(set_, 0.85, tall, Vector3(x, tall / 2.0, -12.6), D.flat(Color(0.05, 0.05, 0.06)), 6, 0.06)
	for i in 15:
		D.box(set_, Vector3(0.05, 1.1, 0.05), Vector3(-7.0 + i, 0.55, -6.0), D.mat("iron"))
	D.box(set_, Vector3(14.4, 0.05, 0.06), Vector3(0, 0.95, -6.0), D.mat("iron"))
	var stone := D.mat("stone")
	D.box(set_, Vector3(0.52, 0.6, 0.16), Vector3(0, 0.3, 0), stone)
	D.cyl(set_, 0.26, 0.16, Vector3(0, 0.6, 0), stone, 12, -1.0, Vector3(PI / 2, 0, 0))
	D.box(set_, Vector3(0.66, 0.06, 0.3), Vector3(0, 0.03, 0), D.mat("stone_dark"))
	P.W.paint(set_, Vector3(0, 0.5, 0.085), Vector3(0, 0, 1), ["LENORE"], 0.013, Color(0.08, 0.08, 0.09))
	for x: float in [-2.6, 2.7, 4.4]:
		D.box(set_, Vector3(0.6, 0.9, 0.18), Vector3(x, 0.45, -1.6), D.mat("stone_dark"), Vector3(0.05, x * 0.1, 0))
	# What he left: the cassock, folded, and the hand bell on it
	D.box(set_, Vector3(0.5, 0.09, 0.36), Vector3(0.0, 0.05, 0.62), D.flat(Color(0.03, 0.03, 0.035)), Vector3(0, 0.1, 0))
	D.box(set_, Vector3(0.44, 0.05, 0.3), Vector3(0.01, 0.12, 0.62), D.flat(Color(0.045, 0.045, 0.05)), Vector3(0, 0.06, 0))
	D.cyl(set_, 0.05, 0.07, Vector3(0.05, 0.18, 0.62), D.mat("brass"), 8, 0.025)
	D.cyl(set_, 0.012, 0.07, Vector3(0.05, 0.25, 0.62), D.mat("wood_dark"), 6)
	footprints(set_, [Vector3(1.9, 0, 5.2), Vector3(0.9, 0, 3.0), Vector3(0.1, 0, 1.1)], Color(0.62, 0.70, 0.62, 0.5))
	var sun := OmniLight3D.new()
	set_.add_child(sun)
	sun.position = Vector3(-2.5, 2.4, -4.5)
	sun.light_color = Color(1.0, 0.72, 0.45)
	sun.light_energy = 4.5
	sun.omni_range = 12.0
	var fill := OmniLight3D.new()
	set_.add_child(fill)
	fill.position = Vector3(1.5, 2.6, 4.0)
	fill.light_color = Color(0.72, 0.78, 1.0)
	fill.light_energy = 2.0
	fill.omni_range = 9.0
	var cam := Camera3D.new()
	cam.fov = 40.0
	set_.add_child(cam)
	cam.position = Vector3(1.5, 1.9, 5.4)
	cam.look_at(DAWN_AT + Vector3(0.2, 0.4, 0.2), Vector3.UP)
	main.story.beats.end_cut()
	cam.make_current()
	main.set_physics_process(false)   # the level's own cameras leave this one alone
	kind = "morning"
	var t := cam.create_tween()
	t.tween_property(cam, "position", Vector3(0.7, 1.15, 2.9), 13.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var aim := func(_x: float) -> void: cam.look_at(DAWN_AT + Vector3(0.05, 0.38, 0.3), Vector3.UP)
	cam.create_tween().tween_method(aim, 0.0, 1.0, 13.0)
	await main.hud.fade(0.0, 2.2).finished
	main.hud.show_message(main.story.line("dawn.prints"), 4.8)
	await _wait(5.0)
	Sfx.play("bird", -9.0)
	main.hud.show_message(main.story.line("dawn.stone"), 5.2)
	await _wait(5.6)
	await main.hud.fade(1.0, 1.8).finished
	main.hud.show_message("", 0.1)

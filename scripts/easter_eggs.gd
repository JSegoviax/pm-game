extends Node
## Easter eggs: small nods to the games that made P.M., in P.M.'s own words and looks.
## Nothing here copies another game's names, lines, art or music. Each egg alludes to a moment
## or a mechanic and tells it the compound's way. The plan, with sources, is the Claude Doc
## "P.M. Easter egg plan".
##
## Built on the rooms that exist now:
## - Keeper's log (Dormitory): the doorkeeper's book, his hand getting worse each entry.
## - The first turn (East Hallway, reporter 1 only): the stringer the paper sent first.
## - At peace (reporter 1's briefing): the city sleeps easy. It shouldn't.
## - Little Ashgroves: twelve plaster figurines, one a night. Smash all twelve for the
##   Courier letter opener, a quick weapon that never breaks.
## - Observer's lenses (Monitor Room, after you've met him): carry them to the Sanctum.
## - Thirteen bells (Welcome Hall): two wedding rings, found on separate nights, set in the
##   tall clock. It strikes thirteen and gives up a photograph from 1931.
## - Subject Zero's jar (Cold Storage): the lid was pushed off from inside.
## - Ticket 1152 (Cold Storage, from reporter 2): a bug report about this compound.
## - The tonic's roadmap (Staff Lounge): a whiteboard, with a known issue.
## - Keep it or lose it (Staff Lounge): a sticky note on the telex.
## - Eleven fifty-two (the telex): sometimes it prints on its own.
## - The long hallway and Behind you (East Hallway, rare nights after the story runs).
## - Under the float (Old Chapel, once the bearers are up): the bell-ringer's first confession,
##   from Founding Day 1931. He became the Penitent.
## - What you left behind (Hardcore): a reporter who goes missing with ink ribbons leaves them in
##   a satchel where they fell, for the next reporter only.
## - Drop-in (Basement Stairs, some nights from reporter 2): a Kept on the steps with its back to
##   you. Jump down onto it from the top landing and it goes down for a free hit.
## - Past one hundred: the post-mortem's "Compound explored" can pass 100% once tonight's rooms are
##   all walked.
## - Post-mortem template and Filed in record time: see main.gd's post-mortem pages.
##
## Readable documents are in DOCUMENTS (title and text). The paper ones (FILED) also go in the
## Files folder (scripts/lore.gd) as "egg_<id>" when read. They have their own props and places,
## so lore.gd doesn't lay them out. Everything found is remembered in meta.world as "egg_<id>".

const D := preload("res://scripts/dressing.gd")
const P := preload("res://scripts/props.gd")
const MODEL := preload("res://scripts/character_model.gd")

## Every egg the explored figure counts. Finding them all adds the last 11.52%.
const COUNTED := ["keepers_log", "first_turn", "at_peace", "ashgroves", "lenses", "thirteen_bells",
	"subject_zero", "ticket_1152", "roadmap", "sticky_note", "eleven_fifty_two", "long_hallway",
	"behind_you", "record_time", "pressed_flat", "drop_in"]
const EXPLORED_MAX := 111.52
const FIGURINES := 12
const LOOP_PASSES := 4
const LOOP_CHANCE := 0.125   # one night in eight, once the story has run

## Documents kept in the Files folder once read: who wrote them, and when.
const FILED := {
	"keepers_log": {"by": "The doorkeeper", "date": "1931"},
	"ticket_1152": {"by": "The reporter before you", "date": "Last night"},
	"sticky_note": {"by": "Unsigned", "date": "Undated"},
	"float_confession": {"by": "The bell-ringer", "date": "Founding Day, 1931"},
}

const DOCUMENTS := {
	"float_confession": {
		"title": "Under the float",
		"text": "Pushed under the float's platform, where the bearers' feet would hide it: a page torn from the Founding Day order of service, written on the back.\n\nFounding Day, 1931. I carried the front left pole, and at the chapel door I let it dip. Father's likeness leaned toward the floor and every face turned to me. Nobody said a word.\n\nI asked for a penance before anyone could give me one. I will ring the hours, every one of them, for as long as there are hours.\n\nThe bell-ringer",
	},
	"keepers_log": {
		"title": "The Door Book",
		"text": "Kept by the doorkeeper of the Fellowship of the Quiet Hour.\n\nSept. 3, 1931. Locked every door after Compline. Father blessed the keys. Forty-one keys, and I know each by feel.\n\nSept. 9. Took my first spoon of the tonic with the others. Slept well. Swept the chapel.\n\nOct. 2. Two spoons. Walked the rounds twice and did not need the bed.\n\n(No date.) Rounds. Rounds. The keys are heavier. I have more of them now. I don't know where the new ones came from.\n\n(No date.) Someone is in the house who isn't a member. I can hear their shoes.\n\n(No date.) LOCKED LOCKED LOCKED\n\n(The last page, in letters an inch high.) BELL RANG. NOT FOR ME. WAITING FOR THE BELL.",
	},
	"stringer": {
		"title": "The man on the floor",
		"text": "A man in a raincoat, face down on the runner. He's been here a while.\n\nThe press badge on his lapel reads THE COURIER. STRINGER.\n\nThe office sent someone before you. Nobody mentioned it.",
	},
	"subject_zero": {
		"title": "A specimen jar",
		"text": "A jar the size of a bucket, on a shelf of its own. The lid has been pushed off from the inside. Something green is still smeared on the rim, and it still glows a little.\n\nThe label is typed:\nSUBJECT 0. WILL NOT STAY DEAD. WILL TRY ANY BODY. DO NOT REOPEN.\n\nUnder it, in pencil:\nEffects: one small gold ring. Sent down to the Ossuary with the founders.",
	},
	"ticket_1152": {
		"title": "A reporter's notebook",
		"text": "Soaked through. Most of it is shorthand. The last page is set out like a form:\n\nTICKET 1152\nSteps to reproduce:\n1. Enter the Foyer at 11:52.\n2. Open the Records Room.\n3. Observe that the reporter does not come back.\nExpected: the reporter comes back.\nActual: see Cold Storage.\nStatus: WON'T FIX.",
	},
	"roadmap": {
		"title": "A whiteboard",
		"text": "TONIC: THIS QUARTER\n\nNORTH STAR METRIC: a line around the block.\n\nNOW: Benefactor grade. (A sticky note: SHIP MONDAY.)\nNEXT: General grade, twelve crates across the city.\nLATER: Everyone.\n\nRISKS: \"Obedience: working as intended\" has been crossed out. Under it, in another pen: KNOWN ISSUE.",
	},
	"sticky_note": {
		"title": "A sticky note",
		"text": "Stuck to the telex, in capitals:\nIF IT ISN'T TELEXED, IT DIDN'T HAPPEN.",
	},
	"clock": {
		"title": "A tall clock",
		"text": "A tall clock in dark wood, stopped at 11:52. The pendulum door has two little hollows in it, side by side, each the size of a ring. A brass plate: GIVEN BY SILAS AND CLARA ASHGROVE, ON THEIR WEDDING DAY.",
	},
	"figurine": {
		"title": "A plaster figurine",
		"text": "A little plaster Father Ashgrove in his robes, hands folded, eyes painted shut. On the base: %d OF 12. FOR THE FAITHFUL. It's glued down.",
	},
}

var main: Node3D
var entries := {}           # interactables by name, for tests
var loop_night := false     # tonight's East Hallway keeps bringing you back
var loop_pass := 0
var telex_prints := false   # tonight the telex prints on its own
var figurine_spot = null    # where tonight's figurine stands, or null
var _figure: Node3D
var _used := []             # markers tonight's eggs have taken


# ---------------------------------------------------------------- tonight

## Draws tonight's eggs from the seed. Always in the same order, so a paused night matches.
func roll() -> void:
	var r := GameState.rng("eggs")
	var loop_roll := r.randf()
	var telex_roll := r.randf()
	loop_night = main.awake() and (loop_roll < LOOP_CHANCE or GameState.flags.get("egg_force_loop", false))
	telex_prints = loop_night or telex_roll < 0.2
	loop_pass = int(GameState.flags.get("egg_loop_pass", 0))
	var drop_roll := r.randf()   # drawn last, so the rolls above stay what they were
	drop_night = int(GameState.meta.reporter) >= 2 and (drop_roll < DROP_CHANCE or GameState.flags.get("egg_force_drop", false))


## The room dressing. Runs before the rooms are merged into a few meshes.
func build() -> void:
	register_files()
	_build_keepers_log()
	_build_clock()
	_build_jar()
	_build_roadmap()
	_build_sticky_note()
	build_rooms()


## Things that sit on tonight's free item spots, and the scene on reporter 1's first night.
## Runs after the pickups and the residents are placed.
func spawn() -> void:
	_used = []
	_spawn_figurine()
	_spawn_rings()
	_spawn_lenses()
	_spawn_ticket()
	_spawn_letter_opener()
	if found("thirteen_bells") and not GameState.is_sent("lead_congregation"):
		main._pickup("lead_congregation", _clock_drawer())
	_first_turn()
	_observer_aside()
	_spawn_drop()
	_spawn_satchel()


func found(id: String) -> bool:
	return GameState.world("egg_" + id)


func find(id: String) -> void:
	if not found(id):
		GameState.remember("egg_" + id)
		GameState.log_event("egg", {"id": id})


func found_count() -> int:
	return COUNTED.filter(func(id) -> bool: return found(id)).size()


func doc(id: String) -> String:
	return DOCUMENTS[id].text


func _room(name_: String) -> Node3D:
	return main.get_node(name_)


func _add(key: String, pos: Vector3, range_: float, prompt: Callable, action: Callable) -> void:
	entries[key] = main._add_interactable(func() -> Vector3: return pos, range_, prompt, action)


## Puts the paper documents in the Files folder's list. Their room is "egg", which no night
## builds, so lore.gd never lays them out itself; the eggs below place them.
func register_files() -> void:
	if main.lore == null:
		return
	for id in FILED:
		var f: Dictionary = FILED[id]
		main.lore.add_file("egg_" + id, {"title": DOCUMENTS[id].title, "by": f.by, "date": f.date,
			"room": "egg", "text": DOCUMENTS[id].text})


func _read(id: String, text := "") -> void:
	if text == "" and FILED.has(id) and main.lore != null:
		await main.lore.take("egg_" + id)
		return
	main._busy = true
	get_tree().paused = true
	var title: String = DOCUMENTS[id].title if DOCUMENTS.has(id) else id
	var words := text if text != "" else doc(id)
	# The thing itself, drawn, beside what the reporter makes of it (where there's room)
	var pic: Control = main.lore.picture_for("egg_" + id, title, words) if main.lore != null else null
	main.hud.paper_next()
	if pic != null:
		main.hud.picture_next(pic)
	await main.hud.choose(title, ["Done"], true, words)
	if pic != null:
		pic.queue_free()
	get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3


## A free item spot tonight whose id starts with one of `prefixes` (any spot if none given).
func _free_spot(prefixes: Array, r: RandomNumberGenerator):
	var pool: Array = main._free_markers.filter(func(m) -> bool:
		if _used.has(m):
			return false
		if prefixes.is_empty():
			return true
		for p in prefixes:
			if (m.id as String).begins_with(p):
				return true
		return false)
	if pool.is_empty():
		return null
	var m = pool[r.randi_range(0, pool.size() - 1)]
	_used.append(m)
	return m


# ---------------------------------------------------------------- Resident Evil

## The doorkeeper's book, on a nightstand in the corner of the dormitory.
func _build_keepers_log() -> void:
	var room := _room("Dormitory")
	var at := Vector3(5.3, 0, -3.3)
	D.box(room, Vector3(0.5, 0.6, 0.45), at + Vector3(0, 0.3, 0), D.mat("wood_dark"))
	D.box(room, Vector3(0.24, 0.04, 0.32), at + Vector3(0, 0.62, 0), D.flat(Color(0.20, 0.13, 0.08)), Vector3(0, 0.3, 0))
	D.box(room, Vector3(0.22, 0.01, 0.3), at + Vector3(0, 0.645, 0), D.mat("paper"), Vector3(0, 0.3, 0))
	D.cyl(room, 0.02, 0.06, at + Vector3(0.16, 0.63, -0.12), D.mat("iron"), 6)   # a key, left on the book
	_add("keepers_log", main.DORM + at + Vector3(-0.5, 0, 0.3), 1.0,
		func() -> String: return "Read the book",
		func() -> void:
			find("keepers_log")
			_read("keepers_log"))


## Reporter 1's first night: the stringer the Courier sent first, and someone bent over him.
func _first_turn() -> void:
	if int(GameState.meta.reporter) != 1:
		return
	var hall = null
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == "hall":
			hall = r
	if hall == null:
		return
	var fwd: Vector3 = -hall.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3(0, 0, -1)
	# In front of him, unless that's in front of a door: then the body would take the door's prompt
	var at := Vector3.ZERO
	var clear := -1.0
	for turn: float in [0.0, PI, PI / 2, -PI / 2]:
		var spot: Vector3 = hall.global_position + fwd.rotated(Vector3.UP, turn) * 0.9
		spot.x = clampf(spot.x, main.HALL.x - 1.2, main.HALL.x + 1.2)
		spot.z = clampf(spot.z, main.HALL.z - 6.5, main.HALL.z + 6.0)
		spot.y = main.HALL.y
		var gap := INF
		for d in main.doors:
			gap = minf(gap, spot.distance_to(d.pos + d.inward * 1.0))
		if gap > clear + 0.01:
			at = spot
			clear = gap
		if gap >= 1.5:
			break
	var body := MODEL.new()
	body.name = "Stringer"
	main.add_child(body)
	body.build_reporter(0)
	body.global_position = at + Vector3(0, 0.32, 0)
	body.rotation = Vector3(-PI / 2, D.yaw_to(fwd), 0)
	main._blob(body, 0.5)
	# The usual first look is replaced by this one
	GameState.flags["seen_east_hallway"] = true
	GameState.flags["egg_first_turn_due"] = true
	_add("stringer", at, 1.3,
		func() -> String: return "Examine the body",
		func() -> void:
			find("first_turn")
			_read("stringer"))


## Called when the reporter walks into a room.
func on_room(room: String) -> void:
	GameState.remember("seen_" + room.to_snake_case())
	if not main.random_rooms.has(room) and main._bounds.has(room):
		_story_room = room   # tonight's random rooms move every night; story rooms stay put
		_story_pos = main.player.global_position
	if room == press_room and press_state == "armed":
		_start_press()
	if room == "East Hallway" and GameState.flags.get("egg_first_turn_due", false):
		GameState.flags.erase("egg_first_turn_due")
		await get_tree().create_timer(2.2, false).timeout
		main.hud.show_message("Someone is crouched at the end of the hall, over a man in a raincoat. He stops. Slowly, he turns his head.", 5.0)
		find("first_turn")


# ---------------------------------------------------------------- Little Ashgroves

func ashgroves() -> int:
	return int(GameState.meta.get("egg_ashgroves", 0))


func _spawn_figurine() -> void:
	figurine_spot = null
	if ashgroves() >= FIGURINES or GameState.flags.get("egg_figurine_broken", false):
		return
	var m = _free_spot([], GameState.rng("eggs_figurine"))
	if m == null:
		return
	figurine_spot = m.pos
	_figure = Node3D.new()
	main.add_child(_figure)
	_figure.global_position = m.pos
	var plaster := D.flat(Color(0.88, 0.86, 0.80), 0.35)
	D.cyl(_figure, 0.07, 0.03, Vector3(0, 0.015, 0), plaster, 6)
	D.cyl(_figure, 0.06, 0.16, Vector3(0, 0.11, 0), plaster, 6, 0.035)   # the robe
	D.box(_figure, Vector3(0.05, 0.06, 0.05), Vector3(0, 0.22, 0), plaster)  # the head
	D.box(_figure, Vector3(0.03, 0.03, 0.02), Vector3(0, 0.13, 0.04), plaster)  # folded hands
	_figure.rotation.y = GameState.rng("eggs_figurine").randf() * TAU
	_add("figurine", m.pos, 1.2,
		func() -> String:
			if GameState.flags.get("egg_figurine_broken", false):
				return ""
			return "Smash the figurine" if GameState.equipped != "" else "Examine the figurine",
		_use_figurine)


func _use_figurine() -> void:
	var n := ashgroves() + 1
	if GameState.equipped == "":
		main.hud.show_message(DOCUMENTS.figurine.text % n + " You'd need something to hit it with.", 5.0)
		return
	GameState.flags["egg_figurine_broken"] = true
	GameState.meta["egg_ashgroves"] = n
	GameState.save_meta()
	GameState.log_event("egg", {"id": "ashgrove_%d" % n})
	if is_instance_valid(_figure):
		_figure.queue_free()
	if GameState.ITEMS[GameState.equipped].kind == "melee":
		main._wear(GameState.equipped)
	if n >= FIGURINES:
		find("ashgroves")
		main.hud.show_message("It goes to dust. That was the last of the twelve. Upstairs in the Foyer, something small and metal drops onto the reception desk.", 5.5)
		_spawn_letter_opener()
	else:
		main.hud.show_message("It goes to dust. %d of 12. Hollow, like the others will be." % n, 3.5)


## All twelve figurines broken: the Courier's letter opener waits on the Foyer desk every night.
func _spawn_letter_opener() -> void:
	if ashgroves() < FIGURINES or GameState.flags.get("picked_letter_opener", false) or GameState.has_item("letter_opener"):
		return
	if entries.has("letter_opener_spawned"):
		return
	entries["letter_opener_spawned"] = {}
	for m in main.markers:
		if m.id == "foyer_desk":
			main._pickup("letter_opener", m.pos + Vector3(0.45, 0, 0.1))
			return


# ---------------------------------------------------------------- Symphony of the Night

## Once you've met the Observer, his spare spectacles are somewhere in the Monitor Room.
## v0.9.41 (Jaime met him and found nothing: they only came on the next night): their spot is
## kept for them every night, and they turn up the moment you first talk to him, the same
## night he tells you he's lost them. A night resumed from a save puts them back on that spot.
var _lens_at := Vector3.INF
var _lens_out := false

func _spawn_lenses() -> void:
	_lens_out = false
	if found("lenses"):
		return
	var m = _free_spot(["monitor_"], GameState.rng("eggs_spots"))
	_lens_at = m.pos if m != null else main.MONITOR + Vector3(2.2, 0.06, 1.8)
	if GameState.world("met_observer"):
		_put_lenses()


func _put_lenses() -> void:
	if _lens_out or _lens_at == Vector3.INF or found("lenses") or GameState.has_item("observer_lenses"):
		return
	_lens_out = true
	main._pickup("observer_lenses", _lens_at)


## Called as you start talking to him (main.gd, _resident_action): he's about to say he's lost them.
func observer_met() -> void:
	_put_lenses()


func _observer_aside() -> void:
	if found("lenses"):
		return
	for r in main.residents:
		if is_instance_valid(r) and r.kind == "observer":
			var talk: PackedStringArray = r.talk_lines
			talk.append("\"I've lost my spare spectacles again. The amber pair. I never could see Father properly without them.\"")
			r.talk_lines = talk


## In the Sanctum, carrying the spectacles: one more thing to see, once.
func founder_lenses(title: String) -> void:
	if not GameState.has_item("observer_lenses") or GameState.flags.get("egg_lenses_seen", false):
		return
	GameState.flags["egg_lenses_seen"] = true
	find("lenses")
	await main.hud.choose(title, ["Go on"], false,
		"You put on the Observer's spare spectacles. The room turns faintly amber, and so do his eyes: the same amber as the tonic, all the way through.\n\n\"You have been talking with my scientist.\" He smiles. \"He will have told you he cannot sleep. Nor can I, child. Not since 1931.\"")
	GameState.add_lead("lead_sleepless")


## After the story has run he's gone from the Sanctum, but the paper with his photograph on the
## front page is still on his desk. The spectacles show the same thing in the photograph, and the
## Courier printed what he said (Jaime, v0.9.34: "After beating the game the cult leader isn't
## present. Meaning that I can't put on the glasses to see the secret").
func paper_lenses_ready() -> bool:
	return GameState.has_item("observer_lenses") and not GameState.flags.get("egg_lenses_seen", false)


func paper_lenses() -> void:
	if not paper_lenses_ready():
		return
	GameState.flags["egg_lenses_seen"] = true
	find("lenses")
	main._busy = true
	get_tree().paused = true
	await main.hud.choose("The Courier", ["Go on"], false,
		"You put on the Observer's spare spectacles and look at the front page. In the photograph Father Ashgrove is smiling at the camera, and through the amber glass his eyes are the colour of the tonic, all the way through.")
	await main.hud.choose("The Courier", ["Done"], false,
		"Under the photograph, the line the Courier printed, circled in green ink:\n\n\"I have not slept,\" Father Ashgrove told our reporter, \"since 1931.\"")
	get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3
	GameState.add_lead("lead_sleepless")


# ---------------------------------------------------------------- Thirteen bells

const RINGS := ["ring_silas", "ring_ada"]

func _clock_at() -> Vector3:
	return Vector3(4.72, 0, 4.6)


func _clock_drawer() -> Vector3:
	return main.WELCOME + _clock_at() + Vector3(-0.3, 0.72, 0)


func rings_set() -> int:
	return RINGS.filter(func(r) -> bool: return GameState.world("egg_" + r + "_set")).size()


func _build_clock() -> void:
	var room := _room("WelcomeHall")
	var c := _clock_at()
	D.box(room, Vector3(0.42, 2.3, 0.55), c + Vector3(0, 1.15, 0), D.mat("wood_dark"))
	D.box(room, Vector3(0.48, 0.12, 0.6), c + Vector3(0, 2.36, 0), D.mat("wood"))
	D.box(room, Vector3(0.02, 0.9, 0.3), c + Vector3(-0.22, 0.9, 0), D.flat(Color(0.12, 0.10, 0.08)))   # the pendulum door
	D.cyl(room, 0.02, 0.6, c + Vector3(-0.23, 1.0, 0), D.mat("brass"), 6, -1.0, Vector3(0, 0, 0))
	P.clock(room, c + Vector3(-0.22, 1.95, 0), Vector3(-1, 0, 0))
	_add("clock", main.WELCOME + c + Vector3(-0.8, 0, 0), 1.0,
		func() -> String:
			if found("thirteen_bells"):
				return "Look at the clock"
			for r in RINGS:
				if GameState.has_item(r):
					return "Set the ring in the clock"
			return "Examine the clock",
		_use_clock)


func _use_clock() -> void:
	if found("thirteen_bells"):
		main.hud.show_message("The clock says 11:52. It has said 11:52 since it struck thirteen.", 3.5)
		return
	var held := ""
	for r in RINGS:
		if GameState.has_item(r):
			held = r
	if held == "":
		var text := doc("clock")
		if rings_set() == 1:
			text += "\n\nOne of the hollows already holds a ring."
		await _read("clock", text)
		return
	GameState.remove_item(held)
	GameState.remember("egg_" + held + "_set")
	if rings_set() < 2:
		main.hud.show_message("The ring fits one hollow exactly. Somewhere inside, a gear moves one tooth and stops.", 4.0)
		return
	find("thirteen_bells")
	main._busy = true
	get_tree().paused = true
	await main.hud.choose("The tall clock", ["Count"], false, "The second ring fits. The hands don't move from 11:52, but the pendulum swings by itself, and the clock begins to strike.")
	await main.hud.choose("The tall clock", ["Keep counting"], false, "Nine. Ten. Eleven. Twelve.")
	await main.hud.choose("The tall clock", ["Done"], false, "Thirteen.\n\nA drawer you hadn't noticed slides out of the base.")
	get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3
	main._pickup("lead_congregation", _clock_drawer())


## The first ring is upstairs (the Infirmary or the Chapel). The second shows up below, in the
## Ossuary, once the first is in the clock: the jar in Cold Storage says where.
func _spawn_rings() -> void:
	if found("thirteen_bells"):
		return
	var r := GameState.rng("eggs_spots")
	if not GameState.world("egg_ring_silas_set") and not GameState.has_item("ring_silas"):
		var m = _free_spot(["infirmary_", "chapel_"], r)
		if m != null:
			main._pickup("ring_silas", m.pos)
	elif GameState.world("egg_ring_silas_set") and not GameState.world("egg_ring_ada_set"):
		var m = _free_spot(["ossuary_"], r)
		if m != null:
			main._pickup("ring_ada", m.pos)


# ---------------------------------------------------------------- Dead Cells

func _build_jar() -> void:
	var room := _room("ColdStorage")
	var shelf := Vector3(-3.78, 1.1, 0.6)
	D.box(room, Vector3(0.36, 0.05, 0.7), shelf, D.mat("steel"))
	var glass := D.flat(Color(0.45, 0.85, 0.55), 0.5)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.45
	D.cyl(room, 0.15, 0.36, shelf + Vector3(0, 0.205, 0), glass, 8)
	D.cyl(room, 0.12, 0.05, shelf + Vector3(0.05, 0.05, 0.28), D.mat("steel"), 8, -1.0, Vector3(0.4, 0, 0.3))   # the lid, on the shelf
	D.box(room, Vector3(0.01, 0.1, 0.14), shelf + Vector3(0.155, 0.2, 0), D.mat("note"))
	main._light(room, shelf + Vector3(0.4, 0.3, 0), Color(0.4, 1.0, 0.5), 0.5, 1.8, true)
	_add("subject_zero", main.COLD + Vector3(-3.15, 0, 0.6), 0.9,
		func() -> String: return "Look at the jar",
		func() -> void:
			find("subject_zero")
			_read("subject_zero"))


## From the second reporter on, the one before left their notebook here.
func _spawn_ticket() -> void:
	if int(GameState.meta.reporter) < 2:
		return
	var at: Vector3 = main.COLD + Vector3(-3.25, 0.05, -3.25)
	var book := Node3D.new()
	main.add_child(book)
	book.global_position = at
	D.box(book, Vector3(0.12, 0.02, 0.17), Vector3(0, 0.01, 0), D.flat(Color(0.18, 0.16, 0.14), 0.3), Vector3(0, 0.5, 0))
	D.box(book, Vector3(0.11, 0.004, 0.16), Vector3(0, 0.022, 0), D.mat("paper", Vector2(1, 1), Color.WHITE, 0.3), Vector3(0, 0.5, 0))
	main._blob(book, 0.2)
	_add("ticket_1152", at, 1.1,
		func() -> String: return "Read the notebook",
		func() -> void:
			find("ticket_1152")
			main.interactables.erase(entries.ticket_1152)
			book.queue_free()
			_read("ticket_1152"))


## Staff Lounge, by the telex.
func _build_sticky_note() -> void:
	if not main.has_meta("telex_at"):
		return
	var room := _room("StaffLounge")
	var at: Vector3 = main.get_meta("telex_at") - main.LOUNGE
	D.box(room, Vector3(0.08, 0.005, 0.08), at + Vector3(0.12, 0.31, 0.0), D.flat(Color(0.95, 0.85, 0.25), 0.4), Vector3(0, 0.3, 0))


## Before the telex's own menu: the note, and some nights the telex prints on its own.
func telex() -> void:
	if not GameState.flags.get("egg_sticky_read", false):
		GameState.flags["egg_sticky_read"] = true
		find("sticky_note")
		await _read("sticky_note")
	if telex_prints and not GameState.flags.get("egg_telex_printed", false):
		GameState.flags["egg_telex_printed"] = true
		find("eleven_fifty_two")
		var tail := "\n\nThen it stops, and the paper tears off by itself." if not loop_night \
			else "\n\nThen, underneath, one more line: EAST HALLWAY. COUNT THE DOORS."
		await _read("The telex", "Before you touch it, the telex starts on its own.\n\n1152 1152 1152 1152\n1152 1152 1152 1152" + tail)


# ---------------------------------------------------------------- the product manager

func _build_roadmap() -> void:
	var room := _room("StaffLounge")
	var c := Vector3(2.95, 1.6, 1.75)
	D.box(room, Vector3(0.04, 0.8, 1.1), c, D.flat(Color(0.88, 0.89, 0.86), 0.25))
	D.box(room, Vector3(0.05, 0.84, 0.03), c + Vector3(0, 0, -0.565), D.mat("steel"))
	D.box(room, Vector3(0.05, 0.84, 0.03), c + Vector3(0, 0, 0.565), D.mat("steel"))
	for i in 4:
		D.box(room, Vector3(0.01, 0.03, 0.5 - i * 0.08), c + Vector3(-0.025, 0.25 - i * 0.14, -0.15), D.flat(Color(0.15, 0.2, 0.45)))
	D.box(room, Vector3(0.01, 0.1, 0.1), c + Vector3(-0.025, 0.12, 0.32), D.flat(Color(0.95, 0.85, 0.25), 0.3))
	_add("roadmap", main.LOUNGE + Vector3(2.3, 0, 1.75), 0.9,
		func() -> String: return "Read the whiteboard",
		func() -> void:
			find("roadmap")
			await _read("roadmap")
			GameState.add_lead("lead_roadmap"))


## The post-mortem's action item: one thing the next reporter should do differently.
func action_item(s: Dictionary) -> String:
	var where := str(s.get("cause", "")).trim_prefix("caught in ")
	if not (s.get("lost", []) as Array).is_empty():
		return "find a typewriter or the telex before you go any further."
	if where == "Records Room" and GameState.equipped == "":
		return "do not open the Records Room before you have a weapon."
	if where in ["Ossuary", "Choir Nave"]:
		return "walk past the ones who can't see. Don't run."
	if where in ["Cold Storage", "Lab Corridor", "Trial Ward"]:
		return "the lab is a long way from anything. Take bandages down."
	if int(s.get("hits", 0)) >= 4:
		return "you can shove them. Then leave the room."
	return "send home what you find. The compound keeps the rest."


## "Compound explored": how many of tonight's rooms any reporter has walked into, and past 100%
## for the eggs. Only tonight's rooms count: the random rooms change every night, so counting
## every room ever seen reached 100% long before the compound had been walked (v0.9.31).
func explored(rooms: Array) -> float:
	var seen := 0
	for room in rooms:
		if GameState.world("seen_" + str(room).to_snake_case()):
			seen += 1
	var pct := minf(100.0, 100.0 * seen / maxf(1.0, rooms.size()))
	if pct < 100.0:
		return pct
	return minf(EXPLORED_MAX, 100.0 + (EXPLORED_MAX - 100.0) * found_count() / COUNTED.size())


# ---------------------------------------------------------------- Super Metroid

## Reporter 1's briefing, before anyone has gone missing.
func at_peace_text() -> String:
	if int(GameState.meta.reporter) != 1 or not (GameState.meta.history as Array).is_empty():
		return ""
	return "The editor's note: \"Perennial says the last of its tonic is under lock and key, and the city can sleep easy. Our stringer went out Friday to make sure. He hasn't filed. Find out why.\""


## After the true ending: the last page of the file, with a photograph that depends on how long
## the whole investigation took, every reporter's night added together.
func filed_page(summary: Dictionary) -> String:
	find("record_time")
	var total := 0.0
	for s in GameState.meta.get("history", []):
		total += float(s.get("time", 0.0))
	var mins := int(total / 60.0)
	var n := int(summary.get("reporter", GameState.meta.reporter))
	var photo := ""
	if total < 2.0 * 3600.0:
		photo = "%s on the Courier's front steps in their own clothes, grinning at the camera like it's any other Monday." % GameState.reporter_name(n)
	elif total < 5.0 * 3600.0:
		photo = "%s on the Courier's front steps, still in the coat, collar up, not quite smiling." % GameState.reporter_name(n)
	else:
		photo = "%s on the Courier's front steps in the coat, one hand bandaged, looking past the camera at something that isn't there." % GameState.reporter_name(n)
	var reporters := (GameState.meta.history as Array).size()
	return "\n".join([
		"Story filed. %d %s, %d:%02d in the compound altogether, by our clock." % [reporters, "reporter" if reporters == 1 else "reporters", mins / 60, mins % 60],
		"",
		"What went well: the whole story reached the office, and it ran.",
		"What didn't: %s" % ("nothing worth writing down." if reporters == 1 else "%d reporters didn't come back to read it." % (reporters - 1)),
		"Action items for the next reporter: none. The file is closed.",
		"",
		"Photo on file: " + photo,
	] + ([] if not found("strays") else ["",
		"Pinned under it, a clipping from the Lisle Gazette: three stray dogs were seen running down the Lisle road the night the police went in. Nobody has claimed them."]))


# ---------------------------------------------------------------- P.T.

## The East Hallway's far door, on a loop night: it opens onto the near end of the same hall.
## Four passes, one thing different each time. The fifth time, it's the Records Room again.
## Returns true when it has taken the door over.
func door_override(d: Dictionary) -> bool:
	if press_state == "falling" and str(d.get("_from", "")) == press_room:
		main.hud.show_message("The door won't move. Its lock has dropped on its own.", 3.0)
		return true
	if not loop_night or str(d.get("room", "")) != "Records Room" or main._room != "East Hallway":
		return false
	if d.has("flag") and not GameState.world(str(d.flag)):
		return false   # still locked: the door does what it always does
	if loop_pass >= LOOP_PASSES:
		return false
	loop_pass += 1
	GameState.flags["egg_loop_pass"] = loop_pass
	_loop_pass()
	return true


func _loop_pass() -> void:
	var hall := _room("EastHallway")
	var line: String = ["East Hallway. Again.", "East Hallway.", "East Hallway.", "East Hallway."][loop_pass - 1]
	await main._travel(main.HALL + Vector3(0, 0.05, 6.5), 0.0, "East Hallway", line)
	match loop_pass:
		1:
			main.hud.show_message("The same runner. The same benches. The door at the far end is the door you just went through.", 4.5)
		2:
			for l in hall.find_children("*", "OmniLight3D", true, false):
				(l as OmniLight3D).light_color = Color(1.0, 0.45, 0.35)
			main.hud.show_message("The lights have gone red. Somewhere in the walls, a radio reads out tonight's date, then your reporter number.", 5.0)
		3:
			main.hud.show_message("The runner is wet. A line of footprints goes to the far door, and none come back.", 4.5)
		4:
			find("long_hallway")
			find("behind_you")
			for l in hall.find_children("*", "OmniLight3D", true, false):
				(l as OmniLight3D).light_energy *= 0.5
			await get_tree().create_timer(2.5, false).timeout
			main.hud.show_message("In the glass of the nearest portrait, someone is standing right behind you. Round spectacles. A clipboard. You turn around. Nobody.", 6.0)
			await get_tree().create_timer(6.0, false).timeout
			GameState.add_lead("lead_loop")
			main.hud.show_message("A page from a clipboard has been pushed under the far door.", 3.5)


# ---------------------------------------------------------------- the random rooms

## Eggs that belong to a random room's template. Each one comes up on any night its room is
## built, so the Kennel's and the Old Chapel's start working as soon as the grounds and the
## crypt get random rooms, with no change here.
const ROOM_EGGS := {"trophy_room": "_build_pressed", "kennel": "_build_strays", "old_chapel": "_build_procession"}
const PRESS_TOP := 3.9       # where the Trophy Room's false ceiling sits
const PRESS_LOW := 2.05      # how low it gets: a hat's height over the reporter's head
const PRESS_TIME := 16.0     # seconds from the top to the bottom
const PRESS_CHANCE := 0.35   # a night with the Trophy Room arms it this often (from reporter 2)

var press_room := ""         # tonight's Trophy Room, when its ceiling is armed
var press_state := ""        # "armed", "falling", "rising" or "done"
var _press_t := 0.0
var _slab: Node3D
var _press_cam: Camera3D
var _dogs: Array = []
var _bearers: Array = []
var _float_woken := false
var _story_room := ""        # the last story room walked into, and where
var _story_pos := Vector3.ZERO    # the bearers are up: what they stood on can be looked under


## Called from build(), once the random rooms are up.
func build_rooms() -> void:
	var names: Array = main.random_rooms.keys()
	names.sort()
	for n in names:
		var id := str(main.random_rooms[n].id)
		if ROOM_EGGS.has(id):
			call(ROOM_EGGS[id], n)


## The middle of a room's floor.
func _floor_of(n: String) -> Vector3:
	var b: AABB = main._bounds[n]
	var c := b.get_center()
	return Vector3(c.x, b.position.y + 1.0, c.z)


func _holder(n: String, at: Vector3) -> Node3D:
	var h := Node3D.new()
	h.name = "Egg_" + n.to_pascal_case()
	main.add_child(h)
	h.global_position = at
	return h


## Resident Evil's crushing ceiling, as a newspaper joke. The Trophy Room (8 x 6): the plaques
## hang on the north wall, its doors are south (0, 2.94) and east (3.94, 0).
func _build_pressed(n: String) -> void:
	var at := _floor_of(n)
	var h := _holder(n, at)
	# Scratched into the plaster by the south door, low down, by someone sitting on the floor
	var dark := D.flat(Color(0.12, 0.10, 0.08))
	for i in 5:
		D.box(h, Vector3(0.18 + 0.04 * (i % 2), 0.012, 0.01), Vector3(2.0, 0.42 + i * 0.07, 2.96), dark, Vector3(0, 0, 0.1 * (i - 2)))
	_add("press_note", at + Vector3(2.0, 0, 2.35), 0.9,
		func() -> String: return "Read the scratches",
		func() -> void:
			_read("The scratches", "Scratched into the plaster, low down, by someone sitting on the floor:\n\nNEARLY WENT TO PRESS MYSELF IN HERE.\nTURN THE CRANK. DON'T WAIT FOR THE BELL."))
	# The crank, under the middle plaque
	D.box(h, Vector3(0.22, 0.22, 0.04), Vector3(0.5, 1.0, -2.97), D.mat("brass"))
	D.cyl(h, 0.025, 0.2, Vector3(0.5, 1.0, -2.88), D.mat("iron"), 6, -1.0, Vector3(PI / 2, 0, 0))
	D.box(h, Vector3(0.04, 0.16, 0.04), Vector3(0.5, 0.93, -2.79), D.mat("wood_dark"))
	_add("press_crank", at + Vector3(0.5, 0, -2.35), 1.0,
		func() -> String: return "Turn the crank",
		_turn_crank)
	var r := GameState.rng("eggs_press")
	var chance := PRESS_CHANCE if not found("pressed_flat") else PRESS_CHANCE * 0.3
	if int(GameState.meta.reporter) >= 2 and r.randf() < chance:
		arm_press(n)


## Sets the Trophy Room's ceiling to come down the next time the reporter walks in.
func arm_press(n: String) -> void:
	var at := _floor_of(n)
	press_room = n
	press_state = "armed"
	if _slab != null:
		return
	# The false ceiling: iron plates facing down, out of sight until it moves
	_slab = Node3D.new()
	_slab.name = "PressCeiling"
	main.add_child(_slab)
	_slab.global_position = at + Vector3(0, PRESS_TOP, 0)
	var plate := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(7.9, 5.9)
	plate.mesh = pm
	plate.material_override = D.mat("iron", Vector2(2, 2))
	plate.rotation.x = PI   # faces the floor
	_slab.add_child(plate)
	for x in [-3, -1, 1, 3]:
		for z in [-2, 0, 2]:
			D.cyl(_slab, 0.05, 0.12, Vector3(x, -0.06, z), D.mat("iron"), 6, 0.0)   # the studs
	_slab.visible = false
	# A low camera in the far corner, looking up, so the ceiling can be seen coming down
	_press_cam = Camera3D.new()
	_press_cam.fov = 70.0
	main.add_child(_press_cam)
	_press_cam.global_position = at + Vector3(-3.5, 0.7, 2.6)
	_press_cam.look_at(at + Vector3(1.2, 2.4, -1.6))
	for z in main.zones:
		if z.room == n:
			_press_cam.cull_mask = (z.camera as Camera3D).cull_mask
			break


func _start_press() -> void:
	await get_tree().create_timer(0.8, false).timeout
	if press_state != "armed" or main._room != press_room:
		return
	press_state = "falling"
	_press_t = 0.0
	find("pressed_flat")
	Sfx.play("door_bang", -2.0)
	_slab.visible = true
	_press_cam.current = true
	main.hud.show_message("The door slams behind you. Somewhere above, gears catch.", 4.0)
	await get_tree().create_timer(1.6, false).timeout
	while press_state == "falling":
		Sfx.play("chain", -6.0)
		await get_tree().create_timer(1.4, false).timeout


func _turn_crank() -> void:
	match press_state:
		"falling":
			press_state = "rising"
			Sfx.play("unlock", -3.0)
			main.hud.show_message("You throw your weight on the crank. The ceiling shudders, stops, and creaks back up.", 5.0)
		"rising", "done":
			main.hud.show_message("The crank turns freely now. Nothing happens.", 3.0)
		_:
			main.hud.show_message("A brass crank under the plaques. The plate says TURN FOR SERVICE. It won't move.", 4.0)


func _process(delta: float) -> void:
	_drop_watch()
	if press_state == "falling":
		_press_t += delta
		_slab.global_position.y = _floor_of(press_room).y + lerpf(PRESS_TOP, PRESS_LOW, minf(1.0, _press_t / PRESS_TIME))
		if _press_cam and not _press_cam.current and main._room == press_room:
			_press_cam.current = true
		if _press_t >= PRESS_TIME:
			press_state = "rising"
			Sfx.play("impact", -2.0)
			if main.player and main.player.health > 1 and main._room == press_room:
				main.player.take_hit(_slab.global_position, 1)
			main.hud.show_message("The ceiling stops an inch over your hat. Something in it jams, and it grinds back up.", 5.0)
	elif press_state == "rising":
		_slab.global_position.y += delta * 0.6
		if _slab.global_position.y >= _floor_of(press_room).y + PRESS_TOP:
			press_state = "done"
			_slab.visible = false
			if _press_cam.current:
				_press_cam.current = false
				main._update_camera(true)
	for d in _dogs:
		if is_instance_valid(d) and d.has_meta("tail"):
			(d.get_meta("tail") as Node3D).rotation.y = sin(Time.get_ticks_msec() * 0.012 + d.get_meta("phase")) * 0.6


## Super Metroid's animals: three strays penned in the Kennel (on its "shut" layout). Lift the
## latch and they find their own way out, and the true ending's file remembers them.
func _build_strays(n: String) -> void:
	if found("strays") or main._layout.get(n, "") != "shut":
		return
	var at := _floor_of(n)
	var h := _holder(n, at)
	var coats := [Color(0.42, 0.30, 0.18), Color(0.20, 0.18, 0.16), Color(0.62, 0.56, 0.46)]
	for i in 3:
		var dog := _dog(coats[i], i)
		h.add_child(dog)
		dog.position = Vector3(-0.67 + i * 1.67, 0, -1.6 - 0.12 * (i % 2))
		dog.rotation.y = 0.4 * (i - 1)
		_dogs.append(dog)
	_add("strays", at + Vector3(1.0, 0, -0.55), 1.0,
		func() -> String: return "" if found("strays") else "Lift the latch",
		_free_dogs)


## A thin dog, made of boxes, facing +z. Its tail wags.
func _dog(coat: Color, i: int) -> Node3D:
	var d := Node3D.new()
	var m := D.flat(coat, 0.3)
	D.box(d, Vector3(0.18, 0.18, 0.5), Vector3(0, 0.36, 0), m)
	D.box(d, Vector3(0.14, 0.14, 0.2), Vector3(0, 0.5, 0.3), m)
	D.box(d, Vector3(0.08, 0.07, 0.1), Vector3(0, 0.46, 0.44), D.flat(coat.darkened(0.3), 0.3))
	for s: int in [-1, 1]:
		D.box(d, Vector3(0.04, 0.08, 0.03), Vector3(s * 0.05, 0.61, 0.26), m)
		D.box(d, Vector3(0.05, 0.28, 0.05), Vector3(s * 0.06, 0.14, 0.19), m)
		D.box(d, Vector3(0.05, 0.28, 0.05), Vector3(s * 0.06, 0.14, -0.19), m)
	var tail := Node3D.new()
	tail.position = Vector3(0, 0.42, -0.25)
	d.add_child(tail)
	D.box(tail, Vector3(0.04, 0.04, 0.22), Vector3(0, 0.04, -0.1), m, Vector3(0.5, 0, 0))
	d.set_meta("tail", tail)
	d.set_meta("phase", i * 1.7)
	return d


func _free_dogs() -> void:
	if found("strays"):
		return
	find("strays")
	Sfx.play("chain", -3.0)
	main.hud.show_message("You lift the latch bar. The three of them look at you, then past you, and squeeze out under the back boards through a gap you hadn't seen. A way out, if you were smaller.", 7.0)
	for d in _dogs:
		if is_instance_valid(d):
			var t := create_tween()
			t.tween_property(d, "position", d.position + Vector3(0, -0.5, -0.9), 1.2).set_delay(0.6 + randf() * 0.4)
			t.tween_callback(d.queue_free)
	_dogs.clear()


## Holy Week, P.M.'s way: after the story runs, the Old Chapel holds the float the congregation
## carried on founding day in 1931, and four of the Kept still standing at its poles.
## The Old Chapel (8 x 10): altar north at z -4, pews either side of the aisle from z -1.
func _build_procession(n: String) -> void:
	if not main.awake():
		return
	var at := _floor_of(n)
	var h := _holder(n, at)
	var c := Vector3(-2.7, 0, -3.3)
	var wood := D.mat("wood_dark")
	main._solid(h, Vector3(1.3, 1.0, 0.8), c + Vector3(0, 0.5, 0))
	D.box(h, Vector3(1.2, 0.2, 0.7), c + Vector3(0, 0.7, 0), wood)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			D.box(h, Vector3(0.08, 0.6, 0.08), c + Vector3(sx * 0.5, 0.3, sz * 0.28), wood)
		D.cyl(h, 0.04, 2.1, c + Vector3(0, 0.8, sx * 0.3), wood, 6, -1.0, Vector3(0, 0, PI / 2))
	# The founder, in plaster, three feet tall, hands folded
	var plaster := D.flat(Color(0.86, 0.84, 0.78), 0.35)
	D.cyl(h, 0.2, 0.62, c + Vector3(0, 1.11, 0), plaster, 8, 0.11)
	D.box(h, Vector3(0.15, 0.18, 0.15), c + Vector3(0, 1.52, 0), plaster)
	D.box(h, Vector3(0.09, 0.08, 0.06), c + Vector3(0, 1.2, 0.12), plaster)
	for i in 6:
		var a := i * TAU / 6.0
		D.cyl(h, 0.025, 0.04 + 0.03 * (i % 3), c + Vector3(cos(a) * 0.45, 0.82, sin(a) * 0.25), D.flat(Color(0.9, 0.86, 0.7)), 5)
	main._light(h, c + Vector3(0, 1.2, 0.5), Color(1.0, 0.7, 0.4), 0.6, 3.5, true)
	# The bearers, heads down, where they stopped
	for p in [Vector3(-1.0, 0, -0.6), Vector3(1.0, 0, -0.6), Vector3(-1.0, 0, 0.6), Vector3(1.0, 0, 0.6)]:
		var b := MODEL.new()
		h.add_child(b)
		b.build_kind("member", "bearer%d" % _bearers.size())
		b.position = c + p
		b.rotation = Vector3(0.18, PI if p.z < 0 else 0.0, 0)
		_bearers.append(b)
	_add("procession", at + c + Vector3(0, 0, 0.95), 1.0,
		func() -> String: return "Touch the float" if not _bearers.is_empty() else ("Look under the float" if _float_woken else ""),
		func() -> void:
			if not _bearers.is_empty():
				_touch_float(n)
			elif _float_woken:
				find("float_confession")
				await _read("float_confession"))


func _touch_float(n: String) -> void:
	if _bearers.is_empty():
		return
	find("procession")
	main.hud.show_message("The plaster is warm. All four of them lift their heads.", 4.0)
	Sfx.play("rise", -2.0)
	var i := 0
	for b in _bearers:
		var pos: Vector3 = b.global_position
		var yaw: float = b.global_rotation.y
		b.queue_free()
		main._spawn_resident({"id": "bearer_%d" % i, "kind": "member", "room": n, "threshold": 0,
			"turn": "He puts down his pole.", "she": false}, pos + Vector3(0, 0.05, 0), yaw)
		var r = main.residents[-1]
		if r.has_method("start_hostile"):
			r.start_hostile()
		i += 1
	_bearers.clear()
	_float_woken = true


# ---------------------------------------------------------------- The last edition

## An extra run after the true ending: the Courier's photographer, whom the office never sent in,
## starts in Ashgrove's Sanctum with a fixed kit and has to reach the Foyer's front doors in one
## go, with no typewriter. Finishing it opens a second run as a walking bottle of tonic with only
## a letter opener. Nothing either run does stays: GameState keeps the real game aside.
const LAST_START := Vector3(80, 0.05, 122.5)   # just inside the Sanctum, by its door (main.SANCTUM + (0, 0.05, 2.5))
const FRONT_DOORS := Vector3(0, 0, 4.3)        # the Foyer's south wall, where everyone else came in
const NO_TYPEWRITER := "No typewriter tonight. The plates go out in one go, or not at all."
const LAST := {
	"photographer": {
		"intro": "The Courier's photographer, who was never sent in\nAshgrove's Sanctum, 11:52 P.M.\n\nThe plates are in the bag. Get them out the front doors. No typewriter tonight.",
		"kit": ["revolver", "rounds_box", "rounds_box", "bandages", "bandages"],
		"headline": "THE PICTURES FROM INSIDE",
		"subhead": "Courier photographer walks out the front doors",
		"body": "The Courier never sent its photographer into the Ashgrove compound. The photographer went anyway, the night after our story ran, and came out the front doors at dawn with a bag of plates. Today's edition prints them: the Sanctum, the Choir Nave, and the faces of the Kept, who still keep the hours. Perennial declined to comment on the photographs.",
		"lost": "The photographs never made the edition.",
	},
	"bottle": {
		"intro": "A bottle of Perennial tonic, with legs\nAshgrove's Sanctum, 11:52 P.M.\n\nIt has decided to leave. It has a letter opener. Good luck to it.",
		"kit": ["letter_opener"],
		"headline": "TONIC LEAVES COMPOUND ON FOOT",
		"subhead": "Last bottle of Perennial seen walking toward the city",
		"body": "Perennial said the last of its tonic was under lock and key. Witnesses at the compound gate say one bottle let itself out. It was carrying a letter opener and seemed in no hurry. The company asks anyone who sees it not to drink it. This is the last edition on the matter.",
		"lost": "The bottle never reached the front doors. Nobody drank it, at least.",
	},
}

var _bottle: Node3D


## The title's choice, once the true ending is in: who runs tonight, or "" to go back.
static func last_edition_menu(hud: CanvasLayer) -> String:
	var opts := ["The photographer"]
	if GameState.world("egg_last_edition_photographer"):
		opts.append("The tonic bottle")
	opts.append("Back")
	var i: int = await hud.choose("The last edition", opts, true,
		"One run from Ashgrove's Sanctum to the front doors, with only what you're handed. No typewriter. Nothing it does stays in your game.")
	if i < 0:
		return ""
	match opts[i]:
		"The photographer":
			return "photographer"
		"The tonic bottle":
			return "bottle"
	return ""


func last_intro() -> String:
	return str(LAST.get(GameState.last_edition, LAST.photographer).intro)


## Builds the run: every door the compound has ever opened stands open, the kit is handed out,
## the runner is dressed, and the Foyer gets its front doors back.
func build_last_edition() -> void:
	var run: Dictionary = LAST.get(GameState.last_edition, LAST.photographer)
	for d in main.doors:
		var flag: String = d.flag
		if flag != "" and flag != "never_open":
			GameState.meta.world[flag] = true   # the run's copy of the game only
	for id in run.kit:
		GameState.add_item(id)
	GameState.load_from_bag("revolver")   # the photographer comes in with it loaded
	GameState.equipped = "revolver" if GameState.has_item("revolver") else str(run.kit[0])
	_dress_runner()
	# The front doors: two tall leaves of dark wood in the Foyer's south wall
	var doors := Node3D.new()
	doors.name = "FrontDoors"
	main.add_child(doors)
	doors.position = Vector3(0, 0, 4.93)
	for x in [-0.56, 0.56]:
		D.box(doors, Vector3(1.08, 2.6, 0.1), Vector3(x, 1.3, 0), D.mat("wood_dark"))
		D.box(doors, Vector3(0.05, 0.22, 0.05), Vector3(x * 0.2, 1.15, -0.08), D.mat("brass"))
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.8, -0.5)
	l.light_color = Color(0.7, 0.8, 1.0)
	l.light_energy = 0.8
	l.omni_range = 3.5
	doors.add_child(l)
	_add("front_doors", FRONT_DOORS, 1.5,
		func() -> String: return "Go out the front doors",
		func() -> void: await finish_last_edition())


func _dress_runner() -> void:
	var p: Node3D = main.player
	if GameState.last_edition == "bottle":
		p._body.visible = false
		_bottle = Node3D.new()
		_bottle.name = "TonicBottle"
		p.add_child(_bottle)
		var amber := D.flat(Color(0.55, 0.30, 0.08))
		D.cyl(_bottle, 0.26, 1.0, Vector3(0, 0.62, 0), amber, 8)
		D.cyl(_bottle, 0.26, 0.22, Vector3(0, 1.23, 0), amber, 8, 0.09)
		D.cyl(_bottle, 0.09, 0.22, Vector3(0, 1.45, 0), amber, 8)
		D.cyl(_bottle, 0.11, 0.08, Vector3(0, 1.6, 0), D.flat(Color(0.12, 0.12, 0.12)), 8)
		D.cyl(_bottle, 0.265, 0.36, Vector3(0, 0.7, 0), D.flat(Color(0.92, 0.88, 0.74)), 8)
		for x in [-0.11, 0.11]:
			D.box(_bottle, Vector3(0.07, 0.14, 0.07), Vector3(x, 0.07, 0), D.flat(Color(0.2, 0.15, 0.1)))
	else:
		p.dress(1152)   # someone the paper never numbered
		var cam := D.box(p._body, Vector3(0.17, 0.11, 0.09), Vector3(0.05, 1.18, -0.21), D.flat(Color(0.08, 0.08, 0.08)))
		cam.name = "PressCamera"
		D.cyl(p._body, 0.035, 0.06, Vector3(0.05, 1.18, -0.27), D.flat(Color(0.25, 0.25, 0.28)), 8, -1.0, Vector3(PI / 2, 0, 0))


## The front doors: the run's own front page, then back to the title with the real game as it was.
func finish_last_edition() -> void:
	if main._dead:
		return
	main._dead = true
	var who := GameState.last_edition
	var run: Dictionary = LAST.get(who, LAST.photographer)
	main.hud.set_prompt("")
	get_tree().paused = true
	await main.hud.fade(1.0, 1.6).finished
	await main.endings.front_page(run.headline, run.subhead, run.body, 1152)
	GameState.end_last_edition(true)
	get_tree().paused = false
	GameState.pending = ""
	get_tree().reload_current_scene()


## Caught on the way out: one line, then the title. No reporter goes missing.
func last_edition_lost() -> void:
	var run: Dictionary = LAST.get(GameState.last_edition, LAST.photographer)
	await get_tree().create_timer(0.8).timeout
	await main.hud.fade(1.0, 1.6).finished
	main.hud.paper_next()
	await main.hud.choose("THE LAST EDITION", ["Back to the title"], false, run.lost)
	GameState.end_last_edition()
	GameState.pending = ""
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- Drop-in

## Some nights a Kept stands on the Basement Stairs with its back to the landing. Jump onto it
## from the top and it folds onto the steps, a free hit. The first time, the post-mortem says so.
## v0.9.41 (Jaime: "the enemy in the room is agro and very close to the door. He doesn't move"):
## it stands higher up the steps, well clear of the gate, and it only keeps still while you're
## up on the landing behind it. Come down onto the steps, come up through the gate, hit it or
## raise the alarm, and it turns and comes for you (_drop_watch).
const DROP_CHANCE := 0.4
const DROP_AT := Vector3(120.3, -0.85, -1.5)    # on the steps (main.STAIRS + (0.3, -0.85, -1.5)), 3.5 m up from the gate
const DROP_EDGE := Vector3(120, 0.05, 0.5)     # the top landing's edge (main.STAIRS + (0, 0.05, 0.5))
const DROP_HURT := 2

var drop_night := false      # tonight a Kept waits on the stairs
var drop_kept: Node3D


func _spawn_drop() -> void:
	if not drop_night:
		return
	main._spawn_resident({"id": "stair_kept", "kind": "member", "room": "Basement Stairs", "threshold": 3,
		"turn": "It turns on the step, slowly.", "she": false}, DROP_AT, 0.0)   # facing down the stairs
	drop_kept = main.residents[-1]
	drop_kept.lines = PackedStringArray()   # a sentry, not a greeter: it never stops to talk
	_add("drop_in", DROP_EDGE, 1.4,
		func() -> String: return "Jump down onto it" if can_drop() else "",
		func() -> void: await drop_in())


## The Kept is still below you on the steps, standing, and you're up on the landing.
func can_drop() -> bool:
	if drop_kept == null or not is_instance_valid(drop_kept) or not drop_kept.is_target():
		return false
	var k := drop_kept.global_position
	var p: Vector3 = main.player.global_position
	return p.y > DROP_EDGE.y - 0.3 and k.y < p.y - 0.6 and k.z < p.z - 1.0 and absf(k.x - p.x) < 2.0


## While you're up on the landing behind it, the stair Kept keeps its back to you (that's the
## drop-in). Anywhere else on the stairs it has seen you, and it comes for you like any other.
func _drop_watch() -> void:
	if drop_kept == null or not is_instance_valid(drop_kept) or drop_kept.state_name() != "idle":
		return
	if main._room != "Basement Stairs":
		return
	var p: Vector3 = main.player.global_position
	if p.y > DROP_EDGE.y - 0.3 and p.z > drop_kept.global_position.z + 1.0:
		return   # up on the landing, behind it
	drop_kept.provoked = true
	drop_kept.spoke.emit(drop_kept._turn_words(), 2.5)
	drop_kept._turn()
	GameState.log_event("stair_kept_turned", {"at": "%.1f, %.1f, %.1f" % [p.x, p.y, p.z]})


func drop_in() -> void:
	if not can_drop():
		return
	var p: Node3D = main.player
	var k := drop_kept
	main._busy = true
	p.frozen = true
	var land: Vector3 = k.global_position + Vector3(0, 0.15, 0.7)   # on the step behind it
	var tw := create_tween()
	tw.tween_property(p, "global_position", p.global_position.lerp(land, 0.5) + Vector3(0, 0.5, 0), 0.2)
	tw.tween_property(p, "global_position", land, 0.2)
	await tw.finished
	Sfx.play("impact")
	k.provoked = true
	k.hp -= DROP_HURT
	k._go_down()
	GameState.log_event("drop_in", {"who": str(k.resident_id)})
	if not found("drop_in"):
		GameState.flags["egg_drop_in_first"] = true
	find("drop_in")
	main._update_camera(true)
	main.hud.show_message("You come down on it with your whole weight. It folds onto the steps.", 3.5)
	p.frozen = false
	main._busy = false


## The post-mortem's "What went well" says so the night it first happens (press.pm.drop_in).
func dropped_in_first() -> bool:
	return bool(GameState.flags.get("egg_drop_in_first", false))


# ---------------------------------------------------------------- What you left behind

## Hardcore only. A reporter who goes missing with ink ribbons leaves their satchel where they
## fell. The next reporter can walk back for it; if they go missing first, it's gone.
func leave_satchel(pos: Vector3, room: String) -> void:
	if GameState.mode != "hardcore" or GameState.last_edition != "":
		return
	if GameState.ribbons <= 0:
		GameState.meta.erase("egg_satchel")
		return
	if main.random_rooms.has(room) or not main._bounds.has(room):
		if _story_room == "":
			GameState.meta.erase("egg_satchel")
			return
		room = _story_room   # dropped where the next reporter can find it: the last fixed room
		pos = _story_pos
	GameState.meta["egg_satchel"] = {"pos": [pos.x, pos.y, pos.z], "room": room,
		"ribbons": GameState.ribbons, "reporter": int(GameState.meta.reporter)}


func _spawn_satchel() -> void:
	var sat = GameState.meta.get("egg_satchel", null)
	if GameState.mode != "hardcore" or typeof(sat) != TYPE_DICTIONARY:
		return
	if int(sat.get("reporter", 0)) != int(GameState.meta.reporter) - 1:
		GameState.meta.erase("egg_satchel")   # it was only ever for the next reporter
		GameState.save_meta()
		return
	var p: Array = sat.pos
	var at := Vector3(float(p[0]), float(p[1]), float(p[2]))
	var bag := Node3D.new()
	bag.name = "Satchel"
	main.add_child(bag)
	bag.global_position = Vector3(at.x, at.y - 0.03, at.z)
	var leather := D.flat(Color(0.32, 0.2, 0.11))
	D.box(bag, Vector3(0.42, 0.28, 0.14), Vector3(0, 0.14, 0), leather, Vector3(0, 0.4, 0))
	D.box(bag, Vector3(0.44, 0.12, 0.15), Vector3(0, 0.24, 0.0), leather.duplicate(), Vector3(0.2, 0.4, 0))
	_add("satchel", at, 1.2,
		func() -> String: return "Open the satchel" if GameState.meta.has("egg_satchel") else "",
		func() -> void: _open_satchel(bag))


func _open_satchel(bag: Node3D) -> void:
	var sat = GameState.meta.get("egg_satchel", null)
	if typeof(sat) != TYPE_DICTIONARY:
		return
	var n := int(sat.ribbons)
	GameState.ribbons += n
	GameState.meta.erase("egg_satchel")
	find("left_behind")
	GameState.save_meta()   # so a paused night can't open it twice
	GameState.log_event("satchel", {"ribbons": n, "from": int(sat.reporter)})
	if is_instance_valid(bag):
		bag.queue_free()
	main.hud.show_message("%s's satchel, where they fell. %d %s, still dry." % [GameState.reporter_name(int(sat.reporter)), n, "ink ribbon" if n == 1 else "ink ribbons"], 4.0)

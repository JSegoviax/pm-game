extends Node
## The compound's puzzles, in the spirit of the old survival horror games: clues you read in
## documents and on the walls, a lock you have to work out, and a reward behind it.
##
## - Chapel: the hymn board. Set tonight's three hymns for the Quiet Hour and the altar's
##   reliquary opens on the Infirmary Key. Titles are on the Order of Service in the Welcome
##   Hall; numbers are in the hymnal by the board.
## - Welcome Hall: the donor wall. Press the plaques of the three biggest givers, biggest first.
##   The guest book on the check-in lectern seats the Founder's Sunday table by gift.
##   Reward: the Seal of the Word.
## - Cold Storage: the coolant panel. Bring drawer 12 to the temperature on its tag with three
##   valves. Tom Garrow is in it, and the reward is under his hands: the Seal of the Blood.
## - Ossuary: the founders' niches. The tomb names one of them in a riddle; turn that skull.
##   A wrong skull falls, and the blind Kept hear it. Reward: the Seal of the Bone.
## - Choir Nave: the Sanctum door takes all three seals.
##
## Answers are drawn from tonight's seed (stream "puzzles"), so a paused night comes back the
## same and every reporter has to read the clues again. What's solved stays solved: the compound
## remembers. A reward that hasn't been used comes back to where it was found.

const D := preload("res://scripts/dressing.gd")
const P := preload("res://scripts/props.gd")
const Art := preload("res://scripts/puzzle_art.gd")

const HYMNS_DONE := "hymns_set"
const DONOR_DONE := "donor_open"
const DRAWER_DONE := "drawer12_open"
const TOMB_DONE := "tomb_open"
const SANCTUM_OPEN := "sanctum_open"
const SEALS := ["seal_word", "seal_blood", "seal_bone"]
const SEAL_WORDS := {"seal_word": "WORD", "seal_blood": "BLOOD", "seal_bone": "BONE"}

const HYMN_TITLES := [
	"Keep Us, Father", "The Long Morning", "Drink and Be Whole", "Nearer the Water",
	"We Shall Not Fade", "Ever Thy Children", "A Hand at the Door", "Grey Are the Fields",
	"Sleep, and Wake Kept", "The Cup Is Full", "Lamp Unto the Lost", "Abide in the Cellar",
]
const DONORS := [
	"Mrs. Edith Varga", "Mr. Lionel Crane", "Dr. Harriet Moss", "Judge Albert Penrose",
	"Mrs. Constance Lyle", "Mr. Walter Okafor", "Miss Rosalind Fair", "Col. Henry Sterling",
]
## The founders in the Ossuary: two for each kind of work, so the riddle needs both clues.
const WORK := [
	["tended the sick", "PHYSICIAN", "NURSE"],
	["sang for him", "CANTOR", "CHORISTER"],
	["watched his door", "SEXTON", "DOORKEEPER"],
	["wrote in his books", "BURSAR", "SCRIBE"],
]
const FOUNDERS := [
	"Brother Jonas Pike", "Sister Agnes Rowe", "Brother Elias Marsh", "Sister Ruth Callow",
	"Brother Amos Thorne", "Sister Mercy Vane", "Brother Caleb Dunn", "Sister Hester Grey",
]

var main: Node3D
var hymns := {}      # {"index": {number: title}, "order": [title, title, title], "answer": [n, n, n]}
var donor := {}      # {"wall": [name x5, left to right], "rank": [name, ...] biggest first}
var cold := {}       # {"w": [a, b, c], "start": int, "target": int}
var ossuary := {}    # {"niches": [{pos, name, role, year, work}], "answer": int, "riddle": String}

var _board_labels: Array = []   # the hymn board's three numbers
var _seal_looks := {}           # seal id -> the seal set into the Sanctum door
var _tomb_lid: Node3D
var _drawer_lamp: StandardMaterial3D


# ---------------------------------------------------------------- tonight's answers

## Draws every answer from tonight's seed. Always in the same order, so a paused night matches.
func roll() -> void:
	var r := GameState.rng("puzzles")
	# Hymns: the hymnal numbers its twelve hymns in a different order each night
	var titles := _shuffled(HYMN_TITLES, r)
	var index := {}
	for i in titles.size():
		index[i + 1] = titles[i]
	var order: Array = _shuffled(HYMN_TITLES, r).slice(0, 3)
	hymns = {"index": index, "order": order, "answer": order.map(func(t) -> int: return titles.find(t) + 1)}
	# Donor wall: five of the Diamond Circle on the plaques, ranked by gift
	var names: Array = _shuffled(DONORS, r).slice(0, 5)
	donor = {"wall": names, "rank": _shuffled(names, r)}
	# Coolant: what each valve does, and a temperature you can reach in three turns or fewer
	var w := [-(2 + r.randi_range(0, 1)), -(4 + r.randi_range(0, 1)), 1 + r.randi_range(0, 2)]
	var turns := [r.randi_range(0, 3), r.randi_range(1, 3), r.randi_range(0, 2)]
	var start := 4
	cold = {"w": w, "start": start, "target": start + w[0] * turns[0] + w[1] * turns[1] + w[2] * turns[2]}
	# Ossuary: who lies in which niche, and when each of them was kept
	var people: Array = _shuffled(FOUNDERS, r)
	var years := []
	while years.size() < 8:
		var y := r.randi_range(1932, 1958)
		if not years.has(y):
			years.append(y)
	var roles := []
	for wk in WORK.size():
		roles.append([wk, 1])
		roles.append([wk, 2])
	roles = _shuffled(roles, r)
	var niches := []
	var spots := _niche_spots()
	for i in 8:
		niches.append({"pos": spots[i][0], "front": spots[i][1], "name": people[i], "work": roles[i][0], "role": WORK[roles[i][0]][roles[i][1]], "year": years[i]})
	var work := r.randi_range(0, WORK.size() - 1)
	var first := r.randi() % 2 == 0
	var pair := []
	for i in 8:
		if niches[i].work == work:
			pair.append(i)
	var a: int = pair[0]
	var b: int = pair[1]
	var answer := a if (niches[a].year < niches[b].year) == first else b
	ossuary = {"niches": niches, "answer": answer, "riddle": "Of the two who %s, wake the one who was kept %s." % [WORK[work][0], "first" if first else "last"]}


func _shuffled(a: Array, r: RandomNumberGenerator) -> Array:
	var out := a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	return out


func _niche_spots() -> Array:
	var out := []
	for x in [-3.85, 3.85]:
		for z in [-3.5, -2.0, 2.0, 3.5]:
			out.append([main.OSSUARY + Vector3(x, 0, z), Vector3(-signf(x), 0, 0)])
	return out


func hymnal_text() -> String:
	# Two columns, so the whole index fits on the screen with the menu under it
	var lines := []
	for n in 6:
		lines.append("%2d  %s        %2d  %s" % [n + 1, hymns.index[n + 1], n + 7, hymns.index[n + 7]])
	return "\n".join(lines)


func order_text() -> String:
	return "THE QUIET HOUR. Before the Founder speaks:\nFirst, \"%s\". Then \"%s\".\nLast, all standing, \"%s\".\nSet the board to match." % hymns.order


func guest_book_text() -> String:
	var r: Array = donor.rank
	return "Sunday, the Founder's table. Seated by gift, as always.\nAt his right hand, %s. At his left, %s.\nThen %s, then %s.\nAt the foot of the table, %s." % r


func coolant_placard() -> String:
	var w: Array = cold.w
	return "COOLANT. One turn of valve A takes the drawers down %d degrees.\nValve B, down %d. Valve C returns warm water: up %d.\nThree turns at most on any valve." % [-w[0], -w[1], w[2]]


func drawer_tag() -> String:
	return "SUBJECT 12. Week 9 onward.\nHold at %d°C. The drawer stays locked at any other setting." % int(cold.target)


func temperature() -> int:
	var t := int(cold.start)
	for i in 3:
		t += int(cold.w[i]) * valve(i)
	return t


func valve(i: int) -> int:
	return int(GameState.flags.get("valve_%d" % i, 0))


## Turns on valves A, B and C that bring the drawers to the tag, fewest turns first.
func coolant_turns() -> Array:
	var best := []
	for a in 4:
		for b in 4:
			for c in 4:
				if int(cold.start) + int(cold.w[0]) * a + int(cold.w[1]) * b + int(cold.w[2]) * c == int(cold.target):
					if best.is_empty() or a + b + c < best[0] + best[1] + best[2]:
						best = [a, b, c]
	return best


## Debug > Tonight's answers: every puzzle's solution for this night, for playtesting.
func answers_page() -> String:
	var done := func(flag: String) -> String: return "  (solved)" if GameState.world(flag) else ""
	var lines := []
	lines.append("Hymn board: %d, %d, %d" % hymns.answer + done.call(HYMNS_DONE))
	var top: Array = donor.rank.slice(0, 3)
	lines.append("Donor wall: %s, then %s, then %s" % top + done.call(DONOR_DONE))
	var t := coolant_turns()
	lines.append("Coolant: hold %d°C. Turn A %d, B %d, C %d" % [int(cold.target), t[0], t[1], t[2]] + done.call(DRAWER_DONE))
	var i := int(ossuary.answer)
	var n: Dictionary = ossuary.niches[i]
	lines.append("Ossuary: %s (%s), %s wall, %s from the north" % [n.name, n.role.capitalize(), "west" if i < 4 else "east",
		["1st", "2nd", "3rd", "4th"][i % 4]] + done.call(TOMB_DONE))
	lines.append("Sanctum door: all three seals, any order. %d of 3 set" % seals_set())
	lines.append("Records cabinet padlock: %s" % GameState.fact("cabinet_code"))
	# Where tonight's hour keys lie (they're in random rooms, so a different room every night)
	var lying: Dictionary = main.keys_lying()
	for k in GameState.HourKeys.KEYS:
		var at := "in your pocket" if GameState.has_item(k) else ("in the " + str(lying[k])) if lying.has(k) else "used or gone tonight"
		lines.append("%s: %s" % [GameState.item_name(k), at])
	return "\n".join(lines)


# ---------------------------------------------------------------- building

## Props and interactables. Called while the rooms are still being built, before they're
## merged into a few meshes; anything that changes later is kept apart from the rooms.
func build() -> void:
	_build_hymn_board()
	_build_donor_wall()
	_build_coolant()
	_build_niches()
	_build_seal_door()


## The rewards for puzzles already solved, back where they were found until they're used.
func spawn_rewards() -> void:
	# A pocket hymnal left in the dormitory, heavier than it should be
	main._pickup("pocket_hymnal", hymnal_spot())
	Recorder.placed["pocket_hymnal"] = "dorm_hymnal"
	if GameState.world(HYMNS_DONE) and not GameState.world(main.LOCK_INFIRMARY):
		main._pickup("key_infirmary", _reliquary_spot())
		Recorder.placed["key_infirmary"] = "chapel_reliquary"
	for s in [[DONOR_DONE, "seal_word", _donor_drawer_spot()], [DRAWER_DONE, "seal_blood", _drawer_spot()], [TOMB_DONE, "seal_bone", _tomb_spot()]]:
		if GameState.world(s[0]) and not GameState.world(s[1] + "_set"):
			main._pickup(s[1], s[2])
			Recorder.placed[s[1]] = s[0]


func hymnal_spot() -> Vector3:
	if main._layout.get("Dormitory", "rows") == "rows":
		return main.DORM + Vector3(-3.2, 0.06, 3.0)
	return main.DORM + Vector3(-4.8, 0.06, 2.6)


func _room(name_: String) -> Node3D:
	return main.get_node(name_)


func _label(parent: Node3D, text: String, pos: Vector3, yaw: float, size := 40, color := Color(0.95, 0.92, 0.8)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = color
	l.outline_size = 0
	l.shaded = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.position = pos
	l.rotation.y = yaw
	parent.add_child(l)
	return l


## Every puzzle's interactables by name, so tests can find them (and stand where they work).
var entries := {}

func _add(key: String, pos: Vector3, range_: float, prompt: Callable, action: Callable) -> void:
	entries[key] = main._add_interactable(func() -> Vector3: return pos, range_, prompt, action)
	# The map marks a room with a puzzle still to work out (each of these goes quiet once solved)
	if key in ["reliquary", "donor_wall", "coolant_panel", "tomb"]:
		entries[key]["map"] = "puzzle"


func _read(title: String, body: String) -> void:
	main._busy = true
	get_tree().paused = true
	await main.hud.choose(title, ["Done"], true, body)
	get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3


# ---------------------------------------------------------------- chapel: the hymn board

func _reliquary_spot() -> Vector3:
	return main.CHAPEL + Vector3(-0.75, 1.03, -6.05)


func _build_hymn_board() -> void:
	var room := _room("Chapel")
	# A wooden board on the east wall beside the altar, three rows of slots for the numbers
	var c := Vector3(4.95, 2.0, -6.4)
	D.box(room, Vector3(0.06, 1.1, 0.8), c, D.mat("wood_dark"))
	D.box(room, Vector3(0.04, 0.08, 0.86), c + Vector3(-0.02, 0.58, 0), D.mat("wood"))
	for i in 3:
		D.box(room, Vector3(0.02, 0.22, 0.56), c + Vector3(-0.04, 0.27 - i * 0.3, 0), D.flat(Color(0.06, 0.05, 0.04)))
	var board := Node3D.new()
	main.add_child(board)
	board.global_position = main.CHAPEL + c
	_board_labels.clear()
	for i in 3:
		_board_labels.append(_label(board, "", Vector3(-0.06, 0.27 - i * 0.3, 0), -PI / 2, 44))
	_label(board, "HYMNS", Vector3(-0.06, 0.47, 0), -PI / 2, 22, Color(0.8, 0.7, 0.45))
	main._light(room, Vector3(4.2, 2.6, -6.4), Color(1.0, 0.75, 0.45), 0.7, 3.0)
	_show_board()
	# The hymnals, on a shelf under the board
	var shelf := Vector3(4.8, 0.85, -6.4)
	D.box(room, Vector3(0.3, 0.05, 0.8), shelf, D.mat("wood_dark"))
	for i in 4:
		D.box(room, Vector3(0.22, 0.26, 0.06), shelf + Vector3(0.02, 0.16, -0.25 + i * 0.12), D.flat(Color(0.30, 0.08, 0.07)), Vector3(0.08 * (i % 2), 0, 0))
	# The reliquary on the altar, a small brass box that opens once the board is right
	D.box(room, Vector3(0.36, 0.14, 0.22), Vector3(-0.75, 1.07, -6.3), D.mat("brass"))
	_add("hymn_board", main.CHAPEL + Vector3(4.2, 0, -6.4), 1.2,
		func() -> String: return "Set the hymn board" if not GameState.world(HYMNS_DONE) else "Read the hymn board",
		_use_hymn_board)
	_add("hymnal", main.CHAPEL + Vector3(4.2, 0, -5.4), 0.7, func() -> String: return "Read a hymnal",
		func() -> void: _read("The Fellowship Hymnal", hymnal_text()))
	_add("reliquary", main.CHAPEL + Vector3(-0.75, 0, -5.3), 0.9,
		func() -> String: return "" if GameState.world(HYMNS_DONE) else "Examine the reliquary",
		func() -> void: main.hud.show_message("A brass reliquary on the altar, shut tight. There's no keyhole. A plate on its lid: WHEN THE HOUR IS SET.", 4.5))
	# The Order of Service, framed by the chapel doors in the Welcome Hall
	var hall := _room("WelcomeHall")
	D.box(hall, Vector3(0.5, 0.65, 0.04), Vector3(2.6, 1.6, -5.96), D.mat("wood_dark"))
	D.box(hall, Vector3(0.42, 0.56, 0.02), Vector3(2.6, 1.6, -5.93), D.mat("note", Vector2(0.42, 0.56)))
	_add("order_of_service", main.WELCOME + Vector3(2.6, 0, -5.1), 1.0, func() -> String: return "Read the notice",
		func() -> void: _read("Order of Service", order_text()))


func _show_board() -> void:
	var done := GameState.world(HYMNS_DONE)
	for i in 3:
		var n := int(hymns.answer[i]) if done else int(GameState.flags.get("hymn_%d" % i, 0))
		(_board_labels[i] as Label3D).text = "--" if n == 0 else str(n)


func _use_hymn_board() -> void:
	if GameState.world(HYMNS_DONE):
		main.hud.show_message("The hymns for the Quiet Hour: %d, %d and %d." % hymns.answer, 3.5)
		return
	main._busy = true
	get_tree().paused = true
	var rows := func() -> Array:
		var out := []
		for i in 3:
			var n := int(GameState.flags.get("hymn_%d" % i, 0))
			out.append("%s hymn:  %s" % [["First", "Second", "Last"][i], "--" if n == 0 else str(n)])
		out.append("Leave the board")
		return out
	var bump := func(row: int, dir: int) -> void:
		if row < 3:
			var k := "hymn_%d" % row
			GameState.flags[k] = posmod(int(GameState.flags.get(k, 0)) + dir - 1, 12) + 1
			Sfx.play("ui_move", -6.0)
	main.hud.adjuster = func(row: int, dir: int) -> Array:
		bump.call(row, dir)
		return rows.call()
	var art := Art.HymnBoard.new(func() -> Dictionary: return {"nums": board(), "sel": main.hud.menu_sel()}, Vector2(110, 132))
	var sel := 0
	while true:
		main.hud.picture_next(art)
		var i: int = await main.hud.choose_at("The hymn board", rows.call(), true, "Left and right change a number. Wooden numbers in a rack beside it, 1 to 12.", sel)
		if i < 0 or i >= 3:
			break
		bump.call(i, 1)
		sel = i
	art.queue_free()
	main.hud.adjuster = Callable()
	get_tree().paused = false
	_show_board()
	main._ui_cd = 0.3
	if board_right():
		solve_hymns()
	elif not board().has(0):
		GameState.log_event("puzzle_try", {"puzzle": "hymn board", "tried": board()})
		main.hud.show_message("You slot the numbers in. Nothing happens. The speakers hiss.", 3.0)
		if main.story:
			main.story.trigger("moment", {"room": "Chapel", "name": "hymn_wrong"})   # R07
	main._busy = false


## The three numbers on the board now (0 is an empty slot).
func board() -> Array:
	var out := []
	for i in 3:
		out.append(int(GameState.flags.get("hymn_%d" % i, 0)))
	return out


func board_right() -> bool:
	return board() == hymns.answer


## The board is right: the reliquary opens on the Infirmary Key.
func solve_hymns() -> void:
	GameState.remember(HYMNS_DONE)
	GameState.log_event("solved", {"puzzle": "hymn board"})
	_show_board()
	Sfx.play("unlock", -2.0)
	if not GameState.world(main.LOCK_INFIRMARY):
		main._pickup("key_infirmary", _reliquary_spot())
	main.hud.show_message("The speakers crackle and an organ starts, far below. On the altar, the reliquary's lid springs open.", 5.0)


# ---------------------------------------------------------------- welcome hall: the donor wall

func _donor_drawer_spot() -> Vector3:
	return main.WELCOME + Vector3(-4.7, 1.12, -1.4)


func _build_donor_wall() -> void:
	var room := _room("WelcomeHall")
	# Tonight's five on the board, one to a line: surnames, as big as the board allows
	var face := Vector3(-4.93, 2.5, -1.4)
	for i in donor.wall.size():
		var surname := str(donor.wall[i]).get_slice(" ", str(donor.wall[i]).get_slice_count(" ") - 1).to_upper()
		P.W.plate(room, face + Vector3(0, 0.60 - i * 0.355, 0), Vector3(1, 0, 0), [surname], 0.038, "brass", Vector2(2.5, 0.0), Vector2i(4, 1))
	P.W.paint(room, face + Vector3(0, 1.0, 0), Vector3(1, 0, 0), ["THE CIRCLE"], 0.05, Color(0.90, 0.72, 0.30))
	# The drawer under the plaques: shut until the wall is pressed right
	var drawer := Node3D.new()
	main.add_child(drawer)
	drawer.global_position = main.WELCOME + Vector3(-4.86, 1.05, -1.4)
	D.box(drawer, Vector3(0.24 if GameState.world(DONOR_DONE) else 0.08, 0.14, 0.5), Vector3(0.08 if GameState.world(DONOR_DONE) else 0.0, 0, 0), D.mat("brass"))
	drawer.set_meta("puzzle", "donor")
	_add("donor_wall", main.WELCOME + Vector3(-4.2, 0, -1.4), 1.3,
		func() -> String: return "" if GameState.world(DONOR_DONE) else "Examine the donor wall",
		_use_donor_wall)
	# The guest book on the check-in lectern, wherever tonight's layout put it
	var lectern := Vector3(3.0, 0, 3.5) if main._layout.get("Welcome Hall", "lounge") == "lounge" else Vector3(-3.4, 0, -4.4)
	var toward := Vector3(-1.0, 0, 0) if lectern.x > 0.0 else Vector3(1.0, 0, 0)
	_add("guest_book", main.WELCOME + lectern + toward * 0.75, 0.9, func() -> String: return "Read the guest book",
		func() -> void: _read("The guest book", guest_book_text()))


func _use_donor_wall() -> void:
	main._busy = true
	get_tree().paused = true
	var pressed := []
	var intro := "THOSE NEAREST HIM GAVE MOST: FIRST HIS RIGHT HAND, THEN HIS LEFT, THEN THE NEXT."
	var art := Art.DonorWall.new(func() -> Dictionary: return {"names": donor.wall, "pressed": pressed, "sel": main.hud.menu_sel()}, Vector2(140, 136))
	while pressed.size() < 3:
		main.hud.picture_next(art)
		var opts: Array = donor.wall.map(func(n) -> String: return n + ("  (pressed)" if pressed.has(n) else ""))
		opts.append("Step back")
		var i: int = await main.hud.choose("The donor wall", opts, true, intro)
		if i < 0 or i >= 5:
			break
		var n: String = donor.wall[i]
		if pressed.has(n):
			continue
		pressed.append(n)
		Sfx.play("ui_select", -4.0)
	art.queue_free()
	get_tree().paused = false
	main._ui_cd = 0.3
	main._busy = false
	if pressed.size() < 3:
		if not pressed.is_empty():
			main.hud.show_message("The plaques click back out.", 2.5)
		return
	if pressed == donor.rank.slice(0, 3):
		solve_donor()
	else:
		GameState.log_event("puzzle_try", {"puzzle": "donor wall", "tried": pressed.duplicate()})
		main.hud.show_message("The third plaque goes in, then all three click back out.", 3.0)


func solve_donor() -> void:
	GameState.remember(DONOR_DONE)
	GameState.log_event("solved", {"puzzle": "donor wall"})
	Sfx.play("unlock", -2.0)
	for c in main.get_children():
		if c.get_meta("puzzle", "") == "donor":
			c.get_child(0).queue_free()
			D.box(c, Vector3(0.24, 0.14, 0.5), Vector3(0.08, 0, 0), D.mat("brass"))
	if not GameState.world("seal_word_set"):
		main._pickup("seal_word", _donor_drawer_spot())
	main.hud.show_message("Something gives behind the brass. A shallow drawer slides out under the plaques.", 4.0)


# ---------------------------------------------------------------- cold storage: the coolant panel

func _drawer_spot() -> Vector3:
	return main.COLD + DRAWER_AT + Vector3(0, 0.29, -0.46)   # on his chest, under his hands


func _build_coolant() -> void:
	var room := _room("ColdStorage")
	# The valve panel, three wheels and a gauge, on the wall by the corridor door
	var pc := Vector3(1.7, 1.4, 3.9)
	main._solid(room, Vector3(0.9, 1.2, 0.16), pc)
	D.box(room, Vector3(0.9, 1.2, 0.16), pc, D.mat("painted_green"))
	var colors := [Color(0.2, 0.35, 0.7), Color(0.2, 0.55, 0.3), Color(0.7, 0.2, 0.15)]
	for i in 3:
		D.cyl(room, 0.12, 0.04, pc + Vector3(-0.28 + i * 0.28, -0.25, -0.1), D.flat(colors[i]), 8, -1.0, Vector3(PI / 2, 0, 0))
		D.box(room, Vector3(0.04, 0.24, 0.02), pc + Vector3(-0.28 + i * 0.28, -0.25, -0.13), D.mat("steel"))
	D.cyl(room, 0.14, 0.03, pc + Vector3(0, 0.3, -0.1), D.flat(Color(0.9, 0.9, 0.85)), 10, -1.0, Vector3(PI / 2, 0, 0))
	P.sign(room, Vector3(1.7, 2.35, 3.93), "chart", 0.3, Vector3(0, 0, -1))
	# Drawer 12's cabinet beside it, with a lamp that goes green when it's at temperature
	var dc := Vector3(3.1, 0.9, 3.62)
	main._solid(room, Vector3(0.8, 1.8, 0.56), dc)
	D.box(room, Vector3(0.8, 1.8, 0.56), dc, D.mat("steel"))
	for y in [0.40, 1.52]:
		D.decal(room, Vector2(0.7, 0.35), Vector3(dc.x, y, dc.z - 0.285), D.mat("morgue", Vector2(0.7, 0.35)), Vector3(0, D.yaw_to(Vector3(0, 0, -1)), 0))
	_drawer = Node3D.new()
	_drawer.name = "Drawer12"
	main.add_child(_drawer)
	_drawer.global_position = main.COLD + DRAWER_AT
	if GameState.world(DRAWER_DONE):
		_open_drawer()
	else:
		D.decal(_drawer, Vector2(0.7, 0.46), Vector3(0, 0.18, -0.006), D.mat("morgue", Vector2(0.7, 0.46)), Vector3(0, D.yaw_to(Vector3(0, 0, -1)), 0))
	var lamp := Node3D.new()
	main.add_child(lamp)
	lamp.global_position = main.COLD + dc + Vector3(0.3, 0.95, -0.29)
	_drawer_lamp = D.flat(Color(0.2, 1.0, 0.3) if GameState.world(DRAWER_DONE) else Color(1.0, 0.2, 0.15), 1.5).duplicate()
	D.box(lamp, Vector3(0.06, 0.06, 0.03), Vector3.ZERO, _drawer_lamp)
	_add("coolant_panel", main.COLD + Vector3(1.7, 0, 3.1), 0.9,
		func() -> String: return "" if GameState.world(DRAWER_DONE) else "Work the coolant valves",
		_use_coolant)
	_add("drawer_tag", main.COLD + Vector3(3.0, 0, 2.95), 0.7,
		func() -> String: return "" if GameState.world(DRAWER_DONE) else "Read the drawer tag",
		func() -> void: _read("Drawer 12's tag", drawer_tag()))
	# By his head, so the seal under his hands is the nearer thing from beside them
	_add("drawer_12", main.COLD + DRAWER_AT + Vector3(-0.75, 0, -1.15), 0.9,
		func() -> String: return "Look in the drawer" if GameState.world(DRAWER_DONE) else "",
		_look_at_tom)


# ---------------------------------------------------------------- drawer 12: Tom Garrow (L04)

## The middle of drawer 12's front, at the bottom edge of the drawer.
const DRAWER_AT := Vector3(3.1, 0.78, 3.34)
const TRAY := 1.18                  # how far it comes out: as far as his waist
const MODEL := preload("res://scripts/character_model.gd")
var _drawer: Node3D
var tom: Node3D                     # the man in it, once it's open


## The drawer out as far as it goes, and Tom Garrow lying in it, head first. He's who Nell's
## letter asks for, and he's past answering to his name (story spec, L04).
func _open_drawer() -> void:
	for c in _drawer.get_children():
		c.queue_free()
	var dark := D.flat(Color(0.02, 0.025, 0.03))
	D.box(_drawer, Vector3(0.72, 0.48, 0.02), Vector3(0, 0.2, -0.002), dark)
	var steel := D.mat("steel")
	D.box(_drawer, Vector3(0.64, 0.03, TRAY), Vector3(0, -0.02, -TRAY / 2), steel)
	for x in [-0.32, 0.32]:
		D.box(_drawer, Vector3(0.02, 0.09, TRAY), Vector3(x, 0.03, -TRAY / 2), steel)
	D.box(_drawer, Vector3(0.7, 0.46, 0.03), Vector3(0, 0.18, -TRAY - 0.015), D.mat("morgue", Vector2(0.7, 0.46)))
	D.box(_drawer, Vector3(0.46, 0.05, 0.24), Vector3(0, 0.015, -TRAY + 0.16), D.flat(Color(0.78, 0.80, 0.78)))   # the pillow
	main._solid(_drawer, Vector3(0.66, 1.0, TRAY), Vector3(0, -0.28, -TRAY / 2))
	D.merge(_drawer)
	tom = MODEL.new()
	tom.name = "Tom"
	_drawer.add_child(tom)
	tom.build_kind("tom", "tom", false)
	# On his back, head out, the way the ones on the beds lie (resident.gd _bed_pose)
	var turn := Basis.from_euler(Vector3(PI / 2, PI, 0))
	var hip := Vector3(0, 0.12, -TRAY + 1.02)
	tom.transform = Transform3D(turn, hip - turn * Vector3(0, tom._hip_y, 0))
	for limb: Array in [["arm_l", Vector3(0.20, 0, -0.12)], ["arm_r", Vector3(0.22, 0, 0.12)], ["fore_l", Vector3(1.40, -1.30, 0)], ["fore_r", Vector3(1.45, 1.30, 0)],
			["head_node", Vector3(-0.12, 0, 0)]]:
		(tom.get(limb[0]) as Node3D).rotation = limb[1]
	tom.sync()
	tom.eyes(false)
	# The sheet over the rest of him
	var sheet := D.flat(Color(0.80, 0.84, 0.86))
	D.box(_drawer, Vector3(0.56, 0.16, 0.5), Vector3(0, 0.16, -0.24), sheet, Vector3(0.05, 0, 0))
	_out_of_the_way()


## Whoever stood where the drawer comes out is beside it now.
func _out_of_the_way() -> void:
	if main.player == null or not main.player.is_inside_tree():
		return
	var at: Vector3 = main.player.global_position - (main.COLD + DRAWER_AT)
	if absf(at.x) < 0.75 and at.z > -TRAY - 0.4 and at.z < 0.3:
		main.player.global_position.x = main.COLD.x + DRAWER_AT.x - 0.8


## Tom, by the name on Nell's letter. His eyes open. Nothing else does.
func _look_at_tom() -> void:
	main._busy = true
	get_tree().paused = true
	var story = main.story
	var before := GameState.world("found_tom")
	var asked := bool(GameState.flags.get("tom_asked", false))
	var beats = story.beats if story else null
	if beats != null:
		var head: Vector3 = tom.head_point()
		beats.cut(head + Vector3(-0.12, 0.92, 0.40), head + Vector3(0.0, 0.0, 0.20), 6.0, 46.0)   # his face over the panel
	GameState.remember("found_tom")
	if asked:
		await main.hud.choose("Drawer 12", ["Leave him"], true, _tom_line("tom.again"))
	else:
		var say: String = _tom_line("tom.drawer")
		var i: int = await main.hud.choose("Drawer 12", ["Tom Garrow?", "Leave him"], true, say)
		if i == 0:
			GameState.flags["tom_asked"] = true
			GameState.log_event("talk", {"who": "tom"})
			tom.eyes(true)
			Sfx.play("breath", -8.0)
			await main.hud.choose("Drawer 12", ["\"Nell is looking for you.\""], false, _tom_line("tom.eyes"))
			await main.hud.choose("Drawer 12", ["Leave him"], false, _tom_line("tom.no_answer"))
			GameState.add_lead("lead_tom")
	tom.eyes(bool(GameState.flags.get("tom_asked", false)))
	if beats != null:
		beats.end_cut()
	get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3
	if not before:
		GameState.log_event("found_tom", {})


func _tom_line(key: String) -> String:
	return main.story.line(key) if main.story else ""


func _use_coolant() -> void:
	main._busy = true
	get_tree().paused = true
	var rows := func() -> Array:
		var out := ["Gauge:  %d°C" % temperature()]
		for i in 3:
			out.append("Valve %s:  %d %s" % [["A (blue)", "B (green)", "C (red)"][i], valve(i), "turn" if valve(i) == 1 else "turns"])
		return out
	var turn := func(row: int, dir: int) -> void:
		if row >= 1 and row <= 3:
			var k := "valve_%d" % (row - 1)
			GameState.flags[k] = clampi(int(GameState.flags.get(k, 0)) + dir, 0, 3)
			Sfx.play("ui_move", -6.0)
	main.hud.adjuster = func(row: int, dir: int) -> Array:
		turn.call(row, dir)
		return rows.call()
	var art := Art.CoolantPanel.new(func() -> Dictionary: return {"temp": temperature(), "valves": [valve(0), valve(1), valve(2)], "sel": main.hud.menu_sel()}, Vector2(116, 132))
	var sel := 1
	while true:
		main.hud.picture_next(art)
		var i: int = await main.hud.choose_at("Coolant panel", rows.call(), true, coolant_placard(), sel)
		if i < 1 or i > 3:
			break
		turn.call(i, 1 if valve(i - 1) < 3 else -3)
		sel = i
	art.queue_free()
	main.hud.adjuster = Callable()
	get_tree().paused = false
	main._ui_cd = 0.3
	main._busy = false
	if temperature() == int(cold.target):
		solve_coolant()
	else:
		GameState.log_event("puzzle_try", {"puzzle": "coolant panel", "tried": "%d°C" % temperature()})
		main.hud.show_message("The pipes knock. The needle settles at %d°C. Drawer 12's lamp stays red." % temperature(), 3.5)


func solve_coolant() -> void:
	GameState.remember(DRAWER_DONE)
	GameState.log_event("solved", {"puzzle": "coolant panel"})
	Sfx.play("unlock", -2.0)
	if _drawer_lamp:
		_drawer_lamp.albedo_color = Color(0.2, 1.0, 0.3)
		_drawer_lamp.emission = Color(0.2, 1.0, 0.3)
	_open_drawer()
	if not GameState.world("seal_blood_set"):
		main._pickup("seal_blood", _drawer_spot())
	main.hud.show_message("The needle settles. Drawer 12's lamp turns green, and the drawer rolls out as far as it goes. There's a man in it, with a disc of red metal under his hands.", 5.5)
	if main.story:
		main.story.trigger("moment", {"room": "Cold Storage", "name": "drawer_opened"})   # L04


# ---------------------------------------------------------------- ossuary: the founders' niches

func _tomb_at() -> Vector3:
	return Vector3(-3.65, 0.25, 1.0) if main._layout.get("Ossuary", "fallen") == "fallen" else Vector3(3.65, 0.25, 1.2)


func _tomb_spot() -> Vector3:
	var t := _tomb_at()
	return main.OSSUARY + Vector3(t.x * 0.8, 0.06, t.z + 1.1)


func _build_niches() -> void:
	for i in 8:
		var n: Dictionary = ossuary.niches[i]
		var idx := i
		var stand: Vector3 = n.pos + n.front * 0.55
		_add("niche_%d" % i, stand, 0.9, func() -> String: return "" if GameState.world(TOMB_DONE) else "Read the nameplate",
			func() -> void: _use_niche(idx))
	var t := _tomb_at()
	_tomb_lid = Node3D.new()
	main.add_child(_tomb_lid)
	_tomb_lid.global_position = main.OSSUARY + t + Vector3(0, 0.3, 0)
	if GameState.world(TOMB_DONE):
		_open_lid()
	_add("tomb", main.OSSUARY + t + Vector3(-signf(t.x) * 0.75, 0, 0), 0.9,
		func() -> String: return "" if GameState.world(TOMB_DONE) else "Read the tomb",
		func() -> void: _read("The founders' tomb", "Carved into the lid: THE SEAL OF BONE WAITS WITH THE FIRST OF US.\n%s\nWake the wrong one and the rest will hear." % ossuary.riddle))


func _open_lid() -> void:
	for c in _tomb_lid.get_children():
		c.queue_free()
	# The lid pushed aside: a dark gap where it was
	D.box(_tomb_lid, Vector3(0.5, 0.02, 1.3), Vector3(0, -0.04, 0), D.flat(Color(0.02, 0.02, 0.02)))
	D.box(_tomb_lid, Vector3(0.62, 0.1, 1.5), Vector3(-signf(_tomb_at().x) * 0.25, 0.04, 0.3), D.mat("stone"), Vector3(0, 0.25, 0))


func _use_niche(i: int) -> void:
	var n: Dictionary = ossuary.niches[i]
	main._busy = true
	get_tree().paused = true
	var c: int = await main.hud.choose("A niche", ["Turn the skull to face the room", "Leave it"], true,
		"A brass plate, green with age:\n%s. %s. KEPT %d." % [n.name.to_upper(), n.role, n.year])
	get_tree().paused = false
	main._ui_cd = 0.3
	main._busy = false
	if c != 0:
		return
	if i == int(ossuary.answer):
		solve_tomb()
		return
	GameState.log_event("puzzle_try", {"puzzle": "founders' niches", "tried": n.name})
	GameState.log_event("noise", {"what": "a skull fell", "room": "Ossuary"})
	Sfx.play("break", -2.0)
	main.hud.show_message("The skull slips out of the niche and cracks on the floor. Something in the dark turns toward the sound.", 4.0)
	for r in main.residents:
		if is_instance_valid(r) and r.has_method("hear"):
			r.hear(n.pos + n.front * 0.4)


func solve_tomb() -> void:
	GameState.remember(TOMB_DONE)
	GameState.log_event("solved", {"puzzle": "founders' niches"})
	Sfx.play("unlock", -2.0)
	_open_lid()
	if not GameState.world("seal_bone_set"):
		main._pickup("seal_bone", _tomb_spot())
	main.hud.show_message("The skull turns with a dry click. Stone grinds: the tomb's lid slides aside. Something pale lies on the floor beside it.", 5.0)


# ---------------------------------------------------------------- choir nave: the Sanctum door

## The lock for the Sanctum door. main's _door asks it what to say and what to do.
func sanctum_lock() -> Dictionary:
	return {
		"flag": SANCTUM_OPEN,
		"label": "the Sanctum door",
		"style": "crypt",
		"puzzle": _use_seal_door,
		"puzzle_prompt": _seal_prompt,
	}


func _held_seal() -> String:
	for s in SEALS:
		if GameState.has_item(s) and not GameState.world(s + "_set"):
			return s
	return ""


func _seal_prompt() -> String:
	var s := _held_seal()
	return "Set the " + GameState.item_name(s) if s != "" else "Examine door"


func seals_set() -> int:
	return SEALS.filter(func(s) -> bool: return GameState.world(s + "_set")).size()


func _use_seal_door() -> void:
	var s := _held_seal()
	if s == "":
		var missing := SEALS.filter(func(x) -> bool: return not GameState.world(x + "_set")).map(func(x) -> String: return SEAL_WORDS[x])
		main.hud.show_message("Three round hollows are cut into the oak, in a ring: WORD, BLOOD, BONE. %s still empty: %s. Carved over them: HE KEEPS WHAT IS GIVEN HIM." % ["One is" if missing.size() == 1 else "%d are" % missing.size(), ", ".join(missing)], 6.0)
		return
	set_seal(s)


func set_seal(s: String) -> void:
	GameState.remove_item(s)
	GameState.remember(s + "_set")
	GameState.log_event("opened", {"what": "the %s hollow" % SEAL_WORDS[s].to_lower()})
	if _seal_looks.has(s):
		(_seal_looks[s] as Node3D).visible = true
	Sfx.play("unlock", -2.0)
	if seals_set() == SEALS.size():
		GameState.remember(SANCTUM_OPEN)
		GameState.log_event("solved", {"puzzle": "Sanctum seals"})
		main.hud.show_message("The last seal turns under your hand. Deep in the door, a bar lifts.", 4.0)
	else:
		main.hud.show_message("The seal fits, and turns, and won't come out again. %d of 3." % seals_set(), 3.5)
	if main.story:
		main.story.trigger("moment", {"room": "Choir Nave", "name": "seal_set"})   # C02, C03


func _build_seal_door() -> void:
	var room := _room("ChoirNave")
	var at := Vector3(0, 0, -6.94)
	var ring := [Vector3(0, 1.95, 0), Vector3(-0.3, 1.45, 0), Vector3(0.3, 1.45, 0)]
	var metal := {"seal_word": D.mat("brass"), "seal_blood": D.flat(Color(0.55, 0.08, 0.06)), "seal_bone": D.mat("bone")}
	for i in 3:
		var p: Vector3 = at + ring[i] + Vector3(0, 0, 0.07)
		D.cyl(room, 0.13, 0.03, p, D.flat(Color(0.05, 0.04, 0.03)), 10, -1.0, Vector3(PI / 2, 0, 0))
		var look := Node3D.new()
		main.add_child(look)
		look.global_position = main.CHOIR + p + Vector3(0, 0, 0.02)
		D.cyl(look, 0.11, 0.03, Vector3.ZERO, metal[SEALS[i]], 10, -1.0, Vector3(PI / 2, 0, 0))
		look.visible = GameState.world(SEALS[i] + "_set")
		_seal_looks[SEALS[i]] = look


## What a seal looks like lying where you find it (main's _item_look calls this).
static func seal_look(n: Node3D, item: String, g: float) -> void:
	var m: Material
	match item:
		"seal_word": m = D.mat("brass", Vector2(1, 1), Color.WHITE, g)
		"seal_blood": m = D.flat(Color(0.6, 0.08, 0.06), g)
		_: m = D.mat("bone", Vector2(1, 1), Color.WHITE, g)
	D.cyl(n, 0.07, 0.02, Vector3(0, 0.01, 0), m, 10)
	D.cyl(n, 0.035, 0.022, Vector3(0, 0.012, 0), D.flat(Color(0.1, 0.08, 0.06), g), 6)

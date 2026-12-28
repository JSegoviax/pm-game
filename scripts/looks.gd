extends Node
## Things in the rooms you can stop and look at: every picture on a wall, and the papers left lying
## about. A playtester asked for it (Dec 28: "it would be cool if the paintings on the wall were
## observable ... they can set the mood"). A look gives a line and nothing else: no item, no clue,
## no fright. Whatever else can be used close by comes first,
## unless the reporter is turned square to the picture and not to that (main.gd, _turned_to).
##
## Nothing here says where anything hangs. props.gd notes each picture and paper as it is put up
## (P.seen), and this deals tonight's lines out to them once the night is built, from a stream of
## its own ("looks"), so nothing else about the night moves and a paused one reads the same.
## Stopping at one shows it large with its words underneath (look_view.gd); its picture has the name
## of its line (tools/textures/closeups.py), so a new line needs a picture painted for it.
## No picture's words come up twice in a night until its pool runs out; then it's `again`.
##
## What the pictures are of (tools/textures): "portrait" is Father Ashgrove, "painting_a" and
## "painting_b" are two smiling members, "painting_c" is the house on its hill with lit windows.

const P := preload("res://scripts/props.gd")

const NEAR := 1.9          # how far off a picture you can stand
const NEAR_PAPERS := 1.2
const ONE_HEAP := 1.8      # papers closer together than this are one thing to look at

const PICTURES := {
	"portrait": ["Look at the portrait", [
		"Father Ashgrove, in black. The paint is cracked all over, except at the eyes. Somebody keeps those clean.",
		"The Founder. The plate says PAINTED FROM LIFE. Under that, the painter's name has been scraped off.",
		"The Founder, sitting. There's a patch of newer paint on his shoulder. Get close and you can see what it covers: a hand. A small one.",
		"Father Ashgrove. The varnish is worn away over his hand, the way a saint's foot wears. People touch it on their way past.",
		"His eyes follow you, as they do in any good portrait. You step left, then right. You stop. They take a moment to.",
		"The Founder. The room behind him is nearly black, but if you look long enough there's a clock in it. You don't need to look long enough to know what it says.",
		"Father Ashgrove. A sprig of apple blossom is tucked into the corner of the frame. It's still white.",
		"The Founder, almost smiling. The wallpaper round the frame is a shade darker, in the shape of a wider picture. One with room for two.",
		"Father Ashgrove. There's a line of dust along the top of the frame, and four clean gaps in it. Somebody has been taking him down to talk to.",
		"Father Ashgrove. A paper tag is tied to the frame: DUST DAILY. DO NOT TURN TO THE WALL. Somebody must have, once.",
		"The Founder. His lips are parted in this one. You catch yourself waiting for him to finish.",
		"Father Ashgrove. There are candle burns on the wall underneath, in a row, at the height of somebody kneeling.",
		"The Founder. The painter has done every hair of the beard, and left the eyes for last, and then not wanted to.",
		"Father Ashgrove. From across the room he looks kind. From here he looks like he's counting.",
		"The Founder, in black. A second signature has been added to the canvas, in a child's capitals: L.A.",
		"Father Ashgrove. The glass has your face in it too, just over his shoulder.",
		"The Founder. The nail it hangs on is as thick as a finger. Nobody means this one to come down."],
		["Father Ashgrove again. He's looking at the door you came in by.",
		"The Founder again. It's the same sitting as the others. He must have sat very still.",
		"Another Ashgrove. You're starting to nod to them.",
		"The Founder. You could draw him yourself by now.",
		"Father Ashgrove. You check the eyes first this time."]],
	"painting_a": ["Look at the painting", [
		"A young member in dark red, smiling. The plate has a number where the name should be.",
		"It's the smile they all have in here, the one that stops below the eyes.",
		"The plate says IN RESIDENCE. It doesn't say since when.",
		"A member, smiling. The mouth has been painted twice. In the first go, under the varnish, it's open.",
		"The card on the frame says KEPT, AND GRATEFUL. The paint has run a little at the corners of the eyes, and nowhere else.",
		"Somebody who looks glad to be sitting so still. Low down, at the edge of the canvas, the painter has put in the buckle of a strap.",
		"The plate says OUR TWELFTH. The other eleven aren't on this wall.",
		"The sitter's collar is a size too big. Somebody else sat in that coat first.",
		"The smile is very good. The painter had practice.",
		"A card is tucked behind the frame, for the family: THEY ASKED NOT TO BE VISITED."],
		["You've seen this face in another frame tonight. The name on this plate is different.",
		"The same smile, in another frame.",
		"Dark red again, and smiling again. They must share the coat."]],
	"painting_b": ["Look at the painting", [
		"The plate says SLEEPS SOUNDLY NOW. The eyes are wide open.",
		"The paint is older than the smile. Somebody has gone back and added that.",
		"The skin has a green cast. You put it down to old varnish. A tonic label is pasted to the back of the frame.",
		"MEMBER NINE, says the plate. Under it, in pencil, in a different hand: only came for the weekend.",
		"The cracks run all over the canvas and stop at the throat, where it has been painted again.",
		"The plate says ATLAS SPRINGS SANATORIUM, 1908. That's before there was a Fellowship. It's the same smile.",
		"The background is the green of the tonic, held up to a lamp.",
		"DONATED BY THE FAMILY, says the plate. The family has asked for it back. The letters are tucked behind the frame, opened.",
		"Look at it quickly and it's a person. Look at it for long and it's a very good drawing of one."],
		["This face again. It looks a little more tired in this one.",
		"The same sitter. The same smile. The plate has been left blank."]],
	"painting_c": ["Look at the painting", [
		"The compound on its hill, with the windows lit. In one of them there's a stroke of black, the size of somebody standing.",
		"The house at dusk. There's a line of footprints on the path, done with the tip of the brush. They all go up.",
		"The compound, from the trees. It's a good likeness, down to the light in the room you're standing in.",
		"The old sanatorium, before the Fellowship had it. The tower was added to the picture later. It's a different black.",
		"The house on the hill, and not a soul about. Then you find them: a row of small dark strokes along the trees, all facing the road.",
		"The sky still has some light in it. Whoever painted this must have missed that.",
		"There's a small white shape in the upstairs window. You take it for a flaw in the canvas until you see it has shoes.",
		"The road goes up to the house. If you follow it the other way with your finger, it stops at the frame.",
		"The house on the hill. The title is on the frame: HOME BY DARK."],
		["The house on the hill again. The same windows are lit.",
		"The same view. The path looks more worn in this one."]],
	"note": ["Read the frame", [
		"HOUSE TELEPHONE. CALLS ARE KEPT SHORT. CALLS ARE KEPT."],
		["The same notice, in the same frame."]],
}

const PAPERS := {
	"paper": ["Look at the papers", [
		"Typed pages, out of order: a list of names, each with a room beside it. The last sheet has the rooms and no names yet.",
		"Service sheets for the chapel. The same line is underlined on every copy: SIT STILL AND BE KEPT.",
		"Orders for the tonic, filled in and signed, from all over the country. Under REMARKS it's the same three words on every one: PLEASE SEND MORE.",
		"Letters home, or the starts of them. \"Dear Mother, I am sleeping well.\" Eleven sheets, one line on each.",
		"Carbon copies, too faint to read. You can make out FATHER SAYS, and further down, FATHER DID NOT SAY.",
		"Somebody has been practising a signature. It starts out as their own. By the last page it's his."],
		["More papers. The typing gives out halfway down and somebody has gone on by hand.",
		"More of the same. Names, and rooms."]],
	"note": ["Look at the note", [
		"A scrap of paper, trodden flat. \"If they offer you a chair, stay on your feet.\"",
		"A list in a neat hand: candles, lamp oil, soap. At the bottom, just as neat: shoes, child's, white.",
		"A folded note that never got where it was going. \"Come to the orchard. I've stopped taking it.\"",
		"\"Sorry about the noise. It won't be for much longer.\" Nobody has signed it."],
		["A note with one word on it: \"Quietly.\""]],
	"newspaper": ["Look at the newspaper", [
		"An old Courier. Somebody has cut a square out of the front page, very neatly, and taken it away.",
		"The Atlas City Gazette, open at the society page: the compound's garden party. Everyone in the photograph is smiling the same amount.",
		"An old Courier, used to wrap something. It smells of the tonic. The crossword has been filled in, and every answer is SLEEP."],
		["Another old paper. The square's been cut out of this one too."]],
	"chart": ["Look at the chart", [
		"A sleep chart. The line starts out in waves and goes flat, and carries on flat for three more pages.",
		"A patient's chart. HOURS SLEPT is a column of noughts. MOOD is a column of GRATEFUL.",
		"A chart with no name on it. In the margin, in a doctor's hand: she asked me what year it was, and I had to go and look."],
		["Another chart. Another flat line."]],
	"label_tonic": ["Look at the labels", [
		"Loose labels, a few hundred. PERENNIAL QUIET HOUR TONIC. FOR A REST THAT LASTS.",
		"Tonic labels, still damp. One has been signed on the sticky side: HELP, and then, crossed out, THANK YOU."],
		["More labels."]],
	"ledgers": ["Look at the ledger", [
		"Gifts to the Fellowship: a column of money and a column of years. They go up together."],
		["More accounts. They balance."]],
}
const SAME := {"newspapers": "newspaper"}   # another picture of the same thing

## Things that belong to one room: its template's id -> [where, prompt, words, picture].
const ROOMS := {
	"sewing_room": [[Vector3(-1.95, 0.9, 0.3), "Look at the rolls of cloth",
		"Grey wool for the habits, striped ticking for the mattresses, red velvet for the chapel. The white linen comes cut to one length. You hold a piece up against yourself, and put it back.", "cloth_00"]],
}

var main: Node3D
var placed: Array[Dictionary] = []   # {"room", "pos", "key", "prompt", "words", "entry"}
var _dealt := {}                      # key -> its lines, in tonight's order


func build() -> void:
	var r := GameState.rng("looks")
	for k: String in PICTURES:
		_dealt["wall|" + k] = _shuffled(_named(true, k), r)
	for k: String in PAPERS:
		_dealt["heap|" + k] = _shuffled(_named(false, k), r)
	var heaps := []
	for s: Dictionary in P.seen:
		var at: Node3D = s.parent
		if not is_instance_valid(at) or not at.is_inside_tree():
			continue
		var pos: Vector3 = at.global_transform * (s.pos as Vector3)
		var room: String = main._room_at(pos if not s.wall else pos + (at.global_transform.basis * (s.front as Vector3)) * 0.4)
		var key: String = SAME.get(s.key, s.key)
		var pool: Dictionary = PICTURES if s.wall else PAPERS
		if room == "" or not pool.has(key):
			continue
		if not s.wall:
			if heaps.any(func(h: Array) -> bool: return h[0] == room and (h[1] as Vector3).distance_to(pos) < ONE_HEAP):
				continue
			heaps.append([room, pos])
		_add(room, pos, key, pool[key][0], _words(s.wall, key, r), NEAR if s.wall else NEAR_PAPERS,
			(at.global_transform.basis * (s.front as Vector3)).normalized() if s.wall else Vector3.ZERO)
	for name_: String in main.random_rooms:
		for t: Array in ROOMS.get(str(main.random_rooms[name_].id), []):
			var mid: Vector3 = (main._bounds[name_] as AABB).get_center()
			_add(name_, Vector3(mid.x, (main._bounds[name_] as AABB).position.y + 1.0, mid.z) + (t[0] as Vector3), "", t[1], [t[3], t[2]], NEAR, Vector3.ZERO)


## A pool's lines, each with the name of its picture (data/close): [[name, line], ...].
static func _named(wall: bool, key: String, again := false) -> Array:
	var lines: Array = (PICTURES if wall else PAPERS)[key][2 if again else 1]
	var name_ := ("framed_note" if wall and key == "note" else key) + ("_again" if again else "")
	var out := []
	for i in lines.size():
		out.append(["%s_%02d" % [name_, i], lines[i]])
	return out


func _shuffled(lines: Array, r: RandomNumberGenerator) -> Array:
	var out := lines.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	return out


func _words(wall: bool, key: String, r: RandomNumberGenerator) -> Array:
	var left: Array = _dealt[("wall|" if wall else "heap|") + key]
	if not left.is_empty():
		return left.pop_back()
	# Out of them: the ones for a face you've seen before, round and round
	_dealt[("wall|" if wall else "heap|") + key] = _shuffled(_named(wall, key, true), r)
	return (_dealt[("wall|" if wall else "heap|") + key] as Array).pop_back()


func _add(room: String, pos: Vector3, key: String, prompt: String, line: Array, near: float, front: Vector3) -> void:
	var here := {"room": room, "pos": pos, "key": key, "prompt": prompt, "words": line[1], "close": line[0]}
	var entry: Dictionary = main._add_interactable(
		func() -> Vector3: return pos,
		near,
		func() -> String: return prompt,
		func() -> void: _look(here))
	entry.look = room
	if front != Vector3.ZERO:
		entry.faces = front
	here.entry = entry
	placed.append(here)


func _look(here: Dictionary) -> void:
	main.player.face_point(here.pos)
	main._busy = true
	main.get_tree().paused = true
	var words: String = here.words
	if P.on_their_heads and str(here.key) in ["portrait", "painting_a", "painting_b", "painting_c"]:
		words = "The frame hangs straight. What's in it is on its head, and doesn't seem to mind. " + words
	await main.hud.look_at(str(here.prompt), here.close, words, P.on_their_heads)
	main.get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3
	GameState.log_event("look", {"what": here.prompt, "room": here.room})

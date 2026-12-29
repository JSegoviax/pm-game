extends Node
## Global game state, registered as the autoload "GameState".
##
## Two layers:
## - The NIGHT: one reporter's attempt. Inventory, health, evidence carried, the night's seed and
##   its event log. Lost when the reporter goes missing. A paused night lives in SAVE_PATH.
## - The META: what survives. Evidence sent home, facts locked in by that evidence, and the
##   compound's memory (doors that stay open). Lives in META_PATH.

const VERSION := "0.9.66"   # keep the same as application/config/version in project.godot (tests/test_sound.gd checks)
const HourKeys := preload("res://scripts/hour_keys.gd")
## The file that switches the Debug menu on in a build, when it sits beside the game.
const DEBUG_MARKER := "debug-tools.txt"
var _debug_tools := -1   # -1 until asked, then 0 or 1


## The demo build: an export with the "demo" feature tag, or a playtest switch. The demo slice
## ends at the chained gate (R10) with the after-the-cut sequence.
func is_demo() -> bool:
	return OS.has_feature("demo") or bool(debug.get("demo", false))


## Whether this copy of the game has the Debug menu (the pause menu and F4).
## Run from the project's own folder (the editor, the tests): yes. A build: only with the file
## debug-tools.txt beside the game, or exported with the "debug_tools" feature tag. Your own
## Deck zips carry the file; a zip for an outside playtester leaves it out, and the menu and
## its key are not there at all.
func debug_tools() -> bool:
	if _debug_tools == -1:
		var beside := OS.get_executable_path().get_base_dir().path_join(DEBUG_MARKER)
		_debug_tools = 1 if debug_tools_for(ResourceLoader.exists("res://tests/test_debug.gd"),
			FileAccess.file_exists(beside), OS.has_feature("debug_tools")) else 0
	return _debug_tools == 1


static func debug_tools_for(from_project_folder: bool, marker_beside: bool, tagged: bool) -> bool:
	return from_project_folder or marker_beside or tagged


## The game is laid out for a 320x240 screen. On a wider screen (the Steam Deck is 16:10) the
## picture grows sideways; full-screen pages centre themselves with this margin on each side.
## The picture is scaled up by a whole number (3x on the Deck: 426x266) so its pixels stay even.
func ui_size() -> Vector2:
	return get_viewport().get_visible_rect().size if get_viewport() else Vector2(320, 240)


func ui_width() -> float:
	return ui_size().x


## Fills the whole screen at the largest whole-number scale where at least 320x240 fits:
## 3x on the Steam Deck (426x266), so there are no black bars and every pixel is the same size.
func _fit_screen() -> void:
	var win := get_tree().root
	var px := Vector2(win.size)
	if px.x < 320 or px.y < 240 or DisplayServer.get_name() == "headless":
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		win.content_scale_size = Vector2i(320, 240)  # too small to fit: as designed, black bars
		return
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var k := maxf(1.0, floorf(minf(px.x / 320.0, px.y / 240.0)))
	win.content_scale_size = Vector2i(int(px.x / k), int(px.y / k))


## Every label, menu and sign in the game uses P.M.'s own pixel font (pixel_font.gd), so text
## is as sharp as the picture instead of a smoothed system font blown up 3x.
func _use_pixel_font() -> void:
	var pf: FontFile = load("res://scripts/pixel_font.gd").font()
	ThemeDB.fallback_font = pf
	ThemeDB.fallback_font_size = 8
	var t := ThemeDB.get_default_theme()
	if t:
		t.default_font = pf
		t.default_font_size = 8
		# The font's own line height (11 px) already leaves room between lines
		t.set_constant("line_spacing", "Label", 0)


## Where a 320x240 page goes to sit in the middle of the screen.
func ui_offset() -> Vector2:
	return ((ui_size() - Vector2(320, 240)) / 2.0).max(Vector2.ZERO).floor()


func ui_margin() -> float:
	return ui_offset().x
const SAVE_PATH := "user://save.json"   # a paused night
const META_PATH := "user://meta.json"   # everything that carries over
## The slots a reporter starts the night with (8, as Jill had). The satchel adds more (see max_slots).
const MAX_SLOTS := 8
## The satchel, found later in the night, adds this many slots. Once a reporter saves at a
## typewriter wearing it, the compound keeps it: every later reporter has the two slots too.
const SATCHEL_SLOTS := 2
## The most slots there can ever be (the item screen builds this many and shows the ones in use).
const MOST_SLOTS := MAX_SLOTS + SATCHEL_SLOTS
## Bandages share a slot up to this many, as a pack (see packs).
const BANDAGE_PACK := 3
const BANDAGES := "bandages"
## How many each gun holds. What's loaded is in flags ("revolver_loaded", "shotgun_loaded"); the
## rounds and shells items are what's spare, in the bag.
const GUN_HOLDS := {"revolver": 6, "shotgun": 2}
## The night save's inventory format. 2 (v0.9.31): guns hold their own rounds, bandages in packs.
const INV_FORMAT := 2
## The item every round carried lies under: one slot of rounds, with a count (see add_rounds).
const ROUNDS := "rounds"
## The shotgun's shells lie together the same way, in a slot of their own (see add_shells).
const SHELLS := "shells"
var key_ring: Array = []   # hour keys: they open several doors each and take no slot
const MAX_HEALTH := 5

const ITEMS := {
	"key_east": {
		"name": "Brass Key",
		"desc": "A small brass key. A paper tag reads: RECORDS.",
		"kind": "key",
	},
	"key_infirmary": {
		"name": "Infirmary Key",
		"desc": "A steel key on a red cord. Stamped: INFIRMARY. STAFF ONLY.",
		"kind": "key",
	},
	"lift_fuse": {
		"name": "Lift Fuse",
		"desc": "A white china fuse as long as your hand, still warm. A paper band round it: LIFT 1. Someone has written on the inside of the band.",
		"secret": "On the inside of the band, in pencil: PULL IT EVERY NIGHT AFTER THE LAST CUP. IF THEY WANT TO COME UP LET THEM ASK.",
		"kind": "key",
	},
	"key_keycard": {
		"name": "Trial Keycard",
		"desc": "A white plastic card on a lanyard. PERENNIAL BIOSCIENCES. TRIAL STAFF. MONITOR ROOM. Someone has written on the back.",
		"secret": "Biro on the back of the card: DRAWER 12 RUNS COLD. C IS THE WARM RETURN, IF YOU GO TOO FAR.",
		"kind": "key",
	},
	"key_crypt": {
		"name": "Iron Key",
		"desc": "Long, old and heavy. Someone has tied a new paper tag to it: BELOW. There's pencil on the other side of the tag.",
		"secret": "On the back of the tag, in pencil: THEY HEAR THE BONES FALL. TOUCH ONLY THE ONE YOU MEAN.",
		"kind": "key",
	},
	# The hour keys. The Quiet Hour locks its doors by the hours it keeps; each key opens
	# about three doors across the compound, and once one is sent home from a typewriter every
	# later reporter starts with it (scripts/hour_keys.gd says which doors).
	"key_vespers": {
		"name": "Vespers Key",
		"desc": "A dark key with an evening star cut through its bow. The tag says: AT DUSK. Something is stamped on the back of the tag.",
		"kind": "key",
		"secret": "Stamped on the back of the tag, very small: KEPT AFTER THE REPORTER IS GONE. SOME THINGS THE COMPOUND CAN'T TAKE BACK.",
	},
	"key_compline": {
		"name": "Compline Key",
		"desc": "Its bow is a closed eye. The tag says: BEFORE SLEEP. Doors that save you the long way round. Something is stamped on the back of the tag.",
		"kind": "key",
		"secret": "Stamped on the back of the tag, very small: KEPT AFTER THE REPORTER IS GONE. SOME THINGS THE COMPOUND CAN'T TAKE BACK.",
	},
	"key_matins": {
		"name": "Matins Key",
		"desc": "A bell is stamped on its bow, worn smooth by thumbs. The tag says: IN THE NIGHT. Something is stamped on the back of the tag.",
		"kind": "key",
		"secret": "Stamped on the back of the tag, very small: KEPT AFTER THE REPORTER IS GONE. SOME THINGS THE COMPOUND CAN'T TAKE BACK.",
	},
	"key_lauds": {
		"name": "Lauds Key",
		"desc": "A rising sun on the bow, the only bright metal on it. The tag says: AT FIRST LIGHT. Something is stamped on the back of the tag.",
		"kind": "key",
		"secret": "Stamped on the back of the tag, very small: KEPT AFTER THE REPORTER IS GONE. SOME THINGS THE COMPOUND CAN'T TAKE BACK.",
	},
	"seal_word": {
		"name": "Seal of the Word",
		"desc": "A heavy disc of brass with one word cut into it: WORD. One of three seals for the Sanctum door, down in the Choir Nave. The back is rough, as if something was scratched there.",
		"kind": "seal",
		"secret": "Scratched into the back, very small: HE READ US OUR NAMES, AND WE GAVE.",
	},
	"seal_blood": {
		"name": "Seal of the Blood",
		"desc": "A disc of red metal, cold from the drawer, with one word cut into it: BLOOD. One of three seals for the Sanctum door, in the Choir Nave. There's a stamp on the underside.",
		"kind": "seal",
		"secret": "Stamped underneath: LOT 12. WEEK 9. Someone has filed the edge sharp enough to cut.",
	},
	"seal_bone": {
		"name": "Seal of the Bone",
		"desc": "A pale disc ringed in brass, with one word cut into it: BONE. One of three seals for the Sanctum door, in the Choir Nave. Something about the back of it is wrong.",
		"kind": "seal",
		"secret": "Turned over, you can see what it is: the end of a bone, sawn flat and set in brass. The joint is still there. It's human.",
	},
	"pocket_hymnal": {
		"name": "Pocket Hymnal",
		"desc": "A little Fellowship hymnal with a cracked spine. It's heavier than it should be, and the back cover doesn't sit flat.",
		"kind": "book",
		"secret": "The pages are glued into one block, and the back cover lifts away. Someone hollowed it out: three revolver rounds, wrapped in a page of hymn 7.",
		"gives": "rounds",
	},
	"bandages": {
		"name": "Bandages",
		"desc": "A clean roll of gauze. Restores your condition a little. Soaked in iodine, it would do a lot more. Up to three rolls share a slot.",
		"kind": "heal",
		"amount": 2,
	},
	# The satchel (v0.9.31): two more slots. Found in the lab, where the staff left their things;
	# worn as soon as it's picked up, so it takes no slot itself. Kept for good (v0.9.32) once a
	# reporter saves at a typewriter wearing it, as the hour keys are.
	"satchel": {
		"name": "Canvas Satchel",
		"desc": "A staff member's field satchel, heavy canvas on a leather strap, the Perennial ring stencilled on the flap. Slung over a shoulder, it would carry two more things.",
		"kind": "pack",
		"slots": 2,
	},
	# What the Stringer leaves (bath_hall.gd): one light for everybody in the room, three times over
	"flash_gun": {
		"name": "Flashgun",
		"desc": "A press photographer's flashgun, off its camera, still wet. Three bulbs in the clip. Use it and everyone in the room who's looking stops where they stand. Something is scratched on the back of the pan.",
		"kind": "flash",
		"uses": 3,
		"secret": "Scratched on the back of the pan, small and straight: IF FOUND, RETURN TO. The rest is worn away.",
	},
	# Halves of something: put together by hand on the item screen (scripts/combine.gd)
	# Jaime, 12 Dec: the tonic as an item, built now. A full heal that costs the reporter their name.
	"tonic": {
		"name": "Perennial Tonic",
		"desc": "A small green bottle, still sealed, the Fellowship's ring pressed into the wax. The label promises it mends anything. Under that, smaller: \"Drink, and be one of us. You won't need your name.\"",
		"kind": "heal",
		"amount": 99,
		"costs_name": true,
	},
	"iodine": {
		"name": "Iodine",
		"desc": "A small brown bottle of iodine, the cork stained dark. It stings and does little on its own. Poured on bandages, it would make a proper dressing.",
		"kind": "heal",
		"amount": 1,
		"combines": true,
	},
	"field_dressing": {
		"name": "Field Dressing",
		"desc": "Gauze soaked in iodine and folded into a thick pad. Restores your condition a lot.",
		"kind": "heal",
		"amount": 4,
	},
	"friction_tape": {
		"name": "Friction Tape",
		"desc": "Half a roll of black cloth tape, tacky with age. Wound round a weapon's grip, it would take a few more blows before it gives.",
		"kind": "mend",
		"combines": true,
	},
	"pipe": {
		"name": "Lead Pipe",
		"desc": "Heavy enough. It won't hold up for long. Hold [{aim}] to ready it, [{fire}] to swing.",
		"kind": "melee",
		"damage": 2,
		"uses": 6,
		"reach": 2.0,
	},
	"fire_axe": {
		"name": "Fire Axe",
		"desc": "From an emergency cabinet. Hits hard, and a blow on someone stunned puts them down. It can finish a body on the floor.",
		"kind": "melee",
		"damage": 3,
		"uses": 4,
		"reach": 2.2,
	},
	"revolver": {
		"name": "Revolver",
		"desc": "Six chambers, mostly empty. Loud: anyone asleep in the room will wake. Hold [{aim}], then [{fire}] to fire. A round into a body on the floor, from close, keeps it down. Something is scratched under the grip.",
		"secret": "Scratched into the frame under the grip: FOR THE DOOR. NOT FOR HIM.",
		"kind": "gun",
		"damage": 3,
		"ammo": "rounds",
	},
	# The shotgun (v0.9.18): a double-barrelled gun from the gate's rack in the Grounds. It hits
	# everyone in a wide cone, hardest up close, and knocks them back; two shots, then it's
	# broken open and loaded again (main.gd, _fire_shotgun).
	"shotgun": {
		"name": "Shotgun",
		"desc": "Double-barrelled, the kind kept by a gate. Two shots, then you break it open to load. Up close it stops anyone and throws them back, and it can catch two at once. Hold [{aim}], then [{fire}]. Something is burned into the stock.",
		"secret": "Burned into the underside of the stock with a hot nail: FOR WHAT COMES UP THE DRIVE. NEVER FOR WHAT COMES OUT OF THE HOUSE. L.A.",
		"kind": "gun",
		"damage": 6,
		"ammo": "shells",
	},
	# Every shell you carry shares this one slot (see add_shells)
	"shells": {
		"name": "Shotgun Shells",
		"desc": "Fat paper shells, oxblood red, brass at the base. Every shell you find ends up here, and the shotgun loads from them.",
		"kind": "ammo",
		"slot": "shells",
		"amount": 2,
	},
	"shells_box": {
		"name": "Box of Shells",
		"desc": "A squat card box of shotgun shells, its label foxed with damp: GAME LOADS. KEEP DRY.",
		"kind": "ammo",
		"slot": "shells",
		"amount": 5,
	},
	# Every round you carry shares this one slot, however it was found (see add_rounds)
	"rounds": {
		"name": "Revolver Rounds",
		"desc": "Loose revolver rounds on their paper sleeve. Every round you find ends up here, and the revolver loads from them.",
		"kind": "ammo",
		"amount": 3,
	},
	"clock_hand": {
		"name": "Clock Hand",
		"desc": "The minute hand of the tower clock, iron, longer than your arm. It takes both hands. Swung at a clock face, it cracks it.",
		"kind": "melee",
		"damage": 4,
		"uses": 8,
		"reach": 2.4,
	},
	"ink_ribbon": {
		"name": "Ink Ribbon",
		"desc": "A typewriter ribbon on a tin spool. Good for one use of a typewriter. The spool's paper band reads: \"Every word typed here costs something. Choose them well.\"",
		"kind": "ribbon",
	},
	"bellringer_note": {
		"name": "Bell-ringer's Confession",
		"desc": "A square of paper folded small and kept somewhere warm. There is careful handwriting on the inside.",
		"kind": "book",
		"secret": "\"I wound the tower clock. I wanted to hear midnight, only the once. Father stopped it again at eight minutes to midnight, and said that since I could not leave the minute be, I must carry it. I have carried it. It is heavier every time someone runs from me.\"",
	},
	"rounds_box": {
		"name": "Box of Rounds",
		"desc": "A full card box of revolver rounds, the lid stamped with the compound's sigil.",
		"kind": "ammo",
		"amount": 6,
	},
	# Fitted to the revolver as soon as it's picked up, so it takes no slot. Lasts the night.
	"hammer_spring": {
		"name": "Heavy Hammer Spring",
		"desc": "A stiff new spring for a revolver's hammer, oiled and wrapped in cloth.",
		"kind": "part",
		"bonus": 2,
		"fitted": "A heavy hammer spring. You fit it to the revolver: every shot hits harder now.",
		"pocketed": "A heavy hammer spring, for a revolver. You keep it. If you find one, it'll hit harder.",
	},
	"lamp_oil": {
		"name": "Lamp Oil",
		"desc": "A tin of lamp oil and a book of matches. Enough to burn one body, so it doesn't get back up. There's writing inside the matchbook's cover.",
		"secret": "Inside the matchbook cover, in a careful hand: THEY RENUMBER THE HYMNAL EVERY NIGHT. READ THE ONE BY THE BOARD, NOT THE ONE YOU REMEMBER.",
		"kind": "finisher",
	},
	# The compound turned over (scripts/overturned.gd): Jaime's "Dracula" sword, after Symphony of
	# the Night's inverted castle. One blow puts any of the Kept down for good.
	"dracula_sword": {
		"name": "Dracula's Sword",
		"desc": "A cavalry sabre, black with age, DRACULA stamped into the guard. One blow, and whatever it cuts stays down. Something is wound round the grip, under the wire.",
		"secret": "Wound round the grip under the wire, a waxworks ticket from 1931: ADMIT ONE. SEE THE BLADE THAT ENDED THE COUNT.",
		"kind": "melee",
		"damage": 99,
		"uses": 1,
		"reach": 2.3,
		"unbreakable": true,
		"one_blow": true,
	},
	# What the compound turned over gives you for the last fight (scripts/overturned.gd). Worn, so
	# they take no slot, and they stay with the night. After the old games (Jaime, 26 Dec: "like the
	# bandana from metal gear that gives you unlimited ammo", "Castlevania style"), with our own
	# names and looks.
	"bandana": {
		"name": "Unspent Bandana",
		"desc": "A red cloth gone soft at the folds, inked in one corner: TRIAL 7. SUBJECT 19. NEVER STOPPED. NEVER RAN OUT. Tied on, no gun you hold runs dry, and what you do to the old ones stays done.",
		"kind": "worn",
		"worn": "You tie it on. No gun you hold will run dry, and the oldest of them can be put down for good.",
	},
	"keepers_plate": {
		"name": "The Keeper's Plate",
		"desc": "Black iron edged in silver: a breastplate, shoulders and gauntlets, older than the compound. He wore it under the habit, and it has a hundred years of dents in it, all on the outside. It takes half of every blow.",
		"kind": "worn",
		"worn": "You buckle on the Keeper's plate. It weighs almost nothing in here. It'll take half of every blow.",
	},
	# Easter eggs (scripts/easter_eggs.gd)
	"letter_opener": {
		"name": "Courier Letter Opener",
		"desc": "Brass, engraved THE COURIER. Light and quick, and it will never break. The twelve figurines were hollow; this was in the last one.",
		"kind": "melee",
		"damage": 1,
		"uses": 1,
		"reach": 1.7,
		"unbreakable": true,
	},
	"ring_silas": {
		"name": "Gold Ring",
		"desc": "A plain gold wedding band, worn thin, too wide for any finger. The tall clock in the Welcome Hall has two small hollows about this size. Something is engraved on the inside.",
		"secret": "Inside the band: S. TO C. 1919. It's the size of a hollow in a clock, not a finger.",
		"kind": "curio",
	},
	# Clara's ring. The id is older than the name (the clock once read "Silas and Ada"); saves keep it.
	"ring_ada": {
		"name": "Small Gold Ring",
		"desc": "A narrow gold band, cold as the drawer it came from. The other hollow in the tall clock upstairs is waiting for it. Something is engraved on the inside.",
		"secret": "Inside the band: C. TO S. 1919.",
		"kind": "curio",
	},
	"observer_lenses": {
		"name": "Spare Spectacles",
		"desc": "Round wire spectacles with amber lenses. A paper tag on one arm: SPARE. Something is scratched inside the other arm.",
		"secret": "Scratched inside the arm: FOR LOOKING AT HIM.",
		"kind": "curio",
	},
}

## Evidence. Leads go in the notebook, not item slots, and only count once sent home.
## `channel`: what the typewriter must be able to send (1 = short text). `reveals`: a fact
## the lead exposes; sending it home locks that fact for every later night. `words` is the
## telegram the typewriter sends; `said` is the same finding as the office tells it to the next
## reporter, in a plain sentence ("Before you left").
const LEADS := {
	"lead_code": {
		"name": "Note with numbers",
		"desc": "Torn from a pocket diary: \"Records cabinet. {cabinet_code}. Don't let Brother Ames see.\"",
		"words": "RECORDS ROOM CABINET PADLOCK CODE IS {cabinet_code}",
		"said": "The Records Room cabinet's padlock code is {cabinet_code}.",
		"reveals": "cabinet_code",
		"channel": 1,
	},
	"lead_ledger": {
		"name": "Donation ledger",
		"desc": "A page of member donations. The sums are absurd for a church this size, and every one is marked \"for the Work.\"",
		"words": "CHURCH TAKING HUGE DONATIONS FOR THE WORK",
		"said": "The church takes in huge donations, all marked for the Work.",
		"channel": 1,
	},
	"lead_benefactors": {
		"name": "Benefactor roll",
		"desc": "A leather-bound roll of members by giving. The top names have gold stars and a note: \"Diamond Circle. Separate tonic. Dines with the Founder.\"",
		"words": "RICH MEMBERS GET SEPARATE TONIC AND DINE WITH FOUNDER",
		"said": "The richest members get their own tonic, and dine with the Founder.",
		"channel": 1,
	},
	"lead_batch": {
		"name": "Batch label",
		"desc": "Peeled from a crate: \"Batch 41. General membership. Benefactor batches are drawn separately, by hand.\"",
		"words": "TONIC BOTTLED HERE IN TWO GRADES",
		"said": "The tonic is bottled here, in two grades.",
		"channel": 1,
	},
	"lead_reel": {
		"name": "Sermon reel",
		"desc": "A reel of tape labeled with last month's date. You know the voice from photographs that are sixty years old.",
		"words": "FOUNDER VOICE ON TAPE DATED LAST MONTH",
		"said": "A tape of the Founder's voice is dated last month.",
		"channel": 1,
	},
	"lead_trial": {
		"name": "Consent form",
		"desc": "A Perennial Biosciences trial consent form, signed by a member. Under \"possible effects\", someone has typed: loss of will; obedience; the subject is Kept.",
		"words": "PERENNIAL TONIC TRIAL MAKES VOLUNTEERS OBEDIENT",
		"said": "Perennial's tonic trial makes its volunteers obedient.",
		"channel": 1,
	},
	"lead_tapes": {
		"name": "Trial tapes",
		"desc": "A reel labeled SUBJECT 12, WEEK 9, in a neat clinical hand: \"No longer answers to own name. Answers to Father.\"",
		"words": "TRIAL TAPES SHOW SUBJECTS ANSWER ONLY TO THE FOUNDER",
		"said": "On the trial tapes, subjects answer only to the Founder.",
		"channel": 1,
	},
	"lead_founding": {
		"name": "Cornerstone rubbing",
		"desc": "Pencil rubbed over stone: FELLOWSHIP OF THE QUIET HOUR. FOUNDED 1931 BY FATHER SILAS ASHGROVE. HE WILL KEEP US.",
		"words": "FELLOWSHIP FOUNDED 1931 BY FATHER SILAS ASHGROVE",
		"said": "Father Silas Ashgrove founded the Fellowship in 1931.",
		"channel": 1,
	},
	"lead_shipping": {
		"name": "Shipping slip",
		"desc": "A courier slip for twelve crates of \"tonic\" to addresses across the city. Dated this week.",
		"words": "TWELVE CRATES OF TONIC SHIPPING ACROSS CITY THIS WEEK",
		"said": "Twelve crates of tonic go out across the city this week.",
		"channel": 1,
	},
	"lead_congregation": {
		"name": "Congregation photograph",
		"desc": "The Fellowship on the chapel steps, 1931, from the drawer of the tall clock. Father Ashgrove stands in the middle. It's the same face as the man downstairs. Not younger. The same.",
		"words": "1931 PHOTOGRAPH SHOWS FOUNDER WITH SAME FACE AS TODAY",
		"said": "A 1931 photograph shows the Founder with the same face as today.",
		"channel": 1,
	},
	"lead_june": {
		"name": "June Hadley's statement",
		"desc": "Three pages of shorthand, taken down at a gurney in the Trial Ward. \"My name is June Hadley. Carrow, 1961. They give us the cup, and they wait. When we answer to Father, they write it down.\" She made you spell her name back to her.",
		"words": "SUBJECT THIRTEEN IS JUNE HADLEY OF CARROW AND SHE IS TALKING",
		"said": "Subject 13 is June Hadley, of Carrow. She gave us a statement from her bed in the Trial Ward.",
		"channel": 1,
	},
	"lead_tom": {
		"name": "What was in drawer 12",
		"desc": "Your own notes, in a bad hand. Tom Garrow, Nell's brother, in a morgue drawer with a number on his wrist. His eyes opened when you said his name. He didn't say anything.",
		"words": "TOM GARROW FOUND IN COLD STORAGE DRAWER TWELVE DOES NOT ANSWER",
		"said": "Tom Garrow is in a drawer in Cold Storage. He opens his eyes at his name, and doesn't answer to it.",
		"channel": 1,
	},
	"lead_sleepless": {
		"name": "The founder's admission",
		"desc": "Through the Observer's amber spectacles, Father Ashgrove's eyes were the colour of the tonic. He said he hasn't slept since 1931.",
		"words": "FOUNDER SAYS HE HAS NOT SLEPT SINCE 1931",
		"said": "The Founder says he hasn't slept since 1931.",
		"channel": 1,
	},
	"lead_roadmap": {
		"name": "Whiteboard notes",
		"desc": "Copied from the Staff Lounge whiteboard: the tonic's plan for the quarter. Under risks, \"Obedience: working as intended\" is crossed out and changed to KNOWN ISSUE.",
		"words": "TONIC PLANNERS LIST OBEDIENCE AS KNOWN ISSUE",
		"said": "The tonic's planners list obedience as a known issue.",
		"channel": 1,
	},
	"lead_loop": {
		"name": "Clipboard page",
		"desc": "Pushed under a door in the East Hallway: \"Reporter walked the same hall five times. Did not see the camera in the portrait. The Observer.\"",
		"words": "OBSERVER WATCHES REPORTERS THROUGH THE PORTRAITS",
		"said": "The Observer watches reporters through the portraits.",
		"channel": 1,
	},
}

# ---------------------------------------------------------------- night state

var inventory: Array[String] = []
var equipped := ""      # the weapon in hand, or ""
var wear := {}          # uses left per melee weapon: {"pipe": 4}
## Revolver rounds carried. They lie together in one slot of the case, as the item ROUNDS:
## setting this puts that item in the case, or takes it out when the last round is gone.
var ammo := 0:
	set(v):
		ammo = maxi(0, v)
		_sort_rounds()
## Shotgun shells carried, in their own slot (SHELLS), the same way as the rounds.
var shells := 0:
	set(v):
		shells = maxi(0, v)
		_sort_rounds()
## Bandages in each slot of them, in the order those slots come in the inventory: the first
## "bandages" in the inventory holds packs[0], the next packs[1]. 1 to BANDAGE_PACK each.
var packs: Array = []
var ribbons := 0        # ink ribbons carried (Hardcore: one per use of a typewriter)
## The item box. Every safe room has one, and they all open on the same storage, as in the first
## Resident Evil: what you put in one comes out of any other. Tonight's only: the next reporter
## finds them empty. Each entry is a stack (see stack_of): {"id"}, with "n" for rounds and shells
## and "wear" for a melee weapon.
var box: Array = []
## Items left on the floor by a swap on the pick-up screen: stacks with "pos" ([x, y, z], where
## they lie) and "key" (which one, so it can be picked up again). Saved with a paused night.
var dropped: Array = []
var _drop_n := 0

## Debug switches (F4, debug builds only). Kept for the session, not saved; every run report
## records which were on, so a debug night is never mistaken for a real one.
var debug := {"infinite_ammo": false, "keys_on_map": false, "no_hurt": false, "sword_cut": ""}
var flags := {}
var health := MAX_HEALTH
var spawn := {}       # {"pos": [x, y, z], "yaw": float} when resuming a paused night
var night_seed := 0
## Set before a night starts to replay a seed (tests and the debug menu). Used once.
var force_seed := 0
var leads: Array[String] = []   # found tonight, not yet sent
var night_facts := {}           # facts rolled tonight that aren't locked yet
var events: Array = []             # [{"t": seconds, "type": String, ...}]
var night_time := 0.0           # seconds since the night began
var attack_hold := 0.0          # seconds left of a grace moment: no blow lands (main.gd counts it down)
var run_file := ""              # the Recorder's file for this night

## Set before reloading the scene: "continue", "night" (new reporter) or "reset" skips the title.
var pending := ""
## A post-mortem's "Send the next reporter" sets this: the next night gets its intro (scripts/intro.gd),
## as a night started from the title does. Nights a test starts never do.
var intro_due := false
## "photographer" or "bottle" while a Last edition run is on (an Easter egg, scripts/easter_eggs.gd).
## Nothing is saved during one: the real game's meta waits in _kept_meta and comes back after.
var last_edition := ""
var _kept_meta := {}
## Survives within a session so the tutorial doesn't repeat after every death.
var tutorial_seen := false

var _streams := {}

## Which way the night is played. "story" is the game. The rest are the endgame modes, open once
## the true ending is found: "long_night" (survive until dawn), "unbroken" (one reporter for the
## whole story) and "hardcore" (ink ribbons). See scripts/endgame.gd.
var mode := "story"
## Whose compound the night is in. "main" is the story's. Each endgame mode has its own, so a
## Long Night or an Unbroken run never touches the reporters and evidence of the story.
var profile := "main"
const MODES := ["story", "long_night", "unbroken", "hardcore", "randomizer", "overturned"]
## Modes whose saves are put aside with Suspend and are gone once you pick them up again.
const SUSPEND_MODES := ["long_night", "unbroken"]

# ---------------------------------------------------------------- meta state

var meta := {}


## Player settings. Saved on their own, so "Start over" never resets them.
const SETTINGS_PATH := "user://settings.json"
const SAVE_FOLDER := preload("res://scripts/save_folder.gd")
## Every save file is written through this, so a crash mid-write can't lose it (safe_file.gd).
const SAFE := preload("res://scripts/safe_file.gd")
## How the save files are laid out. A file written by a later layout than this build knows is
## left alone rather than read wrongly.
const SAVE_FORMAT := 1
const SOUND_CHECK := preload("res://scripts/sound_check.gd")
const WEB_SOUND := preload("res://scripts/web_sound.gd")
## True in the silent first copy that started a second one and is quitting (play_log.gd skips it).
var handed_over := false
## The compound's memory was just written (achievements.gd checks it for what it has earned).
signal meta_saved
var settings := {
	"aim_assist": true,    # raising a weapon turns you toward the nearest hostile resident
	"defaults": 2,         # which set of defaults these settings started from (see load_settings)
	"direct_keys": true,   # W, A, S and D (and the arrows) walk the way you press; off: tank controls, A and D turn
	"direct_move": true,   # the left stick moves you the way you push it; off: tank controls on the stick too
	"sound": true,         # off: silent, with the volumes left where they were (N, the title and the pause menu)
	"master": 8,           # volumes, 0 (off) to 10
	"music": 8,
	"effects": 8,
	"brightness": 5,       # 0 to 10; 5 is as designed
	"less_flash": false,   # full-screen flashes of light come as a slow dimming instead (hud.gd white_out)
	"fullscreen": true,    # fills the screen (the Steam Deck's included); off for a window
	"rumble": true,        # controller vibration when you're hit or fire
	"show_stats": false,   # the FPS / frame time readout in the corner
	"record_runs": false,  # write run reports to ~/PMRuns (always on in test builds)
	"play_log": true,      # write a play log of each session to ~/PMLogs (scripts/play_log.gd)
	"autosave": false,     # the game mode: off is Classic (only a typewriter saves), on is Modern (scripts/autosave.gd)
	"intro": 1,            # the opening before a night (scripts/intro.gd): 0 off, 1 short after the first reporter, 2 always full
	"sound_device": "",    # the sound output picked in Debug > Sound check; "" is the system's default
}
## Settings were just written (the play log notes what changed).
signal settings_saved


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_use_pixel_font()
	SAVE_FOLDER.migrate()   # saves from before the folder had its own name come along
	get_tree().root.size_changed.connect(_fit_screen)
	_fit_screen()
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
	load_meta()
	load_settings()
	apply_settings()
	print(SOUND_CHECK.report())
	if SOUND_CHECK.retry_if_silent():
		# Started silent; a second copy with Steam's runtime libraries out of the way takes over.
		# Everything above ran as usual, so this copy's last frame can't touch the saves.
		handed_over = true
		get_tree().quit()


## Puts the settings into effect: volumes, and the brightness of whatever is on screen.
func apply_settings() -> void:
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var now := DisplayServer.window_get_mode()
		var full_now := now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if full_now != bool(settings.fullscreen):
			DisplayServer.window_set_mode(want)
	var vol := func(v) -> float: return -80.0 if int(v) <= 0 else linear_to_db(float(v) / 10.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), vol.call(settings.master))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), vol.call(settings.music))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), vol.call(settings.effects))
	if not WEB_SOUND.mute(not settings.sound):
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), not settings.sound)
	var dev := str(settings.get("sound_device", ""))
	if dev != "" and dev != AudioServer.output_device and dev in AudioServer.get_output_device_list():
		AudioServer.output_device = dev
	if get_tree() == null:
		return
	for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = (we as WorldEnvironment).environment
		if env != null:
			env.adjustment_enabled = true
			env.adjustment_brightness = 1.0 + (float(settings.brightness) - 5.0) * 0.1


## Run reports are written in test builds always, and in release builds only if switched on.
func recording() -> bool:
	return OS.is_debug_build() or bool(settings.record_runs)


## Sound on or off in one press, wherever you are. A playtester late for a meeting closed the game
## because she couldn't find how (Dec 28).
func toggle_sound() -> void:
	settings.sound = not settings.sound
	apply_settings()
	save_settings()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute") and not event.is_echo():
		toggle_sound()
		get_viewport().set_input_as_handled()


## A short buzz on every connected controller, unless rumble is switched off.
func rumble(weak: float, strong: float, seconds: float) -> void:
	if not settings.rumble:
		return
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, weak, strong, seconds)


func load_settings() -> void:
	var data = SAFE.read(SETTINGS_PATH)
	if typeof(data) == TYPE_DICTIONARY:
		for k in settings:
			if data.has(k):
				settings[k] = data[k]
		# Settings saved before aim assist became the default (v0.9.16) carry the old "off" that
		# nobody chose. Turn it on once; from then on the setting is the player's.
		if int(data.get("defaults", 1)) < 2:
			settings.aim_assist = true
		settings.defaults = 2


func save_settings() -> void:
	SAFE.write(SETTINGS_PATH, JSON.stringify(settings))
	settings_saved.emit()


func _blank_meta() -> Dictionary:
	return {
		"version": VERSION,
		"format": SAVE_FORMAT,
		"reporter": 0,        # how many reporters have been sent
		"sent": [],           # lead ids the office has received
		"dispatches": [],     # [{"reporter": n, "text": String}]
		"facts": {},          # locked facts, e.g. {"cabinet_code": "417"}
		"world": {},          # the compound's memory, e.g. {"door_records_open": true}
		"channel": 1,         # what the typewriter can send
		"history": [],        # one summary per finished night
		"names": {},          # reporter number -> name, e.g. {"1": "Jane Doe"}
		"tutorial_done": false,
	}


## Where the compound's memory lives for the current profile.
func meta_path() -> String:
	return META_PATH if profile == "main" else "user://meta_%s.json" % profile


func load_meta() -> void:
	meta = _blank_meta()
	meta_locked = false
	# If the file can't be read, its backup (the memory as it was one save earlier) is used
	var data = SAFE.read(meta_path())
	if typeof(data) == TYPE_DICTIONARY:
		if int(data.get("format", 1)) > SAVE_FORMAT:
			# Written by a newer build: play on a blank memory, and never write over the file
			meta_locked = true
			return
		meta.merge(data, true)
		meta.reporter = int(meta.reporter)
		meta.channel = int(meta.channel)


## True when the memory on disk comes from a newer build of the game: nothing is written over it.
var meta_locked := false


func save_meta() -> bool:
	if last_edition != "":
		return true   # a Last edition run leaves the real game as it was
	if meta_locked:
		return false
	meta.version = VERSION
	meta.format = SAVE_FORMAT
	if not SAFE.write(meta_path(), JSON.stringify(meta), true):
		return false
	meta_saved.emit()
	return true


## One line for the title screen when a save file had to be put right at start-up, or "".
func save_notice() -> String:
	if meta_locked:
		return "This save comes from a newer build of P.M. It's left as it is, and nothing here will be kept."
	if SAFE.recovered.has(META_PATH):
		return "The compound's memory couldn't be read, so the copy from one save earlier was loaded."
	if SAFE.lost.has(META_PATH):
		return "The compound's memory couldn't be read and there was no earlier copy. The unreadable file was kept as meta.json.broken."
	return ""


func has_history() -> bool:
	return int(meta.reporter) > 0


## Erase everything: the first reporter starts from absolute zero again.
func reset_all() -> void:
	meta = _blank_meta()
	SAFE.remove(meta_path())   # starting over leaves no earlier copy to come back from
	save_meta()
	clear_save()


# ---------------------------------------------------------------- endgame modes

## Back to the story's compound (the title screen always starts here).
func back_to_story() -> void:
	if mode == "story" and profile == "main":
		return
	mode = "story"
	profile = "main"
	load_meta()


## Starts an endgame mode in its own compound. Long Night is the awake compound with every door
## the story opened; Unbroken starts from nothing; Hardcore carries on from its last reporter.
## `carry`: tonight's reporter goes straight in, with what's in their notebook (overturned.gd turn_over).
func begin_mode(m: String, carry := false) -> void:
	var story_world: Dictionary = meta.get("world", {}).duplicate() if profile == "main" else {}
	var story_names: Dictionary = (story_meta().get("names", {}) as Dictionary).duplicate()
	var story_reporter := int(story_meta().get("reporter", 0))
	# The compound turning over takes the reporter with it, and the notebook in their hand: what the
	# office has, and what they've found and not sent yet
	var told := {}
	var notebook := {}
	if carry and profile == "main":
		for k in ["sent", "facts", "dispatches", "channel"]:
			told[k] = meta.get(k).duplicate(true) if meta.get(k) is Array or meta.get(k) is Dictionary else meta.get(k)
		notebook = _pack_notebook()
		if not notebook.is_empty():
			# The story keeps a copy until it's sent, for its next reporter: turning over loses nothing
			meta["notebook"] = notebook.duplicate(true)
			save_meta()
	mode = m
	profile = "main" if m == "story" else m
	load_meta()
	match m:
		"long_night":
			meta = _blank_meta()
			meta.world = story_world
			meta.world["story_printed"] = true
			meta.tutorial_done = true
		"unbroken":
			meta = _blank_meta()
			meta.tutorial_done = true
		"hardcore", "randomizer":
			if int(meta.get("reporter", 0)) <= 1:
				meta.tutorial_done = true   # a compound of its own, but you've played the story
		"overturned":
			# The compound turned over (scripts/overturned.gd): the story's compound, every door it
			# opened, awake. It's begun once, by the reporter who looked through the spectacles, and
			# keeps its reporters and what they cut down until the night is put the right way up.
			if int(meta.get("reporter", 0)) <= 0:
				var names: Dictionary = story_names
				meta = _blank_meta()
				meta.world = story_world
				meta.world["story_printed"] = true
				meta.tutorial_done = true
				meta.names = names
				meta.reporter = maxi(0, story_reporter - 1)   # the same reporter goes on, under the same name
				meta.merge(told, true)
			else:
				for id in told.get("sent", []):
					if not is_sent(id):
						meta.sent.append(id)
			if not notebook.is_empty():
				meta["notebook"] = notebook
	save_meta()


## What's in tonight's notebook and not sent, to be picked up in another night (new_night): the
## leads, and what tonight's facts were, since a lead can hold one ({cabinet_code}).
func _pack_notebook() -> Dictionary:
	var out := []
	var facts := {}
	for id in leads:
		if is_sent(id):
			continue
		out.append(id)
		if LEADS[id].has("reveals"):
			facts[LEADS[id].reveals] = fact(LEADS[id].reveals)
	return {} if out.is_empty() else {"leads": out, "facts": facts}


## Opens a notebook kept from another night. Its leads aren't lying about to be found again.
func _open_notebook() -> void:
	var nb: Dictionary = meta.get("notebook", {}) if meta.get("notebook", {}) is Dictionary else {}
	meta.erase("notebook")
	var got := []
	for f in nb.get("facts", {}):
		night_facts[str(f)] = str(nb.facts[f])
	for raw in nb.get("leads", []):
		var id := str(raw)
		if LEADS.has(id) and not is_sent(id):
			add_lead(id)
			flags["picked_" + id] = true
			got.append(id)
	if not got.is_empty():
		flags["notebook_from_before"] = got


## Evidence sent home from the compound turned over reaches the same office as the story's: it has
## it from now on, and the story's copy of that notebook is that much shorter.
func _tell_story(entry: Dictionary) -> void:
	var out := story_meta()
	if int(out.get("format", 1)) > SAVE_FORMAT:
		return
	for id in entry.ids:
		if not (out.sent as Array).has(id):
			out.sent.append(id)
		if LEADS[id].has("reveals"):
			out.facts[LEADS[id].reveals] = fact(LEADS[id].reveals)
	out.dispatches.append(entry.duplicate(true))
	if out.get("notebook", {}) is Dictionary and out.get("notebook", {}).has("leads"):
		out.notebook.leads = (out.notebook.leads as Array).filter(func(id) -> bool: return not (out.sent as Array).has(id))
		if out.notebook.leads.is_empty():
			out.erase("notebook")
	SAFE.write(META_PATH, JSON.stringify(out), true)


## The story's own memory, read without leaving the current profile (records the modes keep).
func story_meta() -> Dictionary:
	if profile == "main":
		return meta
	var out := _blank_meta()
	var data = SAFE.read(META_PATH)
	if typeof(data) == TYPE_DICTIONARY:
		out.merge(data, true)
	return out


## Writes a record into the story's memory, whichever profile is current.
func story_record(key: String, value) -> void:
	if profile == "main":
		meta[key] = value
		save_meta()
		return
	if last_edition != "":
		return
	var out := story_meta()
	out[key] = value
	if int(out.get("format", 1)) > SAVE_FORMAT:
		return
	if SAFE.write(META_PATH, JSON.stringify(out), true):
		meta_saved.emit()


## Erases an endgame mode's own compound.
func erase_mode(m: String) -> void:
	SAFE.remove("user://meta_%s.json" % m)
	if save_mode() == m:
		clear_save()


## The mode of the paused night, or "" if there isn't one.
func save_mode() -> String:
	if not has_save():
		return ""
	var data = SAFE.read(SAVE_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		return ""
	return str(data.get("mode", "story"))


# ---------------------------------------------------------------- nights

## Starts a Last edition run: the real meta is put aside, and the run plays on a copy of it.
func begin_last_edition(who: String) -> void:
	if last_edition == "":
		_kept_meta = meta.duplicate(true)
	last_edition = who


## Ends a Last edition run and puts the real game back. A finished run is remembered, so the
## title can offer the next one.
func end_last_edition(finished := false) -> void:
	if last_edition == "":
		return
	var who := last_edition
	last_edition = ""
	meta = _kept_meta
	_kept_meta = {}
	if finished:
		meta.world["egg_last_edition_" + who] = true
	save_meta()


## Begins a fresh night with the next reporter.
func new_night() -> void:
	inventory.clear()
	# Hour keys work like Dead Cells' runes: once a reporter sends one home from a typewriter,
	# every later reporter has it (hour_keys.gd has the switch, for play-testing)
	key_ring = kept_hour_keys()
	equipped = ""
	wear = {}
	ammo = 0
	shells = 0
	packs = []
	ribbons = 0
	box = []
	dropped = []
	flags = {}
	health = MAX_HEALTH
	spawn = {}
	leads.clear()
	night_facts = {}
	events = []
	night_time = 0.0
	attack_hold = 0.0
	run_file = ""
	saved_as = {}
	_streams = {}
	var r := RandomNumberGenerator.new()
	r.randomize()
	night_seed = r.randi()
	if force_seed != 0:
		night_seed = force_seed
		force_seed = 0
	meta.reporter = int(meta.reporter) + 1
	reporter_name()   # tonight's reporter gets their name now, and keeps it
	log_event("night_start", {"reporter": meta.reporter, "night_seed": night_seed})
	_open_notebook()
	save_meta()
	clear_save()


# ---------------------------------------------------------------- reporter names

const NAMES_PATH := "res://data/story/names.json"
var _names_table := {}


## The name of reporter number `n` (tonight's when left out). The Courier uses names; the
## Fellowship only ever says the number. A name comes from the number, the way the face does
## (character_model.gd), is kept in meta.names, and is never given to two reporters.
func reporter_name(n := -1) -> String:
	if n < 0:
		n = int(meta.reporter)
	if n <= 0:
		return ""
	if not meta.has("names") or not (meta.names is Dictionary):
		meta.names = {}
	var key := str(n)
	# A reporter who drank the tonic gave their name for it: from then on they're only a number
	if (meta.get("nameless", []) as Array).has(n):
		return "Number %d" % n
	if meta.names.has(key):
		return str(meta.names[key])
	# Name the reporters before this one first, so a number always gets the same name
	for k in range(1, n):
		if not meta.names.has(str(k)):
			reporter_name(k)
	if _names_table.is_empty():
		var f := FileAccess.open(NAMES_PATH, FileAccess.READ)
		_names_table = JSON.parse_string(f.get_as_text()) if f else {}
		if not (_names_table is Dictionary) or not _names_table.has("last"):
			_names_table = {"men": ["John"], "women": ["Jane"], "last": ["Doe"]}
	var used_first := {}
	var used_last := {}
	for v in meta.names.values():
		var parts := str(v).split(" ")
		used_first[parts[0]] = true
		used_last[parts[-1]] = true
	# A bearded face gets a man's name; any other face either
	var look: Dictionary = preload("res://scripts/character_model.gd").reporter_look(n)
	var r := RandomNumberGenerator.new()
	r.seed = hash("pm-reporter-name:%d" % n)
	var men: bool = look.facial_hair != "none" or r.randf() < 0.5
	var firsts: Array = _names_table.men if men else _names_table.women
	var lasts: Array = _names_table.last
	var first := _fresh(firsts, used_first, r)
	var last := _fresh(lasts, used_last, r)
	var name_ := "%s %s" % [first, last]
	meta.names[key] = name_
	return name_


## One entry of `pool` not in `used`, picked with `r`. Past the end of the pool, repeats are allowed.
static func _fresh(pool: Array, used: Dictionary, r: RandomNumberGenerator) -> String:
	var free := pool.filter(func(x) -> bool: return not used.has(x))
	if free.is_empty():
		free = pool
	return str(free[r.randi_range(0, free.size() - 1)])


## The names of every reporter the compound kept, in order (for the roll and the byline).
func lost_names() -> Array:
	var out := []
	for e in meta.history:
		var cause := str(e.get("cause", ""))
		if cause.begins_with("caught") or cause.contains("kept"):
			out.append(reporter_name(int(e.get("reporter", 0))))
	return out


## One random stream per system, all derived from the night's seed. Placing items never shifts
## where residents go, and the same seed always rebuilds the same night.
func rng(stream: String) -> RandomNumberGenerator:
	if not _streams.has(stream):
		var r := RandomNumberGenerator.new()
		r.seed = hash("%d:%s" % [night_seed, stream])
		_streams[stream] = r
	return _streams[stream]


## Picks one entry from `options`, deterministically for this night and stream.
func pick(stream: String, options: Array):
	if options.is_empty():
		return null
	return options[rng(stream).randi_range(0, options.size() - 1)]


## A fact about the compound (a code, a name). Locked facts never change; others are rolled
## once per night from the "facts" stream.
func fact(name: String) -> String:
	if meta.facts.has(name):
		return str(meta.facts[name])
	if not night_facts.has(name):
		match name:
			"cabinet_code":
				night_facts[name] = "%03d" % rng("facts").randi_range(100, 999)
			_:
				night_facts[name] = "?"
	return str(night_facts[name])


## Whether this reporter knows a fact: briefed from evidence sent home, or found tonight.
func knows(name: String) -> bool:
	return meta.facts.has(name) or flags.get("know_" + name, false)


## How roused the compound is tonight: 0 Calm, 1 Uneasy, 2 Roused. Resets each night.
func alert() -> int:
	return int(flags.get("alert", 0))


func world(key: String) -> bool:
	return bool(meta.world.get(key, false))


## The compound remembers: nobody comes back to lock up.
## Hour keys a reporter before this one carried to a typewriter.
func kept_hour_keys() -> Array:
	if not HourKeys.KEEP_BETWEEN_REPORTERS:
		return []
	return HourKeys.KEYS.keys().filter(func(k) -> bool: return world("kept_" + k))


func remember(key: String) -> void:
	meta.world[key] = true
	save_meta()


## Every event in the night's log, as it happens (the soundscape listens for them).
signal logged(e: Dictionary)
## How hard you're being hunted right now, 0 to 1, set every frame by danger.gd (for the music):
## 0 calm or in a safe room, about 0.35 the Keeper is on his way, 0.6 a Tireless is after you,
## 1 the Keeper is in the room with you.
var chase := 0.0

func log_event(type: String, data := {}) -> void:
	var e := {"t": snappedf(night_time, 0.1), "type": type}
	e.merge(data)
	events.append(e)
	logged.emit(e)


func count_events(type: String) -> int:
	return events.filter(func(e) -> bool: return e.type == type).size()


# ---------------------------------------------------------------- items and leads

## Whether something worn is on tonight: "bandana", "keepers_plate" (ITEMS of kind "worn").
func worn(id: String) -> bool:
	return bool(flags.get("worn_" + id, false))


## Everything worn tonight, by name.
func worn_names() -> Array:
	return ITEMS.keys().filter(func(id) -> bool: return ITEMS[id].get("kind", "") == "worn" and worn(id)).map(item_name)


## Whether guns never run dry: the bandana is on, or Debug's switch is.
func unlimited() -> bool:
	return debug.infinite_ammo or worn("bandana")


## What a blow of `amount` takes out of the reporter: half of it with the Keeper's plate on. The odd
## half is kept for the next one, so two small blows take one piece between them.
func through_armor(amount: int) -> int:
	if not worn("keepers_plate"):
		return amount
	var halves := amount + int(flags.get("plate_half", 0))
	flags["plate_half"] = halves % 2
	return halves / 2


## Whether `gun` (the weapon in hand when it's "") has anything to fire: loaded, or spare in the
## bag to load it with.
func can_fire(gun := "") -> bool:
	var g := gun if gun != "" else equipped
	return unlimited() or loaded(g) > 0 or ammo_of(g) > 0


## How many rounds (or shells) `gun` holds when it's full: 6 for the revolver, 2 for the shotgun.
func gun_holds(gun: String) -> int:
	return int(GUN_HOLDS.get(gun, 0))


## How many are loaded in `gun` right now. With unlimited ammo a gun is always full.
func loaded(gun: String) -> int:
	if unlimited() and GUN_HOLDS.has(gun):
		return gun_holds(gun)
	return int(flags.get(gun + "_loaded", 0))


func set_loaded(gun: String, n: int) -> void:
	flags[gun + "_loaded"] = clampi(n, 0, gun_holds(gun))


## Loads `gun` from the bag, as many as it has room for and no more: an empty revolver and ten
## rounds make a revolver of six and four rounds left over. Returns how many went in.
func load_from_bag(gun: String) -> int:
	if unlimited():
		return 0   # always full, and the bag is left alone
	var n := mini(gun_holds(gun) - loaded(gun), ammo_of(gun))
	if n <= 0:
		return 0
	set_loaded(gun, loaded(gun) + n)
	if ammo_slot(gun) == SHELLS:
		shells -= n
	else:
		ammo -= n
	return n


## Which slot a gun loads from, or an ammo item goes into: ROUNDS or SHELLS.
func ammo_slot(id: String) -> String:
	var it: Dictionary = ITEMS.get(id, {})
	if it.get("kind", "") == "gun":
		return str(it.get("ammo", ROUNDS))
	return str(it.get("slot", ROUNDS))


## How many a gun (or an ammo item's slot) has to fire: rounds for the revolver, shells for the shotgun.
func ammo_of(id: String) -> int:
	return shells if ammo_slot(id) == SHELLS else ammo


## Spends one of what `gun` fires: a loaded one, or (finishing a body with an empty gun) one
## pushed in from the bag and fired at once.
func spend_ammo(gun: String) -> void:
	if unlimited():
		return
	if loaded(gun) > 0:
		set_loaded(gun, loaded(gun) - 1)
	elif ammo_slot(gun) == SHELLS:
		shells -= 1
	else:
		ammo -= 1


## "3 rounds", "1 shell".
static func ammo_words(slot: String, n: int) -> String:
	var word := "shell" if slot == SHELLS else "round"
	return "%d %s%s" % [n, word, "" if n == 1 else "s"]


## How a body on the floor would be finished right now: "burned" (lamp oil), "axe", "shotgun"
## (a shell), "shot" (a round from the revolver), or "" with nothing that can. Oil first, as it
## always was. Then a gun in your hand, so holding the revolver over a body spends a round, not a
## swing of the axe; then the axe, the shotgun and the revolver.
func finish_how() -> String:
	if has_item("dracula_sword"):
		return "sword"
	if has_item("lamp_oil"):
		return "burned"
	var gun := has_item("revolver") and can_fire("revolver")
	var sg := has_item("shotgun") and can_fire("shotgun")
	if gun and equipped == "revolver":
		return "shot"
	if sg and equipped == "shotgun":
		return "shotgun"
	if has_item("fire_axe"):
		return "axe"
	if sg:
		return "shotgun"
	return "shot" if gun else ""


func has_item(id: String) -> bool:
	return inventory.has(id) or key_ring.has(id)


## Extra damage on every revolver shot tonight, from parts fitted to it (a hammer spring).
func gun_bonus() -> int:
	var b := 0
	for id in ITEMS:
		if ITEMS[id].get("kind", "") == "part" and flags.get("part_" + id, false):
			b += int(ITEMS[id].get("bonus", 0))
	return b


func add_item(id: String) -> bool:
	# Put on, not carried
	if ITEMS.get(id, {}).get("kind", "") == "worn":
		flags["worn_" + id] = true
		return true
	# A part is fitted to the revolver, not carried
	if ITEMS.get(id, {}).get("kind", "") == "part":
		flags["part_" + id] = true
		return true
	# Hour keys go on the key ring, not in a slot: each opens several doors and stays
	if HourKeys.KEYS.has(id):
		if not key_ring.has(id):
			key_ring.append(id)
		return true
	# The satchel is worn, not carried: two more slots (kept for good at the next typewriter)
	if ITEMS.get(id, {}).get("kind", "") == "pack":
		flags["satchel"] = true
		_sort_rounds()   # rounds a full case had no slot for can have one now
		return true
	if id == BANDAGES:
		return add_bandages(1)
	# Rounds, loose or boxed, all go in the one slot of rounds; shells in the one slot of shells
	if ITEMS.get(id, {}).get("kind", "") == "ammo":
		if ammo_slot(id) == SHELLS:
			return add_shells(int(ITEMS[id].amount))
		return add_rounds(int(ITEMS[id].amount))
	if ITEMS.get(id, {}).get("kind", "") == "ribbon":
		ribbons += 1
		return true
	# A second revolver is only worth its rounds, a second shotgun its two shells.
	if ITEMS.get(id, {}).get("kind", "") == "gun" and inventory.has(id):
		return add_shells(2) if id == "shotgun" else add_rounds(2)
	if inventory.size() >= max_slots():
		return false
	inventory.append(id)
	if id == "shotgun":
		set_loaded("shotgun", 2)   # it comes off the rack loaded: two shells, in the barrels
	elif id == "revolver":
		set_loaded("revolver", 0)  # "Six chambers, mostly empty": load it from your rounds
	if ITEMS.get(id, {}).get("kind", "") in ["melee", "flash"]:
		wear[id] = int(ITEMS[id].uses)
	if equipped == "" and ITEMS.get(id, {}).get("kind", "") in ["melee", "gun"]:
		equipped = id
	return true


## Takes an item out of the inventory: the one in `slot` if given (two packs of bandages are two
## slots), otherwise the first of them. A gun goes with what's loaded in it.
func remove_item(id: String, slot := -1) -> void:
	if id == ROUNDS:
		ammo = 0
		return
	if id == SHELLS:
		shells = 0
		return
	var at := slot if slot >= 0 and slot < inventory.size() and inventory[slot] == id else inventory.find(id)
	if at < 0:
		return
	if id == BANDAGES:
		_sync_packs()
		packs.remove_at(_pack_index(at))
	inventory.remove_at(at)
	if not inventory.has(id):
		wear.erase(id)
		if GUN_HOLDS.has(id):
			flags.erase(id + "_loaded")
		if equipped == id:
			equipped = ""
	_sort_rounds()   # rounds that had no slot take the one that just emptied


## How many slots there are tonight: MAX_SLOTS, and two more once the satchel is found, tonight
## or by a reporter before this one who saved at a typewriter wearing it.
func max_slots() -> int:
	return MAX_SLOTS + (SATCHEL_SLOTS if has_satchel() else 0)


func has_satchel() -> bool:
	return bool(flags.get("satchel", false)) or satchel_kept()


## A reporter before this one (or this one, at a typewriter) kept the satchel: the compound has it.
func satchel_kept() -> bool:
	return world("satchel_kept")


# ---------------------------------------------------------------- bandages, in packs of three

## Keeps one pack count for every slot of bandages (a night from before packs has none: one each).
func _sync_packs() -> void:
	var n := inventory.count(BANDAGES)
	while packs.size() < n:
		packs.append(1)
	if packs.size() > n:
		packs.resize(n)
	for k in packs.size():
		packs[k] = clampi(int(packs[k]), 1, BANDAGE_PACK)


## Which pack the bandages in inventory slot `slot` are: how many slots of bandages come before it.
func _pack_index(slot: int) -> int:
	var k := 0
	for i in mini(slot, inventory.size()):
		if inventory[i] == BANDAGES:
			k += 1
	return k


## How many bandages the slot holds (0 when it isn't bandages).
func pack_at(slot: int) -> int:
	if slot < 0 or slot >= inventory.size() or inventory[slot] != BANDAGES:
		return 0
	_sync_packs()
	return int(packs[_pack_index(slot)])


func set_pack(slot: int, n: int) -> void:
	if pack_at(slot) > 0:
		packs[_pack_index(slot)] = clampi(n, 1, BANDAGE_PACK)


## Every bandage carried, across all their packs.
func bandages_carried() -> int:
	_sync_packs()
	var n := 0
	for p in packs:
		n += int(p)
	return n


## Room for `n` more bandages: in packs that aren't full, or in free slots.
func bandage_room() -> int:
	_sync_packs()
	var room := (max_slots() - inventory.size()) * BANDAGE_PACK
	for p in packs:
		room += BANDAGE_PACK - int(p)
	return maxi(room, 0)


## Adds `n` bandages: packs that aren't full are topped up first, then new packs of up to three
## take free slots. All or nothing: false (and nothing taken) when there isn't room for them all.
func add_bandages(n: int) -> bool:
	if n <= 0:
		return true
	if bandage_room() < n:
		return false
	for k in packs.size():
		var add := mini(BANDAGE_PACK - int(packs[k]), n)
		packs[k] = int(packs[k]) + add
		n -= add
	while n > 0:
		var take := mini(BANDAGE_PACK, n)
		inventory.append(BANDAGES)
		packs.append(take)
		n -= take
	return true


## Uses one of `id`. For bandages, one roll out of the pack in `slot` (or, with no slot, out of the
## smallest pack, so a slot frees up soonest); the slot empties with its last roll.
func use_one(id: String, slot := -1) -> void:
	if id != BANDAGES:
		remove_item(id, slot)
		return
	_sync_packs()
	if slot < 0 or slot >= inventory.size() or inventory[slot] != BANDAGES:
		slot = -1
		var least := BANDAGE_PACK + 1
		for i in inventory.size():
			if inventory[i] == BANDAGES and pack_at(i) <= least:
				least = pack_at(i)
				slot = i
	if slot < 0:
		return
	var k := _pack_index(slot)
	packs[k] = int(packs[k]) - 1
	if int(packs[k]) <= 0:
		packs.remove_at(k)
		inventory.remove_at(slot)
		_sort_rounds()


## Adds rounds to the slot of rounds, as the originals did: they all lie together and take one
## slot. False when there's no slot of rounds yet and no room to start one.
func add_rounds(n: int) -> bool:
	if not inventory.has(ROUNDS) and inventory.size() >= max_slots():
		return false
	ammo += n
	return true


## Adds shells to the slot of shells, the same way. False when there's no slot of them yet and
## no room to start one.
func add_shells(n: int) -> bool:
	if not inventory.has(SHELLS) and inventory.size() >= max_slots():
		return false
	shells += n
	return true


# ---------------------------------------------------------------- the item box, and swapping

## Everything about an item you carry that has to go with it when it's put down: the item, how
## many for rounds, shells and a pack of bandages, what's loaded in a gun, the uses left for a
## melee weapon. `slot` says which pack of bandages (the first, without it).
func stack_of(id: String, slot := -1) -> Dictionary:
	var st := {"id": id}
	if id == ROUNDS or id == SHELLS:
		st.n = ammo_of(id)
	elif id == BANDAGES:
		var at := slot if slot >= 0 and slot < inventory.size() and inventory[slot] == id else inventory.find(id)
		st.n = maxi(1, pack_at(at))
	elif GUN_HOLDS.has(id):
		st.loaded = int(flags.get(id + "_loaded", 0))
	elif ITEMS.get(id, {}).get("kind", "") in ["melee", "flash"]:
		st.wear = int(wear.get(id, ITEMS[id].get("uses", 0)))
	return st


## The stack of whatever is in inventory slot `slot`.
func stack_at(slot: int) -> Dictionary:
	return stack_of(inventory[slot], slot)


## A stack read back from a save: JSON turns its numbers into floats.
static func _clean_stack(st: Dictionary) -> Dictionary:
	var d := {"id": str(st.get("id", ""))}
	if st.has("n"):
		d.n = int(st.n)
	if st.has("wear"):
		d.wear = int(st.wear)
	if st.has("loaded"):
		d.loaded = int(st.loaded)
	return d


## "Lead Pipe", "Revolver Rounds (12)": a stack's name with its count or uses.
func stack_label(st: Dictionary) -> String:
	var id := str(st.id)
	if st.has("n") and (id != BANDAGES or int(st.n) > 1):   # one roll of bandages is just "Bandages"
		return "%s (%d)" % [item_name(id), int(st.n)]
	if st.has("loaded"):
		return "%s (%d)" % [item_name(id), int(st.loaded)]
	if st.has("wear") and not ITEMS.get(id, {}).get("unbreakable", false):
		return "%s (%d)" % [item_name(id), int(st.wear)]
	return item_name(id)


## Whether picking up `id` (as found lying in the world) needs a free slot you don't have.
## Things that take no slot, or join a slot you already have, always fit.
func fits(id: String) -> bool:
	var kind: String = ITEMS.get(id, {}).get("kind", "")
	if kind in ["part", "ribbon", "pack", "worn"] or HourKeys.KEYS.has(id):
		return true
	if id == BANDAGES:
		return bandage_room() >= 1
	if kind == "ammo":
		return inventory.has(ammo_slot(id)) or inventory.size() < max_slots()
	if kind == "gun" and inventory.has(id):
		return inventory.has(ammo_slot(id)) or inventory.size() < max_slots()
	return inventory.size() < max_slots()


## Whether a stack (from the box or the floor) can be taken right now.
func can_take(st: Dictionary) -> bool:
	var id := str(st.id)
	if id == ROUNDS or id == SHELLS:
		return inventory.has(id) or inventory.size() < max_slots()
	if id == BANDAGES:
		return bandage_room() >= int(st.get("n", 1))
	if GUN_HOLDS.has(id) and inventory.has(id):
		# A second gun: only what's loaded in it is taken, into the bag
		return int(st.get("loaded", 0)) <= 0 or inventory.has(ammo_slot(id)) or inventory.size() < max_slots()
	return fits(id)


## Takes a stack back into your hands, as it was when it was put down: a weapon keeps its uses,
## a gun what's loaded in it, a pack of bandages its rolls. False if there's no room.
func take_stack(st: Dictionary) -> bool:
	var id := str(st.id)
	if not can_take(st):
		return false
	if id == ROUNDS:
		return add_rounds(int(st.get("n", 0)))
	if id == SHELLS:
		return add_shells(int(st.get("n", 0)))
	if id == BANDAGES:
		return add_bandages(int(st.get("n", 1)))
	var kind: String = ITEMS.get(id, {}).get("kind", "")
	if kind == "gun" and inventory.has(id):
		# A second gun of a kind you carry: you keep what was loaded in it
		var n := int(st.get("loaded", 0))
		return n <= 0 or (add_shells(n) if ammo_slot(id) == SHELLS else add_rounds(n))
	if kind == "flash" and not inventory.has(id):
		inventory.append(id)
		wear[id] = int(st.get("wear", ITEMS[id].uses))
		return true
	if kind in ["melee", "gun"] and not inventory.has(id):
		inventory.append(id)
		if kind == "melee":
			wear[id] = int(st.get("wear", ITEMS[id].get("uses", 0)))
		else:
			set_loaded(id, int(st.get("loaded", 0)))
		if equipped == "":
			equipped = id
		return true
	return add_item(id)


## Puts down an item you carry and hands back its stack. If it was the weapon in your hand, the
## next weapon you carry is taken up instead, so you're never left empty-handed by mistake.
## `slot` says which, where there's more than one (packs of bandages).
func give_up(id: String, slot := -1) -> Dictionary:
	var st := stack_of(id, slot)
	var was_equipped := equipped == id
	remove_item(id, slot)
	if was_equipped:
		for other in inventory:
			if ITEMS.get(other, {}).get("kind", "") in ["melee", "gun"]:
				equipped = other
				break
	return st


## Puts an item you carry in the item box. Rounds and shells join any already in there; packs of
## bandages stay packs.
func box_put(id: String, slot := -1) -> void:
	var st := give_up(id, slot)
	if id == ROUNDS or id == SHELLS:
		for b in box:
			if b.id == st.id:
				b.n = int(b.n) + int(st.n)
				log_event("box_put", {"id": id, "n": st.n})
				return
	box.append(st)
	log_event("box_put", {"id": id})


## Takes the `i`th thing out of the item box. False when your hands are full.
func box_take(i: int) -> bool:
	if i < 0 or i >= box.size() or not take_stack(box[i]):
		return false
	log_event("box_take", {"id": box[i].id})
	box.remove_at(i)
	return true


## Leaves an item you carry on the floor at `pos` (a swap). Returns the stack, with its "key".
func drop_item(id: String, pos: Vector3, slot := -1) -> Dictionary:
	var st := give_up(id, slot)
	_drop_n += 1
	st.key = "%d_%d" % [int(night_time * 10.0), _drop_n]
	st.pos = [pos.x, pos.y, pos.z]
	dropped.append(st)
	log_event("left_item", {"id": id})
	return st


## Leaves a stack that came from somewhere else (not the reporter's case) on the floor at `pos`.
func leave_on_floor(st: Dictionary, pos: Vector3) -> Dictionary:
	var d := st.duplicate()
	_drop_n += 1
	d.key = "%d_%d" % [int(night_time * 10.0), _drop_n]
	d.pos = [pos.x, pos.y, pos.z]
	dropped.append(d)
	return d


## Picks up an item a swap left on the floor. False when there's no room.
func take_dropped(key: String) -> bool:
	for i in dropped.size():
		if dropped[i].key == key:
			if not take_stack(dropped[i]):
				return false
			dropped.remove_at(i)
			return true
	return false


## Keeps the slot of rounds in step with how many are carried. A night paused before v0.9.11
## with a full case and rounds has no slot for them: they still fire, and take the first slot
## that empties.
func _sort_rounds() -> void:
	if ammo <= 0:
		inventory.erase(ROUNDS)
	elif not inventory.has(ROUNDS) and inventory.size() < max_slots():
		inventory.append(ROUNDS)
	# Shells the same way. The setters run in any order while a paused night loads, so either
	# slot may be missing for a moment.
	if shells <= 0:
		inventory.erase(SHELLS)
	elif not inventory.has(SHELLS) and inventory.size() < max_slots():
		inventory.append(SHELLS)


## The equipped weapon's name with its state, e.g. "Lead Pipe (4)" or "Revolver: 3 rounds".
func weapon_label() -> String:
	if equipped == "":
		return ""
	if ITEMS[equipped].kind == "gun":
		if debug.infinite_ammo:
			return "%s: unlimited (debug)" % item_name(equipped)
		if unlimited():
			return "%s: never runs dry" % item_name(equipped)
		var in_gun := loaded(equipped)
		var spare := ammo_of(equipped)
		if in_gun == 0 and spare == 0:
			return "%s: empty" % item_name(equipped)
		var text := "%s: %d loaded" % [item_name(equipped), in_gun]
		if spare > 0:
			text += ", %s spare" % ammo_words(ammo_slot(equipped), spare)
		return text
	if ITEMS[equipped].get("unbreakable", false):
		return item_name(equipped)
	return "%s (%d)" % [item_name(equipped), int(wear.get(equipped, 0))]


## How many of the shotgun's two barrels are loaded (it's broken open and loaded after both fire).
func shotgun_loaded() -> int:
	return loaded("shotgun")


func item_name(id: String) -> String:
	if LEADS.has(id):
		return LEADS[id].name
	return ITEMS.get(id, {}).get("name", id)


func lead_text(id: String, key: String) -> String:
	var t: String = LEADS[id][key]
	for f in ["cabinet_code"]:
		if t.contains("{%s}" % f):
			t = t.replace("{%s}" % f, fact(f))
	return t


func is_sent(id: String) -> bool:
	return meta.sent.has(id)


func add_lead(id: String) -> void:
	if leads.has(id) or is_sent(id):
		return
	leads.append(id)
	if LEADS[id].has("reveals"):
		flags["know_" + LEADS[id].reveals] = true
	log_event("lead_found", {"id": id})


## Leads the typewriter can send right now.
func sendable() -> Array:
	return leads.filter(func(id) -> bool: return int(LEADS[id].channel) <= int(meta.channel))


## Sends evidence home. Returns the dispatch as telegram lines. What's sent is permanent. `also` goes
## on the end of it: {"line": what the wire says, "said": the same as the office tells it}.
func send_leads(also := {}) -> Array:
	var ids := sendable()
	if ids.is_empty() and also.is_empty():
		return []
	var lines := []
	for id in ids:
		lines.append(lead_text(id, "words") + " STOP")
		if LEADS[id].has("reveals"):
			var f: String = LEADS[id].reveals
			meta.facts[f] = fact(f)
		meta.sent.append(id)
		leads.erase(id)
	var header := "TO CITY DESK FROM REPORTER %d  %s" % [int(meta.reporter), clock_time()]
	var entry := {"reporter": meta.reporter, "header": header, "lines": lines, "ids": ids.duplicate()}
	if mode == "overturned" and not ids.is_empty():
		_tell_story(entry)
	if not also.is_empty():
		lines.append(str(also.line) + " STOP")
		entry["said"] = [str(also.said)]
	meta.dispatches.append(entry)
	log_event("dispatch", {"ids": ids, "lines": lines})
	save_meta()
	return [header] + lines


## The time inside the compound. It's always 11:52: the Founder stopped every clock at the minute
## his daughter died, and nothing in there runs on from it (docs/story-events.md, "The time").
const COMPOUND_TIME := "11:52 P.M."

func clock_time() -> String:
	return COMPOUND_TIME


## How long something really took, in words, for the ones outside who measure it: the office's
## own clock, or the Observer's tape. Never the time of day in there.
static func minutes_of(seconds: float) -> String:
	var m := int(seconds / 60.0)
	return "less than a minute" if m < 1 else ("a minute" if m == 1 else "%d minutes" % m)


## Every line the office has received, oldest first, for the next reporter to read.
func briefing() -> Array:
	var out := []
	for d in meta.dispatches:
		for line in d.get("lines", [d.get("text", "")] if d.has("text") else []):
			if not out.has(line):
				out.append(line)
	return out


## Whether tonight's reporter has sent anything home: evidence, or copies of what they've read.
func sent_tonight() -> bool:
	return count_events("files_sent") > 0 \
		or (meta.dispatches as Array).any(func(d) -> bool: return int(d.get("reporter", 0)) == int(meta.reporter))


## Whether anyone sent before them got anything home. Never true for the first reporter.
func sent_before_tonight() -> bool:
	if int(meta.reporter) <= 1:
		return false
	if (meta.dispatches as Array).any(func(d) -> bool: return int(d.get("reporter", 0)) < int(meta.reporter)):
		return true
	var tonight := []
	for e in events:
		if e.type == "files_sent":
			tonight.append_array(e.ids)
	return (meta.get("files", []) as Array).any(func(id) -> bool: return not tonight.has(id))


## What the earlier reporters found, as the office tells it to the next one: one plain sentence
## per finding, oldest first ("Before you left"). The telegrams themselves are in briefing().
func briefing_notes() -> Array:
	var out := []
	for d in meta.dispatches:
		var said := []
		if d.has("ids"):
			for id in d.ids:
				if LEADS.has(id):
					said.append(lead_text(id, "said"))
			said.append_array(d.get("said", []))
		else:
			# Sent before the dispatches kept their leads: read each telegram back
			for line in d.get("lines", [d.get("text", "")] if d.has("text") else []):
				said.append(said_for(str(line)))
		for t in said:
			if t != "" and not out.has(t):
				out.append(t)
	return out


## The plain sentence for one telegram line ("... STOP"). A line from no lead we know is put in
## sentence case without its STOP.
static func said_for(line: String) -> String:
	var tele := line.trim_suffix(" STOP").strip_edges()
	if tele == "":
		return ""
	for id in LEADS:
		var words: String = LEADS[id].words
		var said: String = LEADS[id].said
		var cut := words.find("{")
		if cut < 0:
			if tele == words:
				return said
			continue
		# A line with a fact in it ({cabinet_code}): the fact is whatever stands in its place
		var key := words.substr(cut + 1, words.find("}") - cut - 1)
		var before := words.substr(0, cut)
		var after := words.substr(words.find("}") + 1)
		if tele.begins_with(before) and tele.ends_with(after) and tele.length() > before.length() + after.length():
			var value := tele.substr(before.length(), tele.length() - before.length() - after.length())
			return said.replace("{%s}" % key, value)
	var plain := tele.to_lower()
	return plain.left(1).to_upper() + plain.substr(1) + "."


# ---------------------------------------------------------------- the end of a night

## Closes the night: the reporter is gone. Unsent leads are lost. Returns the summary
## the post-mortem shows.
# ---------------------------------------------------------------- June Hadley's counter

## How much of June Hadley is left, 0 to 3 (Jaime, 12 Dec: it starts at 2). A reporter who says her
## name gives her one back; a reporter who reaches the lab and doesn't costs her one. At 0 she has
## joined the choir for good. Kept with the compound's memory (meta.story.june).
const JUNE_START := 2
const JUNE_MOST := 3

func june() -> int:
	var m: Variant = meta.get("story")
	return clampi(int(m.get("june", JUNE_START)) if m is Dictionary else JUNE_START, 0, JUNE_MOST)


func set_june(n: int) -> void:
	if not (meta.get("story") is Dictionary):
		meta["story"] = {}
	meta.story["june"] = clampi(n, 0, JUNE_MOST)


## Her name, said out loud. Once a night.
func june_named() -> void:
	if flags.get("june_named", false) or june() <= 0:
		return
	flags["june_named"] = true
	set_june(june() + 1)
	remember("june_named_before")


const JUNE_ROOMS := ["Lab Corridor", "Trial Ward", "Monitor Room", "Staff Lounge", "Cold Storage"]

## The night is over: did this reporter go right past her?
func _settle_june(rooms: Array) -> void:
	if flags.get("june_named", false) or june() <= 0 or not rooms.any(func(r) -> bool: return r in JUNE_ROOMS):
		return
	set_june(june() - 1)
	if june() == 0:
		meta.world["june_sings"] = true


func end_night(cause: String) -> Dictionary:
	log_event("missing", {"cause": cause})
	var rooms := []
	for e in events:
		if e.type == "room" and not rooms.has(e.room):
			rooms.append(e.room)
	_settle_june(rooms)
	var sent_ids := []
	for e in events:
		if e.type == "dispatch":
			sent_ids.append_array(e.ids)
	var summary := {
		"reporter": meta.reporter,
		"name": reporter_name(),
		"night_seed": night_seed,
		"time": night_time,
		"rooms": rooms,
		"found": count_events("lead_found"),
		"sent": sent_ids.map(func(id) -> String: return item_name(id)),
		"lost": leads.map(func(id) -> String: return item_name(id)),
		"sent_ids": sent_ids.duplicate(),   # the post-mortem says what each one showed
		"lost_ids": leads.duplicate(),
		"carried": carried_names(),
		"hits": count_events("hurt"),
		"shoves": count_events("shove"),
		"opened": events.filter(func(e) -> bool: return e.type == "opened").map(func(e) -> String: return e.what),
		"cause": cause,
	}
	meta.history.append(summary)
	# A reporter who doesn't make it out is the one in Cold Storage tomorrow, in their coat, with
	# everything they had on them (Jaime, 12 Dec: "Everything they carried").
	if cause.begins_with("caught in "):
		meta["last_carried"] = {"reporter": int(meta.reporter), "stacks": range(inventory.size()).map(func(i: int) -> Dictionary: return stack_at(i)),
			"leads": leads.duplicate()}
	else:
		meta.erase("last_carried")
	leads.clear()
	save_meta()
	clear_save()
	return summary


## The tonic: the reporter is whole again, and nameless for good. Returns the name they gave up.
func drink_tonic() -> String:
	var n := int(meta.reporter)
	var was := reporter_name(n)
	if not meta.has("nameless") or not (meta.nameless is Array):
		meta.nameless = []
	if not (meta.nameless as Array).has(n):
		meta.nameless.append(n)
	remove_item("tonic")
	log_event("tonic", {"name": was})
	save_meta()
	return was


## Whether the last reporter went missing with something on them, still waiting in Cold Storage.
func last_carried_waiting() -> bool:
	var lc: Dictionary = meta.get("last_carried", {})
	return int(lc.get("reporter", 0)) == int(meta.reporter) - 1 and not flags.get("took_last_carried", false) \
		and not ((lc.get("stacks", []) as Array).is_empty() and (lc.get("leads", []) as Array).is_empty())


## The turned reporter is put down: everything they carried comes back. Evidence they never sent
## (and that hasn't gone home since) joins tonight's; things go in the case while there's room.
## Returns {"name", "got": names taken, "left": stacks with no room, for the floor beside them}.
func recover_last_carried() -> Dictionary:
	var out := {"name": reporter_name(int(meta.reporter) - 1), "got": [], "left": []}
	if not last_carried_waiting():
		return out
	flags["took_last_carried"] = true
	var lc: Dictionary = meta.last_carried
	for id in lc.get("leads", []):
		var lid := str(id)
		if LEADS.has(lid) and not leads.has(lid) and not is_sent(lid):
			add_lead(lid)
			out.got.append(item_name(lid))
	for raw in lc.get("stacks", []):
		var st := _clean_stack(raw)
		if not ITEMS.has(str(st.id)) and str(st.id) != ROUNDS and str(st.id) != SHELLS:
			continue
		if take_stack(st):
			out.got.append(stack_label(st))
		else:
			out.left.append(st)
	log_event("recovered", {"from": int(meta.reporter) - 1, "got": out.got.size(), "left": out.left.size()})
	return out


## What the reporter has on them, by name: the inventory and the key ring, with a count where
## there's more than one (the post-mortem's list, X02). Leads not yet sent are listed apart.
func carried_names() -> Array:
	var counts := {}
	var order := []
	var all: Array = []
	all.append_array(inventory)
	all.append_array(key_ring)
	all.append_array(ITEMS.keys().filter(func(id) -> bool: return ITEMS[id].get("kind", "") == "worn" and worn(id)))
	for id in all:
		var nm := item_name(str(id))
		if not counts.has(nm):
			order.append(nm)
			counts[nm] = 0
		counts[nm] += 1
	return order.map(func(nm) -> String: return nm if counts[nm] == 1 else "%s (%d)" % [nm, counts[nm]])


# ---------------------------------------------------------------- pausing a night

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


## The game modes that Modern saving goes with. Long Night and Unbroken are one reporter, once, with
## a Suspend of their own; Hardcore's typewriters cost a ribbon, which an autosave would give away.
const AUTOSAVE_MODES := ["story", "randomizer", "overturned"]

## Whether tonight saves itself as it goes (Modern). Off, only a typewriter does (Classic).
func autosaves() -> bool:
	return bool(settings.autosave) and mode in AUTOSAVE_MODES and last_edition == ""


## The autosave this night was last written by, or was picked up from: {"why", "room", "hunt",
## "queue"} (scripts/autosave.gd). Empty when it was a typewriter, or nothing has saved it.
var saved_as := {}


func clear_save() -> void:
	if last_edition == "" and has_save():
		SAFE.remove(SAVE_PATH)


## Pauses the night so you can stop and pick it up later. It never protects you from death.
## `auto` is set by an autosave, in Modern: what it was for, and what the night was in the middle of.
func save_game(pos: Vector3, yaw: float, hp: int, auto := {}) -> bool:
	if last_edition != "":
		return false
	health = hp
	# What a typewriter does for the reporters to come, only a typewriter does, in both modes
	if auto.is_empty():
		_keep_for_the_next()
	var data := {
		"version": VERSION,
		"format": SAVE_FORMAT,
		"auto": auto,
		"pos": [pos.x, pos.y, pos.z],
		"yaw": yaw,
		"health": hp,
		"inventory": inventory.duplicate(),
		"key_ring": key_ring.duplicate(),
		"equipped": equipped,
		"wear": wear.duplicate(),
		"ammo": ammo,
		"shells": shells,
		"packs": packs.duplicate(),
		"inv_format": INV_FORMAT,
		"ribbons": ribbons,
		"box": box.duplicate(true),
		"dropped": dropped.duplicate(true),
		"mode": mode,
		"profile": profile,
		"flags": flags.duplicate(),
		"night_seed": night_seed,
		"leads": leads.duplicate(),
		"night_facts": night_facts.duplicate(),
		"night_time": night_time,
		"run_file": run_file,
		"saved_at": Time.get_datetime_string_from_system(),
	}
	# No backup copy of a paused night: once it has ended, nothing can bring it back
	# (the log goes on the end, already written out: it's most of the file, and by the end of a long
	# night writing all of it again on every save would be a hitch)
	if not SAFE.write(SAVE_PATH, JSON.stringify(data).trim_suffix("}") + ",\"log\":[" + _log_text() + "]}"):
		return false
	saved_as = auto
	return true


## Tonight's log as JSON. It only ever grows, so each event is put into words once.
var _log_said := ""
var _log_of: Array = []    # the log it is, and how many of its events are in it
var _log_n := 0

func _log_text() -> String:
	if not is_same(_log_of, events) or _log_n > events.size():
		_log_of = events
		_log_said = ""
		_log_n = 0
	if _log_n < events.size():
		var more := JSON.stringify(events.slice(_log_n)).trim_prefix("[").trim_suffix("]")
		_log_said += ("," if _log_said != "" else "") + more
		_log_n = events.size()
	return _log_said


## Paused at a typewriter wearing an hour key or the satchel, every later reporter has it too.
func _keep_for_the_next() -> void:
	if HourKeys.KEEP_BETWEEN_REPORTERS:
		for k in HourKeys.KEYS:
			if has_item(k) and not world("kept_" + k):
				remember("kept_" + k)
	# The satchel too: saved at a typewriter wearing it, it stays with every later reporter
	if flags.get("satchel", false) and not satchel_kept():
		remember("satchel_kept")


func load_game() -> bool:
	if not has_save():
		return false
	var data = SAFE.read(SAVE_PATH)
	if typeof(data) != TYPE_DICTIONARY or not data.has("night_seed"):
		return false  # saves from before v0.4 can't be resumed
	if int(data.get("format", 1)) > SAVE_FORMAT:
		return false  # paused in a newer build: left as it is
	var m := str(data.get("mode", "story"))
	var prof := str(data.get("profile", "main"))
	if m != mode or prof != profile:
		mode = m if m in MODES else "story"
		profile = prof
		load_meta()
	ribbons = int(data.get("ribbons", 0))
	inventory.assign(data.get("inventory", []))
	key_ring.assign(data.get("key_ring", []))
	equipped = str(data.get("equipped", ""))
	wear = data.get("wear", {})
	for k in wear:
		wear[k] = int(wear[k])
	# The flags first: they say how many slots there are tonight (the satchel), which the rounds
	# and shells need to know when they're set
	flags = data.get("flags", {})
	packs = []
	for p in data.get("packs", []):
		packs.append(int(p))
	_sync_packs()
	ammo = int(data.get("ammo", 0))
	shells = int(data.get("shells", 0))
	if int(data.get("inv_format", 1)) < 2:
		_migrate_guns()
	box = []
	for st in data.get("box", []):
		if typeof(st) == TYPE_DICTIONARY:
			box.append(_clean_stack(st))
	dropped = []
	for st in data.get("dropped", []):
		if typeof(st) == TYPE_DICTIONARY and st.has("pos"):
			var d := _clean_stack(st)
			var p: Array = st.pos
			d.pos = [float(p[0]), float(p[1]), float(p[2])]
			d.key = str(st.get("key", ""))
			dropped.append(d)
	health = int(data.get("health", MAX_HEALTH))
	spawn = {"pos": data.get("pos", [0, 0, 0]), "yaw": float(data.get("yaw", 0.0))}
	night_seed = int(data.night_seed)
	# (one sent home since is at the office, whatever the save says)
	leads.assign((data.get("leads", []) as Array).filter(func(id) -> bool: return not is_sent(str(id))))
	night_facts = data.get("night_facts", {})
	events = data.get("log", [])
	night_time = float(data.get("night_time", 0.0))
	run_file = str(data.get("run_file", ""))
	saved_as = data.auto if data.get("auto") is Dictionary else {}
	_log_text()   # now, behind the card, and not at the first door
	_streams = {}
	if mode in SUSPEND_MODES:
		clear_save()   # a suspended night is picked up once
	return true


## A night paused before v0.9.31 counted the rounds and shells in a gun with the spare ones. The
## guns hold their own now: the shotgun keeps its loaded barrels, the revolver is loaded from the
## rounds as far as it holds. Nothing is lost or gained.
func _migrate_guns() -> void:
	if inventory.has("shotgun"):
		var n := mini(int(flags.get("shotgun_loaded", mini(2, shells))), shells)
		set_loaded("shotgun", n)
		shells -= n
	else:
		flags.erase("shotgun_loaded")
	if inventory.has("revolver"):
		var n := mini(gun_holds("revolver"), ammo)
		set_loaded("revolver", n)
		ammo -= n


## A grace moment: for `seconds` nobody starts a blow, and a blow already on its way doesn't land.
## main.gd gives one on coming through a door and after any line that stops the reporter.
func hold_attacks(seconds: float) -> void:
	attack_hold = maxf(attack_hold, seconds)


func attacks_held() -> bool:
	return attack_hold > 0.0

extends RefCounted
## Who is speaking: the name shown over a spoken line (hud.gd show_message, say).
##
## A line is spoken when it holds something between quote marks. Whoever shows one says whose it
## is: a resident (the node itself), "reporter" for the player's own words, or a speaker of
## data/story/lines.json ("editor", "gatekeeper", ...). Everything without quote marks is the
## narration, which has no name and is drawn in its own color.
##
## Nobody is named before the player could know the name: until then they go by what the reporter
## can see. A name is learned when it's heard or read (learn), and the compound remembers it: the
## office has the notes.

const YOU := "You: "     # starts a talk line that the reporter says (story_events.gd chat, main.gd TALK)

## Written, not said: named without quote marks.
const WRITTEN := ["telex", "nell"]

## Conversations held in a menu: its title names who is talking.
const TITLES := {"Father Silas Ashgrove": "founder", "Subject 13": "june", "Drawer 12": "tom"}

## speaker -> name, or [what you'd call them, name, the words that give the name away]
const NAMES := {
	"editor": "Frank Dunleavy", "nell": "Nell Garrow's letter", "telex": "The Courier, by wire", "radio": "The car radio",
	"gatekeeper": "Man at the gate",
	"member": "Member", "member_calm": "Member", "member_uneasy": "Member",
	"ames": ["Man in a robe", "Brother Ames", ["Brother Ames"]],
	"benefactor": "Man with a gold pin", "nurse": "Nurse", "kell": ["Nurse", "Sister Kell", ["Sister Kell", "Bernadette Kell"]],
	"worshipper": "Woman at prayer", "choir": "The choir",
	"observer": ["Man at the monitors", "The Observer", ["the Observer", "The Observer", "Now I only watch"]],
	"ashgrove_speakers": ["Voice on the speakers", "Father Ashgrove", []],
	"founder": ["Old man at the desk", "Father Ashgrove", []],
	"stringer": "The Stringer",
	"june": ["Woman in the bed", "June Hadley", ["June Hadley."]],
	"former": "Someone in a wet coat", "shepherd": "Woman with the lantern",
}


## Whether something in `text` is said out loud.
static func spoken(text: String) -> bool:
	return text.contains("\"")


## The name to show for `who`: a resident, or a speaker's key. "" when there's nobody to name.
static func name_of(who: Variant) -> String:
	if who is Node:
		return _of_resident(who)
	var key := str(who) if who != null else ""
	match key:
		"":
			return ""
		"reporter":
			var n := GameState.reporter_name()
			# One who drank the tonic gave their name for it, and is only a number now
			return n if n != "" else "Reporter %d" % int(GameState.meta.get("reporter", 1))
	var entry: Variant = NAMES.get(key, "")
	if entry is Array:
		return str(entry[1] if known(key) else entry[0])
	return str(entry)


## The line table's name for a resident (see story_events.gd speaker_of, which this follows).
static func key_of(r: Node) -> String:
	match str(r.get("resident_id")):
		"hall": return "ames"
		"kell": return "kell"
	return "former" if str(r.get("kind")) == "reporter" else str(r.get("kind"))


static func _of_resident(r: Node) -> String:
	var key := key_of(r)
	if key == "benefactor":
		return "Woman with a gold pin" if bool(r.get("she")) else "Man with a gold pin"
	var n := name_of(key)
	return n if n != "" else "Member"


## Whether the player has learned the name of `key`.
static func known(key: String) -> bool:
	if key in ["founder", "ashgrove_speakers"]:
		return bool(GameState.flags.get("met_founder", false)) or GameState.world("knows_founder")
	return GameState.world("knows_" + key)


## Hears (or reads) `text`: whoever it names is known by name from now on.
static func learn(text: String) -> void:
	for key in NAMES:
		var entry: Variant = NAMES[key]
		if not entry is Array or GameState.world("knows_" + key):
			continue
		for words in entry[2]:
			if text.contains(words):
				GameState.remember("knows_" + key)
				break

extends RefCounted
## Hand-combining, on the item screen: pick an item, choose Combine, then pick what to put it
## with. Most things still sort themselves out when you pick them up (rounds go with the other
## rounds, parts go on the revolver, ribbons go with the others); these are the things that are
## only half of something until you put them together yourself.
##
## Rounds put with the revolver load it: nothing is used up, the revolver is readied.
##
## A recipe joins two items. `makes` is what you get, in the first item's slot; without
## `makes`, the second item is changed and the first is used up (tape wound round a weapon).
## "*melee" stands for any weapon that wears out.

const TAPE_SWINGS := 4

const RECIPES := [
	{
		"a": "bandages", "b": "iodine", "makes": "field_dressing",
		"say": "You soak the gauze in iodine and fold it into a pad. A proper dressing now.",
	},
	{
		"a": "friction_tape", "b": "*melee",
		"say": "You wind the tape tight round the grip of the {name}. It'll take {n} more swings.",
	},
]


## The recipe for these two items, either way round, or {} if they don't go together.
static func recipe(a: String, b: String) -> Dictionary:
	for r in RECIPES:
		if _fits(r.a, a) and _fits(r.b, b):
			return r
		if _fits(r.a, b) and _fits(r.b, a):
			return r
	return {}


static func _fits(want: String, id: String) -> bool:
	if want == "*melee":
		var it: Dictionary = GameState.ITEMS.get(id, {})
		return it.get("kind", "") == "melee"
	return want == id


## Puts the items in slots `i` and `j` together. Returns what happened:
## {"ok": bool, "text": what to say, "slot": where the result is}.
static func combine(i: int, j: int) -> Dictionary:
	var inv: Array[String] = GameState.inventory
	if i == j or i < 0 or j < 0 or i >= inv.size() or j >= inv.size():
		return {"ok": false, "text": "Pick something else to put it with.", "slot": i}
	var a: String = inv[i]
	var b: String = inv[j]
	# Rounds with the revolver: loaded and readied, and both keep their slots
	var kinds := [str(GameState.ITEMS.get(a, {}).get("kind", "")), str(GameState.ITEMS.get(b, {}).get("kind", ""))]
	if kinds.has("ammo") and kinds.has("gun"):
		var gun_id := a if kinds[0] == "gun" else b
		var ammo_id := b if gun_id == a else a
		if GameState.ammo_slot(gun_id) != GameState.ammo_slot(ammo_id):
			return {"ok": false, "text": "Those don't fit the %s." % GameState.item_name(gun_id).to_lower(), "slot": i}
		GameState.log_event("combine", {"a": a, "b": b, "loaded": GameState.ammo_of(gun_id)})
		return {"ok": true, "text": load_gun(ammo_id), "slot": i if kinds[0] == "gun" else j}
	var r := recipe(a, b)
	if r.is_empty():
		return {"ok": false, "text": "The %s and the %s don't go together." % [GameState.item_name(a), GameState.item_name(b)], "slot": i}
	if r.has("makes"):
		# What's made takes the first item's slot; the other slot empties
		var made: String = r.makes
		inv[i] = made
		inv.remove_at(j)
		var at := i if j > i else i - 1
		GameState.log_event("combine", {"a": a, "b": b, "makes": made})
		return {"ok": true, "text": str(r.say), "slot": at}
	# Tape on a weapon: the weapon keeps its slot and lasts longer; the tape is used up
	var weapon := a if _fits("*melee", a) else b
	var tape := b if weapon == a else a
	var item: Dictionary = GameState.ITEMS[weapon]
	if item.get("unbreakable", false):
		return {"ok": false, "text": "The %s will never break. It doesn't need the tape." % GameState.item_name(weapon), "slot": i}
	var most := int(item.uses) + TAPE_SWINGS
	var left := int(GameState.wear.get(weapon, 0))
	if left >= most:
		return {"ok": false, "text": "The %s's grip is taped as well as it can be." % GameState.item_name(weapon), "slot": i}
	var added := mini(TAPE_SWINGS, most - left)
	GameState.wear[weapon] = left + added
	var keep := i if weapon == a else j
	var gone := j if weapon == a else i
	inv.remove_at(gone)
	GameState.log_event("combine", {"a": tape, "b": weapon, "swings": added})
	var text := str(r.say).replace("{name}", GameState.item_name(weapon)).replace("{n}", str(added))
	return {"ok": true, "text": text, "slot": keep if gone > keep else keep - 1}


## Loads the gun that takes `ammo` (rounds, unless shells are named) from what's carried, and
## readies it. Returns what to say. A gun fires as long as there's something in its slot, so this
## never uses anything up.
static func load_gun(ammo := "rounds") -> String:
	var slot := GameState.ammo_slot(ammo)
	var n: int = GameState.ammo_of(ammo)
	var gun := ""
	for id in GameState.inventory:
		if GameState.ITEMS.get(id, {}).get("kind", "") == "gun" and GameState.ammo_slot(id) == slot:
			gun = id
	if gun == "" and slot == GameState.SHELLS:
		return "%s for a shotgun, and you don't have one. Keep them: they're no use until you do." % ("One shell" if n == 1 else "%d shells" % n)
	if gun == "":
		return "%s for a revolver, and you don't have one. Keep them: they're no use until you do." % ("One round" if n == 1 else "%d rounds" % n)
	GameState.equipped = gun
	if gun == "shotgun":
		GameState.flags["shotgun_loaded"] = 2 if GameState.debug.infinite_ammo else mini(2, GameState.shells)
		Sfx.play("item", -6.0)
		return "You break the shotgun open, push two shells in and snap it shut. Ready: %s. Hold [{aim}] to raise it." % GameState.weapon_label()
	Sfx.play("item", -6.0)
	return "You thumb the rounds into the %s and snap it shut. Ready: %s. Hold [{aim}] to raise it." % [GameState.item_name(gun).to_lower(), GameState.weapon_label()]

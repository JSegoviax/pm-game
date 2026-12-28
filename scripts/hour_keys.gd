extends RefCounted
## The hour keys: the Quiet Hour's own locks, in the spirit of the suit keys of the old survival
## horror games. Each key opens a handful of doors spread across regions, so finding one sends the
## reporter back through places already walked. You always meet a key's lock before its key.
##
## Data only. The region generator (regions.gd) reads this to put each key in a room tagged for it
## and to put its lock on the doors named here; the map reads the lock's "key" and "flag" as it does
## for every other door. Keys are kept between reporters once sent home from a typewriter.
##
## found_in: the region whose random rooms can hold the key, on an item spot whose suffix is "key".
## opens: doors by what they join (story room, region or "region:tag" for a random room tonight).
## needs: hour keys that must open first, so every night can be finished in order.

## Play-test switch: true keeps an hour key for every later reporter once one carries it to a
## typewriter (Dead Cells' runes); false makes each reporter find the keys again every night.
const KEEP_BETWEEN_REPORTERS := true

const KEYS := {
	"key_vespers": {
		"hour": "Vespers", "found_in": "residence", "needs": [],
		"opens": [
			{"id": "vespers_grounds", "what": "Welcome Hall to the Grounds (the benefactors' entrance)", "flag": "door_vespers_grounds"},
			{"id": "vespers_works", "what": "Grounds to the bottling works, by the Loading Dock", "flag": "door_vespers_works"},
			{"id": "vespers_gatehouse", "what": "Grounds: the Gatehouse's inner gate, a way back to the house", "flag": "door_vespers_gatehouse"},
		],
	},
	"key_compline": {
		"hour": "Compline", "found_in": "grounds", "needs": ["key_vespers"],
		"opens": [
			{"id": "compline_records", "what": "Records Room back door, into the Residence's back rooms", "flag": "door_compline_records"},
			{"id": "compline_lab", "what": "Lab Corridor service door, out to the Grounds", "flag": "door_compline_lab"},
			{"id": "compline_infirmary", "what": "Infirmary side door, the short way down to the Lab", "flag": "door_compline_infirmary"},
		],
	},
	"key_matins": {
		"hour": "Matins", "found_in": "lab", "needs": ["key_compline"],
		"opens": [
			{"id": "matins_bell", "what": "Bell Tower Foot down into the Crypt", "flag": "door_matins_bell"},
			{"id": "matins_cold", "what": "Cold Storage's back door, into the Crypt's tunnels", "flag": "door_matins_cold"},
			{"id": "matins_ossuary", "what": "Ossuary side passage, a shortcut back up", "flag": "door_matins_ossuary"},
		],
	},
	"key_lauds": {
		"hour": "Lauds", "found_in": "crypt", "needs": ["key_matins"],
		"opens": [
			{"id": "lauds_tower", "what": "The bell tower stair to the top, the last secret way", "flag": "door_lauds_tower"},
			{"id": "lauds_chapel", "what": "Chapel's sealed door, up from the Crypt", "flag": "door_lauds_chapel"},
			{"id": "lauds_sanctum", "what": "Sanctum's back door, and the Founder's Stair up to the Chapel", "flag": "door_lauds_sanctum"},
			{"id": "lauds_belfry", "what": "The Belfry, up from the Chapel", "flag": "door_lauds_belfry"},
		],
	},
}


## The lock dictionary a door takes (main.gd's _door lock), for one door of one key.
static func lock_for(key_id: String, door_id: String) -> Dictionary:
	var k: Dictionary = KEYS[key_id]
	for d in k.opens:
		if d.id == door_id:
			return {"key": key_id, "flag": d.flag, "label": "%s door" % k.hour,
				"text": "Locked. The plate above the handle is engraved with one word: %s." % k.hour.to_upper()}
	return {}

extends Node
## How hard the reporter is being hunted right now, as one number: GameState.chase, 0 to 1.
## Owned by main.gd. It only reads the night; it never changes it. The music listens to it.
##
##   0     calm, or in a safe room (nothing gets in there)
##   0.15  the Keeper is on his way, far off
##   0.25  the Keeper is waiting outside the safe room you're in
##   0.3   one of the Kept is after you in this room
##   0.35  the Keeper is close: you can hear the keys
##   0.5   the Keeper is in the room, down on one knee
##   0.6   a Tireless is after you in this room
##   1.0   the Keeper is in the room with you, or the Stringer (bath_hall.gd)

var main: Node



func _physics_process(_delta: float) -> void:
	GameState.chase = level()


func level() -> float:
	if main == null or not main._started or main._dead:
		return 0.0
	var room: String = main._room
	var k = main.keeper
	if main.is_safe_room(room):
		return 0.25 if k and k.where == k.Where.WAITING else 0.0
	var out := 0.0
	if k and is_instance_valid(k):
		out = k.pressure()
	var box: AABB = main._bounds.get(room, AABB())
	for r in main.residents:
		if not is_instance_valid(r) or r == k or not r.is_hostile():
			continue
		if not box.has_point(r.global_position + Vector3(0, 0.5, 0)):
			continue
		if r.kind == "stringer":
			return 1.0   # shut in with him
		out = maxf(out, 0.6 if r.kind == "tireless" else 0.3)
	return out

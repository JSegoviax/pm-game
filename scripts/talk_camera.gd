extends Node
## The camera of a conversation. A room's own camera stands back to show the room, which leaves two
## people talking a few pixels high, and nobody's face. So while the game is held for a line that
## someone says, the picture cuts in close: over the listener's shoulder onto whoever is talking,
## and back to the room when the talk is over. One side of the two of them is picked at the start
## and kept, so nobody jumps from left to right.
##
## A shot is only taken from a place that's clear: inside the room, not in the furniture, with
## nothing solid between it and the face. With no such place the room's camera stays.

const FOV := 40.0
const NEAR_ENOUGH := 2.6      # a room camera this close already shows the face
const TURNS := [0.55, 0.8, 0.35, 1.1, 1.4, 1.8]   # how far round from the listener, in radians
const FAR := [1.55, 1.25, 1.9]                    # metres from the face
const FAR_LOW := [2.1, 1.8, 2.5]                  # and with a panel under it
const CLEAR := 0.16           # room for the lens
const WAIT := 3               # frames with nobody talking before the room's camera is back

var main: Node3D
var cam: Camera3D
var fill: OmniLight3D         # a little light on the face, from beside the lens
var on := false
var side := 0.0               # which side of the two this talk is seen from (0: not picked yet)
var _quiet := 0
var _knees := false           # on their knees when it was taken
var _low := false
var _pair := []               # who the shot is of, and who they're talking to


func _init() -> void:
	name = "TalkCamera"
	process_mode = Node.PROCESS_MODE_ALWAYS


## Cuts to `who` saying something to `to`. `low` leaves the bottom of the picture for a panel
## (Father Ashgrove's conversation is held in a menu).
func show_talk(who: Node3D, to: Node3D, low := false) -> void:
	_quiet = 0
	if on and _pair == [who, to] and _knees == (who.get("praying") == true):
		return
	_knees = who.get("praying") == true
	_low = low
	var head := _head(who)
	var room_cam: Camera3D = null
	if main._current_zone >= 0 and main._current_zone < main.zones.size():
		room_cam = main.zones[main._current_zone].camera
	if room_cam == null or (not low and not who.has_method("face_shot") and room_cam.global_position.distance_to(head) < NEAR_ENOUGH):
		_room_shot(who)
		return
	if who.has_method("face_shot"):
		var from: Vector3 = who.face_shot(to)   # someone lying down: from over the bed
		if from != Vector3.INF:
			_cut(from, head, room_cam, low)
			_pair = [who, to]
			return
	var way := (_head(to) - head) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.1 else -who.global_basis.z
	if who.get("praying") == true:
		way = -who.global_basis.z   # they don't turn round: from in front of them, then
	# From the side the room's camera is on, seen from the two of them
	var first := side
	if first == 0.0:
		first = signf(way.cross((room_cam.global_position - head) * Vector3(1, 0, 1)).y)
		first = first if first != 0.0 else 1.0
	elif not _pair.is_empty() and _pair[0] != who:
		first = -side   # the other way round, it's the same side of the room
	for s: float in [first, -first]:
		for turn: float in TURNS:
			for far: float in FAR_LOW if low else FAR:
				var at := head + way.rotated(Vector3.UP, turn * s) * far + Vector3(0, 0.06, 0)
				if _clear(at, head, [who, to]):
					_cut(at, head, room_cam, low)
					if side == 0.0:
						side = s
					_pair = [who, to]
					return
	_room_shot(who)


## No close shot of `who`: the room's camera, rather than leave the picture on the other one's face.
func _room_shot(who: Node3D) -> void:
	if on and not _pair.is_empty() and _pair[0] != who:
		on = false
		fill.visible = false
		_pair = []
		if cam.current:
			main._update_camera(true)


## The talk goes on without a face to show (what somebody does, not what they say): the shot stays.
func hold() -> void:
	_quiet = 0


func let_go() -> void:
	if on:
		on = false
		fill.visible = false
		if cam.current:
			main._update_camera(true)
	side = 0.0
	_pair = []


func _process(_delta: float) -> void:
	if not on:
		return
	if not _pair.is_empty() and is_instance_valid(_pair[0]) and _knees != (_pair[0].get("praying") == true):
		show_talk(_pair[0], _pair[1], _low)   # they've got up
	_quiet += 1
	if _quiet > WAIT and not (main.hud.talking or main.hud._choice_active):
		let_go()


func _head(who: Node3D) -> Vector3:
	var body: Variant = who.get("_body")
	if body is Node3D and body.has_method("head_point"):
		return body.head_point()
	return who.global_position + Vector3(0, 1.55, 0)


func _cut(at: Vector3, head: Vector3, room_cam: Camera3D, low: bool) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.near = 0.08
		main.add_child(cam)
		fill = OmniLight3D.new()
		fill.omni_range = 3.2
		fill.light_energy = 0.55
		fill.light_specular = 0.0
		fill.shadow_enabled = false
		cam.add_child(fill)
	cam.fov = FOV
	cam.global_position = at
	# The face a little above the middle: the line is at the bottom. Over a panel, right at the top
	cam.look_at(head + Vector3(0, -0.20 * at.distance_to(head) if low else -0.16, 0), Vector3.UP)
	cam.cull_mask = room_cam.cull_mask
	fill.light_cull_mask = room_cam.cull_mask
	fill.light_color = Color(1.0, 0.90, 0.76)
	fill.position = Vector3(-0.5 * side if side != 0.0 else -0.5, 0.35, 0.0)
	fill.light_energy = 0.55 if not low else 0.25   # his beard is white, and he has a candle
	fill.visible = true
	cam.make_current()
	on = true


## Whether a camera can stand at `at` and see `head`.
func _clear(at: Vector3, head: Vector3, people: Array) -> bool:
	var b: AABB = main._bounds.get(main._room, AABB())
	if b.size.x <= 0.0 or not Rect2(b.position.x, b.position.z, b.size.x, b.size.z).grow(-0.3).has_point(Vector2(at.x, at.z)):
		return false
	var space := main.get_world_3d().direct_space_state
	var skip: Array[RID] = []
	for p in people:
		if p is CollisionObject3D:
			skip.append((p as CollisionObject3D).get_rid())
	var ray := PhysicsRayQueryParameters3D.create(at, head)
	ray.exclude = skip
	if not space.intersect_ray(ray).is_empty():
		return false
	var ball := SphereShape3D.new()
	ball.radius = CLEAR
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.exclude = skip
	return space.intersect_shape(q, 1).is_empty()

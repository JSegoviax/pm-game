extends RefCounted
## What people do, when a line says they do it. Half of what the residents have to say is what you
## see ("He writes something in the ledger without looking at the page."), and with the camera in
## close for a talk (talk_camera.gd) it has to be there to be seen. This gives each of them the
## things the lines speak of (give), and does what a line says as it comes up (act).
##
## A new talk line that says someone does something wants a row in ACTS, or words that fit what
## they already do: tests/test_voices.gd lists the ones with neither.

const D := preload("res://scripts/dressing.gd")

## [words of the line, what to do]. The first that fits is done.
##   play: a clip played once {clip, options for character_model.gd play()}
##   look: where the eyes go: up, floor, clock, away (over your shoulder), notebook, wall (the way
##         they were facing when you came in), voice (up at the speakers), nowhere
##   does: something of its own (see _own)
const ACTS := [
	["without looking at the page", {"play": ["book_write", {"parts": "arms"}]}],
	["straightens the pen", {"play": ["book_write", {"parts": "right", "from": 0.0, "to": 0.9, "out": 0.4}], "look": "floor"}],
	["straightens a pen", {"play": ["book_write", {"parts": "right", "from": 0.0, "to": 0.9, "out": 0.4}], "look": "floor"}],
	["turns a page in the ledger", {"play": ["page_turn", {"parts": "right"}], "look": "floor"}],
	["turns a page of the hymnal", {"play": ["page_turn", {"parts": "left", "mirror": true}]}],
	["press card in the hymnal", {}],
	["turns the hymnal", {"play": ["offer", {"parts": "right", "speed": 1.2}]}],
	["checks the clock", {"look": "clock", "does": "nod"}],
	["doesn't look at the clock", {}],
	["glances up at the speaker", {"look": "voice"}],
	["points at the speakers", {"play": ["point_up", {"parts": "right", "to": 1.4, "out": 0.5}]}],
	["points at the ceiling, then the floor", {"play": ["point_up", {"parts": "right"}]}],
	["licks something green", {"does": "green"}],
	["something green at the corner", {"does": "green"}],
	["tilts {his} head", {"look": "voice"}],
	["hands stay folded", {"does": "fold"}],
	["watches your notebook", {"look": "notebook"}],
	["goes back to looking at nothing", {"look": "nowhere"}],
	["looks through you", {"look": "away"}],
	["counts them off on fingers", {"play": ["page_turn", {"parts": "right", "speed": 0.8}]}],
	["raking the same patch", {"does": "rake"}],
	["checks a chart", {"play": ["page_turn", {"parts": "left", "mirror": true}], "look": "floor"}],
	["looks at the cold room door", {"look": "away"}],
	["holds out a hand", {"play": ["offer", {"parts": "left", "mirror": true}]}],
	["syringe", {"play": ["page_turn", {"parts": "left", "mirror": true, "speed": 0.8}], "look": "floor"}],
	["pulls on one glove", {"play": ["page_turn", {"parts": "left", "mirror": true, "speed": 0.7}], "look": "floor"}],
	["counts something under", {"does": "mutter"}],
	["whispering a count", {"does": "mutter"}],
	["lips keep moving", {"does": "mutter"}],
	["gone back to counting", {"does": "mutter"}],
	["ends in Amen", {"does": "mutter"}],
	["standing now", {"does": "stand"}],
	["gold pin", {"play": ["pin_touch", {"parts": "right"}]}],
	["turns back to the portrait", {"look": "wall"}],
	["looks up at the portrait", {"look": "wall"}],
	["eyes shut", {"does": "shut"}],
	["sings a little louder", {}],
	["doesn't look up from the screens", {"look": "wall"}],
	["You're on that screen", {"look": "wall", "play": ["point_up", {"parts": "right", "to": 1.4, "out": 0.5, "speed": 1.2}]}],
]


## What `r` does as `line` comes up on the screen.
static func act(r: Node3D, line: String) -> void:
	var body: Node3D = r.get("_body")
	if body == null or not body.has_method("play") or not r.state in [r.State.IDLE, r.State.TALKING]:
		return
	for row: Array in ACTS:
		if not line.contains(r.words(row[0])):
			continue
		var what: Dictionary = row[1]
		if what.has("play"):
			var opts: Dictionary = (what.play[1] as Dictionary).duplicate()
			opts.merge({"fade": 0.25, "out": 0.35})
			if r._things.has("rake") and opts.get("parts", "") in ["right", "arms"]:
				opts.merge({"parts": "left", "mirror": true}, true)   # the right one has the rake
			body.play(what.play[0], opts)
		if what.has("look"):
			r.glance(_place(r, what.look), 2.6)
		if what.has("does"):
			_own(r, body, what.does)
		return


static func _own(r: Node3D, body: Node3D, what: String) -> void:
	match what:
		"nod": body.nod(1)
		"green": body.face.stain([Vector2i(27, 30), Vector2i(27, 31), Vector2i(28, 31)], Color(0.22, 0.62, 0.20))
		"fold": r.pose_for("idle_fold", 4.0)
		"rake": r.rake_on()
		"mutter": body.speak("\"One, two, three, four, five, six, seven, eight, nine, ten, eleven.\"")
		"stand": r.stand_up()
		"shut":
			body.face.closed = true
			body.face.stain([Vector2i(27, 18), Vector2i(27, 19), Vector2i(27, 20), Vector2i(28, 22), Vector2i(36, 18), Vector2i(36, 20), Vector2i(36, 21), Vector2i(35, 23)], Color(0.22, 0.62, 0.20))


static func _place(r: Node3D, what: String) -> Vector3:
	var head: Vector3 = r._body.head_point()
	var you: Vector3 = r._eyes_on()
	var fwd: Vector3 = -r.global_basis.z
	match what:
		"floor": return head + fwd * 0.45 + Vector3(0, -0.6, 0)
		"up", "voice": return head + fwd.rotated(Vector3.UP, 0.7) * 2.0 + Vector3(0, 1.5, 0)
		"notebook": return you + Vector3(0, -0.55, 0)
		"away": return head + (you - head).normalized().rotated(Vector3.UP, 0.35) * 6.0 + Vector3(0, -0.3, 0)
		"wall": return head + Vector3(-sin(r.home_yaw), 0.35, -cos(r.home_yaw)) * 3.0
		"clock":
			var best := head + fwd.rotated(Vector3.UP, -0.8) * 3.0 + Vector3(0, 0.8, 0)
			var best_d := 14.0
			for c: Node3D in r.get_tree().get_nodes_in_group("wall_clock"):
				if c.global_position.distance_to(head) < best_d and r.bounds.grow(0.3).has_point(c.global_position):
					best_d = c.global_position.distance_to(head)
					best = c.global_position
			return best
	return head + fwd * 3.0 + Vector3(0, -0.4, 0)


# ---------------------------------------------------------------- what they carry

static func _part(size: Vector3, at: Vector3, color: Color, turn := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = D.flat(color)
	m.position = at
	m.rotation = turn
	return m


## A thing in a hand. The hand's own axes: fingers down -y, its back outward (+x right, -x left);
## held palm up in front, the left palm's +x is up.
static func thing(what: String) -> Node3D:
	var n := Node3D.new()
	n.name = what.capitalize()
	match what:
		"ledger":
			n.position = Vector3(0.035, -0.10, 0.0)
			n.add_child(_part(Vector3(0.016, 0.23, 0.34), Vector3(-0.008, 0, 0), Color(0.24, 0.10, 0.08)))
			for s in [-1.0, 1.0]:
				n.add_child(_part(Vector3(0.022, 0.21, 0.155), Vector3(0.010, 0, s * 0.080), Color(0.84, 0.79, 0.66), Vector3(0, s * -0.10, 0)))
				for i in 5:
					n.add_child(_part(Vector3(0.002, 0.006, 0.12), Vector3(0.0235, 0.075 - i * 0.034, s * 0.082), Color(0.36, 0.32, 0.34), Vector3(0, s * -0.10, 0)))
		"paper":
			n.position = Vector3(0.03, -0.12, 0.02)
			for s in [-1.0, 1.0]:
				n.add_child(_part(Vector3(0.006, 0.30, 0.20), Vector3(0.004, 0, s * 0.098), Color(0.78, 0.75, 0.66), Vector3(0, s * -0.12, 0)))
				for i in 6:
					n.add_child(_part(Vector3(0.002, 0.018 if i == 0 else 0.007, 0.15), Vector3(0.012, 0.115 - i * 0.042, s * 0.10), Color(0.20, 0.19, 0.20), Vector3(0, s * -0.12, 0)))
		"pen":
			n.position = Vector3(-0.015, -0.085, -0.02)
			n.rotation = Vector3(0.5, 0, 0.25)
			n.add_child(_part(Vector3(0.011, 0.13, 0.011), Vector3.ZERO, Color(0.10, 0.09, 0.10)))
			n.add_child(_part(Vector3(0.007, 0.022, 0.007), Vector3(0, -0.075, 0), Color(0.80, 0.68, 0.36)))
		"rake":
			n.position = Vector3(-0.02, -0.065, 0.0)
			n.add_child(_part(Vector3(0.028, 0.028, 1.34), Vector3(0, 0, 0.38), Color(0.42, 0.31, 0.19)))
			n.add_child(_part(Vector3(0.36, 0.03, 0.03), Vector3(0, 0, 1.02), Color(0.24, 0.22, 0.21)))
			for i in 7:
				n.add_child(_part(Vector3(0.014, 0.075, 0.014), Vector3(-0.165 + i * 0.055, 0.045, 1.02), Color(0.24, 0.22, 0.21)))
		"candle":
			n.add_child(_part(Vector3(0.026, 0.17, 0.026), Vector3.ZERO, Color(0.88, 0.84, 0.74)))
			n.add_child(_part(Vector3(0.006, 0.02, 0.006), Vector3(0, 0.095, 0), Color(0.12, 0.10, 0.09)))
	return _one(n)


## The parts of a thing as one mesh that casts no shadow. It moves with the hand, and anything that
## moves and casts one makes every light in the room draw its shadows again, each frame.
static func _one(n: Node3D) -> Node3D:
	var v := PackedVector3Array()
	var norm := PackedVector3Array()
	var tint := PackedColorArray()
	var idx := PackedInt32Array()
	for m: MeshInstance3D in n.get_children():
		var a := m.mesh.surface_get_arrays(0)
		var base := v.size()
		v.append_array(m.transform * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		for d: Vector3 in a[Mesh.ARRAY_NORMAL]:
			norm.append(m.transform.basis * d)
			tint.append((m.material_override as StandardMaterial3D).albedo_color)
		for i: int in a[Mesh.ARRAY_INDEX]:
			idx.append(base + i)
		n.remove_child(m)
		m.free()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = norm
	arrays[Mesh.ARRAY_COLOR] = tint
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var one := MeshInstance3D.new()
	one.mesh = mesh
	one.material_override = D._plain_mat()
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(one)
	return n

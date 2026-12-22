extends SceneTree
## The second pass over how people move (v0.9.46): bodies fall the way what struck them sends them,
## feet stay where they're put, heads and guns turn to what they're on, both hands hold what takes
## two, being hurt shows, the Tireless goes on all fours, and nobody turns to stone while a line is
## on the screen.
##   godot --headless --path . -s tests/test_movement.gd

const MODEL := preload("res://scripts/character_model.gd")

var fails := 0
var gs: Node


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _kept(id: String, script := "resident", kind := "member") -> CharacterBody3D:
	var r: CharacterBody3D = load("res://scripts/%s.gd" % script).new()
	r.kind = kind
	r.resident_id = id
	r.lines = PackedStringArray()
	r.talk_lines = PackedStringArray()
	r.threshold = 99
	root.add_child(r)
	r.bounds = AABB(Vector3(-50, -2, -50), Vector3(100, 6, 100))
	return r


func _initialize() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.reset_all()
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	cs.shape = box
	cs.position.y = -0.5
	floor_body.add_child(cs)
	root.add_child(floor_body)
	var prey := CharacterBody3D.new()
	root.add_child(prey)
	prey.position = Vector3(0, 0, -9)

	await _falls(prey)
	await _in_one_piece()
	await _feet()
	await _eyes()
	await _reporter()
	await _tireless(prey)
	await _keeper_arm()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


# --- how a body goes down

func _falls(prey: CharacterBody3D) -> void:
	var ways := {}
	var r := _kept("fall_a")
	r.target = prey
	await frames(3)
	var body: Node3D = r.get_node("Model")
	var worst_under := INF
	var worst_jump := 0.0
	var rose_where := 0.0
	for shot in [["shotgun", Vector3(0, 0, -1.5)], ["letter_opener", Vector3(0, 0, -1.0)], ["revolver", Vector3(0, 0, -3.0)], ["revolver", Vector3(0, 0, -3.0)], ["pipe", Vector3(0, 0, 1.0)]]:
		r.start_hostile()
		r.down_time = 2.0
		r.hp = 1
		r.struck_by = shot[0]
		var from: Vector3 = r.to_global(shot[1])
		r.damage(9, from)
		var way: String = r._fall_way
		ways["%s %s" % [shot[0], "behind" if shot[1].z > 0 else "front"]] = way
		var hip_was: Vector3 = body.hips.global_position
		for n in 120:
			if r._fall <= 0.0:
				break
			await frames(1)
			worst_jump = maxf(worst_jump, body.hips.global_position.distance_to(hip_was))
			hip_was = body.hips.global_position
			for joint: Node3D in [body.hips, body.head_node, body.shin_l, body.shin_r, body.foot_l, body.foot_r, body.hand_l, body.hand_r, body.fore_l, body.fore_r]:
				worst_under = minf(worst_under, joint.global_position.y)
		check(r.is_down() and r.lying() > 0.9 and body.posed_aabb().end.y < 0.75, "%s from %s: down (%s), and flat (%.2f m high)" % [shot[0], "behind" if shot[1].z > 0 else "in front", way, body.posed_aabb().end.y])
		var lay: Vector3 = body.hips.global_position
		await frames(3)
		check(Vector2(body.hips.global_position.x - lay.x, body.hips.global_position.z - lay.z).length() < 0.12, "%s: it stays where it landed" % way)
		for i in 400:
			await frames(1)
			if r.state not in [r.State.DOWN, r.State.RISING]:
				break
		rose_where = maxf(rose_where, Vector2(r.global_position.x - lay.x, r.global_position.z - lay.z).length())
		check(r.state == r.State.STALKING and not body._posed, "%s: and up again" % way)
		await frames(40)
	check(ways["shotgun front"] == "blown", "the shotgun takes them off their feet")
	check(ways["letter_opener front"] == "kneel", "a blade brings them to their knees")
	check(ways["pipe behind"] == "kneel", "struck from behind, they go forward")
	check(ways["revolver front"] in ["back", "spin"], "a round puts them down backwards (%s)" % ways["revolver front"])
	check(worst_under > 0.0, "on the way down nothing goes through the floor (lowest %.3f m)" % worst_under)
	check(worst_jump < 0.25, "and nothing jumps (%.2f m in the worst frame)" % worst_jump)
	check(rose_where < 1.0, "they get up from where they lay (%.2f m)" % rose_where)
	# With a wall behind them they don't fall through it
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(6, 3, 0.2)
	ws.shape = wb
	wall.add_child(ws)
	root.add_child(wall)
	wall.global_position = r.global_position + r.global_basis.z * 0.9 + Vector3(0, 1.5, 0)
	wall.rotation.y = r.rotation.y
	await frames(3)
	r.hp = 1
	r.struck_by = "shotgun"
	r.damage(9, r.to_global(Vector3(0, 0, -1.5)))
	check(r._fall_way == "kneel", "with their back to a wall they go down in front of it (%s)" % r._fall_way)
	wall.queue_free()
	r.queue_free()


# --- nothing comes off a body

const CREATURE := preload("res://scripts/creature_model.gd")
const LOOSE := 0.10      # how much further from its neighbour a part may get as the body bends

## Every separate part of a body (a shoe, a robe's lining, a button) and the other parts it touches
## when it stands: for each of those the corners nearest it, [[corner, its nearest there, how far], ...].
func _touching(pts: PackedVector3Array) -> Array:
	var root_of := range(pts.size())
	var find := func(i: int) -> int:
		while root_of[i] != i:
			root_of[i] = root_of[root_of[i]]
			i = root_of[i]
		return i
	var at := {}
	for i in pts.size():
		var key := Vector3i((pts[i] * 20000.0).round())
		if at.has(key):
			root_of[find.call(i)] = find.call(at[key])
		else:
			at[key] = i
	for t in range(0, pts.size() - 2, 3):   # the three corners of a triangle belong together
		root_of[find.call(t + 1)] = find.call(t)
		root_of[find.call(t + 2)] = find.call(t)
	var parts := {}
	for i: int in at.values():
		var r: int = find.call(i)
		if not parts.has(r):
			parts[r] = []
		parts[r].append(i)
	var out := []
	for r: int in parts:
		var beside := []
		for other: int in parts:
			if other == r:
				continue
			var pairs := []
			for i: int in parts[r]:
				var best := INF
				var who := -1
				for j: int in parts[other]:
					var d := pts[i].distance_squared_to(pts[j])
					if d < best:
						best = d
						who = j
				pairs.append([i, who, sqrt(best)])
			pairs.sort_custom(func(a, b): return a[2] < b[2])
			if pairs[0][2] < 0.09:
				beside.append(pairs.slice(0, maxi(1, pairs.size() / 2)))
		if not beside.is_empty():
			out.append(beside)
	return out


## The most any part has come away: how far it is, further than when it stood, from whichever of
## the parts it touched it is still nearest to (a shoe leaves the other shoe, but not its own leg).
func _come_away(pts: PackedVector3Array, parts: Array) -> float:
	var worst := 0.0
	for beside: Array in parts:
		var least := INF
		for pairs: Array in beside:
			var sum := 0.0
			for p: Array in pairs:
				sum += maxf(0.0, pts[p[0]].distance_to(pts[p[1]]) - float(p[2]))
			least = minf(least, sum / pairs.size())
		worst = maxf(worst, least)
	return worst


func _in_one_piece() -> void:
	var falls: Dictionary = load("res://scripts/resident.gd").FALLS
	for kind: String in MODEL.KINDS + ["keeper"]:
		var m: Node3D = (CREATURE if kind == "keeper" else MODEL).new()
		root.add_child(m)
		if kind == "keeper":
			m.build_keeper()
		elif kind == "reporter":
			m.build_reporter(8)
		else:
			m.build_kind(kind, "a", kind in ["nurse", "worshipper"])
		var parts := _touching(m.posed_points())
		var worst := 0.0
		var when := ""
		var feet := 0.0
		var hands := 0.0
		for way: String in ["back", "spin", "kneel", "blown"]:
			m.start_fall(falls[way][0], falls[way][1])
			for u in [0.3, 0.5, 0.7, 0.85, 1.0]:
				m.fall_at(u)
				var off := _come_away(m.posed_points(), parts)
				if off > worst:
					worst = off
					when = "%s, %d%% down" % [way, int(u * 100)]
			feet = maxf(feet, maxf(m.foot_l.global_position.y, m.foot_r.global_position.y) / m._h)
			hands = maxf(hands, maxf(m.hand_l.global_position.y, m.hand_r.global_position.y) / m._h)
		for style in ["push", "pike", "kneel"]:
			for t in [0.0, 0.3, 0.6]:
				m._lie = {}
				m.floor_pose(t, style)
				if t == 0.0:
					feet = maxf(feet, maxf(m.foot_l.global_position.y, m.foot_r.global_position.y) / m._h)
				var off := _come_away(m.posed_points(), parts)
				if off > worst:
					worst = off
					when = "%s, %d%% up" % [style, int(t * 100)]
		check(worst < LOOSE, "%s: nothing comes off as they fall, lie and get up (%.2f m at most, %s)" % [kind, worst, when])
		check(feet < 0.32 and hands < 0.40, "%s: and no foot or hand is left in the air (%.2f, %.2f m)" % [kind, feet, hands])
		m.queue_free()
		await frames(1)


# --- feet that stay where they're put

func _feet() -> void:
	var cart := Node3D.new()
	root.add_child(cart)
	var m: Node3D = MODEL.new()
	m.build_reporter(4)
	m.idle_life = true
	cart.add_child(m)
	for i in 40:
		m.animate(0.0, false, false, 1.0 / 60.0)
	# Turning on the spot: a foot is on the floor or on its way to a new place, never skating
	var slid := 0.0
	var steps := 0
	var last: Array = [m.foot_l.global_position, m.foot_r.global_position]
	var up := [false, false]
	for i in 120:
		cart.rotation.y += 2.6 / 60.0
		m.animate(0.0, false, false, 1.0 / 60.0)
		var feet: Array = [m.foot_l.global_position, m.foot_r.global_position]
		for s in 2:
			var stepping: bool = float(m._foot_step[s]) >= 0.0
			if stepping and not up[s]:
				steps += 1
			if not stepping and not up[s]:
				slid += Vector2(feet[s].x - last[s].x, feet[s].z - last[s].z).length()
			up[s] = stepping
		last = feet
	check(steps >= 6, "turning on the spot, the feet step round (%d steps in five radians)" % steps)
	check(slid < 0.12, "and don't skate (%.2f m)" % slid)
	# Shoved: the feet come after the body
	for i in 60:
		m.animate(0.0, false, false, 1.0 / 60.0)
	steps = 0
	up = [false, false]
	for i in 60:
		if i < 24:
			cart.position.x += 1.8 / 60.0
		m.animate(0.0, false, false, 1.0 / 60.0)
		for s in 2:
			var stepping: bool = float(m._foot_step[s]) >= 0.0
			if stepping and not up[s]:
				steps += 1
			up[s] = stepping
	var under: Vector3 = (m.foot_l.global_position + m.foot_r.global_position) * 0.5 - cart.global_position
	check(steps >= 2 and Vector2(under.x, under.z).length() < 0.2, "shoved aside, they step to keep up (%d steps, %.2f m off at the end)" % [steps, Vector2(under.x, under.z).length()])
	# A blow bends the trunk and it comes back
	m.flinch(cart.global_position + Vector3(0, 0, -1), 2.0)
	var most := 0.0
	var before: Quaternion = m.chest.global_basis.get_rotation_quaternion()
	for i in 90:
		m.animate(0.0, false, false, 1.0 / 60.0)
		most = maxf(most, before.angle_to(m.chest.global_basis.get_rotation_quaternion()))
	check(most > 0.35 and before.angle_to(m.chest.global_basis.get_rotation_quaternion()) < 0.12, "a blow bends the trunk (%.2f rad) and it springs back" % most)
	cart.queue_free()


# --- eyes on what matters

func _eyes() -> void:
	var cart := Node3D.new()
	root.add_child(cart)
	var m: Node3D = MODEL.new()
	m.build_reporter(4)
	m.idle_life = true
	cart.add_child(m)
	for at: Vector3 in [Vector3(-3, 1.4, -2), Vector3(3, 1.4, -2), Vector3(0.4, 0.2, -1.5)]:
		m.look_at_point = at
		for i in 90:
			m.animate(0.0, false, false, 1.0 / 60.0)
		var to: Vector3 = (at - m.head_node.global_position).normalized()
		var off: float = (-m.head_node.global_basis.z).angle_to(to)
		check(off < 0.45, "the head turns to it (%.2f rad off, at %s)" % [off, at])
	m.look_at_point = Vector3(0, 1.4, 4)
	for i in 90:
		m.animate(0.0, false, false, 1.0 / 60.0)
	check((-m.head_node.global_basis.z).z < 0.0, "but not right round behind")
	cart.queue_free()


# --- the reporter

func _reporter() -> void:
	gs.meta.reporter = 4
	gs.equipped = ""
	var p: CharacterBody3D = load("res://scripts/player.gd").new()
	root.add_child(p)
	await frames(5)
	var b: Node3D = p.get_node("Model")
	for w: String in p.ARMS:
		var at: Vector3 = p.ARMS[w].get("raised", p.ARMS[w].get("second", Vector3.INF))
		if at == Vector3.INF:
			continue
		gs.equipped = w
		Input.action_press("aim")
		await frames(45)
		var palm: Vector3 = b.hand_l.global_transform * Vector3(0, -0.055, 0)
		var place: Vector3 = b.held_item().global_transform * at
		check(palm.distance_to(place) < 0.09, "%s: the left hand is on it too (%.2f m)" % [w, palm.distance_to(place)])
		Input.action_release("aim")
		await frames(10)
	# Raised means raised: every weapon's business end is above the waist and the head is on the mark
	for w: String in p.ARMS:
		gs.equipped = w
		Input.action_press("aim")
		await frames(45)
		var hand: float = b.hand_r.global_position.y
		check(hand > 0.9, "%s: raised, the hand is up (%.2f m)" % [w, hand])
		Input.action_release("aim")
		await frames(10)
	# The gun goes to what it's on: a body on the floor, someone standing
	gs.equipped = "revolver"
	Input.action_press("aim")
	var pitch := []
	for at: Vector3 in [Vector3(0, 1.2, -2.2), Vector3(0, 0.15, -1.6)]:
		p.mark_point = p.to_global(at)
		await frames(45)
		var gun: Transform3D = b.held_item().global_transform
		pitch.append(((gun * Vector3(0.2, 0.016, -0.008)) - (gun * Vector3(-0.05, 0.016, -0.008))).normalized().y)
	p.mark_point = Vector3.INF
	Input.action_release("aim")
	check(pitch[1] < pitch[0] - 0.3, "the gun comes down onto a body on the floor (%.2f, %.2f standing)" % [pitch[1], pitch[0]])
	gs.equipped = ""
	await frames(30)
	# Hurt: they stand and walk differently, no slower
	var idle_fine: String = b.gait.idle
	p.health = 1
	await frames(20)
	check(b.gait.idle != idle_fine and float(b.gait.get("limp", 0.0)) > 0.0, "in Danger they stand bent over it, and limp")
	Input.action_press("move_forward")
	await frames(40)
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	Input.action_release("move_forward")
	check(absf(v - p.WALK_SPEED) < 0.05, "and get about as fast as ever (%.2f m/s)" % v)
	p.health = 5
	await frames(20)
	check(b.gait.idle == idle_fine and float(b.gait.get("limp", 0.0)) == 0.0, "healed, they straighten up")
	# Two swings running are two different swings
	gs.equipped = "pipe"
	await frames(5)
	p.attack_motion(false)
	await frames(2)
	var one: String = b.playing()
	await frames(50)
	p.attack_motion(false)
	await frames(2)
	check(one != "" and b.playing() != "" and b.playing() != one, "the next swing isn't the last one again (%s, %s)" % [one, b.playing()])
	# Off before the swing has played out: the legs walk, not slide
	Input.action_press("move_forward")
	await frames(12)
	check(b.playing() == "", "walking off ends the swing")
	Input.action_release("move_forward")
	gs.equipped = ""
	await frames(30)
	# Something on the floor is picked up off the floor
	p.reach_for(p.global_position + Vector3(0, 0.02, -0.8))
	var low := INF
	for i in 60:
		await frames(1)
		low = minf(low, minf(b.hand_l.global_position.y, b.hand_r.global_position.y))
	check(low < 0.55, "for something on the floor they get down to it (a hand %.2f m up)" % low)
	await frames(60)
	# A hand to the door before the light's gone
	var reach := -INF
	p.try_door(0.2)
	for i in 14:
		await frames(1)
		reach = maxf(reach, maxf(-p.to_local(b.hand_l.global_position).z, -p.to_local(b.hand_r.global_position).z))
	check(reach > 0.42, "a hand goes out to a door before the screen is dark (%.2f m ahead)" % reach)
	p.settle()
	check(b.playing() == "", "and it's done with on the other side")
	await frames(20)
	# While the game waits on a line the body goes on breathing, and stays where it is
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var chest: Vector3 = b.chest.global_position
	var stood := p.global_position
	var moved := 0.0
	for i in 60:
		p.live_on(1.0 / 60.0)
		moved = maxf(moved, chest.distance_to(b.chest.global_position))
	check(moved > 0.001 and p.global_position == stood, "held for a line on the screen, they breathe where they stand (%.1f mm)" % (moved * 1000.0))
	p.queue_free()


# --- the Tireless

func _tireless(prey: CharacterBody3D) -> void:
	var t := _kept("beast", "tireless", "tireless")
	await frames(30)
	var m: Node3D = t.get_node("Model")
	var hand := minf(m.hand_l.global_position.y, m.hand_r.global_position.y)
	check(m.hips.global_position.y < 1.0 and hand < 0.35 and m.head_node.global_position.y < 1.1, "it stands on all fours (hips %.2f m, a hand %.2f m up)" % [m.hips.global_position.y, hand])
	prey.position = Vector3(0, 0, -6)
	t.target = prey
	t.start_hostile()
	var seen := {}
	for i in 400:
		await frames(1)
		seen[m.playing()] = true
		if t.state == t.State.STALKING and t.global_position.distance_to(prey.position) < 1.0:
			prey.position = t.global_position + Vector3(0, 0, -6)
	check(seen.has("beast_bow"), "it drops flat before it leaps")
	check(seen.has("beast_run"), "stretches out in the leap")
	check(seen.has("beast_shake") or seen.has("zombie_scratch"), "and shakes itself after a miss, or slashes (%s)" % str(seen.keys()))
	t.down_time = 0.6
	t.hp = 1
	t.damage(9, t.to_global(Vector3(0, 0, -1)))
	await frames(60)
	check(t.is_down() and m.posed_aabb().end.y < 0.8 and m.posed_aabb().position.y > -0.05, "put down, it's on the floor (%.2f to %.2f m)" % [m.posed_aabb().position.y, m.posed_aabb().end.y])
	for i in 300:
		await frames(1)
		if t.state not in [t.State.DOWN, t.State.RISING]:
			break
	await frames(30)
	check(t.is_hostile() and m.head_node.global_position.y < 1.2, "and it's up again on all fours, never on two legs (head %.2f m up)" % m.head_node.global_position.y)
	t.queue_free()


# --- the Keeper

func _keeper_arm() -> void:
	var m: Node3D = load("res://scripts/creature_model.gd").new()
	root.add_child(m)
	m.build_keeper()
	m.idle_fps = 30.0
	for i in 30:
		m.lumber(0.0, false, 1.0 / 60.0)
	var rest: float = m.hand_r.global_position.y
	m.bring_down(0.7)
	var high := -INF
	var low := INF
	for i in 60:
		m.lumber(0.0, false, 1.0 / 60.0)
		high = maxf(high, m.hand_r.global_position.y)
		if i > 38:
			low = minf(low, m.hand_r.global_position.y)
	check(high > m.head_node.global_position.y, "the ring of keys goes up over his head (%.2f m)" % high)
	check(low < rest, "and comes all the way down (%.2f m)" % low)
	for i in 120:
		m.lumber(0.0, false, 1.0 / 60.0)
	check(m.playing() == "" and absf(m.hand_r.global_position.y - rest) < 0.15, "and he carries it in front of him again (%.2f m, %.2f before)" % [m.hand_r.global_position.y, rest])
	m.queue_free()

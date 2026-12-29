extends Node
## The longer beats of the scripted events: the parts that move people and props, cut the
## camera or draw on the screen. An event in data/story/events.json runs one with a step
## {"do": "beat", "name": "tray"}, which calls beat_tray() here. The runner checks the name exists.
##
## The demo slice's events (story spec, package 4) live here: R01 the watch and the red lamp,
## R02 the member with the tray, R03 the count, R04 the residents looking at the floor, R06 the
## member waiting outside the Records Room, R07 Sister Kell resetting the hymn board, R08 the
## last reporter's coat, and R10 the Tireless at the gate (and, in the demo, what comes after).
##
## The spec's rules for every beat: the stick is taken for 3 seconds at most, a camera cut lasts
## 6 at most, nothing deals damage, every scare is heard first, and a walk-out leaves nothing
## stuck. Lines come from the line table (story.line), never from here.

const MODEL := preload("res://scripts/character_model.gd")
const CREATURE := preload("res://scripts/creature_model.gd")
const D := preload("res://scripts/dressing.gd")
const UI := preload("res://scripts/ui_skin.gd")

## Where the chained gate is, and how close counts as reaching it (R10).
const GATE_REACH_Z := -4.3
const BEYOND_GATE := Vector3(0.2, -2.4, -8.0)

var main: Node3D
var story: Node
var _cut_cam: Camera3D
var _cut_timer: SceneTreeTimer
var _gate_near := false
var _well_near := false
## How close to the wellhead's water counts as leaning over it (L08).
const WELL_REACH := 1.7
var _beast: Node3D            # R10's Tireless beyond the bars, while it plays
var _watch: Control           # R01's wristwatch, while it shows
var coat: Node3D              # R08: the last reporter's coat, from reporter two on
var demo_played := false


func _process(_delta: float) -> void:
	if _beast != null and is_instance_valid(_beast):
		_beast.get_child(0).animate(0.0, false, false, _delta)
	if main == null or not bool(main.get("_started")) or main.player == null:
		return
	# R10 hangs on reaching the chained gate from above
	if str(main.get("_room")) == "Basement Stairs":
		var p: Vector3 = main.player.global_position - main.STAIRS
		var near := p.z < GATE_REACH_Z and p.y < -1.5
		if near and not _gate_near:
			story.trigger("moment", {"room": "Basement Stairs", "name": "gate_reached"})
		_gate_near = near
	else:
		_gate_near = false
	# L08 hangs on leaning over the wellhead in the Crypt
	var well := wellhead_near()
	if well != null and not _well_near:
		story.trigger("moment", {"room": str(main.get("_room")), "name": "wellhead_reached"})
	_well_near = well != null


## The wellhead's water, if the reporter is at its rim; else null.
func wellhead_near() -> Node3D:
	for w in get_tree().get_nodes_in_group("wellhead"):
		var d: Vector3 = (w as Node3D).global_position - main.player.global_position
		if absf(d.y) < 2.0 and Vector2(d.x, d.z).length() < WELL_REACH:
			return w
	return null


# ---------------------------------------------------------------- helpers

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _line(key: String, ctx := {}) -> String:
	return story.line(key, ctx) if story else ""


## The residents whose room is `room`, still alive and standing.
func residents_in(room: String) -> Array:
	if not main._bounds.has(room):
		return []
	var b: AABB = main._bounds[room]
	return main.residents.filter(func(r) -> bool:
		return is_instance_valid(r) and not r.is_dead() and b.has_point(r.global_position + Vector3(0, 0.5, 0)))


## A calm resident of `kind` in `room`: standing, not hostile, not held by another event.
func calm(kind: String, room: String) -> Node:
	for r in residents_in(room):
		if r.kind == kind and r.state == r.State.IDLE and not r.is_hostile() and not r.story_held() and not r.provoked and not r.get("occupied"):
			return r
	return null


func resident_by_id(id: String) -> Node:
	for r in main.residents:
		if is_instance_valid(r) and r.resident_id == id:
			return r
	return null


## Every visual of `n` onto the shared layer, so whichever room it's moved to can see it.
static func _share_layers(n: Node) -> void:
	for v in n.find_children("*", "VisualInstance3D", true, false):
		(v as VisualInstance3D).layers = 1


## A camera cut: `at` looking at `look`, for `seconds` (6 at most), then back to the room's camera.
## Returns at once; `await cut_done()` waits for it to end.
func cut(at: Vector3, look: Vector3, seconds: float, fov := 48.0) -> void:
	seconds = minf(seconds, story.MAX_CUT)
	if _cut_cam == null:
		_cut_cam = Camera3D.new()
		_cut_cam.name = "StoryCut"
		main.add_child(_cut_cam)
	_cut_cam.fov = fov
	_cut_cam.global_position = at
	_cut_cam.look_at(look, Vector3.UP)
	_cut_cam.cull_mask = 0xFFFFF
	if main._current_zone >= 0 and main._current_zone < main.zones.size():
		_cut_cam.cull_mask = (main.zones[main._current_zone].camera as Camera3D).cull_mask
	_cut_cam.make_current()
	GameState.log_event("story_cut", {"seconds": seconds})
	if _cut_timer != null and _cut_timer.timeout.is_connected(end_cut):
		_cut_timer.timeout.disconnect(end_cut)   # one shot straight after another: the last one's end is not this one's
	_cut_timer = get_tree().create_timer(seconds, false)
	_cut_timer.timeout.connect(end_cut)


## Waits until the camera cut playing now has ended.
func cut_done() -> void:
	while _cut_timer != null and _cut_timer.time_left > 0.0 and is_inside_tree():
		await get_tree().process_frame


func end_cut() -> void:
	if _cut_cam != null and _cut_cam.current:
		main._update_camera(true)


func cutting() -> bool:
	return _cut_cam != null and _cut_cam.current


## Takes the stick for `seconds` (3 at most) without waiting.
func hold_player(seconds: float) -> void:
	if main.player == null:
		return
	main.player.frozen = true
	get_tree().create_timer(minf(seconds, story.MAX_HOLD), false).timeout.connect(func() -> void:
		if is_instance_valid(main) and main.player and not main._busy:
			main.player.frozen = false)


## Walks resident `r` to `to` at a walking pace, legs moving. Returns the walk's tween.
func walk(r: Node3D, to: Vector3, speed := 0.9) -> Tween:
	var from := r.global_position
	to.y = from.y
	var d := Vector2(to.x - from.x, to.z - from.z)
	r.rotation.y = atan2(-d.x, -d.y)
	r.strolling = true
	r.stroll_speed = speed
	var t := r.create_tween()
	t.tween_property(r, "global_position", to, maxf(0.05, d.length() / speed))
	t.finished.connect(func() -> void:
		if is_instance_valid(r):
			r.strolling = false)
	return t


## A tray of cups, carried in front at the chest (R02, R06).
static func tray(parent: Node3D) -> Node3D:
	var t := Node3D.new()
	t.name = "Tray"
	parent.add_child(t)
	t.position = Vector3(0, 1.02, -0.42)
	D.box(t, Vector3(0.44, 0.025, 0.30), Vector3.ZERO, D.mat("wood"))
	for i in 3:
		var x := -0.13 + i * 0.13
		D.cyl(t, 0.035, 0.07, Vector3(x, 0.05, -0.03 + (i % 2) * 0.07), D.flat(Color(0.90, 0.88, 0.82)), 6)
		D.cyl(t, 0.028, 0.005, Vector3(x, 0.083, -0.03 + (i % 2) * 0.07), D.flat(MODEL.TONIC.darkened(0.15)), 6)
	return t


# ---------------------------------------------------------------- R01 the threshold

## The wristwatch on the HUD reads 11:51, ticks to 11:52 and stops. The lamp over the front door
## behind turns red. No words: it states the premise.
func beat_watch(_s: Dictionary, _ctx: Dictionary) -> void:
	if GameState.last_edition != "":
		return
	_watch = _Watch.new()
	_watch.name = "StoryWatch"
	main.hud.add_child(_watch)
	_watch.anchor_left = 1.0
	_watch.anchor_right = 1.0
	_watch.offset_left = -58
	_watch.offset_right = -10
	_watch.offset_top = 20
	_watch.offset_bottom = 78
	_watch.modulate.a = 0.0
	var t := _watch.create_tween()
	t.tween_property(_watch, "modulate:a", 1.0, 0.5)
	await _wait(0.8)
	for i in 3:
		_watch.second += 1
		_watch.queue_redraw()
		Sfx.play("tick", -6.0)
		await _wait(1.0)
	# 11:52. The second hand stops on the twelve and doesn't move again.
	_watch.stopped = true
	_watch.queue_redraw()
	GameState.flags["watch_stopped"] = true
	await _wait(0.6)
	lamp_red()
	var f: Dictionary = main.front_lamp
	if not f.is_empty() and main.player:
		# The cut: the reporter in the foyer, the front door behind, its lamp gone red
		hold_player(2.5)
		var door: Vector3 = f.door
		cut(door + Vector3(1.8, -1.2, -4.2), door + Vector3(0, -0.6, 0), 2.8, 52.0)
		await cut_done()
	await _wait(1.0)
	if is_instance_valid(_watch):
		var o := _watch.create_tween()
		o.tween_property(_watch, "modulate:a", 0.0, 1.2)
		await o.finished
		_watch.queue_free()


## The lamp over the front door turns red (and stays red tonight).
func lamp_red(at_once := false) -> void:
	GameState.flags["front_lamp_red"] = true
	var f: Dictionary = main.front_lamp
	if f.is_empty():
		return
	var red := Color(1.0, 0.2, 0.14)
	var l: OmniLight3D = f.light
	var b: StandardMaterial3D = f.bulb
	if at_once:
		l.light_color = red
		b.emission = red * 0.8
		b.albedo_color = red
		return
	Sfx.play("hum", -12.0)
	var t := l.create_tween().set_parallel()
	t.tween_property(l, "light_color", red, 0.7)
	t.tween_property(b, "emission", red * 0.8, 0.7)
	t.tween_property(b, "albedo_color", red, 0.7)


## A wristwatch face, drawn: hands at 11:51 and some seconds, then stopped at 11:52.
class _Watch extends Control:
	var second := 57
	var stopped := false

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 3.0
		# Strap, case and face
		draw_rect(Rect2(c.x - 8, 0, 16, size.y), Color(0.22, 0.14, 0.08))
		draw_circle(c, r + 2.5, Color(0.55, 0.46, 0.28))
		draw_circle(c, r, Color(0.88, 0.85, 0.76))
		for i in 12:
			var a := TAU * i / 12.0
			var d := Vector2(sin(a), -cos(a))
			draw_line(c + d * (r - 4.0), c + d * (r - 1.0), Color(0.15, 0.13, 0.10), 1.0 if i % 3 else 2.0)
		var minute := 52.0 if (stopped or second >= 60) else 51.0 + second / 60.0
		var hour_a := TAU * (11.0 + minute / 60.0) / 12.0
		var min_a := TAU * minute / 60.0
		var sec_a := TAU * (0.0 if stopped else float(second % 60)) / 60.0
		draw_line(c, c + Vector2(sin(hour_a), -cos(hour_a)) * r * 0.5, Color(0.10, 0.09, 0.08), 2.0)
		draw_line(c, c + Vector2(sin(min_a), -cos(min_a)) * r * 0.78, Color(0.10, 0.09, 0.08), 1.5)
		draw_line(c, c + Vector2(sin(sec_a), -cos(sec_a)) * r * 0.86, Color(0.70, 0.12, 0.10), 1.0)
		draw_circle(c, 1.5, Color(0.10, 0.09, 0.08))


# ---------------------------------------------------------------- S01 the man in the raincoat

## Reporter 1 walks in on Brother Ames and the man on the floor (stringer.gd).
func beat_stringer(_s: Dictionary, _ctx: Dictionary) -> void:
	if main.eggs and main.eggs.stringer:
		await main.eggs.stringer.play()


# ---------------------------------------------------------------- R02 nobody's in a hurry

## A calm member crosses with a tray of cups, says something almost normal, and walks on.
## They keep the tray: R06 finds the same member waiting outside the Records Room.
func beat_tray(_s: Dictionary, ctx: Dictionary) -> void:
	var room := str(ctx.get("room", main._room))
	var r = calm("member", room)
	if r == null:
		return
	GameState.flags["story_tray_member"] = r.resident_id
	r._drop_things(true)   # both hands for the tray: he has left his ledger, or his rake, somewhere
	if r.get_node_or_null("Tray") == null:
		tray(r)
	r.carrying = true
	var b: AABB = main._bounds[room]
	var mid := b.get_center()
	var from: Vector3 = r.global_position
	# Across the room, past the middle, about three metres
	var across := Vector3(mid.x - from.x, 0, mid.z - from.z)
	if across.length() < 0.5:
		across = Vector3(1, 0, 0)
	var to := from + across.normalized() * minf(3.2, across.length() * 1.7)
	to.x = clampf(to.x, b.position.x + 0.8, b.end.x - 0.8)
	to.z = clampf(to.z, b.position.z + 0.8, b.end.z - 0.8)
	r.held_until = GameState.night_time + 30.0
	r.hold_face = false
	Sfx.play("step_wood", -10.0)
	var w := walk(r, to, 0.85)
	await _wait(1.0)
	main.hud.show_message(_line("member.calm.passing", ctx), 4.0, r)
	if w.is_running():
		await w.finished
	if is_instance_valid(r):
		r.held_until = GameState.night_time + 1.5
		r.hold_face = true
		r._talked = true   # said a line: he won't stop you for the meeting too


# ---------------------------------------------------------------- R03 the count

## Every resident stops still. Over the speakers Ashgrove counts them, quietly, and ends by
## counting the reporter. Moving makes heads turn, and the nearest says so afterwards.
func beat_count(_s: Dictionary, ctx: Dictionary) -> void:
	var room := str(main._room)
	var here := residents_in(room).filter(func(r) -> bool: return r.state == r.State.IDLE and not r.is_hostile())
	for r in main.residents:
		if is_instance_valid(r) and r.state == r.State.IDLE and not r.is_hostile():
			r.held_until = GameState.night_time + 20.0
			r.hold_face = false
			r.strolling = false
	GameState.flags["count_held"] = true
	Sfx.play("speaker", -8.0)
	await _wait(0.8)
	var start: Vector3 = main.player.global_position if main.player else Vector3.ZERO
	var moved := [false]
	var watch := func() -> void:
		if main.player and not moved[0] and main.player.global_position.distance_to(start) > 0.35:
			moved[0] = true
			GameState.flags["count_moved"] = true
			for r in here:
				if is_instance_valid(r):
					r.hold_face = true   # heads turn
	main.hud.show_message(_line("ashgrove.count.numbers", ctx), 4.5, "ashgrove_speakers")
	for i in 45:
		await _wait(0.1)
		watch.call()
	main.hud.show_message("", 0.1)
	for i in 16:   # the pause
		await _wait(0.1)
		watch.call()
	main.hud.show_message(_line("ashgrove.count.guest", ctx), 3.5, "ashgrove_speakers")
	for i in 30:
		await _wait(0.1)
		watch.call()
	var near = null
	var best := INF
	for r in here:
		if is_instance_valid(r) and main.player:
			var d: float = r.global_position.distance_to(main.player.global_position)
			if d < best:
				best = d
				near = r
	if moved[0] and near != null:
		near.hold_face = true
		main.hud.show_message(near.words(_line("member.count.after", ctx)), 4.0, near)
		await _wait(1.0)
	for r in main.residents:
		if is_instance_valid(r) and r.held_until > GameState.night_time and r.state == r.State.IDLE:
			r.held_until = GameState.night_time + 2.0   # then their own rules again
	GameState.flags["count_held"] = false


# ---------------------------------------------------------------- R04 extended

## Residents in view look at the floor for a moment, as the bell rings below.
func beat_look_down(_s: Dictionary, _ctx: Dictionary) -> void:
	var here := residents_in(str(main._room)).filter(func(r) -> bool: return r.state == r.State.IDLE and not r.is_hostile())
	for r in here:
		r.held_until = GameState.night_time + 4.5
		r.hold_face = false
		var t: Tween = r._body.create_tween()
		t.tween_property(r._body, "rotation:x", -0.24, 0.6)
		t.tween_interval(3.0)
		t.tween_property(r._body, "rotation:x", 0.0, 0.8)
	if not here.is_empty():
		GameState.flags["looked_down"] = here.size()
	await _wait(0.6)


# ---------------------------------------------------------------- R06 he stops smiling

## The member from R02 is waiting outside the Records Room door. He talks (over the action, the game
## goes on), then a close cut shows the turn: the smile goes, the tray drops, the arms come up.
## After a 2-second grace he follows the ordinary rules: shove him and walk away. With someone else
## already after the reporter in the room, or the reporter gone, there's no cut: he turns in view.
func beat_waiting(_s: Dictionary, ctx: Dictionary) -> void:
	var r = resident_by_id(str(GameState.flags.get("story_tray_member", "")))
	if r == null or r.is_hostile() or r.is_dead() or r.is_down():
		r = null
		for m in main.residents:
			if is_instance_valid(m) and m.kind == "member" and m.state == m.State.IDLE and not m.provoked:
				r = m
				break
	if r == null or main.player == null:
		return
	var to := str(ctx.get("to", main._room))
	var p: Vector3 = main.player.global_position
	var fwd: Vector3 = -main.player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var spot := p + fwd * 1.35
	if main._bounds.has(to) and not (main._bounds[to] as AABB).has_point(spot + Vector3(0, 0.5, 0)):
		spot = p + fwd * 0.95
	spot.y = p.y
	if main.eggs and main.eggs.stringer:
		main.eggs.stringer.back(r)
	r.held_until = GameState.night_time + 60.0
	r.hold_face = true
	r.strolling = false
	r.global_position = spot
	r.rotation.y = atan2(fwd.x, fwd.z)   # facing back at the reporter
	if main._bounds.has(to):
		r.bounds = main._bounds[to]
	_share_layers(r)
	if r.get_node_or_null("Tray") == null:
		tray(r)
	r.carrying = true
	r.turn_line = ""   # the cut says it
	GameState.flags["waiting_member"] = r.resident_id
	if not main.hostile_here():
		hold_player(0.8)
	Sfx.play("step_wood", -6.0)
	await _wait(0.6)
	# He talks over the action: the game doesn't stop for him (Jaime, v0.9.34 on the Deck: "He
	# should talk but the game should not be paused"). The reporter keeps the stick throughout.
	await main._say(r.words(_line("member.waiting.there", ctx)), true, r)
	await _wait(0.7)
	await main._say(r.words(_line("member.waiting.cup", ctx)), true, r)
	if not is_instance_valid(r):
		return
	# The close cut: his face, from just past the reporter's shoulder. Only while the reporter is
	# still in front of him and nobody else in the room is coming for them: the cut takes the stick.
	var cut_ok: bool = main._room == to and not main.hostile_here() and main.player.global_position.distance_to(r.global_position) < 4.0
	if cut_ok:
		var head: Vector3 = r.global_position + Vector3(0, 1.62, 0)
		var face_dir: Vector3 = -r.global_transform.basis.z
		var right := face_dir.cross(Vector3.UP).normalized()
		hold_player(3.0)
		cut(head + face_dir * 0.95 + right * 0.22 + Vector3(0, -0.05, 0), head, 4.2, 40.0)
		await _wait(0.9)
	if main._room == to:
		main.hud.show_message(r.words(_line("member.waiting.turn", ctx)), 3.0)
	_turn_pose(r)
	await _wait(0.9)
	_drop_tray(r)
	if cut_ok:
		await cut_done()
	if is_instance_valid(r):
		# The grace after the cut, then his own rules. Without a cut the reporter was never held.
		r.held_until = GameState.night_time + (2.0 if cut_ok else 0.6)
		r.hold_face = true


## The nearest version of the spec's turn: the head comes down a little, the shoulders come up,
## the arms rise toward you. The animated turn comes with the improvement plan's animation pass.
func _turn_pose(r: Node3D) -> void:
	var b: Node3D = r._body
	if b.has_method("stop_smiling"):
		b.stop_smiling()
	for mi in b.find_children("NoSmile", "MeshInstance3D", false, false):
		mi.layers = b.get_node("Mesh").layers if b.has_node("Mesh") else 1
	var t := b.create_tween().set_parallel()
	t.tween_property(b, "rotation:x", -0.10, 0.5)
	t.tween_property(b, "scale", Vector3(1.04, 0.97, 1.0), 0.5)
	t.chain().tween_property(b, "rotation:x", 0.0, 0.6)
	t.tween_property(b, "scale", Vector3.ONE, 0.6)
	r.carrying = false
	r.reaching = true


func _drop_tray(r: Node3D) -> void:
	var tr: Node3D = r.get_node_or_null("Tray")
	if tr == null:
		return
	var at := tr.global_transform
	r.remove_child(tr)
	main.add_child(tr)
	tr.global_transform = at
	var t := tr.create_tween()
	t.tween_property(tr, "global_position:y", r.global_position.y + 0.02, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(tr, "rotation:z", 0.6, 0.32)
	await t.finished
	Sfx.play("break", -4.0)


# ---------------------------------------------------------------- R07 Sister Kell checks

## A wrong answer on the hymn board: the nurse walks in, looks at the board, resets it and leaves.
## Once the compound is Roused she stays, and she's one of the Kept like any other.
func beat_kell(_s: Dictionary, ctx: Dictionary) -> void:
	var puzzles = main.puzzles
	if GameState.world(puzzles.HYMNS_DONE):
		return
	var board: Vector3 = main.CHAPEL + Vector3(4.2, 0.05, -5.6)
	var door := _door_of("Chapel", board)
	Sfx.play("door_open", -4.0)
	await _wait(0.7)
	var kell := Node3D.new()
	kell.name = "StoryKell"
	main.add_child(kell)
	var body := MODEL.new()
	kell.add_child(body)
	body.build_kind("nurse", "kell", true)
	kell.global_position = door
	_share_layers(kell)
	GameState.flags["kell_came"] = true
	await _walk_node(kell, body, board, 1.0)
	kell.rotation.y = 0.0   # the board is on the north wall
	await _wait(0.8)
	main.hud.show_message(_line("kell.board", ctx), 5.0, "kell")
	body.speak(str(main.hud._message.text))
	_stand(body, 6.0)
	for i in 3:
		GameState.flags["hymn_%d" % i] = 0
	puzzles._show_board()
	Sfx.play("scrape", -8.0)
	GameState.log_event("hymn_reset", {"by": "kell"})
	await _wait(1.6)
	if GameState.alert() >= 2:
		# Roused: she stays, as one of the Kept, with her own line when she turns
		var at := kell.global_position
		kell.queue_free()
		main._spawn_resident({"id": "kell", "kind": "nurse", "room": "Chapel", "threshold": 2,
			"turn": _line("kell.roused", ctx), "she": true}, at, PI)
		var k = resident_by_id("kell")
		if k:
			_share_layers(k)
			k.held_until = GameState.night_time + 2.0
		GameState.flags["kell_stayed"] = true
		return
	await _walk_node(kell, body, door, 1.0)
	Sfx.play("door_close", -6.0)
	kell.queue_free()


## The door of `room` nearest `near`, a step inside it.
func _door_of(room: String, near: Vector3) -> Vector3:
	var b: AABB = (main._bounds[room] as AABB).grow(0.6)
	var best := b.get_center()
	var best_d := INF
	for d in main.doors:
		var p: Vector3 = d.get("pos", Vector3.ZERO)
		if b.has_point(p + Vector3(0, 0.5, 0)):
			var dist := p.distance_to(near)
			if dist < best_d:
				best_d = dist
				var inward: Vector3 = d.get("_inward", Vector3.ZERO)
				best = p + inward * 0.9
	return Vector3(best.x, near.y, best.z)


var _standing: Node3D   # whoever _stand is seeing to

## Someone who isn't a resident stands and breathes, and says what they have to say.
func _stand(body: Node3D, seconds: float) -> void:
	_standing = body
	var t := 0.0
	while t < seconds and is_instance_valid(body) and body.is_inside_tree() and _standing == body:
		body.animate(0.0, false, false, get_process_delta_time())
		t += get_process_delta_time()
		await get_tree().process_frame


## Walks a plain model (not a resident) to `to`, legs moving.
func _walk_node(n: Node3D, body: Node3D, to: Vector3, speed: float) -> void:
	var d := Vector2(to.x - n.global_position.x, to.z - n.global_position.z)
	if d.length() < 0.05:
		return
	_standing = null
	n.rotation.y = atan2(-d.x, -d.y)
	var secs := d.length() / speed
	var t := n.create_tween()
	t.tween_property(n, "global_position", Vector3(to.x, n.global_position.y, to.z), secs)
	var phase := 0.0
	while t.is_running():
		await get_tree().process_frame
		if not is_instance_valid(n):
			return
		phase += get_process_delta_time() * speed * body.stride_rate()
		body.animate(phase, true, false, get_process_delta_time())
	body.animate(phase, false, false, 0.2)


# ---------------------------------------------------------------- R08 extended

## From reporter two: the last reporter's coat hangs on the foot of an empty bunk in the Dormitory.
func place_coat() -> void:
	var n := int(GameState.meta.get("reporter", 1))
	if n < 2 or not main._bounds.has("Dormitory") or GameState.last_edition != "":
		return
	var spots: Array = main._spots.get("Dormitory", [])
	var free := spots.filter(func(s) -> bool:
		return not main.residents.any(func(r) -> bool:
			return is_instance_valid(r) and r.global_position.distance_to(s[0]) < 0.6))
	if free.is_empty():
		return
	var at: Vector3 = free[0][0]
	var look := MODEL.reporter_look(n - 1)
	coat = Node3D.new()
	coat.name = "LastReportersCoat"
	main.add_child(coat)
	coat.global_position = at + Vector3(0, 0, 1.0)
	var cloth := D.flat(look.coat_color)
	D.box(coat, Vector3(0.56, 0.06, 0.12), Vector3(0, 0.62, 0), cloth)            # over the rail
	D.box(coat, Vector3(0.52, 0.55, 0.04), Vector3(0, 0.34, 0.07), cloth)         # hanging down
	D.box(coat, Vector3(0.18, 0.40, 0.04), Vector3(0.30, 0.42, 0.05), cloth, Vector3(0, 0, 0.12))   # a sleeve
	D.box(coat, Vector3(0.09, 0.06, 0.01), Vector3(-0.12, 0.45, 0.095), D.flat(Color(0.92, 0.90, 0.82)))   # the press badge
	GameState.flags["coat_placed"] = true


# ---------------------------------------------------------------- R10 the gate

## Beyond the bars the Tireless drops flat and shrieks, then springs. The gate holds. In the demo
## the screen cuts to black on the impact and the after-the-cut sequence plays.
func beat_gate(_s: Dictionary, ctx: Dictionary) -> void:
	if GameState.world(main.LOCK_GATE):
		return
	var stairs: Vector3 = main.STAIRS
	# Heard first: claws on stone beyond the gate
	Sfx.play("claws", -4.0)
	await _wait(0.8)
	var holder := Node3D.new()
	holder.name = "StoryGateBeast"
	main.add_child(holder)
	var m := CREATURE.new()
	holder.add_child(m)
	m.build_tireless("gate")
	holder.global_position = stairs + BEYOND_GATE
	holder.rotation.y = PI   # facing up the stairs, at the bars
	_share_layers(holder)
	m.idle_fps = 30.0
	_beast = holder
	hold_player(3.0)
	cut(stairs + Vector3(1.25, -1.35, -3.9), stairs + Vector3(0, -1.9, -7.2), 4.8, 52.0)
	await _wait(0.7)
	# It drops flat and shrieks: the tell
	m.drop_flat(0.2)
	Sfx.play("screech", 0.0)
	main.hud.show_message(_line("narration.gate.shriek", ctx), 2.5)
	await _wait(0.62)
	# The spring
	m.spring()
	var j := holder.create_tween()
	j.tween_property(holder, "global_position:z", stairs.z - 6.7, 0.2)   # its reach meets the bars at -6.0
	await j.finished
	Sfx.play("door_bang", 0.0)
	Sfx.play("chain", -2.0)
	GameState.flags["gate_hit"] = true
	GameState.log_event("gate_hit", {})
	if GameState.is_demo():
		_beast = null
		holder.queue_free()
		await demo_end()
		return
	_shake(0.35)
	main.hud.show_message(_line("narration.gate.holds", ctx), 4.0)
	await _wait(0.5)
	m.land_from_leap(true)
	var back := holder.create_tween()
	back.tween_property(holder, "global_position:z", stairs.z + BEYOND_GATE.z - 0.3, 0.9)
	await cut_done()
	if back.is_running():
		await back.finished
	_beast = null
	holder.queue_free()


func _shake(seconds: float) -> void:
	if _cut_cam == null:
		return
	var base := _cut_cam.global_position
	var t := 0.0
	while t < seconds and is_instance_valid(_cut_cam):
		await get_tree().process_frame
		t += get_process_delta_time()
		_cut_cam.global_position = base + Vector3(randf_range(-0.04, 0.04), randf_range(-0.03, 0.03), 0)
	if is_instance_valid(_cut_cam):
		_cut_cam.global_position = base


# ---------------------------------------------------------------- the demo's ending

## After the cut. The post-mortem as an interim report (what went home, what's still in the
## pockets, "Send another."), the next reporter's press pass with a new name and face, and one
## card. The demo shows the loop without spending a death: the night isn't closed.
func demo_end() -> void:
	demo_played = true
	GameState.log_event("demo_end", {})
	main._busy = true
	main.player.frozen = true
	main.hud.set_prompt("")
	main.hud.set_black(true)
	end_cut()
	get_tree().paused = true
	Sfx.play("body_fall", -10.0)
	await get_tree().create_timer(1.6, true).timeout
	var n := int(GameState.meta.get("reporter", 1))
	main.hud.set_black(true)
	main.hud.paper_next()
	await main.hud.choose("INTERIM REPORT", [_line("press.interim.next")], false, interim_text())
	var card := PressPass.new()
	card.number = n + 1
	main.hud.picture_next(card)
	await main.hud.choose("THE COURIER  PRESS", [_line("press.pass.go")], false, _line("press.pass.next"))
	card.queue_free()
	main.hud.show_message(_line("card.gate_other_side"), 5.0)
	await get_tree().create_timer(5.0, true).timeout
	main.hud.show_message("", 0.1)
	get_tree().paused = false
	GameState.pending = ""
	if is_inside_tree() and not GameState.debug.get("demo_stay", false):
		get_tree().reload_current_scene()


## The interim report's words: the post-mortem's template, for a reporter who is still inside.
func interim_text() -> String:
	var sent: Array = GameState.meta.get("sent", []).map(func(id) -> String: return GameState.item_name(id))
	var pockets: Array = []
	for id in GameState.inventory:
		pockets.append(GameState.item_name(id))
	for id in GameState.leads:
		pockets.append(GameState.item_name(id))
	var lines := [
		_line("press.interim.where", {"minutes": GameState.minutes_of(GameState.night_time)}),
		"",
		_line("press.interim.sent", {"list": _join(sent)}) if not sent.is_empty() else _line("press.interim.sent_none"),
		_line("press.interim.pockets", {"list": _join(pockets)}) if not pockets.is_empty() else _line("press.interim.pockets_none"),
		_line("press.interim.action"),
	]
	return "\n".join(lines)


static func _join(items: Array) -> String:
	if items.size() <= 1:
		return "".join(items)
	return ", ".join(items.slice(0, -1)) + " and " + items[-1]


## The next reporter's press pass, with their face: drawn for the menu's picture frame.
class PressPass extends Control:
	var number := 2
	var _vp: SubViewport

	func _ready() -> void:
		size = Vector2(84, 104)
		custom_minimum_size = size
		_vp = SubViewport.new()
		_vp.size = Vector2i(64, 72)
		_vp.own_world_3d = true
		_vp.transparent_bg = false
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_vp)
		var world := Node3D.new()
		_vp.add_child(world)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0.55, 0.55, 0.52)
		env.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		world.add_child(env)
		var who: Node3D = (load("res://scripts/character_model.gd") as GDScript).new()
		world.add_child(who)
		who.build_reporter(number)
		var cam := Camera3D.new()
		cam.fov = 30.0
		world.add_child(cam)
		cam.position = Vector3(0, 1.62, -1.25)
		cam.look_at(Vector3(0, 1.58, 0), Vector3.UP)
		var sun := DirectionalLight3D.new()
		world.add_child(sun)
		sun.rotation = Vector3(-0.6, 0.4, 0)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.90, 0.87, 0.78))
		draw_rect(Rect2(Vector2(0, 0), Vector2(size.x, 12)), Color(0.14, 0.12, 0.10))
		if _vp:
			draw_texture_rect(_vp.get_texture(), Rect2(Vector2(10, 18), Vector2(64, 72)), false)
		draw_rect(Rect2(Vector2(10, 18), Vector2(64, 72)), Color(0.14, 0.12, 0.10), false, 1.0)

	func _process(_d: float) -> void:
		queue_redraw()


# ---------------------------------------------------------------- L08 her water

## The wellhead (Jaime, 12 Dec: something is at the wellhead; she's only heard and glimpsed).
## A child humming far down the shaft. She stops when the reporter leans over. Then something
## small and pale turns over just under the black water and is gone, with a slap of water. She is
## never shown clearly: no face, a shape for a little over half a second, half under the surface.
func beat_well(_s: Dictionary, _ctx: Dictionary) -> void:
	var w := wellhead_near()
	if w == null:
		return
	Sfx.play("well_hum", -10.0, 1.0)
	await _wait(1.6)
	var heard := _line("lenore.well.heard")
	if heard != "":
		main.hud.show_message(heard, 4.0)
	await _wait(3.2)
	if not is_instance_valid(w):
		return
	var shape := _glimpse(w)
	Sfx.play("well_splash", -4.0)
	if main.has_method("_camera_kick"):
		main._camera_kick(0.06)
	var t := shape.create_tween()
	t.tween_property(shape, "position:y", shape.position.y + 0.1, 0.22)
	t.tween_interval(0.5)
	t.tween_property(shape, "position:y", shape.position.y - 0.5, 0.45)
	t.tween_callback(shape.queue_free)
	GameState.log_event("glimpsed", {"what": "wellhead"})
	await _wait(1.2)
	var seen := _line("lenore.well.glimpsed")
	if seen != "":
		main.hud.show_message(seen, 4.5)
	await _wait(0.5)


## Her shape in the water, never clear: something pale and small, face down, dark hair spread
## around it, just under the surface. Built here, not in the room, so it isn't folded into the
## room's merged mesh.
func _glimpse(w: Node3D) -> Node3D:
	var n := Node3D.new()
	w.add_child(n)
	n.position = Vector3(-0.05, -0.09, -0.1)
	n.rotation.y = 0.7
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.84, 0.90, 0.88, 0.72)
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var hair := StandardMaterial3D.new()
	hair.albedo_color = Color(0.03, 0.025, 0.02, 0.8)
	hair.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hair.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.2
	sm.radial_segments = 6
	sm.rings = 3
	head.mesh = sm
	head.material_override = pale
	n.add_child(head)
	for k in 2:
		var hand := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 0.025, 0.17)
		hand.mesh = bm
		hand.material_override = pale
		hand.position = Vector3(-0.22 + k * 0.44, -0.01, 0.12)
		hand.rotation.y = 0.5 - k
		n.add_child(hand)
	for k in 5:
		var strand := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.04, 0.012, 0.26)
		strand.mesh = bm
		strand.material_override = hair
		var a := -1.2 + k * 0.6
		strand.position = Vector3(sin(a) * 0.19, 0.05, -cos(a) * 0.19)
		strand.rotation.y = -a
		n.add_child(strand)
	return n

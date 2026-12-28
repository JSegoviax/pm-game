extends Node
## The speed test: looks through every camera of every room in turn and measures how long
## frames take there, how much is drawn, and how many lights cast shadows. The same tour every
## time on the same night (pass a seed), so two builds or two machines can be compared.
##
## Run from the debug menu ("Run the speed test"): the result goes on screen and into the play
## log. Run from a terminal for CI: tests/bench_walk.gd.
##
## Only the view moves. The reporter stays where they are and nothing in the night changes, so
## play carries on afterwards.

const WARM_FRAMES := 8     # frames to let a new camera settle before measuring
const FRAMES := 40         # frames measured under each camera

var main: Node
var rows: Array = []       # {room, cams, ms, worst_ms, draws, objects, tris, lights, shadows}
var progress := Callable() # called with (done, total) as it goes



## Measures every room. Returns the rows, slowest room first.
func run() -> Array:
	rows = []
	var by_room := {}
	for z in main.zones:
		if not by_room.has(z.room):
			by_room[z.room] = []
		by_room[z.room].append(z)
	var n := 0
	for room in by_room:
		var row := {"room": room, "cams": by_room[room].size(), "ms": 0.0, "worst_ms": 0.0, "draws": 0, "objects": 0, "tris": 0,
			"lights": 0, "shadows": 0}
		_count_lights(room, row)
		var total := 0.0
		var frames := 0
		for z in by_room[room]:
			(z.camera as Camera3D).make_current()
			for i in WARM_FRAMES:
				await get_tree().process_frame
			var last := Time.get_ticks_usec()
			for i in FRAMES:
				await RenderingServer.frame_post_draw
				if get_viewport().get_camera_3d() != z.camera:
					# Somebody spoke up where the reporter stands, and the picture went to them: back, and not counted
					(z.camera as Camera3D).make_current()
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					last = Time.get_ticks_usec()
					continue
				var now := Time.get_ticks_usec()
				var ms := (now - last) / 1000.0
				last = now
				total += ms
				frames += 1
				row.worst_ms = maxf(row.worst_ms, ms)
				row.draws = maxi(row.draws, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
				row.objects = maxi(row.objects, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)))
				row.tris = maxi(row.tris, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
		row.ms = total / maxi(frames, 1)
		rows.append(row)
		n += 1
		if progress.is_valid():
			progress.call(n, by_room.size())
	# Back to the camera the reporter is standing under
	if main._current_zone >= 0 and main._current_zone < main.zones.size():
		(main.zones[main._current_zone].camera as Camera3D).make_current()
	rows.sort_custom(func(a, b) -> bool: return a.ms > b.ms)
	return rows


func _count_lights(room: String, row: Dictionary) -> void:
	var box: AABB = (main._bounds.get(room, AABB()) as AABB).grow(0.5)
	for l in main.find_children("*", "Light3D", true, false):
		var light := l as Light3D
		if light.visible and box.has_point(light.global_position):
			row.lights += 1
			if light.shadow_enabled:
				row.shadows += 1


## The whole run in one line, then a line per room: for the play log and for CI.
func report() -> Array:
	var out: Array = []
	if rows.is_empty():
		return out
	var total := 0.0
	var worst := 0.0
	var draws := 0
	for r in rows:
		total += r.ms
		worst = maxf(worst, r.worst_ms)
		draws = maxi(draws, r.draws)
	var avg := total / rows.size()
	out.append("Speed test, %d rooms: %.1f ms a frame on average (%d fps), slowest frame %.0f ms, most drawn %d calls" % [
		rows.size(), avg, int(round(1000.0 / maxf(avg, 0.01))), worst, draws])
	for r in rows:
		out.append("  %-22s %5.1f ms  worst %4.0f ms  %4d draws  %4d objects  %6d tris  %d lights (%d with shadows)  %d cameras" % [
			r.room, r.ms, r.worst_ms, r.draws, r.objects, r.tris, r.lights, r.shadows, r.cams])
	return out


## The run as numbers, for the run report.
func summary() -> Dictionary:
	var total := 0.0
	var worst := 0.0
	var draws := 0
	for r in rows:
		total += r.ms
		worst = maxf(worst, r.worst_ms)
		draws = maxi(draws, r.draws)
	return {"rooms": rows.size(), "avg_ms": snappedf(total / maxi(rows.size(), 1), 0.1), "worst_ms": snappedf(worst, 0.1),
		"most_draws": draws, "slowest": rows[0].room if not rows.is_empty() else ""}


## The page shown after a run from the debug menu: the five slowest rooms.
func page() -> String:
	var lines := report()
	if lines.is_empty():
		return "Nothing was measured."
	var out: String = str(lines[0]).replace("Speed test, ", "")
	out += "\n\nSlowest rooms:"
	for r in rows.slice(0, 5):
		out += "\n%s: %.1f ms (%d fps), %d draw calls" % [r.room, r.ms, int(round(1000.0 / maxf(r.ms, 0.01))), r.draws]
	out += "\n\nThe full table is in the play log."
	return out

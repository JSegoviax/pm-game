extends RefCounted
## Close-up drawings of the puzzles, shown beside their menus (hud.picture_next): the hymn board,
## the donor wall and the coolant panel. Each reads what it shows through `state` every frame,
## so turning a number in the menu turns it on the board too.

const UI := preload("res://scripts/ui_skin.gd")


class Art extends Control:
	## Returns what to draw, as a Dictionary; see each board for its keys.
	var state: Callable
	var _t := 0.0

	func _init(s: Callable, box: Vector2) -> void:
		state = s
		size = box
		custom_minimum_size = box
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _data() -> Dictionary:
		return state.call() if state.is_valid() else {}

	func _centered(f: Font, s: String, cx: float, base: float, px: int, c: Color) -> void:
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(f, Vector2(floorf(cx - w / 2.0), base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

	## The row the menu has picked, lit with a slow pulse.
	func _pulse() -> float:
		return 0.5 + 0.5 * sin(_t * 4.0)


## The chapel's hymn board: dark wood, HYMNS painted at the top, three slots of white numbers.
## state: {"nums": [int x3] (0 = empty), "sel": int}
class HymnBoard extends Art:
	func _draw() -> void:
		var d := _data()
		var f := get_theme_default_font()
		var w := size.x
		var wood := Color(0.20, 0.11, 0.06)
		var wood_dark := Color(0.12, 0.06, 0.03)
		# The board, with a pointed top like a church window
		var top := 16.0
		draw_colored_polygon(PackedVector2Array([Vector2(6, top), Vector2(w / 2.0, 2), Vector2(w - 6, top), Vector2(w - 6, size.y - 4), Vector2(6, size.y - 4)]), wood_dark)
		draw_colored_polygon(PackedVector2Array([Vector2(8, top + 1), Vector2(w / 2.0, 4), Vector2(w - 8, top + 1), Vector2(w - 8, size.y - 6), Vector2(8, size.y - 6)]), wood)
		# Grain
		for i in 9:
			var gx := 12.0 + i * (w - 24.0) / 8.0
			draw_line(Vector2(gx, top + 4), Vector2(gx + 2, size.y - 10), Color(wood_dark, 0.5), 1.0)
		_centered(f, "HYMNS", w / 2.0, top + 12.0, 8, Color(0.86, 0.72, 0.40))
		var nums: Array = d.get("nums", [0, 0, 0])
		var sel := int(d.get("sel", -1))
		for i in 3:
			var r := Rect2(16, top + 20.0 + i * 26.0, w - 32.0, 20.0)
			draw_rect(r, Color(0.05, 0.03, 0.02))
			draw_rect(r.grow(-1), Color(0.09, 0.05, 0.03))
			if i == sel:
				draw_rect(r.grow(1), UI.BRASS.lerp(UI.BRASS.lightened(0.3), _pulse()), false, 1.0)
			var n := int(nums[i]) if i < nums.size() else 0
			if n > 0:
				# A wooden card in the slot, the number in white
				draw_rect(Rect2(r.position + Vector2(r.size.x / 2.0 - 13, 1), Vector2(26, 18)), Color(0.80, 0.77, 0.68))
				_centered(f, str(n), r.position.x + r.size.x / 2.0 + 1.0, r.position.y + 17.0, 16, Color(0.10, 0.08, 0.07))
		# The rack of spare numbers underneath
		var ry := size.y - 20.0
		draw_rect(Rect2(12, ry, w - 24.0, 10), wood_dark)
		for k in 12:
			var cx := 15.0 + k * (w - 30.0) / 11.0
			draw_rect(Rect2(floorf(cx) - 2, ry - 3, 5, 8), Color(0.70, 0.67, 0.58))


## The donor wall: five brass plaques on marble. A pressed plaque sits deep and dark.
## state: {"names": [String x5], "pressed": [String], "sel": int}
class DonorWall extends Art:
	func _draw() -> void:
		var d := _data()
		var f := get_theme_default_font()
		var w := size.x
		var marble := Color(0.58, 0.56, 0.52)
		draw_rect(Rect2(4, 2, w - 8, size.y - 4), Color(0.30, 0.29, 0.27))
		draw_rect(Rect2(5, 3, w - 10, size.y - 6), marble)
		# Veins in the marble
		var rng := RandomNumberGenerator.new()
		rng.seed = 12
		for i in 8:
			var x := rng.randf_range(6, 11) if i % 2 == 0 else rng.randf_range(w - 11, w - 6)
			var a := Vector2(x, rng.randf_range(6, size.y - 20))
			draw_line(a, a + Vector2(rng.randf_range(-3, 3), rng.randf_range(8, 18)), Color(0.46, 0.44, 0.42), 1.0)
		_centered(f, "DIAMOND CIRCLE", w / 2.0, 14.0, 8, Color(0.25, 0.22, 0.18))
		draw_rect(Rect2(14, 17, w - 28, 1), Color(0.40, 0.36, 0.30))
		var names: Array = d.get("names", [])
		var pressed: Array = d.get("pressed", [])
		var sel := int(d.get("sel", -1))
		for i in names.size():
			var r := Rect2(12, 24.0 + i * 22.0, w - 24.0, 17.0)
			var down := pressed.has(names[i])
			var brass := Color(0.62, 0.48, 0.22) if not down else Color(0.34, 0.26, 0.12)
			draw_rect(r, Color(0.18, 0.15, 0.10))
			draw_rect(Rect2(r.position + (Vector2(1, 1) if down else Vector2.ZERO), r.size - Vector2(1, 1)), brass)
			if not down:
				draw_rect(Rect2(r.position, Vector2(r.size.x - 1, 1)), Color(0.82, 0.68, 0.36))
			for sx in [r.position.x + 3, r.end.x - 4]:
				draw_rect(Rect2(sx, r.position.y + 7, 1, 1), Color(0.20, 0.16, 0.10))
			var name_: String = str(names[i])
			_centered(f, name_, r.position.x + r.size.x / 2.0, r.position.y + 12.0, 8, Color(0.16, 0.12, 0.08))
			if i == sel:
				draw_rect(r.grow(1.5), UI.BRASS.lerp(UI.BRASS.lightened(0.3), _pulse()), false, 1.0)


## The coolant panel: a round gauge, its needle on the temperature, and three valve wheels
## in blue, green and red, each with its turns marked.
## state: {"temp": int, "valves": [int x3], "sel": int (1-3 for a valve)}
class CoolantPanel extends Art:
	const LOW := -24.0
	const HIGH := 16.0

	func _draw() -> void:
		var d := _data()
		var f := get_theme_default_font()
		var w := size.x
		draw_rect(Rect2(4, 2, w - 8, size.y - 4), Color(0.12, 0.13, 0.13))
		draw_rect(Rect2(5, 3, w - 10, size.y - 6), Color(0.27, 0.30, 0.29))
		for p in [Vector2(9, 7), Vector2(w - 10, 7), Vector2(9, size.y - 8), Vector2(w - 10, size.y - 8)]:
			draw_circle(p, 1.5, Color(0.14, 0.15, 0.15))
		# The gauge
		var c := Vector2(w / 2.0, 40.0)
		draw_circle(c, 27.0, Color(0.08, 0.08, 0.08))
		draw_circle(c, 25.0, Color(0.84, 0.81, 0.72))
		var t := float(d.get("temp", 0))
		var a0 := PI * 0.80
		var a1 := PI * 2.20
		for k in 11:
			var a := lerpf(a0, a1, k / 10.0)
			var dir := Vector2(cos(a), sin(a))
			draw_line(c + dir * 19.0, c + dir * (23.0 if k % 5 == 0 else 21.0), Color(0.15, 0.14, 0.12), 1.0)
		# The cold end of the dial is blue, zero is marked in red
		draw_arc(c, 17.0, a0, lerpf(a0, a1, (0.0 - LOW) / (HIGH - LOW)), 16, Color(0.30, 0.45, 0.65), 2.0)
		var zero := lerpf(a0, a1, (0.0 - LOW) / (HIGH - LOW))
		draw_line(c + Vector2(cos(zero), sin(zero)) * 16.0, c + Vector2(cos(zero), sin(zero)) * 23.0, UI.BLOOD, 1.0)
		var needle := lerpf(a0, a1, clampf((t - LOW) / (HIGH - LOW), 0.0, 1.0))
		# The needle shivers a little, like an old gauge
		needle += sin(_t * 23.0) * 0.012
		draw_line(c, c + Vector2(cos(needle), sin(needle)) * 20.0, Color(0.60, 0.10, 0.08), 2.0)
		draw_circle(c, 2.5, Color(0.15, 0.14, 0.12))
		_centered(f, "%d°C" % int(t), c.x, c.y + 16.0, 8, Color(0.15, 0.14, 0.12))
		# The valves
		var colors := [Color(0.25, 0.40, 0.70), Color(0.25, 0.55, 0.30), Color(0.70, 0.22, 0.16)]
		var valves: Array = d.get("valves", [0, 0, 0])
		var sel := int(d.get("sel", -1))
		for i in 3:
			var vc := Vector2(w * (0.2 + i * 0.3), size.y - 40.0)
			var turns := int(valves[i]) if i < valves.size() else 0
			var spin := turns * PI / 2.0
			draw_circle(vc, 12.0, Color(0.08, 0.08, 0.08))
			draw_arc(vc, 10.0, 0, TAU, 20, colors[i], 3.0)
			for s in 4:
				var a := spin + s * PI / 2.0
				draw_line(vc, vc + Vector2(cos(a), sin(a)) * 9.0, colors[i].darkened(0.3), 2.0)
			draw_circle(vc, 2.5, Color(0.55, 0.55, 0.52))
			if i + 1 == sel:
				draw_arc(vc, 14.5, 0, TAU, 24, UI.BRASS.lerp(UI.BRASS.lightened(0.3), _pulse()), 1.0)
			_centered(f, "ABC"[i], vc.x, vc.y + 28.0, 8, Color(0.85, 0.84, 0.78))
			# Three pips: one lit for each turn
			for k in 3:
				draw_rect(Rect2(vc.x - 5 + k * 4, vc.y + 15, 2, 2), Color(0.95, 0.80, 0.40) if k < turns else Color(0.12, 0.12, 0.12))

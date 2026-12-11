extends Control
## The compound at night, drawn flat: sky, stars, a hazy moon, the chapel and the long houses
## in silhouette with a few windows still lit, and fog along the ground. Behind the credits.
## Everything comes from a fixed seed, so it looks the same every time.

const SKY_TOP := Color(0.015, 0.018, 0.035)
const SKY_LOW := Color(0.075, 0.070, 0.095)
const LAND := Color(0.012, 0.011, 0.014)
const ROOF := Color(0.030, 0.028, 0.034)
const WINDOW := Color(0.86, 0.62, 0.30)

## How far the skyline has drifted, 0 to 1. The credits move it a little as they roll.
var drift := 0.0:
	set(v):
		drift = v
		queue_redraw()

var _t := 0.0
var _stars: Array = []
var _windows: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	for i in 70:
		_stars.append([Vector2(rng.randf(), rng.randf() * 0.6), rng.randf_range(0.25, 0.9), rng.randf() * TAU])
	# Lit windows: which building, where along it, and how fast it flickers (0 = steady)
	for i in 7:
		_windows.append([rng.randi_range(0, 3), rng.randf_range(0.15, 0.85), 0.0 if i != 2 else 7.0])


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Sky: a few bands, darkest at the top, the way a cheap gradient looked on the old consoles
	var bands := 10
	for i in bands:
		var c := SKY_TOP.lerp(SKY_LOW, float(i) / float(bands - 1))
		draw_rect(Rect2(0, floorf(h * 0.75 * i / bands), w, ceilf(h * 0.75 / bands) + 1), c)
	draw_rect(Rect2(0, floorf(h * 0.75), w, h), SKY_LOW)
	# Stars, some of them twinkling
	for s in _stars:
		var p: Vector2 = s[0] * Vector2(w, h)
		var a: float = s[1] * (0.75 + 0.25 * sin(_t * 1.3 + s[2]))
		draw_rect(Rect2(p.floor(), Vector2.ONE), Color(0.85, 0.85, 0.95, a))
	# The moon, low on the right, behind a ring of haze
	var moon := Vector2(w * 0.76, h * 0.22)
	for r in [26.0, 20.0, 15.0]:
		draw_circle(moon, r, Color(0.55, 0.55, 0.62, 0.035))
	draw_circle(moon, 10.0, Color(0.80, 0.78, 0.70))
	draw_circle(moon + Vector2(3, -2), 9.0, Color(0.74, 0.72, 0.65))
	draw_circle(moon + Vector2(-3, 2), 2.0, Color(0.66, 0.64, 0.58))
	draw_circle(moon + Vector2(2, 4), 1.5, Color(0.66, 0.64, 0.58))
	# The skyline, slid a few pixels as the credits roll
	var ground := floorf(h * 0.80)
	var dx := floorf(-drift * 24.0)
	_far(w, ground, dx * 0.5)
	_near(w, ground, dx)
	# Fog: soft bands that drift
	for i in 4:
		var y := ground - 6.0 + i * 5.0
		var off := fmod(_t * (4.0 + i * 2.0), w)
		for k in 3:
			var x := -w + off + k * w
			draw_rect(Rect2(x, y, w * 0.6, 4.0), Color(0.45, 0.45, 0.52, 0.045))
			draw_rect(Rect2(x + w * 0.5, y + 2.0, w * 0.35, 3.0), Color(0.45, 0.45, 0.52, 0.035))
	draw_rect(Rect2(0, ground + 14.0, w, h), LAND)


## Trees and the far wall, a shade lighter than the buildings.
func _far(w: float, ground: float, dx: float) -> void:
	var c := Color(0.040, 0.038, 0.048)
	var x := -20.0 + dx
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while x < w + 20.0:
		var th := rng.randf_range(10.0, 24.0)
		var tw := rng.randf_range(8.0, 16.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, ground), Vector2(x + tw / 2.0, ground - th), Vector2(x + tw, ground)]), c)
		x += tw * 0.7
	draw_rect(Rect2(0, ground - 5.0, w, 20.0), c)


## The chapel with its steeple, the long houses, the water tower and the fence.
func _near(w: float, ground: float, dx: float) -> void:
	var cx := floorf(w * 0.30) + dx
	# Long houses either side
	var houses := [
		Rect2(cx - 120.0, ground - 22.0, 70.0, 22.0),
		Rect2(cx + 44.0, ground - 18.0, 90.0, 18.0),
		Rect2(cx + 150.0, ground - 26.0, 56.0, 26.0),
		Rect2(cx - 190.0, ground - 16.0, 60.0, 16.0),
	]
	for r in houses:
		draw_rect(r, LAND)
		# a pitched roof
		draw_colored_polygon(PackedVector2Array([r.position, Vector2(r.position.x + r.size.x / 2.0, r.position.y - 8.0), Vector2(r.end.x, r.position.y)]), ROOF)
	# Lit windows, one of them failing
	for wnd in _windows:
		var r: Rect2 = houses[wnd[0]]
		var on := true
		if wnd[2] > 0.0:
			on = sin(_t * wnd[2]) > -0.6 and fmod(_t, 5.0) > 0.4
		if on:
			var p := Vector2(floorf(r.position.x + r.size.x * wnd[1]), r.position.y + 6.0)
			draw_rect(Rect2(p, Vector2(3, 4)), WINDOW)
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(5, 6)), Color(WINDOW, 0.15))
	# The chapel: a nave, a tower, a spire and a cross
	draw_rect(Rect2(cx - 40.0, ground - 30.0, 74.0, 30.0), LAND)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 42.0, ground - 30.0), Vector2(cx - 3.0, ground - 46.0), Vector2(cx + 36.0, ground - 30.0)]), ROOF)
	draw_rect(Rect2(cx - 10.0, ground - 66.0, 16.0, 66.0), LAND)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 12.0, ground - 66.0), Vector2(cx - 2.0, ground - 96.0), Vector2(cx + 8.0, ground - 66.0)]), LAND)
	draw_rect(Rect2(cx - 3.0, ground - 106.0, 2.0, 11.0), LAND)
	draw_rect(Rect2(cx - 6.0, ground - 103.0, 8.0, 2.0), LAND)
	# The bell opening, faintly lit by the moon, and the rose window, dark
	draw_rect(Rect2(cx - 5.0, ground - 60.0, 6.0, 8.0), Color(0.10, 0.10, 0.13))
	draw_circle(Vector2(cx - 2.0, ground - 22.0), 4.0, Color(0.05, 0.03, 0.03))
	# The water tower on the right
	var tx := cx + 230.0
	draw_rect(Rect2(tx, ground - 40.0, 2.0, 40.0), LAND)
	draw_rect(Rect2(tx + 18.0, ground - 40.0, 2.0, 40.0), LAND)
	draw_line(Vector2(tx, ground - 10.0), Vector2(tx + 20.0, ground - 30.0), LAND, 1.0)
	draw_line(Vector2(tx + 20.0, ground - 10.0), Vector2(tx, ground - 30.0), LAND, 1.0)
	draw_rect(Rect2(tx - 3.0, ground - 58.0, 26.0, 18.0), LAND)
	draw_colored_polygon(PackedVector2Array([Vector2(tx - 4.0, ground - 58.0), Vector2(tx + 10.0, ground - 66.0), Vector2(tx + 24.0, ground - 58.0)]), ROOF)
	# The fence along the front, post by post
	var x := fmod(dx, 9.0) - 9.0
	while x < w + 9.0:
		draw_rect(Rect2(x, ground + 2.0, 1.0, 9.0), LAND)
		draw_rect(Rect2(x - 1.0, ground + 1.0, 3.0, 1.0), LAND)
		x += 9.0
	draw_rect(Rect2(0, ground + 4.0, w, 1.0), LAND)
	draw_rect(Rect2(0, ground + 8.0, w, 1.0), LAND)

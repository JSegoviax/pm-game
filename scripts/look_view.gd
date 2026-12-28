extends Control
## A picture or a paper from the wall or the floor, as large as the screen shows it, with the words
## in a strip underneath and never over it (Jaime, Dec 28: "it should be below the full image of what
## the character is looking at"). hud.gd look_at() opens it, looks.gd says what's in it.
##
## The pictures are painted for this (tools/textures/closeups.py), WIDE x HIGH of the game's own
## pixels, and shown one for one: any other size would smear them. They are loaded when they are
## opened and let go when they're put away, so a night costs nothing for the ones nobody looks at.

const UI := preload("res://scripts/ui_skin.gd")
const FOLDER := "res://data/close/"
const WIDE := 304.0
const HIGH := 180.0
const FOOT := 12.0      # the row with the button on it
const ASIDE := 14.0      # how much of each side of the picture goes off into the dark
const TURN := 4.5       # seconds before a picture that has a second one changes to it

static var _index := {}

var picture := Rect2()   # where the picture is
var strip := Rect2()     # and the words under it (the tests hold one against the other)
var over := false        # what's in the frame hangs on its head
var words: Label
var foot: UI.PromptBar

var _tex: Texture2D
var _then: Texture2D
var _canvas := Rect2()   # what's inside the frame, in the picture's own pixels
var _t := 0.0


## The file for a line of looks.gd ("portrait_03"), or "" when there isn't one.
static func file(id: String) -> String:
	if _index.is_empty():
		_index = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "index.json"))
	var path: String = FOLDER + str(_index.same.get(id, id)) + ".png"
	return path if ResourceLoader.exists(path) else ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words = UI.label(self, "", Vector2.ZERO, Vector2(10, 10))
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot = UI.prompts(self, Vector2.ZERO, Vector2(10, FOOT))
	foot.color = UI.DIM
	visible = false


func open(id: String, text: String, on_its_head: bool) -> void:
	var path := file(id)
	_tex = load(path)
	var name_ := path.get_file().get_basename()
	var second := FOLDER + name_ + "_then.png"
	_then = load(second) if ResourceLoader.exists(second) else null
	var c: Array = _index.canvas.get(name_, [])
	_canvas = Rect2(c[0], c[1], c[2], c[3]) if c.size() == 4 else Rect2()
	over = on_its_head and _canvas.has_area()
	words.text = text
	_t = 0.0
	visible = true
	lay_out()


func shut() -> void:
	visible = false
	_tex = null
	_then = null


func _tall(w: float) -> float:
	return ThemeDB.fallback_font.get_multiline_string_size(words.text, HORIZONTAL_ALIGNMENT_CENTER, w, 8).y


## The picture in the middle at the top, the words under it, the button at the bottom.
func lay_out(scr: Vector2 = GameState.ui_size()) -> void:
	var w := clampf(scr.x - 12.0, 200.0, 380.0)
	var h := _tall(w)
	while w > 160.0 and _tall(w - 8.0) <= h:
		w -= 8.0   # as many lines, but even ones: no single word left over on the last
	# What's left over is shared out: above the picture, and round the words
	var spare := maxf(scr.y - HIGH - h - FOOT, 0.0)
	picture = Rect2(floorf((scr.x - WIDE) / 2.0), floorf(minf(spare * 0.25, 24.0)), WIDE, HIGH)
	var under := scr.y - FOOT - picture.end.y
	strip = Rect2(floorf((scr.x - w) / 2.0), picture.end.y + floorf(maxf(under - h, 0.0) / 2.0), w, h)
	words.position = strip.position
	words.size = strip.size
	foot.position = Vector2(strip.position.x, scr.y - FOOT - (2.0 if spare > 12.0 else 0.0))
	foot.size = Vector2(w, FOOT)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or _then == null:
		return
	_t += delta
	if _t >= TURN:
		_tex = _then
		_then = null
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _tex == null:
		return
	draw_texture_rect(_tex, picture, false)
	if over:
		var at := Rect2(picture.position + _canvas.position, _canvas.size)
		draw_set_transform(at.end, PI)
		draw_texture_rect_region(_tex, Rect2(Vector2.ZERO, at.size), _canvas)
		draw_set_transform(Vector2.ZERO)
	# The wall or the table goes off into the dark at each side
	for side: float in [-1.0, 1.0]:
		var edge := (picture.position.x if side < 0.0 else picture.end.x)
		for i in int(ASIDE):
			var x := edge + i if side < 0.0 else edge - 1.0 - i
			draw_rect(Rect2(x, picture.position.y, 1, HIGH), Color(0, 0, 0, pow(1.0 - i / ASIDE, 1.5)))

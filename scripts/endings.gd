extends CanvasLayer
## The screens at the end of a story: the Courier's front page, and the credits, which remember
## every reporter the office sent. Drawn over everything, and they run while the game is paused.

signal _pressed

const NightSky := preload("res://scripts/night_sky.gd")
const PAPER := Color(0.86, 0.82, 0.72)
const INK := Color(0.10, 0.09, 0.08)
const FADED := Color(0.32, 0.29, 0.25)

## Every ending, in the order the title counts them.
const ENDINGS := {
	"his_story": "The story he wanted",
	"expose": "The story that ran",
	"morning": "The morning rung in",
	"overturned": "The right way up",
}

## Who made the game. Change these lines to change the credits.
const MADE_BY := [
	["P.M.", ""],
	["A game by", "Jaime"],
	["Made with", "the Godot Engine"],
]
## The people who helped: each as they write their own name.
const SPECIAL_THANKS := ["charmingtoad", "Everdred"]

var _wait := false
var _ready_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20


func _process(delta: float) -> void:
	_ready_t -= delta


func _input(event: InputEvent) -> void:
	if not _wait or _ready_t > 0.0 or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		_wait = false
		get_viewport().set_input_as_handled()
		Sfx.play("paper", -4.0)
		_pressed.emit()


## Marks an ending as found, with the reporter who found it. Returns true the first time.
static func record(id: String) -> bool:
	if not GameState.meta.has("endings") or typeof(GameState.meta.endings) != TYPE_DICTIONARY:
		GameState.meta["endings"] = {}
	var first: bool = not GameState.meta.endings.has(id)
	if first:
		GameState.meta.endings[id] = int(GameState.meta.reporter)
	GameState.save_meta()
	return first


static func found() -> Array:
	var e = GameState.meta.get("endings", {})
	if typeof(e) != TYPE_DICTIONARY:
		return []
	# The compound turned over keeps its own file, erased once it's put right: what the story keeps
	# of its ending is this one word (overturned.gd _ending)
	return ENDINGS.keys().filter(func(id) -> bool: return e.has(id) or (id == "overturned" and GameState.meta.get("overturned_won", false)))


## The title's line about endings, or "" before any is found.
static func title_line() -> String:
	var f := found()
	if f.is_empty():
		return ""
	return "Endings found: %d of %d" % [f.size(), ENDINGS.size()]


# ---------------------------------------------------------------- the front page

const PAGE := Vector2(300, 224)
const PAGE_FOOT := 7.0     # clear paper under the last line
const COLUMN := 133.0

## Shows the Courier's front page and waits for a button. `headline` is one or two lines.
## Everything it says stays on the paper: when the story is long the lines close up, and when a
## great many reporters share the byline, `fewer` (how many to name -> the byline) names some and
## counts the rest. The credits name them all.
func front_page(headline: String, subhead: String, body: String, issue: int, byline := "", fewer := Callable(), photo: Texture2D = null, caption := "") -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var o := GameState.ui_offset()
	root.position = o
	var black := _rect(root, Color.BLACK, -o, GameState.ui_size())

	var w := PAGE.x
	var page := Control.new()
	page.name = "FrontPage"
	page.size = PAGE
	page.position = Vector2((320.0 - w) / 2.0, 4)
	page.pivot_offset = page.size / 2
	root.add_child(page)
	_rect(page, PAPER, Vector2.ZERO, page.size)
	_rect(page, PAPER.darkened(0.08), Vector2(0, 0), Vector2(w, 3))
	_label(page, "THE COURIER", 22, INK, Vector2(0, 6), w, HORIZONTAL_ALIGNMENT_CENTER)
	_rect(page, INK, Vector2(10, 34), Vector2(w - 20, 1))
	_label(page, "MONDAY EDITION", 6, FADED, Vector2(12, 36), 100, HORIZONTAL_ALIGNMENT_LEFT)
	_label(page, "No. %d" % (4000 + issue), 6, FADED, Vector2(w - 112, 36), 100, HORIZONTAL_ALIGNMENT_RIGHT)
	_rect(page, INK, Vector2(10, 45), Vector2(w - 20, 2))
	var head := _label(page, headline, 13, INK, Vector2(10, 49), w - 20, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 49.0 + _height(head) + 1.0
	var sub := _label(page, subhead, 8, FADED, Vector2(12, y), w - 24, HORIZONTAL_ALIGNMENT_CENTER)
	y += _height(sub) + 3.0
	if photo != null:   # across the middle of the page, with a rule round it
		var ph := Vector2(136, 68)
		_rect(page, INK, Vector2((w - ph.x) / 2.0 - 1, y - 1), ph + Vector2(2, 2))
		var shot := TextureRect.new()
		shot.name = "Photograph"
		shot.texture = photo
		shot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shot.size = ph
		shot.position = Vector2((w - ph.x) / 2.0, y)
		page.add_child(shot)
		y += ph.y + 2.0
		y += _height(_label(page, caption, 6, FADED, Vector2(12, y), w - 24, HORIZONTAL_ALIGNMENT_CENTER)) + 2.0
	# The byline (the true ending names everyone the paper sent), a rule, and the story in two columns
	var by := _label(page, byline, 6, INK, Vector2(12, y - 1), w - 24, HORIZONTAL_ALIGNMENT_CENTER)
	var left := _label(page, body, 7, INK, Vector2(12, 0), COLUMN, HORIZONTAL_ALIGNMENT_LEFT)
	var right := _label(page, "", 7, INK, Vector2(w - 12 - COLUMN, 0), COLUMN, HORIZONTAL_ALIGNMENT_LEFT)
	_columns(left, right)
	var tall := maxf(_height(left), _height(right))
	var line := _line(left)
	var rows := roundi(tall / line)
	var named := byline.count(",") + 1
	var close := 0
	while true:
		var top := y + (_height(by) + 2.0 if byline != "" else 0.0) + 4.0
		if top + rows * line - (rows - 1) * close <= PAGE.y - PAGE_FOOT:
			break
		if close < 2:
			close += 1   # the letters are 9 of a line's 11 pixels, so two can go before they touch
		elif fewer.is_valid() and named > 0:
			named -= 1
			by.text = fewer.call(named)
		else:
			push_warning("The front page \"%s\" is too long for its paper" % headline)
			break
	if byline != "":
		y += _height(by) + 2.0
	_rect(page, INK, Vector2(10, y), Vector2(w - 20, 1))
	for l: Label in [left, right]:
		l.position.y = y + 4.0
		l.add_theme_constant_override("line_spacing", -close)
	_rect(page, INK.lerp(PAPER, 0.6), Vector2(w / 2.0, y + 4), Vector2(1, PAGE.y - PAGE_FOOT - y - 4))
	var hint := _label(root, "", 7, Color(0.62, 0.62, 0.66), Vector2(0, 230), 316, HORIZONTAL_ALIGNMENT_RIGHT)

	# It spins in, the way front pages do
	page.scale = Vector2(0.05, 0.05)
	page.rotation = -6.0
	page.modulate.a = 0.0
	Sfx.play("paper", -2.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(page, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(page, "rotation", 0.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(page, "modulate:a", 1.0, 0.3)
	await t.finished
	Sfx.play("bell", -14.0)
	await _wait_press(hint, 1.2)
	var out := create_tween()
	out.tween_property(root, "modulate:a", 0.0, 0.5)
	await out.finished
	black.queue_free()
	root.queue_free()


# ---------------------------------------------------------------- credits

## Rolls the credits: who made the game, every reporter the office sent, and who to thank.
## Hold a button to roll faster; it ends on its own.
func credits(closing: String) -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var o := GameState.ui_offset()
	root.position = o
	_rect(root, Color.BLACK, -o, GameState.ui_size())
	# The compound at night behind the names, with a shade over the sky so the text reads
	var night := NightSky.new()
	night.position = -o
	night.size = GameState.ui_size()
	root.add_child(night)
	_rect(root, Color(0, 0, 0, 0.30), -o, GameState.ui_size())
	# The names roll inside a window that stops just above the hint line, so they never cross it
	var clip := Control.new()
	clip.position = Vector2(0, -o.y)
	clip.size = Vector2(320, GameState.ui_size().y - 16.0)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(clip)
	var roll := Control.new()
	clip.add_child(roll)
	var y := 0.0
	for pair in MADE_BY:
		if pair[1] == "":
			_label(roll, pair[0], 24, Color(0.92, 0.90, 0.86), Vector2(0, y), 320, HORIZONTAL_ALIGNMENT_CENTER)
			y += 44.0
		else:
			_label(roll, pair[0], 7, Color(0.62, 0.62, 0.66), Vector2(0, y), 320, HORIZONTAL_ALIGNMENT_CENTER)
			_label(roll, pair[1], 10, Color(0.92, 0.90, 0.86), Vector2(0, y + 10), 320, HORIZONTAL_ALIGNMENT_CENTER)
			y += 36.0
	y += 24.0
	_label(roll, "THE REPORTERS", 9, Color(0.90, 0.76, 0.45), Vector2(0, y), 320, HORIZONTAL_ALIGNMENT_CENTER)
	y += 18.0
	for line in reporter_lines():
		_label(roll, line, 7, Color(0.80, 0.78, 0.74), Vector2(0, y), 320, HORIZONTAL_ALIGNMENT_CENTER)
		y += 11.0
	y += 24.0
	_label(roll, "SPECIAL THANKS", 9, Color(0.90, 0.76, 0.45), Vector2(0, y), 320, HORIZONTAL_ALIGNMENT_CENTER)
	y += 18.0
	for who: String in SPECIAL_THANKS:
		_label(roll, who, 10, Color(0.92, 0.90, 0.86), Vector2(0, y), 320, HORIZONTAL_ALIGNMENT_CENTER)
		y += 15.0
	y += 30.0
	var last := _label(roll, closing, 9, Color(0.92, 0.90, 0.86), Vector2(30, y), 260, HORIZONTAL_ALIGNMENT_CENTER)
	last.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in roll.get_children():
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 1)
	var height := y + 40.0
	var start := clip.size.y
	roll.position.y = start
	var hint := _label(root, "", 7, Color(0.5, 0.5, 0.54), Vector2(0, 240.0 + o.y - 12.0), 316.0 + o.x, HORIZONTAL_ALIGNMENT_RIGHT)
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hint.add_theme_constant_override("shadow_offset_x", 1)
	hint.add_theme_constant_override("shadow_offset_y", 1)
	var stop := -(height - 150.0) + o.y   # the closing line rests mid-screen
	while roll.position.y > stop:
		var fast := Input.is_action_pressed("interact") or Input.is_action_pressed("run")
		hint.text = "" if fast else "Hold to roll faster"
		roll.position.y -= get_process_delta_time() * (90.0 if fast else 18.0)
		night.drift = clampf((start - roll.position.y) / maxf(start - stop, 1.0), 0.0, 1.0)
		await get_tree().process_frame
	roll.position.y = stop
	await _wait_press(hint, 0.8)
	var out := create_tween()
	out.tween_property(root, "modulate:a", 0.0, 0.8)
	await out.finished
	root.queue_free()


## One line per reporter: who they were, where they were last seen, how long they lasted.
static func reporter_lines() -> Array:
	var out := []
	for s in GameState.meta.get("history", []):
		var t := int(float(s.get("time", 0.0)))
		var cause := str(s.get("cause", ""))
		var fate := "last seen in " + cause.trim_prefix("caught in ") if cause.begins_with("caught in ") else cause
		var who := str(s.get("name", "")) if str(s.get("name", "")) != "" else GameState.reporter_name(int(s.get("reporter", 0)))
		out.append("%s   %s   %d:%02d" % [who, fate, t / 60, t % 60])
	return out


# ---------------------------------------------------------------- helpers

func _wait_press(hint: Label, delay: float) -> void:
	_ready_t = delay
	_wait = true
	while _ready_t > 0.0:
		await get_tree().process_frame
	hint.text = "Press any button" if _wait else ""
	if _wait:
		await _pressed
	hint.text = ""


## Splits the story in `left` over the two columns, at the word that leaves them most nearly level
## with the left one no shorter.
func _columns(left: Label, right: Label) -> void:
	var words := left.text.split(" ")
	var n := words.size() / 2
	for k in range(n, words.size()):
		left.text = " ".join(words.slice(0, k))
		right.text = " ".join(words.slice(k))
		if _height(left) >= _height(right):
			break


## One line of a label's text, in pixels.
func _line(l: Label) -> float:
	return l.get_theme_font("font").get_height(l.get_theme_font_size("font_size"))


## How tall a wrapped label's text is.
func _height(l: Label) -> float:
	var font := l.get_theme_font("font")
	var px := l.get_theme_font_size("font_size")
	return font.get_multiline_string_size(l.text, l.horizontal_alignment, l.custom_minimum_size.x, px).y


func _rect(parent: Control, color: Color, pos: Vector2, size: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = pos
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _label(parent: Control, text: String, size: int, color: Color, pos: Vector2, width: float, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	l.horizontal_alignment = align
	l.text = text
	l.position = pos
	l.size = Vector2(width, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

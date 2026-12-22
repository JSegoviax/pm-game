extends RefCounted
## A face that moves: the mouth that goes with a line on the screen, the eyelids, the brows and the
## jaw. Every person built in character_model.gd has one (`model.face`).
##
## It works the way the PS1's faces did: the picture of the face is repainted, a handful of pixels
## at a time (the mouth, the eyes), and under it a jaw really drops, so a mouth reads from the side
## as well as from the front. The painted face is the one at rest; everything else is worked out
## from it, so a beard, a mustache or a pair of glasses stays where it was.
##
## There are no voices in P.M., so the mouth goes by the words: speak() reads the line and lays out
## what the lips do letter by letter, at the pace of speech, resting at the commas and the full
## stops. Only what stands between quote marks is said out loud; the rest of a line ("He taps the
## glass.") is a pause. Nothing here is random: the same line always moves the same way.

const R := Rect2i(64, 0, 64, 40)          # the head's patch of the texture (character_model.gd R_HEAD)
const MOUTH := Rect2i(22, 26, 21, 8)      # the parts of it that are repainted
const EYES := Rect2i(24, 10, 16, 9)

const LETTER := 1.0 / 15.0     # how long a letter lasts, spoken
const COMMA := 0.20
const STOP := 0.38
const ASIDE := 0.55            # words outside the quote marks: what they do, not what they say
const HOLD := 0.075            # a mouth keeps a shape at least this long, or it only flickers

## What the lips do for a letter, and how far the jaw drops with it.
const SHAPES := {"a": ["open", 1.0], "e": ["wide", 0.55], "i": ["wide", 0.5], "y": ["wide", 0.4], "o": ["round", 0.75],
	"u": ["round", 0.5], "w": ["round", 0.35], "m": ["", 0.0], "b": ["", 0.0], "p": ["", 0.0], "f": ["part", 0.12],
	"v": ["part", 0.12], "l": ["part", 0.35], "r": ["part", 0.3], "h": ["part", 0.4]}

var blinks := true       # false: the members, who "haven't blinked once"
var singing := false     # a mouth that never stops: the choir
var closed := false      # eyes shut, and they stay shut
var smile := false       # the wide fixed grin of the turned: it opens, but it never goes
var open := 0.0          # how far the jaw is down just now, 0 to 1
var stress := 0.0        # a beat of the voice, dying away: the head and hands go with it
var stresses := 0        # how many there have been in this line
var shape := ""          # the mouth on the face just now ("" at rest)
var lids := 0            # 0 open, 1 half, 2 shut
var brow := 0            # 1 raised

var _img: Image
var _tex: ImageTexture
var _skin := Color.WHITE
var _brow := Color.BLACK
var _turned := false
var _half := 0           # half the width of the grin
var _rest_mouth: Image
var _rest_eyes: Image
var _mouths := {}        # shape -> its picture, painted the first time it's needed
var _eyes := {}
var _line: Array = []    # [when it starts, shape, how open, a beat (0 or 1), brow]
var _at := 0
var _t := 0.0
var _len := 0.0
var _goal := 0.0
var _since := 0.0
var _next_blink := 2.0
var _blink := -1.0
var _n := 0
var _offset := 0.0


## `grin` is the half-width of a turned one's smile, 0 for a plain mouth.
func setup(img: Image, tex: ImageTexture, skin: Color, brow_c: Color, turned: bool, grin: int, seed_: float) -> void:
	_img = img
	_tex = tex
	_skin = skin
	_brow = brow_c.darkened(0.25)
	_turned = turned
	_half = grin
	smile = grin > 0
	_offset = seed_
	_next_blink = 0.8 + fposmod(seed_ * 1.7, 3.0)
	at_rest()


## The face as it is painted now becomes the one at rest (character_model.gd stop_smiling).
func at_rest() -> void:
	_rest_mouth = _img.get_region(Rect2i(R.position + MOUTH.position, MOUTH.size))
	_rest_eyes = _img.get_region(Rect2i(R.position + EYES.position, EYES.size))
	_mouths = {"": _rest_mouth}
	_eyes = {"0:0": _rest_eyes}
	shape = ""
	lids = 0
	brow = 0


## Says `text`: the mouth starts, and runs for as long as it takes to say. Returns how long that is
## (0 when nothing in it is said out loud).
func speak(text: String) -> float:
	_line = timeline(text)
	_at = 0
	_t = 0.0
	stresses = 0
	_len = float(_line[-1][0]) if not _line.is_empty() else 0.0
	return _len


## Leaves something on the face for good: `at` is a list of points on the head's patch of the
## texture (the mouth is about (32, 28), the eyes (27, 15) and (36, 15)).
func stain(at: Array, color: Color) -> void:
	for p: Vector2i in at:
		_img.set_pixelv(R.position + p, color)
		for part: Array in [[MOUTH, _mouths], [EYES, _eyes]]:
			if (part[0] as Rect2i).has_point(p):
				for im: Image in part[1].values():
					im.set_pixelv(p - (part[0] as Rect2i).position, color)
	_tex.update(_img)


func hush() -> void:
	_line = []
	_goal = 0.0


## Straight back to the face at rest, whatever it was doing (a body going down, a smile painted out).
func settle() -> void:
	hush()
	open = 0.0
	stress = 0.0
	_blink = -1.0
	if shape != "" or lids != 0 or brow != 0:
		_show("", 0, 0)


func speaking() -> bool:
	return not _line.is_empty()


## What the lips do through `text`: [[seconds, shape, how open, a beat, a raised brow], ...], the
## last one the mouth coming to rest.
static func timeline(text: String) -> Array:
	var out: Array = []
	var quoted := text.contains("\"")
	var aloud := not quoted
	if not quoted:
		return out      # nobody says it: it's what the reporter sees
	var t := 0.12
	var held := -1.0
	var word := 0
	var asking := false
	var said := false
	var low := text.to_lower()
	for i in low.length():
		var c := low[i]
		if c == "\"":
			aloud = not aloud
			word = 0
			if aloud:
				asking = _asks(low, i + 1)
			else:
				out.append([t, "", 0.0, 0, 0])
				held = t
				t += ASIDE if i < low.length() - 2 and said else 0.0
			continue
		if not aloud:
			continue
		if c in ".!?:;":
			out.append([t, "", 0.0, 0, 0])
			held = t
			t += STOP
			word = 0
			asking = _asks(low, i + 1)
			continue
		if c == ",":
			out.append([t, "part", 0.08, 0, 0])
			held = t
			t += COMMA
			word = 0
			continue
		if c == " " or c == "'" or c == "-":
			word = 0 if c == " " else word
			t += LETTER * (0.6 if c == " " else 0.0)
			continue
		said = true
		word += 1
		var digit := c >= "0" and c <= "9"
		var what: Array = SHAPES.get(c, ["part", 0.18])
		if digit:
			what = [["round", "open", "round", "wide", "open", "wide", "part", "open", "wide", "wide"][int(c)], 0.7]
		# A beat falls on the first vowel of a word of some length
		var beat := 1 if digit or (c in "aeiou" and word <= 3 and _word_length(low, i) >= 4 and not _beat_in_word(out, t, word)) else 0
		var wait := LETTER * (3.2 if digit else 1.0)
		# Letters too quick for a mouth run together: the more open of the two is what's seen
		if held >= 0.0 and t - held < HOLD and not out.is_empty() and what[1] <= out[-1][2] and what[1] > 0.0:
			out[-1][3] = maxi(int(out[-1][3]), beat)
			t += wait
			continue
		if held >= 0.0 and t - held < HOLD and not out.is_empty() and float(out[-1][2]) > 0.0 and what[1] > 0.0:
			beat = maxi(beat, int(out[-1][3]))
			out.pop_back()
			t = held
		out.append([t, what[0], what[1], beat, 1 if asking else 0])
		held = t
		t += wait
		if digit:
			out.append([t - wait * 0.4, "part", 0.15, 0, 1 if asking else 0])   # said as a word: open, and to
	if not said:
		return []
	out.append([t + 0.05, "", 0.0, 0, 0])
	return out


static func _asks(low: String, from: int) -> bool:
	for i in range(from, low.length()):
		if low[i] == "?":
			return true
		if low[i] in ".!\"":
			return false
	return false


static func _word_length(low: String, at: int) -> int:
	var a := at
	while a > 0 and low[a - 1] >= "a" and low[a - 1] <= "z":
		a -= 1
	var b := at
	while b < low.length() - 1 and low[b + 1] >= "a" and low[b + 1] <= "z":
		b += 1
	return b - a + 1


static func _beat_in_word(out: Array, t: float, word: int) -> bool:
	for i in range(out.size() - 1, -1, -1):
		if t - float(out[i][0]) > LETTER * word:
			return false
		if int(out[i][3]) == 1:
			return true
	return false


## Moves the face on. Returns true when the picture of it changed.
func tick(delta: float) -> bool:
	stress = maxf(0.0, stress - delta * 3.2)
	_since += delta
	var want := shape
	var want_brow := 0
	if not _line.is_empty():
		_t += delta
		while _at < _line.size() and _t >= float(_line[_at][0]):
			var now: Array = _line[_at]
			want = str(now[1])
			_goal = float(now[2])
			if int(now[3]) == 1:
				stress = 1.0
				stresses += 1
			_at += 1
		want_brow = int(_line[clampi(_at - 1, 0, _line.size() - 1)][4]) if not _turned else 0
		if _at >= _line.size():
			_line = []
			_goal = 0.0
			want = ""
	elif singing:
		# Long vowels, one after another, each mouth in its own time
		_t += delta
		var beat := fposmod(_t * 0.55 + _offset, 3.0)
		want = ["round", "open", "round"][int(beat)]
		_goal = [0.55, 0.9, 0.7][int(beat)] * (0.55 + 0.45 * sin(PI * fposmod(beat, 1.0)))
	else:
		want = ""
		_goal = 0.0
	open = lerpf(open, _goal, 1.0 - exp(-delta * 26.0))
	if open < 0.004 and _goal == 0.0:
		open = 0.0

	var want_lids := 0
	if blinks:
		_next_blink -= delta
		if _next_blink <= 0.0:
			# Every few seconds, and now and then twice
			_n += 1
			var k := fposmod(sin(float(_n) * 12.9898 + _offset) * 43758.5453, 1.0)
			_next_blink = 0.34 if k < 0.16 else 2.0 + k * 3.4
			_blink = 0.0
		if _blink >= 0.0:
			_blink += delta
			want_lids = 1 if _blink < 0.05 else (2 if _blink < 0.12 else 1)
			if _blink > 0.17:
				_blink = -1.0
				want_lids = 0
	if closed:
		want_lids = 2
	if want == shape and want_lids == lids and want_brow == brow:
		return false
	_show(want, want_lids, want_brow)
	return true


func _show(mouth: String, l: int, b: int) -> void:
	if mouth != shape:
		if not _mouths.has(mouth):
			_mouths[mouth] = _paint_mouth(mouth)
		_img.blit_rect(_mouths[mouth], Rect2i(Vector2i.ZERO, MOUTH.size), R.position + MOUTH.position)
	if l != lids or b != brow:
		var key := "%d:%d" % [l, b]
		if not _eyes.has(key):
			_eyes[key] = _paint_eyes(l, b)
		_img.blit_rect(_eyes[key], Rect2i(Vector2i.ZERO, EYES.size), R.position + EYES.position)
	shape = mouth
	lids = l
	brow = b
	_tex.update(_img)


# ---------------------------------------------------------------- the pictures

## A row of one patch, in the head's own columns and rows.
func _row(im: Image, part: Rect2i, x0: int, x1: int, y: int, c: Color, a := 1.0) -> void:
	for x in range(x0, x1 + 1):
		var at := Vector2i(x, y) - part.position
		if at.x < 0 or at.y < 0 or at.x >= part.size.x or at.y >= part.size.y:
			continue
		im.set_pixelv(at, c if a >= 1.0 else im.get_pixelv(at).lerp(c, a))


func _paint_mouth(what: String) -> Image:
	var im: Image = _rest_mouth.duplicate()
	var inner := Color(0.13, 0.03, 0.04)
	var teeth := Color(0.88, 0.85, 0.77)
	var tongue := Color(0.52, 0.20, 0.20)
	if smile:
		# The grin parts: the teeth above stay where they are, the ones below go with the jaw
		var red := Color(0.40, 0.04, 0.05)
		var low := Color(0.74, 0.70, 0.58)
		var h: int = maxi(1, _half - 1 - (3 if what == "round" else (1 if what == "open" else 0)))
		var deep := 1 if what == "part" else 2
		for i in deep:
			_row(im, MOUTH, 32 - h, 31 + h, 29 + i, inner)
		if h > 2:
			for x in range(32 - h + 1, 31 + h):
				_row(im, MOUTH, x, x, 29 + deep, low if x % 2 == 0 else low.darkened(0.18))
			_row(im, MOUTH, 32 - h, 32 - h, 29 + deep, red)
			_row(im, MOUTH, 31 + h, 31 + h, 29 + deep, red)
		_row(im, MOUTH, 32 - h + 1, 30 + h, 30 + deep, red)
		return im
	var lip := _skin.lerp(Color(0.58, 0.26, 0.25), 0.45)
	var top := lip.darkened(0.22)
	match what:
		"part":
			_row(im, MOUTH, 29, 34, 28, top)
			_row(im, MOUTH, 30, 33, 29, inner)
			_row(im, MOUTH, 30, 33, 30, lip)
		"wide":
			_row(im, MOUTH, 28, 35, 28, top)
			_row(im, MOUTH, 29, 34, 29, teeth)
			_row(im, MOUTH, 28, 28, 29, top)
			_row(im, MOUTH, 35, 35, 29, top)
			_row(im, MOUTH, 29, 34, 30, inner)
			_row(im, MOUTH, 30, 33, 31, lip)
		"open":
			_row(im, MOUTH, 29, 34, 28, top)
			_row(im, MOUTH, 28, 35, 29, top)
			_row(im, MOUTH, 29, 34, 29, teeth)
			_row(im, MOUTH, 28, 35, 30, top)
			_row(im, MOUTH, 29, 34, 30, inner)
			_row(im, MOUTH, 29, 34, 31, inner)
			_row(im, MOUTH, 30, 33, 31, tongue)
			_row(im, MOUTH, 30, 33, 32, lip)
		"round":
			_row(im, MOUTH, 30, 33, 28, top)
			for y in [29, 30]:
				_row(im, MOUTH, 29, 34, y, top)
				_row(im, MOUTH, 30, 33, y, inner)
			_row(im, MOUTH, 30, 33, 31, lip)
	return im


func _paint_eyes(l: int, b: int) -> Image:
	var im: Image = _rest_eyes.duplicate()
	var lid := _skin.darkened(0.22 if not _turned else 0.34)
	var lash := _skin.darkened(0.62)
	for x0: int in [26, 34]:
		if l == 1:
			_row(im, EYES, x0, x0 + 3, 15, lid)
			if not _turned:
				_row(im, EYES, x0, x0 + 3, 16, lash, 0.55)
		elif l == 2:
			_row(im, EYES, x0, x0 + 3, 15, lid)
			_row(im, EYES, x0, x0 + 3, 16, lash)
		if b == 1:
			# The brow, a row higher: the skin it leaves shows
			var a := x0 - 1 if x0 < 32 else x0
			for x in range(a, a + 5):
				_row(im, EYES, x, x, 12, _skin.darkened(0.03))
				_row(im, EYES, x, x, 11, _brow)
	return im

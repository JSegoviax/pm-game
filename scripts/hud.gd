extends CanvasLayer
## On-screen text: messages, prompts, condition, version, performance stats,
## tutorial hints, menus. Shows keyboard or gamepad buttons depending on what you last used.

signal _picked(index: int)

const UI := preload("res://scripts/ui_skin.gd")
const LOOK_VIEW := preload("res://scripts/look_view.gd")
const Voices := preload("res://scripts/voices.gd")   # who is speaking

const KEYS := {
	"move": "W/S", "turn": "A/D", "run": "Shift", "interact": "E",
	"inventory": "Tab", "cancel": "Esc", "debug": "F3", "debug_menu": "F4 or `", "aim": "Q / Right-click",
	"fire": "E / Left-click", "pause": "Esc", "map": "M", "adjust": "A/D", "flag": "F9", "heal": "H", "mute": "N",
}
const PAD := {
	"move": "D-pad up/down", "turn": "D-pad left/right", "run": "B", "interact": "A",
	"inventory": "Y", "cancel": "B", "debug": "F3", "aim": "L2 / R1",
	"fire": "R2 / A", "pause": "Menu", "map": "L1 / View", "adjust": "Left/Right", "flag": "Pressing the right stick (R3)", "heal": "X",
}
## The web build's touch buttons (touch_controls.gd) are laid out like a pad, but have only these.
const TOUCH := {"aim": "R1", "fire": "A", "pause": "MENU", "map": "MAP"}
## In a browser the controller can be anyone's, and its buttons are called what's printed on it.
## (On the Deck Steam stands in front of the real one, so its own names are always right.)
const PADS := {
	"xbox": {"aim": "LT / RB", "fire": "RT / A", "map": "LB / View"},
	"playstation": {"run": "Circle", "interact": "Cross", "inventory": "Triangle", "cancel": "Circle",
		"fire": "R2 / Cross", "pause": "Options", "map": "L1 / Share", "heal": "Square"},
	"switch": {"run": "A", "interact": "B", "inventory": "X", "cancel": "A", "aim": "ZL / R",
		"fire": "ZR / B", "pause": "Plus", "map": "L / Minus", "heal": "Y"},
}
const TEXT := Color(0.92, 0.90, 0.86)
const GOLD := Color(0.90, 0.76, 0.45)
const DIM := Color(0.62, 0.62, 0.66)
const TOLD := Color(0.66, 0.71, 0.78)   # the narration: cooler and quieter than what people say

var pad := false
var pad_kind := ""            # which maker's names the controller's buttons have ("" is the Deck's; see kind_of_pad)

var _flash: ColorRect
var _fade: ColorRect
var _message: Label
var _who: Label          # who is saying it, over the line
var _held_who: Label
var _told: _Told         # the narration inside a spoken line, drawn over it in its own color
var _prompt: UI.PromptBar   # what you can do here, bottom right: key caps and buttons drawn
var _condition: Label
var _version: Label
var _debug: Label
var _weapon: Label
var _hint: Label
var _menu: ColorRect
var _menu_title: Label
var _menu_sub: Label
var _menu_opts: Label        # everything the menu says, in one place (read by tests); not drawn
var _menu_panel: Control
var _menu_rule: Control
var _menu_rows: Array = []
var _menu_bar: ColorRect
var _menu_up: Label
var _menu_down: Label
var _menu_help: Control
var _look: Control           # a picture you've stopped at, large (look_view.gd)
var _look_done := false      # it was clicked or tapped
var _menu_logo_line: Label
var _menu_big := false
var _relayout_due := false
## The size of the last plain menu, kept when the same menu comes straight back (_layout_menu)
var _menu_hold := {}
var _skyline: Control        # the compound at night, behind the title screen
var _menu_first := 0         # the first option row shown, when there are more than fit
var _menu_fit := 0           # how many option rows fit
var _menu_layout := {}
var _menu_closed_at := -100000

var _message_t := 0.0
var _message_age := 0.0      # how long the line has been up, for its fade in
var subject: Node3D          # who mustn't be written over: the reporter (main.gd)
var _held_band: Control      # the same behind a kept line that went to the top of the screen
var _held_up := false        # two lines at once would cover the reporter: the kept one is up there
var _message_band: Control   # a soft dark band behind what's said, so it reads over a bright room
var _typing := false         # the line types itself out (the opening, the night's caption)
var _typed := 0.0            # letters typed so far
const TYPE_SPEED := 45.0     # letters a second
const TYPE_STEP := 0.05      # and never more than this much time at once: a frame that takes half a second (a new scene's first one) doesn't put the whole line up
var _cond_t := 0.0
var _hint_persist := ""
var _hint_temp := ""
var _hint_temp_t := 0.0
var _debug_on := false
var _debug_t := 0.0
var _vp_rid: RID

var _choice_active := false
var _white: ColorRect          # white_out
var _white_t: Tween
var _overlay := false   # a full screen of its own (the item screen) is up: play text stays hidden
var _options: Array = []
var _sel := 0
var _allow_cancel := true
var _arm := 0
## Set while a menu has values to change with left/right (Settings): called with the selected
## row and -1 or 1, returns the new option labels.
var adjuster := Callable()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	# The Steam Deck's own controls count as a pad, so its buttons show from the first screen
	pad = not Input.get_connected_joypads().is_empty()
	for id in Input.get_connected_joypads():
		_know_pad(id)
	Input.joy_connection_changed.connect(func(device: int, connected: bool) -> void:
		pad = connected or not Input.get_connected_joypads().is_empty()
		if connected:
			_know_pad(device))

	_flash = _rect(Color(0.6, 0, 0, 0))
	_white = _rect(Color(1, 1, 1, 0))
	_fade = _rect(Color(0, 0, 0, 0))

	_message_band = _Band.new()
	_message_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_message_band)
	_held_band = _Band.new()
	_held_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_held_band)
	_message = _label(10, HORIZONTAL_ALIGNMENT_CENTER)
	_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.offset_left = 16
	_message.offset_right = -16
	_message.offset_bottom = -16

	_told = _Told.new()
	_told.label = _message
	_told.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_told.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.add_child(_told)

	_who = _name_label(UI.BRASS)
	_held_who = _name_label(UI.BRASS.darkened(0.3))

	_held = _label(10, HORIZONTAL_ALIGNMENT_CENTER, DIM)
	_held.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_held.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_held.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_held.offset_left = 16
	_held.offset_right = -16

	_card = _label(10, HORIZONTAL_ALIGNMENT_CENTER, UI.BRASS)
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.offset_left = 24
	_card.offset_right = -24
	_card.visible = false

	_prompt = UI.prompts(self, Vector2.ZERO, Vector2(10, 12), 2)
	_prompt.color = GOLD
	_prompt.shadow = true
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_prompt.offset_left = -260
	_prompt.offset_right = -6
	_prompt.offset_top = -15
	_prompt.offset_bottom = -3

	_weapon = _label(9, HORIZONTAL_ALIGNMENT_LEFT, GOLD)
	_weapon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_weapon.offset_left = 6
	_weapon.offset_right = 200
	_weapon.offset_top = -14
	_weapon.offset_bottom = -2

	_condition = _label(10, HORIZONTAL_ALIGNMENT_LEFT)
	_condition.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_condition.offset_left = 6
	_condition.offset_top = 4

	_version = _label(7, HORIZONTAL_ALIGNMENT_RIGHT, DIM)
	_version.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_version.offset_left = -120
	_version.offset_right = -4
	_version.offset_top = 2
	_version.text = "P.M. v" + GameState.VERSION

	_debug = _label(7, HORIZONTAL_ALIGNMENT_RIGHT, DIM)
	_debug.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_debug.offset_left = -120
	_debug.offset_right = -4
	_debug.offset_top = 12

	_hint = _label(8, HORIZONTAL_ALIGNMENT_CENTER, GOLD)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.offset_left = -95
	_hint.offset_right = 95
	_hint.offset_top = 22

	_menu = _rect(Color(0, 0, 0, 0.75))
	_menu.visible = false
	var shade := _Vignette.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(shade)
	_skyline = _Skyline.new()
	_skyline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skyline.visible = false
	_menu.add_child(_skyline)
	_menu_panel = UI.frame(_menu, Vector2.ZERO, Vector2(10, 10))
	_menu_title = _label(16, HORIZONTAL_ALIGNMENT_CENTER, UI.BRASS, _menu)
	_menu_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_logo_line = _label(8, HORIZONTAL_ALIGNMENT_CENTER, UI.BLOOD.lightened(0.15), _menu)
	_menu_rule = UI.rule(_menu, Vector2.ZERO, 10)
	_picture_frame = UI.frame(_menu, Vector2.ZERO, Vector2(10, 10))
	_picture_frame.visible = false
	_menu_sub = _label(8, HORIZONTAL_ALIGNMENT_CENTER, DIM, _menu)
	_menu_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_bar = ColorRect.new()
	_menu_bar.color = Color(UI.BRASS, 0.16)
	_menu_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(_menu_bar)
	for i in 14:
		var r := _label(8, HORIZONTAL_ALIGNMENT_CENTER, UI.INK, _menu)
		r.clip_text = true
		_menu_rows.append(r)
	_menu_up = _label(8, HORIZONTAL_ALIGNMENT_CENTER, UI.BRASS, _menu)
	_menu_up.text = "▲"
	_menu_down = _label(8, HORIZONTAL_ALIGNMENT_CENTER, UI.BRASS, _menu)
	_menu_down.text = "▼"
	_menu_help = UI.prompts(_menu, Vector2.ZERO, Vector2(10, 12))
	_menu_opts = _label(8, HORIZONTAL_ALIGNMENT_CENTER, TEXT, _menu)
	_menu_opts.visible = false

	# The screen can change size while a menu is up: the Steam Deck can start the game on a
	# bigger screen and then hand it the Deck's own 1280x800. The menu is laid out again for it.
	get_viewport().size_changed.connect(_screen_changed)

	_debug_on = bool(GameState.settings.get("show_stats", false))
	_sound_was = GameState.settings.sound
	GameState.settings_saved.connect(_on_settings_saved)
	_vp_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)


func _rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(r)
	return r


func _label(size: int, align: HorizontalAlignment, color := TEXT, parent: Node = null) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	(parent if parent != null else self).add_child(l)
	return l


func _name_label(color: Color) -> Label:
	var l := _label(10, HORIZONTAL_ALIGNMENT_CENTER, color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -40
	l.visible = false
	return l


# ---------------------------------------------------------------- public

## Replaces {interact}, {run} and so on with the right key or button name.
func keys(text: String) -> String:
	var map := PAD if pad else KEYS
	if touching():
		map = map.merged(TOUCH, true)
	elif pad and PADS.has(pad_kind):
		map = map.merged(PADS[pad_kind], true)
	for k in map:
		text = text.replace("{%s}" % k, map[k])
	return text


## The buttons take the names of the controller that was just used.
func _know_pad(device: int) -> void:
	if OS.has_feature("web"):
		pad_kind = kind_of_pad(Input.get_joy_name(device))


## Whose controller this is, from the name the browser gives it ("DualSense Wireless Controller
## (STANDARD GAMEPAD Vendor: 054c Product: 0ce6)"). "" when it's anyone else's.
static func kind_of_pad(joy_name: String) -> String:
	var s := joy_name.to_lower()
	for k in [["playstation", ["054c", "dualsense", "dualshock", "playstation"]], ["switch", ["057e", "pro controller", "joy-con", "nintendo"]],
			["xbox", ["045e", "xbox", "xinput", "x-box"]]]:
		for w: String in k[1]:
			if s.contains(w):
				return k[0]
	return ""


## Whether a direction walks that way on the screen (true) or it's tank controls, for whatever is
## in the player's hands (player.gd direct_input).
func walks_direct() -> bool:
	return not touching() and bool(GameState.settings.get("direct_move" if pad else "direct_keys", false))


## Whether the game is being played with the on-screen buttons.
func touching() -> bool:
	var t := get_node_or_null("/root/TouchControls")
	return pad and t != null and t.shown


## How long a line takes to read: a beat to find it, then about sixteen letters a second.
static func read_time(text: String) -> float:
	return 0.9 + text.length() / 16.0


const HOLD_OVER := 44    # a line longer than this many letters is worth finishing
const HOLD_ROOM := 190   # letters on screen at most, kept line and new line together

## Says a line at the bottom of the screen. `seconds` is the least it stays: a line always gets
## the time it takes to read. A long line that hasn't had that time yet when the next one
## arrives isn't cut off: it moves up and stays, dimmer, until it has been read.
##
## `who` is whoever says it, when it's something said out loud: a resident, "reporter", or a
## speaker of data/story/lines.json (voices.gd). Their name stands over the line. A line with
## nothing between quote marks is the narration: no name, and a color of its own.
func show_message(text: String, seconds := 2.5, who: Variant = null) -> void:
	var shown := keys(text)
	var said := Voices.spoken(shown)
	var name_ := Voices.name_of(who) if said or who in Voices.WRITTEN else ""
	if text != "":
		GameState.log_event("message", {"text": shown, "who": name_} if name_ != "" else {"text": shown})
		if said and name_ == "" and not (who is String and who == "note"):   # (a note says whose it is itself)
			unnamed.append(shown)
		Voices.learn(shown)
	if shown == "" or seconds <= 0.0:
		_held.text = ""   # cleared on purpose, or dialogue: nothing lingers
		_held_t = 0.0
	elif shown != _message.text and _message.text != "" and _message_t > 0.0 and not _typing:
		var need := minf(read_time(_message.text), _message_age + _message_t)
		if _message.text.length() > HOLD_OVER and _message_age < need \
				and _message.text.length() + shown.length() <= HOLD_ROOM:
			_held.text = _message.text
			_held_who.text = _who.text
			_held_t = need - _message_age
		elif _held.text.length() + shown.length() > HOLD_ROOM:
			_held.text = ""
			_held_t = 0.0
	if shown == _held.text:
		_held.text = ""
		_held_t = 0.0
	if shown != "" and seconds > 0.0:
		seconds = maxf(seconds, read_time(shown))
	if shown != _message.text:
		_message_age = 0.0
	_message.text = shown
	_who.text = name_
	_message_t = seconds
	_typing = false
	_message.visible_characters = -1
	_message.add_theme_color_override("font_color", TEXT if said else TOLD)
	spoke.emit(who, shown)


## Someone says a line, or (with "" for the line) nobody says anything any more: main.gd moves
## the mouth of whoever it is.
signal spoke(who: Variant, text: String)
## Lines said out loud that nobody was named for: there should be none (tests/test_voices.gd).
var unnamed: Array = []


## The name over the line on the screen now ("" for the narration, or no line).
func speaker_text() -> String:
	return _who.text if _message.text != "" else ""


## The line that was kept on screen to be finished, if any (see show_message).
func held_text() -> String:
	return _held.text


## The night's opening caption: typed out in brass, then gone.
func show_caption(text: String, seconds := 4.5, who: Variant = null) -> void:
	show_message(text, seconds, who)
	type_out()
	_message.add_theme_color_override("font_color", UI.BRASS)


## The line on the screen types itself out, in its own color.
func type_out() -> void:
	_typing = true
	_message.visible_characters = 0
	_typed = 0.0


## Puts the rest of a line that's still typing up at once. False if there was nothing left to type.
func finish_typing() -> bool:
	if not _typing or _message.visible_characters < 0 or _message.text == "":
		return false
	_message.visible_characters = -1
	return true


## Shows one line of dialogue and waits until the player presses the action button.
## The game is paused while it's up, so slow readers never miss a line.
var talking := false

func say(text: String, who: Variant = null) -> void:
	talking = true
	show_message(text, 0.0, who)
	set_prompt("[{interact}] Continue")
	# Wait for the button to be let go (the press that started the talk, or the last line's),
	# then for a fresh press. Holding the button never skips lines.
	await get_tree().process_frame
	while Input.is_action_pressed("interact"):
		await get_tree().process_frame
	while not Input.is_action_pressed("interact"):
		await get_tree().process_frame
	_message.text = ""
	spoke.emit(null, "")
	set_prompt("")
	talking = false


## The weapon readout in the bottom-left corner, shown while aiming.
func set_weapon(text: String) -> void:
	_weapon.text = text


func set_prompt(text: String) -> void:
	_prompt.text = keys(text)


func show_condition(c: String, seconds := 2.5) -> void:
	var colors := {"Fine": Color(0.55, 0.85, 0.5), "Caution": Color(0.95, 0.75, 0.3), "Danger": Color(0.95, 0.3, 0.25)}
	_condition.text = "Condition: " + c
	_condition.add_theme_color_override("font_color", colors.get(c, TEXT))
	_cond_t = seconds


## "Saved", small, in the top right beside the version number, for a second or so (autosave.gd). It never waits for
## anything and nothing waits for it.
var _saved: Label
var _saved_tween: Tween

func show_saved() -> void:
	if _saved == null:
		_saved = _label(8, HORIZONTAL_ALIGNMENT_RIGHT, UI.BRASS)
		_saved.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_saved.offset_top = 1
		_saved.offset_right = -10.0 - _version.get_theme_font("font").get_string_size(_version.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		_saved.offset_left = _saved.offset_right - 60.0
		_saved.text = "Saved"
	if _saved_tween and _saved_tween.is_valid():
		_saved_tween.kill()
	_saved.modulate.a = 0.0
	_saved_tween = create_tween()
	_saved_tween.tween_property(_saved, "modulate:a", 0.9, 0.2)
	_saved_tween.tween_interval(0.9)
	_saved_tween.tween_property(_saved, "modulate:a", 0.0, 0.5)


func flash() -> void:
	_flash.color.a = 0.55
	create_tween().tween_property(_flash, "color:a", 0.0, 0.6)


## A camera's flash in the reporter's eyes (stringer_boss.gd, and the flash gun): one, never a flicker.
## It comes up over a few frames and goes slowly. With Settings > Reduce flashing on it isn't white at
## all: the picture dims to grey, more slowly, and clears.
func white_out(strength: float, seconds: float) -> void:
	var calm: bool = GameState.settings.get("less_flash", false)
	if _white_t != null:
		_white_t.kill()
	_white.color = Color(0.30, 0.31, 0.33, 0.0) if calm else Color(0.93, 0.95, 0.96, 0.0)
	_white_t = create_tween()
	_white_t.tween_property(_white, "color:a", strength * (0.85 if calm else 0.95), 0.40 if calm else 0.10)
	_white_t.tween_interval(seconds * 0.25)
	_white_t.tween_property(_white, "color:a", 0.0, seconds * 0.75).set_trans(Tween.TRANS_SINE)


func fade(to_alpha: float, seconds: float) -> Tween:
	var t := create_tween()
	t.tween_property(_fade, "color:a", to_alpha, seconds)
	return t


func set_black(on: bool) -> void:
	_fade.color.a = 1.0 if on else 0.0


## A card in the middle of the black screen, for the moments the game is busy building: the
## night is being put together behind it, and the screen says where you're going meanwhile.
## It stays until hide_card().
var _held: Label         # a long line still being read while a newer one shows under it
var _held_t := 0.0
var _sound_was := true
var _sound_note: Label
var _sound_tween: Tween
var _card: Label
var _card_bar: ColorRect
var _card_fill: ColorRect
var _card_hold := -1.0   # seconds left before the card starts to go; under 0, it stays
var _card_fade := 0.8

func show_card(text: String) -> void:
	if text != "":
		GameState.log_event("message", {"text": keys(text)})
	_card.text = keys(text)
	_card.modulate.a = 1.0
	_card.visible = text != ""
	_card_hold = -1.0
	card_progress(-1.0)


## The line alone, on the black (the intro has no card before it).
func show_loading() -> void:
	_card.text = ""
	_card.modulate.a = 1.0
	_card.visible = true
	_card_hold = -1.0
	card_progress(0.0)


## A thin line under the card that fills as the compound is built (0 to 1); under 0, no line. Only
## a browser shows it (main.gd _breath).
func card_progress(done: float) -> void:
	if _card_bar == null:
		if done < 0.0:
			return
		_card_bar = ColorRect.new()
		_card_bar.color = Color(UI.BRASS, 0.25)
		_card_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_card_bar.offset_left = -60
		_card_bar.offset_right = 60
		_card_bar.offset_top = -34
		_card_bar.offset_bottom = -32
		_card_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_fill = ColorRect.new()
		_card_fill.color = UI.BRASS
		_card_fill.size = Vector2(0, 2)
		_card_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_bar.add_child(_card_fill)
		_card.add_child(_card_bar)   # so it comes and goes with the card
	_card_bar.visible = done >= 0.0
	_card_fill.size.x = maxf(roundf(120.0 * clampf(done, 0.0, 1.0)), 0.0)


## The card stays `hold` seconds more, then goes over `seconds`.
func hide_card(hold := 0.0, seconds := 0.8) -> void:
	if not _card.visible:
		return
	card_progress(-1.0)
	_card_hold = maxf(hold, 0.0)
	_card_fade = maxf(seconds, 0.01)


func card_text() -> String:
	return _card.text if _card.visible else ""


## A place's name, large, over the picture: it comes up, stays and goes, and nothing waits for it.
## `line` is a smaller one under it.
var _place: Label
var _place_line: Label
var _place_tween: Tween

func show_place(text: String, line := "", seconds := 5.0) -> void:
	if _place == null:
		_place = _label(20, HORIZONTAL_ALIGNMENT_CENTER, UI.BRASS)
		_place.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_place.offset_top = 34
		_place.add_theme_constant_override("shadow_offset_x", 2)
		_place.add_theme_constant_override("shadow_offset_y", 2)
		_place_line = _label(10, HORIZONTAL_ALIGNMENT_CENTER, TEXT)
		_place_line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_place_line.offset_top = 62
	GameState.log_event("message", {"text": text})
	_place.text = text
	_place_line.text = line
	if _place_tween and _place_tween.is_valid():
		_place_tween.kill()
	_place.modulate.a = 0.0
	_place_line.modulate.a = 0.0
	_place_tween = create_tween()
	_place_tween.tween_property(_place, "modulate:a", 1.0, 0.8)
	_place_tween.tween_property(_place_line, "modulate:a", 1.0, 0.6)
	_place_tween.tween_interval(maxf(0.1, seconds - 2.4))
	_place_tween.tween_property(_place, "modulate:a", 0.0, 1.0)
	_place_tween.parallel().tween_property(_place_line, "modulate:a", 0.0, 1.0)
	_place_tween.tween_callback(func() -> void:
		_place.text = ""
		_place_line.text = "")


func place_text() -> String:
	return _place.text if _place != null else ""


## A hint that stays until replaced (tutorial steps).
func set_hint(text: String) -> void:
	_hint_persist = text


## A hint that shows for a few seconds, then gives the slot back.
func flash_hint(text: String, seconds := 5.0) -> void:
	GameState.log_event("hint", {"text": keys(text)})
	_hint_temp = text
	_hint_temp_t = seconds


## Like choose(), with row `sel` selected to start with.
var _next_sel := 0
var _notes: Array = []       # a line for each option, shown for the one picked (see notes_next)
var _next_notes: Array = []
var _menu_base_sub := ""
var _paper := false          # this menu is a page: a report, typed on paper (see paper_next)
var _next_paper := false
var _picture: Control = null       # drawn beside this menu (see picture_next)
var _next_picture: Control = null
var _picture_frame: Control
var _menu_low := false       # a conversation held in a menu: the panel sits at the bottom, under the face


## The next menu is drawn as a typed page instead of a dark panel: for reports the night leaves
## behind (the post-mortem, the endings).
func paper_next() -> void:
	_next_paper = true


## The next menu shows `picture` (a Control that draws itself, `size` set) in a frame to the left
## of the panel: the puzzle boards, so you see the thing you're working on. The caller keeps the
## picture: it's taken out of the menu when the menu closes, and the caller frees it when done.
func picture_next(picture: Control) -> void:
	_next_picture = picture


## The next menu shows one line under its title for whichever option is picked, from `notes`
## (one per option; "" shows the menu's own subtitle). For menus whose options need explaining.
func notes_next(notes: Array) -> void:
	_next_notes = notes

## Which option the open menu has picked (for pictures that light the matching part).
func menu_sel() -> int:
	return _sel if _choice_active else -1


## Whether `sub` shows whole on a menu titled `title` with these options, on a screen `scr` (this
## screen when not given). A menu cuts the words that don't fit, so a long report is split into
## pages that do (main._show_pages). The same sums as _layout_menu, for a menu with no picture.
func page_fits(title: String, sub: String, options: Array, scr := Vector2.ZERO) -> bool:
	if scr == Vector2.ZERO:
		scr = GameState.ui_size()
	var font: Font = ThemeDB.fallback_font
	var widest := 0.0
	for o in options:
		widest = maxf(widest, font.get_string_size(str(o), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var long := sub.length() > 70 or sub.count("\n") > 2
	var max_w := minf(scr.x - 20.0, 404.0)
	var pw := clampf(maxf(widest + 64.0, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 40.0), 176.0, max_w)
	if long:
		pw = max_w
	var align := HORIZONTAL_ALIGNMENT_LEFT if long else HORIZONTAL_ALIGNMENT_CENTER
	var sh := font.get_multiline_string_size(sub, align, pw - 28.0, 8).y
	var title_h := font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, pw - 24.0, 16).y
	var fixed := 8.0 + title_h + 2.0 + 7.0 + 6.0 + 14.0 + 6.0
	var room := scr.y - 12.0 - fixed
	return sh <= room - (mini(options.size(), 3) * 12.0 + 8.0) + 0.5


## The next menu opens on this option.
func start_on(sel: int) -> void:
	_next_sel = sel


## The sound was switched: say so for a moment, over whatever is up, and put the menus' row right.
func _on_settings_saved() -> void:
	for i in _options.size():
		if str(_options[i]).begins_with("Sound: "):
			_options[i] = "Sound: " + ("On" if GameState.settings.sound else "Off")
			if _choice_active:
				_refresh_menu()
	if _sound_was == bool(GameState.settings.sound):
		return
	_sound_was = GameState.settings.sound
	if _sound_note == null:
		_sound_note = _label(8, HORIZONTAL_ALIGNMENT_LEFT, UI.BRASS)
		_sound_note.position = Vector2(8, 6)
		_sound_note.size = Vector2(200, 12)
	_sound_note.move_to_front()
	_sound_note.text = "Sound on" if _sound_was else keys("Sound off" if pad else "Sound off. {mute} turns it back on.")
	_sound_note.modulate.a = 1.0
	if _sound_tween != null:
		_sound_tween.kill()
	_sound_tween = create_tween()
	_sound_tween.tween_interval(2.0)
	_sound_tween.tween_property(_sound_note, "modulate:a", 0.0, 0.5)


func choose_at(title: String, options: Array, allow_cancel: bool, subtitle: String, sel: int) -> int:
	_next_sel = clampi(sel, 0, options.size() - 1)
	return await choose(title, options, allow_cancel, subtitle)


func _screen_changed() -> void:
	if not _relayout_due:
		_relayout_due = true
		_relayout.call_deferred()   # after GameState has fitted the picture to the new size


func _relayout() -> void:
	_relayout_due = false
	if _look != null and _look.visible:
		_look.lay_out()
	elif _choice_active:
		_layout_menu()


## A switch's label ("...: ON") measured as its longer state, so flipping it doesn't move the menu.
static func _longest_state(o: String) -> String:
	if o.ends_with(": ON"):
		return o.trim_suffix("ON") + "OFF"
	return o


## Shows a menu and waits for a pick. Returns the option index, or -1 if cancelled.
func choose(title: String, options: Array, allow_cancel := true, subtitle := "", big := false) -> int:
	_options = options
	_sel = _next_sel
	_next_sel = 0
	_allow_cancel = allow_cancel
	_arm = 2
	_menu_low = Voices.TITLES.has(title) and not big
	_menu.color = Color(0, 0, 0, 1.0 if big else (0.0 if _menu_low else 0.72))   # a conversation: his face stays in view
	_menu_big = big
	_menu_title.text = title
	_notes = _next_notes
	_next_notes = []
	_paper = _next_paper and not big
	_next_paper = false
	_picture = _next_picture if not big else null
	_next_picture = null
	if _picture != null and _picture.get_parent() == null:
		_picture_frame.add_child(_picture)
	_picture_frame.visible = _picture != null
	_menu_base_sub = subtitle
	_menu_sub.text = subtitle
	_menu_first = 0
	_layout_menu()
	_menu.visible = true
	_choice_active = true
	# Fade in, unless this follows straight on from another menu (no flicker between them)
	if Time.get_ticks_msec() - _menu_closed_at > 150 and is_inside_tree():
		_menu.modulate.a = 0.0
		create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(_menu, "modulate:a", 1.0, 0.1)
	else:
		_menu.modulate.a = 1.0
	_refresh_menu()
	spoke.emit(Voices.TITLES.get(title), subtitle)   # a conversation: whoever it's with is talking
	GameState.log_event("menu", {"title": title, "options": options, "body": subtitle})
	var picked: int = await _picked
	GameState.log_event("picked", {"option": options[picked] if picked >= 0 and picked < options.size() else "cancelled"})
	_choice_active = false
	spoke.emit(null, "")
	_menu.visible = false
	_menu_closed_at = Time.get_ticks_msec()
	if _picture != null:
		if _picture.get_parent() == _picture_frame:
			_picture_frame.remove_child(_picture)
		_picture = null
		_picture_frame.visible = false
	return picked


## Something from a wall or the floor, large, with its words underneath (look_view.gd). `id` is its
## picture's name. Any button puts it away, and so does a click or a tap anywhere.
func look_at(what: String, id: String, words: String, on_its_head := false) -> void:
	if _look == null:
		_look = LOOK_VIEW.new()
		_menu.add_sibling(_look)
	_look.open(id, words, on_its_head)
	_look_done = false
	_arm = 2
	_options = ["Back"]
	_choice_active = true
	_hush_touch(true)
	_look.modulate.a = 0.0
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(_look, "modulate:a", 1.0, 0.12)
	GameState.log_event("menu", {"title": what, "options": _options, "body": words})
	await _picked
	GameState.log_event("picked", {"option": "Back"})
	_hush_touch(false)
	_choice_active = false
	_look.shut()
	_menu_closed_at = Time.get_ticks_msec()


func _hush_touch(on: bool) -> void:
	var t := get_node_or_null("/root/TouchControls")
	if t:
		t.hush(on)


# ---------------------------------------------------------------- loop

func _input(event: InputEvent) -> void:
	if _look != null and _look.visible and event.is_pressed() and (event is InputEventScreenTouch or event is InputEventMouseButton):
		_look_done = true
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true
		_know_pad(event.device)
	elif event is InputEventScreenTouch:
		pad = true   # the web build's touch buttons are laid out like a pad (A, B, X, Y)
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false


func _process(delta: float) -> void:
	if _message_t > 0.0:
		_message_t -= delta
		if _message_t <= 0.0:
			# The newer line is done. If the kept one still has time, it takes the place back.
			var back := _held_t > delta
			_message.text = _held.text if back else ""
			_who.text = _held_who.text if back else ""
			_message.add_theme_color_override("font_color", TEXT if Voices.spoken(_message.text) else TOLD)
			_message_t = _held_t - delta if back else 0.0
			_held.text = ""
			_held_t = 0.0
	if _held_t > 0.0:
		_held_t -= delta
		if _held_t <= 0.0:
			_held.text = ""
	_message_age += delta
	if _typing and _message.visible_characters >= 0:
		_typed += minf(delta, TYPE_STEP) * TYPE_SPEED
		_message.visible_characters = int(_typed)
		if _message.visible_characters >= _message.get_total_character_count():
			_message.visible_characters = -1
	# Each line comes up quickly and goes gently
	var a := minf(1.0, _message_age / 0.12)
	if _message_t > 0.0:
		a = minf(a, _message_t / 0.35)
	_message.modulate.a = clampf(a, 0.0, 1.0)
	_place_band()
	_who.modulate.a = _message.modulate.a
	if _card.visible and _choice_active:
		_card.visible = false   # a menu has the screen now
		_card_hold = -1.0
	if _card.visible and _card_hold >= 0.0:
		if _card_hold > 0.0:
			_card_hold = maxf(_card_hold - delta, 0.0)
		else:
			_card.modulate.a -= delta / _card_fade
			if _card.modulate.a <= 0.0:
				_card.visible = false
				_card_hold = -1.0
	if _cond_t > 0.0:
		_cond_t -= delta
		if _cond_t <= 0.0:
			_condition.text = ""

	if _hint_temp_t > 0.0:
		_hint_temp_t -= delta
	_hint.text = keys(_hint_temp if _hint_temp_t > 0.0 else _hint_persist)
	var quiet := _choice_active or _overlay
	_hint.visible = not quiet
	_message.visible = not quiet
	_held.visible = not quiet and _held.text != ""
	_held.modulate.a = clampf(_held_t / 0.35, 0.0, 1.0)
	_weapon.visible = not quiet
	_prompt.visible = not quiet
	_condition.visible = not quiet
	if _place != null:
		_place.visible = not quiet
		_place_line.visible = not quiet
	# The wristwatch of the night's opening (story_beats.gd) would sit over the item screen's corner
	var watch := get_node_or_null("StoryWatch") as CanvasItem
	if watch:
		watch.visible = not quiet and place_text() == ""   # nor over a place's name
	# The version is for bug reports: it shows on menus, not over play
	_version.visible = _choice_active and not _overlay

	if Input.is_action_just_pressed("debug_toggle"):
		set_stats(not _debug_on)
	_debug.visible = _debug_on and not quiet
	_debug_t -= delta
	if _debug_on and _debug_t <= 0.0:
		_debug_t = 0.25
		_update_debug()

	if _choice_active:
		_menu_input(delta)


## A full screen of its own is up (or gone): hide what's said over play meanwhile.
func set_overlay(on: bool) -> void:
	_overlay = on


## The performance readout in the corner. The setting is remembered.
func set_stats(on: bool) -> void:
	_debug_on = on
	if GameState.settings.get("show_stats", false) != on:
		GameState.settings.show_stats = on
		GameState.save_settings()


func _update_debug() -> void:
	var fps := Engine.get_frames_per_second()
	var cpu := (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid) + RenderingServer.get_frame_setup_time_cpu()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var text := "%d FPS\nCPU %.1f ms\nGPU %s\n%d draws  %d MB" % [
		fps, cpu, ("%.1f ms" % gpu) if gpu > 0.0 else "n/a", draws, int(mem)]
	# Which night this is, so a strange or broken night can be reported and replayed.
	if GameState.night_seed != 0:
		text += "\nReporter #%d\nSeed %d" % [int(GameState.meta.reporter), GameState.night_seed]
	if GameState.debug.infinite_ammo:
		text += "\nDEBUG: unlimited ammo"
	if GameState.debug.no_hurt:
		text += "\nDEBUG: can't be hurt"
	_debug.text = text


const REPEAT_WAIT := 0.38    # holding a direction: this long before it repeats
const REPEAT_EVERY := 0.09   # and this long between repeats
var _rep_action := ""
var _rep_t := 0.0
var repeated := false        # the last held() that was true was a repeat, not a fresh press

## True the moment `action` is pressed, and again and again while it's held: a list or a slider
## moves once on a tap and runs on a hold. Call it once a frame for each direction.
func held(action: String, delta: float) -> bool:
	if Input.is_action_just_pressed(action):
		_rep_action = action
		_rep_t = REPEAT_WAIT
		repeated = false
		return true
	if _rep_action != action:
		return false
	if not Input.is_action_pressed(action):
		_rep_action = ""
		return false
	_rep_t -= delta
	if _rep_t > 0.0:
		return false
	_rep_t = REPEAT_EVERY
	repeated = true
	return true


func _menu_input(delta := 0.0) -> void:
	if _arm > 0:
		_arm -= 1
		return
	if _look != null and _look.visible:
		_look.foot.text = "Tap to go back" if touching() else keys("[{interact}] Back")
		if _look_done or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("cancel") \
				or Input.is_action_just_pressed("pause"):
			_look_done = false
			Sfx.play("ui_back", -4.0)
			_picked.emit(0)
		return
	var n := _options.size()
	if held("move_forward", delta):
		# A tap at the top wraps to the bottom; a hold stops there
		if not (repeated and _sel == 0):
			_sel = (_sel - 1 + n) % n
			_refresh_menu()
			Sfx.play("ui_move", -6.0)
	elif held("move_back", delta):
		if not (repeated and _sel == n - 1):
			_sel = (_sel + 1) % n
			_refresh_menu()
			Sfx.play("ui_move", -6.0)
	elif adjuster.is_valid() and (held("turn_left", delta) or held("turn_right", delta)):
		var dir := -1 if Input.is_action_pressed("turn_left") else 1
		var labels = adjuster.call(_sel, dir)
		if labels is Array and labels.size() == _options.size():
			_options = labels
			_refresh_menu()
	elif Input.is_action_just_pressed("interact"):
		Sfx.play("ui_select", -4.0)
		_picked.emit(_sel)
	elif _allow_cancel and Input.is_action_just_pressed("cancel"):
		Sfx.play("ui_back", -4.0)
		_picked.emit(-1)


## Where the menu's parts go: a framed panel in the middle, sized to what it says, or for the
## title screen, the name of the game large on black.
func _layout_menu() -> void:
	var scr: Vector2 = GameState.ui_size()
	var font: Font = ThemeDB.fallback_font
	var lh := 11.0
	var row_h := 12.0
	var n := _options.size()
	var title := _menu_title.text
	var sub := _menu_sub.text
	if not _notes.is_empty():
		# Room for the longest of the lines, so the panel doesn't change size as you move
		for t in _notes + [_menu_base_sub]:
			if str(t).length() > sub.length():
				sub = str(t)
	var widest := 0.0
	for o in _options:
		widest = maxf(widest, font.get_string_size(_longest_state(str(o)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var long := sub.length() > 70 or sub.count("\n") > 2
	_menu_panel.visible = not _menu_big
	_menu_rule.visible = not _menu_big
	_menu_logo_line.visible = _menu_big
	_skyline.visible = _menu_big
	if _menu_big:
		_menu_style(false)
		# The title screen: the name, a red line under it, the tagline, and the options
		_menu_title.add_theme_font_size_override("font_size", 40)
		_menu_title.add_theme_color_override("font_color", UI.INK)
		_menu_title.add_theme_color_override("font_shadow_color", UI.BLOOD.darkened(0.35))
		_menu_title.add_theme_constant_override("shadow_offset_x", 2)
		_menu_title.add_theme_constant_override("shadow_offset_y", 2)
		# All of it down the left, clear of the picture
		var left := floorf(scr.x * 0.05)
		var sw := minf(176.0, scr.x * 0.5)
		_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_menu_logo_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_menu_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_menu_sub.add_theme_color_override("font_color", UI.DIM)
		var sh := font.get_multiline_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, sw, 8).y if sub != "" else 0.0
		var help_y := scr.y - 18.0
		# The name, its line, the tagline and the options sit together in the middle
		var rows := mini(n, _menu_rows.size())
		# A 4:3 screen after an ending has a long tagline and eight options: close the gaps up for it
		var tight := 48.0 + 24.0 + sh + 14.0 + rows * row_h > help_y - 16.0
		var under := (66.0 if scr.y >= 266.0 else 62.0) if tight else 72.0
		var gap := 8.0 if tight else 14.0
		var block := under + sh + gap + rows * row_h
		var ty := maxf(4.0 if tight else 10.0, floorf((help_y - 8.0 - block) / 2.0))
		_menu_title.position = Vector2(left, ty)
		_menu_title.size = Vector2(sw, 48)
		_menu_logo_line.text = "P O S T M O R T E M"
		_menu_logo_line.position = Vector2(left + 2.0, ty + 48)
		_menu_logo_line.size = Vector2(sw, 11)
		_menu_sub.position = Vector2(left + 2.0, ty + under)
		_menu_sub.size = Vector2(sw, sh)
		_menu_sub.max_lines_visible = -1
		var oy := ty + under + sh + gap
		_menu_fit = clampi(int((help_y - 6.0 - oy) / row_h), 1, rows)
		_menu_layout = {"x": left - 6.0, "w": 160.0, "y": oy, "help_y": help_y, "help_x": left - 6.0, "help_w": 160.0}
	else:
		_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_menu_logo_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_menu_title.add_theme_font_size_override("font_size", 16)
		_menu_title.add_theme_color_override("font_color", UI.BRASS)
		_menu_title.add_theme_color_override("font_shadow_color", Color.BLACK)
		_menu_title.add_theme_constant_override("shadow_offset_x", 1)
		_menu_title.add_theme_constant_override("shadow_offset_y", 1)
		_menu_style(_paper)
		var title_w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var pic_w := 0.0 if _picture == null else _picture.size.x + 8.0
		var max_w := minf(scr.x - 20.0 - (pic_w + 8.0 if pic_w > 0.0 else 0.0), 404.0)
		var pw := clampf(maxf(widest + 64.0, title_w + 40.0), 176.0, max_w)
		if long:
			pw = max_w
		# The same menu shown again straight after a pick (a switch flipped, a screenshot saved)
		# keeps the size it had: the words under the title wrap inside it instead of moving it
		var held: bool = not _menu_hold.is_empty() and _menu_hold.title == title and _menu_hold.n == n \
			and _menu_hold.pic == pic_w and _menu_hold.scr == scr \
			and (_choice_active or Time.get_ticks_msec() - _menu_closed_at < 3000)
		if held:
			pw = _menu_hold.pw
		var sw := pw - 28.0
		_menu_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if long and _notes.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
		_menu_sub.add_theme_color_override("font_color", UI.PAPER_INK if _paper else (UI.INK if long or not _notes.is_empty() else UI.DIM))
		var title_h := font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, pw - 24.0, 16).y
		var sh := 0.0
		if sub != "":
			sh = font.get_multiline_string_size(sub, _menu_sub.horizontal_alignment, sw, 8).y
		var fixed := 8.0 + title_h + 2.0 + 7.0 + 6.0 + 14.0 + 6.0   # margins, title, rule, gaps, help line
		var room := scr.y - 12.0 - fixed
		# Options keep at least three rows (or all, if fewer); the words get what's left
		var min_rows := mini(n, 3)
		var sub_room := room - (min_rows * row_h + (8.0 if sh > 0.0 else 0.0))
		var sub_lines := int(round(sh / lh))
		if sh > sub_room:
			sub_lines = maxi(1, int(sub_room / lh))
			sh = sub_lines * lh
		_menu_sub.max_lines_visible = sub_lines if sub != "" else -1
		var rows_room := room - sh - (8.0 if sh > 0.0 else 0.0)
		_menu_fit = clampi(int(rows_room / row_h), 1, mini(n, _menu_rows.size()))
		var ph := fixed + sh + (8.0 if sh > 0.0 else 0.0) + _menu_fit * row_h
		if _picture != null:
			ph = maxf(ph, _picture.size.y + 8.0)
		if held:
			ph = maxf(ph, _menu_hold.ph)   # taller only if the new words wouldn't fit otherwise
		_menu_hold = {"title": title, "n": n, "pic": pic_w, "scr": scr, "pw": pw, "ph": ph}
		var px := floorf((scr.x - pw - (pic_w + 8.0 if pic_w > 0.0 else 0.0)) / 2.0)
		var py := floorf((scr.y - ph) / 2.0) if not _menu_low else floorf(scr.y - ph - 6.0)
		if _picture != null:
			# The picture on the left, the panel beside it, the same height, both centered together
			_picture_frame.position = Vector2(px, py)
			_picture_frame.size = Vector2(pic_w, ph)
			if _picture.has_meta("fill"):
				_picture.size.y = ph - 8.0   # a file's picture lies on a cloth as tall as the panel
			_picture.position = Vector2(4.0, floorf((ph - _picture.size.y) / 2.0))
			px += pic_w + 8.0
		_menu_panel.position = Vector2(px, py)
		_menu_panel.size = Vector2(pw, ph)
		var y := py + 8.0
		_menu_title.position = Vector2(px + 12.0, y)
		_menu_title.size = Vector2(pw - 24.0, title_h)
		y += title_h + 2.0
		_menu_rule.position = Vector2(px + 14.0, y)
		_menu_rule.size = Vector2(pw - 28.0, 1)
		y += 7.0
		_menu_sub.position = Vector2(px + 14.0, y)
		_menu_sub.size = Vector2(sw, sh)
		if held:
			# The options sit just above the help line, so they stay where they were
			y = py + ph - 26.0 - _menu_fit * row_h
		elif sh > 0.0:
			y += sh + 8.0
		_menu_layout = {"x": px + 10.0, "w": pw - 20.0, "y": y, "help_y": py + ph - 18.0, "help_x": px, "help_w": pw}
	_menu_sub.visible = sub != ""
	if not _notes.is_empty():
		# Two lines at least, so a short line and a long one sit in the same place
		_menu_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		_menu_sub.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_menu_help.position = Vector2(_menu_layout.help_x, _menu_layout.help_y)
	_menu_help.size = Vector2(_menu_layout.help_w, 12)
	_menu_help.align = HORIZONTAL_ALIGNMENT_LEFT if _menu_big else HORIZONTAL_ALIGNMENT_CENTER
	if _menu_big:
		_menu_help.position.x += 8.0
	_refresh_menu()


## In a menu of settings, whether option `k` is one that left and right change ("Volume: 8"), and
## not a way to another page (Controls, Back).
func _adjusts(k: int) -> bool:
	return adjuster.is_valid() and k >= 0 and k < _options.size() and str(_options[k]).contains(": ")


func _refresh_menu() -> void:
	if _menu_layout.is_empty():
		return
	var n := _options.size()
	var fit := _menu_fit
	if not _notes.is_empty() and not _menu_big:
		var note := str(_notes[_sel]) if _sel >= 0 and _sel < _notes.size() else ""
		_menu_sub.text = note if note != "" else _menu_base_sub
	if _sel < _menu_first:
		_menu_first = _sel
	elif _sel >= _menu_first + fit:
		_menu_first = _sel - fit + 1
	_menu_first = clampi(_menu_first, 0, maxi(0, n - fit))
	var x: float = _menu_layout.x
	var w: float = _menu_layout.w
	var y0: float = _menu_layout.y
	for i in _menu_rows.size():
		var r: Label = _menu_rows[i]
		var k := _menu_first + i
		r.visible = i < fit and k < n
		if not r.visible:
			continue
		var on := k == _sel
		var t := str(_options[k])
		if on and _adjusts(k):
			t = "◄  %s  ►" % t
		r.text = t
		r.position = Vector2(x, y0 + i * 12.0)
		r.size = Vector2(w, 11)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _menu_big else HORIZONTAL_ALIGNMENT_CENTER
		if _menu_big:
			r.position.x += 8.0
		if _paper:
			r.add_theme_color_override("font_color", UI.BLOOD.darkened(0.25) if on else UI.PAPER_INK)
		else:
			r.add_theme_color_override("font_color", UI.BRASS if on else UI.INK)
	_menu_bar.visible = n > 0
	_menu_bar.position = Vector2(x, y0 + (_sel - _menu_first) * 12.0 - 1.0)
	_menu_bar.size = Vector2(w, 12)
	_menu_up.visible = _menu_first > 0
	_menu_down.visible = _menu_first + fit < n
	_menu_up.position = Vector2(x + w - 12.0, y0 - 1.0)
	_menu_up.size = Vector2(10, 11)
	_menu_down.position = Vector2(x + w - 12.0, y0 + (fit - 1) * 12.0)
	_menu_down.size = Vector2(10, 11)
	var help := "[{adjust}] Change    " if _adjusts(_sel) else "[{interact}] Select    "
	var help_text := keys(help.strip_edges() + ("    [{cancel}] Back" if _allow_cancel else ""))
	_menu_help.text = help_text
	var lines := []
	for o in _options:
		lines.append(str(o))
	lines.append("")
	lines.append(help_text)
	_menu_opts.text = "\n".join(lines)


## A menu's dress: the dark panel with brass, or a page of typed paper with the title stamped red.
func _menu_style(paper: bool) -> void:
	var p := _menu_panel as UI.Frame
	p.fill = UI.PAPER if paper else UI.FILL
	p.edge = UI.PAPER_EDGE if paper else UI.EDGE
	p.inner = UI.PAPER.darkened(0.12) if paper else UI.EDGE_LIGHT
	p.queue_redraw()
	(_menu_rule as UI.Rule).color = UI.PAPER_EDGE if paper else UI.EDGE
	_menu_rule.queue_redraw()
	_menu_bar.color = Color(UI.PAPER_INK, 0.10) if paper else Color(UI.BRASS, 0.16)
	_menu_title.add_theme_color_override("font_color", UI.BLOOD.darkened(0.15) if paper else UI.BRASS)
	var shade := Color(0, 0, 0, 0) if paper else Color.BLACK
	for l: Label in [_menu_title, _menu_sub, _menu_up, _menu_down] + _menu_rows:
		l.add_theme_color_override("font_shadow_color", shade)
	_menu_up.add_theme_color_override("font_color", UI.PAPER_INK if paper else UI.BRASS)
	_menu_down.add_theme_color_override("font_color", UI.PAPER_INK if paper else UI.BRASS)
	(_menu_help as UI.PromptBar).color = UI.PAPER_INK.lightened(0.25) if paper else UI.DIM
	_menu_help.queue_redraw()


## Fits the band behind what's being said to the lines it takes up.
## How tall the words in `l` stand, from where the label has really broken them into lines (asking
## the font gives a line less when a line only just doesn't fit).
func _height_of(l: Label, w: float) -> float:
	if l.is_visible_in_tree() and l.text != "":
		var top := l.get_character_bounds(0)
		if top.size.y > 0.0 and l.size.y > 0.0:
			return l.size.y - top.position.y
	return ThemeDB.fallback_font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, w, 10).y


const HELD_TOP := 22.0   # under the condition
var _held_top := HELD_TOP


## How far down the top of the screen is taken, by a tip or a place's name.
func _top_free() -> float:
	var y := HELD_TOP
	if _hint.text != "":
		y = maxf(y, _hint.offset_top + _hint.get_minimum_size().y + 6.0)
	if place_text() != "":
		var l := _place_line if _place_line.text != "" else _place
		y = maxf(y, l.offset_top + l.get_minimum_size().y + 6.0)
	return ceilf(y)


## How far down the screen the reporter's feet are, or -1 when they're not on it.
func _reporter_at(scr: Vector2) -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(subject) or not subject.is_inside_tree() or cam.is_position_behind(subject.global_position):
		return -1.0
	return minf(cam.unproject_position(subject.global_position).y, scr.y)


func _place_band() -> void:
	var t := _message.text
	_message_band.visible = t != "" and _message.visible and not (_choice_active or _overlay)
	_who.visible = _message_band.visible and _who.text != ""
	_held_who.visible = _message_band.visible and _held.text != "" and _held_who.text != ""
	if not _message_band.visible:
		return
	var scr: Vector2 = get_viewport().get_visible_rect().size
	var w := scr.x - 32.0
	var h := _height_of(_message, w)
	var widest := 0.0
	for line in t.split("\n"):
		widest = maxf(widest, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
	# Whoever says it, on a line of its own above
	var font := ThemeDB.fallback_font
	if _who.visible:
		_who.offset_top = -16.0 - h - 14.0
		_who.offset_bottom = -16.0 - h
		widest = maxf(widest, font.get_string_size(_who.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
		h += font.get_height(10)
	# A line kept to be finished sits just above the new one, inside the same band, unless the reporter
	# stands where it would go: then it's at the top of the screen until it's been read
	var kept := 0.0
	_held_band.visible = false
	if _held.text == "":
		_held_up = false
	else:
		var tall := _height_of(_held, w)
		var name_h := font.get_height(10) if _held_who.visible else 0.0
		if not _held_up and _hint.text == "" and (_place == null or _place.text == "") and _reporter_at(scr) > scr.y - 16.0 - h - tall - 3.0 - name_h - 4.0:
			_held_up = true
			_held_top = HELD_TOP
		var held_w := 0.0
		for line in _held.text.split("\n"):
			held_w = maxf(held_w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
		var foot := -16.0 - h - 3.0
		if _held_up:
			# A tip, or a place's name, can come up there while the line is still being read
			_held_top = maxf(_held_top, _top_free())
			foot = _held_top + name_h + tall - scr.y
			var hw := minf(scr.x, minf(held_w, w) + 72.0)
			_held_band.position = Vector2(floorf((scr.x - hw) / 2.0), _held_top - 4.0)
			_held_band.size = Vector2(hw, name_h + tall + 7.0)
			_held_band.modulate.a = _held.modulate.a
			_held_band.visible = true
			_held_band.queue_redraw()
		else:
			widest = maxf(widest, held_w)
			kept = tall + 3.0 + name_h
		_held.offset_bottom = foot
		if _held_who.visible:
			_held_who.offset_bottom = foot - tall
			_held_who.offset_top = foot - tall - 14.0
			_held_who.modulate.a = _held.modulate.a
	var bw := minf(scr.x, minf(widest, w) + 72.0)
	_message_band.position = Vector2(floorf((scr.x - bw) / 2.0), scr.y - 16.0 - h - kept - 4.0)
	_message_band.size = Vector2(bw, h + kept + 7.0)
	_message_band.modulate.a = _message.modulate.a
	_message_band.queue_redraw()


## A line that holds both what someone says and what they do ("Sleeve up." She taps the syringe.):
## the part outside the quote marks is drawn again over the label in the narration's color, each
## letter where the label put it.
class _Told extends Control:
	var label: Label
	var _shown := ""
	var _size := Vector2.ZERO

	func _process(_delta: float) -> void:
		if label.text != _shown or label.size != _size:
			_shown = label.text
			_size = label.size
			queue_redraw()

	func _draw() -> void:
		if not Voices.spoken(label.text):
			return
		var font := label.get_theme_font("font")
		var said := false
		for i in label.text.length():
			var c := label.text[i]
			if c == "\"":
				said = not said
			elif not said and c != " " and c != "\n":
				var box := label.get_character_bounds(i)
				draw_char(font, box.position + Vector2(0, font.get_ascent(10)), c, 10, TOLD)


## A soft dark band, darkest in the middle and fading out at both ends.
class _Band extends Control:
	func _draw() -> void:
		# Layers, each a little narrower: where they all overlap, in the middle, it's darkest
		var steps := 12
		var edge := minf(36.0, size.x / 3.0)
		for i in steps:
			var x0 := floorf(edge * float(i) / steps)
			draw_rect(Rect2(x0, 0, size.x - x0 * 2.0, size.y), Color(0, 0, 0, 0.6 / steps))


## Behind the title: the compound at 11:52 under a full moon, and tonight's reporter at its gate
## (painted by tools/textures/title.py), with mist going by and one window that falters.
class _Skyline extends Control:
	const PICTURE := preload("res://data/tex/title.png")
	const FALTERS := Rect2(284, 180, 6, 10)   # the lit window low in the west wing
	var _t := 0.0
	var _mist: NoiseTexture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var noise := FastNoiseLite.new()
		noise.seed = 1931
		noise.frequency = 0.018
		noise.fractal_octaves = 3
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0))
		ramp.set_color(1, Color(1, 1, 1, 1))
		ramp.set_offset(0, 0.42)
		_mist = NoiseTexture2D.new()
		_mist.width = 256
		_mist.height = 64
		_mist.seamless = true
		_mist.noise = noise
		_mist.color_ramp = ramp

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		# One painted pixel to one of the game's, cropped to fit; a screen wider than the picture
		# gets it at twice the size or more
		var pic := PICTURE.get_size()
		var zoom := maxf(1.0, ceilf(maxf(size.x / pic.x, size.y / pic.y) - 0.001))
		var over := pic * zoom - size
		# Narrow screens keep the gate and the house, and lose the dark on the left
		var at := Vector2(-floorf(over.x * (0.35 if size.x > 400.0 else 0.8)), -floorf(over.y * 0.6))
		draw_set_transform(at, 0.0, Vector2(zoom, zoom))
		draw_texture(PICTURE, Vector2.ZERO)
		if fmod(_t, 5.3) < 0.09 or fmod(_t, 7.9) < 0.05:
			draw_rect(FALTERS, Color(0.05, 0.04, 0.05, 0.8))
		# Two banks of mist, crossing at their own speeds
		for i in 2:
			var y := 192.0 + 34.0 * i
			var from := fmod(_t * (3.0 + 2.5 * i), 256.0)
			draw_texture_rect_region(_mist, Rect2(0, y, pic.x, 44), Rect2(floorf(from), 0, pic.x, 64), Color(0.45, 0.55, 0.75, 0.13))
		draw_set_transform(Vector2.ZERO)
		if size.x <= 400.0:
			for i in 24:
				draw_rect(Rect2(size.x * 0.58 * i / 24.0, 0, ceilf(size.x * 0.58 / 24.0), size.y), Color(0, 0, 0, 0.8 * (1.0 - i / 24.0)))


## A dark edge round the screen behind a menu, so the panel sits in a pool of light.
class _Vignette extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		for k in 14:
			var a := 0.05 * (1.0 - k / 14.0)
			draw_rect(Rect2(Vector2(k, k) * 2.0, size - Vector2(k, k) * 4.0), Color(0, 0, 0, a), false, 2.0)

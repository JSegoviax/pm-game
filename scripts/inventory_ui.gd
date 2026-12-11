extends Control
## The inventory screen. Pauses the game while open.
## Six slots, like the originals: what you carry is a decision.
##
## Pick an item to use it or examine it. Examining shows it up close, as a model you can turn
## over in your hands. Some items keep a secret on their other side: turn it to face you and
## look closer. The description always says when there's something to find.

signal closed

const COLS := 3
const SLOT_W := 70.0
const SLOT_H := 34.0
const FACE := Vector3(0, -1, 0)       # a secret is on an item's underside, the side you can't see
const TO_CAMERA := Vector3(0, 0.35, 1.0)

var player: Node  # set by main
var hud: Node     # set by main
var main: Node    # set by main: it knows how every item looks

var _sel := 0
var _mode := "grid"          # grid, menu (use or examine) or examine
var _menu_sel := 0
var _menu_opts: Array = []
var _slots: Array = []
var _header: Label
var _cond: Label
var _desc: Label
var _footer: Label
var _evidence: Label
var _menu: Panel
var _menu_labels: Array = []
var _style := StyleBoxFlat.new()
var _style_sel := StyleBoxFlat.new()

var _view: SubViewportContainer
var _vp: SubViewport
var _pivot: Node3D
var _shown := ""             # the item the model is of
var _yaw := 0.0
var _pitch := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_header = _text(12, Vector2(16, 12), Vector2(150, 16))
	_header.text = "ITEMS"
	_cond = _text(10, Vector2(150, 14), Vector2(154, 16))
	_cond.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	for s in [_style, _style_sel]:
		s.bg_color = Color(0.10, 0.10, 0.12)
		s.set_border_width_all(1)
		s.border_color = Color(0.30, 0.30, 0.34)
	_style_sel.border_color = Color(0.90, 0.76, 0.45)
	_style_sel.set_border_width_all(2)

	var left := (GameState.ui_width() - COLS * SLOT_W - (COLS - 1) * 6.0) / 2.0
	for i in GameState.MAX_SLOTS:
		var p := Panel.new()
		p.position = Vector2(left + (i % COLS) * (SLOT_W + 6.0), 44 + (i / COLS) * (SLOT_H + 6.0))
		p.size = Vector2(SLOT_W, SLOT_H)
		add_child(p)
		var l := Label.new()
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 8)
		p.add_child(l)
		_slots.append({"panel": p, "label": l})

	_desc = _text(9, Vector2(20, 132), Vector2(222, 60))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_evidence = _text(8, Vector2(20, 194), Vector2(280, 20))
	_evidence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_evidence.add_theme_color_override("font_color", Color(0.90, 0.76, 0.45))
	_footer = _text(8, Vector2(8, 216), Vector2(GameState.ui_width() - 16, 20))
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_color_override("font_color", Color(0.62, 0.62, 0.66))

	_build_view()

	# The little menu that opens on an item: use it, or look at it closely
	_menu = Panel.new()
	_menu.size = Vector2(64, 42)
	var ms := StyleBoxFlat.new()
	ms.bg_color = Color(0.05, 0.05, 0.06)
	ms.set_border_width_all(1)
	ms.border_color = Color(0.90, 0.76, 0.45)
	_menu.add_theme_stylebox_override("panel", ms)
	_menu.visible = false
	add_child(_menu)
	for i in 3:
		var l := Label.new()
		l.position = Vector2(6, 3 + i * 12)
		l.size = Vector2(56, 12)
		l.add_theme_font_size_override("font_size", 8)
		_menu.add_child(l)
		_menu_labels.append(l)


func _text(size: int, pos: Vector2, box: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = box
	l.add_theme_font_size_override("font_size", size)
	add_child(l)
	return l


## A small world of its own, with a camera and a lamp, where the selected item sits.
func _build_view() -> void:
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_view)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.add_child(_vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.45, 0.42, 0.40)
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	_vp.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 32.0
	_vp.add_child(cam)
	cam.look_at_from_position(TO_CAMERA.normalized() * 3.2, Vector3.ZERO)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.9, 0.75)
	key.light_energy = 1.2
	_vp.add_child(key)
	key.look_at_from_position(Vector3(1.5, 2.5, 2.0), Vector3.ZERO)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.5, 0.6, 0.9)
	rim.light_energy = 0.5
	_vp.add_child(rim)
	rim.look_at_from_position(Vector3(-2.0, 0.5, -1.5), Vector3.ZERO)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_layout_view(false)


func _layout_view(big: bool) -> void:
	if big:
		_view.position = Vector2(40, 30)
		_view.size = Vector2(GameState.ui_width() - 80, 112)
	else:
		_view.position = Vector2(246, 126)
		_view.size = Vector2(60, 60)


## Puts a model of the item in the little world, sized to fill it.
func _show_model(id: String) -> void:
	if id == _shown:
		return
	_shown = id
	for c in _pivot.get_children():
		_pivot.remove_child(c)
		c.queue_free()
	if id == "" or main == null or not main.has_method("_item_look"):
		return
	var look := Node3D.new()
	_pivot.add_child(look)
	main._item_look(look, id, str(GameState.ITEMS[id].kind))
	var box := _bounds(look, Transform3D.IDENTITY)
	var size := maxf(box.size.x, maxf(box.size.y, box.size.z))
	if size <= 0.0:
		return
	look.scale = Vector3.ONE * (1.0 / size)
	look.position = -box.get_center() * look.scale
	_yaw = 0.4
	_pitch = 0.9   # most items lie flat: tip them up so you see their face
	_turn(0.0, 0.0)


func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	for c in n.get_children():
		if not (c is Node3D):
			continue
		var cx: Transform3D = xf * (c as Node3D).transform
		var b := AABB()
		var has := false
		if c is MeshInstance3D and (c as MeshInstance3D).mesh:
			b = cx * (c as MeshInstance3D).get_aabb()
			has = true
		var sub := _bounds(c, cx)
		if sub.size != Vector3.ZERO:
			b = sub if not has else b.merge(sub)
			has = true
		if has:
			out = b if first else out.merge(b)
			first = false
	return out


func _turn(dyaw: float, dpitch: float) -> void:
	_yaw = wrapf(_yaw + dyaw, -PI, PI)
	_pitch = wrapf(_pitch + dpitch, -PI, PI)
	_pivot.basis = Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.UP, _yaw)


## Whether the item's secret side faces you.
func facing_secret() -> bool:
	return (_pivot.basis * FACE).dot(TO_CAMERA.normalized()) > 0.55


## Turns the item to a given angle (tests use this to show its underside).
func set_angle(yaw: float, pitch: float) -> void:
	_yaw = 0.0
	_pitch = 0.0
	_turn(yaw, pitch)


func open() -> void:
	visible = true
	get_tree().paused = true
	_sel = clampi(_sel, 0, GameState.MAX_SLOTS - 1)
	_set_mode("grid")
	_refresh("")


func close() -> void:
	visible = false
	_set_mode("grid")
	get_tree().paused = false
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	match _mode:
		"grid": _grid_input(delta)
		"menu": _menu_input()
		"examine": _examine_input(delta)


func _grid_input(delta: float) -> void:
	_turn(delta * 0.8, 0.0)   # the preview turns slowly by itself
	var moved := true
	if Input.is_action_just_pressed("turn_left"):
		_sel = (_sel - 1 + GameState.MAX_SLOTS) % GameState.MAX_SLOTS
	elif Input.is_action_just_pressed("turn_right"):
		_sel = (_sel + 1) % GameState.MAX_SLOTS
	elif Input.is_action_just_pressed("move_forward"):
		_sel = (_sel - COLS + GameState.MAX_SLOTS) % GameState.MAX_SLOTS
	elif Input.is_action_just_pressed("move_back"):
		_sel = (_sel + COLS) % GameState.MAX_SLOTS
	else:
		moved = false
	if moved:
		_refresh("")
	elif Input.is_action_just_pressed("interact"):
		if _selected_id() != "":
			Sfx.play("ui_select", -4.0)
			open_menu()
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("inventory"):
		close()


func _menu_input() -> void:
	if Input.is_action_just_pressed("move_forward"):
		_menu_sel = (_menu_sel - 1 + _menu_opts.size()) % _menu_opts.size()
		_draw_menu()
		Sfx.play("ui_move", -6.0)
	elif Input.is_action_just_pressed("move_back"):
		_menu_sel = (_menu_sel + 1) % _menu_opts.size()
		_draw_menu()
		Sfx.play("ui_move", -6.0)
	elif Input.is_action_just_pressed("interact"):
		Sfx.play("ui_select", -4.0)
		pick(_menu_opts[_menu_sel])
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("inventory"):
		Sfx.play("ui_back", -4.0)
		_set_mode("grid")
		_refresh("")


func _examine_input(delta: float) -> void:
	var t := 2.4 * delta
	if Input.is_action_pressed("turn_left"):
		_turn(-t, 0.0)
	if Input.is_action_pressed("turn_right"):
		_turn(t, 0.0)
	if Input.is_action_pressed("move_forward"):
		_turn(0.0, -t)
	if Input.is_action_pressed("move_back"):
		_turn(0.0, t)
	if Input.is_action_just_pressed("interact"):
		look_closer()
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("inventory"):
		Sfx.play("ui_back", -4.0)
		_set_mode("grid")
		_refresh("")


func _set_mode(m: String) -> void:
	_mode = m
	_menu.visible = m == "menu"
	var big := m == "examine"
	for s in _slots:
		s.panel.visible = not big
	_evidence.visible = not big
	_cond.visible = not big
	_layout_view(big)
	if big:
		_desc.position = Vector2(20, 146)
		_desc.size = Vector2(280, 66)
	else:
		_desc.position = Vector2(20, 132)
		_desc.size = Vector2(222, 60)


## Opens the menu on the selected item: use it (or ready it), examine it, or go back.
func open_menu() -> void:
	var id := _selected_id()
	if id == "":
		return
	var kind: String = GameState.ITEMS[id].kind
	var first := "Use"
	if kind in ["melee", "gun"]:
		first = "Put away" if GameState.equipped == id else "Ready"
	_menu_opts = [first, "Examine", "Back"]
	_menu_sel = 0
	var slot: Panel = _slots[_sel].panel
	_menu.position = Vector2(minf(slot.position.x + SLOT_W - 18.0, GameState.ui_width() - 68.0), slot.position.y + 14.0)
	_set_mode("menu")
	_draw_menu()
	_refresh("")


func _draw_menu() -> void:
	for i in _menu_labels.size():
		var l: Label = _menu_labels[i]
		l.text = (("> " if i == _menu_sel else "  ") + str(_menu_opts[i])) if i < _menu_opts.size() else ""
		l.add_theme_color_override("font_color", Color(0.90, 0.76, 0.45) if i == _menu_sel else Color(0.92, 0.90, 0.86))


## What happens when an option is picked from an item's menu. Public so tests can drive it.
func pick(option: String) -> void:
	match option:
		"Examine":
			examine()
		"Back":
			_set_mode("grid")
			_refresh("")
		_:
			_set_mode("grid")
			_use()


func examine() -> void:
	if _selected_id() == "":
		return
	GameState.log_event("examine", {"id": _selected_id()})
	_set_mode("examine")
	_refresh("")


## Look closely at the side that faces you. If it's the side the secret is on, you find it.
func look_closer() -> void:
	var id := _selected_id()
	if id == "":
		return
	var item: Dictionary = GameState.ITEMS[id]
	if not item.has("secret") or GameState.flags.get("secret_" + id, false):
		_refresh("Nothing you haven't seen.")
		return
	if not facing_secret():
		_refresh("Nothing new from this side. Turn it over.")
		return
	find_secret(id)


## The secret is found: say what it is, and do what it does.
func find_secret(id: String) -> void:
	var item: Dictionary = GameState.ITEMS[id]
	GameState.flags["secret_" + id] = true
	GameState.log_event("secret", {"id": id})
	Sfx.play("paper", -4.0)
	var text := str(item.secret)
	if item.has("gives"):
		var given := str(item.gives)
		var slot := GameState.inventory.find(id)
		GameState.remove_item(id)
		GameState.add_item(given)
		if GameState.ITEMS[given].kind != "ammo" and slot >= 0:
			# The new thing takes the old one's slot
			GameState.inventory.erase(given)
			GameState.inventory.insert(mini(slot, GameState.inventory.size()), given)
		# What you held is gone (or is something else now): back to the list, with what you found
		_set_mode("grid")
	_refresh(text)


func _selected_id() -> String:
	return GameState.inventory[_sel] if _sel < GameState.inventory.size() else ""


func _use() -> void:
	var id := _selected_id()
	if id == "":
		return
	var item: Dictionary = GameState.ITEMS[id]
	GameState.log_event("use", {"id": id, "health": player.health})
	match item.kind:
		"heal":
			if player.health >= player.MAX_HEALTH:
				_refresh("You don't need this yet.")
				return
			player.heal(item.amount)
			GameState.remove_item(id)
			_refresh("You wrap the worst of it. Better.")
		"key":
			_refresh("It goes in a lock somewhere. Use doors and it will be used automatically.")
		"seal":
			_refresh("It's made to fit a hollow. Find the door it belongs to and it will be used there.")
		"book":
			_refresh("You leaf through it. Every page is stuck to the next. Try examining it.")
		"melee", "gun":
			GameState.equipped = "" if GameState.equipped == id else id
			_refresh(("Ready: " + GameState.weapon_label() + ". Hold [{aim}] to raise it.") if GameState.equipped != "" else "You put it away.")
		"finisher":
			_refresh("Use it on a body on the floor, before it gets back up.")
		"curio":
			_refresh("It isn't any use here. Maybe somewhere else. Try examining it.")


func _refresh(note: String) -> void:
	for i in _slots.size():
		var id: String = GameState.inventory[i] if i < GameState.inventory.size() else ""
		var label := GameState.item_name(id) if id != "" else "-"
		if id != "" and GameState.ITEMS[id].kind in ["melee", "gun"]:
			label = GameState.weapon_label() if id == GameState.equipped else label
			if id == GameState.equipped:
				label = "> " + label
		_slots[i].label.text = label
		_slots[i].panel.add_theme_stylebox_override("panel", _style_sel if i == _sel else _style)
	var c: String = player.condition() if player else "Fine"
	_cond.text = "Condition: " + c
	var colors := {"Fine": Color(0.55, 0.85, 0.5), "Caution": Color(0.95, 0.75, 0.3), "Danger": Color(0.95, 0.3, 0.25)}
	_cond.add_theme_color_override("font_color", colors[c])
	var id := _selected_id()
	_show_model(id)
	_view.visible = id != ""
	_header.text = GameState.item_name(id).to_upper() if _mode == "examine" and id != "" else "ITEMS"
	if note != "":
		_desc.text = hud.keys(note)
	elif id == "":
		_desc.text = "Empty."
	else:
		_desc.text = hud.keys(GameState.ITEMS[id].desc)
		if GameState.flags.get("secret_" + id, false):
			_desc.text += " " + hud.keys(str(GameState.ITEMS[id].secret))
	match _mode:
		"examine":
			var turn := "Turn it with the stick" if hud.pad else "Turn it with W A S D"
			_footer.text = hud.keys(turn + "    [{interact}] Look closer    [{cancel}] Back")
		"menu":
			_footer.text = hud.keys("[{interact}] Choose    [{cancel}] Back")
		_:
			_footer.text = hud.keys("[{interact}] Use or examine    [{inventory}] Close")
	if GameState.leads.is_empty():
		_evidence.text = ""
	else:
		var names := GameState.leads.map(func(l) -> String: return GameState.item_name(l))
		_evidence.text = "Notebook, not yet sent: " + ", ".join(names)

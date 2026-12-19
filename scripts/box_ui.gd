extends Control
## The item box screen, as in the first Resident Evil: what's in the box on the left, what you carry
## on the right, each thing a picture with its count. Move the cursor with the stick or the d-pad
## (it crosses from one side to the other at the edge) and press A to move the thing under it across.
## B (or the item button) closes the box. Every box in the compound opens on the same store
## (GameState.box), which is kept with the night and saved only at a typewriter.

signal closed

const UI := preload("res://scripts/ui_skin.gd")
const ItemIcon := preload("res://scripts/item_icon.gd")
const COLS := 4

var hud: Node     # set by main
var main: Node    # set by main: it knows how every item looks
var inv_ui: Node  # set by main: the item screen, for its little worlds

var side := 1          # 0: the box, 1: what you carry
var sel := 0           # the cell picked on that side
var _scroll := 0       # the box's first row on screen
var _rows := 4         # box rows that fit
var _note := ""
var _opened_frame := -1
var _cells := [[], []] # per side: {panel, view, vp, pivot, shown, badge}
var _head := [null, null]
var _count := [null, null]
var _name: Label
var _note_l: Label
var _footer: UI.PromptBar
var _more_up: Label
var _more_down: Label
var _root: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.011, 0.013, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)


func open() -> void:
	_build()
	side = 1 if not GameState.inventory.is_empty() or GameState.box.is_empty() else 0
	sel = 0
	_scroll = 0
	_note = ""
	visible = true
	_opened_frame = Engine.get_process_frames()
	if hud and hud.has_method("set_overlay"):
		hud.set_overlay(true)
	_refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	if hud and hud.has_method("set_overlay"):
		hud.set_overlay(false)
	closed.emit()


## How many cells a side has: the box shows every row it has plus an empty one to drop into;
## your side shows every slot you can carry.
func size_of(s: int) -> int:
	return GameState.box.size() if s == 0 else GameState.max_slots()


## Lays the screen out for this window size, one panel each side.
func _build() -> void:
	if _root != null:
		_root.queue_free()
	_cells = [[], []]
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var scr: Vector2 = GameState.ui_size()
	var w := floorf(minf(scr.x - 12.0, 420.0))
	var ox := floorf((scr.x - w) / 2.0)
	var gap := 6.0
	var pw := floorf((w - gap) / 2.0)
	var top := 6.0
	var bottom := scr.y - 40.0      # room for the name, a note and the buttons
	var cell := floorf(minf((pw - 10.0) / COLS, 44.0))
	var inv_rows := int(ceil(GameState.max_slots() / float(COLS)))
	_rows = maxi(1, int((bottom - top - 22.0) / cell))
	var ph := 22.0 + maxf(_rows, inv_rows) * cell + 6.0
	for s in 2:
		var px := ox + (pw + gap) * s
		var f := UI.frame(_root, Vector2(px, top), Vector2(pw, ph))
		f.corners = true
		_head[s] = UI.label(_root, "Item box" if s == 0 else "You carry", Vector2(px + 6, top + 4), Vector2(pw - 12, 12), UI.BRASS)
		_count[s] = UI.label(_root, "", Vector2(px + 6, top + 4), Vector2(pw - 12, 12), UI.DIM)
		(_count[s] as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UI.rule(_root, Vector2(px + 5, top + 17), pw - 10)
		var gx := px + floorf((pw - cell * COLS) / 2.0)
		var n := _rows * COLS if s == 0 else GameState.max_slots()
		for i in n:
			var at := Vector2(gx + (i % COLS) * cell, top + 21 + int(i / COLS) * cell)
			var c := UI.frame(_root, at, Vector2(cell - 2, cell - 2))
			c.fill = UI.FILL_DEEP
			var wd: Dictionary = inv_ui._small_world(true)   # an icon, as in the item screen's slots
			var view: SubViewportContainer = wd.view
			view.position = Vector2(2, 2)
			view.size = Vector2(cell - 6, cell - 6)
			c.add_child(view)
			var badge := UI.label(c, "", Vector2(2, cell - 14), Vector2(cell - 7, 11), UI.INK)
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_cells[s].append({"panel": c, "view": view, "vp": wd.vp, "pivot": wd.pivot, "cam": wd.cam, "cam_base": wd.cam_base, "shown": "", "badge": badge})
	_more_up = UI.label(_root, "^", Vector2(ox + pw - 14, top + 4), Vector2(8, 11), UI.BRASS)
	_more_down = UI.label(_root, "v", Vector2(ox + pw - 14, top + ph - 12), Vector2(8, 11), UI.BRASS)
	var ty := top + ph + 4.0
	_name = UI.label(_root, "", Vector2(ox + 2, ty), Vector2(w - 4, 12), UI.BRASS)
	_note_l = UI.label(_root, "", Vector2(ox + 2, ty + 11), Vector2(w - 4, 12), UI.INK)
	_footer = UI.prompts(_root, Vector2(ox, scr.y - 14.0), Vector2(w, 12))


## The stack in cell `i` of side `s`, or {} for an empty cell.
func stack_in(s: int, i: int) -> Dictionary:
	if s == 0:
		return GameState.box[i] if i >= 0 and i < GameState.box.size() else {}
	return GameState.stack_at(i) if i >= 0 and i < GameState.inventory.size() else {}


## The number drawn on a cell: how many rounds, rolls or uses are left, what's in a gun.
static func badge_of(st: Dictionary) -> String:
	var id := str(st.get("id", ""))
	if id == "":
		return ""
	if st.has("n") and (id != GameState.BANDAGES or int(st.n) > 1):
		return str(int(st.n))
	if st.has("loaded"):
		return str(int(st.loaded))
	if st.has("wear") and not GameState.ITEMS.get(id, {}).get("unbreakable", false):
		return str(int(st.wear))
	return ""


func _refresh() -> void:
	if _root == null:
		return
	var nbox := GameState.box.size()
	var total_rows := maxi(1, int(ceil((nbox + 1) / float(COLS))))
	if side == 0:
		var row := int(sel / COLS)
		if row < _scroll:
			_scroll = row
		elif row >= _scroll + _rows:
			_scroll = row - _rows + 1
	_scroll = clampi(_scroll, 0, maxi(0, total_rows - _rows))
	(_count[0] as Label).text = "%d" % nbox if nbox > 0 else "Empty"
	(_count[1] as Label).text = "%d of %d" % [GameState.inventory.size(), GameState.max_slots()]
	_more_up.visible = _scroll > 0
	_more_down.visible = _scroll + _rows < total_rows
	for s in 2:
		for k in _cells[s].size():
			var c: Dictionary = _cells[s][k]
			var i: int = k + (_scroll * COLS if s == 0 else 0)
			var st := stack_in(s, i)
			var id := str(st.get("id", ""))
			(c.panel as UI.Frame).lit = (s == side and i == sel)
			(c.badge as Label).text = badge_of(st)
			var key := "%s:%s" % [id, badge_of(st)]
			if c.shown != key:
				c.shown = key
				_model(c, st)
				(c.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	var cur := stack_in(side, sel)
	_name.text = GameState.stack_label(cur) if not cur.is_empty() else ""
	_note_l.text = _note
	var verb := "Put in the box" if side == 1 else "Take it"
	_footer.text = hud.keys("[{interact}] %s    [{cancel}] Close the box" % verb) if hud else ""


## Puts a model of the stack in a cell's little world, as the same outlined icon the item screen
## shows: lit by the lamps, in the pose that shows its outline best, filling the cell.
func _model(c: Dictionary, st: Dictionary) -> void:
	var pivot: Node3D = c.pivot
	for ch in pivot.get_children():
		pivot.remove_child(ch)
		ch.queue_free()
	var id := str(st.get("id", ""))
	if id == "" or main == null or not GameState.ITEMS.has(id):
		return
	var look := Node3D.new()
	pivot.add_child(look)
	var kind := str(GameState.ITEMS[id].kind)
	var n := int(st.get("n", 0))
	if id == GameState.ROUNDS or id == GameState.SHELLS:
		kind = "ammo"
		n = mini(n, 7)   # drawn one by one: a handful reads as many
	main._item_look(look, id, kind, n, 0.0)
	var b: AABB = inv_ui._bounds(look, Transform3D.IDENTITY)
	var big := maxf(b.size.x, maxf(b.size.y, b.size.z))
	if big > 0.0:
		look.scale = Vector3.ONE * (1.0 / big)
		look.position = -b.get_center() * look.scale
	var base: Transform3D = c.cam_base
	pivot.basis = ItemIcon.pose(id, kind)
	var seen: AABB = inv_ui._bounds(pivot, base.affine_inverse() * pivot.transform)
	ItemIcon.fit(c.cam, base, seen, (c.view as Control).size)


## Moves the cursor: dx across (crossing to the other side at the edge), dy down.
func step(dx: int, dy: int) -> void:
	var col := sel % COLS
	var row := int(sel / COLS)
	if dx != 0:
		col += dx
		if col < 0 and side == 1:
			side = 0
			col = COLS - 1
			row += _scroll
		elif col >= COLS and side == 0:
			side = 1
			col = 0
			row -= _scroll
		col = clampi(col, 0, COLS - 1)
	row += dy
	var rows := int(ceil(size_of(side) / float(COLS))) if side == 1 else maxi(1, int(ceil((GameState.box.size() + 1) / float(COLS))))
	row = clampi(row, 0, maxi(0, rows - 1))
	sel = row * COLS + col
	if side == 1:
		sel = mini(sel, GameState.max_slots() - 1)
	Sfx.play("ui_move", -10.0)
	_note = ""
	_refresh()


## Moves the thing under the cursor to the other side. False when nothing moved.
func move_selected() -> bool:
	var st := stack_in(side, sel)
	if st.is_empty():
		Sfx.play("ui_deny", -6.0)
		return false
	var label := GameState.stack_label(st)
	if side == 1:
		GameState.box_put(GameState.inventory[sel], sel)
		_note = "You put the %s in the box." % label
	elif GameState.box_take(sel):
		_note = "You take out the %s." % label
	else:
		Sfx.play("ui_deny", -6.0)
		_note = "Your hands are full. Put something in first."
		_refresh()
		return false
	Sfx.play("ui_select", -8.0)
	_refresh()
	return true


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	if Input.is_action_just_pressed("turn_left"):
		step(-1, 0)
	elif Input.is_action_just_pressed("turn_right"):
		step(1, 0)
	elif Input.is_action_just_pressed("move_forward"):
		step(0, -1)
	elif Input.is_action_just_pressed("move_back"):
		step(0, 1)
	elif Input.is_action_just_pressed("interact"):
		move_selected()
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("inventory"):
		close()

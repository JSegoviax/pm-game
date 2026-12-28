extends Control
## The item screen. Pauses the game while open.
## Eight slots, as Jill had in the first game, and two more once the satchel is found: what you
## carry is a decision.
##
## The screen is the reporter's kit laid out: on the left a viewfinder with the selected item
## turning in it, its name and what it is underneath; on the right a press pass (who's carrying
## this, in what condition, with how many ribbons) over the slots, two rows of them, each showing
## the item itself; under everything, the description, typed out. Revolver rounds lie together in
## one slot, with how many there are (GameState.ROUNDS); bandages in packs of up to three.
##
## Pick an item to use it or examine it. Examining fills the page with the item, as a model you
## can turn over in your hands. Some items keep a secret on their other side: turn it to face
## you and look closer. The description always says when there's something to find.
##
## Some things are only half of something: pick one, choose Combine, then pick what to put it
## with (scripts/combine.gd says what goes together).
##
## Under the slots is the Files folder: every letter, log and diary page picked up so far
## (scripts/lore.gd). Files take no slot. Pick the folder to see the list, pick a file to
## read it on paper, and turn its pages left and right.

signal closed

const UI := preload("res://scripts/ui_skin.gd")

const FACE := Vector3(0, -1, 0)       # a secret is on an item's underside, the side you can't see
const TO_CAMERA := Vector3(0, 0.35, 1.0)
## The folder comes after the item slots, and the hour keys on the key ring after it (they take
## no slot). Where they are depends on how many slots there are tonight (see _sync_slots).
var FILES_SLOT := GameState.MAX_SLOTS
var RING_SLOT := GameState.MAX_SLOTS + 1
var COLS := GameState.MAX_SLOTS / 2   # two rows of slots
const HourKeys := preload("res://scripts/hour_keys.gd")
const NextLead := preload("res://scripts/next_lead.gd")
const Combine := preload("res://scripts/combine.gd")
const FileArt := preload("res://scripts/file_art.gd")
const ItemIcon := preload("res://scripts/item_icon.gd")   # how an item sits in a slot
const RING_W := 22.0
const SLOT_EMPTY := Color(0.022, 0.020, 0.022, 0.96)    # a recess
const SLOT_FULL := Color(0.090, 0.082, 0.076, 0.97)     # a plate with something on it
const SLOT_PICKED := Color(0.150, 0.128, 0.098, 0.98)
const LIST_X := 25.0         # where the titles start in the Files list, after each file's mark
const TYPE_RATE := 260.0     # characters a second the description types out at
const KIND_NAMES := {
	"key": "Key", "seal": "Seal", "book": "Book", "heal": "Medicine", "melee": "Weapon",
	"gun": "Firearm", "finisher": "Supply", "ribbon": "Supply", "curio": "Keepsake", "mend": "Supply",
	"ammo": "Ammunition", "flash": "Supply",
}

var player: Node  # set by main
var hud: Node     # set by main
var main: Node    # set by main: it knows how every item looks

var _sel := 0
var _mode := "grid"          # grid, menu (use or examine), combine (pick the other half), examine, files (the list) or read
var _combine_from := -1      # the slot of the item being combined
var _col := 0                # the column you left the slots from, to come back to it
var _file_sel := 0
var _page := 0
var _menu_sel := 0
var _menu_opts: Array = []
var _t := 0.0                # for the selection's slow pulse
var _lay := {}               # where everything goes on this screen size (see _layout)

# The page and its parts
var _page_root: Control
var _header: Label
var _clock: Label
var _rule: Control
var _vf: UI.Frame            # the viewfinder
var _caption: UI.Frame
var _name: Label
var _kind: Label
var _pass: UI.Frame          # the press pass
var _pass_title: Label
var _pass_who: Label
var _cond_title: Label
var _cond: Label
var _pulse: _Pulse           # the heartbeat beside the condition: its pace and colour say how hurt you are
var _slots: Array = []       # {panel, view, vp, pivot, shown, badge, tag}
var _folder: UI.Frame
var _folder_icon: Control
var _folder_label: Label
var _ring: Array = []        # a small tab for each hour key on the ring: {panel, label}
var _desc_frame: UI.Frame
var _desc: Label
var _evidence: Label
var _footer: UI.PromptBar
var _menu: UI.Frame
var _menu_bar: ColorRect
var _menu_labels: Array = []
var _list_frame: UI.Frame
var _list_bar: ColorRect
var _list: Label
var _more: Label
var _paper: UI.Frame
var _reader: Label
var _page_no: Label
var _marks: _Marks           # the small mark beside each title in the list: a letter, a book, a card
var _file_pic: Control       # the picture of the file picked in the list, or being read
var _file_pic_id := ""
var _measure: Label          # the reader's twin, for cutting a file into pages that fit the paper
var _page_cache := {}        # file id -> its pages on this screen

# The big view: a small world of its own, with a camera and lamps, where the selected item sits
var _view: SubViewportContainer
var _vp: SubViewport
var _cam: Camera3D
var _spot: Control          # a soft lamp-lit patch behind the item
var _vf_note: Label         # what the viewfinder says when there's no item to show
var _big_folder: Control
var _pivot: Node3D
var _shown := ""             # the item the big model is of
var _yaw := 0.0
var _pitch := 0.0
## The frame the screen opened in. The game opens it from its physics step, and with real
## buttons that same frame's process step still sees the press as new: without this, the Y or
## Tab that opened the screen would shut it again at once (the Deck's "Y does nothing").
var _opened_frame := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.011, 0.013, 0.985)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var grain := _Grain.new()
	grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(grain)

	_page_root = Control.new()
	_page_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page_root)
	var p := _page_root

	_header = UI.label(p, "ITEMS", Vector2.ZERO, Vector2(200, 12), UI.BRASS)
	_header.clip_text = true
	_clock = UI.label(p, "", Vector2.ZERO, Vector2(200, 12), UI.DIM)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rule = UI.rule(p, Vector2.ZERO, 10)

	# The viewfinder and its caption
	_vf = UI.frame(p, Vector2.ZERO, Vector2(10, 10))
	_vf.fill = UI.FILL_DEEP
	_vf.corners = true
	_spot = _Spot.new()
	_vf.add_child(_spot)
	_build_view()
	_vf_note = UI.label(_vf, "", Vector2.ZERO, Vector2(10, 11), UI.FAINT)
	_vf_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big_folder = _FolderIcon.new()
	_big_folder.scale = Vector2(4, 4)
	_vf.add_child(_big_folder)
	_caption = UI.frame(p, Vector2.ZERO, Vector2(10, 10))
	_name = UI.label(_caption, "", Vector2(5, 3), Vector2(10, 11), UI.BRASS)
	_name.clip_text = true
	_kind = UI.label(_caption, "", Vector2(5, 3), Vector2(10, 11), UI.DIM)
	_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# The press pass
	_pass = UI.frame(p, Vector2.ZERO, Vector2(10, 10))
	_pass_title = UI.label(_pass, "THE COURIER  PRESS", Vector2(6, 3), Vector2(10, 11), UI.DIM)
	_pass_who = UI.label(_pass, "", Vector2(6, 17), Vector2(10, 11), UI.INK)
	_pass_who.clip_text = true
	_cond_title = UI.label(_pass, "CONDITION", Vector2(6, 3), Vector2(10, 11), UI.DIM)
	_cond_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cond = UI.label(_pass, "", Vector2(6, 17), Vector2(10, 11), UI.CONDITION.Fine)
	_cond.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pulse = _Pulse.new()
	_pass.add_child(_pulse)

	# The slots, each with the item itself in it: as many as there can ever be, the ones not in
	# use tonight hidden
	for i in GameState.MOST_SLOTS:
		var f := UI.frame(p, Vector2.ZERO, Vector2(10, 10))
		f.fill = SLOT_EMPTY
		var w := _small_world(true)
		f.add_child(w.view)
		# Over the icon: the plate its count sits on, the READY tab, a weapon's wear
		var marks := _SlotMarks.new()
		f.add_child(marks)
		var badge := UI.label(f, "", Vector2.ZERO, Vector2(10, 11), UI.INK)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var tag := UI.label(f, "", Vector2(5, -3), Vector2(40, 11), UI.FILL_DEEP, 8, false)   # on a tab that sits on the frame's top edge, clear of the icon
		_slots.append({"panel": f, "view": w.view, "vp": w.vp, "pivot": w.pivot, "cam": w.cam, "cam_base": w.cam_base,
			"shown": "", "badge": badge, "tag": tag, "marks": marks})

	# The Files folder, under the slots
	_folder = UI.frame(p, Vector2.ZERO, Vector2(10, 10))
	_folder_icon = _FolderIcon.new()
	_folder.add_child(_folder_icon)
	_folder_label = UI.label(_folder, "Files (0)", Vector2(22, 3), Vector2(160, 11), UI.INK)
	for i in HourKeys.KEYS.size():
		var rp := UI.frame(p, Vector2.ZERO, Vector2(RING_W, 16))
		rp.visible = false
		var rl := UI.label(rp, "", Vector2(0, 3), Vector2(RING_W, 11), UI.BRASS)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ring.append({"panel": rp, "label": rl})

	# The description
	_desc_frame = UI.frame(p, Vector2.ZERO, Vector2(10, 10))
	_desc = UI.label(_desc_frame, "", Vector2(7, 5), Vector2(10, 10), UI.INK)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_evidence = UI.label(_desc_frame, "", Vector2(7, 5), Vector2(10, 11), UI.BRASS)
	_evidence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_evidence.max_lines_visible = 4

	# The Files list and the paper a file is read on
	_list_frame = UI.frame(p, Vector2.ZERO, Vector2(10, 10))
	_list_bar = ColorRect.new()
	_list_bar.color = Color(UI.BRASS, 0.18)
	_list_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_frame.add_child(_list_bar)
	_marks = _Marks.new()
	_list_frame.add_child(_marks)
	_list = UI.label(_list_frame, "", Vector2(LIST_X, 6), Vector2(10, 10), UI.INK)
	_list.clip_text = true
	_more = UI.label(_list_frame, "", Vector2.ZERO, Vector2(20, 11), UI.BRASS)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_paper = UI.frame(p, Vector2.ZERO, Vector2(10, 10))
	_paper.fill = UI.PAPER
	_paper.edge = UI.PAPER_EDGE.darkened(0.45)
	_paper.inner = UI.PAPER_EDGE
	_reader = UI.label(_paper, "", Vector2(12, 9), Vector2(10, 10), UI.PAPER_INK, 8, false)
	_reader.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_measure = UI.label(_paper, "", Vector2(12, 9), Vector2(10, 10), UI.PAPER_INK, 8, false)
	_measure.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_measure.visible = false
	_page_no = UI.label(_paper, "", Vector2.ZERO, Vector2(80, 11), UI.PAPER_EDGE.darkened(0.3), 8, false)
	_page_no.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_footer = UI.prompts(p, Vector2.ZERO, Vector2(10, 12))

	# The little menu that opens on an item: use it, or look at it closely
	_menu = UI.frame(p, Vector2.ZERO, Vector2(64, 42))
	_menu.fill = Color(0.03, 0.028, 0.028, 0.98)
	_menu.lit = true
	_menu.visible = false
	_menu_bar = ColorRect.new()
	_menu_bar.color = Color(UI.BRASS, 0.20)
	_menu_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(_menu_bar)
	for i in 4:
		_menu_labels.append(UI.label(_menu, "", Vector2(10, 4 + i * 12), Vector2(70, 11), UI.INK))
	_layout()


## Where everything goes. The page is laid out for the screen it's on: 426x266 on the Steam
## Deck, 320x240 at the smallest.
## Where the folder and the key ring sit, and how many columns of slots: from tonight's slots.
func _sync_slots() -> void:
	var n := GameState.max_slots()
	FILES_SLOT = n
	RING_SLOT = n + 1
	COLS = ceili(n / 2.0)


func _layout() -> void:
	_sync_slots()
	var scr: Vector2 = GameState.ui_size()
	var cw := floorf(minf(scr.x - 12.0, 414.0))
	var ch := floorf(scr.y - 12.0)
	var ox := floorf((scr.x - cw) / 2.0)
	var oy := 6.0
	var footer_y := oy + ch - 12.0
	var lines := 5 if ch >= 248.0 else 4
	var dh := lines * 11.0 + 10.0
	var desc_y := footer_y - 4.0 - dh
	var bt := oy + 18.0
	var uh := desc_y - 4.0 - bt
	var lw := floorf(cw * 0.40)
	var rw := cw - lw - 6.0
	var rx := ox + lw + 6.0
	var gy := bt + 34.0
	var cell_w := floorf((rw - 4.0 * (COLS - 1)) / COLS)
	var cell_h := floorf((uh - 34.0 - 16.0 - 8.0) / 2.0)
	var ph := footer_y - 6.0 - bt      # how tall the Files list and the paper stand
	_lay = {
		"ox": ox, "cw": cw, "bt": bt, "uh": uh, "lw": lw, "rx": rx, "rw": rw,
		"desc_y": desc_y, "dh": dh, "footer_y": footer_y, "ph": ph,
	}
	_header.position = Vector2(ox + 1, oy)
	_header.size = Vector2(cw * 0.7, 12)
	_clock.position = Vector2(ox + cw * 0.4, oy)
	_clock.size = Vector2(cw * 0.6 - 1, 12)
	_rule.position = Vector2(ox, oy + 13)
	_rule.size = Vector2(cw, 1)

	_caption.position = Vector2(ox, bt + uh - 16.0)
	_caption.size = Vector2(lw, 16)
	_name.size = Vector2(lw - 10, 11)
	_kind.size = Vector2(lw - 10, 11)

	_pass.position = Vector2(rx, bt)
	_pass.size = Vector2(rw, 30)
	_pass_title.size = Vector2(rw - 12, 11)
	_pass_who.size = Vector2(rw - 70, 11)
	_cond_title.size = Vector2(rw - 12, 11)
	_cond.size = Vector2(rw - 12, 11)
	_pass_who.position.y = 15
	_cond.position.y = 15
	_pulse.position = Vector2(rw - 126.0, 3)
	_pulse.size = Vector2(64, 11)
	for i in _slots.size():
		var s: Dictionary = _slots[i]
		var f: UI.Frame = s.panel
		f.position = Vector2(rx + (i % COLS) * (cell_w + 4.0), gy + (i / COLS) * (cell_h + 4.0))
		f.size = Vector2(cell_w, cell_h)
		f.visible = i < FILES_SLOT
		var v: SubViewportContainer = s.view
		v.position = Vector2(3, 3)
		v.size = Vector2(cell_w - 6, cell_h - 6)
		(s.badge as Label).position = Vector2(3, cell_h - 13)
		(s.badge as Label).size = Vector2(cell_w - 7, 11)
		(s.marks as Control).size = f.size
		s.shown = "?"   # the slot's size may have changed: draw its icon again to fit
	_folder.position = Vector2(rx, bt + uh - 16.0)
	_folder.size = Vector2(rw, 16)
	_folder_icon.position = Vector2(6, 4)
	_folder_label.position = Vector2(22, 3)

	_desc_frame.position = Vector2(ox, desc_y)
	_desc_frame.size = Vector2(cw, dh)
	_desc.size = Vector2(cw - 14, dh - 10)
	_evidence.position = Vector2(7, dh - 15)
	_evidence.size = Vector2(cw - 14, 11)

	# The Files list and the paper stand to the right of the file's picture, down to the footer
	_list_frame.position = Vector2(rx, bt)
	_list_frame.size = Vector2(rw, ph)
	_list.size = Vector2(rw - LIST_X - 8.0, ph - 10)
	_marks.size = _list_frame.size
	_more.position = Vector2(rw - 26, ph - 14)
	_paper.position = Vector2(rx, bt)
	_paper.size = Vector2(rw, ph)
	_reader.size = Vector2(rw - 24, ph - 26)
	_measure.size = _reader.size
	_page_no.position = Vector2(rw - 92, ph - 15)
	_page_cache.clear()
	_drop_file_picture()

	_footer.position = Vector2(ox, footer_y)
	_footer.size = Vector2(cw, 12)
	var paper := _mode == "files" or _mode == "read"
	_place_view(_mode == "examine", paper)
	_place_desc(paper)


func _place_view(big: bool, paper := false) -> void:
	if _lay.is_empty():
		return
	_vf.position = Vector2(_lay.ox, _lay.bt)
	if big:
		_vf.size = Vector2(_lay.cw, _lay.desc_y - 4.0 - _lay.bt)
	elif paper:
		# A file's picture stands as tall as the list beside it, less its caption and byline
		_vf.size = Vector2(_lay.lw, _lay.ph - _byline_h() - 4.0 - 20.0)
	else:
		_vf.size = Vector2(_lay.lw, _lay.uh - 20.0)
	_view.position = Vector2(3, 3)
	_view.size = _vf.size - Vector2(6, 6)
	_spot.position = Vector2(3, 3)
	_spot.size = _vf.size - Vector2(6, 6)
	_vf_note.position = Vector2(0, floorf(_vf.size.y / 2.0) - 6.0)
	_vf_note.size = Vector2(_vf.size.x, 11)
	_big_folder.position = (_vf.size - Vector2(48, 32)) / 2.0
	if _cam:
		_cam.fov = 26.0 if big else 32.0   # a closer look when examining


## How tall the box is that says who wrote a file and when: two lines under the picture, three
## where the screen is narrow.
func _byline_h() -> float:
	return (2 if _lay.lw >= 150.0 else 3) * 11.0 + 10.0


## The caption and the words under the viewfinder: across the page for an item; for a file,
## snug under its picture (what it is, then who wrote it and when), beside the list or the paper.
func _place_desc(paper: bool) -> void:
	if _lay.is_empty():
		return
	var w: float = _lay.lw if paper else _lay.cw
	var h: float = _byline_h() if paper else _lay.dh
	var y: float = _lay.bt + _lay.ph - h if paper else _lay.desc_y
	_desc_frame.position = Vector2(_lay.ox, y)
	_desc_frame.size = Vector2(w, h)
	_desc.size = Vector2(w - 14, h - 10)
	_desc.max_lines_visible = maxi(1, int(_desc.size.y / 11.0))
	_caption.position = Vector2(_lay.ox, (y - 4.0 if paper else _lay.bt + _lay.uh) - 16.0)


## A small world of its own, with a camera and two lamps, where an item sits.
func _make_world(vp: SubViewport, fov := 32.0) -> Node3D:
	vp.own_world_3d = true
	vp.transparent_bg = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.45, 0.42, 0.40)
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	vp.add_child(env)
	var cam := Camera3D.new()
	cam.fov = fov
	vp.add_child(cam)
	cam.look_at_from_position(TO_CAMERA.normalized() * 3.2, Vector3.ZERO)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.9, 0.75)
	key.light_energy = 1.2
	vp.add_child(key)
	key.look_at_from_position(Vector3(1.5, 2.5, 2.0), Vector3.ZERO)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.5, 0.6, 0.9)
	rim.light_energy = 0.5
	vp.add_child(rim)
	rim.look_at_from_position(Vector3(-2.0, 0.5, -1.5), Vector3.ZERO)
	var pivot := Node3D.new()
	vp.add_child(pivot)
	return pivot


func _build_view() -> void:
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vf.add_child(_view)
	_vp = SubViewport.new()
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.add_child(_vp)
	_pivot = _make_world(_vp)
	for c in _vp.get_children():
		if c is Camera3D:
			_cam = c


## A little world for one item. `icon`: it's a slot's icon (see item_icon.gd), drawn with a
## dark outline; the camera is set flat to fit each item as it's put in.
func _small_world(icon := false) -> Dictionary:
	var view := SubViewportContainer.new()
	view.stretch = true
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.add_child(vp)
	var pivot := _make_world(vp, 24.0)
	var cam: Camera3D = null
	for c in vp.get_children():
		if c is Camera3D:
			cam = c
	if icon:
		view.material = ItemIcon.material()
	return {"view": view, "vp": vp, "pivot": pivot, "cam": cam, "cam_base": cam.transform}


## Puts a model of the item in a little world, sized to fill it. `reach`: size it so that it
## stays that far inside the picture's centre however it's turned (the viewfinder, where it
## turns); 0 sizes it by its longest side.
func _put_model(pivot: Node3D, id: String, count := 0, reach := 0.0) -> void:
	for c in pivot.get_children():
		pivot.remove_child(c)
		c.queue_free()
	if id == "" or main == null or not main.has_method("_item_look"):
		return
	var look := Node3D.new()
	pivot.add_child(look)
	# No glow of its own here (the last argument): the screen's lamps light it, so its shapes show
	if id == GameState.ROUNDS or id == GameState.SHELLS:
		main._item_look(look, id, "ammo", GameState.ammo_of(id), 0.0)   # as many rounds (or shells) as there are
	else:
		main._item_look(look, id, str(GameState.ITEMS[id].kind), count, 0.0)   # count: rolls in a pack of bandages
	var box := _bounds(look, Transform3D.IDENTITY)
	var size := maxf(box.size.x, maxf(box.size.y, box.size.z))
	if size <= 0.0:
		return
	look.scale = Vector3.ONE * (1.0 / size if reach <= 0.0 else reach * 2.0 / box.size.length())
	look.position = -box.get_center() * look.scale


## The big model, for the viewfinder.
func _show_model(id: String) -> void:
	var key := _model_key(id, _sel)
	if key == _shown:
		return
	_shown = key
	_put_model(_pivot, id, GameState.pack_at(_sel), 0.72)   # as big as the viewfinder holds, Examine included
	_yaw = 0.4
	_pitch = 0.9   # most items lie flat: tip them up so you see their face
	_turn(0.0, 0.0)


## Each slot shows what's in it, sat at a three-quarter view, drawn once.
func _refresh_slot_models() -> void:
	for i in _slots.size():
		var s: Dictionary = _slots[i]
		var id: String = GameState.inventory[i] if i < GameState.inventory.size() else ""
		if s.shown != _model_key(id, i):
			s.shown = _model_key(id, i)
			_put_model(s.pivot, id, GameState.pack_at(i))
			if id != "":
				# The icon: the item in the pose that shows its outline best, filling the slot
				var pivot: Node3D = s.pivot
				var cam: Camera3D = s.cam
				var base: Transform3D = s.cam_base
				pivot.basis = ItemIcon.pose(id, str(GameState.ITEMS[id].kind))
				var seen := _bounds(pivot, base.affine_inverse() * pivot.transform)
				ItemIcon.fit(cam, base, seen, (s.view as Control).size)
		(s.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## What a slot's model was built from: the item, and for rounds how many (they're drawn one by one),
## for bandages how many rolls in the pack in `slot`.
func _model_key(id: String, slot := -1) -> String:
	if id == GameState.ROUNDS or id == GameState.SHELLS:
		return "%s:%d" % [id, mini(GameState.ammo_of(id), 7)]
	if id == GameState.BANDAGES:
		return "%s:%d" % [id, GameState.pack_at(slot)]
	return id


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
	_opened_frame = Engine.get_process_frames()
	_tonic_asked = false
	get_tree().paused = true
	_layout()
	_sel = clampi(_sel, 0, FILES_SLOT + GameState.key_ring.size())
	_set_mode("grid")
	_refresh("")
	if hud and hud.has_method("set_overlay"):
		hud.set_overlay(true)
	Sfx.play("ui_open", -4.0)
	# In over a few frames: the page settles from just below
	modulate.a = 0.0
	_page_root.position.y = 6.0
	var tw := create_tween().set_parallel().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 1.0, 0.12)
	tw.tween_property(_page_root, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false
	modulate.a = 1.0
	_page_root.position.y = 0.0
	_set_mode("grid")
	get_tree().paused = false
	if hud and hud.has_method("set_overlay"):
		hud.set_overlay(false)
	if is_inside_tree():
		Sfx.play("ui_close", -5.0)
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	var lit: UI.Frame = _folder
	if _sel < FILES_SLOT:
		lit = _slots[_sel].panel
	elif _sel >= RING_SLOT and _sel - RING_SLOT < _ring.size():
		lit = _ring[_sel - RING_SLOT].panel
	lit.pulse = pulse
	lit.queue_redraw()
	# The picked item lifts a pixel and settles, twice a second: motion says "this one" as
	# well as the brass frame does
	for i in _slots.size():
		var up := i == _sel and _mode in ["grid", "menu", "combine"] and fmod(_t, 1.0) < 0.5
		(_slots[i].view as Control).position.y = 2.0 if up else 3.0
	_pulse.beat(delta)
	# The description types itself out
	if _desc.visible_characters >= 0:
		_desc.visible_characters += maxi(1, int(TYPE_RATE * delta))
		if _desc.visible_characters >= _desc.get_total_character_count():
			_desc.visible_characters = -1
	if Engine.get_process_frames() == _opened_frame:
		return   # the press that opened the screen isn't one for the screen
	match _mode:
		"grid": _grid_input(delta)
		"menu": _menu_input()
		"combine": _combine_input()
		"examine": _examine_input(delta)
		"files": _files_input()
		"read": _read_input()


func _grid_input(delta: float) -> void:
	_turn(delta * 0.8, 0.0)   # the item in the viewfinder turns slowly by itself
	var moved := true
	var n := FILES_SLOT + 1 + GameState.key_ring.size()
	if _sel < FILES_SLOT:
		_col = _sel % COLS
	if Input.is_action_just_pressed("turn_left"):
		_sel = (_sel - 1 + n) % n
	elif Input.is_action_just_pressed("turn_right"):
		_sel = (_sel + 1) % n
	elif Input.is_action_just_pressed("move_forward"):
		# Up from the top row is the folder; up from the folder, the bottom row
		if _sel >= FILES_SLOT:
			_sel = FILES_SLOT - COLS + _col
		elif _sel < COLS:
			_sel = FILES_SLOT
		else:
			_sel -= COLS
	elif Input.is_action_just_pressed("move_back"):
		if _sel >= FILES_SLOT:
			_sel = _col
		elif _sel >= FILES_SLOT - COLS:
			_sel = FILES_SLOT
		else:
			_sel += COLS
	else:
		moved = false
	if moved:
		Sfx.play("ui_move", -8.0)
		_refresh("")
	elif Input.is_action_just_pressed("interact"):
		if _sel == FILES_SLOT:
			Sfx.play("ui_select", -4.0)
			open_files()
		elif _selected_id() != "":
			Sfx.play("ui_select", -4.0)
			open_menu()
		else:
			Sfx.play("ui_deny", -8.0)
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


## Picking what to put the item with: move among the slots, pick one, or go back.
func _combine_input() -> void:
	var n := FILES_SLOT
	var moved := true
	if Input.is_action_just_pressed("turn_left"):
		_sel = (_sel - 1 + n) % n
	elif Input.is_action_just_pressed("turn_right"):
		_sel = (_sel + 1) % n
	elif Input.is_action_just_pressed("move_forward"):
		_sel = (_sel - COLS + n) % n
	elif Input.is_action_just_pressed("move_back"):
		_sel = (_sel + COLS) % n
	else:
		moved = false
	if moved:
		Sfx.play("ui_move", -8.0)
		_refresh("")
	elif Input.is_action_just_pressed("interact"):
		combine_with(_sel)
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("inventory"):
		Sfx.play("ui_back", -4.0)
		_sel = _combine_from
		_combine_from = -1
		_set_mode("grid")
		_refresh("")


## Starts combining the selected item: the next pick is what to put it with.
func start_combine() -> void:
	if _sel >= FILES_SLOT or _selected_id() == "":
		return
	_combine_from = _sel
	# Start on the next thing in the case, so one press is usually enough
	var n := GameState.inventory.size()
	if n > 1:
		_sel = (_sel + 1) % n
	_set_mode("combine")
	_refresh("")


## Puts the item being combined with the one in `slot`. Public so tests can drive it.
func combine_with(slot: int) -> void:
	if _combine_from < 0:
		return
	if slot == _combine_from or slot >= GameState.inventory.size():
		Sfx.play("ui_deny", -8.0)
		_refresh("Pick something else to put it with." if slot == _combine_from else "There's nothing in that slot.")
		return
	var out: Dictionary = Combine.combine(_combine_from, slot)
	if not out.ok:
		Sfx.play("ui_deny", -6.0)
		_refresh(str(out.text))
		return
	Sfx.play("combine", -4.0)
	_combine_from = -1
	_sel = int(out.slot)
	_set_mode("grid")
	_refresh(str(out.text))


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
	var was := _mode
	_mode = m
	_menu.visible = m == "menu"
	var big := m == "examine"
	var paper := m == "files" or m == "read"
	var kit := not big and not paper
	if m != "combine":
		_combine_from = -1
	for i in _slots.size():
		_slots[i].panel.visible = kit and i < FILES_SLOT   # the satchel's two only once it's found
	_folder.visible = kit
	for i in _ring.size():
		_ring[i].panel.visible = kit and i < GameState.key_ring.size()
	_pass.visible = kit
	_caption.visible = kit or paper
	_clock.visible = kit
	_list_frame.visible = m == "files"
	_paper.visible = m == "read"
	# A file keeps the viewfinder: its picture goes where an item would, with what it is
	# under it and who wrote it under that
	_place_desc(paper)
	if paper:
		_view.visible = false
		_big_folder.visible = false
		_vf_note.text = ""
	else:
		_drop_file_picture()
	if big != (was == "examine") and not _lay.is_empty() and visible and is_inside_tree():
		# The viewfinder opens out to fill the page, or closes back to its corner
		var from_size := _vf.size
		_place_view(big, paper)
		var to_size := _vf.size
		_vf.size = from_size
		_view.size = from_size - Vector2(6, 6)
		var tw := create_tween().set_parallel().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_vf, "size", to_size, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_view, "size", to_size - Vector2(6, 6), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_place_view(big, paper)


# ---------------------------------------------------------------- the Files folder

func _lore() -> Node:
	return main.lore if main and "lore" in main and main.lore else null


## The files in the folder, in the order they were found.
func files() -> Array:
	var l := _lore()
	return l.folder() if l else []


func _list_rows() -> int:
	return maxi(4, int((_list_frame.size.y - 12.0) / 11.0))


## Puts file `id` in the viewfinder: its picture, what it is, and where it comes in the folder.
func _show_file(id: String) -> void:
	var inf: Dictionary = _lore().info(id)
	if id != _file_pic_id or _file_pic == null:
		_drop_file_picture()
		_file_pic = FileArt.picture(id, inf, _vf.size - Vector2(6, 6))
		_file_pic.position = Vector2(3, 3)
		_file_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vf.add_child(_file_pic)
		_file_pic_id = id
	_name.text = FileArt.kind(id, inf)
	_name.add_theme_color_override("font_color", UI.BRASS)
	_kind.text = "%d of %d" % [_file_sel + 1, files().size()]
	_name.size.x = maxf(20.0, _caption.size.x - 12.0 - _kind.get_minimum_size().x)


func _drop_file_picture() -> void:
	if _file_pic != null:
		_file_pic.queue_free()
	_file_pic = null
	_file_pic_id = ""


## The picture in the viewfinder while the folder is open (null when it's empty). For tests.
func file_picture() -> Control:
	return _file_pic


## A file's words cut into pages that fit the paper on this screen, measured in the pixel
## font, so nothing runs off the page beside the picture. Public so tests can read it.
func file_pages(id: String) -> Array:
	if _page_cache.has(id):
		return _page_cache[id]
	var l := _lore()
	_measure.size.x = _reader.size.x
	var max_lines := maxi(3, int(_reader.size.y / maxf(1.0, float(_reader.get_line_height()))))
	var ps: Array = l.paginate_fit(l.text(id), func(page: String) -> bool:
		_measure.text = page
		return _measure.get_line_count() <= max_lines)
	_page_cache[id] = ps
	return ps


## Opens the folder: the list of files.
func open_files() -> void:
	_file_sel = clampi(_file_sel, 0, maxi(0, files().size() - 1))
	_set_mode("files")
	_refresh("")


## Opens the selected file at its first page. Public so tests can drive it.
func read_file(index := -1) -> void:
	var fs := files()
	if index >= 0:
		_file_sel = index
	if _file_sel >= fs.size():
		return
	_page = 0
	GameState.log_event("reread", {"id": fs[_file_sel]})
	Sfx.play("paper", -6.0)
	_set_mode("read")
	_refresh("")


## Turns a page of the file being read (+1 forward, -1 back). Public so tests can drive it.
func turn_page(step: int) -> void:
	var ps: Array = file_pages(files()[_file_sel])
	var to := clampi(_page + step, 0, ps.size() - 1)
	if to != _page:
		_page = to
		Sfx.play("paper", -8.0)
		_refresh("")


func _held(action: String, delta: float) -> bool:
	if hud and hud.has_method("held"):
		return hud.held(action, delta)
	return Input.is_action_just_pressed(action)


func _files_input() -> void:
	var fs := files()
	var dt := get_process_delta_time()
	# Holding up or down runs through the list (a tap at an end wraps; a hold stops there)
	if not fs.is_empty() and _held("move_forward", dt):
		if not (hud.repeated and _file_sel == 0):
			_file_sel = (_file_sel - 1 + fs.size()) % fs.size()
			Sfx.play("ui_move", -6.0)
			_refresh("")
	elif not fs.is_empty() and _held("move_back", dt):
		if not (hud.repeated and _file_sel == fs.size() - 1):
			_file_sel = (_file_sel + 1) % fs.size()
			Sfx.play("ui_move", -6.0)
			_refresh("")
	elif Input.is_action_just_pressed("interact"):
		read_file()
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("inventory"):
		Sfx.play("ui_back", -4.0)
		_set_mode("grid")
		_refresh("")


func _read_input() -> void:
	if Input.is_action_just_pressed("turn_right") or Input.is_action_just_pressed("interact"):
		turn_page(1)
	elif Input.is_action_just_pressed("turn_left"):
		turn_page(-1)
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("inventory"):
		Sfx.play("ui_back", -4.0)
		_set_mode("files")
		_refresh("")


func _draw_files() -> void:
	var fs := files()
	var l := _lore()
	var rows := _list_rows()
	var first := clampi(_file_sel - rows / 2, 0, maxi(0, fs.size() - rows))
	var lines := []
	var marks := []
	for i in range(first, mini(fs.size(), first + rows)):
		lines.append(str(l.info(fs[i]).title))
		marks.append(FileArt.family(fs[i], l.info(fs[i])))
	_marks.show_rows(marks, _file_sel - first)
	_list.text = "\n".join(lines) if not fs.is_empty() else "Nothing yet."
	_list.add_theme_color_override("font_color", UI.INK if not fs.is_empty() else UI.DIM)
	_list_bar.visible = not fs.is_empty()
	_list_bar.position = Vector2(4, 6 + (_file_sel - first) * 11 - 1)
	_list_bar.size = Vector2(_list_frame.size.x - 8, 12)
	if fs.is_empty():
		_drop_file_picture()
		_big_folder.visible = true
		_name.text = "Files"
		_kind.text = ""
	else:
		_big_folder.visible = false
		_show_file(fs[_file_sel])
	var more := ""
	if first > 0:
		more += "▲"
	if first + rows < fs.size():
		more += "▼"
	_more.text = more
	_set_desc(l.byline(fs[_file_sel]) if not fs.is_empty() else "Letters, logs and pages you pick up go here.")
	_header.text = "FILES (%d)" % fs.size()
	_footer.text = hud.keys("[{interact}] Read    [{cancel}] Back") if not fs.is_empty() else hud.keys("[{cancel}] Back")


func _draw_page() -> void:
	var l := _lore()
	var id: String = files()[_file_sel]
	var ps: Array = file_pages(id)
	_page = clampi(_page, 0, ps.size() - 1)
	_header.text = str(l.info(id).title).to_upper()
	_reader.text = str(ps[_page])
	_show_file(id)
	_set_desc(l.byline(id))
	_page_no.text = "%d / %d" % [_page + 1, ps.size()] if ps.size() > 1 else ""
	if ps.size() > 1:
		var turn := "Left/Right" if hud.pad else "A/D"
		_footer.text = hud.keys("Page %d of %d    [%s] Turn the page    [{cancel}] Back" % [_page + 1, ps.size(), turn])
	else:
		_footer.text = hud.keys("[{cancel}] Back")


## Opens the menu on the selected item: use it (or ready it), examine it, or go back.
func open_menu() -> void:
	var id := _selected_id()
	if id == "":
		return
	var kind: String = GameState.ITEMS[id].kind
	var first := "Use"
	if kind in ["melee", "gun"]:
		first = "Put away" if GameState.equipped == id else "Ready"
	elif kind == "ammo":
		first = "Load"
	_menu_opts = [first, "Examine", "Combine", "Back"]
	if _sel >= RING_SLOT:
		_menu_opts = ["Examine", "Back"]   # an hour key opens its doors by itself
	_menu_sel = 0
	var slot: UI.Frame = _slots[_sel].panel if _sel < FILES_SLOT else _ring[_sel - RING_SLOT].panel
	var w := 72.0
	_menu.size = Vector2(w, 6 + _menu_opts.size() * 12 + 2)
	var x := slot.position.x + slot.size.x - 16.0
	if x + w > _lay.ox + _lay.cw:
		x = slot.position.x - w + 16.0
	var y := slot.position.y + 12.0
	if y + _menu.size.y > _lay.desc_y:
		y = _lay.desc_y - _menu.size.y - 2.0
	_menu.position = Vector2(x, y)
	_set_mode("menu")
	_draw_menu()
	_refresh("")
	_menu.pivot_offset = Vector2(w / 2.0, 0)
	_menu.scale = Vector2(1, 0.5)
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(_menu, "scale", Vector2.ONE, 0.08)


func _draw_menu() -> void:
	for i in _menu_labels.size():
		var l: Label = _menu_labels[i]
		var on := i == _menu_sel
		l.text = (("► " if on else "") + str(_menu_opts[i])) if i < _menu_opts.size() else ""
		l.position = Vector2(6 if on else 13, 4 + i * 12)
		l.add_theme_color_override("font_color", UI.BRASS if on else UI.INK)
	_menu_bar.position = Vector2(3, 4 + _menu_sel * 12)
	_menu_bar.size = Vector2(_menu.size.x - 6, 11)


## What happens when an option is picked from an item's menu. Public so tests can drive it.
func pick(option: String) -> void:
	match option:
		"Examine":
			examine()
		"Combine":
			start_combine()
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
		Sfx.play("ui_move", -8.0, 0.8)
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
		var had: bool = GameState.inventory.has(given)   # rounds may already have their slot
		GameState.remove_item(id)
		GameState.add_item(given)
		if not had and slot >= 0 and GameState.inventory.has(given):
			# The new thing takes the old one's slot
			GameState.inventory.erase(given)
			GameState.inventory.insert(mini(slot, GameState.inventory.size()), given)
		# What you held is gone (or is something else now): back to the list, on what you found
		if GameState.inventory.has(given):
			_sel = GameState.inventory.find(given)
		_set_mode("grid")
	_refresh(text)


func _selected_id() -> String:
	if _sel >= RING_SLOT:
		return GameState.key_ring[_sel - RING_SLOT] if _sel - RING_SLOT < GameState.key_ring.size() else ""
	return GameState.inventory[_sel] if _sel < FILES_SLOT and _sel < GameState.inventory.size() else ""


var _tonic_asked := false   # Use on the tonic once to read the label, twice to drink it


## The tonic heals everything and takes the reporter's name. It asks first.
func _use_tonic(id: String) -> void:
	if not _tonic_asked:
		_tonic_asked = true
		_refresh("It would mend everything. The label says you won't need your name. Use it again to drink it.")
		return
	_tonic_asked = false
	player.heal(player.MAX_HEALTH)
	var was: String = GameState.drink_tonic()
	Sfx.play("bandage", -4.0)
	_refresh("It tastes of nothing, and then of nothing else. Every hurt is gone. Your press pass says Number %d now. %s was someone else." % [int(GameState.meta.reporter), was])


func _use() -> void:
	var id := _selected_id()
	if id == "":
		return
	var item: Dictionary = GameState.ITEMS[id]
	GameState.log_event("use", {"id": id, "health": player.health})
	if item.get("costs_name", false):
		_use_tonic(id)
		return
	_tonic_asked = false
	match item.kind:
		"heal":
			if player.health >= player.MAX_HEALTH:
				Sfx.play("ui_deny", -6.0)
				_refresh("You don't need this yet.")
				return
			player.heal(item.amount)
			GameState.use_one(id, _sel)   # a pack of bandages gives up one roll
			Sfx.play("bandage", -4.0)
			match id:
				"iodine": _refresh("It stings badly. A little better, and the rest of the bottle is gone.")
				"field_dressing": _refresh("You press the dressing on and bind it tight. Much better.")
				_: _refresh("You wrap the worst of it. Better.")
		"key":
			_refresh("It goes in a lock somewhere. Use doors and it will be used automatically.")
		"seal":
			_refresh("It's made to fit a hollow. Find the door it belongs to and it will be used there.")
		"book":
			_refresh("You leaf through it. Every page is stuck to the next. Try examining it.")
		"melee", "gun":
			GameState.equipped = "" if GameState.equipped == id else id
			Sfx.play("item", -6.0)
			_refresh(("Ready: " + GameState.weapon_label() + ". Hold [{aim}] to raise it.") if GameState.equipped != "" else "You put it away.")
		"finisher":
			_refresh("Use it on a body on the floor, before it gets back up.")
		"ribbon":
			_refresh("It fits a typewriter. Each use of one takes a ribbon.")
		"ammo":
			_refresh(Combine.load_gun(id))
		"curio":
			_refresh("It isn't any use here. Maybe somewhere else. Try examining it.")
		"flash":
			if not main.hostile_here():
				Sfx.play("ui_deny", -6.0)
				_refresh("There's nobody here to use it on. The bulbs won't come again.")
				return
			close()
			main.bath.use_flash()
		"mend":
			_refresh("Not on its own. Choose Combine and pick a weapon to wind it round.")


## What the item is, in a word or two, with how much is left of it.
func _kind_line(id: String) -> String:
	if id == "":
		return ""
	var item: Dictionary = GameState.ITEMS[id]
	var k: String = item.kind
	if HourKeys.KEYS.has(id):
		return "Hour key"
	var ready := GameState.equipped == id
	if k == "melee":
		if item.get("unbreakable", false):
			return "Ready" if ready else "Weapon"
		var left := int(GameState.wear.get(id, 0))
		return "%s, %d %s" % ["Ready" if ready else "Weapon", left, "swing" if left == 1 else "swings"]
	if k == "gun":
		if GameState.unlimited():
			return "Ready" if ready else "Firearm"
		return "%s, %d loaded" % ["Ready" if ready else "Firearm", GameState.loaded(id)]
	if k == "flash":
		var bulbs := int(GameState.wear.get(id, 0))
		return "%d %s" % [bulbs, "bulb" if bulbs == 1 else "bulbs"]
	if id == GameState.BANDAGES:
		var rolls := GameState.pack_at(_sel)
		return "Medicine, %d %s" % [rolls, "roll" if rolls == 1 else "rolls"]
	if k == "ammo":
		return GameState.ammo_words(GameState.ammo_slot(id), GameState.ammo_of(id))
	return str(KIND_NAMES.get(k, ""))


## Sets the description and types it out from the start, unless it's the same text.
## How many lines a label's words wrap to at this width (counted from the font, so a description
## still typing itself out counts whole).
func _lines_of(l: Label, t: String, width: float) -> int:
	if t == "":
		return 0
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var n := 0
	for para in t.split("\n"):
		var h := font.get_multiline_string_size(para, HORIZONTAL_ALIGNMENT_LEFT, width, fs, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
		n += maxi(1, int(round(h / font.get_height(fs))))
	return n


func _set_desc(t: String) -> void:
	if t == _desc.text:
		return
	_desc.text = t
	_desc.visible_characters = 0 if visible else -1


func _refresh(note: String) -> void:
	if _mode == "files" or _mode == "read":
		_evidence.visible = false
		_desc.add_theme_color_override("font_color", UI.INK)
		if _mode == "files":
			_draw_files()
		else:
			_draw_page()
		return
	var count := files().size()
	_folder_label.text = "Files (%d)" % count
	_folder.lit = _sel == FILES_SLOT and _mode != "examine"
	# The hour keys hang beside the folder, and the folder gives them the room
	var ring: Array = GameState.key_ring
	_folder.size.x = _lay.get("rw", 240.0) - ring.size() * (RING_W + 4.0)
	for i in _ring.size():
		var rp: UI.Frame = _ring[i].panel
		rp.visible = i < ring.size() and _mode in ["grid", "menu", "combine"]
		if i >= ring.size():
			continue
		rp.position = Vector2(_folder.position.x + _folder.size.x + 4.0 + i * (RING_W + 4.0), _folder.position.y)
		rp.size = Vector2(RING_W, 16)
		(_ring[i].label as Label).text = str(HourKeys.KEYS[ring[i]].hour).left(1)
		rp.lit = _sel == RING_SLOT + i and _mode != "examine"
	_refresh_slot_models()
	for i in _slots.size():
		var s: Dictionary = _slots[i]
		var id: String = GameState.inventory[i] if i < GameState.inventory.size() else ""
		var panel: UI.Frame = s.panel
		panel.lit = (i == _sel or i == _combine_from) and _mode != "examine"
		# Three states you can tell apart without colour: an empty slot is a dark recess, a full
		# one a lighter plate, the picked one brighter again inside its brass frame
		panel.fill = SLOT_EMPTY if id == "" else (SLOT_PICKED if panel.lit else SLOT_FULL)
		panel.edge = UI.EDGE.darkened(0.25) if id == "" else UI.EDGE
		panel.inner = Color(0.15, 0.135, 0.12) if id == "" else UI.EDGE_LIGHT
		panel.queue_redraw()
		var badge: Label = s.badge
		var tag: Label = s.tag
		var marks: _SlotMarks = s.marks
		badge.text = ""
		tag.text = ""
		marks.pips = -1
		if id != "":
			var it: Dictionary = GameState.ITEMS[id]
			if it.kind == "melee" and not it.get("unbreakable", false):
				# How much is left in a weapon is a row of pips, not a number: numbers are for
				# things you count (rounds, rolls of bandage)
				marks.pips = int(GameState.wear.get(id, 0))
				marks.pips_of = maxi(int(it.get("uses", 0)), marks.pips)
			elif it.kind == "ammo":
				badge.text = str(GameState.ammo_of(id))
			elif it.kind == "gun" and not GameState.unlimited():
				badge.text = str(GameState.loaded(id))   # what's in the gun; the spare are on their own slot
			elif id == GameState.BANDAGES:
				badge.text = str(GameState.pack_at(i))
			tag.text = "READY" if id == GameState.equipped else ""
			if _mode == "combine" and i == _combine_from:
				tag.text = "WITH"
		marks.tab_w = (tag.get_minimum_size().x + 5.0) if tag.text != "" else 0.0
		marks.count_w = (badge.get_minimum_size().x + 5.0) if badge.text != "" else 0.0
		marks.queue_redraw()
	var c: String = player.condition() if player and player.has_method("condition") else "Fine"
	_cond.text = c.to_upper()
	_cond.add_theme_color_override("font_color", UI.CONDITION.get(c, UI.INK))
	_pulse.condition = c
	# Ribbons have no slot: say how many, beside who's carrying them. Rounds have a slot of
	# their own; only ones a full case had no room for (an older paused night) are counted here.
	var who := GameState.reporter_name()   # the press pass: the Courier's name for them
	if GameState.ammo > 0 and not GameState.inventory.has(GameState.ROUNDS):
		who += "   Rounds %d" % GameState.ammo
	if GameState.shells > 0 and not GameState.inventory.has(GameState.SHELLS):
		who += "   Shells %d" % GameState.shells
	if GameState.ribbons > 0:
		who += "   Ribbons %d" % GameState.ribbons
	_pass_who.text = who
	_clock.text = GameState.clock_time()
	var id := _selected_id()
	_show_model(id)
	_view.visible = id != ""
	_big_folder.visible = _sel == FILES_SLOT and _mode != "examine"
	_vf_note.text = "Nothing in this slot" if id == "" and _sel != FILES_SLOT else ""
	_header.text = GameState.item_name(id).to_upper() if _mode == "examine" and id != "" else ("COMBINE" if _mode == "combine" else "ITEMS")
	if _sel == FILES_SLOT:
		_name.text = "Files"
		_kind.text = ("%d %s" % [count, "file" if count == 1 else "files"]) if count > 0 else ""
	elif id == "":
		_name.text = "Empty"
		_kind.text = ""
	else:
		_name.text = GameState.item_name(id)
		_kind.text = _kind_line(id)
	_name.add_theme_color_override("font_color", UI.BRASS if id != "" or _sel == FILES_SLOT else UI.FAINT)
	# The name gets the room the kind line doesn't use
	_name.size.x = maxf(20.0, _caption.size.x - 12.0 - _kind.get_minimum_size().x)
	var text := ""
	var from_id: String = GameState.inventory[_combine_from] if _mode == "combine" and _combine_from >= 0 and _combine_from < GameState.inventory.size() else ""
	if note != "":
		text = hud.keys(note)
	elif from_id != "":
		if _sel == _combine_from:
			text = "Put the %s with what? Pick another item." % GameState.item_name(from_id)
		elif id == "":
			text = "Put the %s with what? That slot is empty." % GameState.item_name(from_id)
		else:
			text = "The %s with the %s." % [GameState.item_name(from_id), GameState.item_name(id)]
	elif _sel == FILES_SLOT:
		text = "Letters, logs and pages you've picked up. They take no room." if count > 0 else "Letters, logs and pages you pick up go here. They take no room."
	elif id == "":
		text = "Nothing in this slot."
	else:
		text = hud.keys(GameState.ITEMS[id].desc)
		if GameState.flags.get("secret_" + id, false):
			text += " " + hud.keys(str(GameState.ITEMS[id].secret))
	_set_desc(text)
	_desc.add_theme_color_override("font_color", UI.DIM if (id == "" and _sel != FILES_SLOT and note == "") else UI.INK)
	match _mode:
		"examine":
			var turn := "Turn it with the stick" if hud.pad else "Turn it with W A S D"
			_footer.text = hud.keys(turn + "    [{interact}] Look closer    [{cancel}] Back")
		"menu":
			_footer.text = hud.keys("[{interact}] Choose    [{cancel}] Back")
		"combine":
			_footer.text = hud.keys("[{interact}] Combine with this    [{cancel}] Back")
		_:
			var act := "Open the folder" if _sel == FILES_SLOT else ("Examine" if _sel >= RING_SLOT else "Use or examine")
			_footer.text = hud.keys("[{interact}] " + act + "    [{inventory}] Close")
	# The notebook, under the description: what isn't sent yet, the next lead and, while the Keeper
	# hunts, what ends it. The item's own words come first: the lead and the Keeper's line only
	# show where the description leaves room (the folder and empty slots always do; the map
	# always shows both).
	var dh: float = _lay.get("dh", 60.0)
	var total := maxi(1, int((dh - 10.0) / 11.0))
	var notes := []
	var extra := []
	if not GameState.leads.is_empty():
		var names := GameState.leads.map(func(l) -> String: return GameState.item_name(l))
		notes.append("Notebook, not yet sent: " + ", ".join(names))
	var lead := NextLead.text(main) if main != null else ""
	if lead != "":
		extra.append("Next: " + lead)
	var keeper := NextLead.keeper_text(main) if main != null else ""
	if keeper != "":
		extra.append(keeper)
	_evidence.size.x = _lay.get("cw", 200.0) - 14.0
	_desc.size.y = dh - 10.0
	var room := total - _lines_of(_desc, _desc.text, _desc.size.x)
	var note_lines := 0
	while true:
		_evidence.text = "\n".join(notes + extra)
		note_lines = _lines_of(_evidence, _evidence.text, _evidence.size.x)
		if extra.is_empty() or note_lines <= room:
			break
		# The lead goes first (the map has it), then the Keeper's line
		extra.pop_front()
	_evidence.visible = _mode in ["grid", "menu", "combine"] and _evidence.text != ""
	note_lines = clampi(note_lines, 1, 4) if _evidence.visible else 0
	# The notes take the bottom lines of the box, on the description's own line grid
	var desc_lines := maxi(1, total - note_lines)
	_evidence.size.y = note_lines * 11.0
	_evidence.position.y = 5.0 + (total - note_lines) * 11.0
	_desc.size.y = desc_lines * 11.0
	_desc.max_lines_visible = desc_lines


## What's drawn over a slot's icon: the dark plate its count sits on, the brass tab behind READY
## (or WITH), and for a weapon that wears out, a pip for each blow it has left.
class _SlotMarks extends Control:
	var tab_w := 0.0
	var count_w := 0.0
	var pips := -1          # blows left; -1: not a thing that wears
	var pips_of := 0        # blows when new

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if tab_w > 0.0:
			draw_rect(Rect2(3, -3, tab_w, 9), UI.BRASS)
			draw_rect(Rect2(3, 6, tab_w, 1), UI.BRASS_DARK)
			draw_rect(Rect2(3, -3, tab_w, 1), UI.BRASS.lightened(0.3))
		if count_w > 0.0:
			var r := Rect2(size.x - 2.0 - count_w, size.y - 12.0, count_w, 10)
			draw_rect(r, Color(0.02, 0.018, 0.02, 0.92))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), UI.EDGE)
			draw_rect(Rect2(r.position, Vector2(1, r.size.y)), UI.EDGE)
		if pips >= 0:
			var left := UI.INK
			if pips <= 1:
				left = UI.CONDITION.Danger
			elif pips * 2 <= pips_of:
				left = UI.CONDITION.Caution
			var w := pips_of * 4.0 + 3.0
			draw_rect(Rect2(3, size.y - 9.0, w, 7), Color(0.02, 0.018, 0.02, 0.92))
			for i in pips_of:
				draw_rect(Rect2(5.0 + i * 4.0, size.y - 7.0, 3, 3), left if i < pips else UI.FAINT)


## The reporter's pulse on the press pass, as a trace that sweeps across like the one on a ward
## monitor: slow and green when they're fine, quicker and amber when hurt, fast, shallow and
## red when one more blow ends it. It says the same as the word beside it, by shape and pace
## as well as colour.
class _Pulse extends Control:
	const RATE := {"Fine": 1.0, "Caution": 1.5, "Danger": 2.3}
	const HEIGHT := {"Fine": 1.0, "Caution": 0.8, "Danger": 0.55}
	var condition := "Fine"
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func beat(delta: float) -> void:
		_t += delta
		queue_redraw()

	## The height of the trace at `f` (0..1) through one beat: a small bump, the spike, a dip,
	## a slower bump.
	static func wave(f: float) -> float:
		if f > 0.10 and f < 0.22:
			return 0.14 * sin((f - 0.10) / 0.12 * PI)
		if f >= 0.34 and f < 0.40:
			return -0.12 * (f - 0.34) / 0.06
		if f >= 0.40 and f < 0.46:
			return lerpf(-0.12, 1.0, (f - 0.40) / 0.06)
		if f >= 0.46 and f < 0.54:
			return lerpf(1.0, -0.38, (f - 0.46) / 0.08)
		if f >= 0.54 and f < 0.60:
			return lerpf(-0.38, 0.0, (f - 0.54) / 0.06)
		if f > 0.70 and f < 0.90:
			return 0.22 * sin((f - 0.70) / 0.20 * PI)
		return 0.0

	func _draw() -> void:
		var col: Color = UI.CONDITION.get(condition, UI.INK)
		var w := int(size.x)
		var base := size.y - 3.0
		var amp := (size.y - 4.0) * float(HEIGHT.get(condition, 1.0))
		var beat_px := 26.0 / sqrt(float(RATE.get(condition, 1.0)))
		var head := fmod(_t * 34.0 * float(RATE.get(condition, 1.0)), w + 24.0)
		var last := base
		for x in w:
			var y := roundf(base - amp * wave(fposmod(x / beat_px, 1.0)))
			# Bright just behind the sweep, fading back along the trace
			var behind := head - x
			var a := 0.28
			if behind >= 0.0:
				a = clampf(1.0 - behind / 44.0, 0.28, 1.0)
			var top := minf(y, last)
			draw_rect(Rect2(x, top, 1, maxf(absf(y - last), 1.0)), Color(col, a))
			last = y


## A faint film grain over the dark, so the black isn't flat.
class _Grain extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1993
		for i in int(size.x * size.y / 90.0):
			var p := Vector2(rng.randi_range(0, int(size.x)), rng.randi_range(0, int(size.y)))
			draw_rect(Rect2(p, Vector2.ONE), Color(1, 1, 1, rng.randf_range(0.012, 0.035)))
		# A soft dark edge all round
		for k in 6:
			var a := 0.10 * (1.0 - k / 6.0)
			draw_rect(Rect2(Vector2(k, k), size - Vector2(k, k) * 2.0), Color(0, 0, 0, a), false, 1.0)


## A manila folder, drawn in a few pixels.
class _FolderIcon extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(12, 8)

	func _draw() -> void:
		var tan_col := Color(0.72, 0.58, 0.34)
		draw_rect(Rect2(0, 0, 5, 2), tan_col.darkened(0.2))
		draw_rect(Rect2(0, 1, 12, 7), tan_col)
		draw_rect(Rect2(0, 3, 12, 1), tan_col.lightened(0.2))
		draw_rect(Rect2(0, 7, 12, 1), tan_col.darkened(0.35))


## The marks down the left of the Files list, one for each title shown: what kind of thing
## each file is (file_art.gd draws them).
class _Marks extends Control:
	var rows: Array = []
	var picked := -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_rows(r: Array, sel: int) -> void:
		rows = r
		picked = sel
		queue_redraw()

	func _draw() -> void:
		for i in rows.size():
			FileArt.draw_icon(self, str(rows[i]), Vector2(11, 7 + i * 11), UI.BRASS if i == picked else UI.DIM)


## Lamp light falling on a cloth, behind the item in the viewfinder.
class _Spot extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _resized() -> void:
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, size.y * 0.08)
		var r := minf(size.x, size.y) * 0.55
		for k in 10:
			var t := 1.0 - k / 10.0
			draw_circle(c, r * t, Color(0.55, 0.42, 0.28, 0.018))
		# A few dark threads of cloth, so it reads as a surface
		for y in range(2, int(size.y), 4):
			draw_rect(Rect2(0, y, size.x, 1), Color(0, 0, 0, 0.18))


## A picture of one item, slowly turning on a lamp-lit cloth: for the pick-up screen beside its
## menu (hud.picture_next). `count` is how many to show for rounds and shells (0: one pickup's worth).
## The caller frees it when the menu is done.
func model_picture(id: String, count: int, box: Vector2) -> Control:
	var root := Control.new()
	root.size = box
	root.custom_minimum_size = box
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spot := _Spot.new()
	spot.size = box
	root.add_child(spot)
	var w := _small_world()
	var view: SubViewportContainer = w.view
	view.size = box
	(w.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	root.add_child(view)
	var spin := _Spin.new()
	(w.pivot as Node3D).add_child(spin)
	if main != null and main.has_method("_item_look") and GameState.ITEMS.has(id):
		var look := Node3D.new()
		spin.add_child(look)
		# Lit by the picture's lamps, not from inside, so its shapes show (as on the item screen)
		main._item_look(look, id, str(GameState.ITEMS[id].kind), count, 0.0)
		var b := _bounds(look, Transform3D.IDENTITY)
		if b.size.length() > 0.0:
			look.scale = Vector3.ONE * (0.72 * 2.0 / b.size.length())
			look.position = -b.get_center() * look.scale
	(w.pivot as Node3D).basis = Basis(Vector3.RIGHT, 0.75)
	return root


## Turns what it holds slowly, even with the game paused behind a menu.
class _Spin extends Node3D:
	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		rotate_y(delta * 0.8)

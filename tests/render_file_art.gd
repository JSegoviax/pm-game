extends SceneTree
## Every file's picture, six to a sheet, each with its list mark and its title under it.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_file_art.gd -- <output folder>

var ART: GDScript
var LORE: GDScript
var EGGS: GDScript

var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	ART = load("res://scripts/file_art.gd")
	LORE = load("res://scripts/lore.gd")
	EGGS = load("res://scripts/easter_eggs.gd")
	var ids: Array = LORE.FILES.keys()
	var titles := {}
	for id in ids:
		titles[id] = LORE.FILES[id].get("title", id)
	for e in EGGS.DOCUMENTS:
		ids.append("egg_" + e)
		titles["egg_" + e] = EGGS.DOCUMENTS[e].get("title", e)
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	for t in 4:
		await process_frame
	var scr := Vector2(root.get_visible_rect().size)
	var per := 6
	var n := 0
	while n * per < ids.size():
		var bg := ColorRect.new()
		bg.color = Color(0.03, 0.028, 0.03)
		bg.size = scr
		layer.add_child(bg)
		for k in per:
			var i := n * per + k
			if i >= ids.size():
				break
			var id: String = ids[i]
			var info: Dictionary = LORE.FILES.get(id, {"title": titles[id]})
			var pic: Control = ART.picture(id, info, Vector2(124, 116), true)
			pic.position = Vector2((scr.x - 3 * 132) / 2 + (k % 3) * 132 + 4, 2 + (k / 3) * 131)
			bg.add_child(pic)
			var l := Label.new()
			l.text = str(titles[id])
			l.position = pic.position + Vector2(13, 117)
			l.size = Vector2(124 - 13, 11)
			l.clip_text = true
			l.add_theme_font_size_override("font_size", 8)
			bg.add_child(l)
			var ic := _Icon.new()
			ic.fam = ART.family(id, info)
			ic.art = ART
			ic.position = pic.position + Vector2(1, 118)
			bg.add_child(ic)
		for t in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		img.save_png(out.path_join("sheet_%02d.png" % (n + 1)))
		print("sheet ", n + 1, " ", img.get_size() / 3)
		bg.queue_free()
		n += 1
	var missing := []
	for id in ids:
		if not ART.has_own(id):
			missing.append(id)
	print("no drawing of their own: ", missing)
	quit()


class _Icon extends Control:
	var fam := ""
	var art: GDScript
	func _draw() -> void:
		art.draw_icon(self, fam, Vector2.ZERO, Color(0.80, 0.74, 0.60))

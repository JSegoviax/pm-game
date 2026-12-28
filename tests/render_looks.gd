extends SceneTree
## Every picture and paper you can stop at, as the game shows it (scripts/look_view.gd).
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_looks.gd -- <output folder> [part of a name, ...]
## With no names: one of each kind, at the Deck's size and at three others, and one on its head.

const SIZES := {"deck": Vector2i(1280, 800), "small": Vector2i(960, 720), "wide": Vector2i(2560, 1080), "ipad": Vector2i(1180, 820)}

var out := ""
var hud: Node


func shot(name_: String) -> void:
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var k := maxi(1, int(root.size.y / img.get_height()))
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_, " ", img.get_size())


func show(line: Array, prompt: String, name_: String, over := false) -> void:
	hud.look_at(prompt, line[0], line[1], over)
	await shot(name_)
	hud._picked.emit(0)
	await process_frame


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var L: GDScript = load("res://scripts/looks.gd")
	hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	var every := []
	for wall: bool in [true, false]:
		var pools: Dictionary = L.PICTURES if wall else L.PAPERS
		for k: String in pools:
			for again: bool in [false, true]:
				for l: Array in L._named(wall, k, again):
					every.append([l, pools[k][0]])
	root.size = SIZES.deck
	if args.size() > 1:
		for e: Array in every:
			for a: String in args.slice(1):
				if a in str(e[0][0]):
					await show(e[0], e[1], e[0][0])
	else:
		var longest: Array = every.reduce(func(a: Array, b: Array) -> Array: return a if str(a[0][1]).length() >= str(b[0][1]).length() else b)
		for s: String in SIZES:
			root.size = SIZES[s]
			await show(longest[0], longest[1], "longest_" + s)
			for e: Array in every:
				if str(e[0][0]).ends_with("_00") and not "again" in str(e[0][0]) and (s == "deck" or "portrait" in str(e[0][0])):
					await show(e[0], e[1], "%s_%s" % [e[0][0], s])
		root.size = SIZES.deck
		await show(longest[0], longest[1], "on_its_head", true)
	quit(0)

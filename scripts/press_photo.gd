extends RefCounted
## The photograph on the front page of the story he wanted, from reporter five on (story spec: "a
## variant, not a fourth ending"): the founder in his chair, and the reporters who came before
## standing behind him, smiling. Posed and shot in a small world of its own, then printed the way a
## newspaper prints: grey, and in dots.

const MODEL := preload("res://scripts/character_model.gd")
const D := preload("res://scripts/dressing.gd")
const SIZE := Vector2i(272, 136)    # shot at twice the size it's printed at
const PRINT := Vector2i(136, 68)    # the page's own pixels (endings.gd)


## The picture, with the reporters `who` (their numbers) in it. Null where nothing is drawn (tests).
static func take(parent: Node, who: Array) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(vp)
	var stage := Node3D.new()
	vp.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.09, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.8)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	D.box(stage, Vector3(9, 4, 0.1), Vector3(0, 1.6, -1.6), D.flat(Color(0.16, 0.15, 0.15)))
	D.box(stage, Vector3(9, 0.1, 5), Vector3(0, -0.05, 0.6), D.mat("floor_sanctum", Vector2(9, 5)))
	var flash := OmniLight3D.new()   # a flashbulb, on the camera
	flash.position = Vector3(0.5, 1.9, 3.4)
	flash.omni_range = 9.0
	flash.light_energy = 2.2
	flash.shadow_enabled = true
	stage.add_child(flash)
	var cam := Camera3D.new()
	cam.fov = 17.0
	stage.add_child(cam)
	cam.position = Vector3(0, 1.45, 4.3)
	cam.look_at_from_position(cam.position, Vector3(0, 1.32, 0))
	var all := []
	var founder := MODEL.new()
	stage.add_child(founder)
	founder.build_kind("founder")
	founder.position = Vector3(0, -0.06, 0.35)
	all.append(founder)
	var n := who.size()
	for i in n:
		var m := MODEL.new()
		stage.add_child(m)
		m.build_reporter(int(who[i]), true)   # turned: smiling, and a little too pale
		var side := (i - (n - 1) / 2.0) * 0.5
		m.position = Vector3(side + signf(side) * 0.32, 0, -0.45 - 0.12 * (i % 2))
		m.rotation.y = side * 0.12
		all.append(m)
	for m: Node3D in all:
		m.rotation.y += PI   # models face away from +z; the camera is there
		for k in 3:
			m.animate(0.0, false, false, 0.05)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(newsprint(img))


## Grey, a little too contrasty, in the few tones cheap ink has.
static func newsprint(img: Image) -> Image:
	img.convert(Image.FORMAT_RGB8)
	img.resize(PRINT.x, PRINT.y, Image.INTERPOLATE_BILINEAR)
	var out := Image.create(PRINT.x, PRINT.y, false, Image.FORMAT_RGB8)
	var paper := Color(0.86, 0.82, 0.72)
	var ink := Color(0.10, 0.09, 0.08)
	const SCREEN := [0.0, 0.5, 0.75, 0.25]
	for y in PRINT.y:
		for x in PRINT.x:
			var g := clampf((img.get_pixel(x, y).get_luminance() - 0.05) * 1.35, 0.0, 1.0)
			var t := floorf(g * 5.0 + float(SCREEN[(x % 2) + (y % 2) * 2]) * 0.9) / 5.0
			out.set_pixel(x, y, ink.lerp(paper, clampf(t, 0.0, 1.0)))
	return out

extends SceneTree
## Pictures of every front page the Courier can print, at the Steam Deck's size and at the
## smallest screen, each with one reporter, with a few and with a great many. Needs a screen:
##   godot --path . --rendering-driver opengl3 -s tests/render_front_page.gd -- <output folder>
## Erases the save, like the tests.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://front_page"
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var pages = load("res://tests/front_pages.gd").new()
	var win := root
	for screen in [["deck", Vector2i(1280, 800)], ["small", Vector2i(320, 240)]]:
		win.mode = Window.MODE_WINDOWED
		win.size = screen[1]
		root.get_node("GameState")._fit_screen()
		for i in 4:
			await process_frame
		for c in pages.cases(self):
			var e = await pages.open(self, c)
			for i in 90:
				await process_frame
			await create_timer(1.2).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s-%s.png" % [out, screen[0], c.name])
			e.queue_free()
			await process_frame
	root.get_node("GameState").reset_all()
	quit(0)

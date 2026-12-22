extends SceneTree
## Pictures of where files sit in their rooms (on a table, pinned to a wall, in a drawer), seen
## through the game's own cameras, and each drawer or box once it's open.
## Needs a screen (or a virtual one):
##   godot --path . --rendering-driver opengl3 -s tests/render_files.gd -- <output folder> [seed] [ids,comma,separated]
## Erases the save, like the tests.

var main
var out := ""


func ticks(n: int) -> void:
	for i in n:
		await process_frame


func tap(action: String) -> void:
	await process_frame   # after a picture we're at the end of a frame: press at the start of the next
	Input.action_press(action)
	await ticks(2)
	Input.action_release(action)
	await ticks(3)


func shot(name_: String, wait := 12) -> void:
	await ticks(wait)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	img.save_png(out.path_join(name_ + ".png"))
	print("shot ", name_)


## Stands the reporter where `entry` is the thing the action button would use, facing it.
func stand_at(entry: Dictionary) -> void:
	var p: Vector3 = entry.pos.call()
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.exclude = [main.player.get_rid()]
	var best := p
	var best_d := INF
	var r: float = entry.range
	for xi in range(-10, 11):
		for zi in range(-10, 11):
			var off := Vector3(xi, 0, zi) * r / 10.0
			if off.length() > r * 0.9:
				continue
			var at := p + off
			q.transform = Transform3D(Basis(), at + Vector3(0, 0.95, 0))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			# prefer about half the range away, so the reporter isn't inside the thing
			var d := absf(off.length() - r * 0.5)
			if d < best_d:
				best_d = d
				best = at
	main.player.global_position = Vector3(best.x, p.y + 0.05, best.z)
	main.player.face_point(Vector3(p.x, p.y, p.z) + (p - best).normalized() * 0.5)
	main.player.frozen = true
	for i in 4:
		await physics_frame
	main._update_camera(true)


const IDS := ["desk_log", "visitor_rules", "usher_note", "diamond_letter", "portrait_plaque", "june_2",
	"june_3", "bunk_roster", "first_sermon", "observer_log", "pryce_1991", "compact", "sexton_warning",
	"handover", "ward_chart", "lenore_stone", "attic_trunk", "bedroom_note", "nursery_note"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "user://renders"
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.meta.tutorial_done = true
	gs.save_meta()
	gs.force_seed = int(args[1]) if args.size() > 1 else 20261211
	gs.pending = "night"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 900:
		if main._started:
			break
		await process_frame
	for r in main.residents:
		r.say_line = func(_t, _who = null): pass
		r.process_mode = Node.PROCESS_MODE_DISABLED
	if main.keeper:
		main.keeper.process_mode = Node.PROCESS_MODE_DISABLED
	main.hud.fade(0.0, 0.01)
	main.hud.show_message("", 0.01)
	var ids: Array = Array(args[2].split(",")) if args.size() > 2 else IDS
	var lore = main.lore
	for id in ids:
		if not lore.placed.has(id):
			print("not out tonight: ", id)
			continue
		var entry: Dictionary = lore.placed[id].entry
		await stand_at(entry)
		var name_ := "%s_%s" % [str(lore.info(id).room).to_snake_case(), id]
		await shot(name_)
		# and a closer look, from over the reporter's shoulder
		var p: Vector3 = entry.pos.call()
		var node: Node3D = lore.placed[id].node
		var aim: Vector3 = node.global_position if node.global_position.y > p.y + 0.1 else p
		var close := Camera3D.new()
		close.fov = 50
		main.add_child(close)
		var back: Vector3 = main.player.global_position - aim
		back.y = 0
		back = back.normalized()
		var side := Vector3(back.z, 0, -back.x)
		close.global_position = aim + back * 1.3 + side * 0.5 + Vector3(0, 1.0, 0)
		main.player.visible = false
		close.look_at(aim + Vector3(0, 0.05, 0), Vector3.UP)
		close.make_current()
		await shot(name_ + "_close")
		if str(entry.prompt.call()).begins_with("Open"):
			entry.action.call()
			await create_timer(0.32).timeout
			await shot(name_ + "_open", 2)
		close.queue_free()
		main.player.visible = true
		main._update_camera(true)
		if lore.placed.has(id) and lore.placed[id].has("body"):
			pass
			for k in 30:
				await ticks(2)
				if main.hud._choice_active:
					main.hud._picked.emit(1 if lore.world_pages(id).size() > 1 else 0)
				elif not main._busy and not lore.placed.has(id):
					break
	quit(0)

extends "res://tests/render_animation.gd"
## The reporter with each weapon raised, and at the end of a shot or swing, from the front left, the
## front right and above, to see that both hands are where they should be. Needs a screen:
##   godot --path . --rendering-driver opengl3 --fixed-fps 30 -s tests/render_aim.gd -- <folder>
## Writes <folder>/<weapon>_<ready|used|walking>_<view>.png.

const VIEWS := {"left": Vector3(-1.5, 1.5, -1.9), "right": Vector3(1.7, 1.5, -1.7), "above": Vector3(-0.2, 3.0, -1.0)}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://aim"
	gs = root.get_node("GameState")
	gs.meta.reporter = 8
	_stage(out)
	_vp.size = Vector2i(480, 480)
	_cam.fov = 34.0
	var p: CharacterBody3D = load("res://scripts/player.gd").new()
	_vp.add_child(p)
	for id: String in p.ARMS:
		gs.equipped = id
		_release()
		p.global_position = Vector3.ZERO
		Input.action_press("move_forward")
		await _wait(0.8)
		await _views(p, "%s_walking" % id)
		_release()
		Input.action_press("aim")
		await _wait(1.0)
		await _views(p, "%s_ready" % id)
		p.attack_motion(id in ["revolver", "shotgun"])
		await _wait(0.12)
		await _views(p, "%s_used" % id)
		await _wait(0.8)
	_release()
	print("rendered to ", out)
	quit()


func _wait(seconds: float) -> void:
	for i in int(round(seconds * FPS)):
		await physics_frame
		await process_frame


func _views(p: Node3D, name_: String) -> void:
	for v: String in VIEWS:
		_cam.global_position = p.global_transform * (VIEWS[v] as Vector3)
		_cam.look_at(p.global_position + Vector3(0, 1.05, 0) - p.global_basis.z * 0.25)
		_key.position = p.global_position + p.global_basis * Vector3(1.5, 3.4, -3.0)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		_vp.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [name_, v]))

extends RefCounted
## Shows a scene to the graphics card a few things at a time, behind the black, before anyone sees
## it (web builds only). The first time something is drawn a new way its shader is compiled, and
## the page can do nothing else until that's done: up to a few tenths of a second each on Windows,
## and a room's first picture needs about fifty. All in one frame, that's a page that has hung.


## Draws what's under `root` that `cam` can see: one thing, then more at a time for as long as the
## frames stay short. `on_frame` hears how far along it is, 0 to 1. `start`: how many to begin with,
## for a view whose like has been drawn before.
static func view(root: Node, cam: Camera3D, on_frame := Callable(), start := 1) -> void:
	var tree := root.get_tree()
	var things: Array[GeometryInstance3D] = []
	var layers := PackedInt32Array()
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if (node.layers & cam.cull_mask) != 0 and node.is_visible_in_tree() and node.get_viewport() == cam.get_viewport():
			things.append(node)
			layers.append(node.layers)
			node.layers = 0
	cam.make_current()
	await tree.process_frame   # the lights, on nothing
	await tree.process_frame
	var some := start
	var i := 0
	while i < things.size():
		var from := Time.get_ticks_msec()
		for k in mini(some, things.size() - i):
			if is_instance_valid(things[i]):
				things[i].layers = layers[i]
			i += 1
		if on_frame.is_valid():
			on_frame.call(float(i) / things.size())
		await tree.process_frame   # this one is drawn at the end of it
		if Time.get_ticks_msec() - from < 40:
			some = mini(some + 1, 4) if start == 1 else some * 2
		else:
			some = 1 if start == 1 else maxi(some / 4, 2)

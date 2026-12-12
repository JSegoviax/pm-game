extends SceneTree
## The speed test from a terminal (scripts/benchmark.gd): every camera of every room on one
## fixed night. Prints a line per room, slowest first.
## Needs a screen (or a virtual one: xvfb-run -a) to draw anything:
##   godot --path . --rendering-driver opengl3 -s tests/bench_walk.gd -- [seed]
## Frame times here are a software renderer's, far slower than a Steam Deck: compare builds,
## not machines. What's drawn (calls, objects, lights with shadows) is the same everywhere.

func _initialize() -> void:
	load("res://scripts/story_events.gd").muted = true
	var args := OS.get_cmdline_user_args()
	var gs = root.get_node("GameState")
	gs.reset_all()
	gs.tutorial_seen = true
	gs.force_seed = int(args[0]) if args.size() > 0 else 20261211
	gs.pending = "night"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var waited := 0
	while not main._started and waited < 900:
		await process_frame
		waited += 1
	for i in 20:
		await process_frame
	var bench = load("res://scripts/benchmark.gd").new()
	bench.main = main
	root.add_child(bench)
	await bench.run()
	for line in bench.report():
		print("BENCH " + line)
	gs.reset_all()
	quit(0)

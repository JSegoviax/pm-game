extends Node
## Runs while the game is held for a line on the screen (main.gd _live_on), when nothing else does.

var main: Node3D


func _init() -> void:
	name = "PausedLife"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if get_tree().paused and main != null:
		main._live_on(delta)

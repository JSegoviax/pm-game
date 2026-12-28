extends SceneTree
## Makes the score (scripts/music.gd) before the web build is exported and keeps it in one file, for
## the browser to read. Made on the page it took ten seconds of half-second holds on the title
## screen, each one a tear in the sound. Kept as QOA, a fifth of the size of plain samples.
## Run by tools/web/build_web.sh: godot --headless --path . -s tools/web/bake_score.gd

const MUSIC := preload("res://scripts/music.gd")


func _init() -> void:
	var pieces := {}
	for name: String in MUSIC.BUILD_ORDER:
		pieces[name] = MUSIC.pressed(MUSIC.to_pcm(MUSIC.build(name)), name in MUSIC.LAYERS)
	var res := Resource.new()
	res.set_meta("pieces", pieces)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MUSIC.SHIPPED.get_base_dir()))
	var err := ResourceSaver.save(res, MUSIC.SHIPPED)
	print("the score: %d pieces, %d KB" % [pieces.size(), FileAccess.get_file_as_bytes(MUSIC.SHIPPED).size() / 1024])
	quit(0 if err == OK and pieces.size() == MUSIC.LAYERS.size() + MUSIC.STINGERS.size() else 1)

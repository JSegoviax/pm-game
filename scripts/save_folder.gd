extends RefCounted
## P.M.'s save folder has a fixed name (project setting application/config/custom_user_dir_name),
## so Steam Cloud can find it and a later rename of the game never moves players' saves:
##   Windows  %APPDATA%\PM-Postmortem
##   Linux and Steam Deck  ~/.local/share/PM-Postmortem
##   macOS  ~/Library/Application Support/PM-Postmortem
## Before v0.9.2 the saves lived in Godot's generic folder (Godot/app_userdata/P.M). The first time
## the new folder is empty, the old saves are copied into it, so nobody loses a reporter. The old
## folder is left as it was. This only moves files that already exist; it never saves anything new.

const FOLDER := "PM-Postmortem"
## The saves worth carrying over: the compound's memory (one per endgame mode), a paused night,
## and settings. Run reports stay behind.
const PATTERNS := ["meta.json", "meta_*.json", "save.json", "settings.json"]


## Where saves lived before the folder had its own name, newest guess first.
static func old_folders() -> Array:
	var data := OS.get_data_dir()
	var out := []
	for engine in ["godot", "Godot"]:
		for game in ["P.M", "P.M."]:
			var p := data.path_join(engine).path_join("app_userdata").path_join(game)
			if not out.has(p):
				out.append(p)
	return out


static func _matches(file: String) -> bool:
	for p in PATTERNS:
		if file.match(p):
			return true
	return false


## Copies saves from the old folder into the new one, if the new one has none yet.
## Returns how many files were copied. `from` and `to` are for tests.
static func migrate(from := [], to := "") -> int:
	var dest := to if to != "" else OS.get_user_data_dir()
	if dest.get_file() != FOLDER and to == "":
		return 0   # the custom folder isn't switched on (an old project file): nothing to move
	if FileAccess.file_exists(dest.path_join("meta.json")) or FileAccess.file_exists(dest.path_join("settings.json")):
		return 0   # already has saves of its own
	var sources: Array = from if not from.is_empty() else old_folders()
	for src in sources:
		if src == dest or not DirAccess.dir_exists_absolute(src):
			continue
		var files := Array(DirAccess.get_files_at(src)).filter(_matches)
		if files.is_empty():
			continue
		DirAccess.make_dir_recursive_absolute(dest)
		var n := 0
		for f in files:
			if DirAccess.copy_absolute(src.path_join(f), dest.path_join(f)) == OK:
				n += 1
		print("[Saves] Copied %d save file(s) from %s to %s" % [n, src, dest])
		return n
	return 0

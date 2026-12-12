extends RefCounted
## Reads and writes the game's JSON files so that a crash, a dead battery or the Deck going to
## sleep in the middle of a write can't lose them.
##
## A write goes to "<file>.tmp" first and is checked, then takes the real file's place in one
## step, so the real file is always whole: either the old one or the new one. With `keep_backup`
## the file it replaces is kept as "<file>.bak", and `read` falls back to that copy when the real
## file can't be read. The compound's memory (meta.json) keeps a backup; the paused night
## (save.json) doesn't, so a night that has ended can never come back from a copy.

## Files that were read from their backup this session, and files that couldn't be read at all
## (those are kept beside the real one as "<file>.broken"). game_state.gd tells the player.
static var recovered: Array[String] = []
static var lost: Array[String] = []


static func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)


## Parses the JSON dictionary in `path`, or returns null if it's missing or not whole.
static func _parse(path: String):
	if not FileAccess.file_exists(path):
		return null
	# JSON.new().parse rather than JSON.parse_string: a file cut short is expected here, and
	# shouldn't put an engine error in the play log
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return json.data if typeof(json.data) == TYPE_DICTIONARY else null


## Writes `text` (a JSON dictionary) to `path`. Returns false, leaving the old file as it was,
## if anything goes wrong.
static func write(path: String, text: String, keep_backup := false) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	var ok := f.get_error() == OK
	f.flush()
	f.close()
	# The disk can fill up or the write can be cut short: make sure what's there is what was meant
	if not ok or FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(_abs(tmp))
		return false
	if FileAccess.file_exists(path):
		if keep_backup and _parse(path) != null:
			DirAccess.rename_absolute(_abs(path), _abs(path + ".bak"))
		elif keep_backup and not FileAccess.file_exists(path + ".broken"):
			# An unreadable file is never copied over the good backup; it's kept for a look later
			DirAccess.rename_absolute(_abs(path), _abs(path + ".broken"))
	return DirAccess.rename_absolute(_abs(tmp), _abs(path)) == OK


## The JSON dictionary in `path`. If the file is missing or can't be read and there's a backup,
## the backup is used (and `recovered` notes it). Returns null when there's nothing to read.
static func read(path: String):
	var data = _parse(path)
	if data != null:
		return data
	var had_file := FileAccess.file_exists(path)
	var backup = _parse(path + ".bak")
	if backup != null:
		if not recovered.has(path):
			recovered.append(path)
		return backup
	if had_file and not lost.has(path):
		lost.append(path)
	return null


## Whether there is anything to read at `path`: the file, or its backup.
static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


## Removes `path` with its backup and any half-written copy.
static func remove(path: String) -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(_abs(p))

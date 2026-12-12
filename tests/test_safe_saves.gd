extends SceneTree
## Headless test: saved progress can't be lost to a write that's cut short. Every save file is
## written beside the real one and swapped in whole; the compound's memory keeps one earlier copy
## and falls back to it (and says so) when the real file can't be read; a file from a newer build
## is left alone; starting over and ending a night leave no copy to come back from.
## Run: godot --headless --path . -s tests/test_safe_saves.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: fails += 1

var gs
const SAFE := preload("res://scripts/safe_file.gd")


func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _initialize() -> void:
	gs = root.get_node("GameState")
	gs.reset_all()
	SAFE.recovered.clear()
	SAFE.lost.clear()
	var meta := "user://meta.json"

	# --- the plain write
	check(not FileAccess.file_exists(meta + ".bak"), "starting over leaves no earlier copy of the memory")
	gs.meta.reporter = 3
	check(gs.save_meta(), "the memory saves")
	check(not FileAccess.file_exists(meta + ".tmp"), "no half-written file is left beside it")
	var on_disk = JSON.parse_string(FileAccess.get_file_as_string(meta))
	check(typeof(on_disk) == TYPE_DICTIONARY and int(on_disk.reporter) == 3, "what's on disk is what was saved")
	check(int(on_disk.get("format", 0)) == gs.SAVE_FORMAT and str(on_disk.get("version", "")) == gs.VERSION,
		"the file records which build and which layout wrote it")
	gs.meta.reporter = 4
	gs.save_meta()
	var bak = JSON.parse_string(FileAccess.get_file_as_string(meta + ".bak"))
	check(typeof(bak) == TYPE_DICTIONARY and int(bak.reporter) == 3, "the save before it is kept as the backup")

	# --- a write cut short: the real file is half there
	_put(meta, "{\"reporter\": 4, \"wor")
	gs.load_meta()
	check(int(gs.meta.reporter) == 3, "an unreadable memory falls back to the copy from one save earlier")
	check(gs.save_notice().contains("one save earlier"), "and the title screen says so")
	gs.meta.reporter = 5
	gs.save_meta()
	bak = JSON.parse_string(FileAccess.get_file_as_string(meta + ".bak"))
	check(typeof(bak) == TYPE_DICTIONARY and int(bak.reporter) == 3, "the unreadable file never replaces the good backup")
	check(FileAccess.file_exists(meta + ".broken"), "it's kept to one side instead")
	gs.load_meta()
	check(int(gs.meta.reporter) == 5, "the next save reads back fine")

	# --- a crash between the two renames: only the half-written copy and the backup are there
	DirAccess.remove_absolute(ProjectSettings.globalize_path(meta))
	_put(meta + ".tmp", "{\"reporter\": 9")
	gs.load_meta()
	check(int(gs.meta.reporter) == 3, "with the real file missing, the backup is read")
	gs.meta.reporter = 6
	check(gs.save_meta() and not FileAccess.file_exists(meta + ".tmp"), "and the next save clears the half-written copy")

	# --- unreadable with nothing to fall back to
	SAFE.remove(meta)
	SAFE.recovered.clear()
	SAFE.lost.clear()
	_put(meta, "not a save at all")
	gs.load_meta()
	check(int(gs.meta.reporter) == 0 and gs.save_notice().contains("meta.json.broken"),
		"with no copy to fall back to, the game starts blank and says where the unreadable file went")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(meta + ".broken"))
	gs.save_meta()
	check(FileAccess.file_exists(meta + ".broken"), "the unreadable file is kept as meta.json.broken, not written over")

	# --- a memory from a newer build
	SAFE.remove(meta)
	SAFE.recovered.clear()
	SAFE.lost.clear()
	_put(meta, JSON.stringify({"format": gs.SAVE_FORMAT + 1, "reporter": 12, "version": "9.9.9"}))
	gs.load_meta()
	check(gs.meta_locked and int(gs.meta.reporter) == 0, "a memory from a newer build isn't read as if it were this one's")
	gs.meta.reporter = 1
	check(not gs.save_meta(), "and nothing is written over it")
	on_disk = JSON.parse_string(FileAccess.get_file_as_string(meta))
	check(int(on_disk.reporter) == 12, "the newer file is still there untouched")
	check(gs.save_notice().contains("newer build"), "the title screen says why nothing will be kept")
	SAFE.remove(meta)
	gs.load_meta()
	check(not gs.meta_locked and gs.save_notice() == "", "a normal start says nothing")

	# --- the paused night
	gs.reset_all()
	gs.new_night()
	check(gs.save_game(Vector3(1, 0, 2), 0.5, gs.health), "a night pauses at the typewriter")
	check(gs.has_save() and not FileAccess.file_exists("user://save.json.bak") and not FileAccess.file_exists("user://save.json.tmp"),
		"the paused night is one whole file with no copies beside it")
	var night = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	check(int(night.get("format", 0)) == gs.SAVE_FORMAT, "it records its layout")
	gs.save_game(Vector3(1, 0, 2), 0.5, gs.health)
	check(not FileAccess.file_exists("user://save.json.bak"), "saving again still keeps no earlier copy of the night")
	gs.clear_save()
	check(not gs.has_save() and not SAFE.exists("user://save.json"), "a night that has ended leaves nothing to come back from")
	night["format"] = gs.SAVE_FORMAT + 1
	_put("user://save.json", JSON.stringify(night))
	check(not gs.load_game(), "a night paused in a newer build isn't resumed")
	check(gs.has_save(), "and is left as it is")
	gs.clear_save()

	# --- settings
	gs.settings.brightness = 7
	gs.save_settings()
	gs.settings.brightness = 5
	gs.load_settings()
	check(int(gs.settings.brightness) == 7 and not FileAccess.file_exists("user://settings.json.tmp"), "settings save whole and read back")
	_put("user://settings.json", "{\"brightn")
	gs.settings.brightness = 5
	gs.load_settings()
	check(int(gs.settings.brightness) == 5, "unreadable settings fall back to what's set rather than stopping the game")
	gs.save_settings()

	# --- an endgame mode's own record
	gs.begin_mode("long_night")
	gs.meta.reporter = 2
	gs.save_meta()
	gs.save_meta()
	check(FileAccess.file_exists("user://meta_long_night.json.bak"), "an endgame mode's record keeps a backup too")
	gs.back_to_story()
	gs.erase_mode("long_night")
	check(not SAFE.exists("user://meta_long_night.json"), "erasing a mode's record takes its backup with it")

	gs.reset_all()
	print("\nDONE: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)

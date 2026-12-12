extends RefCounted
## Debug > Save a screenshot: a picture of the game screen, for showing Claude a room and what's
## wrong in it. The Debug menu is closed first, so the picture is the game as you see it (HUD and
## all), and the night stays paused while it's taken.
##
## The file goes in the play log folder (Home > PMLogs on the Deck), named for the time and the
## room, like `PM-shot-2026-12-12_214503_Welcome-Hall.png`, scaled up 4x with sharp pixels so it's
## easy to look at. The play log gets a SHOT line with the room and the moment. On the web build
## the picture is handed to the browser as a download instead.

const SCALE := 4          # 320x240 becomes 1280x960
const KEEP := 60          # newest screenshots kept in the folder; older ones are deleted
const PREFIX := "PM-shot-"


## Takes the picture and returns its file name ("" if it couldn't be taken).
## `node` is any node in the game's tree (main.gd passes itself).
static func take(node: Node, room: String) -> String:
	# Let the closed menu leave the screen before the picture is taken
	for i in 2:
		await RenderingServer.frame_post_draw
	var tex := node.get_viewport().get_texture()
	var img: Image = tex.get_image() if tex != null else null
	if img == null or img.is_empty():
		return ""
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() < 640:
		img.resize(img.get_width() * SCALE, img.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	var shot := file_name(room, Time.get_datetime_dict_from_system())
	var saved := false
	if OS.has_feature("web"):
		preload("res://scripts/web_share.gd").save(img.save_png_to_buffer(), shot, "image/png")
		saved = true
	else:
		var dir_path := folder()
		saved = img.save_png(dir_path.path_join(shot)) == OK
		if saved:
			prune(dir_path)
	if not saved:
		return ""
	var pl = node.get_node_or_null("/root/PlayLog")
	if pl != null:
		pl.add("SHOT", "Screenshot %s%s" % [shot, pl._where()])
		pl.write()
	GameState.log_event("debug", {"screenshot": shot, "room": room})
	return shot


## Where pictures go: beside the play logs, whether or not the play log is on.
static func folder() -> String:
	var pl = Engine.get_main_loop().root.get_node_or_null("PlayLog") if Engine.get_main_loop() is SceneTree else null
	if pl != null and str(pl.folder) != "":
		return str(pl.folder)
	return load("res://scripts/play_log.gd").pick_folder()


## `PM-shot-2026-12-12_214503_Welcome-Hall.png`: sorts by time, says the room.
static func file_name(room: String, d: Dictionary) -> String:
	var where := ""
	for w in room.split(" ", false):
		var clean := ""
		for c in w:
			if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"):
				clean += c
		if clean != "":
			where += ("-" if where != "" else "") + clean
	if where == "":
		where = "no-room"
	return "%s%04d-%02d-%02d_%02d%02d%02d_%s.png" % [PREFIX, d.year, d.month, d.day, d.hour, d.minute, d.second, where.left(40)]


## Keeps the newest KEEP screenshots.
static func prune(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	var shots: Array = []
	for f in dir.get_files():
		if f.begins_with(PREFIX) and f.ends_with(".png"):
			shots.append(f)
	shots.sort()
	for i in maxi(0, shots.size() - KEEP):
		dir.remove(shots[i])

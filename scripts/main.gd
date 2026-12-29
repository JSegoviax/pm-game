extends Node3D
## P.M. — the vertical slice level.
## Rooms are built in code from simple shapes so we can iterate fast before real assets.

const ItemModels := preload("res://scripts/item_models.gd")   # the remade item models
const DebugShot := preload("res://scripts/debug_shot.gd")
const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const RESIDENT_SCRIPT := preload("res://scripts/resident.gd")
const WAYS := preload("res://scripts/ways.gd")   # the ways round each room's furniture
const LISTENER_SCRIPT := preload("res://scripts/listener.gd")   # blind, hunts by sound
# The endgame's Kept (after the story runs) and its modes: scripts/endgame.gd
const PENITENT_SCRIPT := preload("res://scripts/penitent.gd")
const MIMIC_SCRIPT := preload("res://scripts/mimic.gd")
const CHOIR_PACK_SCRIPT := preload("res://scripts/choir_pack.gd")
const SHEPHERD_SCRIPT := preload("res://scripts/shepherd.gd")
const ENDGAME_SCRIPT := preload("res://scripts/endgame.gd")
const OVERTURNED_SCRIPT := preload("res://scripts/overturned.gd")
const WARM_UP := preload("res://scripts/warm_up.gd")
const LOOKS_SCRIPT := preload("res://scripts/looks.gd")
const WEB_SOUND := preload("res://scripts/web_sound.gd")
const INTRO_SCRIPT := preload("res://scripts/intro.gd")      # the opening: the letter, the newsroom, the road, the gate
## Hardcore's Kept take a little more and get up sooner, but still talk as they do in the story.
const HARDCORE_HP := 8
const HARDCORE_DOWN_TIME := 28.0
const TIRELESS_SCRIPT := preload("res://scripts/tireless.gd")   # fast, leaps; in its room
const DEBUG_TOOLS := preload("res://scripts/debug_tools.gd")
const KEEPER_SCRIPT := preload("res://scripts/keeper.gd")       # follows you from room to room
const DANGER_SCRIPT := preload("res://scripts/danger.gd")       # GameState.chase, for the music
const JUNE_SCRIPT := preload("res://scripts/june.gd")
const RESIDENT_SCRIPTS := {"june": JUNE_SCRIPT, "listener": LISTENER_SCRIPT, "tireless": TIRELESS_SCRIPT, "keeper": KEEPER_SCRIPT, "stringer": STRINGER_BOSS_SCRIPT}
## After the story runs, the Kept are awake: faster, tougher, quicker to rise, and they turn on sight.
const AWAKE_FURY := 1.4
const AWAKE_HP := 9
const AWAKE_DOWN_TIME := 22.0
## Who stays calm even then: the lucid ones only turn if you attack them.
const AWAKE_CALM := ["benefactor", "observer", "june"]
const HUD_SCRIPT := preload("res://scripts/hud.gd")
const Voices := preload("res://scripts/voices.gd")
const Tells := preload("res://scripts/tells.gd")
const INVENTORY_SCRIPT := preload("res://scripts/inventory_ui.gd")
const BOX_SCRIPT := preload("res://scripts/box_ui.gd")
const MENUS_SCRIPT := preload("res://scripts/menus.gd")
const ENDINGS_SCRIPT := preload("res://scripts/endings.gd")
const MAP_SCRIPT := preload("res://scripts/map_screen.gd")
const PUZZLES_SCRIPT := preload("res://scripts/puzzles.gd")
const EGGS_SCRIPT := preload("res://scripts/easter_eggs.gd")   # nods to the games that made P.M.
const FINDS_SCRIPT := preload("res://scripts/room_finds.gd")
const SUPPLIES_SCRIPT := preload("res://scripts/supplies.gd")
const AUTOSAVE_SCRIPT := preload("res://scripts/autosave.gd")   # Modern: the night saves itself as it goes
const STORY_SCRIPT := preload("res://scripts/story_events.gd")   # the scripted events and their lines
const LORE_SCRIPT := preload("res://scripts/lore.gd")         # files: letters, logs, diaries
const PHOTO_SCRIPT := preload("res://scripts/press_photo.gd")
const LAST_WALK_SCRIPT := preload("res://scripts/last_walk.gd")
const BATH_SCRIPT := preload("res://scripts/bath_hall.gd")
const STRINGER_BOSS_SCRIPT := preload("res://scripts/stringer_boss.gd")
const SOUNDSCAPE_SCRIPT := preload("res://scripts/soundscape.gd")
const Regions := preload("res://scripts/regions.gd")   # Dead Cells-style random rooms
const ROOM_KITS := [preload("res://scripts/rooms_residence.gd"), preload("res://scripts/rooms_residence_2.gd"),
	preload("res://scripts/rooms_grounds.gd"), preload("res://scripts/rooms_lab.gd"), preload("res://scripts/rooms_lab_2.gd"),
	preload("res://scripts/rooms_crypt.gd")]
const D := preload("res://scripts/dressing.gd")   # PS1-style textures, painted in code
const P := preload("res://scripts/props.gd")      # furniture and props (looks only)
const FITTINGS := preload("res://scripts/fittings.gd")
const AIR := preload("res://scripts/air.gd")
const OUTDOORS := preload("res://scripts/outdoors.gd")   # what stands over an open-air room's walls

const WALL_H := 4.0
const WALL_T := 0.3
const DOOR_REACH := 1.5
const SHOVE_RANGE := 1.8
const START_POS := Vector3(0, 0.05, 3.5)

const FOYER := Vector3(0, 0, 0)
const HALL := Vector3(40, 0, 0)
const RECORDS := Vector3(80, 0, 0)
const STAIRS := Vector3(120, 0, 0)
const WELCOME := Vector3(0, 0, 40)
const CHAPEL := Vector3(40, 0, 40)
const INFIRMARY := Vector3(80, 0, 40)
const DORM := Vector3(120, 0, 40)
# Below the infirmary: Perennial's lab, then the old crypt. Same order every night; which rooms
# sit behind which doors, and how each room is laid out, is drawn fresh each night.
const LAB_HALL := Vector3(0, 0, 80)
const WARD := Vector3(40, 0, 80)
const MONITOR := Vector3(80, 0, 80)
const LOUNGE := Vector3(120, 0, 80)
const COLD := Vector3(160, 0, 80)
const OSSUARY := Vector3(0, 0, 120)
const CHOIR := Vector3(40, 0, 120)
const SANCTUM := Vector3(80, 0, 120)
const SAFE_ROOMS := ["Records Room", "Staff Lounge"]   # the story's two; is_safe_room() adds every typewriter room
const LAB_ROOMS := ["Lab Corridor", "Trial Ward", "Monitor Room", "Cold Storage", "Bath Hall"]
const CRYPT_ROOMS := ["Ossuary", "Choir Nave", "Ashgrove's Sanctum"]

## One key opens both infirmary doors.
const INFIRMARY_LOCK := {
	"key": "key_infirmary",
	"flag": "door_infirmary_open",
	"label": "the infirmary door",
	"text": "Locked. A brass plate: INFIRMARY. STAFF ONLY. Behind it, glass clinks.",
}

## Below the infirmary
## The lift is dead until its fuse is back in. The fuse hangs in the box on the Basement Stairs, so
## the way down to the lab runs through the whole house first, not just the chapel's side of it.
const LOCK_LIFT := "lift_powered"
const LIFT_DOWN := {
	"key": "lift_fuse",
	"flag": LOCK_LIFT,
	"label": "the lift",
	"prompt": "Ride the lift down",
	"examine": "Examine lift",
	"text": "The button does nothing. The fuse holder beside it is empty. A brass plate: LIFT 1. FUSES KEPT ON THE BASEMENT STAIRS.",
	"used": "You push the fuse home. Something heavy shudders under the floor, and the cage lights up.",
	"before": "The fuse is still in its holder. Someone got this running before you.",
	"style": "lift",
	"ride": "The lift groans down for a long time. The air gets colder.",
}
## Coming the other way, in by the grounds, there's a breaker at the bottom.
const LIFT_UP := {
	"bar": "Throw the breaker",
	"flag": LOCK_LIFT,
	"label": "the lift",
	"prompt": "Ride the lift up",
	"text": "You throw the breaker by the cage. The lights in it stutter and hold. The lift runs from down here.",
	"style": "lift",
	"ride": "The lift climbs. You can smell the tonic again.",
}
const LOCK_MONITOR := "door_monitor_open"
const LOCK_CRYPT := "door_crypt_open"
const LOCK_GATE := "gate_open"
const KEYCARD_LOCK := {
	"key": "key_keycard",
	"flag": "door_monitor_open",
	"label": "the Monitor Room door",
	"text": "Locked. A card reader blinks red. MONITOR ROOM. TRIAL STAFF ONLY.",
	"style": "steel",
}
const CRYPT_LOCK := {
	"key": "key_crypt",
	"flag": "door_crypt_open",
	"label": "the crypt door",
	"text": "An oak door, much older than the lab around it. Locked. The singing is coming from behind it.",
	"style": "crypt",
}
const GATE_LOCK := {
	"bar": "Lift the chain off",
	"flag": "gate_open",
	"label": "the basement gate",
	"prompt": "Go through the gate",
	"text": "You lift the chain off its hook. The gate swings open onto the basement stairs. There's a way back up to the Records Room now.",
	"style": "gate",
}
const SEALED_LOCK := {
	"key": "",
	"flag": "never_open",
	"label": "a sealed door",
	"text": "Painted over and screwed shut. A stencil across it: OUT OF SERVICE.",
	"style": "steel",
}

var player: CharacterBody3D
var hud: CanvasLayer
var inventory_ui: Control
var box_ui: Control          # the item box screen: the box on the left, what you carry on the right
var puzzles: Node              # the hymn board, the donor wall, the coolant, the niches and the seals
var eggs: Node                 # the Easter eggs (scripts/easter_eggs.gd)
var finds: Node                # something to find in every random room (scripts/room_finds.gd)
var story: Node                # the scripted events and the lines (scripts/story_events.gd)
var menus: Node   # pause menu, settings, controls
var autosave: Node   # Modern's saves (scripts/autosave.gd)
var endings: CanvasLayer   # the front page and the credits
var map_screen: CanvasLayer   # the map, on View or M
var endgame: Node   # the endgame's Kept and modes
var overturned: Node   # the compound turned over: the spectacles' ending (scripts/overturned.gd)

var zones: Array = []          # { box, camera, room }
var looks: Node                 # the pictures and papers you can stop at (looks.gd)
var interactables: Array = []  # { pos: Callable, range, prompt: Callable, action: Callable }
var item_boxes: Array = []     # every item box built tonight (add_item_box), one per safe room
var _flicker_lights: Array = []
var _bounds := {}               # room name -> AABB, so residents stay in their room
var residents: Array = []
var lore: Node                 # the files lying around tonight (lore.gd)
var debug_tools := DEBUG_TOOLS.new(self)   # the debug menu's newer switches
var keeper: Node3D             # the Keeper, who follows you (keeper.gd)
var _was_aiming := false
var _locked_lamps: Array = []  # {flag, bulb, light}: red until the lock is open for good
var door_dicts: Array = []     # every door as _door made it: where it goes, its lock and its lamp
var ride_hold := 0.0           # the next lift ride lasts at least this long in the dark (story_beats_below.gd, L01)
var doors: Array = []          # {pos, inward, to_room, hidden}: every door, for the camera audit
var _room := ""
var _current_zone := -1
var front_lamp := {}           # the lamp over the front door: {light, bulb, door}. R01 turns it red
var _started := false
var _intro_watched := false   # Watch the intro was picked on this title screen
var _intro_asked := false   # tonight started from the title or a post-mortem, so it may get its intro
var _intro_briefed := false # the intro already showed what the earlier reporters sent
var intro_skipped := false  # Menu skipped tonight's intro (the play log and the tests read it)
var _busy := false
var _dead := false
var _ui_cd := 0.0

var markers: Array = []        # MARKERS plus the spots in tonight's layouts
var _free_markers: Array = []  # the item spots nothing was placed on tonight
var _layout := {}              # room name -> tonight's layout, for the rooms that vary
var _spots := {}               # room name -> [[pos, yaw]]: where residents can stand tonight
var _slots := {}               # lab side room -> the corridor door it's behind tonight
var bath: Node                 # Bath No. 3, and the Stringer in it (bath_hall.gd)
var last_walk: Node            # the Founder's Stair, the Belfry, and how each ending walks out (last_walk.gd)
var _feeds: Array = []         # the Monitor Room's live screens
var _link_doors := {}          # link id -> {"a": door, "b": door}: story-room doors random rooms go between
var room_graph := {}           # region -> tonight's plan (regions.gd), for the map and the tests
var random_rooms := {}         # room name -> {"region", "tags", "id"}: tonight's random rooms
var _annexes := []             # small rooms behind an opening in a random room (tpl_annex)
var _annex_pickups := []       # [item id, position]: what lies in them, put out with the other pickups
## Gun racks tonight's rooms put up (the Grounds' safe rooms each have one): where the shotgun hangs.
var gun_racks: Array = []      # [{"pos", "turn", "room", "needs"}]
var _feed_t := 0.0
var _feed_i := 0

# Tutorial
var _tut_step := -1
var _tut_t := 0.0
var _tut_from := Vector3.ZERO
var _tut_run_t := 0.0
var _interacted := false


func _ready() -> void:
	_build_environment()

	hud = HUD_SCRIPT.new()
	add_child(hud)
	hud.spoke.connect(_voice)
	inventory_ui = INVENTORY_SCRIPT.new()
	hud.add_child(inventory_ui)
	inventory_ui.closed.connect(func() -> void: _ui_cd = 0.25)
	# A controller that's unplugged or runs flat in the reporter's hands stops the night
	Input.joy_connection_changed.connect(_on_pad_changed)
	box_ui = BOX_SCRIPT.new()
	hud.add_child(box_ui)
	menus = MENUS_SCRIPT.new()
	menus.main = self
	add_child(menus)
	autosave = AUTOSAVE_SCRIPT.new()
	autosave.name = "Autosave"
	autosave.main = self
	add_child(autosave)
	var life := preload("res://scripts/paused_life.gd").new()
	life.main = self
	add_child(life)
	talk_camera = preload("res://scripts/talk_camera.gd").new()
	talk_camera.main = self
	add_child(talk_camera)
	var soundscape := SOUNDSCAPE_SCRIPT.new()
	soundscape.main = self
	add_child(soundscape)
	endings = ENDINGS_SCRIPT.new()
	add_child(endings)
	map_screen = MAP_SCRIPT.new()
	map_screen.main = self
	add_child(map_screen)
	endgame = ENDGAME_SCRIPT.new()
	endgame.name = "Endgame"
	endgame.main = self
	add_child(endgame)
	overturned = OVERTURNED_SCRIPT.new()
	overturned.name = "Overturned"
	overturned.main = self
	add_child(overturned)
	SteamService.overlay_toggled.connect(_on_steam_overlay)
	Sfx.place = sound_place

	player = CharacterBody3D.new()
	hud.subject = player
	player.set_script(PLAYER_SCRIPT)
	player.name = "Reporter"
	add_child(player)
	player.global_position = START_POS
	player.frozen = true
	_blob(player, 0.45)
	player.hurt.connect(_on_player_hurt)
	player.healed.connect(func(h: int) -> void:
		GameState.log_event("healed", {"health": h})
		hud.show_condition(player.condition()))
	player.died.connect(_on_player_died)
	inventory_ui.player = player
	inventory_ui.hud = hud
	inventory_ui.main = self
	box_ui.hud = hud
	box_ui.main = self
	box_ui.inv_ui = inventory_ui
	_update_camera(true)

	hud.set_black(true)
	var mode := GameState.pending
	_intro_asked = mode == "" or GameState.intro_due
	GameState.intro_due = false
	GameState.pending = ""
	if GameState.last_edition != "":
		GameState.end_last_edition()   # a Last edition run ended without its front page: put the real game back
	if mode == "":
		mode = await _title_screen()
		await WEB_SOUND.hold(get_tree(), WEB_SOUND.LONG, true)
	_start(mode)


var _save_notice_shown := false
const OVERTURNED_TITLE := OVERTURNED_SCRIPT.NAME


func _title_screen() -> String:
	Music.title()
	WEB_SOUND.hold(get_tree(), WEB_SOUND.DOOR)   # what follows a press here can take a moment
	PlayLog.title_screen()
	GameState.back_to_story()
	var sel := 0
	while true:
		var opts := []
		var paused_mode := GameState.save_mode()
		var cont := "Continue the night"
		if paused_mode in ENDGAME_SCRIPT.MODE_NAMES:
			cont = "Continue: " + ENDGAME_SCRIPT.MODE_NAMES[paused_mode]
		if GameState.has_save():
			opts.append(cont)
		opts.append("Send the next reporter" if GameState.has_history() else "New Game")
		if OVERTURNED_SCRIPT.open() and paused_mode != "overturned":
			opts.append(OVERTURNED_TITLE)   # the spectacles' compound, turned over, until it's put right
		if ENDINGS_SCRIPT.found().has("expose"):
			opts.append("Endgame")
			opts.append("The last edition")
		opts.append("Watch the intro")
		opts.append("Controls")   # also in Settings: a new player looks before the first night starts
		opts.append("Settings")
		opts.append(menus.sound_label())
		if ENDINGS_SCRIPT.found().has("expose"):
			opts.append("Credits")
		if GameState.has_history():
			opts.append("Start over")
		if not OS.has_feature("web"):
			opts.append("Quit")   # desktop builds need a way out; a browser tab doesn't
		var tag := "The story ran. The compound is still there." if GameState.world("story_printed") \
			else "A reporter. An occult compound.\nIt is not empty.\n\nA playable post-mortem."
		var found := ENDINGS_SCRIPT.title_line()
		if found != "":
			tag += "\n\n" + found
		# Said once, the first time the title comes up after a save file had to be put right
		if not _save_notice_shown and GameState.save_notice() != "":
			_save_notice_shown = true
			tag = GameState.save_notice()
			PlayLog.note("Save files: " + tag)
		hud.start_on(sel)
		sel = 0
		var i: int = await hud.choose("P.M.", opts, false, tag, true)
		if str(opts[i]).begins_with("Sound: "):   # (the key may have changed the label meanwhile)
			GameState.toggle_sound()
			sel = i
			continue
		if opts[i] == cont:
			return "continue"
		match opts[i]:
			"Continue the night":
				return "continue"
			OVERTURNED_TITLE:
				if GameState.has_save():
					var c: int = await hud.choose("Start a new night?", ["Keep the paused night", "Start anyway"], true,
						"There's a paused night waiting. Starting this one ends it.")
					if c != 1:
						continue
				return "mode:overturned"
			"Endgame":
				var m: String = await endgame.title_menu()
				if m != "":
					return "mode:" + m
			"Controls":
				await menus.controls()
			"Settings":
				await menus.settings()
			"Watch the intro":
				# The whole opening, as the next reporter would see it, then back to the title
				var was: int = GameState.meta.reporter
				GameState.meta.reporter = was + 1
				await play_intro("full")
				_intro_watched = true
				GameState.meta.reporter = was
				Music.title()
			"The last edition":
				var who: String = await eggs_last_edition_menu()
				if who != "":
					return "last_" + who
			"Credits":
				hud.set_black(true)
				await endings.credits(credits_closing())
			"Quit":
				get_tree().quit()
				return ""
			"Start over":
				var c: int = await hud.choose("Start over from nothing?",
					["No", "Yes, erase everything"], true,
					"Every reporter, all evidence sent and everything the compound remembers will be gone.")
				if c == 1 and await menus.pick_mode():
					return "reset"
			_:
				if not GameState.has_history():
					if not await menus.pick_mode():
						continue
				elif GameState.settings.autosave and GameState.has_save():
					# Modern: there's nearly always a night waiting, so it's never ended by a slip
					var c: int = await hud.choose("Send the next reporter?", ["Keep the night that's waiting", "Send them anyway"], true,
						"There's a night to continue. Sending the next reporter ends it.")
					if c != 1:
						continue
				return "night"
	return "night"


func _start(mode: String) -> void:
	if mode.begins_with("mode:"):
		GameState.begin_mode(mode.trim_prefix("mode:"))
		mode = "night"
	if mode == "reset":
		GameState.reset_all()
	if mode.begins_with("last_"):
		GameState.begin_last_edition(mode.trim_prefix("last_"))
	var last := GameState.last_edition != ""
	var loaded := mode == "continue" and GameState.load_game()
	if not loaded:
		GameState.new_night()
	player.dress(int(GameState.meta.reporter))   # tonight's reporter, in their own clothes
	var intro := INTRO_SCRIPT.version_for(_intro_asked, loaded, last, awake())
	if intro == "full" and _intro_watched:
		intro = ""   # they've just watched it from the title: straight to the front door
	if intro != "":
		await play_intro(intro)
	if last:
		GameState.remember("story_printed")   # on the run's copy of the game, never the real one
	# The compound takes a second or two to build, and the screen is black for it. Say where the
	# night is going first, and give the card two frames to reach the screen before the work
	# holds it still.
	hud.show_card(_wait_card_text(loaded, last))
	await get_tree().process_frame
	await get_tree().process_frame
	await WEB_SOUND.hold(get_tree(), WEB_SOUND.LONG, true)
	var build_from := Time.get_ticks_msec()
	_breath_from = build_from
	_breath_done = 0.0
	if in_breaths:
		get_viewport().disable_3d = true   # nothing to see behind the card till it's built (_warm_up)
	# Tonight's seed exists now: draw every room's layout, then frame every room
	markers = MARKERS.duplicate()
	if puzzles:
		puzzles.queue_free()
	puzzles = PUZZLES_SCRIPT.new()
	puzzles.name = "Puzzles"
	puzzles.main = self
	add_child(puzzles)
	puzzles.roll()
	if eggs:
		eggs.queue_free()
	eggs = EGGS_SCRIPT.new()
	eggs.name = "EasterEggs"
	eggs.main = self
	add_child(eggs)
	eggs.roll()
	if story:
		story.queue_free()
	story = STORY_SCRIPT.new()
	story.name = "StoryEvents"
	story.main = self
	add_child(story)
	if lore:
		lore.queue_free()
	lore = LORE_SCRIPT.new()
	lore.name = "Lore"
	lore.main = self
	add_child(lore)
	_settle_lift()
	P.on_their_heads = OVERTURNED_SCRIPT.on()
	P.seen.clear()
	await _breath(0.02)
	bath = BATH_SCRIPT.new()
	bath.name = "Bath"
	bath.main = self
	add_child(bath)
	bath.settle(loaded)   # whether he's down there tonight: the corridor's door and the keycard go by it
	var story_rooms: Array[Callable] = [_build_foyer, _build_hallway, _build_records_room, _build_welcome_hall, _build_chapel,
		_build_infirmary, _build_dormitory, _build_stairs, _build_lab, bath.build, _build_crypt]
	for i in story_rooms.size():
		story_rooms[i].call()
		await _breath(0.02 + 0.10 * (i + 1) / story_rooms.size())
	for region in Regions.REGIONS:
		await _build_random_rooms(region)
		await _breath(_breath_done + 0.14 / Regions.REGIONS.size())
	_build_dogs_way()
	last_walk = LAST_WALK_SCRIPT.new()
	last_walk.name = "LastWalk"
	last_walk.main = self
	add_child(last_walk)
	last_walk.build()   # the Founder's Stair and the Belfry, before anything is laid in them
	await _breath(0.27)
	puzzles.build()
	eggs.build()
	if last:
		eggs.build_last_edition()
	if finds:
		finds.queue_free()
		finds = null
	if not last:
		finds = FINDS_SCRIPT.new()
		finds.name = "Finds"
		finds.main = self
		add_child(finds)
		finds.build()   # before the pickups, so nothing lands on a find; before the survey, for its pages
	await _breath(0.29)
	lore.survey()   # where the dressing stands, for the files' places, before it's merged
	await _breath(0.31)
	await _fit_out()
	await _breath(0.36)
	_lens_index()   # and for the cameras, so none ends up with a pipe or a beam over its lens
	await _breath(0.38)
	await _fill_air()
	# Each room's looks become a few big meshes, so the game draws them in few calls
	for c in get_children():
		if c is Node3D and c.has_meta("half"):
			await _breath(0.43 + 0.17 * float(c.get_index()) / get_child_count())
			D.merge(c)
	await _breath(0.60)
	await _plan_cameras()
	await _breath(0.75)
	P.W.settle(self)
	player.health = GameState.health
	if loaded:
		var p: Array = GameState.spawn.pos
		player.global_position = Vector3(p[0], p[1], p[2])
		player.face(GameState.spawn.yaw)
	elif last:
		player.global_position = EGGS_SCRIPT.LAST_START
		player.face(PI)
	else:
		player.global_position = START_POS
		player.face(0.0)

	if loaded:
		Recorder.resume(self)
	else:
		Recorder.begin(self)
	PlayLog.night_began(self, loaded)
	if not last:
		_spawn_pickups()
		_spawn_dropped()
		puzzles.spawn_rewards()
	await _breath(0.76)
	await _spawn_residents()
	if not last and story and story.beats:
		story.beats.place_coat()   # R08, from reporter two
		story.beats.place_bar()    # X03, from reporter three
		if GameState.flags.get("front_lamp_red", false):
			story.beats.lamp_red(true)
	if not last:
		eggs.spawn()
		_spawn_combine_parts()
		_spawn_shotgun()
		_spawn_satchel()
		_spawn_crypt_cache()
		finds.spawn()   # the caches behind the hour keys' doors, on spots nothing took
	await _spawn_wanderers()
	await _breath(0.82)
	if not last:
		SUPPLIES_SCRIPT.new(self).spawn(loaded)   # a few more rounds where the night came out short
		await lore.spawn()   # after the residents, so no file lies where someone stands
		finds.after_files()
		bath.stock()   # after the count of what the night needs: this is for one fight
	var danger := DANGER_SCRIPT.new()
	danger.name = "Danger"
	danger.main = self
	add_child(danger)
	if GameState.debug.infinite_ammo:
		_debug_give_gun()
	overturned.night_began(loaded)   # the compound turned over: its light, the sword, the five
	Recorder.flush()
	if looks:
		looks.queue_free()
	looks = LOOKS_SCRIPT.new()
	looks.name = "Looks"
	looks.main = self
	add_child(looks)
	looks.build()   # last: it only names what's there
	_key_lights()
	await _breath(0.88)
	await _layer_rooms()
	if in_breaths:
		await _warm_up()
	_update_camera(true)
	var from_autosave: bool = loaded and not GameState.saved_as.is_empty()
	if from_autosave:
		await _clear_the_way_back()
	_started = true
	autosave.night_began(loaded)
	WEB_SOUND.release(true, WEB_SOUND.SCENE, 3.0)
	Music.begin_night(self)   # the score follows the night from here (scripts/music.gd)

	# How long the black lasted, for the play log: the number to watch on a real Deck
	build_ms = Time.get_ticks_msec() - build_from
	PlayLog.note("Night built in %d ms (sounds: %d ms%s)" % [build_ms, Sfx.build_ms, ", kept from last launch" if Sfx.from_cache else ", made fresh"])
	# The card has been up for the build. It gets its reading time, then goes as the room comes up.
	hud.hide_card(maxf(0.6, CARD_READ - build_ms / 1000.0), 0.9)
	hud.fade(0.0, 2.0)
	if loaded:
		pass   # the card said it
	elif last:
		hud.show_message(eggs.last_intro(), 7.0)
	elif overturned.turning:
		_open_overturned()
	else:
		_night_intro()
	if not last and not GameState.tutorial_seen and not GameState.meta.get("tutorial_done", false):
		_tut_step = 0
		_tut_t = -3.0
		_tut_from = player.global_position
	player.frozen = overturned.turning
	if from_autosave:
		_come_back_in()


## A night picked up from an autosave can be anywhere, with the Kept in the room and after you.
## Nobody stands within reach of the spot, as when you come through a door (clear_doorway).
func _clear_the_way_back() -> void:
	await get_tree().physics_frame   # so the floor and everything on it can be asked about
	clear_doorway(_room, player.global_position)


## And nobody moves until the picture is up. Then you have twice the moment a door gives you: you
## knew what you were walking into there. The scripted events that were waiting their turn wait for
## the picture too.
const BACK_IN := 1.6   # seconds from the card starting to go to the room being there to see
const BACK_GRACE := 3.0

func _come_back_in() -> void:
	var queue: Array = GameState.saved_as.get("queue", [])
	var held := hostile_here()
	if held:
		_busy = true
		get_tree().paused = true
	await get_tree().create_timer(maxf(0.6, CARD_READ - build_ms / 1000.0) + BACK_IN, true).timeout
	if not is_inside_tree():
		return
	if held:
		get_tree().paused = false
		_busy = false
		_ui_cd = 0.3
		GameState.hold_attacks(BACK_GRACE)
	if story:
		story.take_up(queue)


## The compound turned over opens on its head and comes upright (scripts/overturned.gd); what the
## office has waits till you've found your feet.
func _open_overturned() -> void:
	await overturned.open_night()
	if is_inside_tree() and not _dead:
		_night_intro()


## The title's Last edition choice (an Easter egg, scripts/easter_eggs.gd): who runs, or "".
func eggs_last_edition_menu() -> String:
	return await EGGS_SCRIPT.last_edition_menu(hud)


## Where a place in the world is to the player's ears (see Sfx.play_at): left or right by where
## it is on the screen, and "far" if it's outside the room the reporter is in.
func sound_place(at: Vector3) -> Dictionary:
	var pan := 0.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		if cam.is_position_behind(at):
			pan = signf(cam.global_transform.basis.x.dot(at - cam.global_position))
		else:
			pan = clampf(cam.unproject_position(at).x / maxf(1.0, get_viewport().get_visible_rect().size.x) * 2.0 - 1.0, -1.0, 1.0)
	var box: AABB = _bounds.get(_room, AABB())
	return {"pan": pan, "far": _started and box.size != Vector3.ZERO and not box.has_point(at + Vector3(0, 0.5, 0))}


const CARD_READ := 2.4   # seconds the card over the build is up at least
var build_ms := 0        # how long tonight's compound took to build


## In a browser the build is done a little at a time. A page that works for seconds without giving
## the browser a turn is offered to its reader as "Page Unresponsive", so every BREATH_MS the build
## lets a frame go by, and the card's bar shows how far it has got. The game is held still
## meanwhile: nobody walks about a half-built compound, and the night comes out as it would have in
## one go (tests/test_web_build.gd). Everywhere else it is one go, as it always was, and quicker.
static var in_breaths := OS.has_feature("web")
const BREATH_MS := 40
var _breath_from := 0
var _breath_done := 0.0
var breath_longest := 0    # the longest the browser was kept waiting, in ms, and how far along that was
var breath_worst := 0.0


func _breath(done: float) -> void:
	_breath_done = maxf(_breath_done, done)
	if not in_breaths:
		return
	var held := Time.get_ticks_msec() - _breath_from
	if held < BREATH_MS:
		return
	if held > breath_longest:
		breath_longest = held
		breath_worst = _breath_done
	hud.card_progress(_breath_done)
	get_tree().paused = true
	await get_tree().process_frame
	get_tree().paused = false
	_breath_from = Time.get_ticks_msec()


const WARM_MS := 5000   # how long the rooms near the front door may take over it

## The room the night starts in is drawn behind the card a little at a time (warm_up.gd), then the
## ones nearest to it, one a frame, so the first doors don't open on a wait.
func _warm_up() -> void:
	get_tree().paused = true
	get_viewport().disable_3d = false
	_update_camera(true)
	var first := get_viewport().get_camera_3d()
	if first != null:
		# The mark over whoever you aim at and the fire at the barrel too, a speck of each
		var specks: Array[Node3D] = []
		for on_top: bool in [true, false]:
			var s := _flat_shape([Vector3.ZERO, Vector3(0.002, 0, 0), Vector3(0, 0.002, 0)], Color(0.96, 0.9, 0.78), on_top)
			add_child(s)
			s.global_position = first.global_position - first.global_basis.z * 2.0
			specks.append(s)
		await WARM_UP.view(self, first, func(done: float) -> void: hud.card_progress(0.90 + 0.05 * done))
		for s in specks:
			s.queue_free()
	var views := {}   # room -> one of its cameras
	for z: Dictionary in zones:
		if z.room != _room and _bounds.has(z.room):
			views[z.room] = z.camera
	var rooms: Array = views.keys()
	var from := player.global_position
	rooms.sort_custom(func(a: String, b: String) -> bool:
		return from.distance_squared_to((_bounds[a] as AABB).get_center()) < from.distance_squared_to((_bounds[b] as AABB).get_center()))
	var began := Time.get_ticks_msec()
	for i in rooms.size():
		var spent := float(Time.get_ticks_msec() - began) / WARM_MS
		if spent >= 1.0:
			break
		hud.card_progress(0.95 + 0.05 * maxf(spent, float(i) / rooms.size()))
		await WARM_UP.view(self, views[rooms[i]], Callable(), 8)
	get_tree().paused = false
	_breath_from = Time.get_ticks_msec()


## What the black screen says while the night is built (hud.show_card).
func _wait_card_text(loaded: bool, last: bool) -> String:
	if loaded:
		return "You pick up where you left off."
	if last:
		return "The last edition"
	return _night_intro_text()


func _night_intro_text() -> String:
	var mode := ENDGAME_SCRIPT.mode_name()
	# The press pass: the Courier knows its reporters by name (the Fellowship only by number)
	return "THE COURIER  PRESS\n%s%s\nCompound of the Quiet Hour, 11:52 P.M." % [GameState.reporter_name(), ("    " + mode) if mode != "" else ""] \
		+ ("\nHold out until dawn." if GameState.mode == "long_night" else ("\nThe compound has turned over." if GameState.mode == "overturned" \
			else ("\nThe story ran. The Kept are awake." if awake() else "")))


## The office, when the reporter before this one went with the compound as it turned over
## (overturned.gd) and what they had never sent came back without them.
func _notebook_text(prev: int) -> String:
	return "%s's notebook has turned up at the office. What was never sent is in yours now: the %s." % [GameState.reporter_name(prev),
		_and_list((GameState.flags.notebook_from_before as Array).map(func(id) -> String: return GameState.item_name(str(id)).to_lower()))]


## The opening beat of a night: who you are, and what the earlier reporters sent home.
func _night_intro() -> void:
	var n: int = GameState.meta.reporter
	# The press pass was the card over the build, and it's still up as the room appears
	var brief: Array = GameState.briefing()
	var peace: String = eggs.at_peace_text() if eggs else ""
	# X01: the evidence board, what the true ending still needs (the full board is in the papers)
	var board: String = story.board_text(true) if story else ""
	if OVERTURNED_SCRIPT.on():
		board = ""   # the story has run: Legal has what it wanted
		if (GameState.meta.get("history", []) as Array).is_empty():
			return   # the reporter who turned it over is still in there: nobody left the office
	await get_tree().create_timer(3.4, false).timeout
	if GameState.mode == "story" and not _dead and not (GameState.flags.get("notebook_from_before", []) as Array).is_empty():
		hud.show_message(_notebook_text(n - 1), 7.0)
	if brief.is_empty() or _intro_briefed:
		# The first reporter has nothing to read yet (a later one may have read it in the intro) but
		# the editor's note and the board. Neither
		# stops the night.
		if peace != "" and not _dead:
			hud.show_message(peace, 9.0, "note")
			eggs.find("at_peace")
		# The board waits its turn behind whatever's being said (the note, or an event's line)
		var waited := 0.0
		while board != "" and hud._message_t > 0.0 and waited < 30.0 and not _dead:
			await get_tree().create_timer(0.5, false).timeout
			waited += 0.5
		if board != "" and not _dead and not _busy:
			hud.show_message(board, 7.0)
		return
	if _dead or _busy:
		return
	_busy = true
	get_tree().paused = true
	await briefing_choice("Go in", board)
	get_tree().paused = false
	_busy = false
	_ui_cd = 0.3


## "Before you left": what the earlier reporters sent the office, and the board when it's known.
func briefing_choice(button: String, board := "") -> void:
	await hud.choose("Before you left", [button], false, briefing_text(board))


## The words of "Before you left": one finding to a line, in plain sentences (the telegrams'
## capitals and STOPs read as a wall). The latest eight, or as many of the latest as the screen
## shows whole.
func briefing_text(board := "") -> String:
	var n: int = GameState.meta.reporter
	var who := "The last reporter never came back." if n == 2 else "%d reporters have gone in. None came back." % (n - 1)
	var found := GameState.briefing_notes().slice(-8).map(func(t) -> String: return "- " + str(t))
	var text := ""
	while true:
		text = who + " The office has what they sent:\n\n" + "\n".join(found) + ("\n\n" + board if board != "" else "")
		if found.size() <= 1 or hud == null or hud.page_fits("Before you left", text, ["Go in"]):
			break
		found.pop_front()
	return text


## Plays the intro (scripts/intro.gd): "full" or "short". It ends on a black screen.
func play_intro(version: String) -> void:
	var intro := INTRO_SCRIPT.new()
	intro.name = "Intro"
	intro.main = self
	intro.hud = hud
	intro.version = version
	add_child(intro)
	await intro.play()
	_intro_briefed = intro.briefed
	intro_skipped = intro.skipped
	intro.queue_free()


# ---------------------------------------------------------------- environment

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.015)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.42, 0.50)
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.05, 0.07)
	env.fog_density = 0.03
	# A filmic curve, so a lamp's glare on a white wall rolls off instead of burning out
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.45
	env.tonemap_white = 6.0
	# Bulbs, flames and lit windows bloom a little into the dark round them
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.92
	for i in 7:
		env.set_glow_level(i, 1.0 if i in [1, 2] else (0.6 if i == 3 else 0.0))
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_film = AIR.film(self)


var _film: ShaderMaterial
var _moonbeams: Array = []   # every window fittings.gd put in: [its wall, along it, its size, its sill, the slant]
var _lamps: Array = []   # every ceiling light, for the lit air under it: [room, position, colour, flickers]

## Moldings, windows, pipes, piers and the marks of years, in the gaps on every room's walls.
var _fittings: FITTINGS

func _fit_out() -> void:
	_fittings = FITTINGS.new(self)
	for room in get_children():
		if room is Node3D and room.has_meta("half"):
			_fittings.dress(room)
			await _breath(_breath_done)


## Lit air under the ceiling lights, and dust. Built after the cameras have learnt what stands in
## front of them, since nobody needs a camera to keep clear of a sunbeam.
func _fill_air() -> void:
	AIR.dust_rises(OVERTURNED_SCRIPT.on())
	while _fittings.wear_one():
		await _breath(_breath_done)
	_fittings = null
	for b: Array in _moonbeams:
		AIR.moonlight(b[0], b[1], b[2], b[3], b[4])
	for a: Array in _lamps:
		var room: Node3D = a[0]
		var at: Vector3 = a[1]
		match str(room.get_meta("fixture", "pendant")):
			"fluoro":
				AIR.cone(room, Vector3(at.x, WALL_H - 0.1, at.z), 0.5, 1.7, 3.2, a[2], 0.10)
			"pendant":
				AIR.cone(room, Vector3(at.x, WALL_H - 0.52, at.z), 0.24, 1.5, 2.9, a[2], 0.17)
	for room in get_children():
		if not (room is Node3D and room.has_meta("half")):
			continue
		var half: Vector2 = room.get_meta("half")
		var r := RandomNumberGenerator.new()
		r.seed = hash(room.name)   # looks only, so it stays off the night's own dice
		var tone := Color(0.62, 0.70, 0.85) if room.get_meta("open_air", false) else Color(1.0, 0.90, 0.72)
		await _breath(_breath_done)
		AIR.dust(room, half, clampi(int(half.x * half.y * 1.6), 14, 60), tone, r)


func _mat(color: Color, noisy := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if noisy:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.12
		var tex := NoiseTexture2D.new()
		tex.width = 32
		tex.height = 32
		tex.noise = noise
		tex.seamless = true
		m.albedo_texture = tex
		m.uv1_scale = Vector3(4, 4, 4)
		m.uv1_triplanar = true
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, collide := true, step := 0.0) -> Node3D:
	var body: Node3D = StaticBody3D.new() if collide else Node3D.new()
	body.position = pos
	parent.add_child(body)
	var mi := MeshInstance3D.new()
	mi.mesh = D.cuboid(size, step)
	mi.material_override = mat
	body.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		cs.shape = _shape_for(parent, body, size, pos)
		body.add_child(cs)
	return body


## How low a flat thing on the floor has to be for people to walk over it instead of into it.
## In Jaime's words: "If something is on the ground and flat the player and enemies should be
## able to climb on it".
const LOW_TOP := 0.3
const LOW_SLOPE := 1.5   # the skirt runs out this many times the height: about 34 degrees


## Whether a solid of this size at `pos` in a room is a low flat thing lying on its floor: a
## pallet, a grave slab, a bottom step.
func _is_low_flat(parent: Node3D, size: Vector3, pos: Vector3) -> bool:
	return parent != null and parent.has_meta("half") and size.y <= LOW_TOP \
			and absf(pos.y - size.y * 0.5) <= 0.03 and minf(size.x, size.z) >= 0.5


## The collision for a solid box. A low flat thing on the floor gets sloped sides instead of
## walls, so the reporter and the residents step up onto it, and a body that falls there lies
## on its top (resident.gd floor_fit).
func _shape_for(parent: Node3D, body: Node3D, size: Vector3, pos: Vector3) -> Shape3D:
	if not _is_low_flat(parent, size, pos):
		var box := BoxShape3D.new()
		box.size = size
		return box
	var w := size.x * 0.5
	var d := size.z * 0.5
	var h := size.y * 0.5
	var out := size.y * LOW_SLOPE
	var hull := ConvexPolygonShape3D.new()
	hull.points = PackedVector3Array([
		Vector3(-w, h, -d), Vector3(w, h, -d), Vector3(w, h, d), Vector3(-w, h, d),
		Vector3(-w - out, -h, -d - out), Vector3(w + out, -h, -d - out),
		Vector3(w + out, -h, d + out), Vector3(-w - out, -h, d + out)])
	body.set_meta("walk_over", true)
	body.set_meta("lie_half", size * 0.5)
	body.add_to_group(RESIDENT_SCRIPT.SURFACE_GROUP)
	return hull


## Collision only, for a thing whose looks props.gd draws. Same body _box would make.
func _solid(parent: Node3D, size: Vector3, pos: Vector3, yaw := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	parent.add_child(body)
	var cs := CollisionShape3D.new()
	cs.shape = _shape_for(parent, body, size, pos)
	body.add_child(cs)
	return body


const SHADE_STEP := 0.5   # how finely a wall or floor is cut up, so its corners can be shaded (shade.gd)


## A room: floor, walls, ceiling and a baseboard. The keys name dressing.gd textures; a wall
## texture covers 2 m across and the full 4 m height, a floor texture 2 m square.
## `fixture` is what hangs over the room's ceiling lights: "pendant", "fluoro" or "none".
## `decay` is how far gone the room is, 0 to 1 (regions.gd DECAY and wear_in): it picks the kept,
## aging or worn copy of its surfaces, and how much fittings.gd lets the years do.
## `edges` (open-air rooms only, outdoors.gd): what stands at each side, "-z", "+z", "-x", "+x".
## A "fence" or "water" side has no wall, only an invisible one that holds the player in.
func _room_shell(name_: String, center: Vector3, size_x: float, size_z: float, floor_key: String, wall_key: String, ceil_key := "ceil_plaster", fixture := "pendant", edges := {}, decay := 1.0) -> Node3D:
	var room := Node3D.new()
	room.name = name_
	if OVERTURNED_SCRIPT.on():
		decay = 1.0   # turned over, the whole house has gone
	room.set_meta("decay", decay)
	room.position = center
	room.set_meta("half", Vector2(size_x / 2.0, size_z / 2.0))
	room.set_meta("fixture", fixture)
	room.set_meta("wall_key", wall_key)
	room.set_meta("floor_key", floor_key)
	if edges.has("building_wall"):
		room.set_meta("building_wall", edges.building_wall)
	add_child(room)
	var over_key := ceil_key   # what's overhead
	var under_key := floor_key
	if OVERTURNED_SCRIPT.on() and ceil_key.begins_with("ceil_") and ceil_key not in ["ceil_night", "ceil_glass"]:
		over_key = floor_key   # turned over: you walk on the ceiling, and the carpet is up there
		under_key = ceil_key
	var floor_mat := D.mat(D.aged(under_key, decay), Vector2(2, 2))
	var wall_mat := D.mat(D.aged(wall_key, decay), Vector2(2, WALL_H))
	_box(room, Vector3(size_x, 0.2, size_z), Vector3(0, -0.1, 0), floor_mat, true, SHADE_STEP).set_meta("lens_shell", true)
	# A dark baseboard marks where every wall meets the floor.
	var base := D.flat((wall_mat.get_meta("base_color") as Color) * 0.35)
	var bx := size_x / 2.0 - 0.02
	var bz := size_z / 2.0 - 0.02
	var kind := OUTDOORS.kinds(wall_key, edges if ceil_key == "ceil_night" else {})
	var hx := size_x / 2.0
	var hz := size_z / 2.0
	# Each side: [key, wall size, wall centre, baseboard size, baseboard centre]
	var sides := [
		["-z", Vector3(size_x + WALL_T * 2, WALL_H, WALL_T), Vector3(0, WALL_H / 2, -hz - WALL_T / 2), Vector3(size_x, 0.22, 0.05), Vector3(0, 0.11, -bz)],
		["+z", Vector3(size_x + WALL_T * 2, WALL_H, WALL_T), Vector3(0, WALL_H / 2, hz + WALL_T / 2), Vector3(size_x, 0.22, 0.05), Vector3(0, 0.11, bz)],
		["-x", Vector3(WALL_T, WALL_H, size_z), Vector3(-hx - WALL_T / 2, WALL_H / 2, 0), Vector3(0.05, 0.22, size_z), Vector3(-bx, 0.11, 0)],
		["+x", Vector3(WALL_T, WALL_H, size_z), Vector3(hx + WALL_T / 2, WALL_H / 2, 0), Vector3(0.05, 0.22, size_z), Vector3(bx, 0.11, 0)]]
	if ceil_key == "ceil_night":
		room.set_meta("open_air", true)
		room.set_meta("open_air_wall", wall_key)   # what its doors stand in (_door_look, "yard")
		room.set_meta("open_air_edges", kind)
		OUTDOORS.build(room, size_x, size_z, wall_key, edges)   # the yards and gardens: no ceiling
	else:
		_box(room, Vector3(size_x, 0.2, size_z), Vector3(0, WALL_H + 0.1, 0), D.mat(D.aged(over_key, decay), Vector2(2, 2)), false, SHADE_STEP).set_meta("lens_shell", true)
	var building_mat := D.mat(D.aged(str(edges.get("building_wall", wall_key)), decay), Vector2(2, WALL_H))
	for sd: Array in sides:
		var k: String = kind[sd[0]]
		if OUTDOORS.is_open(k):
			# Nothing to see, but the edge of the world all the same
			_solid(room, sd[1] + Vector3(0, 2.0, 0), sd[2] + Vector3(0, 1.0, 0))
			continue
		var m: Material = wall_mat
		if k == "hedge" and wall_key != "wall_hedge":
			m = D.mat("wall_hedge", Vector2(2, WALL_H))
		elif k == "building":
			m = building_mat
		_box(room, sd[3], sd[4], D.flat((m.get_meta("base_color") as Color) * 0.35) if m != wall_mat else base, false)
		_box(room, sd[1], sd[2], m, true, SHADE_STEP).set_meta("lens_shell", true)
	return room




## A soft dark disc on the floor. Under people and things, it shows where they touch the ground.
var _shadow_mat: StandardMaterial3D

func _blob(parent: Node3D, radius: float) -> MeshInstance3D:
	if _shadow_mat == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.7))
		g.set_color(1, Color(0, 0, 0, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.albedo_texture = t
		_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2, radius * 2)
	mi.mesh = q
	mi.material_override = _shadow_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.02
	mi.top_level = false
	parent.add_child(mi)
	return mi


## Furniture that reads as what it is. props.gd draws it; here is only where you can't walk.
## kind: wood, wood_dark, wood_light, steel, cloth.
func _table(parent: Node3D, pos: Vector3, size: Vector3, kind := "wood") -> void:
	P.table(parent, pos, size, kind)
	# Collide as one block so you can't walk under it
	_solid(parent, size, pos + Vector3(0, size.y / 2, 0))


## A chair; kind: wood, steel, velvet. Its back is at +z before `yaw` turns it.
func _chair(parent: Node3D, pos: Vector3, yaw: float, kind := "wood", tipped := false) -> void:
	var c := Node3D.new()
	c.position = pos
	c.rotation.y = yaw
	if tipped:
		c.rotation.z = 1.45
		c.position.y += 0.25
	parent.add_child(c)
	P.chair(c, kind)
	var body := StaticBody3D.new()
	c.add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.45, 0.9, 0.45)
	cs.shape = shape
	cs.position.y = 0.45
	body.add_child(cs)


## A bed (or bunk, with `bunk`). Long side along z. kind: iron, hospital, cot.
func _bed(parent: Node3D, pos: Vector3, kind := "iron", bunk := false) -> void:
	P.bed(parent, pos, kind, bunk)
	_solid(parent, Vector3(0.95, 0.6, 2.0), pos + Vector3(0, 0.3, 0))


## Every light starts with shadows; once the compound is built, _key_lights leaves them on
## one light a room.
func _light(room: Node3D, pos: Vector3, color: Color, energy: float, range_: float, flicker := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_
	l.shadow_enabled = true   # until _key_lights picks the one that keeps them
	room.add_child(l)
	_fixture(room, pos)
	if pos.y >= 2.9 and room.has_meta("half") and not room.get_meta("open_air", false):
		_lamps.append([room, pos, color, flicker])
	if flicker:
		_flicker_lights.append({"light": l, "base": energy, "t": randf() * 10.0})
	return l


## Something for a ceiling light to come from. Kept at the ceiling, above every camera.
func _fixture(room: Node3D, pos: Vector3) -> void:
	if pos.y < 2.9:
		return
	var top := WALL_H if room.has_meta("fixture") else pos.y + 0.7
	match str(room.get_meta("fixture", "pendant")):
		"fluoro":
			P.fluoro(room, Vector3(pos.x, top - 0.03, pos.z))
		"pendant":
			# A brass rose on the ceiling, a rod down from it, a cloth shade and the bulb under it.
			# The cord used to be a centimetre thick (nothing, at 320x240) and the shade threw a
			# black disc on the ceiling from the room's light just below it, so the lamp read as
			# floating under a hole. None of these parts casts a shadow now.
			var parts: Array[MeshInstance3D] = [
				D.cyl(room, 0.1, 0.04, Vector3(pos.x, top - 0.02, pos.z), D.mat("brass"), 8),
				D.cyl(room, 0.022, 0.32, Vector3(pos.x, top - 0.2, pos.z), D.flat(Color(0.07, 0.06, 0.05)), 6),
				D.cyl(room, 0.3, 0.18, Vector3(pos.x, top - 0.43, pos.z), D.mat("shade", Vector2(1.9, 0.18), Color(0.92, 0.84, 0.68), 0.25), 8, 0.09),
				D.cyl(room, 0.07, 0.08, Vector3(pos.x, top - 0.52, pos.z), D.flat(Color(1.0, 0.9, 0.7), 2.0), 6),
			]
			for part in parts:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _camera(room: Node3D, pos: Vector3, look_at_point: Vector3, fov := 55.0) -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = fov
	room.add_child(cam)
	cam.global_position = room.global_position + pos
	cam.look_at(room.global_position + look_at_point, Vector3.UP)
	return cam


func _zone(room: Node3D, room_name: String, from: Vector3, to: Vector3, cam: Camera3D, directed := false) -> void:
	var box := AABB(room.global_position + from, Vector3.ZERO).expand(room.global_position + to)
	zones.append({"box": box, "camera": cam, "room": room_name, "directed": directed})


func _add_interactable(pos: Callable, range_: float, prompt: Callable, action: Callable) -> Dictionary:
	var entry := {"pos": pos, "range": range_, "prompt": prompt, "action": action}
	interactables.append(entry)
	return entry


## A door. `lock` is optional: {"key": item id, "flag": unlock flag, "text": message when you lack the key}.
## It can also carry "prompt" (what using it is called), "style" ("steel", "lift", "gate", "crypt"),
## "ride" (a line shown on arrival instead of the room name) and "bar" (a door you open from this
## side without a key: the prompt until it's open; "text" is then the line shown when you open it).
func _door(room: Node3D, local_pos: Vector3, to: Vector3, yaw: float, to_room: String, lock := {}) -> Dictionary:
	var p := room.global_position + local_pos
	# A door is on a side wall (x = ±half width) when it's closer to one than to an end wall.
	var half: Vector2 = room.get_meta("half", Vector2(absf(local_pos.x), absf(local_pos.z)))
	var side_wall := absf(half.x - absf(local_pos.x)) < absf(half.y - absf(local_pos.z))
	# Which way the door faces into the room
	var inward := Vector3(-signf(local_pos.x), 0, 0) if side_wall else Vector3(0, 0, -signf(local_pos.z))
	var door := Node3D.new()
	add_child(door)
	door.global_position = p
	door.rotation.y = PI / 2 if side_wall else 0.0
	var local_in := door.global_transform.basis.inverse() * inward
	var style: String = lock.get("style", "")
	if lock.get("flag", "") == "never_open":
		style = "sealed"
	elif style == "" and room.get_meta("open_air", false):
		style = "yard"   # an outside door: boards, strap hinges, a stone or timber surround
	if style == "yard":
		door.set_meta("open_air_wall", str(room.get_meta("open_air_wall", "")))
		var edge_key := (("+x" if local_pos.x > 0 else "-x") if side_wall else ("+z" if local_pos.z > 0 else "-z"))
		door.set_meta("edge", str((room.get_meta("open_air_edges", {}) as Dictionary).get(edge_key, "")))
	_door_look(door, style, local_in)
	# A small lamp above every door, so exits can always be found. Outside, a lantern on a bracket.
	var lamp_pos := Vector3(0, 2.95, 0) + local_in * 0.15
	var bulb := _mat(Color(1.0, 0.85, 0.6))
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.75, 0.45)
	if style == "yard":
		lamp_pos = Vector3(0.95, 2.35, 0) + local_in * 0.28
		var iron := D.mat("iron")
		# The lantern's own light is just in front of it: none of it casts a shadow, or the
		# lantern throws a dark lantern-shaped patch on the wall behind
		var parts: Array = [
			D.box(door, Vector3(0.04, 0.04, 0.3), Vector3(0.95, 2.62, 0) + local_in * 0.14, iron),   # the bracket, out from the wall
			D.box(door, Vector3(0.02, 0.16, 0.02), lamp_pos + Vector3(0, 0.2, 0), iron),
			D.box(door, Vector3(0.18, 0.04, 0.18), lamp_pos + Vector3(0, 0.15, 0), iron),
			D.box(door, Vector3(0.16, 0.04, 0.16), lamp_pos + Vector3(0, -0.13, 0), iron),
			_box(door, Vector3(0.11, 0.22, 0.11), lamp_pos, bulb, false)]
		for part: Node in parts:
			for g in [part] + part.get_children():
				if g is GeometryInstance3D:
					(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_box(door, Vector3(0.22, 0.12, 0.12), lamp_pos, bulb, false)
	var l := OmniLight3D.new()
	l.position = lamp_pos + local_in * 0.3 - Vector3(0, 0.2, 0)
	l.light_color = Color(1.0, 0.8, 0.55)
	l.light_energy = 0.9
	l.omni_range = 3.2
	door.add_child(l)
	D.merge(door)

	var d := {"pos": p, "to": to, "yaw": yaw, "room": to_room}
	d.merge(lock)
	d["_lamp"] = {"flag": str(lock.get("flag", "")), "bulb": bulb, "light": l, "door": d["pos"]}
	# Locked doors get a red lamp until they're open for good
	if lock.has("flag"):
		_locked_lamps.append(d._lamp)
	door_dicts.append(d)
	var entry := {"pos": p, "inward": inward, "to_room": to_room, "hidden": lock.get("hidden", false), "flag": str(lock.get("flag", "")),
		"key": str(lock.get("key", "")), "bar": lock.has("bar"), "style": style}
	doors.append(entry)
	var it := _add_interactable(
		func() -> Vector3: return p,
		DOOR_REACH,
		func() -> String: return _door_prompt(d),
		func() -> void: _use_door(d))
	it["faces"] = inward
	d["_inward"] = inward
	d["_entry"] = entry
	return d


## A story room's door that tonight's random rooms may stand behind (regions.gd LINKS). Where it
## leads is filled in by _build_random_rooms, once every room exists.
func _ldoor(room: Node3D, room_name: String, local_pos: Vector3, link: String, side: String, lock := {}) -> Dictionary:
	var d := _door(room, local_pos, Vector3.ZERO, 0.0, "", lock)
	d["_from"] = room_name
	if not _link_doors.has(link):
		_link_doors[link] = {}
	_link_doors[link][side] = d
	return d


## Points door `d` at door `e`: you come out just inside `e`, facing into its room.
func _wire_one(d: Dictionary, e: Dictionary) -> void:
	var inward: Vector3 = e._inward
	var p: Vector3 = e.pos
	d.to = Vector3(p.x, p.y + 0.05, p.z) + inward * 0.95
	d.yaw = atan2(-inward.x, -inward.z)
	d.room = e._from
	d._entry.to_room = e._from


func _wire(d: Dictionary, e: Dictionary) -> void:
	_wire_one(d, e)
	_wire_one(e, d)


# ---------------------------------------------------------------- random rooms

## Builds tonight's random rooms for `region` (Dead Cells style, see regions.gd) and joins every
## story room's linked door to them, or straight to its partner when tonight puts nothing between.
func _build_random_rooms(region: String) -> void:
	var templates := []
	var kit_of := {}
	for kit in ROOM_KITS:
		for t in kit.TEMPLATES:
			templates.append(t)
			kit_of[t.id] = kit
	var plan: Dictionary = Regions.plan(GameState.rng("regions"), templates, region)
	Regions.wear_in(plan)
	room_graph[region] = plan
	var socket_doors := {}   # "room:socket" -> door
	var socket_locks := {}   # "room:socket" -> an hour key's door id
	for w in plan.wires:
		if w.size() > 2 and (w[w[2].at] as Dictionary).has("room"):
			socket_locks["%d:%d" % [w[w[2].at].room, w[w[2].at].socket]] = w[2].door
	for i in plan.rooms.size():
		var r: Dictionary = plan.rooms[i]
		var t: Dictionary = r.tpl
		var size: Vector2 = t.size
		var room := _room_shell(str(t.id).to_pascal_case(), r.center, size.x, size.y, t.floor, t.wall, t.get("ceil", "ceil_plaster"), t.get("fixture", "pendant"), t.get("edges", {}), r.decay)
		var name_: String = r.name
		random_rooms[name_] = {"region": region, "tags": t.tags, "id": t.id, "index": i}
		_spots[name_] = []
		var v := Regions.tidy(_variant(name_, t.variants), t.variants, r.decay)
		_layout[name_] = v
		var c := {"id": t.id, "name": name_, "center": r.center, "needs": r.needs}
		kit_of[t.id].call(t.build, self, room, v, c)
		# Two cameras from opposite corners, split along the long side; the planner fixes the rest
		var hx := size.x / 2.0
		var hz := size.y / 2.0
		var along_x := size.x > size.y
		var a := Vector3(hx - 0.4, 3.3, hz - 0.4)
		var b := Vector3(-hx + 0.4, 3.3, -hz + 0.4)
		var cam_a := _camera(room, a, Vector3(-hx * 0.5, 0.5, -hz * 0.5) if not along_x else Vector3(-hx * 0.5, 0.5, 0.0), 62.0)
		var cam_b := _camera(room, b, Vector3(hx * 0.5, 0.5, hz * 0.5) if not along_x else Vector3(hx * 0.5, 0.5, 0.0), 62.0)
		cam_a.set_meta("lens_mid", true)
		cam_b.set_meta("lens_mid", true)
		if along_x:
			_zone(room, name_, Vector3(-hx, -1, -hz), Vector3(0, 4, hz), cam_a)
			_zone(room, name_, Vector3(0, -1, -hz), Vector3(hx, 4, hz), cam_b)
		else:
			_zone(room, name_, Vector3(-hx, -1, -hz), Vector3(hx, 4, 0), cam_a)
			_zone(room, name_, Vector3(-hx, -1, 0), Vector3(hx, 4, hz), cam_b)
		_bounds[name_] = AABB(r.center + Vector3(-hx, -1, -hz), Vector3(size.x, 5, size.y))
		var style := "steel" if region == "lab" else ("crypt" if region == "crypt" else "")
		for k in r.used:
			var lock := {"style": style} if style != "" else {}
			if socket_locks.has("%d:%d" % [i, k]):
				var id: String = socket_locks["%d:%d" % [i, k]]
				lock.merge(GameState.HourKeys.lock_for(Regions.door_key(id), id))
			var d := _door(room, t.sockets[k], Vector3.ZERO, 0.0, "", lock)
			d["_from"] = name_
			socket_doors["%d:%d" % [i, k]] = d
		if room.get_meta("open_air", false):
			# Railings along the open sides, with a gap for each gate (outdoors.gd)
			OUTDOORS.fences(room, size.x, size.y, room.get_meta("open_air_edges"), r.used.keys().map(func(k) -> Vector3: return t.sockets[k]))
		await _breath(_breath_done)
	var door_of := func(e: Dictionary) -> Dictionary:
		if e.has("link"):
			return _link_doors[e.link][e.side]
		return socket_doors["%d:%d" % [e.room, e.socket]]
	for w in plan.wires:
		_wire(door_of.call(w[0]), door_of.call(w[1]))
	for a in _annexes.filter(func(x) -> bool: return x.region == region and not x.has("built")):
		_build_annex(a)


## The small rooms that open off a random room (v0.9.36: the Seal Chamber's rolled-back stone
## opens on the warden's cell). Each is built behind the wall its opening is in, joined to it by
## one door, and kept off tonight's draws: no wanderers, no random items.
const ANNEXES := {
	"wardens_cell": {"name": "Warden's Cell", "size": Vector2(4.0, 5.0), "floor": "floor_crypt", "wall": "wall_rock",
		"ceil": "ceil_stone", "kit": preload("res://scripts/rooms_crypt.gd"), "build": "build_wardens_cell",
		"in": "Climb through the opening", "out": "Climb back out"},
}


## A random room's template asks for an annex behind its wall at `door_at` (on an end wall).
func tpl_annex(c: Dictionary, room: Node3D, door_at: Vector3, id: String) -> void:
	_annexes.append({"id": id, "parent": c.name, "parent_room": room, "door_at": door_at, "center": c.center,
		"region": random_rooms[c.name].region})


func _build_annex(a: Dictionary) -> void:
	a["built"] = true
	var spec: Dictionary = ANNEXES[a.id]
	var size: Vector2 = spec.size
	var at: Vector3 = a.door_at
	var out := Vector3(0, 0, signf(at.z))   # away from the parent, through its end wall
	var center: Vector3 = (a.center as Vector3) + out * (absf(at.z) + 1.0 + size.y / 2.0)
	var name_: String = spec.name
	var room := _room_shell(name_.replace("'", "").to_pascal_case(), center, size.x, size.y, spec.floor, spec.wall, spec.ceil, "none")
	random_rooms[name_] = {"region": a.region, "tags": ["annex"], "id": a.id, "index": -1, "annex_of": a.parent, "out": out}
	_spots[name_] = []
	var c := {"id": a.id, "name": name_, "center": center, "needs": []}
	(spec.kit as Script).call(spec.build, self, room, "", c)
	# Two cameras from opposite corners, as a random room has
	var hx := size.x / 2.0
	var hz := size.y / 2.0
	var cam_a := _camera(room, Vector3(hx - 0.4, 3.3, hz - 0.4), Vector3(-hx * 0.5, 0.5, -hz * 0.5), 62.0)
	var cam_b := _camera(room, Vector3(-hx + 0.4, 3.3, -hz + 0.4), Vector3(hx * 0.5, 0.5, hz * 0.5), 62.0)
	cam_a.set_meta("lens_mid", true)
	cam_b.set_meta("lens_mid", true)
	_zone(room, name_, Vector3(-hx, -1, -hz), Vector3(hx, 4, 0), cam_a)
	_zone(room, name_, Vector3(-hx, -1, 0), Vector3(hx, 4, hz), cam_b)
	_bounds[name_] = AABB(center + Vector3(-hx, -1, -hz), Vector3(size.x, 5, size.y))
	var d := _door(a.parent_room, at, Vector3.ZERO, 0.0, "", {"style": "hole", "prompt": spec.in})
	d["_from"] = a.parent
	var e := _door(room, -out * (hz - 0.06), Vector3.ZERO, 0.0, "", {"style": "hole", "prompt": spec.out})
	e["_from"] = name_
	_wire(d, e)


## The way the strays went (easter_eggs.gd lets them out of the Kennel): every night after, the gap
## under its boards goes through to the grounds' safe room, whichever stands there tonight.
func _build_dogs_way() -> void:
	if not GameState.world("egg_strays") or not random_rooms.has("Kennel"):
		return
	var safe := random_rooms.keys().filter(func(n) -> bool: return random_rooms[n].region == "grounds" and "safe" in random_rooms[n].tags)
	if safe.is_empty():
		return
	safe.sort()
	var into: Array = door_dicts.filter(func(d) -> bool: return str(d.get("_from", "")) == str(safe[0]))
	if into.is_empty():
		return
	var room: Node3D = get_node("Kennel")
	var at := Vector3(-2.3, 0, -2.94)   # under the back boards, beside the pens
	D.decal(room, Vector2(1.5, 1.1), at + Vector3(0, 0.02, 0.4), D.mat("floor_mud", Vector2(1.5, 1.1), Color(0.5, 0.45, 0.4)), Vector3(-PI / 2, 0, 0.1))
	D.box(room, Vector3(0.95, 0.42, 0.06), at + Vector3(0, 0.21, 0.02), D.flat(Color(0.015, 0.012, 0.01)))
	for s: int in [-1, 1]:
		D.box(room, Vector3(0.5, 0.2, 0.3), at + Vector3(s * 0.7, 0.08, 0.25), D.mat("floor_mud"), Vector3(-0.1, s * 0.4, 0))
		D.box(room, Vector3(0.62, 0.14, 0.05), at + Vector3(s * 0.34, 0.5 + 0.05 * s, 0.06), D.mat("wall_boards"), Vector3(-0.25, 0, s * 0.22))
	var d := _door(room, at, Vector3.ZERO, 0.0, "", {"style": "hole", "prompt": "Crawl under the boards"})
	d["_from"] = "Kennel"
	_wire_one(d, into[0])


## Where a room sits on the map, in map cells (a story room's cell is its 40 m grid square).
## Random rooms sit along the line between the story rooms they join; side rooms off to one side.
func map_cell(name_: String) -> Vector2:
	if not random_rooms.has(name_):
		var c := (_bounds[name_] as AABB).get_center()
		return Vector2(roundf(c.x / 40.0), roundf(c.z / 40.0))
	var info: Dictionary = random_rooms[name_]
	if info.has("annex_of"):
		# Beside the room it opens off, on the side its opening is
		var o: Vector3 = info.out
		return map_cell(info.annex_of) + Vector2(o.x, o.z) * 0.32
	var plan: Dictionary = room_graph[info.region]
	var r: Dictionary = plan.rooms[info.index]
	if r.link != "":
		var l: Dictionary = Regions._link(r.link)
		var chain: Array = []
		for i in plan.rooms.size():
			if plan.rooms[i].link == r.link:
				chain.append(i)
		var t := float(chain.find(info.index) + 1) / float(chain.size() + 1)
		var a := map_cell(l.a)
		var b := map_cell(l.b)
		# Some links bow out to one side on the plan (the grounds wrap round the house)
		var dir := (b - a).normalized()
		return a.lerp(b, t) + Vector2(-dir.y, dir.x) * float(l.get("bow", 0.0)) * sin(PI * t)
	var parent: Dictionary = plan.rooms[r.parent]
	var from := map_cell(parent.name)
	# Which way is "aside" from the parent: across the line it sits on
	var dir := Vector2.RIGHT
	if parent.link != "":
		var pl: Dictionary = Regions._link(parent.link)
		dir = (map_cell(pl.b) - map_cell(pl.a)).normalized()
	var kids := []
	for i in plan.rooms.size():
		if plan.rooms[i].parent == r.parent:
			kids.append(i)
	var k := kids.find(info.index)
	var side := 1.0 if k % 2 == 0 else -1.0
	return from + Vector2(-dir.y, dir.x) * side * (0.32 + 0.12 * int(k / 2)) + dir * 0.12 * int(k / 2)


## An item spot in a random room, for _spawn_pickups. Ids carry the template's id.
func tpl_mark(c: Dictionary, suffix: String, local_pos: Vector3) -> void:
	_mark("%s_%s" % [c.id, suffix], (c.center as Vector3) + local_pos, c.needs)


## Somewhere a resident can stand in a random room.
func tpl_stand(c: Dictionary, local_pos: Vector3, yaw: float) -> void:
	(_spots[c.name] as Array).append([(c.center as Vector3) + local_pos + Vector3(0, 0.05, 0), yaw])


## What a door looks like. Frame, leaf and handle; the lamp above it is _door's.
func _door_look(door: Node3D, style: String, local_in: Vector3) -> void:
	if style == "hole":
		return   # an opening in the rock: the room around it draws it
	var frame_key := {"": "wood_dark", "steel": "steel", "sealed": "steel_dark", "bath": "steel_dark", "lift": "steel_dark", "gate": "iron", "crypt": "stone"}
	var leaf_key := {"": "door_wood", "steel": "door_steel", "sealed": "door_sealed", "bath": "door_sealed", "lift": "door_lift", "crypt": "door_crypt"}
	var trim := D.mat(frame_key.get(style, "wood_dark"))
	# Frame
	D.box(door, Vector3(0.14, 2.6, 0.24), Vector3(-0.72, 1.3, 0), trim)
	D.box(door, Vector3(0.14, 2.6, 0.24), Vector3(0.72, 1.3, 0), trim)
	D.box(door, Vector3(1.58, 0.16, 0.24), Vector3(0, 2.62, 0), trim)
	if style == "crypt":
		# A pointed stone arch over the frame, and a step worn hollow
		D.box(door, Vector3(1.1, 0.16, 0.26), Vector3(0, 2.78, 0), trim)
		D.box(door, Vector3(0.6, 0.16, 0.26), Vector3(0, 2.94, 0), trim)
		D.box(door, Vector3(1.6, 0.06, 0.5), Vector3(0, 0.03, 0), trim)
	if style == "yard":
		_yard_door_look(door, local_in)
		return
	if style == "gate":
		# Iron bars, cross rails, and a chain and padlock on the near side
		var iron := D.mat("iron")
		for i in 7:
			D.box(door, Vector3(0.05, 2.5, 0.05), Vector3(-0.6 + i * 0.2, 1.25, 0), iron)
			D.box(door, Vector3(0.08, 0.1, 0.08), Vector3(-0.6 + i * 0.2, 2.5, 0), iron)
		for y in [0.3, 2.2]:
			D.box(door, Vector3(1.3, 0.06, 0.07), Vector3(0, y, 0), iron)
		for i in 9:
			D.box(door, Vector3(0.12, 0.05, 0.03), Vector3(-0.56 + i * 0.14, 1.2 + (i % 2) * 0.02, 0) + local_in * 0.05, D.mat("steel"), Vector3(0, 0, 0.3 * (1 - 2 * (i % 2))))
		D.box(door, Vector3(0.12, 0.14, 0.05), Vector3(0.0, 1.08, 0) + local_in * 0.07, D.mat("brass"))
		return
	var leaf_size := Vector3(1.3, 2.5, 0.08)
	var leaf := D.mat(leaf_key.get(style, "door_wood"), Vector2(leaf_size.x, leaf_size.y))
	D.box(door, leaf_size, Vector3(0, 1.25, 0), leaf)
	# The texture's left edge is the hinge side on the front. On the back it's mirrored, which
	# a door is anyway.
	match style:
		"lift":
			# A pull strap and a call plate beside it
			D.box(door, Vector3(0.08, 0.3, 0.04), Vector3(0.2, 1.0, 0) + local_in * 0.06, D.mat("leather"))
			D.box(door, Vector3(0.12, 0.22, 0.03), Vector3(0.9, 1.25, 0) + local_in * 0.12, D.mat("brass"))
			D.box(door, Vector3(0.05, 0.05, 0.03), Vector3(0.9, 1.3, 0) + local_in * 0.14, D.flat(Color(1.0, 0.85, 0.5), 1.5))
		"steel", "sealed", "bath":
			# A push bar
			D.box(door, Vector3(0.8, 0.06, 0.06), Vector3(0.1, 1.05, 0) + local_in * 0.08, D.mat("steel"))
			D.box(door, Vector3(0.06, 0.1, 0.06), Vector3(-0.28, 1.05, 0) + local_in * 0.06, D.mat("steel"))
			D.box(door, Vector3(0.06, 0.1, 0.06), Vector3(0.48, 1.05, 0) + local_in * 0.06, D.mat("steel"))
			if style == "sealed":
				# Welded shut: two steel straps across the leaf
				for y in [0.9, 1.7]:
					D.box(door, Vector3(1.4, 0.12, 0.04), Vector3(0, y, 0) + local_in * 0.07, D.mat("steel_dark"), Vector3(0, 0, 0.12 if y < 1.0 else -0.12))
		"crypt":
			# An iron ring pull
			D.cyl(door, 0.09, 0.03, Vector3(0.4, 1.1, 0) + local_in * 0.06, D.mat("iron"), 6, -1.0, Vector3(PI / 2, 0, 0))
		_:
			# A brass knob on a back plate, a keyhole under it
			D.box(door, Vector3(0.07, 0.22, 0.02), Vector3(0.45, 1.05, 0) + local_in * 0.05, D.mat("brass"))
			D.cyl(door, 0.04, 0.06, Vector3(0.45, 1.08, 0) + local_in * 0.08, D.mat("brass"), 6, -1.0, Vector3(PI / 2, 0, 0))


## An outside door (v0.9.41): a planked leaf with strap hinges and a ring latch, set in heavy
## stone piers and a lintel where the yard has walls, or in rough timber posts under a little
## pitched cap where it's a hedge. A worn stone step in front. The door's own node is turned
## so its x runs along the wall; `local_in` is the way into the room.
func _yard_door_look(door: Node3D, local_in: Vector3) -> void:
	var edge := str(door.get_meta("edge", ""))
	var hedge := edge == "hedge" if edge != "" else str(door.get_meta("open_air_wall", "")) == "wall_hedge"
	var out := local_in * 0.12
	if edge == "fence":
		# A gate in the railings (v0.9.43): stone gate piers with caps and an iron gate between
		var stone := D.mat("stone")
		var iron := D.mat("iron")
		for x in [-0.82, 0.82]:
			D.box(door, Vector3(0.36, 2.3, 0.36), Vector3(x, 1.15, 0), stone)
			D.box(door, Vector3(0.44, 0.12, 0.44), Vector3(x, 2.36, 0), D.mat("stone_dark"))
			D.cyl(door, 0.13, 0.22, Vector3(x, 2.53, 0), stone, 8)
		for i in 9:
			var bx := -0.56 + i * 0.14
			var top := 2.0 + 0.12 * cos((bx / 0.62) * PI / 2.0)   # the top rises in a shallow arch
			D.box(door, Vector3(0.04, top - 0.1, 0.04), Vector3(bx, 0.05 + (top - 0.1) / 2.0, 0), iron)
			D.box(door, Vector3(0.07, 0.1, 0.07), Vector3(bx, top, 0), iron)
		for y in [0.25, 1.0, 1.85]:
			D.box(door, Vector3(1.24, 0.05, 0.06), Vector3(0, y, 0), iron)
		D.cyl(door, 0.07, 0.025, Vector3(0.48, 1.1, 0) + local_in * 0.05, iron, 6, -1.0, Vector3(PI / 2, 0, 0))
		D.box(door, Vector3(1.7, 0.08, 0.6), Vector3(0, 0.04, 0) + out, D.mat("stone_dark"))
		return
	if hedge:
		var post := D.mat("wood_old")
		for x in [-0.78, 0.78]:
			D.box(door, Vector3(0.2, 2.9, 0.34), Vector3(x, 1.45, 0), post)
		# A little gabled cap over the gate, two boards meeting in a ridge
		for side in [-1.0, 1.0]:
			D.box(door, Vector3(1.0, 0.06, 0.5), Vector3(side * 0.42, 2.98, 0) + out * 0.5, post, Vector3(0, 0, side * -0.42))
		D.box(door, Vector3(1.8, 0.12, 0.3), Vector3(0, 2.76, 0), post)
	else:
		var stone := D.mat("stone")
		for x in [-0.82, 0.82]:
			D.box(door, Vector3(0.32, 2.8, 0.4), Vector3(x, 1.4, 0), stone)
			D.box(door, Vector3(0.4, 0.14, 0.46), Vector3(x, 2.87, 0), D.mat("stone_dark"))
		D.box(door, Vector3(1.96, 0.3, 0.42), Vector3(0, 2.75, 0), stone)
		D.box(door, Vector3(0.34, 0.36, 0.44), Vector3(0, 2.76, 0), D.mat("stone_dark"))   # the keystone
	D.box(door, Vector3(1.7, 0.08, 0.6), Vector3(0, 0.04, 0) + out, D.mat("stone_dark"))
	var leaf_size := Vector3(1.3, 2.5, 0.1)
	D.box(door, leaf_size, Vector3(0, 1.25, 0), D.mat("door_yard", Vector2(leaf_size.x, leaf_size.y)))
	# Iron: the hinge straps stand proud of the boards, and a ring latch on the open side
	var iron := D.mat("iron")
	for y in [0.48, 2.02]:
		D.box(door, Vector3(0.75, 0.07, 0.03), Vector3(-0.27, y, 0) + local_in * 0.065, iron)
	D.cyl(door, 0.08, 0.025, Vector3(0.46, 1.08, 0) + local_in * 0.07, iron, 6, -1.0, Vector3(PI / 2, 0, 0))
	D.box(door, Vector3(0.05, 0.14, 0.03), Vector3(0.46, 1.2, 0) + local_in * 0.06, iron)


## `turn`: how the item's model is turned where it lies (the shotgun stands on its rack).
## `drop`: an item a swap left lying here (a stack from GameState.dropped); `id` is then unused.
func _pickup(id: String, pos: Vector3, turn := Vector3.ZERO, drop := {}) -> void:
	if drop.is_empty() and GameState.flags.get("picked_" + id, false):
		return
	var item := id.get_slice("#", 0) if drop.is_empty() else str(drop.id)   # "rounds#1" is a second copy of "rounds"
	var is_lead := GameState.LEADS.has(item)
	var kind: String = "lead" if is_lead else GameState.ITEMS[item].kind
	var node := Node3D.new()
	add_child(node)
	node.global_position = pos
	# What it is, built small, and lit a little from inside so it stands out from the room
	var look := Node3D.new()
	node.add_child(look)
	_item_look(look, item, kind, int(drop.get("n", 0)))
	ItemModels.weld(look)   # one mesh, a draw call per colour: the rooms have a draw-call budget
	if kind == "key" or kind == "ammo" or kind == "heal" or kind == "seal" or kind == "book" or kind == "curio" or kind == "mend" or kind == "pack" or kind == "flash":
		look.scale = Vector3.ONE * 1.5   # small things, drawn a little big so they read at 320x240
	if kind == "key":
		look.scale = Vector3.ONE * 2.0   # a key is the thing you came for: bigger, and it shines more
	if kind == "lead" or kind == "melee":
		look.rotation.y = GameState.rng("dressing").randf() * TAU
	if kind == "curio" and item.begins_with("ring_"):
		# The ring lies flat in the item screen; where you find it, it stands on its edge so it
		# catches the light and shows its hole to the room's camera
		look.rotation.x = PI / 2
		look.position.y = 0.024 * look.scale.y
	if turn != Vector3.ZERO:
		look.rotation = turn
	var glint := OmniLight3D.new()
	glint.light_color = Color(1.0, 0.92, 0.7)
	var shine := 0.8 if kind == "key" else 0.4
	glint.light_energy = shine
	glint.omni_range = 1.2 if kind == "key" else 0.8
	glint.position.y = 0.15
	node.add_child(glint)
	var blob: Node3D = null
	if pos.y > 0.2:
		pass  # on furniture: the furniture's own shape is enough
	else:
		blob = _blob(node, 0.3)
		blob.position.y = -0.03
	_flicker_lights.append({"light": glint, "base": shine, "t": randf() * 10.0})

	var at := [pos]   # where it is: evidence on a floor spot is moved onto furniture later (lore.gd)
	var entry := _add_interactable(
		func() -> Vector3: return at[0],
		1.5,
		func() -> String: return "Read" if is_lead else "Pick up",
		Callable())
	entry.map = "item"
	entry.node = node
	entry.item = item   # what lies here (the map, and tools/audit_rooms.gd)
	if kind == "key":
		entry.key = item   # the map marks a room with a key still lying in it
	if is_lead:
		entry.lead = {"at": at, "node": node, "blob": blob}
	if not drop.is_empty():
		entry.action = func() -> void: _take_dropped(drop, node, entry)
		return
	entry.action = func() -> void: _take(id, node, entry)


## Somebody else has it now: `item` is gone from where it lay, and won't be put out again tonight.
func take_up(item: String) -> void:
	for it in interactables.duplicate():
		if str(it.get("item", "")) == item:
			interactables.erase(it)
			(it.node as Node3D).queue_free()
	for st in GameState.dropped.duplicate():
		if str(st.id) == item:
			GameState.dropped.erase(st)
	GameState.flags["picked_" + item] = true


## Every key still lying somewhere tonight: item id -> the room it's in.
func keys_lying() -> Dictionary:
	var out := {}
	for it in interactables:
		if it.has("key"):
			out[str(it.key)] = _room_at(it.pos.call())
	return out


## Puts back on the floor everything swaps left lying around tonight (a paused night keeps them),
## and what fell out of the Keeper's habit and was never picked up.
func _spawn_dropped() -> void:
	for st in GameState.dropped:
		var lay := _out_of_doorway(Vector3(st.pos[0], st.pos[1], st.pos[2]))
		st.pos = [snappedf(lay.x, 0.01), snappedf(lay.y, 0.01), snappedf(lay.z, 0.01)]
		_pickup("", lay, Vector3.ZERO, st)
	for flag: String in GameState.flags:
		var at: Variant = GameState.flags[flag]
		if flag.begins_with("keeper_dropped_") and at is Array and not GameState.flags.get("picked_" + flag.trim_prefix("keeper_dropped_"), false):
			var lay := _out_of_doorway(Vector3(at[0], at[1], at[2]))
			GameState.flags[flag] = [snappedf(lay.x, 0.01), snappedf(lay.y, 0.01), snappedf(lay.z, 0.01)]
			_pickup(flag.trim_prefix("keeper_dropped_"), lay)


## `p`, or open floor nearby where `p` is in a doorway or behind a wall: before v0.9.67 what the
## Keeper dropped could land there, and a night paused then has to be able to go on.
func _out_of_doorway(p: Vector3) -> Vector3:
	var room := _room_at(p)
	if room != "" and _off_doors(p) > 1.2:
		return p
	if room == "":
		for d in doors:
			if Vector2(d.pos.x - p.x, d.pos.z - p.z).length() < 2.0 and absf(d.pos.y - p.y) < 2.5:
				room = _room_at(d.pos + d.inward * 0.7)
				break
	if room == "":
		return p
	return rest_spot(room, p, []) + Vector3(0, -0.03, 0)


## Something a swap left on the floor: the same pick-up screen, and it comes back as it was.
func _take_dropped(st: Dictionary, node: Node3D, entry: Dictionary) -> void:
	var id := str(st.id)
	await _reach_first(node.global_position)
	var choice: String = await _pickup_screen(id, int(st.get("n", 0)), GameState.stack_label(st))
	if choice == "leave":
		return
	var at: Vector3 = entry.pos.call()
	var swapped := ""
	if choice.begins_with("swap:"):
		var k := int(choice.substr(5))
		swapped = GameState.inventory[k]
		var left := GameState.drop_item(swapped, at, k)
		_pickup("", at, Vector3.ZERO, left)
	if not GameState.take_dropped(str(st.key)):
		hud.show_message("You can't carry any more.", 2.5)
		return
	GameState.log_event("pickup", {"id": id})
	interactables.erase(entry)
	node.queue_free()
	var what := GameState.stack_label(st)
	if swapped != "":
		hud.show_message("You leave the %s here and take the %s." % [GameState.item_name(swapped), what], 3.0)
	else:
		hud.show_message("Picked up the %s." % what, 2.5)


## The shotgun, lying on its side as the revolver does: x runs along it (muzzle at +x), y is its
## thickness, and +z is underneath (where the stock drops, the trigger and the fore-end are).
func _shotgun_look(n: Node3D, dark: Material, wood: Material, brass: Material) -> void:
	# Two barrels side by side, stacked in y because it lies on its side, with a rib between them
	for y in [0.013, 0.047]:
		D.cyl(n, 0.017, 0.46, Vector3(0.2, y, -0.008), dark, 6, -1.0, Vector3(0, 0, PI / 2))
	D.box(n, Vector3(0.46, 0.014, 0.012), Vector3(0.2, 0.03, -0.026), dark)
	# The fore-end, wood under the barrels, and the action where they break open
	D.box(n, Vector3(0.17, 0.04, 0.03), Vector3(0.06, 0.03, 0.016), wood)
	D.box(n, Vector3(0.09, 0.05, 0.05), Vector3(-0.07, 0.03, 0.0), dark)
	# Two hammers on top, the trigger guard underneath
	for y in [0.017, 0.043]:
		D.box(n, Vector3(0.022, 0.01, 0.026), Vector3(-0.09, y, -0.032), dark, Vector3(0, 0, -0.4))
	D.box(n, Vector3(0.05, 0.008, 0.024), Vector3(-0.07, 0.03, 0.036), dark)
	# The stock, dropping away behind the grip, with a brass butt plate
	D.box(n, Vector3(0.1, 0.038, 0.034), Vector3(-0.16, 0.03, 0.012), wood, Vector3(0, -0.22, 0))
	D.box(n, Vector3(0.17, 0.042, 0.06), Vector3(-0.29, 0.03, 0.04), wood, Vector3(0, -0.16, 0))
	D.box(n, Vector3(0.012, 0.044, 0.066), Vector3(-0.378, 0.03, 0.054), brass, Vector3(0, -0.16, 0))


## Shotgun shells: fat red paper hulls on brass heads, lying in a row (as many as there are, up
## to six), or a squat card box of them with two spilled out.
func _shells_look(n: Node3D, item: String, have: int, g: float, brass: Material) -> void:
	var hull := D.flat(Color(0.55, 0.12, 0.10), g)
	var crimp := D.flat(Color(0.42, 0.08, 0.07), g)
	var head := func(x: float, z: float) -> void:
		D.cyl(n, 0.018, 0.05, Vector3(x, 0.019, z), hull, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.cyl(n, 0.0185, 0.016, Vector3(x, 0.019, z + 0.032), brass, 8, -1.0, Vector3(PI / 2, 0, 0))
		D.cyl(n, 0.013, 0.004, Vector3(x, 0.019, z - 0.026), crimp, 8, -1.0, Vector3(PI / 2, 0, 0))
	if item == "shells_box":
		D.box(n, Vector3(0.11, 0.06, 0.08), Vector3(0, 0.03, 0), D.mat("cardboard", Vector2(1, 1), Color(0.75, 0.78, 0.55), g))
		D.box(n, Vector3(0.08, 0.035, 0.002), Vector3(0, 0.032, 0.041), D.flat(Color(0.86, 0.80, 0.66), g))
		D.box(n, Vector3(0.06, 0.008, 0.0025), Vector3(0, 0.038, 0.042), D.flat(Color(0.55, 0.12, 0.10), g))
		head.call(-0.09, 0.03)
		head.call(0.095, -0.02)
		return
	var shown := clampi(have, 1, 6)
	for i in shown:
		head.call((i - (shown - 1) / 2.0) * 0.042, 0.008 * (1 if i % 2 == 0 else -1))
	if have > 6:
		D.box(n, Vector3(0.11, 0.06, 0.08), Vector3(0, 0.03, -0.1), D.mat("cardboard", Vector2(1, 1), Color(0.75, 0.78, 0.55), g))


## A low-poly ring band lying flat (axis up), centred on the origin: twelve flat sides like the
## PlayStation would draw it. Three surfaces, for three materials: 0 top and bottom, 1 the outside,
## 2 the inside.
func _ring_band(outer: float, inner: float, height: float, sides := 12) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var y := height / 2
	var faces := [[], [], []]   # quads, four corners each, wound to face out
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		faces[0].append([d0 * inner + Vector3.UP * y, d0 * outer + Vector3.UP * y, d1 * outer + Vector3.UP * y, d1 * inner + Vector3.UP * y])
		faces[0].append([d1 * inner - Vector3.UP * y, d1 * outer - Vector3.UP * y, d0 * outer - Vector3.UP * y, d0 * inner - Vector3.UP * y])
		faces[1].append([d0 * outer + Vector3.UP * y, d0 * outer - Vector3.UP * y, d1 * outer - Vector3.UP * y, d1 * outer + Vector3.UP * y])
		faces[2].append([d1 * inner + Vector3.UP * y, d1 * inner - Vector3.UP * y, d0 * inner - Vector3.UP * y, d0 * inner + Vector3.UP * y])
	for quads in faces:
		var v := PackedVector3Array()
		var nrm := PackedVector3Array()
		for q in quads:
			var fn: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
			for k in [0, 1, 2, 0, 2, 3]:
				v.append(q[k])
				nrm.append(fn)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nrm
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## The shape of an item lying where you find it. It glows a little, as the boxes did.
## `count` is how many of it to show, for the rounds in the item screen (0: what one pickup holds).
func _item_look(n: Node3D, item: String, kind: String, count := 0, glow := 0.45) -> void:
	# The remade items (v0.9.37) are built in item_models.gd. `glow` is how much an item lights
	# itself: 0.45 where it lies in a dark room, 0 on the item screen, whose own lamps light it
	if ItemModels.build(n, item, kind, count, glow):
		return
	var g := glow
	var brass := D.mat("brass", Vector2(1, 1), Color.WHITE, g)
	var steel := D.mat("steel", Vector2(1, 1), Color.WHITE, g)
	match kind:
		"key":
			if item == "key_keycard":
				D.box(n, Vector3(0.09, 0.01, 0.055), Vector3(0, 0.005, 0), D.flat(Color(0.85, 0.86, 0.82), g))
				D.box(n, Vector3(0.09, 0.012, 0.012), Vector3(0, 0.006, -0.012), D.flat(Color(0.15, 0.15, 0.16), g))
				D.box(n, Vector3(0.02, 0.012, 0.02), Vector3(-0.03, 0.006, 0.012), D.flat(Color(0.75, 0.62, 0.20), g))
				return
			var metal := D.mat("iron", Vector2(1, 1), Color(1.6, 1.6, 1.6), g) if item == "key_crypt" else brass
			var big := 1.6 if item == "key_crypt" else 1.0
			D.cyl(n, 0.025 * big, 0.012, Vector3(-0.05 * big, 0.006, 0), metal, 6, -1.0)
			D.box(n, Vector3(0.09 * big, 0.012, 0.012), Vector3(0.01 * big, 0.006, 0), metal)
			D.box(n, Vector3(0.012, 0.012, 0.025), Vector3(0.045 * big, 0.006, 0.012), metal)
			D.box(n, Vector3(0.012, 0.012, 0.018), Vector3(0.03 * big, 0.006, 0.01), metal)
			D.box(n, Vector3(0.05, 0.006, 0.03), Vector3(-0.1 * big, 0.003, 0.02), D.mat("key_tag", Vector2(0.05, 0.03), Color.WHITE, g))
		"lead":
			# A page or two, folded once
			D.box(n, Vector3(0.22, 0.008, 0.28), Vector3(0, 0.004, 0), D.mat("note", Vector2(0.22, 0.28), Color.WHITE, g))
			D.box(n, Vector3(0.2, 0.008, 0.26), Vector3(0.03, 0.012, 0.02), D.mat("note", Vector2(0.2, 0.26), Color.WHITE, g), Vector3(0, 0.25, 0.03))
		"melee":
			if item == "clock_hand":
				# The tower clock's minute hand: long black iron with a pierced tip
				var iron := D.mat("iron", Vector2(1, 1), Color(1.2, 1.2, 1.2), g)
				D.box(n, Vector3(0.9, 0.02, 0.05), Vector3(0, 0.012, 0), iron)
				D.box(n, Vector3(0.12, 0.022, 0.1), Vector3(0.48, 0.012, 0), iron, Vector3(0, PI / 4, 0))
				D.cyl(n, 0.05, 0.03, Vector3(-0.45, 0.015, 0), brass, 8)
				return
			if item == "letter_opener":
				D.box(n, Vector3(0.22, 0.006, 0.022), Vector3(0.05, 0.006, 0), brass, Vector3(0, 0.1, 0))
				D.box(n, Vector3(0.09, 0.018, 0.026), Vector3(-0.1, 0.009, -0.01), D.mat("wood_dark", Vector2(1, 1), Color.WHITE, g), Vector3(0, 0.1, 0))
				return
			if item == "fire_axe":
				D.box(n, Vector3(0.75, 0.035, 0.04), Vector3(0, 0.02, 0), D.mat("wood_light", Vector2(1, 1), Color.WHITE, g))
				D.box(n, Vector3(0.08, 0.03, 0.2), Vector3(0.33, 0.02, 0.05), D.flat(Color(0.65, 0.10, 0.08), g))
				D.box(n, Vector3(0.05, 0.032, 0.06), Vector3(0.33, 0.02, 0.17), steel)
			else:
				D.cyl(n, 0.022, 0.7, Vector3(0, 0.022, 0), D.mat("iron", Vector2(1, 1), Color(1.5, 1.5, 1.5), g), 6, -1.0, Vector3(0, 0, PI / 2))
				D.box(n, Vector3(0.06, 0.05, 0.05), Vector3(0.35, 0.025, 0), D.mat("iron", Vector2(1, 1), Color(1.5, 1.5, 1.5), g))
				D.box(n, Vector3(0.05, 0.05, 0.08), Vector3(-0.35, 0.025, 0.015), D.mat("iron", Vector2(1, 1), Color(1.5, 1.5, 1.5), g))
		"gun":
			var dark := D.mat("steel_dark", Vector2(1, 1), Color(1.4, 1.4, 1.4), g)
			if item == "shotgun":
				# Blued steel, darker than the revolver's, and a plain walnut stock
				_shotgun_look(n, D.mat("steel_dark", Vector2(1, 1), Color(0.85, 0.88, 0.95), g), D.flat(Color(0.34, 0.19, 0.09), g), brass)
				return
			D.cyl(n, 0.012, 0.16, Vector3(0.07, 0.03, 0), dark, 6, -1.0, Vector3(0, 0, PI / 2))
			D.cyl(n, 0.025, 0.05, Vector3(-0.02, 0.03, 0), dark, 6, -1.0, Vector3(0, 0, PI / 2))
			D.box(n, Vector3(0.08, 0.03, 0.025), Vector3(-0.06, 0.03, 0), dark)
			D.box(n, Vector3(0.035, 0.025, 0.1), Vector3(-0.1, 0.02, 0.05), D.mat("wood_dark", Vector2(1, 1), Color.WHITE, g), Vector3(0, 0.3, 0))
		"ammo":
			if GameState.ammo_slot(item) == GameState.SHELLS:
				_shells_look(n, item, count if count > 0 else int(GameState.ITEMS[item].amount), g, brass)
				return
			if item == GameState.ROUNDS:
				# Loose rounds on the brown paper sleeve they came in: as many as there are, up to
				# six in a row, with a card box behind them when there are more than that
				var have := count if count > 0 else int(GameState.ITEMS[item].amount)
				var shown := clampi(have, 1, 6)
				var lead := D.flat(Color(0.62, 0.62, 0.66), g)
				var case_m := D.flat(Color(0.95, 0.74, 0.22), g)
				var wide := 0.04 * shown + 0.03
				D.box(n, Vector3(wide, 0.004, 0.12), Vector3(0, 0.002, 0), D.flat(Color(0.50, 0.37, 0.22), g), Vector3(0, 0.12, 0))
				for i in shown:
					var x := (i - (shown - 1) / 2.0) * 0.04
					var z := 0.006 * (1 if i % 2 == 0 else -1)
					# The brass case, its rim, and the grey nose of the bullet
					D.cyl(n, 0.014, 0.05, Vector3(x, 0.018, z + 0.012), case_m, 6, -1.0, Vector3(PI / 2, 0, 0))
					D.cyl(n, 0.017, 0.006, Vector3(x, 0.018, z + 0.04), brass, 6, -1.0, Vector3(PI / 2, 0, 0))
					D.cyl(n, 0.013, 0.024, Vector3(x, 0.018, z - 0.025), lead, 6, 0.006, Vector3(-PI / 2, 0, 0))
				if have > 6:
					D.box(n, Vector3(0.14, 0.06, 0.07), Vector3(0, 0.03, -0.11), D.mat("cardboard", Vector2(1, 1), Color(0.9, 0.45, 0.35), g))
					D.box(n, Vector3(0.08, 0.03, 0.002), Vector3(0, 0.032, -0.074), D.flat(Color(0.86, 0.80, 0.66), g))
				return
			# A full card box of rounds, three spilled beside it
			D.box(n, Vector3(0.1, 0.05, 0.07), Vector3(0, 0.025, 0), D.mat("cardboard", Vector2(1, 1), Color(0.9, 0.45, 0.35), g))
			for i in 3:
				D.cyl(n, 0.006, 0.02, Vector3(-0.065, 0.006, -0.02 + i * 0.02), brass, 6, -1.0, Vector3(0, 0, PI / 2))
		"heal":
			if item == "tonic":
				# The Fellowship's green bottle, sealed in wax, with the tonic label
				var green := D.flat(Color(0.20, 0.62, 0.30), g + 0.15)
				D.cyl(n, 0.024, 0.08, Vector3(0, 0.04, 0), green, 8)
				D.cyl(n, 0.009, 0.025, Vector3(0, 0.092, 0), green, 6)
				D.cyl(n, 0.013, 0.012, Vector3(0, 0.108, 0), D.flat(Color(0.55, 0.08, 0.06), g), 6)
				D.box(n, Vector3(0.034, 0.034, 0.002), Vector3(0, 0.04, 0.024), D.mat("label_tonic", Vector2(0.034, 0.034), Color(1.2, 1.0, 0.6), g))
				return
			if item == "iodine":
				# A small brown bottle, corked, with a paper label
				var glass := D.flat(Color(0.32, 0.16, 0.06), g + 0.1)
				D.cyl(n, 0.022, 0.07, Vector3(0, 0.035, 0), glass, 8)
				D.cyl(n, 0.01, 0.02, Vector3(0, 0.08, 0), glass, 6)
				D.cyl(n, 0.011, 0.014, Vector3(0, 0.096, 0), D.flat(Color(0.45, 0.30, 0.18), g), 6)
				D.box(n, Vector3(0.03, 0.03, 0.002), Vector3(0, 0.035, 0.022), D.flat(Color(0.86, 0.82, 0.70), g))
				return
			if item == "field_dressing":
				# A thick folded pad, stained brown through, tied with a strip of gauze
				D.box(n, Vector3(0.11, 0.03, 0.08), Vector3(0, 0.015, 0), D.mat("linen", Vector2(1, 1), Color(0.95, 0.85, 0.65), g))
				D.box(n, Vector3(0.07, 0.004, 0.05), Vector3(0.008, 0.031, -0.004), D.flat(Color(0.45, 0.22, 0.08), g))
				D.box(n, Vector3(0.014, 0.034, 0.084), Vector3(-0.03, 0.016, 0), D.mat("linen", Vector2(1, 1), Color.WHITE, g))
				return
			# A roll of gauze, its loose end trailing. A pack of two or three stands them side by side.
			var rolls := clampi(count, 1, GameState.BANDAGE_PACK) if item == GameState.BANDAGES else 1
			for k in rolls:
				var x := (k - (rolls - 1) / 2.0) * 0.085
				D.cyl(n, 0.04, 0.07, Vector3(x, 0.035, 0), D.mat("linen", Vector2(1, 1), Color.WHITE, g), 6)
				D.box(n, Vector3(0.03, 0.002, 0.01), Vector3(x, 0.071, 0), D.flat(Color(0.7, 0.1, 0.1), g))
			D.box(n, Vector3(0.12, 0.004, 0.035), Vector3(0.07 + (rolls - 1) * 0.0425, 0.002, 0.02), D.mat("linen", Vector2(1, 1), Color.WHITE, g))
		"finisher":
			# A lamp oil tin with a spout
			D.box(n, Vector3(0.12, 0.16, 0.07), Vector3(0, 0.08, 0), D.flat(Color(0.30, 0.42, 0.24), g))
			D.box(n, Vector3(0.09, 0.07, 0.072), Vector3(0, 0.08, 0), D.mat("label_tonic", Vector2(0.09, 0.07), Color(1.2, 1.0, 0.6), g))
			D.cyl(n, 0.012, 0.05, Vector3(0.04, 0.18, 0), brass, 6, 0.008)
			D.box(n, Vector3(0.06, 0.012, 0.02), Vector3(-0.02, 0.17, 0), steel)
		"flash":
			# The Stringer's flashgun: a battery case and a bright pan (item_models.gd draws the good one)
			D.cyl(n, 0.02, 0.15, Vector3(-0.07, 0.022, 0), D.flat(Color(0.16, 0.16, 0.18), g), 8, -1.0, Vector3(0, 0, PI / 2))
			D.cyl(n, 0.064, 0.012, Vector3(0.078, 0.026, 0), steel, 12)
		"mend":
			# A roll of black cloth tape on a card core, a loose end hanging off it
			D.cyl(n, 0.04, 0.025, Vector3(0, 0.0125, 0), D.flat(Color(0.07, 0.07, 0.08), g), 10)
			D.cyl(n, 0.022, 0.027, Vector3(0, 0.0135, 0), D.flat(Color(0.62, 0.50, 0.34), g), 8)
			D.cyl(n, 0.016, 0.029, Vector3(0, 0.0145, 0), D.flat(Color(0.02, 0.02, 0.02), g), 8)
			D.box(n, Vector3(0.05, 0.002, 0.022), Vector3(0.055, 0.001, 0.01), D.flat(Color(0.07, 0.07, 0.08), g), Vector3(0, 0.3, 0))
		"pack":
			# The satchel, lying flat: a canvas body, the flap over it with the Perennial ring
			# stencilled on, two buckled straps and the shoulder strap looped beside it
			var canvas := D.flat(Color(0.40, 0.37, 0.25), g)
			var leather := D.flat(Color(0.30, 0.17, 0.08), g)
			D.box(n, Vector3(0.24, 0.07, 0.16), Vector3(0, 0.035, 0), canvas)
			D.box(n, Vector3(0.245, 0.012, 0.11), Vector3(0, 0.074, 0.028), D.flat(Color(0.35, 0.32, 0.21), g))
			D.cyl(n, 0.026, 0.004, Vector3(0, 0.081, 0.03), D.flat(Color(0.20, 0.42, 0.26), g + 0.1), 10)
			for x in [-0.07, 0.07]:
				D.box(n, Vector3(0.022, 0.014, 0.12), Vector3(x, 0.076, 0.03), leather)
				D.box(n, Vector3(0.028, 0.016, 0.014), Vector3(x, 0.078, 0.084), brass)
			D.box(n, Vector3(0.03, 0.01, 0.30), Vector3(0.15, 0.005, -0.02), leather, Vector3(0, 0.5, 0))
		"part":
			# A stiff coil spring, oiled, on a scrap of cloth
			D.box(n, Vector3(0.12, 0.006, 0.09), Vector3(0, 0.003, 0), D.flat(Color(0.55, 0.50, 0.42), g))
			for i in 5:
				D.cyl(n, 0.018, 0.008, Vector3(-0.03 + i * 0.015, 0.02, 0), steel, 6, 0.012, Vector3(0, 0, PI / 2))
		"seal":
			PUZZLES_SCRIPT.seal_look(n, item, g)
		"ribbon":
			# A typewriter ribbon on its tin spool
			D.cyl(n, 0.04, 0.02, Vector3(0, 0.01, 0), D.flat(Color(0.55, 0.55, 0.58), g), 8)
			D.cyl(n, 0.032, 0.022, Vector3(0, 0.012, 0), D.flat(Color(0.08, 0.08, 0.1), g), 8)
		"curio":
			if item == "observer_lenses":
				# Round wire spectacles, amber glass
				var wire := D.mat("iron", Vector2(1, 1), Color(1.4, 1.4, 1.4), g)
				var amber := D.flat(Color(0.95, 0.65, 0.2), g + 0.2)
				for x in [-0.035, 0.035]:
					D.cyl(n, 0.028, 0.006, Vector3(x, 0.01, 0), amber, 8)
				D.box(n, Vector3(0.02, 0.006, 0.006), Vector3(0, 0.012, 0), wire)
				for x in [-0.065, 0.065]:
					D.box(n, Vector3(0.006, 0.006, 0.09), Vector3(x, 0.01, -0.045), wire)
			else:
				# A gold wedding band lying flat, so the item screen sees it as a round band with its
				# hole. Flat golds, not the gold texture: with the glow, the texture washed out to white.
				var small := item == "ring_ada"
				var r := 0.018 if small else 0.022
				var t := 0.0035 if small else 0.0045   # the band's thickness
				var h := 0.006 if small else 0.008     # and its width
				var band := MeshInstance3D.new()
				band.mesh = _ring_band(r, r - t, h)
				band.position = Vector3(0, h / 2, 0)
				n.add_child(band)
				band.set_surface_override_material(0, D.flat(Color(0.92, 0.72, 0.28), g))   # top and bottom, catching the light
				band.set_surface_override_material(1, D.flat(Color(0.80, 0.58, 0.18), g))   # the outside
				band.set_surface_override_material(2, D.flat(Color(0.50, 0.34, 0.10), g * 0.5))   # the inside, in shadow
				# The engraving, scratched on the inside (the secret is read from underneath)
				for i in 3:
					var a := PI * 0.4 + i * 0.32
					D.box(n, Vector3(0.0015, h * 0.5, 0.0045), Vector3(cos(a), 0, sin(a)) * (r - t - 0.0002) + Vector3(0, h / 2, 0),
						D.flat(Color(0.16, 0.09, 0.02)), Vector3(0, -a, 0))
		"book":
			if item == "bellringer_note":
				D.box(n, Vector3(0.1, 0.012, 0.1), Vector3(0, 0.006, 0), D.mat("note", Vector2(0.1, 0.1), Color(0.9, 0.85, 0.7), g), Vector3(0, 0.4, 0))
				return
			# A small hymnal, its spine cracked
			D.box(n, Vector3(0.11, 0.03, 0.16), Vector3(0, 0.015, 0), D.flat(Color(0.30, 0.08, 0.07), g))
			D.box(n, Vector3(0.1, 0.022, 0.006), Vector3(0, 0.015, 0.08), D.mat("paper", Vector2(1, 1), Color.WHITE, g))
			D.box(n, Vector3(0.04, 0.002, 0.03), Vector3(0, 0.031, -0.02), D.mat("gold", Vector2(1, 1), Color.WHITE, g))
		_:
			D.box(n, Vector3(0.16, 0.12, 0.16), Vector3(0, 0.06, 0), D.flat(Color(0.92, 0.92, 0.88), g))


# ---------------------------------------------------------------- rooms

func _build_foyer() -> void:
	var foyer := _room_shell("Foyer", FOYER, 12.0, 10.0, "floor_foyer", "wall_foyer", "ceil_plaster", "pendant", {}, Regions.DECAY["Foyer"])
	for x in [-3.0, 3.0]:
		_solid(foyer, Vector3(0.6, WALL_H, 0.6), Vector3(x, WALL_H / 2, -1.0))
		P.column(foyer, Vector3(x, WALL_H / 2, -1.0), Vector3(0.6, WALL_H, 0.6), "marble")
	# A worn rug between the pillars
	_floor_decal(foyer, Vector2(4.4, 3.0), Vector3(0, 0, 1.6), "rug")
	var desk := Vector3.ZERO   # the reception desk's centre
	match _variant("Foyer", ["meeting", "pushed", "rows"]):
		"meeting":
			# Meeting table with chairs pushed back in a hurry
			_table(foyer, Vector3(0, 0, -2.6), Vector3(3.2, 0.9, 1.1), "wood_dark")
			_chair(foyer, Vector3(-1.2, 0, -1.6), PI + 0.5)
			_chair(foyer, Vector3(1.4, 0, -3.7), -0.3)
			_chair(foyer, Vector3(2.2, 0, -1.2), PI)
			P.papers(foyer, Vector3(-0.8, 0.9, -2.7), 0.3)
			P.mug(foyer, Vector3(-1.3, 0.9, -2.3))
			# Reception desk by the entrance
			desk = Vector3(-4.2, 0.5, 3.0)
			_mark("foyer_desk", FOYER + Vector3(-4.2, 1.05, 3.0), [])
			_mark("foyer_table", FOYER + Vector3(0.8, 0.93, -2.6), [])
			_mark("foyer_floor", FOYER + Vector3(4.6, 0.06, 1.5), [])
		"pushed":
			# The table moved back against the east wall to clear the floor, two chests by the hallway
			_table(foyer, Vector3(4.9, 0, 0.0), Vector3(1.1, 0.9, 3.2), "wood_dark")
			_chair(foyer, Vector3(3.8, 0, -1.2), PI / 2)
			_chair(foyer, Vector3(-1.5, 0, -3.4), 0.6)
			_chair(foyer, Vector3(1.8, 0, 1.4), 2.4)
			desk = Vector3(4.0, 0.5, 3.6)
			for c in [Vector3(-4.6, 0.3, -4.2), Vector3(-3.9, 0.3, -4.4)]:
				_solid(foyer, Vector3(0.6, 0.6, 0.6), c)
				P.cabinet(foyer, c, Vector3(0.6, 0.6, 0.6), Vector3(0, 0, 1))
			_mark("foyer_desk", FOYER + Vector3(4.0, 1.05, 3.6), [])
			_mark("foyer_table", FOYER + Vector3(4.9, 0.93, 0.6), [])
			_mark("foyer_floor", FOYER + Vector3(-4.6, 0.66, -4.2), [])
		"rows":
			# Folding chairs in rows facing the sigil: a meeting that never started
			for row in 3:
				for i in 4:
					var x := -1.8 + i * 1.0
					_chair(foyer, Vector3(x, 0, -2.6 + row * 1.3), 0.0, "steel")
			_table(foyer, Vector3(3.0, 0, 0.8), Vector3(1.6, 0.9, 0.8), "cloth")
			P.papers(foyer, Vector3(2.6, 0.9, 0.7), 0.1, "newspapers")
			desk = Vector3(-4.2, 0.5, 3.6)
			_mark("foyer_desk", FOYER + Vector3(-4.2, 1.05, 3.6), [])
			_mark("foyer_table", FOYER + Vector3(3.3, 0.93, 0.8), [])
			_mark("foyer_floor", FOYER + Vector3(5.0, 0.06, -2.0), [])
	# The reception desk, its ledger and its bell
	_solid(foyer, Vector3(2.0, 1.0, 0.7), desk)
	P.desk(foyer, desk - Vector3(0, 0.5, 0), Vector3(2.0, 1.0, 0.7), "wood", Vector3(0, 0, -1))
	P.book_open(foyer, desk + Vector3(-0.55, 0.5, 0), 0.2)
	D.cyl(foyer, 0.05, 0.05, desk + Vector3(0.6, 0.525, 0.1), D.mat("brass"), 6, 0.02)
	# The sigil on the north wall, and the founder's motto under it
	P.sigil(foyer, Vector3(-3.0, 2.6, -4.9), 0.7, Vector3(0, 0, 1))
	P.W.plate(foyer, Vector3(-3.0, 1.58, -4.94), Vector3(0, 0, 1), ["THE QUIET HOUR", "IS KEPT HERE"], 0.03)
	# Wall lights either side of the hallway door, pictures on the other walls
	for x in [2.4, 4.6]:
		P.sconce(foyer, Vector3(x, 2.1, -4.97), Vector3(0, 0, 1))
	P.picture(foyer, Vector3(-1.5, 2.3, 4.94), Vector2(1.0, 0.7), "painting_c", Vector3(0, 0, -1))
	P.picture(foyer, Vector3(5.94, 2.3, -2.5), Vector2(0.6, 0.8), "painting_a", Vector3(-1, 0, 0))
	P.clock(foyer, Vector3(-5.97, 2.9, 1.5), Vector3(1, 0, 0))
	if GameState.last_edition == "":
		_front_door(foyer)

	# One warm key over the pillars, and the rest turned down so it has something to be warmer than
	_light(foyer, Vector3(0, 3.3, -1.5), Color(1.0, 0.76, 0.46), 1.8, 9.0, true).set_meta("key", true)
	_light(foyer, Vector3(-4.0, 2.5, 3.5), Color(0.6, 0.7, 1.0), 0.6, 6.0)
	_light(foyer, Vector3(2.5, 2.8, 3.0), Color(1.0, 0.8, 0.55), 0.7, 6.5)

	# Coming in: from the east wall at about head height, across the rug, the way someone
	# already in the room would look up at you. The front door you came through and the
	# Welcome Hall's door are both in the frame, with nothing between the camera and you.
	var cam_south := _camera(foyer, Vector3(5.6, 1.55, -0.2), Vector3(-2.5, 1.15, 1.9), 58.0)
	var cam_north := _camera(foyer, Vector3(-5.4, 3.4, 4.6), Vector3(1.5, 0.8, -2.5))
	_zone(foyer, "Foyer", Vector3(-6, -1, 0.5), Vector3(6, 4, 5), cam_south, true)
	_zone(foyer, "Foyer", Vector3(-6, -1, -5), Vector3(6, 4, 0.5), cam_north)
	_bounds["Foyer"] = AABB(FOYER + Vector3(-6, -1, -5), Vector3(12, 5, 10))

	_ldoor(foyer, "Foyer", Vector3(3.5, 0, -4.94), "foyer_hall", "a")
	_ldoor(foyer, "Foyer", Vector3(-5.94, 0, -2.5), "foyer_welcome", "a")


func _build_hallway() -> void:
	var hall := _room_shell("EastHallway", HALL, 4.0, 16.0, "floor_hall", "wall_hall", "ceil_plaster", "pendant", {}, Regions.DECAY["East Hallway"])
	_floor_decal(hall, Vector2(1.4, 14.0), Vector3(0, 0, 0), "runner")
	match _variant("East Hallway", ["benches", "toppled"]):
		"benches":
			for b in [Vector3(-1.6, 0.25, 2.0), Vector3(1.6, 0.25, -3.5)]:
				_solid(hall, Vector3(0.6, 0.5, 2.4), b)
				P.bench(hall, b - Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 2.4), "wood_dark")
			# Members' portraits in a row on the east wall
			for i in 3:
				P.picture(hall, Vector3(1.96, 1.8, 3.0 + i * 0.62), Vector2(0.36, 0.5), ["painting_a", "painting_b", "painting_a"][i], Vector3(-1, 0, 0))
			_mark("hall_bench_n", HALL + Vector3(1.55, 0.53, -3.5), [])
			_mark("hall_bench_s", HALL + Vector3(-1.55, 0.53, 2.6), [])
			_spots["East Hallway"] = [[HALL + Vector3(0.6, 0.05, -5.8), 0.0], [HALL + Vector3(-1.3, 0.05, -1.0), PI / 2], [HALL + Vector3(1.2, 0.05, -1.8), -PI / 2]]
		"toppled":
			# A wardrobe has gone over across half the hall; squeeze past on the east side
			var w := Vector3(-0.85, 0.45, -0.4)
			_solid(hall, Vector3(2.3, 0.9, 0.6), w)
			P.fallen_wardrobe(hall, w, Vector3(2.3, 0.9, 0.6))
			for b in [[Vector3(1.6, 0.25, 3.2), 2.4], [Vector3(-1.6, 0.25, -4.6), 2.0]]:
				var size := Vector3(0.6, 0.5, b[1])
				_solid(hall, size, b[0])
				P.bench(hall, (b[0] as Vector3) - Vector3(0, 0.25, 0), size, "wood_dark")
			# The portraits it knocked off the wall: one has slid down against its side, one leans on the
			# wall under its nail, one went down on its face, and the glass is where it landed
			P.leaning_picture(hall, Vector3(-1.28, 0, 0.13), Vector2(0.36, 0.5), "painting_b", Vector3(0.12, 0, 1), 0.20, 0.09)
			P.leaning_picture(hall, Vector3(-1.79, 0, 1.12), Vector2(0.36, 0.5), "painting_a", Vector3(1, 0, 0.10), 0.26, -0.13)
			P.fallen_picture(hall, Vector3(-0.98, 0, 0.82), Vector2(0.36, 0.5), 0.62)
			_mark("hall_bench_n", HALL + Vector3(-1.55, 0.53, -4.6), [])
			_mark("hall_bench_s", HALL + Vector3(1.55, 0.53, 3.6), [])
			_spots["East Hallway"] = [[HALL + Vector3(0.6, 0.05, -5.8), 0.0], [HALL + Vector3(1.2, 0.05, -2.2), -PI / 2], [HALL + Vector3(-1.0, 0.05, 2.6), PI / 2]]
	for z in [-6.0, -4.5, -1.0, 1.5]:
		P.sconce(hall, Vector3(-1.97, 2.0, z), Vector3(1, 0, 0))

	_light(hall, Vector3(0, 3.3, 4.0), Color(1.0, 0.78, 0.5), 1.8, 7.5).set_meta("key", true)
	_light(hall, Vector3(0, 3.3, -4.5), Color(0.9, 0.95, 1.0), 1.1, 7.0, true)

	# The long way down: from the floor at the far end, so the hall looks as long as it feels
	# and the dormitory door is a dark gap on the way.
	var cam_south := _camera(hall, Vector3(1.25, 0.85, -7.4), Vector3(-0.3, 1.5, 4.0), 46.0)
	var cam_north := _camera(hall, Vector3(-1.6, 3.2, 7.6), Vector3(0.2, 0.8, -4.0), 50.0)
	_zone(hall, "East Hallway", Vector3(-2, -1, 0), Vector3(2, 4, 8), cam_south, true)
	_zone(hall, "East Hallway", Vector3(-2, -1, -8), Vector3(2, 4, 0), cam_north)
	_bounds["East Hallway"] = AABB(HALL + Vector3(-2, -1, -8), Vector3(4, 5, 16))

	_ldoor(hall, "East Hallway", Vector3(0, 0, 7.94), "foyer_hall", "b")
	_ldoor(hall, "East Hallway", Vector3(-1.94, 0, 5.2), "hall_dorm", "a")
	_ldoor(hall, "East Hallway", Vector3(0, 0, -7.94), "hall_records", "a", {
		"key": "key_east",
		"flag": "door_records_open",
		"label": "the Records Room door",
		"text": "Locked. Someone has scratched two letters into the wood: P.M.",
	})


func _build_records_room() -> void:
	var room := _room_shell("RecordsRoom", RECORDS, 6.0, 6.0, "floor_records", "wall_records", "ceil_plaster", "pendant", {}, Regions.DECAY["Records Room"])
	# The desk and typewriter sit on one side, the filing shelves on the other. Which side is
	# tonight's layout; side is -1 for the desk on the west.
	var side := -1.0 if _variant("Records Room", ["west_desk", "east_desk"]) == "west_desk" else 1.0
	var desk := Vector3(1.6 * side, 0, -2.2)
	_table(room, desk, Vector3(1.6, 0.8, 0.8), "wood")
	_chair(room, desk + Vector3(0, 0, 0.8), 0.2 * -side)
	P.typewriter(room, desk + Vector3(0, 0.8, 0), Vector3(0, 0, 1))
	P.papers(room, desk + Vector3(0.55 * side, 0.8, -0.05), 0.4)
	# A green-shaded desk lamp
	var lamp := desk + Vector3(0.6 * side, 0.8, -0.28)
	D.cyl(room, 0.08, 0.03, lamp + Vector3(0, 0.015, 0), D.mat("brass"), 6)
	D.cyl(room, 0.012, 0.3, lamp + Vector3(0, 0.18, 0), D.mat("brass"), 4)
	D.cyl(room, 0.1, 0.08, lamp + Vector3(0, 0.35, 0), D.flat(Color(0.12, 0.40, 0.22), 0.6), 6, 0.05)
	# Filing shelves and a cot
	var shelf := Vector3(-2.7 * side, 1.1, -1.5)
	_solid(room, Vector3(0.5, 2.2, 2.2), shelf)
	P.shelves(room, shelf, Vector3(0.5, 2.2, 2.2), Vector3(side, 0, 0), "ledgers")
	_bed(room, Vector3(2.4, 0, 1.6), "cot")
	P.sign(room, Vector3(2.05, 1.95, 2.97), "poster", 0.6, Vector3(0, 0, -1))
	P.clock(room, Vector3(0, 3.0, -2.97), Vector3(0, 0, 1))
	_mark("records_desk", RECORDS + desk + Vector3(0.6 * -side, 0.83, 0.1), [LOCK_RECORDS])
	_mark("records_cot", RECORDS + Vector3(2.4, 0.43, 1.4), [LOCK_RECORDS])

	_light(room, Vector3(1.4 * side, 2.0, -1.6), Color(1.0, 0.76, 0.45), 1.8, 7.0).set_meta("key", true)
	_light(room, Vector3(1.5, 3.2, 1.5), Color(1.0, 0.85, 0.65), 0.4, 6.0)

	var cam_a := _camera(room, Vector3(2.6, 3.2, 2.6), Vector3(-1.2, 0.6, -1.6), 60.0)
	# Coming in: from the desk, over the typewriter and its lamp, at the door you'll shut behind
	# you. The one room that is glad to see you.
	var cam_b := _camera(room, Vector3(2.6 * side, 1.75, -2.8), Vector3(-0.7 * side, 0.95, 1.8), 62.0)
	_zone(room, "Records Room", Vector3(-3, -1, -3), Vector3(3, 4, 0), cam_a)
	_zone(room, "Records Room", Vector3(-3, -1, 0), Vector3(3, 4, 3), cam_b, true)
	_bounds["Records Room"] = AABB(RECORDS + Vector3(-3, -1, -3), Vector3(6, 5, 6))

	_ldoor(room, "Records Room", Vector3(0, 0, 2.94), "hall_records", "b")
	_door(room, Vector3(-2.94, 0, 1.0), STAIRS + Vector3(0, 0.05, 2.8), 0.0, "Basement Stairs")
	_add_interactable(
		func() -> Vector3: return RECORDS + desk + Vector3(0, 0, 0.5),
		1.3,
		func() -> String: return "Use typewriter",
		_save_prompt).map = "save"
	# The item box against the north wall, between the desk and the shelves
	add_item_box(room, Vector3(-0.3 * side, 0, -2.68), Vector3(0, 0, 1))
	# A chain across the filing shelves and a three-digit brass padlock
	var face := -2.43 * side
	for i in 12:
		D.box(room, Vector3(0.03, 0.05, 0.12), Vector3(face, 1.0 + (i % 2) * 0.01, -2.45 + i * 0.17), D.mat("steel"), Vector3(0.5 * (1 - 2 * (i % 2)), 0, 0))
	D.box(room, Vector3(0.06, 0.13, 0.11), Vector3(face + 0.02 * side, 0.94, -1.5), D.mat("brass"))
	D.box(room, Vector3(0.02, 0.04, 0.09), Vector3(face + 0.05 * side, 0.92, -1.5), D.flat(Color(0.15, 0.12, 0.08)))
	_add_interactable(
		func() -> Vector3: return RECORDS + Vector3(-2.0 * side, 0, -1.5),
		1.2,
		_cabinet_prompt,
		_cabinet_action)


## The benefactors' entrance. The wealthy members come in here, not through the foyer.
func _build_welcome_hall() -> void:
	var room := _room_shell("WelcomeHall", WELCOME, 10.0, 12.0, "floor_welcome", "wall_welcome", "ceil_plaster", "pendant", {}, Regions.DECAY["Welcome Hall"])
	# Red runner to the chapel doors, gold-edged
	D.box(room, Vector3(2.0, 0.02, 11.6), Vector3(0, 0.01, 0), D.mat("velvet"))
	for x in [-1.05, 1.05]:
		D.box(room, Vector3(0.08, 0.025, 11.6), Vector3(x, 0.012, 0), D.mat("gold", Vector2(1, 1), Color.WHITE, 0.3))
	# Leather armchairs around a low table, and a check-in lectern
	var seats := Vector3(-3.0, 0, -0.5)
	var lectern := Vector3(3.0, 0, 3.5)
	match _variant("Welcome Hall", ["lounge", "reception"]):
		"lounge":
			_mark("welcome_floor", WELCOME + Vector3(3.8, 0.06, -4.6), [])
			_spots["Welcome Hall"] = [[WELCOME + Vector3(0.0, 0.05, -3.4), PI], [WELCOME + Vector3(-3.6, 0.05, -2.8), PI / 2]]
		"reception":
			# The seats moved across the hall; the lectern stands by the chapel doors
			seats = Vector3(3.0, 0, -1.6)
			lectern = Vector3(-3.4, 0, -4.4)
			for c in [Vector3(-3.8, 0.9, 3.2), Vector3(-3.8, 0.9, 4.2)]:
				_solid(room, Vector3(0.5, 1.8, 0.6), c)   # a coat check
				P.cabinet(room, c, Vector3(0.5, 1.8, 0.6), Vector3(1, 0, 0))
			_mark("welcome_floor", WELCOME + Vector3(-3.0, 0.06, 4.9), [])
			_spots["Welcome Hall"] = [[WELCOME + Vector3(0.0, 0.05, -3.4), PI], [WELCOME + Vector3(3.6, 0.05, -3.4), -PI / 2]]
	for c in [Vector3(0, 0, 1.1), Vector3(0, 0, -1.1), Vector3(1.1 * -signf(seats.x), 0, 0)]:
		_solid(room, Vector3(0.9, 0.9, 0.9), seats + c + Vector3(0, 0.45, 0))
		P.armchair(room, seats + c + Vector3(0, 0.45, 0), -c.normalized(), "leather")
	_table(room, seats, Vector3(0.9, 0.4, 1.4), "wood_dark")
	D.box(room, Vector3(0.5, 0.06, 0.7), seats + Vector3(-0.1, 0.43, 0.1), D.mat("newspapers", Vector2(0.5, 0.7)), Vector3(0, 0.3, 0))
	_mark("welcome_table", WELCOME + seats + Vector3(0, 0.43, 0), [])
	_mark("welcome_lectern", WELCOME + lectern + Vector3(0, 1.13, 0), [])
	# The donor wall: a framed slab of dark marble on the west wall, the Circle's name across the
	# top, five brass plaques with tonight's givers on them (the five the puzzle presses, puzzles.gd).
	# Few and big, so the names can be read from the room's cameras.
	var board := Vector3(-4.96, 2.5, -1.4)
	D.box(room, Vector3(0.05, 2.5, 3.3), board, D.mat("marble", Vector2(2, 2), Color(0.30, 0.33, 0.32)))
	for s: float in [-1.0, 1.0]:
		D.box(room, Vector3(0.09, 0.1, 3.5), board + Vector3(0.02, s * 1.29, 0), D.mat("wood_dark"))
		D.box(room, Vector3(0.09, 2.68, 0.1), board + Vector3(0.02, 0, s * 1.7), D.mat("wood_dark"))
	# The names are on it in puzzles.gd, which draws tonight's five
	# The founder's portrait over the chapel doors, lit from below by two wall lights
	P.picture(room, Vector3(0, 3.45, -5.93), Vector2(0.7, 0.85), "portrait", Vector3(0, 0, 1))
	for x in [-1.3, 1.3]:
		P.sconce(room, Vector3(x, 2.2, -5.97), Vector3(0, 0, 1))
	P.picture(room, Vector3(4.94, 2.4, -2.0), Vector2(1.1, 0.8), "painting_c", Vector3(-1, 0, 0))
	# Brass posts and a velvet rope
	for x in [-1.6, 1.6]:
		_stanchion(room, Vector3(x, 0, -4.2))
	_rope(room, Vector3(-1.6, 0.9, -4.2), Vector3(1.6, 0.9, -4.2))
	# The check-in lectern and its guest book
	_solid(room, Vector3(0.7, 1.1, 0.5), lectern + Vector3(0, 0.55, 0))
	D.box(room, Vector3(0.7, 0.08, 0.5), lectern + Vector3(0, 0.04, 0), D.mat("wood_dark"))
	D.box(room, Vector3(0.36, 0.9, 0.3), lectern + Vector3(0, 0.53, 0), D.mat("wood_dark"))
	D.box(room, Vector3(0.7, 0.06, 0.5), lectern + Vector3(0, 1.05, 0), D.mat("wood"), Vector3(-0.2, 0, 0))
	D.box(room, Vector3(0.7, 0.04, 0.04), lectern + Vector3(0, 1.0, 0.25), D.mat("wood"))

	_light(room, Vector3(0, 3.6, 0), Color(1.0, 0.8, 0.48), 2.9, 11.5).set_meta("key", true)
	_light(room, Vector3(-4.0, 2.2, -2.0), Color(1.0, 0.75, 0.45), 1.0, 6.0, true)

	# Coming in: from the floor in the far corner, along the carpet. The door you came by and
	# the chapel's doors are both in the frame, and the room is bigger than you are.
	var cam_a := _camera(room, Vector3(-2.9, 1.0, 5.5), Vector3(3.0, 1.4, -2.5), 57.0)
	var cam_b := _camera(room, Vector3(-4.4, 3.5, -5.4), Vector3(1.0, 0.6, 2.5))
	_zone(room, "Welcome Hall", Vector3(-5, -1, -1), Vector3(5, 4, 6), cam_a, true)
	_zone(room, "Welcome Hall", Vector3(-5, -1, -6), Vector3(5, 4, -1), cam_b)
	_bounds["Welcome Hall"] = AABB(WELCOME + Vector3(-5, -1, -6), Vector3(10, 5, 12))

	_ldoor(room, "Welcome Hall", Vector3(4.94, 0, 2.0), "foyer_welcome", "b")
	_ldoor(room, "Welcome Hall", Vector3(0, 0, -5.94), "welcome_chapel", "a")
	# The benefactors' entrance, at the end of the runner: out to the grounds, on the Vespers key
	_ldoor(room, "Welcome Hall", Vector3(0, 0, 5.94), "welcome_grounds", "a", GameState.HourKeys.lock_for("key_vespers", "vespers_grounds"))


## Where the Quiet Hour is held. The front pews are roped off for the benefactors.
func _build_chapel() -> void:
	var room := _room_shell("Chapel", CHAPEL, 10.0, 16.0, "floor_chapel", "wall_chapel", "ceil_stone", "pendant", {}, Regions.DECAY["Chapel"])
	match _variant("Chapel", ["aisle", "center", "circle"]):
		"aisle":
			# Pews either side of the aisle; the first two rows are padded velvet
			for i in 6:
				var z := -2.5 + i * 1.6
				for x in [-2.6, 2.6]:
					_solid(room, Vector3(3.2, 0.5, 0.5), Vector3(x, 0.25, z))
					P.pew(room, Vector3(x, 0, z), 3.2, "velvet" if i < 2 else "wood_dark")
			_rope(room, Vector3(-4.2, 0.9, -0.6), Vector3(-1.0, 0.9, -0.6))
			_rope(room, Vector3(1.0, 0.9, -0.6), Vector3(4.2, 0.9, -0.6))
			for x in [-1.0, 1.0]:
				_stanchion(room, Vector3(x, 0, -0.6))
			_mark("chapel_pew", CHAPEL + Vector3(-3.2, 0.53, 2.3), [])
			_spots["Chapel"] = [[CHAPEL + Vector3(0.0, 0.05, -5.0), 0.0], [CHAPEL + Vector3(-0.6, 0.05, -1.4), 0.0]]
		"center":
			# One block of pews down the middle, aisles along the walls
			for i in 5:
				var z := -1.5 + i * 1.6
				_solid(room, Vector3(4.4, 0.5, 0.5), Vector3(0, 0.25, z))
				P.pew(room, Vector3(0, 0, z), 4.4, "velvet" if i < 2 else "wood_dark")
			_rope(room, Vector3(-2.4, 0.9, -2.4), Vector3(2.4, 0.9, -2.4))
			for x in [-2.4, 2.4]:
				_stanchion(room, Vector3(x, 0, -2.4))
			_mark("chapel_pew", CHAPEL + Vector3(1.2, 0.53, 1.7), [])
			_spots["Chapel"] = [[CHAPEL + Vector3(0.0, 0.05, -5.0), 0.0], [CHAPEL + Vector3(3.8, 0.05, -1.2), 0.0]]
		"circle":
			# The pews are stacked against the walls. Chairs in a ring in front of the altar.
			for z in [-2.6, 1.4, 5.4]:
				_solid(room, Vector3(0.5, 0.5, 3.2), Vector3(-4.4, 0.25, z))
				_solid(room, Vector3(0.5, 0.5, 3.2), Vector3(-4.4, 0.75, z + 0.4))
				P.bench(room, Vector3(-4.4, 0, z), Vector3(0.48, 0.5, 3.2), "wood_dark")
				P.bench(room, Vector3(-4.4, 0.5, z + 0.4), Vector3(0.48, 0.5, 3.2), "wood_dark")
			for z in [1.4, 5.4]:
				_solid(room, Vector3(0.5, 0.5, 3.2), Vector3(4.4, 0.25, z))
				P.bench(room, Vector3(4.4, 0, z), Vector3(0.48, 0.5, 3.2), "wood_dark")
			for i in 8:
				var a := TAU * i / 8.0
				_chair(room, Vector3(sin(a) * 2.2, 0, -2.0 + cos(a) * 2.2), a + PI, "velvet" if i % 2 == 0 else "wood")
			_mark("chapel_pew", CHAPEL + Vector3(-4.4, 1.03, 1.8), [])
			_spots["Chapel"] = [[CHAPEL + Vector3(0.0, 0.05, -2.0), 0.0], [CHAPEL + Vector3(-0.6, 0.05, -5.0), 0.0]]
	# Altar, its candles, and the sigil
	_solid(room, Vector3(3.0, 1.0, 1.0), Vector3(0, 0.5, -6.3))
	P.altar(room, Vector3(0, 0.5, -6.3), Vector3(3.0, 1.0, 1.0))
	for x in [-1.1, -0.4, 0.4, 1.1]:
		P.candle(room, Vector3(x, 1.0, -6.45), 0.3)
	for x in [-2.1, 2.1]:
		P.candelabra(room, Vector3(x, 0, -6.9))
	P.sigil(room, Vector3(0, 2.7, -7.82), 1.25, Vector3(0, 0, 1))
	# Speakers high on the walls: the founder's voice during the Quiet Hour
	for z in [-5.0, 0.0, 5.0]:
		for x in [-4.8, 4.8]:
			P.speaker(room, Vector3(x, 3.3, z), Vector3(-signf(x), 0, 0))
	# The altar's candles are the key, and now reach the first pews. The nave has enough of its
	# own light to read the room by, and the doors a little, so you can see where you came in.
	_light(room, Vector3(0, 1.7, -6.0), Color(1.0, 0.62, 0.32), 2.1, 9.0, true).set_meta("key", true)
	_light(room, Vector3(0, 3.6, 2.0), Color(0.85, 0.5, 0.42), 1.0, 10.0)
	_light(room, Vector3(0, 3.0, 6.6), Color(1.0, 0.8, 0.6), 0.55, 5.5)

	# Coming in: from behind the altar, over its candles, at whoever has just come through the
	# doors at the far end. You are small in it, and you walk toward it.
	var cam_a := _camera(room, Vector3(0.7, 2.25, -7.35), Vector3(-0.1, 0.9, 5.0), 56.0)
	var cam_b := _camera(room, Vector3(-4.4, 3.6, -7.6), Vector3(1.0, 0.6, 3.0), 55.0)
	_zone(room, "Chapel", Vector3(-5, -1, -1), Vector3(5, 4, 8), cam_a, true)
	_zone(room, "Chapel", Vector3(-5, -1, -8), Vector3(5, 4, -1), cam_b)
	_bounds["Chapel"] = AABB(CHAPEL + Vector3(-5, -1, -8), Vector3(10, 5, 16))

	_ldoor(room, "Chapel", Vector3(0, 0, 7.94), "welcome_chapel", "b")
	_ldoor(room, "Chapel", Vector3(4.94, 0, -4.0), "chapel_infirmary", "a", INFIRMARY_LOCK)
	_mark("chapel_altar", CHAPEL + Vector3(0.9, 1.03, -6.2), [])


## Where the tonic is made and given.
func _build_infirmary() -> void:
	var room := _room_shell("Infirmary", INFIRMARY, 8.0, 8.0, "floor_infirmary", "wall_infirmary", "ceil_plaster", "fluoro", {}, Regions.DECAY["Infirmary"])
	var beds := [-2.6, -0.4, 1.8]
	var bench := Vector3(0, 0, 0.6)    # the bottling table
	var crates := Vector3(2.5, 0, 3.1)
	match _variant("Infirmary", ["ward", "bottling"]):
		"ward":
			_spots["Infirmary"] = [[INFIRMARY + Vector3(0.0, 0.05, -0.4), 0.0], [INFIRMARY + Vector3(-1.5, 0.05, -1.6), PI]]
		"bottling":
			# Production has taken over: two beds left, the table against the north wall
			beds = [-2.6, 2.6]
			bench = Vector3(0, 0, -2.6)
			crates = Vector3(1.0, 0, 3.1)
			_table(room, Vector3(2.9, 0, -0.6), Vector3(0.8, 0.9, 1.4), "steel")
			for i in 4:
				P.bottle(room, Vector3(2.75 + (i % 2) * 0.22, 0.9, -1.1 + i * 0.18), false)
			_spots["Infirmary"] = [[INFIRMARY + Vector3(0.0, 0.05, -1.4), 0.0], [INFIRMARY + Vector3(-2.2, 0.05, 1.2), PI]]
	# Beds along the north wall, each with its drip stand
	for x in beds:
		_bed(room, Vector3(x, 0, -2.8), "hospital")
		P.drip(room, Vector3(x + 0.7 * (1.0 if x < 2.0 else -1.0), 0, -2.0))
	# The bottling table: rows of green tonic
	_table(room, bench, Vector3(2.6, 0.9, 1.0), "steel")
	for i in 10:
		P.bottle(room, bench + Vector3(-1.1 + i * 0.24, 0.9, -0.15 + (i % 2) * 0.25))
	D.box(room, Vector3(0.4, 0.3, 0.3), bench + Vector3(-1.0, 0.18 + 0.03, 0), D.mat("crate_tonic", Vector2(0.4, 0.3)))
	# Crates stacked by the wall
	for c in [Vector3(0.3, 0.3, -0.1), Vector3(-0.5, 0.3, 0.1), Vector3(0.0, 0.9, 0.0)]:
		_solid(room, Vector3(0.7, 0.6, 0.6), crates + c)
		P.crate(room, crates + c, Vector3(0.7, 0.6, 0.6), "tonic")
	P.sign(room, Vector3(0.2, 2.3, 3.97), "poster", 0.7, Vector3(0, 0, -1))
	P.clock(room, Vector3(0.7, 3.1, -3.97), Vector3(0, 0, 1))
	_mark("infirmary_table", INFIRMARY + bench + Vector3(0.9, 0.93, 0.0), [LOCK_INFIRMARY])
	_mark("infirmary_bed", INFIRMARY + Vector3(beds[0], 0.63, -2.8), [LOCK_INFIRMARY])
	_mark("infirmary_crates", INFIRMARY + crates + Vector3(0, 1.23, 0), [LOCK_INFIRMARY])
	_light(room, Vector3(0, 3.3, 0), Color(0.8, 1.0, 0.85), 1.2, 8.0, true)
	_light(room, bench + Vector3(0, 1.4, 0), Color(0.35, 1.0, 0.45), 0.6, 3.0)

	var cam_a := _camera(room, Vector3(3.6, 3.4, 3.6), Vector3(-1.2, 0.5, -1.2), 62.0)
	var cam_b := _camera(room, Vector3(-3.6, 3.4, -3.6), Vector3(1.2, 0.5, 1.4), 62.0)
	_zone(room, "Infirmary", Vector3(-4, -1, 0), Vector3(4, 4, 4), cam_b)
	_zone(room, "Infirmary", Vector3(-4, -1, -4), Vector3(4, 4, 0), cam_a)
	_bounds["Infirmary"] = AABB(INFIRMARY + Vector3(-4, -1, -4), Vector3(8, 5, 8))

	_ldoor(room, "Infirmary", Vector3(-3.94, 0, 0), "chapel_infirmary", "b", INFIRMARY_LOCK)
	_ldoor(room, "Infirmary", Vector3(3.94, 0, 1.6), "infirmary_dorm", "a", INFIRMARY_LOCK)
	# The freight lift the tonic crates go down in
	_door(room, Vector3(-1.5, 0, 3.94), LAB_HALL + Vector3(0, 0.05, 8.9), 0.0, "Lab Corridor", LIFT_DOWN)


## The members' bunks. Most of them are asleep. Most of them.
func _build_dormitory() -> void:
	var room := _room_shell("Dormitory", DORM, 12.0, 8.0, "floor_dorm", "wall_dorm", "ceil_plaster", "pendant", {}, Regions.DECAY["Dormitory"])
	match _variant("Dormitory", ["rows", "crowded"]):
		"rows":
			for x in [-4.0, -1.8, 0.4, 2.6]:
				for z in [-2.6, 0.6]:
					_bed(room, Vector3(x, 0, z), "iron", true)
			# Lockers along the south wall
			for i in 6:
				var c := Vector3(-5.0 + i * 0.65, 0.95, 3.7)
				_solid(room, Vector3(0.6, 1.9, 0.5), c)
				P.locker(room, c, Vector3(0.6, 1.9, 0.5), Vector3(0, 0, -1))
			_mark("dorm_locker", DORM + Vector3(-1.2, 0.06, 3.1), [])
			_mark("dorm_bunk", DORM + Vector3(2.6, 1.56, -2.6), [])
			_spots["Dormitory"] = [[DORM + Vector3(-1.8, 0.05, -2.6), 0.0], [DORM + Vector3(0.4, 0.05, 0.6), 0.0], [DORM + Vector3(-4.0, 0.05, 0.6), 0.0], [DORM + Vector3(2.6, 0.05, 0.6), 0.0]]
		"crowded":
			# More beds than room: bunks along the north wall, singles squeezed in front
			for x in [-3.6, -1.4, 0.8, 3.0]:
				_bed(room, Vector3(x, 0, -2.6), "iron", true)
			for x in [-1.4, 0.8]:
				_bed(room, Vector3(x, 0, 1.0), "iron")
			# Lockers along the east wall
			for i in 4:
				var c := Vector3(5.7, 0.95, -0.6 + i * 0.65)
				_solid(room, Vector3(0.5, 1.9, 0.6), c)
				P.locker(room, c, Vector3(0.5, 1.9, 0.6), Vector3(-1, 0, 0))
			_mark("dorm_locker", DORM + Vector3(5.0, 0.06, 2.6), [])
			_mark("dorm_bunk", DORM + Vector3(-1.4, 1.56, -2.6), [])
			_spots["Dormitory"] = [[DORM + Vector3(-1.4, 0.05, -2.6), 0.0], [DORM + Vector3(0.8, 0.05, 1.0), 0.0], [DORM + Vector3(-3.6, 0.05, -2.6), 0.0], [DORM + Vector3(3.0, 0.05, -2.6), 0.0]]
	P.sign(room, Vector3(-5.97, 2.1, 1.6), "poster", 0.7, Vector3(1, 0, 0))
	P.sigil(room, Vector3(0.0, 3.0, -3.83), 0.4, Vector3(0, 0, 1))
	_light(room, Vector3(0, 3.0, -1.0), Color(1.0, 0.85, 0.6), 0.9, 7.0, true)

	var cam_a := _camera(room, Vector3(5.6, 3.4, 3.6), Vector3(-2.0, 0.4, -1.0), 60.0)
	var cam_b := _camera(room, Vector3(-5.6, 3.4, -3.6), Vector3(2.0, 0.4, 1.0), 60.0)
	_zone(room, "Dormitory", Vector3(-1, -1, -4), Vector3(6, 4, 4), cam_b)
	_zone(room, "Dormitory", Vector3(-6, -1, -4), Vector3(-1, 4, 4), cam_a)
	_bounds["Dormitory"] = AABB(DORM + Vector3(-6, -1, -4), Vector3(12, 5, 8))

	_ldoor(room, "Dormitory", Vector3(3.0, 0, 3.94), "hall_dorm", "b")
	_ldoor(room, "Dormitory", Vector3(-5.94, 0, -2.0), "infirmary_dorm", "b", INFIRMARY_LOCK)


## Off the Records Room: stairs down to a chained gate. Someone is singing below.
func _build_stairs() -> void:
	var room := Node3D.new()
	room.name = "BasementStairs"
	room.position = STAIRS
	room.set_meta("half", Vector2(2.0, 4.0))
	room.set_meta("sunk", true)
	room.set_meta("fixture", "pendant")
	add_child(room)
	var stone := D.mat("floor_stone", Vector2(2, 2))
	var wall := D.mat("wall_stairs", Vector2(2, WALL_H))
	# Landing at the top, a ramp down (with step shapes on it), and the bottom landing
	# Feet walk on the ramp; the steps drawn on it stand up to 0.3 m proud of it. A body on the
	# floor lies on what's drawn instead (resident.gd, floor_fit), so it lies on the steps and
	# not in them: every block here that you can see the top of is a lying surface.
	var lie_on := func(n: Node3D, size: Vector3) -> void:
		n.set_meta("lie_half", size * 0.5)
		n.add_to_group(RESIDENT_SCRIPT.SURFACE_GROUP)
	lie_on.call(_box(room, Vector3(4.0, 0.2, 4.0), Vector3(0, -0.1, 2.0), stone), Vector3(4.0, 0.2, 4.0))
	var ramp := _box(room, Vector3(4.0, 0.2, 4.6), Vector3(0, -1.25, -1.9), stone)
	ramp.rotation.x = -atan2(2.4, 4.0)
	for i in 8:
		var step := Vector3(3.9, 0.3, 0.5)
		lie_on.call(_box(room, step, Vector3(0, -0.15 - i * 0.3, -0.25 - i * 0.5), D.mat("stone"), false), step)
	lie_on.call(_box(room, Vector3(4.0, 0.2, 2.6), Vector3(0, -2.5, -5.3), stone), Vector3(4.0, 0.2, 2.6))
	lie_on.call(_box(room, Vector3(4.0, 0.2, 1.9), Vector3(0, -2.5, -7.55), stone), Vector3(4.0, 0.2, 1.9))   # beyond the gate, in the dark
	# Walls and ceiling
	for x in [-2.15, 2.15]:
		_box(room, Vector3(0.3, 7.0, 13.0), Vector3(x, 0.8, -2.0), wall)
	_box(room, Vector3(4.6, 7.0, 0.3), Vector3(0, 0.8, 4.15), wall)
	_box(room, Vector3(4.6, 7.0, 0.3), Vector3(0, 0.8, -8.55), wall)
	_box(room, Vector3(4.6, 0.2, 13.0), Vector3(0, 4.1, -2.0), D.mat("ceil_stone", Vector2(2, 2)), false)
	# An iron handrail down the west wall, and wall lights on the way down
	for i in 9:
		D.box(room, Vector3(0.04, 0.9, 0.04), Vector3(-1.8, 0.45 - i * 0.3 + 0.05, 0.1 - i * 0.5), D.mat("iron"))
	var rail := Node3D.new()
	room.add_child(rail)
	rail.position = Vector3(-1.8, 0.9 - 1.2 + 0.05, -1.9)
	rail.rotation.x = -atan2(2.4, 4.0)
	D.box(rail, Vector3(0.06, 0.06, 4.7), Vector3.ZERO, D.mat("iron"))
	P.sconce(room, Vector3(1.98, 1.3, -1.0), Vector3(-1, 0, 0))
	P.sconce(room, Vector3(-1.98, -0.9, -4.8), Vector3(1, 0, 0))
	# The gate: bars, cross rails and a new chain
	var iron := D.mat("iron")
	for i in 9:
		_box(room, Vector3(0.06, 2.6, 0.06), Vector3(-1.6 + i * 0.4, -1.1, -6.0), iron)
		D.box(room, Vector3(0.1, 0.14, 0.1), Vector3(-1.6 + i * 0.4, 0.22, -6.0), iron)
	for y in [-2.2, 0.0]:
		D.box(room, Vector3(3.4, 0.07, 0.08), Vector3(0, y, -6.0), iron)
	for i in 10:
		D.box(room, Vector3(0.12, 0.05, 0.03), Vector3(-0.6 + i * 0.13, -1.2 + (i % 2) * 0.02, -5.94), D.mat("steel"), Vector3(0, 0, 0.35 * (1 - 2 * (i % 2))))
	D.box(room, Vector3(0.14, 0.16, 0.06), Vector3(0.0, -1.34, -5.9), D.mat("brass"))
	_light(room, Vector3(0, 3.0, 2.5), Color(1.0, 0.8, 0.55), 1.3, 7.0, true)
	_fuse_box(room, _light(room, Vector3(0, 0.6, -2.0), Color(1.0, 0.75, 0.5), 0.7, 5.0))
	_light(room, Vector3(0, -1.0, -6.9), Color(0.9, 0.3, 0.2), 0.9, 5.0)

	# From beside the gate, looking up the stairs at whoever comes down
	var cam := _camera(room, Vector3(1.6, -0.6, -6.3), Vector3(-0.3, 0.4, 2.5), 62.0)
	_zone(room, "Basement Stairs", Vector3(-2, -3.5, -6.6), Vector3(2, 4, 4), cam)
	_bounds["Basement Stairs"] = AABB(STAIRS + Vector3(-2, -3.5, -6.6), Vector3(4, 7.5, 10.6))

	_door(room, Vector3(0, 0, 3.94), RECORDS + Vector3(-2.2, 0.05, 1.0), -PI / 2, "Records Room")
	_add_interactable(
		func() -> Vector3: return STAIRS + Vector3(0, -2.4, -5.5),
		1.6,
		func() -> String: return "Go through the gate" if GameState.world(LOCK_GATE) else "Examine gate",
		_stairs_gate)


## The front door the reporter came in by, shut behind them, and the lamp over it (R01 turns it
## red). The Last edition run builds its own front doors (scripts/easter_eggs.gd).
func _front_door(foyer: Node3D) -> void:
	var door := Vector3(0, 0, 4.93)
	for x in [-0.56, 0.56]:
		D.box(foyer, Vector3(1.08, 2.6, 0.1), door + Vector3(x, 1.3, 0), D.mat("wood_dark"))
		D.box(foyer, Vector3(0.05, 0.22, 0.05), door + Vector3(x * 0.2, 1.15, -0.08), D.mat("brass"))
	D.box(foyer, Vector3(2.4, 0.12, 0.14), door + Vector3(0, 2.66, -0.02), D.mat("wood_dark"))
	var bulb := _mat(Color(1.0, 0.85, 0.6))
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.75, 0.45)
	_box(foyer, Vector3(0.22, 0.12, 0.12), door + Vector3(0, 2.95, -0.15), bulb, false)
	var l := OmniLight3D.new()
	l.position = door + Vector3(0, 2.75, -0.5)
	l.light_color = Color(1.0, 0.8, 0.55)
	l.light_energy = 0.9
	l.omni_range = 3.4
	foyer.add_child(l)
	front_lamp = {"light": l, "bulb": bulb, "door": foyer.global_position + door + Vector3(0, 2.95, 0)}


## The gate is chained from the far side, in the lab's cold storage. Once someone has lifted the
## chain off over there, it's a shortcut between the Records Room and the lab for every reporter.
## The fuse box halfway down, and the lamp it feeds: LIFT 1's fuse is the one still in it. Pull it
## and the lower stairs go dark, tonight and for every reporter after.
const FUSE_AT := Vector3(-1.9, 0.16, -2.75)
var _fuse_lamp: OmniLight3D

func _fuse_box(room: Node3D, lamp: OmniLight3D) -> void:
	_fuse_lamp = lamp
	var steel := D.mat("steel", Vector2(1, 1), Color(0.46, 0.50, 0.47))
	var dark := D.mat("steel_dark")
	var at := Vector3(-1.94, 0.14, -2.75)
	D.box(room, Vector3(0.10, 0.62, 0.52), at, steel)
	D.box(room, Vector3(0.02, 0.50, 0.40), at + Vector3(0.045, 0, 0), dark)
	D.box(room, Vector3(0.40, 0.60, 0.02), at + Vector3(0.24, 0, 0.27), steel, Vector3(0, 0.35, 0))   # its door, hanging open
	for i in 3:
		# The other two holders are empty, their clips sprung
		for y in [-0.10, 0.10]:
			D.box(room, Vector3(0.03, 0.03, 0.05), at + Vector3(0.06, y, -0.13 + i * 0.13), D.mat("brass"))
	D.cyl(room, 0.025, 3.4, at + Vector3(0.0, 2.0, 0.12), dark, 5)
	if GameState.world(LOCK_LIFT) or GameState.flags.get("picked_lift_fuse", false):
		lamp.light_energy = 0.0
		return
	_pickup("lift_fuse", STAIRS + FUSE_AT, Vector3(PI / 2, 0, PI / 2))


## The lift counts as running in a compound that has already been below, and where the night starts
## with every door the story opened.
func _settle_lift() -> void:
	if GameState.mode in ["long_night", "randomizer", "overturned"] or awake() or GameState.last_edition != "" \
			or MAP_SCRIPT.mapped("Lab Corridor"):
		GameState.remember(LOCK_LIFT)


## The lamp on the lower stairs dies with the fuse, and what's past the gate hears it.
func _fuse_pulled() -> void:
	if is_instance_valid(_fuse_lamp):
		_flicker_lights = _flicker_lights.filter(func(f) -> bool: return f.light != _fuse_lamp)
		_fuse_lamp.light_energy = 0.0
	Sfx.play("unlock", -2.0)
	await get_tree().create_timer(1.4, false).timeout
	if story and _room == "Basement Stairs" and not GameState.world(LOCK_GATE):
		story.trigger("moment", {"room": "Basement Stairs", "name": "gate_reached"})


func _stairs_gate() -> void:
	if GameState.world(LOCK_GATE):
		_travel(COLD + Vector3(-2.9, 0.05, -1.5), -PI / 2, "Cold Storage")
	else:
		hud.show_message("A chain as thick as your wrist, and new. It's hooked on the far side, out of reach. Somewhere below, a choir is singing. One voice is much older than the others.", 5.0)


# ---------------------------------------------------------------- the lab and the crypt
# Hades-style: the floors always come in the same order (lab, then crypt, then Ashgrove), but
# each night draws which room sits behind which corridor door and which hand-built layout each
# room uses. All of it comes from the night's "layout" stream, so a paused night rebuilds the same.

## Picks tonight's layout for `room` and remembers it (the camera plan is cached per layout).
func _variant(room: String, options: Array) -> String:
	var v: String = GameState.pick("layout", options)
	_layout[room] = v
	return v


func _mark(id: String, pos: Vector3, needs: Array) -> void:
	markers.append({"id": id, "pos": pos, "needs": needs})


func _lab_mats() -> Dictionary:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.70, 0.85, 0.90, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.2
	var sheet := StandardMaterial3D.new()
	sheet.albedo_color = Color(0.85, 0.88, 0.80, 0.45)
	sheet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.cull_mode = BaseMaterial3D.CULL_DISABLED
	return {"glass": glass, "sheet": sheet}


## A hospital gurney, long side along z (or along x with `across`). Its top is at 0.85 m.
func _gurney(parent: Node3D, pos: Vector3, _m: Dictionary, across := false) -> void:
	var size := Vector3(1.9, 0.85, 0.7) if across else Vector3(0.7, 0.85, 1.9)
	P.gurney(parent, pos, across)
	_solid(parent, size, pos + Vector3(0, 0.42, 0))


## A see-through partition: a steel base you can't walk through, glass (or plastic) above it.
## Cameras see over the base and through the glass.
func _partition(parent: Node3D, pos: Vector3, size: Vector3, m: Dictionary, plastic := false) -> void:
	_solid(parent, Vector3(size.x, 0.9, size.z), pos + Vector3(0, 0.45, 0))
	D.box(parent, Vector3(size.x, 0.9, size.z), pos + Vector3(0, 0.45, 0), D.mat("painted_cream"))
	D.box(parent, Vector3(size.x + 0.04, 0.05, size.z + 0.04), pos + Vector3(0, 0.92, 0), D.mat("steel"))
	var pane := Vector3(size.x, 2.2, size.z)
	_box(parent, pane, pos + Vector3(0, 2.0, 0), m.sheet if plastic else m.glass, false)
	var long_z := size.z > size.x
	var length := size.z if long_z else size.x
	if plastic:
		# Hung from a rail on clips, taped at the seams
		D.box(parent, Vector3(0.05, 0.05, length) if long_z else Vector3(length, 0.05, 0.05), pos + Vector3(0, 3.12, 0), D.mat("steel"))
		var n := int(length / 1.2)
		for i in n + 1:
			var o := -length / 2 + i * length / n
			D.box(parent, Vector3(0.12, 2.2, 0.05) if long_z else Vector3(0.05, 2.2, 0.12), pos + Vector3(0, 2.0, 0) + (Vector3(0, 0, o) if long_z else Vector3(o, 0, 0)), D.flat(Color(0.78, 0.74, 0.55)))
		return
	# Steel mullions every metre or so, and a top rail
	D.box(parent, Vector3(0.06, 0.06, length) if long_z else Vector3(length, 0.06, 0.06), pos + Vector3(0, 3.1, 0), D.mat("steel"))
	var n := maxi(1, int(round(length / 1.2)))
	for i in n + 1:
		var o := -length / 2 + i * length / n
		D.box(parent, Vector3(0.05, 2.2, 0.05), pos + Vector3(0, 2.0, 0) + (Vector3(0, 0, o) if long_z else Vector3(o, 0, 0)), D.mat("steel"))


const LAB := ["door_infirmary_open", "lab"]
const LAB_MONITOR := ["door_infirmary_open", "lab", "door_monitor_open"]
const LAB_CRYPT := ["door_infirmary_open", "lab", "door_crypt_open"]
const SLOTS := [Vector3(-1.94, 0, 4.0), Vector3(-1.94, 0, -4.0), Vector3(1.94, 0, 4.0), Vector3(1.94, 0, -4.0)]
## Where you arrive in each side room, through the door on its east wall.
const SIDE_ENTRY := {
	"Trial Ward": [WARD + Vector3(3.9, 0.05, 0.0), PI / 2],
	"Monitor Room": [MONITOR + Vector3(1.9, 0.05, 0.0), PI / 2],
	"Staff Lounge": [LOUNGE + Vector3(1.9, 0.05, 0.0), PI / 2],
}


func _build_lab() -> void:
	# Which corridor door leads where tonight. One door is sealed.
	var order := ["Trial Ward", "Monitor Room", "Staff Lounge", ""]
	var r := GameState.rng("layout")
	for i in range(order.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	_layout["slots"] = ",".join(order)
	for i in order.size():
		if order[i] != "":
			_slots[order[i]] = SLOTS[i]
	_build_lab_corridor(order)
	_build_trial_ward()
	_build_monitor_room()
	_build_staff_lounge()
	_build_cold_storage()


## Where you come back out into the corridor from a side room.
func _slot_return(room_name: String) -> Array:
	var s: Vector3 = _slots[room_name]
	var west := s.x < 0.0
	return [LAB_HALL + Vector3(s.x + (1.0 if west else -1.0), 0.05, s.z), -PI / 2 if west else PI / 2]


func _build_lab_corridor(order: Array) -> void:
	var m := _lab_mats()
	var room := _room_shell("LabCorridor", LAB_HALL, 4.0, 20.0, "floor_lab", "wall_lab", "ceil_lab", "fluoro", {}, Regions.DECAY["Lab Corridor"])
	var cold := Color(0.85, 0.95, 1.0)
	match _variant("Lab Corridor", ["parked", "dark", "barricade"]):
		"parked":
			# Gurneys parked along the wall, a supply cart
			_gurney(room, Vector3(-1.45, 0, -7.4), m)
			_gurney(room, Vector3(1.45, 0, 7.0), m)
			_solid(room, Vector3(0.6, 0.9, 0.9), Vector3(1.5, 0.45, -1.0))
			P.cart(room, Vector3(1.5, 0, -1.0), Vector3(0.6, 0.9, 0.9))
			_light(room, Vector3(0, 3.3, 5.0), cold, 1.2, 8.0)
			_light(room, Vector3(0, 3.3, -5.0), cold, 1.2, 8.0, true)
			_mark("lab_hall_a", LAB_HALL + Vector3(1.5, 0.93, -1.0), LAB)
			_mark("lab_hall_b", LAB_HALL + Vector3(-1.4, 0.06, 7.0), LAB)
		"dark":
			# Half the lights are out; a gurney has been left across the corridor
			_gurney(room, Vector3(-0.8, 0, 0.0), m, true)
			var c := Vector3(1.3, 0.25, -7.0)
			_solid(room, Vector3(0.6, 0.5, 0.9), c)
			D.box(room, Vector3(0.6, 0.5, 0.9), c, D.mat("steel_dark"))
			D.decal(room, Vector2(0.86, 0.46), c + Vector3(-0.305, 0, 0), D.mat("drawers", Vector2(0.86, 0.46)), Vector3(0, -PI / 2, 0))
			for i in 2:
				P.bottle(room, c + Vector3(-0.1, 0.25, -0.2 + i * 0.25), false)
			_light(room, Vector3(0, 3.3, 6.0), cold, 1.0, 8.0, true)
			_light(room, Vector3(0, 3.3, -5.5), Color(1.0, 0.25, 0.2), 0.7, 8.0)
			_mark("lab_hall_a", LAB_HALL + Vector3(-0.8, 0.88, 0.0), LAB)
			_mark("lab_hall_b", LAB_HALL + Vector3(1.4, 0.06, 7.5), LAB)
		"barricade":
			# Someone piled desks across the far end and left a gap
			_solid(room, Vector3(2.4, 1.0, 0.6), Vector3(-0.8, 0.5, -6.8))
			P.desk(room, Vector3(-0.8, 0, -6.8), Vector3(2.4, 1.0, 0.6), "painted_cream", Vector3(0, 0, 1))
			_chair(room, Vector3(-1.4, 1.0, -6.8), 0.4, "steel")
			_chair(room, Vector3(-0.75, 1.0, -6.7), PI, "steel", true)   # clear of the gap
			_light(room, Vector3(0, 3.3, 4.0), cold, 1.2, 9.0)
			_light(room, Vector3(0, 3.3, -6.0), cold, 0.6, 6.0, true)
			_mark("lab_hall_a", LAB_HALL + Vector3(-1.6, 1.03, -6.8), LAB)
			_mark("lab_hall_b", LAB_HALL + Vector3(1.4, 0.06, 6.5), LAB)
	# Signs: what's at the far end, and whose lab this is
	P.W.paint(room, Vector3(0, 3.38, -9.97), Vector3(0, 0, 1), ["COLD ROOM"], 0.075, Color(0.03, 0.08, 0.22))
	P.W.paint(room, Vector3(0, 3.38, 9.97), Vector3(0, 0, -1), ["TRIAL 7"], 0.075, Color(0.03, 0.24, 0.10))
	P.sign(room, Vector3(1.97, 1.9, -7.0 if _layout["Lab Corridor"] != "dark" else 2.0), "chart", 0.5, Vector3(-1, 0, 0))
	P.sign(room, Vector3(-1.97, 2.1, 7.0), "poster", 0.6, Vector3(1, 0, 0))

	var cam_south := _camera(room, Vector3(1.6, 3.4, -9.6), Vector3(-0.2, 0.6, 4.5), 50.0)
	var cam_north := _camera(room, Vector3(-1.6, 3.2, 9.6), Vector3(0.2, 0.8, -5.0), 50.0)
	_zone(room, "Lab Corridor", Vector3(-2, -1, 0), Vector3(2, 4, 10), cam_south)
	_zone(room, "Lab Corridor", Vector3(-2, -1, -10), Vector3(2, 4, 0), cam_north)
	_bounds["Lab Corridor"] = AABB(LAB_HALL + Vector3(-2, -1, -10), Vector3(4, 5, 20))

	_door(room, Vector3(0, 0, 9.94), INFIRMARY + Vector3(-1.5, 0.05, 3.0), 0.0, "Infirmary", LIFT_UP)
	_ldoor(room, "Lab Corridor", Vector3(0, 0, -9.94), "lab_cold", "a", {"style": "steel"})
	# The works' service door, out to the grounds: the Compline key opens it from either side
	var service := GameState.HourKeys.lock_for("key_compline", "compline_lab")
	service["style"] = "steel"
	_ldoor(room, "Lab Corridor", Vector3(1.94, 0, 0), "welcome_grounds", "b", service)
	for i in order.size():
		var to: String = order[i]
		var s: Vector3 = SLOTS[i]
		if to == "" and bath.here():
			_slots[bath.NAME] = s
			bath.door = _door(room, s, bath.AT + bath.ENTRY, PI / 2, bath.NAME, bath.door_lock())
			continue
		if to == "":
			_door(room, s, s, 0.0, "Sealed door", SEALED_LOCK)
			continue
		var lock: Dictionary = KEYCARD_LOCK if to == "Monitor Room" else {"style": "steel"}
		_door(room, s, SIDE_ENTRY[to][0], SIDE_ENTRY[to][1], to, lock)


## Where the trial's subjects are kept. They're asleep. Mostly.
func _build_trial_ward() -> void:
	var m := _lab_mats()
	var room := _room_shell("TrialWard", WARD, 10.0, 8.0, "floor_lab", "wall_lab", "ceil_lab", "fluoro", {}, Regions.DECAY["Trial Ward"])
	var spots := []
	match _variant("Trial Ward", ["bays", "rows", "quarantine"]):
		"bays":
			# Three glass bays along the north wall, a gurney in each
			for x in [-2.0, 1.0]:
				_partition(room, Vector3(x, 0, -2.25), Vector3(0.1, 0, 3.5), m)
			for x in [-3.5, -0.5, 2.5]:
				_gurney(room, Vector3(x, 0, -2.6), m)
				P.drip(room, Vector3(x + 0.5, 0, -3.65))
				spots.append([WARD + Vector3(x, 0.05, -2.6), 0.0])
			_table(room, Vector3(-3.0, 0, 2.6), Vector3(1.6, 0.9, 0.7), "steel")
			P.papers(room, Vector3(-3.5, 0.9, 2.6), 0.2, "chart")
			_mark("ward_a", WARD + Vector3(-3.0, 0.93, 2.6), LAB)
			_mark("ward_b", WARD + Vector3(-0.5, 0.88, -1.9), LAB)
			_mark("ward_c", WARD + Vector3(0.5, 0.06, 2.8), LAB)
		"rows":
			# Open plan: two rows of gurneys and a nurses' station between them
			for x in [-3.5, -1.0, 1.5]:
				_gurney(room, Vector3(x, 0, -2.5), m)
				P.drip(room, Vector3(x + 0.5, 0, -3.6))
				spots.append([WARD + Vector3(x, 0.05, -2.5), 0.0])
			for x in [-3.5, -1.0]:
				_gurney(room, Vector3(x, 0, 2.6), m)
			_solid(room, Vector3(2.0, 1.0, 0.8), Vector3(-1.0, 0.5, 0.0))
			P.desk(room, Vector3(-1.0, 0, 0.0), Vector3(2.0, 1.0, 0.8), "painted_cream", Vector3(0, 0, 1))
			P.crt(room, Vector3(-1.65, 1.2, -0.1), Vector3(0, 0, 1))
			P.papers(room, Vector3(-0.3, 1.0, 0.1), -0.3, "chart")
			_mark("ward_a", WARD + Vector3(-1.0, 1.03, 0.0), LAB)
			_mark("ward_b", WARD + Vector3(1.5, 0.88, -1.8), LAB)
			_mark("ward_c", WARD + Vector3(-4.4, 0.06, 0.2), LAB)
		"quarantine":
			# A plastic wall across the room, a gap at the south end; the gurneys are behind it
			_partition(room, Vector3(-0.5, 0, -0.75), Vector3(0.1, 0, 6.5), m, true)
			for z in [-2.6, 0.2]:
				_gurney(room, Vector3(-3.6, 0, z), m)
				spots.append([WARD + Vector3(-3.6, 0.05, z), 0.0])
			_gurney(room, Vector3(-1.8, 0, -2.6), m)
			P.drip(room, Vector3(-1.3, 0, -3.65))
			spots.append([WARD + Vector3(-1.8, 0.05, -2.6), 0.0])
			_table(room, Vector3(2.2, 0, -3.0), Vector3(1.6, 0.9, 0.7), "steel")
			for i in 5:
				P.bottle(room, Vector3(1.7 + i * 0.14, 0.9, -3.2), i % 2 == 0)
			_mark("ward_a", WARD + Vector3(2.2, 0.93, -3.0), LAB)
			_mark("ward_b", WARD + Vector3(-3.6, 0.88, 0.9), LAB)
			_mark("ward_c", WARD + Vector3(-2.2, 0.06, 3.4), LAB)
	_spots["Trial Ward"] = spots
	P.sign(room, Vector3(-2.15, 3.2, -3.97), "sign_trial", 0.4, Vector3(0, 0, 1))
	P.clock(room, Vector3(2.0, 3.0, 3.97), Vector3(0, 0, -1))
	_light(room, Vector3(0, 3.3, 0), Color(0.85, 0.95, 1.0), 1.3, 10.0, true)
	_light(room, Vector3(-3.0, 2.6, -2.5), Color(0.6, 0.9, 1.0), 0.5, 5.0)

	var cam_a := _camera(room, Vector3(4.4, 3.4, 3.4), Vector3(-1.5, 0.5, -1.0))
	var cam_b := _camera(room, Vector3(-4.4, 3.4, -3.4), Vector3(1.5, 0.5, 1.0))
	_zone(room, "Trial Ward", Vector3(-5, -1, -4), Vector3(0, 4, 4), cam_a)
	_zone(room, "Trial Ward", Vector3(0, -1, -4), Vector3(5, 4, 4), cam_b)
	_bounds["Trial Ward"] = AABB(WARD + Vector3(-5, -1, -4), Vector3(10, 5, 8))
	var back := _slot_return("Trial Ward")
	_door(room, Vector3(4.94, 0, 0), back[0], back[1], "Lab Corridor", {"style": "steel"})


## Where the trial was watched. It's still being watched.
func _build_monitor_room() -> void:
	var room := _room_shell("MonitorRoom", MONITOR, 6.0, 6.0, "floor_monitor", "wall_monitor", "ceil_lab", "fluoro", {}, Regions.DECAY["Monitor Room"])
	var screens := []   # [pos, yaw] for the two live feeds
	match _variant("Monitor Room", ["bank", "wall"]):
		"bank":
			# A bank of monitors along the west wall, the desk in front of it
			_monitor_bank(room, Vector3(-2.7, 1.1, 0), Vector3(0.5, 2.2, 4.4), Vector3(1, 0, 0), [-1.8, 1.8])
			screens = [[Vector3(-2.42, 1.5, -0.7), PI / 2], [Vector3(-2.42, 1.5, 0.7), PI / 2]]
			_table(room, Vector3(-1.6, 0, 0), Vector3(0.8, 0.8, 2.0), "steel")
			D.box(room, Vector3(0.3, 0.08, 0.9), Vector3(-1.85, 0.84, 0.5), D.mat("console", Vector2(0.3, 0.9)), Vector3(0, 0, 0.2))
			P.mug(room, Vector3(-1.5, 0.8, 0.8))
			_solid(room, Vector3(2.0, 1.1, 0.5), Vector3(-0.5, 0.55, 2.65))
			P.shelves(room, Vector3(-0.5, 0.55, 2.65), Vector3(2.0, 1.1, 0.5), Vector3(0, 0, -1), "tapes", "steel_dark")
			_spots["Monitor Room"] = [[MONITOR + Vector3(-0.8, 0.05, 0.8), PI / 2]]
			_mark("monitor_desk", MONITOR + Vector3(-1.6, 0.83, -0.6), LAB_MONITOR)
			_mark("monitor_shelf", MONITOR + Vector3(-0.5, 1.13, 2.65), LAB_MONITOR)
		"wall":
			# Monitors along the north wall; tape shelves on the west
			_monitor_bank(room, Vector3(-0.5, 1.1, -2.7), Vector3(4.4, 2.2, 0.5), Vector3(0, 0, 1), [-1.7, 1.7])
			screens = [[Vector3(-1.2, 1.5, -2.42), 0.0], [Vector3(0.2, 1.5, -2.42), 0.0]]
			_table(room, Vector3(-0.5, 0, -1.6), Vector3(2.0, 0.8, 0.8), "steel")
			D.box(room, Vector3(0.9, 0.08, 0.3), Vector3(0.0, 0.84, -1.85), D.mat("console", Vector2(0.9, 0.3)), Vector3(-0.2, 0, 0))
			P.mug(room, Vector3(0.3, 0.8, -1.5))
			_solid(room, Vector3(0.5, 1.1, 2.0), Vector3(-2.65, 0.55, 1.2))
			P.shelves(room, Vector3(-2.65, 0.55, 1.2), Vector3(0.5, 1.1, 2.0), Vector3(1, 0, 0), "tapes", "steel_dark")
			_spots["Monitor Room"] = [[MONITOR + Vector3(0.2, 0.05, -0.8), 0.0]]
			_mark("monitor_desk", MONITOR + Vector3(-1.1, 0.83, -1.6), LAB_MONITOR)
			_mark("monitor_shelf", MONITOR + Vector3(-2.65, 1.13, 1.2), LAB_MONITOR)
	for s in screens:
		_add_feed(room, s[0], s[1])
	P.sign(room, Vector3(2.97, 3.2, -1.95), "sign_staff", 0.3, Vector3(-1, 0, 0))
	P.clock(room, Vector3(0.8, 3.1, 2.97), Vector3(0, 0, -1))
	_light(room, Vector3(0, 3.2, 0.5), Color(0.6, 0.8, 1.0), 0.8, 7.0)
	_light(room, Vector3(-1.0, 1.6, -1.0), Color(0.4, 0.9, 0.6), 0.6, 4.0, true)

	var cam_a := _camera(room, Vector3(2.6, 3.2, 2.6), Vector3(-1.2, 0.6, -1.2), 62.0)
	_zone(room, "Monitor Room", Vector3(-3, -1, -3), Vector3(3, 4, 3), cam_a)
	_bounds["Monitor Room"] = AABB(MONITOR + Vector3(-3, -1, -3), Vector3(6, 5, 6))
	var back := _slot_return("Monitor Room")
	_door(room, Vector3(2.94, 0, 0), back[0], back[1], "Lab Corridor", {"style": "steel"})


## A live screen: a small viewport with its own camera, drawn only while you're in the room.
## The first one shows you, from whichever camera is watching you. The second cycles the compound.
func _add_feed(room: Node3D, local_pos: Vector3, yaw: float) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(160, 120)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 62.0
	vp.add_child(cam)
	var screen := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.75)
	screen.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = vp.get_texture()
	mat.albedo_color = Color(0.75, 1.0, 0.85)  # a green phosphor tint
	screen.material_override = mat
	room.add_child(screen)
	screen.position = local_pos
	screen.rotation.y = yaw
	_feeds.append({"vp": vp, "cam": cam, "glass": screen.global_transform, "you": _feeds.is_empty()})


func _update_feeds(delta: float) -> void:
	var watching := _room == "Monitor Room"
	for f in _feeds:
		(f.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if watching else SubViewport.UPDATE_DISABLED
	if not watching or _feeds.is_empty():
		return
	var here: Camera3D = get_viewport().get_camera_3d()
	_feed_t -= delta
	var others := zones.filter(func(z) -> bool: return z.room != "Monitor Room")
	for f in _feeds:
		if f.you:
			if here != null:
				(f.cam as Camera3D).global_transform = here.global_transform
				(f.cam as Camera3D).cull_mask = here.cull_mask
		elif f.has("held"):   # a story beat has this screen for a moment (L02)
			(f.cam as Camera3D).global_transform = (f.held as Camera3D).global_transform
			(f.cam as Camera3D).cull_mask = (f.held as Camera3D).cull_mask
		elif _feed_t <= 0.0 and not others.is_empty():
			_feed_i = (_feed_i + 1) % others.size()
			(f.cam as Camera3D).global_transform = (others[_feed_i].camera as Camera3D).global_transform
			(f.cam as Camera3D).cull_mask = (others[_feed_i].camera as Camera3D).cull_mask
	if _feed_t <= 0.0:
		_feed_t = 4.0


## A second safe room, down here: a telex to send evidence home, and no one on shift.
func _build_staff_lounge() -> void:
	var room := _room_shell("StaffLounge", LOUNGE, 6.0, 6.0, "floor_lounge", "wall_lounge", "ceil_plaster", "pendant", {}, Regions.DECAY["Staff Lounge"])
	var telex_at := Vector3.ZERO
	match _variant("Staff Lounge", ["break", "lockers"]):
		"break":
			_solid(room, Vector3(0.8, 0.8, 2.2), Vector3(-2.4, 0.4, 0))
			P.sofa(room, Vector3(-2.4, 0.4, 0), Vector3(0.8, 0.8, 2.2), Vector3(1, 0, 0))
			_table(room, Vector3(-1.2, 0, 0), Vector3(0.6, 0.45, 1.0), "wood_light")
			P.papers(room, Vector3(-1.25, 0.45, -0.25), 0.3, "newspaper")
			P.mug(room, Vector3(-1.05, 0.45, 0.35))
			_table(room, Vector3(-1.0, 0, -2.5), Vector3(1.6, 0.9, 0.6), "wood")
			_coffee_maker(room, Vector3(-1.5, 0.9, -2.5))
			P.mug(room, Vector3(-1.1, 0.9, -2.45))
			P.mug(room, Vector3(-0.95, 0.9, -2.6))
			_table(room, Vector3(1.2, 0, -2.4), Vector3(1.0, 0.8, 0.6), "wood")
			telex_at = Vector3(1.2, 0.8, -2.4)
			P.picture(room, Vector3(-2.97, 2.1, 0.0), Vector2(0.9, 0.6), "painting_c", Vector3(1, 0, 0), "wood_dark")
			_mark("lounge_a", LOUNGE + Vector3(-1.2, 0.48, 0.2), LAB)
			_mark("lounge_b", LOUNGE + Vector3(-0.6, 0.93, -2.5), LAB)
		"lockers":
			for i in 5:
				var c := Vector3(-2.5 + i * 0.65, 0.95, -2.7)
				_solid(room, Vector3(0.6, 1.9, 0.5), c)
				P.locker(room, c, Vector3(0.6, 1.9, 0.5), Vector3(0, 0, 1), "locker_lab")
			_solid(room, Vector3(2.0, 0.45, 0.5), Vector3(-0.5, 0.22, 0.0))
			P.bench(room, Vector3(-0.5, 0, 0.0), Vector3(2.0, 0.45, 0.5), "wood_light")
			P.papers(room, Vector3(0.2, 0.45, 0.05), 0.6, "newspaper")
			_table(room, Vector3(-2.4, 0, 1.8), Vector3(0.8, 0.8, 1.2), "wood")
			telex_at = Vector3(-2.4, 0.8, 2.0)
			P.mug(room, Vector3(-2.6, 0.8, 1.4))
			_mark("lounge_a", LOUNGE + Vector3(-1.0, 0.48, 0.0), LAB)
			_mark("lounge_b", LOUNGE + Vector3(-2.4, 0.83, 1.4), LAB)
	# The telex: a squat green machine with a roll of paper
	P.telex(room, telex_at, Vector3(0, 0, 1) if telex_at.z < 0.0 else Vector3(1, 0, 0))
	var use_at := LOUNGE + telex_at * Vector3(1, 0, 1) + (Vector3(0, 0, 0.6) if telex_at.z < 0.0 else Vector3(0.6, 0, 0))
	_add_interactable(
		func() -> Vector3: return use_at,
		1.3,
		func() -> String: return "Use telex",
		func() -> void:
			await eggs.telex()
			_save_prompt("The telex")).map = "save"
	set_meta("telex_at", LOUNGE + telex_at)
	add_item_box(room, Vector3(2.68, 0, -2.1), Vector3(-1, 0, 0))   # in the corner past the door
	P.sign(room, Vector3(2.97, 3.2, -1.95), "sign_staff", 0.3, Vector3(-1, 0, 0))
	P.sign(room, Vector3(1.3, 2.0, 2.97), "poster", 0.7, Vector3(0, 0, -1))
	P.clock(room, Vector3(-0.8, 3.0, 2.97), Vector3(0, 0, -1))
	_light(room, Vector3(0, 3.0, 0), Color(1.0, 0.82, 0.55), 1.5, 8.0)

	var cam_a := _camera(room, Vector3(2.6, 3.2, 2.6), Vector3(-1.2, 0.6, -1.2), 62.0)
	_zone(room, "Staff Lounge", Vector3(-3, -1, -3), Vector3(3, 4, 3), cam_a)
	_bounds["Staff Lounge"] = AABB(LOUNGE + Vector3(-3, -1, -3), Vector3(6, 5, 6))
	var back := _slot_return("Staff Lounge")
	_door(room, Vector3(2.94, 0, 0), back[0], back[1], "Lab Corridor", {"style": "steel"})


## The end of the lab: the morgue, the far side of the basement gate, and an older door.
func _build_cold_storage() -> void:
	var room := _room_shell("ColdStorage", COLD, 8.0, 8.0, "floor_cold", "wall_cold", "ceil_lab", "fluoro", {}, Regions.DECAY["Cold Storage"])
	var spots := []
	match _variant("Cold Storage", ["drawers", "racks"]):
		"drawers":
			# A wall of morgue drawers and an autopsy table
			_solid(room, Vector3(0.6, 2.4, 6.0), Vector3(3.7, 1.2, 0))
			P.morgue(room, Vector3(3.7, 1.2, 0), Vector3(0.6, 2.4, 6.0), Vector3(-1, 0, 0), [-2.2, -0.7, 0.8, 2.3], [0.5, 1.3, 2.1])
			_solid(room, Vector3(0.8, 0.9, 2.0), Vector3(1.2, 0.45, 0.5))
			P.autopsy(room, Vector3(1.2, 0, 0.5), Vector3(0.8, 0.9, 2.0))
			_floor_decal(room, Vector2(0.4, 0.4), Vector3(1.2, 0, -0.9), "drain")
			P.cart(room, Vector3(0.1, 0, -0.6), Vector3(0.5, 0.85, 0.7))
			spots = [[COLD + Vector3(2.5, 0.05, -2.5), -PI / 2], [COLD + Vector3(-1.5, 0.05, 1.2), 0.0]]
			_mark("cold_a", COLD + Vector3(1.2, 0.93, 0.2), LAB)
			_mark("cold_b", COLD + Vector3(-2.8, 0.06, 2.6), LAB)
		"racks":
			# Crate racks that make you zigzag to the far door
			for c in [Vector3(1.0, 1.0, -1.0), Vector3(2.9, 1.0, -0.1)]:   # the second leaves room for drawer 12
				_solid(room, Vector3(0.6, 2.0, 3.6), c)
				P.rack(room, c, Vector3(0.6, 2.0, 3.6))
			for c in [Vector3(1.0, 2.25, -1.8), Vector3(2.9, 2.25, -0.7), Vector3(2.9, 2.25, 0.7)]:
				P.crate(room, c, Vector3(0.5, 0.5, 0.6), "crate")
			_floor_decal(room, Vector2(0.4, 0.4), Vector3(-1.0, 0, -0.5), "drain")
			spots = [[COLD + Vector3(2.0, 0.05, -2.4), PI], [COLD + Vector3(-2.0, 0.05, 1.0), 0.0]]
			_mark("cold_a", COLD + Vector3(2.0, 0.06, -3.0), LAB)
			_mark("cold_b", COLD + Vector3(-2.8, 0.06, 2.6), LAB)
	_spots["Cold Storage"] = spots
	P.sign(room, Vector3(-1.9, 2.7, 3.97), "sign_cold", 0.3, Vector3(0, 0, -1))
	P.sign(room, Vector3(-3.97, 2.0, 1.8), "chart", 0.55, Vector3(1, 0, 0))
	_light(room, Vector3(0, 3.3, 0.5), Color(0.75, 0.88, 1.0), 1.1, 9.0, true)
	_light(room, Vector3(0, 2.6, -3.3), Color(1.0, 0.6, 0.35), 0.6, 4.0)  # warm light under the old door

	var cam_a := _camera(room, Vector3(3.6, 3.4, 3.6), Vector3(-1.2, 0.5, -1.2), 62.0)
	var cam_b := _camera(room, Vector3(-3.6, 3.4, -3.6), Vector3(1.2, 0.5, 1.4), 62.0)
	_zone(room, "Cold Storage", Vector3(-4, -1, 0), Vector3(4, 4, 4), cam_b)
	_zone(room, "Cold Storage", Vector3(-4, -1, -4), Vector3(4, 4, 0), cam_a)
	_bounds["Cold Storage"] = AABB(COLD + Vector3(-4, -1, -4), Vector3(8, 5, 8))

	_ldoor(room, "Cold Storage", Vector3(0, 0, 3.94), "lab_cold", "b", {"style": "steel"})
	_door(room, Vector3(-3.94, 0, -1.5), STAIRS + Vector3(0, -2.35, -5.0), PI, "Basement Stairs", GATE_LOCK)
	_ldoor(room, "Cold Storage", Vector3(0, 0, -3.94), "cold_ossuary", "a", CRYPT_LOCK)


func _build_crypt() -> void:
	_build_ossuary()
	_build_choir()
	_build_sanctum()




## Where the founding members are kept. Their bones, anyway.
func _build_ossuary() -> void:
	var room := _room_shell("Ossuary", OSSUARY, 8.0, 10.0, "floor_crypt", "wall_crypt", "ceil_stone", "none")
	var stone_at := Vector3.ZERO
	# Skulls in niches along both long walls
	for x in [-3.85, 3.85]:
		for z in [-3.5, -2.0, 2.0, 3.5]:
			P.niche(room, Vector3(x, 1.6, z), Vector3(0.2, 0.5, 0.9), Vector3(-signf(x), 0, 0))
			# a stone lintel and sill frame each one
			for dy in [-0.3, 0.3]:
				D.box(room, Vector3(0.12, 0.1, 1.1), Vector3(x - signf(x) * 0.12, 1.6 + dy, z), D.mat("stone"))
	match _variant("Ossuary", ["fallen", "pillars"]):
		"fallen":
			# A pillar has come down across the room
			var c := Vector3(1.0, 0.4, -0.6)
			_solid(room, Vector3(0.8, 0.8, 4.2), c, 0.7)
			var along := Vector3(sin(0.7), 0, cos(0.7))
			D.cyl(room, 0.36, 3.6, c, D.mat("stone"), 8, -1.0, Vector3(PI / 2, 0.7, 0))
			for e in [-1, 1]:
				D.box(room, Vector3(0.8, 0.8, 0.3), c + along * e * 1.95, D.mat("stone"), Vector3(0, 0.7, 0))
			# its broken stump, and rubble from where it stood
			D.cyl(room, 0.36, 0.7, Vector3(-0.5, 0.35, -2.0), D.mat("stone"), 8)
			for r in [Vector3(-0.1, 0.08, -1.4), Vector3(2.2, 0.06, 0.6), Vector3(0.3, 0.05, 0.9), Vector3(-0.9, 0.07, -1.0)]:
				D.box(room, Vector3(0.22, 0.14, 0.18), r, D.mat("stone_dark"), Vector3(0.3, r.x * 2.0, 0.2))
			stone_at = Vector3(-2.5, 0, -2.6)
			_solid(room, Vector3(0.6, 0.5, 1.5), Vector3(-3.65, 0.25, 1.0))
			P.tomb(room, Vector3(-3.65, 0.25, 1.0), Vector3(0.6, 0.5, 1.5))
			_mark("ossuary_a", OSSUARY + Vector3(-3.6, 0.53, 1.0), LAB_CRYPT)
			_mark("ossuary_b", OSSUARY + Vector3(2.8, 0.06, 3.5), LAB_CRYPT)
		"pillars":
			# Two rows of pillars and a narrow aisle down the middle
			for x in [-1.7, 1.7]:
				for z in [-2.5, 0.0, 2.5]:
					_solid(room, Vector3(0.7, WALL_H, 0.7), Vector3(x, WALL_H / 2, z))
					P.column(room, Vector3(x, WALL_H / 2, z), Vector3(0.7, WALL_H, 0.7))
			stone_at = Vector3(2.8, 0, -3.8)
			_solid(room, Vector3(0.6, 0.5, 1.5), Vector3(3.65, 0.25, 1.2))
			P.tomb(room, Vector3(3.65, 0.25, 1.2), Vector3(0.6, 0.5, 1.5))
			_mark("ossuary_a", OSSUARY + Vector3(3.6, 0.53, 1.2), LAB_CRYPT)
			_mark("ossuary_b", OSSUARY + Vector3(-3.0, 0.06, -3.6), LAB_CRYPT)
	# The cornerstone, with candles left on it
	_solid(room, Vector3(1.2, 1.0, 0.8), stone_at + Vector3(0, 0.5, 0))
	P.cornerstone(room, stone_at + Vector3(0, 0.5, 0), Vector3(1.2, 1.0, 0.8), Vector3(0, 0, 1))
	for x in [-0.4, 0.42]:
		P.candle(room, stone_at + Vector3(x, 1.0, -0.15), 0.18 if x < 0.0 else 0.12)
	var read_at := OSSUARY + stone_at + Vector3(0, 0, 0.9)
	_add_interactable(
		func() -> Vector3: return read_at,
		1.4,
		func() -> String: return "" if GameState.flags.get("read_cornerstone", false) else "Read the cornerstone",
		_read_cornerstone)
	_light(room, Vector3(0, 2.8, 0), Color(1.0, 0.65, 0.35), 1.0, 9.0, true)
	_light(room, stone_at + Vector3(0, 1.8, 1.0), Color(1.0, 0.7, 0.4), 0.6, 3.5)
	# A hanging lamp on a chain, where the main light comes from
	D.cyl(room, 0.012, 1.0, Vector3(0, 3.5, 0), D.mat("iron"), 4)
	D.cyl(room, 0.14, 0.22, Vector3(0, 2.95, 0), D.mat("iron"), 6, 0.08)
	D.cyl(room, 0.06, 0.1, Vector3(0, 2.86, 0), D.flat(Color(1.0, 0.7, 0.35), 2.0), 6)

	var cam_a := _camera(room, Vector3(3.6, 3.4, 4.6), Vector3(-1.0, 0.5, -1.5))
	var cam_b := _camera(room, Vector3(-3.6, 3.4, -4.6), Vector3(1.0, 0.5, 1.5))
	_zone(room, "Ossuary", Vector3(-4, -1, -5), Vector3(4, 4, 0), cam_a)
	_zone(room, "Ossuary", Vector3(-4, -1, 0), Vector3(4, 4, 5), cam_b)
	_bounds["Ossuary"] = AABB(OSSUARY + Vector3(-4, -1, -5), Vector3(8, 5, 10))
	_ldoor(room, "Ossuary", Vector3(0, 0, 4.94), "cold_ossuary", "b", {"style": "crypt"})
	_ldoor(room, "Ossuary", Vector3(0, 0, -4.94), "ossuary_choir", "a", {"style": "crypt"})


func _read_cornerstone() -> void:
	GameState.flags["read_cornerstone"] = true
	if GameState.is_sent("lead_founding"):
		hud.show_message("FELLOWSHIP OF THE QUIET HOUR. FOUNDED 1931 BY FATHER SILAS ASHGROVE. HE WILL KEEP US.", 4.5)
		return
	GameState.add_lead("lead_founding")
	_read_lead("lead_founding")


## The choir that never stops. They don't turn on you unless he tells them to.
func _build_choir() -> void:
	var room := _room_shell("ChoirNave", CHOIR, 10.0, 14.0, "floor_crypt", "wall_crypt", "ceil_stone", "none")
	var spots := []
	match _variant("Choir Nave", ["stalls", "ring"]):
		"stalls":
			# Choir stalls facing each other across the aisle
			for x in [-4.4, 4.4]:
				_solid(room, Vector3(0.8, 0.9, 9.0), Vector3(x, 0.45, -0.5))
				P.stalls(room, Vector3(x, 0.45, -0.5), Vector3(0.8, 0.9, 9.0), Vector3(-signf(x), 0, 0))
			_lectern(room, Vector3(-4.2, 0, -6.0), Vector3(0.6, 1.1, 0.5), Vector3(1, 0, 0))
			_floor_decal(room, Vector2(1.6, 9.0), Vector3(0, 0, -0.5), "runner")
			spots = [[CHOIR + Vector3(-3.3, 0.05, -3.0), -PI / 2], [CHOIR + Vector3(3.3, 0.05, 0.0), PI / 2], [CHOIR + Vector3(-3.3, 0.05, 3.0), -PI / 2],
				[CHOIR + Vector3(3.3, 0.05, -3.0), PI / 2], [CHOIR + Vector3(-3.3, 0.05, 0.0), -PI / 2], [CHOIR + Vector3(3.3, 0.05, 3.0), PI / 2]]
			_mark("choir_a", CHOIR + Vector3(-4.2, 1.13, -6.0), LAB_CRYPT)
			_mark("choir_b", CHOIR + Vector3(4.2, 0.06, 5.8), LAB_CRYPT)
		"ring":
			# The choir stands in a ring around a dry font
			_solid(room, Vector3(1.6, 1.0, 1.6), Vector3(0, 0.5, 0))
			P.font(room, Vector3(0, 0.5, 0), Vector3(1.6, 1.0, 1.6))
			for x in [-2.6, 2.6]:
				for z in [-3.6, 3.6]:
					_solid(room, Vector3(0.7, WALL_H, 0.7), Vector3(x, WALL_H / 2, z))
					P.column(room, Vector3(x, WALL_H / 2, z), Vector3(0.7, WALL_H, 0.7))
			for p in [Vector3(0, 0, -2.2), Vector3(1.9, 0, 1.1), Vector3(-1.9, 0, 1.1), Vector3(0, 0, 2.2), Vector3(1.9, 0, -1.1), Vector3(-1.9, 0, -1.1)]:
				spots.append([CHOIR + p + Vector3(0, 0.05, 0), atan2(p.x, p.z)])
			_mark("choir_a", CHOIR + Vector3(0.5, 1.03, 0.5), LAB_CRYPT)
			_mark("choir_b", CHOIR + Vector3(-4.3, 0.06, -5.8), LAB_CRYPT)
	_spots["Choir Nave"] = spots
	# Red candles along the walls
	for z in [-5.0, 0.0, 5.0]:
		for x in [-4.7, 4.7]:
			_wall_candle(room, Vector3(x, 1.03, z), Vector3(-signf(x), 0, 0))
	# The sigil over both doors
	for z in [-6.97, 6.97]:
		P.sigil(room, Vector3(0, 3.45, z), 0.4, Vector3(0, 0, -signf(z)))
	for z in [-3.0, 3.5]:
		D.cyl(room, 0.012, 0.8, Vector3(0, 3.6, z), D.mat("iron"), 4)
		D.cyl(room, 0.16, 0.24, Vector3(0, 3.1, z), D.mat("iron"), 6, 0.08)
		D.cyl(room, 0.06, 0.1, Vector3(0, 3.0, z), D.flat(Color(1.0, 0.45, 0.3), 2.0), 6)
	_light(room, Vector3(0, 3.0, -3.0), Color(1.0, 0.45, 0.3), 1.0, 9.0, true)
	_light(room, Vector3(0, 3.0, 3.5), Color(1.0, 0.45, 0.3), 0.8, 8.0, true)

	var cam_a := _camera(room, Vector3(4.4, 3.6, 6.6), Vector3(-1.0, 0.4, -2.0), 55.0)
	var cam_b := _camera(room, Vector3(-4.4, 3.6, -6.6), Vector3(1.0, 0.6, 2.5), 55.0)
	_zone(room, "Choir Nave", Vector3(-5, -1, 0), Vector3(5, 4, 7), cam_a)
	_zone(room, "Choir Nave", Vector3(-5, -1, -7), Vector3(5, 4, 0), cam_b)
	_bounds["Choir Nave"] = AABB(CHOIR + Vector3(-5, -1, -7), Vector3(10, 5, 14))
	_ldoor(room, "Choir Nave", Vector3(0, 0, 6.94), "ossuary_choir", "b", {"style": "crypt"})
	_door(room, Vector3(0, 0, -6.94), SANCTUM + Vector3(0, 0.05, 3.9), 0.0, "Ashgrove's Sanctum", puzzles.sanctum_lock())


## Father Ashgrove's study. Always the same: like the last room of a run, it's a set piece.
func _build_sanctum() -> void:
	var room := _room_shell("Sanctum", SANCTUM, 8.0, 10.0, "floor_sanctum", "wall_sanctum", "ceil_plaster_dark", "none")
	# His desk, his typewriter, his newspapers
	_solid(room, Vector3(2.0, 0.9, 0.9), Vector3(0, 0.45, -3.0))
	P.desk(room, Vector3(0, 0, -3.0), Vector3(2.0, 0.9, 0.9), "wood_dark", Vector3(0, 0, -1))
	P.typewriter(room, Vector3(0.5, 0.9, -3.1), Vector3(0, 0, -1))
	P.papers(room, Vector3(-0.5, 0.9, -2.9), 0.15, "newspaper")
	P.papers(room, Vector3(-0.72, 0.92, -3.15), -0.4, "newspaper")
	_desk_lamp(room, Vector3(-0.85, 0.9, -3.3))
	P.candle(room, Vector3(0.9, 0.9, -2.7), 0.14)
	_chair(room, Vector3(0, 0, -4.0), PI, "velvet")
	for x in [-3.6, 3.6]:
		_solid(room, Vector3(0.6, 2.4, 5.0), Vector3(x, 1.2, -1.0))
		P.shelves(room, Vector3(x, 1.2, -1.0), Vector3(0.6, 2.4, 5.0), Vector3(-signf(x), 0, 0), "books", "wood_dark")
	# The sigil, and a red carpet up to the desk
	D.box(room, Vector3(2.0, 0.02, 6.0), Vector3(0, 0.01, 1.0), D.mat("velvet", Vector2(2.0, 6.0)))
	for sx in [-1, 1]:
		D.box(room, Vector3(0.06, 0.022, 6.0), Vector3(sx * 0.97, 0.011, 1.0), D.mat("gold"))
	P.sigil(room, Vector3(0, 2.7, -4.97), 0.9, Vector3(0, 0, 1))
	for x in [-1.44, 1.44]:
		_wall_candle(room, Vector3(x, 1.4, -4.97), Vector3(0, 0, 1))
	P.picture(room, Vector3(-2.4, 2.3, -4.97), Vector2(0.7, 0.9), "portrait", Vector3(0, 0, 1))
	# (The door on the other side of the desk, and the stair behind it, are last_walk.gd's)
	P.clock(room, Vector3(-2.6, 3.0, 4.97), Vector3(0, 0, -1), awake() and GameState.mode != "overturned")   # one minute on, once the story has run
	_light(room, Vector3(0.6, 1.5, -3.0), Color(1.0, 0.75, 0.45), 1.2, 6.0)
	_light(room, Vector3(0, 3.2, 2.5), Color(0.8, 0.4, 0.3), 0.5, 7.0)
	# Once the story has run, he's gone. The newspaper is still on the desk.
	_add_interactable(
		func() -> Vector3: return SANCTUM + Vector3(0, 0, -2.2),
		1.4,
		func() -> String: return "Read the newspaper" if GameState.world("story_printed") else "",
		func() -> void:
			if eggs.paper_lenses_ready():
				await eggs.paper_lenses()   # his photograph, through the Observer's spectacles
				if overturned.can_look():
					overturned.paper_reveal()
			elif overturned.can_look():
				overturned.paper_reveal()   # and what else is in it: the way into the compound turned over
			else:
				hud.show_message("The Courier, folded to the front page. Someone has circled the headline in green ink.", 4.0))

	var cam_a := _camera(room, Vector3(3.4, 3.4, 4.6), Vector3(-0.6, 0.6, -2.0))
	_zone(room, "Ashgrove's Sanctum", Vector3(-4, -1, -5), Vector3(4, 4, 5), cam_a)
	_bounds["Ashgrove's Sanctum"] = AABB(SANCTUM + Vector3(-4, -1, -5), Vector3(8, 5, 10))
	_door(room, Vector3(0, 0, 4.94), CHOIR + Vector3(0, 0.05, -5.9), PI, "Choir Nave", {"style": "crypt"})


## A brass post for a velvet rope. `p` is its foot.
func _stanchion(room: Node3D, p: Vector3) -> void:
	var brass := D.mat("brass")
	D.cyl(room, 0.16, 0.04, p + Vector3(0, 0.02, 0), brass, 8)
	D.cyl(room, 0.03, 0.9, p + Vector3(0, 0.47, 0), brass, 6)
	D.cyl(room, 0.05, 0.06, p + Vector3(0, 0.94, 0), brass, 6, 0.02)


## A velvet rope that sags between two posts.
func _rope(room: Node3D, a: Vector3, b: Vector3) -> void:
	var red := D.mat("velvet")
	var n := maxi(3, int(a.distance_to(b) / 0.5))
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var p0 := a.lerp(b, t0) - Vector3(0, sin(t0 * PI) * 0.18, 0)
		var p1 := a.lerp(b, t1) - Vector3(0, sin(t1 * PI) * 0.18, 0)
		var seg := Node3D.new()
		room.add_child(seg)
		seg.position = (p0 + p1) / 2
		seg.look_at_from_position(seg.position, p1, Vector3.UP if absf((p1 - p0).normalized().y) < 0.99 else Vector3.RIGHT)
		D.box(seg, Vector3(0.04, 0.04, p0.distance_to(p1) + 0.01), Vector3.ZERO, red)


## A rack of monitors against a wall: a steel cabinet, small screens near both ends, bezels
## where the two live feeds hang (0.7 m either side of the middle), a vent and a run of switches.
func _monitor_bank(room: Node3D, pos: Vector3, size: Vector3, front: Vector3, ends: Array) -> void:
	_solid(room, size, pos)
	D.box(room, size, pos, D.mat("steel_dark"))
	var along := Vector3(absf(front.z), 0, absf(front.x))
	var depth := size.x if absf(front.x) > 0.5 else size.z
	var face := pos + front * (depth / 2)
	face.y = 0.0
	var rot := Vector3(0, D.yaw_to(front), 0)
	var thin := func(w: float, h: float, d: float) -> Vector3:
		return Vector3(w, h, d) if along.x > 0.5 else Vector3(d, h, w)
	for o in ends:
		for y in [1.0, 1.9]:
			var key := "crt_rec" if (y > 1.5) == (float(o) > 0.0) else "crt"
			var c: Vector3 = face + along * float(o) + Vector3(0, y, 0)
			D.box(room, thin.call(0.56, 0.46, 0.06), c + front * 0.03, D.mat("plastic_black"))
			D.decal(room, Vector2(0.48, 0.38), c + front * 0.065, D.mat(key, Vector2(0.48, 0.38), Color(0.75, 1.0, 0.82), 0.45), rot)
	for o in [-0.7, 0.7]:
		D.box(room, thin.call(1.12, 0.86, 0.03), face + along * o + Vector3(0, 1.5, 0) + front * 0.004, D.mat("plastic_black"))
	D.decal(room, Vector2(1.2, 0.3), face + Vector3(0, 0.4, 0) + front * 0.005, D.mat("grille", Vector2(1.2, 0.3)), rot)
	D.decal(room, Vector2(2.4, 0.18), face + Vector3(0, 0.82, 0) + front * 0.005, D.mat("telex_keys", Vector2(2.4, 0.18)), rot)


## A drip coffee maker with a glass pot. pos is the counter top under it.
func _coffee_maker(room: Node3D, pos: Vector3) -> void:
	D.box(room, Vector3(0.26, 0.06, 0.26), pos + Vector3(0, 0.03, 0), D.mat("plastic_black"))
	D.box(room, Vector3(0.26, 0.4, 0.08), pos + Vector3(0, 0.2, -0.1), D.mat("plastic_black"))
	D.box(room, Vector3(0.26, 0.1, 0.26), pos + Vector3(0, 0.42, 0), D.mat("plastic_black"))
	D.cyl(room, 0.08, 0.14, pos + Vector3(0, 0.13, 0.03), D.flat(Color(0.20, 0.12, 0.06)), 6)
	D.cyl(room, 0.012, 0.012, pos + Vector3(0.09, 0.07, 0.13), D.flat(Color(1.0, 0.2, 0.1), 2.0), 4)


## A painted decal flat on the floor (a rug, a drain, a stain). pos is on the floor.
func _floor_decal(room: Node3D, size: Vector2, pos: Vector3, key: String, yaw := 0.0) -> void:
	var m := D.cutout(key) if key == "drain" else D.mat(key, Vector2(size.x, size.x) if key == "runner" else size)
	D.decal(room, size, Vector3(pos.x, 0.012, pos.z), m, Vector3(-PI / 2, yaw, 0))


## An iron bracket on a wall with a red candle on it. `front` into the room; pos is the candle's foot.
func _wall_candle(room: Node3D, pos: Vector3, front: Vector3) -> void:
	D.box(room, Vector3(0.14, 0.03, 0.14), pos - Vector3(0, 0.015, 0) - front * 0.03, D.mat("iron"))
	D.box(room, Vector3(0.03, 0.2, 0.03), pos - Vector3(0, 0.12, 0) - front * 0.08, D.mat("iron"))
	P.candle(room, pos, 0.35, "wax_red")
	# old wax run down the wall below it
	D.decal(room, Vector2(0.06, 0.3), pos - Vector3(0, 0.2, 0) - front * 0.095, D.flat(Color(0.45, 0.06, 0.05)), Vector3(0, D.yaw_to(front), 0))


## A wooden lectern with a book open on its slanted top. foot is on the floor; size its box.
func _lectern(room: Node3D, foot: Vector3, size: Vector3, front: Vector3) -> void:
	_solid(room, size, foot + Vector3(0, size.y / 2, 0))
	var w := D.mat("wood_dark")
	D.box(room, Vector3(size.x, 0.08, size.z), foot + Vector3(0, 0.04, 0), w)
	D.box(room, Vector3(0.18, size.y - 0.2, 0.18), foot + Vector3(0, (size.y - 0.2) / 2, 0), w)
	D.box(room, Vector3(size.x, 0.06, size.z) if absf(front.z) > 0.5 else Vector3(size.z, 0.06, size.x), foot + Vector3(0, size.y - 0.08, 0), w, Vector3(-0.35, D.yaw_to(front), 0))
	P.book_open(room, foot + Vector3(0, size.y - 0.04, 0), D.yaw_to(front))


## A green banker's lamp on a desk. pos is the desk top.
func _desk_lamp(room: Node3D, pos: Vector3) -> void:
	D.cyl(room, 0.08, 0.03, pos + Vector3(0, 0.015, 0), D.mat("brass"), 6)
	D.cyl(room, 0.012, 0.3, pos + Vector3(0, 0.16, 0), D.mat("brass"), 4)
	D.box(room, Vector3(0.3, 0.08, 0.12), pos + Vector3(0, 0.33, 0.04), D.flat(Color(0.10, 0.36, 0.20), 0.3))
	D.box(room, Vector3(0.26, 0.02, 0.08), pos + Vector3(0, 0.285, 0.04), D.flat(Color(1.0, 0.88, 0.6), 2.0))


## Every door should be on screen when you walk up to it. For each door whose room camera can't
## see it, add a small zone in front of it with a camera that frames the door and the reporter,
## chosen from the room's corners and wall midpoints. Doors marked `hidden` are left alone.
const DOOR_ZONE_DEPTH := 2.2
const DOOR_ZONE_WIDTH := 2.6

## Runs once the rooms exist: first make sure every room's cameras keep the reporter on screen,
## then make sure every door is in view.
## A room's plan depends only on its layout and its doors, so each is planned once per session and
## reused every night that draws the same.
static var _plan_cache := {}   # "room:layout:place:doors" -> [{box, xform, fov, room}]

func _room_key(room: String) -> String:
	# Random rooms move from night to night, and their doors change walls, so where the room stands
	# and where its doors are is part of the key. (Without the doors, a second night in one sitting
	# could bring back a plan made for another wall, and a door stayed off screen.)
	if not _bounds.has(room):
		return "%s:%s" % [room, _layout.get(room, "")]
	var in_it := PackedStringArray()
	for d in doors:
		if (_bounds[room] as AABB).has_point(d.pos + d.inward * 1.1 + Vector3(0, 0.55, 0)):
			in_it.append(str((d.pos as Vector3).snapped(Vector3.ONE * 0.1)))
	in_it.sort()
	return "%s:%s:%s:%s" % [room, _layout.get(room, ""), (_bounds[room] as AABB).position, ",".join(in_it)]


func _plan_cameras() -> void:
	var todo := {}
	for room in _bounds:
		if not _plan_cache.has(_room_key(room)):
			todo[room] = true
	# Rooms planned before get their cameras back; the rest start from their hand-placed ones
	zones = zones.filter(func(z) -> bool: return todo.has(z.room))
	for room in _bounds:
		if todo.has(room):
			continue
		for z in _plan_cache[_room_key(room)]:
			var cam := Camera3D.new()
			cam.fov = z.fov
			if z.get("lens_mid", false):
				cam.set_meta("lens_mid", true)
			add_child(cam)
			cam.global_transform = z.xform
			zones.append({"box": z.box, "camera": cam, "room": z.room, "directed": z.get("directed", false)})
	if not todo.is_empty():
		await get_tree().physics_frame
		await get_tree().physics_frame
		await _ensure_room_coverage(todo)
		await _ensure_door_views(todo)
		_shot_marks.clear()
		for room in todo:
			_plan_cache[_room_key(room)] = zones.filter(func(z) -> bool: return z.room == room).map(func(z) -> Dictionary:
				return {"box": z.box, "xform": (z.camera as Camera3D).global_transform, "fov": (z.camera as Camera3D).fov, "room": z.room,
					"directed": z.get("directed", false), "lens_mid": (z.camera as Camera3D).has_meta("lens_mid")})
	_current_zone = -1
	_update_camera(true)


# ---------------------------------------------------------------- room coverage

const COVER_STEP := 0.75     # sample a standing spot every 0.75 m
const COVER_NEEDED := 0.95   # a camera must keep you on screen across 95% of its area

## Standing spots on the floor of `room` (not on furniture), optionally limited to `box`.
func _floor_points(room: String, box := AABB(), step := COVER_STEP) -> Array:
	var b: AABB = _bounds[room]
	var out := []
	var floor_y := b.position.y + 1.0
	var space := get_world_3d().direct_space_state
	var x := b.position.x + 0.4
	while x <= b.end.x - 0.4:
		var z := b.position.z + 0.4
		while z <= b.end.z - 0.4:
			if box.size == Vector3.ZERO or (x >= box.position.x and x <= box.end.x and z >= box.position.z and z <= box.end.z):
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, b.end.y - 0.3, z), Vector3(x, b.position.y - 0.5, z))
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					var y: float = hit.position.y
					var on_floor := room == "Basement Stairs" or y < floor_y + 0.2
					if on_floor:
						out.append(Vector3(x, y + 0.05, z))
			z += step
		x += step
	return out


## Share of `points` where `cam` keeps the reporter (chest height) on screen. Gives up (0) as soon
## as it can't reach `least`.
func _coverage(cam: Camera3D, points: Array, least := 0.0) -> float:
	if points.is_empty():
		return 1.0
	var seen := 0
	var spare := int((1.0 - least) * points.size() + 0.001)   # how many spots it can lose
	var into := cam.global_transform.affine_inverse()
	var t := tan(deg_to_rad(cam.fov) / 2.0) * 0.92
	for p: Vector3 in points:
		# Out of the frame is quick to tell; only what's in it needs a ray
		var l := into * (p + Vector3(0, 1.0, 0))
		if l.z < 0.0 and absf(l.y / l.z) <= t and absf(l.x / l.z) <= t * 320.0 / 240.0 and _cam_sees(cam, p + Vector3(0, 1.0, 0)):
			seen += 1
		else:
			spare -= 1
			if spare < 0:
				return 0.0
	return float(seen) / points.size()


func _ensure_room_coverage(only := {}) -> void:
	var i := 0
	while i < zones.size():
		var z: Dictionary = zones[i]
		var room: String = z.room
		if not _bounds.has(room) or not only.has(room):
			i += 1
			continue
		await _breath(0.60 + 0.08 * i / zones.size())
		var pts := _floor_points(room, z.box)
		var clear := lens_clear(z.camera)
		var covers := clear and _coverage(z.camera, pts) >= COVER_NEEDED
		if covers and (z.get("directed", false) or _crowding(z.camera, room) <= CROWDED):
			i += 1
			continue
		if covers:
			# It does its job, but a wall or a shelf fills too much of the picture: take another
			# angle, if there's one that covers the same ground by itself.
			var better: Array = await _plan_box(room, (z.box as AABB).intersection(_bounds[room]), 3)
			if better.size() == 1 and _coverage(better[0].camera, pts) >= COVER_NEEDED and lens_clear(better[0].camera) \
					and _crowding(better[0].camera, room) < _crowding(z.camera, room) - 0.03:
				zones[i] = better[0]
			i += 1
			continue
		var area: AABB = (z.box as AABB).intersection(_bounds[room])
		var replacement: Array = (await _keep_directed(room, area, z.camera, 0)) if clear and z.get("directed", false) else (await _plan_box(room, area, 0))
		zones.remove_at(i)
		for r in replacement:
			zones.insert(i, r)
			i += 1


## A camera placed by hand for the look of a room keeps every part of its area where it can
## see the reporter; only the parts it can't see go to a camera the formula picks.
func _keep_directed(room: String, box: AABB, cam: Camera3D, depth: int) -> Array:
	var pts := _floor_points(room, box)
	if pts.is_empty():
		return []
	if _coverage(cam, pts) >= COVER_NEEDED:
		return [{"box": box.grow(0.01), "camera": cam, "room": room, "directed": true}]
	if depth >= 2:
		return await _plan_box(room, box, 2)
	var half := box
	var other := box
	if box.size.x >= box.size.z:
		half.size.x /= 2.0
		other.size.x /= 2.0
		other.position.x += half.size.x
	else:
		half.size.z /= 2.0
		other.size.z /= 2.0
		other.position.z += half.size.z
	var one: Array = await _keep_directed(room, half, cam, depth + 1)
	return one + (await _keep_directed(room, other, cam, depth + 1))


var _shot_marks := {}   # [room, spot, aim] -> [crowding, share of the room in frame], while planning

## Finds the camera that best keeps the reporter in view across `box`; splits the box in two
## when no single angle covers enough of it.
func _plan_box(room: String, box: AABB, depth: int) -> Array:
	var pts := _floor_points(room, box)
	var room_pts := _floor_points(room)
	var b: AABB = _bounds[room]
	var hall := maxf(b.size.x, b.size.z) / minf(b.size.x, b.size.z) >= 2.2
	var floor_y := b.position.y + 1.0
	var aims := [Vector3(box.get_center().x, floor_y + 0.9, box.get_center().z), Vector3(b.get_center().x, floor_y + 0.9, b.get_center().z)]
	for fx in [0.12, 0.88]:
		for fz in [0.12, 0.88]:
			aims.append(Vector3(b.position.x + b.size.x * fx, floor_y + 0.7, b.position.z + b.size.z * fz))
	var probe := _probe(room)
	# Every angle gets a mark for its picture first, which is quick; then the best of them are
	# checked for walls and furniture in the way, which isn't, until no angle left could win.
	var shots := []
	for spot: Vector3 in _camera_spots(b):
		await _breath(_breath_done)
		var low := spot.y - floor_y < 3.0
		for aim: Vector3 in aims:
			if Vector2(spot.x - aim.x, spot.z - aim.z).length() < 2.0:
				continue
			probe.global_position = spot
			probe.look_at(aim, Vector3.UP)
			var most := _in_frame(probe, pts)
			if most < 0.6:
				continue
			var key := [room, spot, aim]
			if not _shot_marks.has(key):
				_shot_marks[key] = [-1.0, _in_frame(probe, room_pts)]
			var mark: Array = _shot_marks[key]
			var look: float = spot.distance_to(box.get_center()) * 0.05
			look += 0.9 if low and hall else (-0.8 if low else 0.0)
			shots.append([most * 10.0 + mark[1] * 3.0 + look, look, probe.global_transform, mark])
	shots.sort_custom(func(x, y) -> bool: return x[0] > y[0])
	var best: Camera3D = null
	var best_cov := -1.0
	var best_score := -INF
	var best_shot := []
	for s: Array in shots:
		if s[0] <= best_score:
			break
		await _breath(_breath_done)
		probe.global_transform = s[2]
		# What crowds the lens is looked at only now, for the angles that could still win
		if s[3][0] < 0.0:
			s[3][0] = _crowding(probe, room)
		var crowd: float = s[3][0] * 14.0
		if s[0] - crowd <= best_score:
			continue
		# Mostly: keep the reporter on screen here. Then: a picture worth looking at, showing as
		# much of the room as possible.
		# (Every step below can only lower the score, so an angle that has already lost stops
		# there. The plan comes out the same, and a night's first build takes a third less time.)
		var rest: float = s[1] - crowd
		var need := clampf((best_score - rest - s[3][1] * 3.0) / 10.0 - 0.001, 0.0, 1.0)
		var cov := _coverage(probe, pts, need)
		if cov * 10.0 + s[3][1] * 3.0 + rest <= best_score:
			continue
		var score: float = cov * 10.0 + _coverage(probe, room_pts) * 3.0 + rest
		if cov < COVER_NEEDED:
			score -= 4.0 + (COVER_NEEDED - cov) * 40.0   # losing the reporter is worse than any wall
		if score <= best_score:
			continue
		# Never through a pipe or a beam, unless every spot is (then the least covered one)
		if not lens_clear(probe):
			score -= 100.0 + (lens_blocked(probe) + lens_blocked(probe, LENS_MID)) * 10.0
		if score > best_score:
			best_shot = s
			best_cov = cov
			best_score = score
	best = probe
	if not best_shot.is_empty():
		best.global_transform = best_shot[2]
	if best_cov >= COVER_NEEDED or depth >= 3:
		return [{"box": box.grow(0.01), "camera": best, "room": room}]
	best.queue_free()
	# Split along the longer side and plan each half
	var half := box
	var other := box
	if box.size.x >= box.size.z:
		half.size.x /= 2.0
		other.size.x /= 2.0
		other.position.x += half.size.x
	else:
		half.size.z /= 2.0
		other.size.z /= 2.0
		other.position.z += half.size.z
	var one: Array = await _plan_box(room, half, depth + 1)
	return one + (await _plan_box(room, other, depth + 1))


# ---------------------------------------------------------------- door views

func _ensure_door_views(only := {}) -> void:
	var added := []
	var views := []   # [door, where you stand at it, a camera that shows it]
	for d in doors:
		if d.hidden:
			continue
		var stand: Vector3 = d.pos + d.inward * 1.1 + Vector3(0, 0.05, 0)
		var room := _room_at(stand)
		if room == "" or not only.has(room):
			continue
		await _breath(maxf(_breath_done, 0.68))
		# The area in front of the door
		var side := Vector3(d.inward.z, 0, -d.inward.x).abs()
		var center: Vector3 = d.pos + d.inward * (DOOR_ZONE_DEPTH / 2.0)
		var half: Vector3 = side * (DOOR_ZONE_WIDTH / 2.0) + d.inward.abs() * (DOOR_ZONE_DEPTH / 2.0) + Vector3(0, 2.5, 0)
		var box := AABB(center - half, half * 2.0)
		var pts := _floor_points(room, box)
		# Already fine: the cameras that cover this area see the door and keep you on screen
		var ok := true
		for p in pts + [stand]:
			var c := _camera_for(p)
			if c == null or not _cam_sees(c, p + Vector3(0, 1.0, 0)) or not (_cam_sees(c, d.pos + Vector3(0, 1.3, 0) + d.inward * 0.12) or _cam_sees(c, d.pos + Vector3(0, 2.6, 0) + d.inward * 0.12)):
				ok = false
				break
		if ok:
			views.append([d, stand, _camera_for(stand)])
			continue
		var best: Camera3D = null
		var probe := _probe(room)
		var aim: Vector3 = (d.pos + Vector3(0, 1.2, 0)).lerp(stand + Vector3(0, 0.9, 0), 0.35)
		var mid: Vector3 = _bounds[room].get_center()
		# In a small room no ordinary angle may hold both the door and all the floor in front of it:
		# then a wider lens tries.
		for fov: float in [62.0, 72.0, 82.0]:
			var shots := []
			for c: Vector3 in _camera_spots(_bounds[room]):
				await _breath(_breath_done)
				for turn: float in [0.0, 0.2, 0.4]:   # square on the door, or turned a little toward the room
					var at := aim.lerp(Vector3(mid.x, aim.y, mid.z), turn)
					if c.distance_to(at) < 1.5:
						continue
					probe.fov = fov
					probe.global_position = c
					probe.look_at(at, Vector3.UP)
					if _in_frame(probe, pts) < COVER_NEEDED:
						continue
					# Prefer a wide shot from in front of the door rather than beside it, and one that
					# isn't half wall
					var facing: float = (c - (d.pos as Vector3)).normalized().dot(d.inward)
					var low: bool = c.y - _bounds[room].position.y < 4.0
					shots.append([c.distance_to(d.pos) * 0.5 + facing * 2.0 - (0.8 if low else 0.0), probe.global_transform])
			shots.sort_custom(func(x, y) -> bool: return x[0] > y[0])
			var best_at := Transform3D()
			var best_mark := -INF
			for s: Array in shots:
				if s[0] <= best_mark:
					break
				await _breath(_breath_done)
				probe.global_transform = s[1]
				var mark: float = s[0] - _crowding(probe, room) * 16.0
				if mark > best_mark and _door_visible(probe, d, stand) and _coverage(probe, pts) >= COVER_NEEDED and lens_clear(probe):
					best_mark = mark
					best_at = s[1]
					best = probe
			if best != null:
				best.global_transform = best_at
				break
		if best == null:
			probe.queue_free()
			push_warning("No camera in %s can see the door to %s (night %d)" % [room, d.to_room, GameState.night_seed])
			continue
		zones.insert(0, {"box": box, "camera": best, "room": room})
		views.append([d, stand, best])
		added.append(d.to_room)
	# Two doors close together: the later one's camera took the floor in front of the earlier one.
	# Right at the door, its own camera comes first.
	for v: Array in views:
		if v[2] != _camera_for(v[1]) and not _door_visible(_camera_for(v[1]), v[0], v[1]):
			zones.insert(0, {"box": AABB(v[1] - Vector3(0.6, 1.0, 0.6), Vector3(1.2, 5.0, 1.2)), "camera": v[2], "room": _room_at(v[1])})
	_current_zone = -1
	_update_camera(true)


## The style of the door nearest `p` ("lift", "steel", ...), if one is within reach.
func door_style_at(p: Vector3) -> String:
	var best := ""
	var best_d := 2.5
	for d in doors:
		var dd: float = Vector2(p.x - d.pos.x, p.z - d.pos.z).length()
		if dd < best_d and absf(p.y - d.pos.y) < 3.0:
			best_d = dd
			best = str(d.get("style", ""))
	return best


func _room_at(p: Vector3) -> String:
	for room in _bounds:
		if (_bounds[room] as AABB).has_point(p + Vector3(0, 0.5, 0)):
			return room
	return ""


func _camera_for(p: Vector3) -> Camera3D:
	for z in zones:
		if (z.box as AABB).has_point(p + Vector3(0, 0.5, 0)):
			return z.camera
	return null


## A camera to try angles with.
func _probe(room: String) -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = 62.0
	if _lens_mid_room(room):
		cam.set_meta("lens_mid", true)
	add_child(cam)
	return cam


## The share of `points` inside the frame at chest height, whatever stands in the way.
func _in_frame(cam: Camera3D, points: Array) -> float:
	if points.is_empty():
		return 1.0
	var into := cam.global_transform.affine_inverse()
	var t := tan(deg_to_rad(cam.fov) / 2.0)
	var n := 0
	for p: Vector3 in points:
		var l := into * (p + Vector3(0, 1.0, 0))
		if l.z < 0.0 and absf(l.y / l.z) <= t * 0.92 and absf(l.x / l.z) <= t * 1.2267:
			n += 1
	return float(n) / points.size()


## How much of the picture is taken up by things right in front of the camera: 0 when everything
## is a few metres off, 1 when it stares at a wall. The room's own walls count here (they don't in
## lens_blocked): a third of the frame filled with blurred wallpaper is a third wasted.
const CROWDED := 0.16
const CROWD_NEAR := 1.0
const CROWD_FAR := 3.0

func _crowding(cam: Camera3D, room: String) -> float:
	var at := cam.global_position
	var box: AABB = _bounds[room]
	var lo := box.position + Vector3(0, 1.0, 0)
	var hi := Vector3(box.end.x, box.position.y + 1.0 + WALL_H, box.end.z)
	if room == "Basement Stairs":
		lo.y -= 2.5
	var near := _lens_near(_lens_cells, at, CROWD_FAR)
	var b := cam.global_transform.basis.orthonormalized()
	var t := tan(deg_to_rad(cam.fov) / 2.0)
	var sum := 0.0
	for j in 5:
		var ny := 1.0 - (j + 0.5) / 2.5
		for i in 8:
			var nx := (i + 0.5) / 4.0 - 1.0
			var dir := (-b.z + b.x * nx * t * 1.6 + b.y * ny * t).normalized()   # the Deck's wide frame
			var d := INF
			for axis in 3:
				if absf(dir[axis]) > 0.0001:
					d = minf(d, ((hi[axis] if dir[axis] > 0.0 else lo[axis]) - at[axis]) / dir[axis])
			for thing: AABB in near:
				if d <= CROWD_NEAR:
					break
				var hit = thing.intersects_ray(at, dir)
				if hit != null:
					d = minf(d, at.distance_to(hit))
			sum += 1.0 - clampf((d - CROWD_NEAR) / (CROWD_FAR - CROWD_NEAR), 0.0, 1.0)
	return sum / 40.0


## Spots in the room's corners and along its walls, up at the ceiling and at about twice the
## reporter's height.
func _camera_spots(b: AABB) -> Array:
	var out := _spots_at(b, b.position.y + 1.0 + 3.35)
	out.append_array(_spots_at(b, b.position.y + 1.0 + 2.2))
	return out


func _spots_at(b: AABB, y: float) -> Array:
	var out := []
	var x0 := b.position.x + 0.5
	var x1 := b.end.x - 0.5
	var z0 := b.position.z + 0.5
	var z1 := b.end.z - 0.5
	for fx in [0.0, 0.25, 0.5, 0.75, 1.0]:
		out.append(Vector3(lerpf(x0, x1, fx), y, z0))
		out.append(Vector3(lerpf(x0, x1, fx), y, z1))
	for fz in [0.25, 0.5, 0.75]:
		out.append(Vector3(x0, y, lerpf(z0, z1, fz)))
		out.append(Vector3(x1, y, lerpf(z0, z1, fz)))
	return out


## Whether `cam` shows the door (its middle, or at least its frame and lamp) and the reporter
## standing in front of it.
func _door_visible(cam: Camera3D, d: Dictionary, stand: Vector3) -> bool:
	var middle: Vector3 = d.pos + Vector3(0, 1.3, 0) + d.inward * 0.12
	var lamp: Vector3 = d.pos + Vector3(0, 2.6, 0) + d.inward * 0.12
	var who: Vector3 = stand + Vector3(0, 1.0, 0)
	return (_cam_sees(cam, middle) or _cam_sees(cam, lamp)) and _cam_sees(cam, who)


func _cam_sees(cam: Camera3D, p: Vector3) -> bool:
	if cam.is_position_behind(p):
		return false
	# The game renders at 320x240; measure the frame at that size
	var aspect := 320.0 / 240.0
	var local := cam.global_transform.affine_inverse() * p
	if local.z >= 0.0:
		return false
	var t := tan(deg_to_rad(cam.fov) / 2.0)
	var ny := (local.y / -local.z) / t
	var nx := (local.x / -local.z) / (t * aspect)
	if absf(nx) > 0.92 or absf(ny) > 0.92:
		return false
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, p)
	# Only the building counts: people move, the walls don't
	var skip: Array[RID] = []
	if player != null:
		skip.append(player.get_rid())
	for r in residents:
		if is_instance_valid(r):
			skip.append(r.get_rid())
	q.exclude = skip
	var hit := space.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(p) < 0.35


# ---------------------------------------------------------------- clear lenses

## A camera mounted beside a cable tray, a pipe or a beam sees it as a huge flat shape across
## the frame and hides the room behind it (v0.9.28: the Service Tunnel's camera sat 13 cm from
## its cable tray, which covered half the screen). Anything drawn closer than LENS_NEAR in front
## of a camera may cover at most LENS_BLOCKED of its frame, anything closer than LENS_MID at most
## LENS_MID_BLOCKED, and no camera may sit inside anything. The room's own floor, walls and ceiling
## don't count: a camera in a corner always has two walls beside it.
const LENS_NEAR := 1.0
const LENS_BLOCKED := 0.03
const LENS_MID := 2.0
const LENS_MID_BLOCKED := 0.2
const LENS_CELL := 4.0
var _lens_cells := {}   # Vector2i cell -> [AABB] of what is drawn there (room shells left out)
var _lens_solids := {}  # the same for every drawn box, shells too: a camera never sits inside one


## Notes where everything in the building is drawn, before the rooms' meshes are merged.
## People and monsters move, so they are left out.
func _lens_index() -> void:
	_lens_cells.clear()
	_lens_solids.clear()
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or _lens_skip(mi):
			continue
		var box: AABB = mi.global_transform * mi.mesh.get_aabb()
		if box.size.length() > 200.0:
			continue   # the sky and the ground outside
		# The room's own floor, ceiling and walls (see _room_shell)
		var shell := mi.get_parent() != null and mi.get_parent().has_meta("lens_shell")
		for cx in range(floori(box.position.x / LENS_CELL), floori(box.end.x / LENS_CELL) + 1):
			for cz in range(floori(box.position.z / LENS_CELL), floori(box.end.z / LENS_CELL) + 1):
				var k := Vector2i(cx, cz)
				if not shell:
					if not _lens_cells.has(k):
						_lens_cells[k] = []
					(_lens_cells[k] as Array).append(box)
				if not _lens_solids.has(k):
					_lens_solids[k] = []
				(_lens_solids[k] as Array).append(box)


func _lens_skip(n: Node) -> bool:
	var p := n.get_parent()
	while p != null and p != self:
		if p is CharacterBody3D:
			return true
		p = p.get_parent()
	return false


func _lens_near(index: Dictionary, at: Vector3, reach: float) -> Array:
	var out := []
	var seen := {}
	for cx in range(floori((at.x - reach) / LENS_CELL), floori((at.x + reach) / LENS_CELL) + 1):
		for cz in range(floori((at.z - reach) / LENS_CELL), floori((at.z + reach) / LENS_CELL) + 1):
			for box in index.get(Vector2i(cx, cz), []):
				if seen.has(box):
					continue
				seen[box] = true
				if (box as AABB).grow(reach).has_point(at):
					out.append(box)
	return out


## The share of `cam`'s frame covered by something drawn closer than `reach`; 1.0 when the
## camera sits inside something.
func lens_blocked(cam: Camera3D, reach := LENS_NEAR) -> float:
	var at := cam.global_position
	for box: AABB in _lens_near(_lens_solids, at, 0.0):
		# Nothing thinner than 4 cm (a poster, a stain, a pane) has an inside to be in
		if minf(box.size.x, minf(box.size.y, box.size.z)) > 0.04 and box.grow(-0.02).has_point(at):
			return 1.0
	var near := _lens_near(_lens_cells, at, reach)
	if near.is_empty():
		return 0.0
	var b := cam.global_transform.basis.orthonormalized()
	var t := tan(deg_to_rad(cam.fov) / 2.0)
	var aspect := 320.0 / 240.0
	var hit := 0
	var total := 0
	for j in 12:
		var ny := 1.0 - (j + 0.5) / 6.0
		for i in 16:
			var nx := (i + 0.5) / 8.0 - 1.0
			var dir := (-b.z + b.x * nx * t * aspect + b.y * ny * t).normalized()
			total += 1
			for box in near:
				var d = (box as AABB).intersects_ray(at, dir)
				if d != null and at.distance_to(d) < reach:
					hit += 1
					break
	return float(hit) / total


## The middle distance only counts for cameras the game places by formula (marked "lens_mid"):
## a shot set up by hand, like the one looking up the basement stairs, may frame things up close.
## On the basement stairs the steps you walk on fill the near frame of every angle, so there the
## middle distance doesn't count.
func _lens_mid_room(room: String) -> bool:
	return room != "Basement Stairs"


func lens_clear(cam: Camera3D) -> bool:
	if lens_blocked(cam) > LENS_BLOCKED:
		return false
	return not cam.has_meta("lens_mid") or lens_blocked(cam, LENS_MID) <= LENS_MID_BLOCKED


## Marked spots: each hand-built layout puts its spots on its own furniture (see `_mark`), and
## what sits on them changes every night. These are the spots in the rooms that never change. `needs` lists the locked doors between the front door and
## the spot, so keys can always be placed where they can be reached: every night is finishable.
const LOCK_RECORDS := "door_records_open"
const LOCK_INFIRMARY := "door_infirmary_open"
const MARKERS := [
	{"id": "stairs_landing", "pos": STAIRS + Vector3(1.2, -2.34, -5.0), "needs": [LOCK_RECORDS]},
]


## Where the revolver can be: the item spots of two rooms that are never locked, one off each side
## of the Foyer. Between them they have five spots, more than anything placed before it can take.
const GUN_ROOMS := ["welcome_", "dorm_"]


func _spawn_pickups() -> void:
	for p in _annex_pickups:
		_pickup(p[0], p[1])   # set where the annex put them, every night alike
	if endgame.shuffled_pickups():
		return   # the Randomizer places everything its own way
	var free := markers.duplicate()
	var r := GameState.rng("items")
	# Everything is always drawn in the same order, including chances and things that won't
	# appear, so a resumed night rebuilds exactly as it was.
	# `sure`: what the spot has to be on top of `ok`. One that isn't is drawn again from a stream of
	# its own, so on every other night nothing placed after it moves.
	var place := func(id: String, ok: Callable, show: bool, sure := Callable()) -> void:
		var pool := free.filter(ok)
		var m = GameState.pick("items", pool)
		if m == null:
			return
		if sure.is_valid() and not sure.call(m) and pool.any(sure):
			m = GameState.pick("items_again", pool.filter(sure))
		free.erase(m)
		if show:
			_pickup(id, m.pos)
			Recorder.placed[id] = m.id
	var no_locks := func(m) -> bool: return m.needs.is_empty()
	var not_behind := func(lock: String) -> Callable:
		return func(m) -> bool: return not m.needs.has(lock)
	var only_ids := func(prefix: String) -> Callable:
		return func(m) -> bool: return (m.id as String).begins_with(prefix)
	var chance := func(p: float) -> bool: return r.randf() < p
	# Weapons and supplies stay out of the crypt; the old evidence stays upstairs.
	var above_crypt: Callable = not_behind.call(LOCK_CRYPT)
	var upstairs: Callable = not_behind.call("lab")
	var lab_open := func(m) -> bool: return m.needs.has("lab") and not m.needs.has(LOCK_MONITOR) and not m.needs.has(LOCK_CRYPT)

	# Not in a room behind an hour key's door. The notebook says the keycard is in one of the lab's
	# open rooms, and through v0.9.52, on about one night in eight, it wasn't.
	var hour_flags := []
	for k in GameState.HourKeys.KEYS:
		for d in GameState.HourKeys.KEYS[k].opens:
			hour_flags.append(d.flag)
	var hour_free := func(m) -> bool: return not (m.needs as Array).any(func(f) -> bool: return hour_flags.has(f))

	# Keys first: the Records key outside every lock; the infirmary key outside the infirmary;
	# the keycard in the open part of the lab; the crypt key on the Observer's desk.
	# Once a door is open for good, its key isn't needed (or placed).
	place.call("key_east", no_locks, not GameState.world(LOCK_RECORDS))
	# The infirmary key is in the chapel's reliquary now (the hymn board opens it). Its spot is
	# still drawn, so everything placed after it lands where it always did for this seed.
	place.call("key_infirmary", not_behind.call(LOCK_INFIRMARY), false)
	place.call("key_keycard", lab_open, not GameState.world(LOCK_MONITOR) and not bath.holds_card(), hour_free)
	place.call("key_crypt", only_ids.call("monitor_desk"), not GameState.world(LOCK_CRYPT))
	# The hour keys, each in its own region's random rooms, on a spot made for a key, never
	# behind its own doors or a later key's (so every night can be finished in order)
	var hk: Dictionary = GameState.HourKeys.KEYS
	var later_flags := []
	var order: Array = hk.keys()
	for i in range(order.size() - 1, -1, -1):
		var k: String = order[i]
		for d in hk[k].opens:
			later_flags.append(d.flag)
		var ids: Array = random_rooms.values().filter(func(x) -> bool: return x.region == hk[k].found_in).map(func(x) -> String: return x.id)
		var in_region := func(m) -> bool:
			return ids.any(func(id) -> bool: return (m.id as String).begins_with(id + "_")) and not (m.needs as Array).any(func(f) -> bool: return later_flags.has(f))
		var key_spot := func(m) -> bool: return (m.id as String).ends_with("_key") and in_region.call(m)
		var show: bool = not GameState.has_item(k)
		var anywhere_in_region := func(m) -> bool:
			return ids.any(func(id) -> bool: return (m.id as String).begins_with(id + "_"))
		if free.any(key_spot):
			place.call(k, key_spot, show)
		elif free.any(in_region):
			place.call(k, in_region, show)
		else:
			# Never drop an hour key: a night without one can't be finished
			push_warning("No spot for %s in the %s tonight; putting it anywhere in the region" % [k, hk[k].found_in])
			place.call(k, anywhere_in_region if free.any(anywhere_in_region) else no_locks, show)
	# The most constrained things go next, while their spots are still free.
	var unsent := func(id: String) -> bool: return not GameState.is_sent(id) or GameState.flags.get("picked_" + id, false)
	place.call("lead_batch", only_ids.call("infirmary_"), unsent.call("lead_batch"))
	place.call("lead_tapes", only_ids.call("monitor_"), unsent.call("lead_tapes"))
	place.call("lead_trial", only_ids.call("ward_"), unsent.call("lead_trial"))
	# Something to fight with is always within reach; the rest is luck.
	place.call("pipe", no_locks, true)
	var axe: bool = chance.call(0.5)
	var well_supplied: bool = chance.call(0.35)
	var rounds: int = (1 + int(chance.call(0.5))) if well_supplied else int(chance.call(0.25))
	var extra_oil: bool = chance.call(0.35)
	place.call("fire_axe", above_crypt, axe and not awake())
	# The revolver is in the house every night, in the Welcome Hall or the Dormitory: which one is
	# luck, that it's there isn't (Jaime, Dec 26: "Add the revolver"). Through v0.9.52 it turned up on
	# about one night in three, and on the others the rounds found before the crypt had no gun.
	var gun_rooms: Array = GUN_ROOMS.duplicate()
	if GameState.rng("gun_room").randf() < 0.5:
		gun_rooms.reverse()
	for prefix in gun_rooms:
		var in_gun_room: Callable = only_ids.call(prefix)
		if free.any(in_gun_room):
			place.call("revolver", above_crypt, true, in_gun_room)
			break
	for i in 2:
		place.call("rounds#%d" % i, above_crypt, i < rounds)
	place.call("lamp_oil", above_crypt, true)
	place.call("lamp_oil#2", above_crypt, extra_oil)
	place.call("bandages", above_crypt, true)
	# Each region's garden room keeps its healing together, as Resident Evil's herb gardens do
	for region in Regions.REGIONS:
		var ids: Array = random_rooms.values().filter(func(r) -> bool: return r.region == region).map(func(r) -> String: return r.id)
		var garden := func(m) -> bool:
			return (m.id as String).contains("_garden") and ids.any(func(id) -> bool: return (m.id as String).begins_with(id + "_"))
		place.call("bandages#g_" + region, garden, true)
		place.call("bandages#g2_" + region, garden, chance.call(0.5))
	# The lab is a long way from anything; there's always a little help down there.
	place.call("bandages#2", lab_open, true)
	place.call("rounds#2", lab_open, chance.call(0.4))
	if awake():
		# A fight every night now: the compound leaves you something to fight with.
		place.call("fire_axe", above_crypt, true)
		place.call("revolver", above_crypt, false)   # it's in the house already; the spot is still drawn
		for id in ["rounds#3", "rounds#4", "lamp_oil#3", "bandages#3"]:
			place.call(id, no_locks, true)
		for id in ["rounds#5", "lamp_oil#4"]:
			place.call(id, lab_open, true)
	# Evidence the office doesn't have yet. Sent leads don't come back.
	for id in ["lead_code", "lead_ledger", "lead_benefactors", "lead_reel"]:
		place.call(id, upstairs, unsent.call(id))
	# The tonic, sealed, where the Fellowship keeps it: placed last so it changes nothing before it
	place.call("tonic", lab_open, chance.call(0.5) or awake())
	_free_markers = free
	endgame.place_pickups()   # ink ribbons (Hardcore), the Clock Hand (endgame)


## The things you combine by hand (scripts/combine.gd): iodine for bandages, tape for a weapon's
## grip. Placed after everything else, on spots nothing took tonight, from a stream of their own,
## so nothing placed before them moves.
func _spawn_combine_parts() -> void:
	var r := GameState.rng("combine_items")
	var taken: Array = eggs._used if eggs else []
	var free := _free_markers.filter(func(m) -> bool:
		return not taken.has(m) and not (m.id as String).ends_with("_key"))
	var place := func(id: String, ok: Callable, show: bool) -> void:
		var pool := free.filter(ok)
		if pool.is_empty():
			return
		var m = pool[r.randi_range(0, pool.size() - 1)]
		free.erase(m)
		_free_markers.erase(m)
		if show:
			_pickup(id, m.pos)
			Recorder.placed[id] = m.id
	var open := func(m) -> bool: return (m.needs as Array).is_empty()
	var above_crypt := func(m) -> bool: return not (m.needs as Array).has(LOCK_CRYPT)
	place.call("iodine", above_crypt, true)
	place.call("iodine#2", above_crypt, r.randf() < 0.5)
	place.call("friction_tape", open, true)
	place.call("friction_tape#2", above_crypt, r.randf() < 0.4)


## The satchel (two more slots): somewhere in the open part of the lab, where the staff left their
## things, so it comes about halfway through the night. On a spot nothing took tonight, from a
## stream of its own, so nothing placed before it moves. Anywhere in the Randomizer. Once the
## compound has kept it (a reporter saved at a typewriter wearing it) it isn't put out again, but
## its spot is still taken, so nothing placed after it moves either (a paused night comes back
## the same even when the save that paused it is the one that kept the satchel).
func _spawn_satchel() -> void:
	var r := GameState.rng("satchel")
	var taken: Array = eggs._used if eggs else []
	var pool := _free_markers.filter(func(m) -> bool:
		if taken.has(m) or (m.id as String).ends_with("_key"):
			return false
		if GameState.mode == "randomizer":
			return true
		var needs: Array = m.needs
		return needs.has("lab") and not needs.has(LOCK_MONITOR) and not needs.has(LOCK_CRYPT))
	if pool.is_empty():
		return   # no lab tonight (the demo): no satchel
	var m = pool[r.randi_range(0, pool.size() - 1)]
	_free_markers.erase(m)
	if GameState.satchel_kept():
		return   # already worn: every reporter since the one who kept it has the two slots
	_pickup("satchel", m.pos)
	Recorder.placed["satchel"] = m.id


## Down past the gate, before the Choir Nave: a revolver (its rounds, if you have one already),
## a box of rounds, a box of shells and a can of lamp oil, so whoever reaches the choir has
## enough to put them all down and keep them down (v0.9.41, Jaime: "There needs to be more
## enemies in this room. The player needs to have enough weapons to take them all out").
## On spots nothing took tonight in the rooms behind the crypt door, from a stream of its own,
## so nothing placed before it moves. Not in the Randomizer, which places everything anywhere.
const CRYPT_CACHE := ["revolver#crypt", "rounds_box#crypt", "shells_box#crypt", "lamp_oil#crypt"]
func _spawn_crypt_cache() -> void:
	if GameState.mode == "randomizer":
		return
	var r := GameState.rng("crypt_cache")
	var taken: Array = eggs._used if eggs else []
	var pool := _free_markers.filter(func(m) -> bool:
		return not taken.has(m) and not (m.id as String).ends_with("_key") and (m.needs as Array).has(LOCK_CRYPT))
	for id: String in CRYPT_CACHE:
		if pool.is_empty():
			return   # no crypt tonight (the demo)
		var m = pool[r.randi_range(0, pool.size() - 1)]
		pool.erase(m)
		_free_markers.erase(m)
		_pickup(id, m.pos)
		Recorder.placed[id] = m.id


## A gun rack on a wall of a random room (the Grounds' safe rooms put one up). `local_pos` is
## where the gun hangs, `turn` how its model is turned to stand in the pegs.
func add_gun_rack(c: Dictionary, local_pos: Vector3, turn: Vector3) -> void:
	gun_racks.append({"pos": (c.center as Vector3) + local_pos, "turn": turn, "room": c.name, "needs": c.needs})


## The shotgun and its shells. The shotgun hangs on the gun rack in the Grounds' safe room (the
## Gatehouse or the Groundskeeper's Cottage, whichever came tonight): out past the Vespers door,
## halfway through the night's route. Shells are scattered on spots nothing else took, from a
## stream of their own, so nothing placed before them moves (a paused night comes back the same).
## In the Randomizer the shotgun is anywhere too.
func _spawn_shotgun() -> void:
	var r := GameState.rng("shotgun")
	var taken: Array = eggs._used if eggs else []
	var free := _free_markers.filter(func(m) -> bool:
		return not taken.has(m) and not (m.id as String).ends_with("_key"))
	var place := func(id: String, ok: Callable, show: bool) -> void:
		var pool := free.filter(ok)
		if pool.is_empty():
			return
		var m = pool[r.randi_range(0, pool.size() - 1)]
		free.erase(m)
		_free_markers.erase(m)
		if show:
			_pickup(id, m.pos)
			Recorder.placed[id] = m.id
	var grounds_ids: Array = random_rooms.values().filter(func(x) -> bool: return x.region == "grounds").map(func(x) -> String: return x.id)
	var grounds := func(m) -> bool: return grounds_ids.any(func(id) -> bool: return (m.id as String).begins_with(id + "_"))
	var anywhere := func(_m) -> bool: return true
	var above_crypt := func(m) -> bool: return not (m.needs as Array).has(LOCK_CRYPT)
	var lab_open := func(m) -> bool: return (m.needs as Array).has("lab") and not (m.needs as Array).has(LOCK_MONITOR) and not (m.needs as Array).has(LOCK_CRYPT)
	var chance := func(p: float) -> bool: return r.randf() < p
	if GameState.mode == "randomizer":
		place.call("shotgun", anywhere, true)
		place.call("shells", anywhere, true)
		place.call("shells#2", anywhere, true)
		place.call("shells_box", anywhere, chance.call(0.3))
		return
	if not gun_racks.is_empty():
		var rack: Dictionary = gun_racks[0]
		_pickup("shotgun", rack.pos, rack.turn)
		Recorder.placed["shotgun"] = rack.room
	else:
		place.call("shotgun", grounds, true)   # no rack tonight (shouldn't happen): somewhere outside
	# Two shells come in it. A few more: always some out in the Grounds, more on luck further on.
	var more: bool = chance.call(0.5)
	var further: bool = chance.call(0.35)
	var boxed: bool = chance.call(0.2)
	place.call("shells", grounds, true)
	place.call("shells#2", lab_open, more)
	place.call("shells#3", above_crypt, further)
	place.call("shells_box", func(m) -> bool: return grounds.call(m) or lab_open.call(m), boxed)
	if awake():
		# A fight every night now: there are always shells to go with it
		place.call("shells#4", above_crypt, true)
		place.call("shells#5", lab_open, true)


## Who is where tonight. Each room has a few spots and a chance; the hallway always has someone.
const CAST := [
	{"id": "hall", "kind": "member", "room": "East Hallway", "chance": 1.0, "threshold": 1, "turn": "He stops smiling.", "spots": "East Hallway"},
	{"id": "benefactor", "kind": "benefactor", "room": "Welcome Hall", "chance": 0.6, "threshold": 99, "turn": "", "spots": "Welcome Hall"},
	{"id": "chapel", "kind": "worshipper", "room": "Chapel", "chance": 0.7, "threshold": 2, "turn": "She stops counting.", "spots": "Chapel"},
	{"id": "nurse", "kind": "nurse", "room": "Infirmary", "chance": 0.7, "threshold": 2, "turn": "\"It's time for your dose.\"", "spots": "Infirmary"},
	{"id": "sleeper_a", "kind": "sleeper", "room": "Dormitory", "chance": 1.0, "threshold": 1, "turn": "He swings his legs off the bunk.", "spots": "Dormitory"},
	{"id": "sleeper_b", "kind": "sleeper", "room": "Dormitory", "chance": 0.5, "threshold": 1, "turn": "Someone in the bunks sits up.", "spots": "Dormitory"},
	# Below. A string for "spots" means: wherever tonight's layout of that room put them.
	{"id": "subject_a", "kind": "subject", "room": "Trial Ward", "chance": 1.0, "threshold": 1, "turn": "The strap gives.", "spots": "Trial Ward"},
	{"id": "subject_b", "kind": "subject", "room": "Trial Ward", "chance": 0.6, "threshold": 1, "turn": "She pulls the drip out of her arm.", "she": true, "spots": "Trial Ward"},
	{"id": "observer", "kind": "observer", "room": "Monitor Room", "chance": 1.0, "threshold": 99, "turn": "", "spots": "Monitor Room"},
	{"id": "former", "kind": "reporter", "room": "Cold Storage", "chance": 0.7, "threshold": 2, "turn": "\"He's going to love what you write.\"", "spots": "Cold Storage", "when": "former"},
	# Below the gate, the Kept who can't see: walk past them quietly
	{"id": "listener_a", "kind": "listener", "room": "Ossuary", "chance": 1.0, "threshold": 0, "turn": "", "spots": [
		[OSSUARY + Vector3(-2.6, 0.05, -0.8), PI / 2], [OSSUARY + Vector3(2.6, 0.05, 3.2), -PI / 2]]},
	{"id": "listener_b", "kind": "listener", "room": "Ossuary", "chance": 0.5, "threshold": 0, "turn": "", "she": true, "spots": [
		[OSSUARY + Vector3(-2.6, 0.05, -0.8), PI / 2], [OSSUARY + Vector3(2.6, 0.05, 3.2), -PI / 2]]},
	{"id": "choir_a", "kind": "choir", "room": "Choir Nave", "chance": 1.0, "threshold": 99, "turn": "The singing stops.", "she": true, "spots": "Choir Nave"},
	{"id": "choir_b", "kind": "choir", "room": "Choir Nave", "chance": 1.0, "threshold": 99, "turn": "The singing stops.", "spots": "Choir Nave"},
	{"id": "choir_c", "kind": "choir", "room": "Choir Nave", "chance": 1.0, "threshold": 99, "turn": "The singing stops.", "she": true, "spots": "Choir Nave"},
	{"id": "founder", "kind": "founder", "room": "Ashgrove's Sanctum", "chance": 1.0, "threshold": 99, "turn": "", "spots": [
		[SANCTUM + Vector3(0, 0.05, -3.9), PI]], "when": "unprinted"},
	# The Tireless, from Perennial's endurance trial. Its lair is Cold Storage. Once the gate is
	# open for good, they come up the stairs: one waits in the East Hallway on every night after.
	{"id": "tireless_a", "kind": "tireless", "room": "Cold Storage", "chance": 1.0, "threshold": 0, "turn": "", "spots": "Cold Storage"},
	{"id": "tireless_b", "kind": "tireless", "room": "East Hallway", "chance": 1.0, "threshold": 0, "turn": "", "spots": "East Hallway", "when": "gate"},
	# The Keeper: one of him, waiting out of the world until he comes for you (see keeper.gd)
	{"id": "keeper", "kind": "keeper", "room": "Foyer", "chance": 1.0, "threshold": 0, "turn": "", "spots": [[KEEPER_SCRIPT.PARK, 0.0]]},
	# Once the story has run, more of the Kept are up and about.
	{"id": "hall_b", "kind": "member", "room": "East Hallway", "chance": 1.0, "threshold": 0, "turn": "She stops smiling.", "she": true, "spots": "East Hallway", "when": "printed"},
	{"id": "welcome", "kind": "member", "room": "Welcome Hall", "chance": 1.0, "threshold": 0, "turn": "\"You're the one who wrote about us.\"", "spots": "Welcome Hall", "when": "printed"},
	{"id": "chapel_b", "kind": "worshipper", "room": "Chapel", "chance": 1.0, "threshold": 0, "turn": "She stops counting.", "she": true, "spots": "Chapel", "when": "printed"},
	{"id": "nurse_b", "kind": "nurse", "room": "Infirmary", "chance": 1.0, "threshold": 0, "turn": "\"Sleeve up.\"", "spots": "Infirmary", "when": "printed"},
	{"id": "tireless_c", "kind": "tireless", "room": "Lab Corridor", "chance": 1.0, "threshold": 0, "turn": "", "spots": [
		[LAB_HALL + Vector3(0, 0.05, 6.5), PI], [LAB_HALL + Vector3(0, 0.05, -6.5), 0.0]], "when": "printed"},
	# v0.9.41: a fuller choir before the Sanctum, five or six of them (the awake nights' pack
	# brings its own, endgame.gd). Last in the list, so every draw above stays what it was.
	{"id": "choir_f", "kind": "choir", "room": "Choir Nave", "chance": 1.0, "threshold": 99, "turn": "The singing stops.", "spots": "Choir Nave", "when": "calm"},
	{"id": "choir_g", "kind": "choir", "room": "Choir Nave", "chance": 1.0, "threshold": 99, "turn": "The singing stops.", "she": true, "spots": "Choir Nave", "when": "calm"},
	{"id": "choir_h", "kind": "choir", "room": "Choir Nave", "chance": 0.6, "threshold": 99, "turn": "The singing stops.", "spots": "Choir Nave", "when": "calm"},
	# June Hadley, in whichever bed the ward's others left; or, once nobody has said her name for too
	# many nights, in the Nave with the rest (june.gd). Where she sings, choir_h stands aside for her.
	{"id": "june", "kind": "june", "room": "Trial Ward", "chance": 1.0, "threshold": 99, "turn": "Subject 13 is out of her bed.", "she": true, "spots": "Trial Ward", "when": "june"},
	{"id": "choir_june", "kind": "choir", "room": "Choir Nave", "chance": 1.0, "threshold": 99, "turn": "The singing stops.", "she": true, "spots": "Choir Nave", "when": "june_sings"},
]

const TALK := {
	"member": {
		"notice": ["\"Visiting hours ended when the clocks did. Everyone's downstairs for the meeting.\"", "He keeps smiling. He hasn't blinked once."],
		"talk": ["You: \"Excuse me. I'm with the Courier. I'm looking for whoever's in charge.\"", "He turns around slowly. \"Everyone is in charge. Everyone is downstairs.\"", "\"You should be downstairs too. Don't go into the Records Room.\" He hasn't blinked once."],
	},
	"benefactor": {
		"notice": [],
		"talk": ["\"You're not a member. You're certainly not one of us.\" He straightens a gold pin.", "\"We don't take the general tonic, you understand. Ours is drawn by hand.\"", "\"The Founder dines with us on Sundays. He's looking wonderfully well.\""],
	},
	"worshipper": {
		"notice": ["She's kneeling toward the altar, whispering a count. She doesn't stop.", "\"It's the Quiet Hour. You should kneel.\""],
		"talk": ["You: \"Excuse me. Who's in charge here?\"", "\"He is.\" She points at the speakers without looking up. \"He'll speak soon.\"", "\"You should kneel.\" She's standing now."],
	},
	"nurse": {
		"notice": ["\"Visiting hours are over. Are you here for your dose?\"", "She's already filling a syringe. It's green."],
		"talk": ["You: \"I'm not a patient. I'm a reporter.\"", "\"Everyone's a patient.\" She taps the syringe. \"Sleeve up.\""],
	},
	"sleeper": {"notice": [], "talk": []},
	"subject": {"notice": [], "talk": []},
	"june": {"notice": [], "talk": []},   # june.gd
	"listener": {"notice": [], "talk": []},
	"tireless": {"notice": [], "talk": []},
	"keeper": {"notice": [], "talk": []},
	"observer": {
		"notice": ["\"Please stay where the camera can see you.\" He doesn't look up from the screens."],
		"talk": [],  # written when he's placed: he knows who you are
	},
	"reporter": {"notice": [], "talk": []},  # written when placed: they know who you are
	"choir": {
		"notice": [],
		"talk": ["The singer doesn't stop. The eyes follow you all the way across the room.", "Up close you can hear the words. It's your name. They're singing your name."],
	},
	"founder": {"notice": [], "talk": []},  # he has a conversation of his own
}


func _spawn_residents() -> void:
	var r := GameState.rng("residents")
	var taken := []
	for c in CAST:
		var here: bool = r.randf() < float(c.chance) or (awake() and c.kind not in AWAKE_CALM)
		var spots: Array = c.spots if c.spots is Array else _spots.get(c.spots, [])
		spots = spots.filter(func(s) -> bool: return not taken.has(s))
		var spot = GameState.pick("residents", spots)
		match c.get("when", ""):
			"former": here = (here or GameState.last_carried_waiting()) and int(GameState.meta.reporter) > 1
			"unprinted": here = here and not GameState.world("story_printed")
			"printed": here = here and awake()
			"gate": here = here and GameState.world(LOCK_GATE)
			"calm": here = here and not awake() and not (c.id == "choir_h" and GameState.june() == 0)
			"june": here = GameState.june() > 0 and GameState.mode != "overturned"
			"june_sings": here = GameState.june() == 0 and not awake() and GameState.mode != "overturned"
		if c.id == "june" and spot != null and not here and GameState.mode != "overturned":
			_june_bed(spot[0])
		if not here or spot == null:
			continue
		taken.append(spot)
		_spawn_resident(c, spot[0], spot[1])
		await _breath(minf(_breath_done + 0.002, 0.80))
	endgame.spawn_extras()   # the Penitent, the Mimics, the loose choir, the Shepherd


## The bed June Hadley isn't in any more, and what she left on the wall by it.
func _june_bed(at: Vector3) -> void:
	_add_interactable(func() -> Vector3: return at, 1.7,
		func() -> String: return "Look at the empty bed",
		func() -> void:
			GameState.log_event("june_bed", {})
			_say(story.line("june.gone") if story else ""))


## Who the random rooms hold tonight: each region's own Kept, in the rooms tagged for a fight,
## about as often as Resident Evil's rooms hold an enemy on first entry (regions.gd ENEMIES).
func _spawn_wanderers() -> void:
	var r := GameState.rng("wanderers")
	var names: Array = random_rooms.keys()
	names.sort()
	for name_ in names:
		var info: Dictionary = random_rooms[name_]
		if info.has("annex_of"):
			continue   # nobody waits in an annex, and it draws nothing from the night's streams
		var spec: Dictionary = Regions.ENEMIES.get(info.region, {})
		var chance: float = float(spec.get("chance", 0.0))
		if "corridor" in info.tags:
			chance += float(spec.get("corridor_bonus", 0.0))
		var roll := r.randf()
		var she := r.randf() < 0.5
		var spot = GameState.pick("wanderers", _spots.get(name_, []))
		var here: bool = ("combat" in info.tags and roll < chance) or (awake() and "combat" in info.tags)
		if not here or spot == null:
			continue
		var kind: String = spec.get("kind", "member")
		var c := {"id": "wander_" + str(info.id), "kind": kind, "room": name_, "threshold": int(spec.get("threshold", 1)),
			"turn": (spec.get("turn_she", "") if she else spec.get("turn", "")), "she": she}
		_spawn_resident(c, spot[0], spot[1])
		await _breath(minf(_breath_done + 0.002, 0.82))
	if not awake():
		_spawn_groundskeeper(names)


## The grounds had nobody in them you needed to fear until the whole compound was roused, for nine
## or ten rooms. Most nights now, one of their garden rooms has a Listener in it: a groundskeeper
## with his eyes bound. Gravel is loud. Drawn from a stream of its own, so nothing else moves.
const GROUNDSKEEPER_CHANCE := 0.7

func _spawn_groundskeeper(names: Array) -> void:
	var here := GameState.rng("groundskeeper").randf() < GROUNDSKEEPER_CHANCE
	var spots := []
	for name_ in names:
		var info: Dictionary = random_rooms[name_]
		if info.region != "grounds" or info.has("annex_of") or "combat" not in info.tags or "safe" in info.tags:
			continue
		if residents.any(func(r) -> bool: return (_bounds[name_] as AABB).has_point(r.global_position + Vector3(0, 0.5, 0))):
			continue   # one at a time: he shares a yard with nobody
		for s in _spots.get(name_, []):
			spots.append([name_, s])
	var at = GameState.pick("groundskeeper", spots)
	if not here or at == null:
		return
	_spawn_resident({"id": "groundskeeper", "kind": "listener", "room": at[0], "threshold": 0, "turn": ""}, at[1][0], at[1][1])


func _spawn_resident(c: Dictionary, pos: Vector3, yaw: float) -> void:
	var r := CharacterBody3D.new()
	var script: Script = RESIDENT_SCRIPTS.get(c.kind, RESIDENT_SCRIPT)
	match c.kind:
		"penitent": script = PENITENT_SCRIPT
		"mimic": script = MIMIC_SCRIPT
		"shepherd": script = SHEPHERD_SCRIPT
		"choir": script = CHOIR_PACK_SCRIPT if awake() else RESIDENT_SCRIPT   # the loose choir
	r.set_script(script)
	if c.kind == "keeper":
		r.main = self
		r.never_kneels = GameState.mode == "unbroken"   # the endgame's Unbroken: he only staggers
		keeper = r
	r.name = "Resident_" + c.id
	r.kind = c.kind
	r.resident_id = c.id
	r.threshold = int(c.threshold)
	for k in c.get("props", {}):
		r.set(k, c.props[k])
	if awake() and c.kind not in AWAKE_CALM:
		r.threshold = 0
		r.fury = AWAKE_FURY
		r.hp = AWAKE_HP
		r.down_time = AWAKE_DOWN_TIME
	elif GameState.mode == "hardcore" and c.kind not in AWAKE_CALM and c.kind not in ["founder", "tireless", "keeper"]:
		r.hp = HARDCORE_HP
		r.down_time = HARDCORE_DOWN_TIME
	r.turn_line = c.turn
	if "home_room" in r:
		r.home_room = str(c.room)
	if "ripple" in r:
		r.ripple = ripple_reached
	var talk: Dictionary = TALK.get(c.kind, {"notice": [], "talk": []})
	r.lines = PackedStringArray(talk.notice)
	r.talk_lines = PackedStringArray(talk.talk)
	r.she = c.get("she", false)
	match c.kind:
		"subject":
			r.stir_line = "On a gurney, the straps creak."
		"choir":
			if c.id == "choir_june" and story:
				r.talk_lines = PackedStringArray([story.line("june.sings.first"), story.line("june.sings.then")])
		"observer":
			r.talk_lines = PackedStringArray(_observer_lines())
		"reporter":
			var prev := int(GameState.meta.reporter) - 1
			r.lines = PackedStringArray(["Someone in a wet coat stands very still. A press badge on the lapel: THE COURIER."])
			r.talk_lines = PackedStringArray([
				"You: \"I'm with the Courier.\"",
				"\"So was I.\" The badge reads REPORTER %d." % prev,
				"\"Did they print it? Tell me they printed it.\" There's tonic on their lips, bright green.",
			])
	add_child(r)
	_blob(r, 0.5)
	r.add_to_group("residents")
	residents.append(r)
	r.global_position = pos
	r.rotation.y = yaw
	Recorder.placed["resident_" + c.id] = "%s (%.1f, %.1f)" % [c.room, pos.x, pos.z]
	r.target = player
	r.bounds = _bounds[c.room]
	r.home_yaw = yaw
	r.spoke.connect(func(line: String, seconds: float) -> void: hud.show_message(line, seconds, r))
	r.say_line = func(line: String, who: Variant = r) -> void: await _say(line, false, who)
	r.react = func(who: Node, how: String) -> String: return story.react(who, how) if story else ""
	r.chat = func(who: Node, how: String) -> PackedStringArray: return story.chat(who, how) if story else PackedStringArray()
	r.hit_player.connect(func() -> void:
		if not GameState.attacks_held():   # a grace moment: through a door, or a line just read
			player.take_hit(r.global_position, r.blow))
	r.turned_hostile.connect(func() -> void: _on_resident_hostile(r))
	r.stirred.connect(func() -> void:
		if story and _started:
			story.trigger("moment", {"room": c.room, "name": "sleeper_stirred"}))
	r.went_down.connect(func() -> void: _on_resident_down(r))
	r.rose.connect(func() -> void:
		GameState.log_event("resident_rose", {"who": r.resident_id})
		if _room == c.room:
			_say_once("getting_up", r.words("{He}'s getting up."), 2.0))
	var dead: String = str(GameState.flags.get("dead_" + c.id, ""))
	var floor_: Variant = GameState.flags.get("down_" + c.id)
	if dead != "":
		r.start_dead(dead)
		var cut := str(GameState.flags.get("cut_" + c.id, ""))
		if cut != "" and r.get("_body") != null and r._body.has_method("sever"):
			r._body.sever(cut, false)   # Dracula's Sword took it earlier tonight
	elif floor_ is Dictionary:
		# On the floor when the night was put down: still there, with the time that was left
		var at := Vector3(float(floor_.get("x", pos.x)), pos.y, float(floor_.get("z", pos.z)))
		if (_bounds[c.room] as AABB).grow(0.5).has_point(Vector3(at.x, _bounds[c.room].get_center().y, at.z)):
			r.global_position = at
		r.start_down(float(floor_.get("t", 1.0)))
	elif GameState.flags.get("met_" + c.id, false):
		r.start_hostile()
	elif c.kind in ["sleeper", "subject", "june"]:
		r.start_asleep()
	elif c.get("kneel", false):
		r.start_kneeling()
	_give_things(r, c)

	_add_interactable(
		func() -> Vector3: return r.global_position,
		r.TALK_RANGE,
		func() -> String: return _resident_prompt(r),
		func() -> void: _resident_action(r))


## What the talk lines say they're holding and doing (tells.gd): Brother Ames has his ledger, the
## ones out in the grounds a rake, and the ones who pray are on their knees with a candle.
func _give_things(r: Node3D, c: Dictionary) -> void:
	if r.state != r.State.IDLE or not r.has_method("give"):
		return
	match str(c.kind):
		"member":
			if c.id == "hall":
				r.give("ledger")
				r.eyes_off = true   # facing the wall till you come up to him
			elif random_rooms.has(c.room) and str(random_rooms[c.room].get("region", "")) == "grounds":
				r.give("rake")
		"choir":
			r.eyes_off = true   # nobody turns to look, till you speak to them
		"founder":
			if not GameState.flags.get("met_founder", false):
				r.give("paper")
		"worshipper":
			r.start_praying()
			r.give("candle")


# ---------------------------------------------------------------- loop

func _physics_process(delta: float) -> void:
	_ui_cd = maxf(0.0, _ui_cd - delta)
	_hit_stop_tick(delta)
	_flicker_lights = _flicker_lights.filter(func(f) -> bool: return is_instance_valid(f.light))
	for f in _flicker_lights:
		f.t += delta
		var l: OmniLight3D = f.light
		var dip := 0.15 if fmod(f.t, 3.7) < 0.12 or fmod(f.t, 5.3) < 0.06 else 1.0
		l.light_energy = f.base * dip * (0.92 + 0.08 * sin(f.t * 23.0))
	for lamp in _locked_lamps:
		var open: bool = (lamp.flag == "" or GameState.world(lamp.flag)) and not lamp.get("shut", false)
		var c := Color(1.0, 0.8, 0.55) if open else Color(1.0, 0.25, 0.18)
		(lamp.light as OmniLight3D).light_color = c
		(lamp.bulb as StandardMaterial3D).emission = c * 0.8
		(lamp.bulb as StandardMaterial3D).albedo_color = c
	if not _started:
		return
	_update_feeds(delta)
	var well := float(player.health) / float(player.MAX_HEALTH)
	_film.set_shader_parameter("hurt", smoothstep(0.5, 0.1, well))

	# Grace moments: while the reporter can't move (a line on screen, a door, a scripted hold)
	# nobody may hit them, and for a moment after
	GameState.attack_hold = maxf(0.0, GameState.attack_hold - delta)
	if _busy or (player != null and player.frozen and player.health > 0):
		GameState.hold_attacks(text_grace())
	if not _dead:
		GameState.night_time += delta
		endgame.tick(delta)
		overturned.tick(delta)
		_ripple_tick(delta)
	_update_camera()
	_update_rim(delta)
	_tutorial_tick(delta)

	_update_aim_mark()
	_attention()
	if _busy or _dead:
		hud.set_prompt("")
		hud.set_weapon("")
		return
	if Input.is_action_just_pressed("debug_menu") and GameState.debug_tools() and _ui_cd <= 0.0 and not player.aiming:
		_debug_menu()
		return
	if Input.is_action_just_pressed("pause") and _ui_cd <= 0.0:
		hud.set_prompt("")
		menus.pause()
		return
	if Input.is_action_just_pressed("map") and _ui_cd <= 0.0:
		hud.set_prompt("")
		open_map()
		return
	autosave.tick()
	# Not with a weapon raised: aiming must never use up a heal item, whatever the buttons are.
	if Input.is_action_just_pressed("quick_heal") and _ui_cd <= 0.0 and player.can_act() and not player.aiming:
		quick_heal()
	_quick_turn_lesson()
	if Input.is_action_just_pressed("inventory") and _ui_cd <= 0.0 and player.can_act() and not player.aiming:
		hud.set_prompt("")
		GameState.log_event("inventory", {})
		inventory_ui.open()
		return

	if player.aiming and GameState.settings.aim_assist:
		if not _was_aiming:
			_assist_turn()
		else:
			# A tap left or right jumps to the next threat on that side, if there is one
			var side := int(Input.is_action_just_pressed("turn_left")) - int(Input.is_action_just_pressed("turn_right"))
			if side != 0:
				_assist_switch(side)
	_was_aiming = player.aiming
	if player.aiming:
		hud.set_weapon(GameState.weapon_label())
		hud.set_prompt(_attack_prompt())
		var pull := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("fire")
		if pull and player.attack_cd <= 0.0 and _ui_cd <= 0.0:
			_attack()
		return
	hud.set_weapon("")

	var best = null
	var best_d := INF
	var best_prompt := ""
	var look = null
	var look_dot := -1.0
	for it in interactables:
		var p: Vector3 = it.pos.call()
		var d := Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()
		if it.has("look"):
			# A picture comes after anything else you could use here, unless it's what you're turned to
			if it.look == _room and d <= it.range and (not it.has("faces") or _faces_door(p, it.faces)) and _turned_to(p) > look_dot:
				look = it
				look_dot = _turned_to(p)
			continue
		if d <= it.range and d < best_d and (not it.has("faces") or _faces_door(p, it.faces)):
			var text: String = it.prompt.call()
			if text != "":
				best = it
				best_d = d
				best_prompt = text
	if look != null and (best == null or (look_dot > 0.9 and _turned_to(best.pos.call()) < 0.6)):
		best = look
		best_prompt = look.prompt.call()
	hud.set_prompt("" if best == null or player.frozen else "[{interact}] " + best_prompt)
	if best != null and player.interest == Vector3.INF and best.has("item"):
		player.interest = best.pos.call() + Vector3(0, 0.1, 0)   # something to pick up: they look at it
	if best != null and _ui_cd <= 0.0 and player.can_act() and Input.is_action_just_pressed("interact"):
		_interacted = true
		GameState.log_event("interact", {"prompt": best_prompt})
		best.action.call()


## Tells the reporter who is worth looking at (player.gd interest) and what the raised weapon is on:
## the nearest of the Kept in sight, standing or on the floor. Anything still on its feet comes
## before a body.
func _attention() -> void:
	player.cold = _room == "Cold Storage"
	player.interest = Vector3.INF
	if marked != null and is_instance_valid(marked):
		player.mark_point = marked.global_position + Vector3(0, 0.2 if _shot_finishes(marked) else _head_height(marked) * 0.68, 0)
		return
	player.mark_point = Vector3.INF
	var best_d := INF
	for r in residents:
		if not is_instance_valid(r) or not (r as Node3D).visible or r.is_dead() or not (_bounds.get(_room, AABB()) as AABB).grow(0.5).has_point(r.global_position + Vector3(0, 0.5, 0)):
			continue
		var d: float = r.global_position.distance_to(player.global_position)
		var floored: bool = r.is_down() or r.state in [r.State.ASLEEP, r.State.STIRRING]
		if d > (3.0 if floored else 7.0):
			continue
		if floored:
			d += 10.0
		if d < best_d:
			best_d = d
			player.interest = r.global_position + Vector3(0, 0.3 if floored else _head_height(r) - 0.15, 0)


## While a line is on the screen or something is being picked up, the game waits, but the people in it
## don't turn to stone: the reporter and whoever is calm in the room go on breathing, and whoever is
## speaking speaks with their hands. Nothing moves from where it stands. The pause menu, and
## anything that fills the screen, stops everyone.
func _live_on(delta: float) -> void:
	if not get_tree().paused or not _started or _dead or not _busy or player == null or menus.holding or inventory_ui.visible:
		return
	player.live_on(delta)
	for r in residents:
		if is_instance_valid(r) and r.has_method("live_on") and (_bounds.get(_room, AABB()) as AABB).has_point(r.global_position + Vector3(0, 0.5, 0)):
			r.live_on(delta)


## Whoever says a line gives it a face: the mouth goes with the words and a hand or two goes with
## the talk (hud.gd spoke; face.gd). Whoever was talking stops. A voice with nobody in the room to
## it (the speakers) is only a voice.
var _talker: Node = null
var talk_camera: Node       # cuts in close while the game is held for what someone says
var _partner: Node3D = null  # who the reporter is talking to

func _voice(who: Variant, line: String) -> void:
	if is_instance_valid(_talker):
		_talker.speak("")
	_talker = null
	if who is Node3D and is_instance_valid(who) and line != "" and who.has_method("glance"):
		Tells.act.call_deferred(who, line)   # after the mouth: some of them only move their lips
	if line == "" or not Voices.spoken(line):
		if line != "" and _busy and get_tree().paused and player != null and who is Node3D and is_instance_valid(who):
			talk_camera.show_talk(who, player)   # what they do, not what they say: close enough to see it
		elif line != "" and talk_camera.on:
			talk_camera.hold()
		return
	if who is Node and is_instance_valid(who) and who.has_method("speak"):
		_talker = who
	elif who is String and who == "reporter" and player != null:
		_talker = player
	elif who is String:
		for r in residents:
			if is_instance_valid(r) and r.has_method("speak") and Voices.key_of(r) == who and _room_at(r.global_position) == _room:
				_talker = r
	if _talker != null:
		_talker.speak(line)
	# Held for the line: close enough to see who says it
	if not (_busy and get_tree().paused) or player == null:
		return
	if _talker is Node3D and _talker != player:
		_partner = _talker
		talk_camera.show_talk(_talker, player, hud._choice_active)
	elif _talker == player and is_instance_valid(_partner) and _partner.global_position.distance_to(player.global_position) < 14.0:
		talk_camera.show_talk(player, _partner)


## Each room draws on a render layer of its own, and each room's cameras only see that layer and
## the shared one. The rooms sit 40 m apart, so a camera would otherwise draw rooms far behind
## the walls. Halves the draw calls in the busiest rooms (a big help on the Steam Deck).
## The Monitor Room's screens see only the room they show. Anything made later stays on the
## shared layer. It also keeps each room under the renderer's limit on lights, so no lamp drops out.
## One light a room casts shadows, its key light: every shadowed light draws the room again,
## and on the Deck that was most of what a busy room cost. The key is the one a room names
## (meta "key" on the light), or else its strongest, or the one nearest the middle of the room.
func _key_lights() -> void:
	var lights := find_children("*", "OmniLight3D", true, false)
	for room in _bounds:
		var box: AABB = (_bounds[room] as AABB).grow(0.5)
		var mid := box.get_center()
		var best: OmniLight3D = null
		var best_score := -INF
		var here: Array = []
		for l: OmniLight3D in lights:
			if not l.shadow_enabled or not box.has_point(l.global_position):
				continue
			here.append(l)
			var score := l.light_energy * 10.0 - Vector2(l.global_position.x - mid.x, l.global_position.z - mid.z).length()
			if l.has_meta("key"):
				score += 1000.0
			if score > best_score:
				best_score = score
				best = l
		for l: OmniLight3D in here:
			l.shadow_enabled = l == best


const CAMERA_PAST_ROOM := 4.0   # metres a camera sees past its room's far corner

## Rooms full enough to come near the draw budget (tests/test_speed.gd): what lies flat on their walls and
## floor throws no shadow, since nobody can see one and it's drawn again each time the lamp's shadow is.
const FLAT_SHADOWLESS := ["Ashgrove's Sanctum"]

func _layer_rooms() -> void:
	var names: Array = _bounds.keys()
	# 19 layers to share out. With more rooms than that, rooms far apart share one: a camera
	# never looks far enough to see the other room, so it only costs a little culling.
	var layer_of := func(n: String) -> int: return names.find(n) % 19 + 1
	var boxes := {}
	for n in names:
		boxes[n] = (_bounds[n] as AABB).grow(1.5)
	for node in find_children("*", "VisualInstance3D", true, false):
		if not is_instance_valid(node):
			continue   # let go of while the build drew breath
		await _breath(_breath_done)
		var v := node as VisualInstance3D
		if v.layers != 1 or v.is_ancestor_of(player) or player.is_ancestor_of(v) or v is GPUParticles3D or v is CPUParticles3D:
			continue
		if v.get_viewport() != get_viewport():
			continue   # the item screen's little worlds (one per slot): not in any room
		var box := AABB(v.global_position, Vector3.ZERO)
		if v is GeometryInstance3D:
			box = v.global_transform * v.get_aabb()
		var hits := names.filter(func(n) -> bool: return (boxes[n] as AABB).intersects(box) or (boxes[n] as AABB).has_point(v.global_position))
		if hits.size() == 1:
			v.layers = 1 << layer_of.call(hits[0])
			if hits[0] in FLAT_SHADOWLESS and v is GeometryInstance3D:
				var size := [box.size.x, box.size.y, box.size.z]
				var room: AABB = _bounds[hits[0]]
				if size.min() <= 0.13 and size.max() < 7.0 and (box.position.x < room.position.x + 0.3 or box.end.x > room.end.x - 0.3
						or box.position.z < room.position.z + 0.3 or box.end.z > room.end.z - 0.3 or box.end.y < room.position.y + 1.1):
					(v as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# An open-air room's sky stands OUTDOORS.REACH out from its middle: its cameras look that far.
	var skies := {}
	for node in find_children("*", "Node3D", true, false):
		if node.get_meta("open_air", false):
			for n in names:
				if (_bounds[n] as AABB).has_point(node.global_position):
					skies[n] = AABB(node.global_position + Vector3(-OUTDOORS.REACH, -1.0, -OUTDOORS.REACH), Vector3(OUTDOORS.REACH * 2.0, OUTDOORS.SKY_H + 1.0, OUTDOORS.REACH * 2.0))
	for z in zones:
		if names.has(z.room):
			var cam := z.camera as Camera3D
			cam.cull_mask = 1 | (1 << layer_of.call(z.room))
			# And no further than its own room: rooms that share a layer, and everything on the
			# shared one, stop being drawn from across the compound.
			var reach := 0.0
			var box: AABB = skies.get(z.room, _bounds[z.room])
			for i in 8:
				reach = maxf(reach, cam.global_position.distance_to(box.get_endpoint(i)))
			cam.far = reach + CAMERA_PAST_ROOM


## A faint cool light from behind the reporter, away from the camera, in the rooms that are lit
## by hand: it draws an edge down one side so the figure stands off a dark floor. It only
## lights the reporter.
const RIM_ROOMS := {"Foyer": 2.2, "East Hallway": 2.4, "Records Room": 1.5, "Welcome Hall": 2.2, "Chapel": 2.8}
## Rooms take render layers 2 to 20 (bits 1 to 19), so the rim light has the next bit to itself.
const RIM_LAYER := 1 << 20
var _rim: OmniLight3D

func _update_rim(delta: float) -> void:
	if _rim == null:
		_rim = OmniLight3D.new()
		_rim.light_color = Color(0.72, 0.84, 1.0)
		_rim.omni_range = 3.2
		_rim.light_energy = 0.0
		_rim.shadow_enabled = false
		_rim.light_cull_mask = RIM_LAYER
		add_child(_rim)
	if Engine.get_physics_frames() % 120 == 0 or _rim.get_meta("fresh", true):
		_rim.set_meta("fresh", false)
		for v in player.find_children("*", "VisualInstance3D", true, false):
			(v as VisualInstance3D).layers |= RIM_LAYER
	var cam := get_viewport().get_camera_3d()
	var want: float = RIM_ROOMS.get(_room, 0.0)
	_rim.light_energy = move_toward(_rim.light_energy, want, delta * 4.0)
	_rim.visible = _rim.light_energy > 0.01
	if cam == null or not _rim.visible:
		return
	var away := player.global_position - cam.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	_rim.global_position = player.global_position + away * 0.45 + away.cross(Vector3.UP) * 0.8 + Vector3(0, 2.2, 0)


func _update_camera(force := false) -> void:
	if player == null:
		return
	var p := player.global_position + Vector3(0, 0.5, 0)
	for i in zones.size():
		if zones[i].box.has_point(p):
			if i != _current_zone or force:
				_current_zone = i
				(zones[i].camera as Camera3D).make_current()
				if zones[i].room != _room:
					var left := _room
					_room = zones[i].room
					if story:
						AIR.grade(_film, story.region_of(_room), OVERTURNED_SCRIPT.on())
					if _started:
						if left != "" and story:
							story.trigger("room_exited", {"room": left, "to": _room})
						_on_room_entered(_room)
			return


## Raises the compound's alert (once per level per night). What the compound does about it, the
## bell below at Uneasy (R04) and the founder on the speakers at Roused (R09), are scripted
## events in data/story/events.json.
func _rouse(level: int, why: String, where := "") -> void:
	if level <= GameState.alert():
		return
	if eggs and eggs.stringer and eggs.stringer.hold(level, why):
		return   # the first night: not before the man in the raincoat has been found (stringer.gd)
	GameState.flags["alert"] = level
	GameState.log_event("alert", {"level": level, "why": why})
	if level >= 2:
		_start_ripple(where if where != "" else _room)
	if story:
		story.trigger("alert_raised", {"level": level, "room": _room, "why": why})


## The house doesn't turn all at once when it's Roused: the room where it woke turns at once, and
## the news spreads one room further (counted in doors) for every RIPPLE_STEP seconds you spend on
## that floor. Rooms above and below count their own time, so coming back up from the lab finds the
## house as you left it, still waking. Residents who wait for Roused turn on you only once it has
## reached their room (resident.wants_you, via ripple_reached).
const RIPPLE_STEP := 20.0

func _start_ripple(from: String) -> void:
	GameState.flags["ripple_hops"] = room_hops(from)
	GameState.flags["ripple_above"] = 0.0
	GameState.flags["ripple_below"] = 0.0
	GameState.log_event("ripple", {"from": from})


func _ripple_tick(delta: float) -> void:
	if not GameState.flags.has("ripple_hops") or _room == "":
		return
	var k := "ripple_below" if is_below(_room) else "ripple_above"
	GameState.flags[k] = float(GameState.flags.get(k, 0.0)) + delta


## Whether the Roused ripple has reached `room` yet. A night without one (raised by a test or an
## older save) counts as reached everywhere, as before.
func ripple_reached(room: String) -> bool:
	var hops = GameState.flags.get("ripple_hops", null)
	if typeof(hops) != TYPE_DICTIONARY or room == "":
		return true
	var n := int((hops as Dictionary).get(room, 3))
	var t := float(GameState.flags.get("ripple_below" if is_below(room) else "ripple_above", 0.0))
	return t >= n * RIPPLE_STEP


## Below ground: the lab and the crypt, their random rooms, and the Staff Lounge.
func is_below(room: String) -> bool:
	if room in LAB_ROOMS or room in CRYPT_ROOMS or room == "Staff Lounge":
		return true
	return random_rooms.has(room) and str(random_rooms[room].region) in ["lab", "crypt"]


## How many doors each room is from `from`, through every door the compound has (locked ones too:
## the Fellowship has the keys).
func room_hops(from: String) -> Dictionary:
	var next := {}
	for d in doors:
		var a := _room_at(d.pos + d.inward * 0.7) if d.has("inward") else ""
		if a == "":
			a = _room_at(d.pos)
		var b := str(d.get("to_room", ""))
		if a == "" or b == "" or a == b:
			continue
		if not next.has(a):
			next[a] = {}
		if not next.has(b):
			next[b] = {}
		next[a][b] = true
		next[b][a] = true
	var out := {from: 0}
	var todo := [from]
	while not todo.is_empty():
		var r: String = todo.pop_front()
		for n in next.get(r, {}):
			if not out.has(n):
				out[n] = int(out[r]) + 1
				todo.append(n)
	return out


## Safe rooms: the Records Room, the Staff Lounge and every other room with a typewriter in it (the
## random safe rooms in the residence, the grounds, the lab and the crypt). The Keeper won't come
## in, the music settles and scripted events wait. One list for everything that asks.
var _safe_rooms: Array = []

func safe_rooms() -> Array:
	if not _safe_rooms.is_empty():
		return _safe_rooms
	var out: Array = SAFE_ROOMS.duplicate()
	for e in interactables:
		if str(e.get("map", "")) == "save" or (e.action is Callable and (e.action as Callable).get_method() == "_save_prompt"):
			var r := _room_at((e.pos as Callable).call())
			if r != "" and not r in out:
				out.append(r)
	if _started:
		_safe_rooms = out   # the compound is built: the list holds for the night
	return out


func is_safe_room(room: String) -> bool:
	return room != "" and room in safe_rooms()


## The lights dip as the compound wakes (a scripted event's lights_dip step).
func lights_dip() -> void:
	for f in _flicker_lights:
		if is_instance_valid(f.light):
			var l: OmniLight3D = f.light
			var t := create_tween()
			t.tween_property(l, "light_energy", 0.1, 0.15)
			t.tween_property(l, "light_energy", f.base, 0.6)


## The first time you walk into a room each night, a line about it.
const FIRST_LOOK := {
	"East Hallway": [2.2, "Someone is standing down the hall. Facing the wall.", 3.5],
	"Records Room": [2.2, "Warm light. A typewriter. For the first time tonight, it's quiet.", 4.0],
	"Lab Corridor": [1.0, "White tile. Clean light. Nothing upstairs looked like this.", 3.5],
	"Monitor Room": [1.5, "Every screen shows a room you've been in tonight. One of them shows you.", 4.0],
	"Staff Lounge": [1.5, "A coffee machine, still warm. A telex in the corner. Nobody's on shift.", 4.0],
	"Cold Storage": [1.5, "Your breath shows. Behind a gate on the far wall: the basement stairs, from below.", 4.0],
	"Ossuary": [1.5, "The tile stops. The stone down here is older than the building above it.", 4.0],
	"Choir Nave": [1.5, "The singing is all around you now. Nobody turns to look.", 4.0],
}

func _on_room_entered(room: String) -> void:
	GameState.log_event("room", {"room": room})
	if is_below(room):
		GameState.flags["below_tonight"] = true   # the reporter's next lead and the Keeper's rule
	if eggs:
		eggs.on_room(room)
	if bath:
		bath.on_room(room)
	if story:
		story.trigger("room_entered", {"room": room})
	match room:
		"Records Room":
			_rouse(1, "entered the Records Room", room)
		"Infirmary":
			_rouse(2, "entered the Infirmary", room)
		"Basement Stairs":
			_rouse(2, "entered the Basement Stairs", room)
	if room in LAB_ROOMS or room in CRYPT_ROOMS:
		_rouse(2, "went below", room)
	if FIRST_LOOK.has(room):
		var flag := "seen_" + room.to_snake_case()
		if not GameState.flags.get(flag, false):
			GameState.flags[flag] = true
			var look: Array = FIRST_LOOK[room]
			if room == "East Hallway" and not residents.any(func(r) -> bool: return is_instance_valid(r) and r.resident_id == "hall" and r.can_talk() and r.home_room == room):
				return   # nobody stands there tonight
			await get_tree().create_timer(float(look[0]), false).timeout
			if eggs.stringer.lies_in(room):
				GameState.flags.erase(flag)   # not over him: it keeps until the next time in
				return
			hud.show_message(look[1], float(look[2]))


# ---------------------------------------------------------------- interactions

## A door someone has shut on you tonight, whatever its lock says: the Keeper turning a key behind
## it for a while (L03), or a bar he has let down on its other side (X03). Its lamp is red till then.
func shut_door(d: Dictionary, kind: String) -> void:
	d["shut"] = kind
	d._lamp["shut"] = true
	if not d._lamp in _locked_lamps:
		_locked_lamps.append(d._lamp)


func open_door(d: Dictionary) -> void:
	d.erase("shut")
	d._lamp.erase("shut")


## The door on the other side of `d`, as _door made it; {} if it comes out anywhere else.
func far_side(d: Dictionary) -> Dictionary:
	for e in door_dicts:
		if e != d and str(e.get("_from", "")) == str(d.room) and (e.pos as Vector3).distance_to(d.to) < 1.3:
			return e
	return {}


## Whether the reporter is turned to a door enough to use it. Until v0.9.56 a door behind them took
## the button too, and since a door puts you down with your back to it, a press meant for the line on
## the screen sent you straight back (Jaime: "i need to change that").
func _faces_door(at: Vector3, inward: Vector3) -> bool:
	var fwd := -player.global_transform.basis.z
	var to := at - player.global_position
	to.y = 0.0
	return fwd.dot(-inward) > 0.1 or (to.length() > 0.4 and fwd.dot(to.normalized()) > 0.4)


## How squarely the reporter is turned to a place: 1 straight at it (or standing on it), -1 away.
func _turned_to(at: Vector3) -> float:
	var to := at - player.global_position
	to.y = 0.0
	return 1.0 if to.length() < 0.5 else (-player.global_transform.basis.z).dot(to.normalized())


func _door_prompt(d: Dictionary) -> String:
	if d.has("shut"):
		return "Lift the bar" if d.shut == "bar_here" else "Examine door"
	if d.has("puzzle") and not GameState.world(d.flag):
		return d.puzzle_prompt.call()
	if d.has("key") and not GameState.world(d.flag):
		return "Use " + GameState.item_name(d.key) if GameState.has_item(d.key) else str(d.get("examine", "Examine door"))
	if d.has("bar") and not GameState.world(d.flag):
		return str(d.bar)
	return str(d.get("prompt", "Open door"))


func _use_door(d: Dictionary) -> void:
	if eggs and eggs.door_override(d):
		return
	if d.has("shut"):
		story.beats.shut_door_used(d)
		return
	if d.has("puzzle") and not GameState.world(d.flag):
		d.puzzle.call()   # a door that opens by a puzzle, not a key (the Sanctum's seals)
		return
	if d.has("bar") and not GameState.world(d.flag):
		GameState.remember(d.flag)
		GameState.log_event("opened", {"what": d.label})
		hud.show_message(d.text, 4.5)
		if story and d.flag == GATE_LOCK.flag:
			story.trigger("moment", {"room": _room, "name": "gate_lifted"})   # Ashgrove hears it
		return
	if d.has("key") and not GameState.world(d.flag):
		if GameState.has_item(d.key):
			if not GameState.HourKeys.KEYS.has(d.key):
				GameState.remove_item(d.key)   # an hour key stays on the ring: it opens other doors
			GameState.remember(d.flag)  # the compound remembers: it stays unlocked for every reporter
			GameState.log_event("opened", {"what": d.label})
			_rouse(2 if d.flag == LOCK_INFIRMARY else 1, "unlocked " + d.label)
			hud.show_message(str(d.get("used", "You used the %s. The door is unlocked." % GameState.item_name(d.key))), 3.0)
		else:
			hud.show_message(d.text, 4.0)
		return
	if d.has("key") and not GameState.flags.get("through_" + d.flag, false):
		GameState.flags["through_" + d.flag] = true
		if d.get("always", false) or (GameState.meta.reporter > 1 and GameState.events.filter(func(e) -> bool: return e.type == "opened").is_empty()):
			hud.show_message(str(d.get("before", "The lock hangs open. Someone came through here before you.")), 3.0)
			_busy = true
			player.frozen = true
			await get_tree().create_timer(1.5, false).timeout
	if d.has("ride") and story:
		story.trigger("moment", {"room": _room, "name": "lift_ride", "to": str(d.room)})   # L01
	await _travel(d.to, d.yaw, d.room, str(d.get("ride", "")))


## Fades out, moves the reporter, fades back in. `line` replaces the room name on arrival
## (and makes the wait longer: a lift ride, not a door).
func _travel(to: Vector3, yaw: float, room_name: String, line := "") -> void:
	_busy = true
	player.frozen = true
	var beat := door_beat(_room, room_name, line != "")
	if line == "":
		player.try_door(float(beat.fade))   # a hand to it as the light goes
	WEB_SOUND.hold(get_tree(), WEB_SOUND.ROOM)
	await hud.fade(1.0, beat.fade).finished
	await get_tree().create_timer(maxf(beat.hold, ride_hold if line != "" else 0.0), false).timeout
	ride_hold = 0.0
	player.global_position = to
	player.arrive(yaw)
	player.velocity = Vector3.ZERO
	player.settle()
	clear_doorway(room_name, to)
	_learn_ways(room_name)
	_update_camera(true)
	await hud.fade(0.0, beat.fade).finished
	WEB_SOUND.release()
	var shown_name := room_name
	if line == "" and not GameState.meta.get("map_tip", false) and GameState.meta.get("tutorial_done", false):
		# Once: the map has a button of its own (Jaime on the Deck: "I have to pause the game
		# to select the map")
		shown_name = "%s      [{map}] Map" % room_name
		GameState.meta["map_tip"] = true
		GameState.save_meta()
	hud.show_message(line if line != "" else shown_name, 3.5 if line != "" else (2.0 if beat.long else 1.2) + (1.5 if shown_name != room_name else 0.0))
	player.frozen = false
	_busy = false
	GameState.hold_attacks(entry_grace())


## Fair doors (Jaime, v0.9.33 on the Deck: "an enemy is already agro and really close to the door
## and automatically starts attacking"). Coming through a door gives a grace moment in which
## nobody starts a blow, and while the screen is still black, any of the Kept who are after you
## and stand within reach of the door step back to the edge of a clear circle round it. Hardcore
## keeps it shorter and tighter. The same grace follows any line that held the reporter still.
const ENTRY_GRACE := 1.5
const ENTRY_GRACE_HARDCORE := 0.6
const TEXT_GRACE := 1.0
const TEXT_GRACE_HARDCORE := 0.5
const DOOR_CLEAR := 4.0          # metres round the door kept clear of the Kept who want you
const DOOR_CLEAR_HARDCORE := 2.6 # just past a lunge's reach


func entry_grace() -> float:
	return ENTRY_GRACE_HARDCORE if GameState.mode == "hardcore" else ENTRY_GRACE


## The ways round the furniture in there (ways.gd), worked out while it's still dark, for whoever in
## the room could come after you.
func _learn_ways(room: String) -> void:
	if not _bounds.has(room):
		return
	var widths := {}
	for r in residents:
		if is_instance_valid(r) and not r.is_dead() and r.bounds == _bounds[room]:
			widths[r._width()] = true
	for w: float in widths:
		WAYS.ready_room(get_world_3d(), _bounds[room], w)


func text_grace() -> float:
	return TEXT_GRACE_HARDCORE if GameState.mode == "hardcore" else TEXT_GRACE


func door_clear() -> float:
	return DOOR_CLEAR_HARDCORE if GameState.mode == "hardcore" else DOOR_CLEAR


## Moves every hostile in `room` that stands within door_clear() of `at` out to that circle's
## edge, on a free floor spot, and stops any blow they were starting. Done in the dark.
func clear_doorway(room: String, at: Vector3) -> void:
	if not _bounds.has(room):
		return
	var reach := door_clear()
	var spots: Array = []
	for r in residents:
		if not is_instance_valid(r) or str(r.home_room) != room and _room_at(r.global_position) != room:
			continue
		if r.is_down() or r.is_dead() or not (r.is_hostile() or (r.state == r.State.IDLE and r.wants_you())):
			continue
		var flat := Vector2(r.global_position.x - at.x, r.global_position.z - at.z)
		if flat.length() >= reach:
			continue
		if spots.is_empty():
			spots = _floor_points(room).filter(func(p: Vector3) -> bool:
				return Vector2(p.x - at.x, p.z - at.z).length() >= reach and _free_spot(p))
		if spots.is_empty():
			break
		# The free spot past the circle nearest where it stood, so it seems to have been there all along
		var best: Vector3 = spots[0]
		for p: Vector3 in spots:
			if p.distance_to(r.global_position) < best.distance_to(r.global_position):
				best = p
		spots.erase(best)
		r.global_position = Vector3(best.x, r.global_position.y, best.z)
		r.velocity = Vector3.ZERO
		if r.state in [r.State.WINDUP, r.State.LUNGE, r.State.RECOVER]:
			r.state = r.State.STALKING
		GameState.log_event("door_cleared", {"who": str(r.resident_id), "room": room})


## Where something falling from someone at `from` in `room` comes to rest: the first of `ways` that
## is open floor in that room and not by a door, where it would take the door's button. (With full
## hands you can only swap it for something else, so a thing lying in a doorway shuts the door.)
## With none of those, the nearest open floor that's clear of the doors.
func rest_spot(room: String, from: Vector3, ways: Array) -> Vector3:
	var inside: AABB = (_bounds.get(room, AABB()) as AABB).grow(-0.4)
	for way: Vector3 in ways:
		var at := from + way
		if inside.has_point(at + Vector3(0, 0.5, 0)) and _free_spot(at) and _off_doors(at) > 2.0:
			return at
	var best := Vector3.INF
	var clear := Vector3.INF   # in a room so small that every spot is by a door: the one furthest from them
	for p: Vector3 in (_floor_points(room) if _bounds.has(room) else []):
		if not _free_spot(p):
			continue
		if _off_doors(p) > 2.0 and p.distance_to(from) < best.distance_to(from):
			best = p
		if clear == Vector3.INF or _off_doors(p) > _off_doors(clear):
			clear = p
	if best != Vector3.INF:
		return best
	return clear if clear != Vector3.INF else player.global_position


## How far `p` is from the nearest door on its floor.
func _off_doors(p: Vector3) -> float:
	var least := INF
	for d in doors:
		if absf(d.pos.y - p.y) <= 2.5:
			least = minf(least, Vector2(d.pos.x - p.x, d.pos.z - p.z).length())
	return least


## No wall, furniture or person within a body's width of `p`.
func _free_spot(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.35
	sh.height = 1.6
	q.shape = sh
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.95, 0))
	q.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## How long going through a door takes: {fade, hold, long}. The first time through each doorway
## tonight it's the long beat (1.8 s in the dark, not knowing what's on the other side). After
## that the same doorway takes 0.75 s: by then it's a corridor you know, and the wait was only
## a wait. A lift ride is always long, and so is any door while the Keeper is after you.
func door_beat(from_room: String, to_room: String, ride: bool) -> Dictionary:
	var pair := [from_room, to_room]
	pair.sort()
	var flag := "walked_%s_%s" % [str(pair[0]).to_snake_case(), str(pair[1]).to_snake_case()]
	var known: bool = GameState.flags.get(flag, false)
	GameState.flags[flag] = true
	var hunted: bool = keeper != null and is_instance_valid(keeper) and keeper.where in [keeper.Where.COMING, keeper.Where.HERE, keeper.Where.WAITING]
	if ride:
		return {"fade": 0.45, "hold": 1.6, "long": true}
	if known and not hunted:
		return {"fade": 0.2, "hold": 0.35, "long": false}
	return {"fade": 0.45, "hold": 0.9, "long": true}


## The reporter gets a hand to it before the screen about it comes up and covers them.
const REACH_TIME := 0.24

func _reach_first(at: Vector3) -> void:
	player.reach_for(at)
	if not is_inside_tree() or not _started:
		return
	_busy = true
	var held: bool = player.frozen
	player.frozen = true
	await get_tree().create_timer(REACH_TIME, false).timeout
	player.frozen = held
	_busy = false


func _take(slot: String, node: Node3D, entry: Dictionary) -> void:
	var id := slot.get_slice("#", 0)
	if GameState.LEADS.has(id):
		GameState.add_lead(id)
		GameState.flags["picked_" + id] = true
		interactables.erase(entry)
		var at := node.global_position
		node.queue_free()
		await _reach_first(at)
		_read_lead(id)
		return
	var spare_gun: bool = GameState.ITEMS[id].kind == "gun" and GameState.has_item(id)
	# What it is, up close, and what to do with it: pick it up, leave it, or (hands full) swap
	var shown := GameState.item_name(id)
	if GameState.ITEMS[id].kind == "ammo" and GameState.ITEMS[id].has("amount"):
		shown += " (%d)" % int(GameState.ITEMS[id].amount)
	await _reach_first(node.global_position)
	var choice: String = await _pickup_screen(id, 0, shown)
	if choice == "leave":
		return
	var swapped := ""
	if choice.begins_with("swap:"):
		var k := int(choice.substr(5))
		swapped = GameState.inventory[k]
		var at: Vector3 = entry.pos.call()
		var left := GameState.drop_item(swapped, at, k)
		_pickup("", at, Vector3.ZERO, left)
	if GameState.ITEMS[id].kind == "pack":
		# Worn straight away: it takes no slot, and gives two
		GameState.add_item(id)
		GameState.flags["picked_" + slot] = true
		GameState.log_event("pickup", {"id": id, "slots": GameState.max_slots()})
		interactables.erase(entry)
		node.queue_free()
		hud.show_message("You sling the satchel over your shoulder. Room for two more things: you can carry %d now." % GameState.max_slots(), 4.0)
		return
	if GameState.ITEMS[id].kind == "part":
		# Fitted straight away: it takes no slot
		GameState.add_item(id)
		GameState.flags["picked_" + slot] = true
		GameState.log_event("pickup", {"id": id})
		interactables.erase(entry)
		node.queue_free()
		hud.show_message(str(GameState.ITEMS[id].fitted) if GameState.has_item("revolver") else str(GameState.ITEMS[id].pocketed), 4.0)
		return
	if GameState.ITEMS[id].kind == "worn":
		GameState.flags["picked_" + slot] = true
		interactables.erase(entry)
		node.queue_free()
		put_on(id)
		return
	if not GameState.add_item(id):
		hud.show_message("You can't carry any more.", 2.5)
		return
	GameState.flags["picked_" + slot] = true
	GameState.log_event("pickup", {"id": id})
	interactables.erase(entry)
	node.queue_free()
	if id == "lift_fuse":
		hud.show_message("You twist the fuse out of its clips. The lights below you go out.", 3.0)
		_fuse_pulled()
		return
	var said := ""
	if spare_gun and id == "shotgun":
		said = "You already have a shotgun. You break this one open and take its two shells."
	elif spare_gun:
		said = "You already have a revolver. You take the rounds from this one."
	elif GameState.ITEMS[id].kind == "ammo":
		var what := GameState.item_name(id).to_lower()
		if id in [GameState.ROUNDS, GameState.SHELLS]:
			what = "rounds" if id == GameState.ROUNDS else "shells"
		said = "Picked up the %s. You have %s now." % [what, GameState.ammo_words(GameState.ammo_slot(id), GameState.ammo_of(id))]
	elif id == "shotgun":
		said = "Picked up the shotgun. It's loaded: two shells."
	else:
		said = "Picked up the %s." % GameState.item_name(id)
	if swapped != "":
		said = "You leave the %s here. %s" % [GameState.item_name(swapped), said]
	hud.show_message(said, 3.0)
	var kind: String = GameState.ITEMS[id].kind
	if kind in ["melee", "gun"] and not GameState.meta.get("hint_aim", false):
		GameState.meta["hint_aim"] = true
		GameState.save_meta()
		hud.flash_hint("Hold [{aim}] to raise the %s. [{fire}] while raised to %s." % [GameState.item_name(id), "fire" if kind == "gun" else "swing"], 8.0)
	elif GameState.ITEMS[id].get("combines", false) and not GameState.meta.get("hint_combine", false):
		GameState.meta["hint_combine"] = true
		GameState.save_meta()
		hud.flash_hint("Some things are only half of something. Open your items with [{inventory}], pick the %s and choose Combine." % GameState.item_name(id), 8.0)
		return
	elif GameState.ITEMS[id].has("secret") and not GameState.meta.get("hint_examine", false):
		GameState.meta["hint_examine"] = true
		GameState.save_meta()
		hud.flash_hint("Some things have more to them. Open your items with [{inventory}] and examine the %s." % GameState.item_name(id), 8.0)
		return
	if not GameState.flags.get("hint_inventory", false):
		GameState.flags["hint_inventory"] = true
		hud.flash_hint("[{inventory}] Open your items", 5.0)


## Something worn goes on the reporter: no slot, and it shows on them from then on.
func put_on(id: String) -> void:
	GameState.add_item(id)
	GameState.log_event("pickup", {"id": id})
	player.dress(int(GameState.meta.reporter))
	Sfx.play("keys" if id == "keepers_plate" else "ui_open", -4.0, 0.6)
	hud.show_message(str(GameState.ITEMS[id].worn), 4.5)


func _resident_prompt(r: Node3D) -> String:
	if last_walk.kind != "":
		return ""   # on the way out of an ending: they've said what they'll say
	var d := r.global_position.distance_to(player.global_position)
	if r.has_method("custom_active") and r.custom_active():
		return r.custom_prompt(d)
	if r.is_dead() or r.state in [r.State.ASLEEP, r.State.STIRRING, r.State.RISING]:
		return ""
	if r.is_down():
		if d > 1.7:
			return ""
		if not r.can_finish():
			return "Examine"
		return FINISH_PROMPTS.get(finish_how(), "Examine")
	if r.kind == "founder" and not r.takeable:
		return "Talk to the old man" if not GameState.flags.get("met_founder", false) else "Talk to Father Ashgrove"
	if r.can_talk() and r.talk_lines.size() > 0:
		return "Talk"
	if r.is_hostile() and d <= SHOVE_RANGE and player.shove_cd <= 0.0 and r.state != r.State.STUNNED:
		return "Shove"
	return ""


func _resident_action(r: Node3D) -> void:
	if r.has_method("custom_active") and r.custom_active():
		r.custom_action(self)
		return
	if r.kind == "founder" and overturned.on():
		if not r.takeable:
			overturned.founder_talk(r)
		return
	if r.kind == "founder":
		_founder_talk(r)
		return
	if r.kind == "observer" and overturned.on():
		if eggs:
			eggs.observer_met()
		overturned.observer_talk(r)
		return
	if r.kind == "observer" and r.can_talk():
		GameState.remember("met_observer")
		if eggs:
			eggs.observer_met()   # his spare spectacles turn up tonight, not on the next night
	if r.is_down():
		_finish_body(r)
	elif r.can_talk():
		player.face_point(r.global_position)
		GameState.log_event("talk", {"who": r.resident_id})
		_partner = r
		r.engage(true)
	elif r.is_hostile():
		GameState.log_event("shove", {"who": r.resident_id})
		player.shove(r.global_position)
		r.stagger(player.global_position)
		hud.show_message(r.words("You shove {him} back. Go."), 1.6)


const FINISH_PROMPTS := {"sword": "Finish with the sword", "burned": "Burn the body", "axe": "Finish with the axe", "shotgun": "Finish with the shotgun", "shot": "Finish with the revolver"}

func finish_how() -> String:
	return GameState.finish_how()


## Ends a downed resident for the night, so he doesn't get back up.
func _finish_body(r: Node3D) -> void:
	player.face_point(r.global_position)
	if not r.can_finish():
		hud.show_message(r.rest_line(), 3.5)
		return
	match finish_how():
		"sword":
			player.finish_motion("blow", r.global_position + Vector3(0, 0.15, 0))
			r.finish("sword")
			var off := _dismember(r, true)
			GameState.flags["dead_" + r.resident_id] = "sword"
			GameState.log_event("finished", {"who": r.resident_id, "how": "sword", "off": off})
			if r.kind == "keeper":
				hud.show_message("You put the sabre through the habit, and what's under it, and him. A hundred years go out of him in one breath.", 4.0)
			else:
				hud.show_message(r.words("You put the sabre's point through {him}. {He} won't be getting up." if off == "" else "You bring the sabre down. {He} won't be getting up from that."), 3.0)
		"burned":
			GameState.remove_item("lamp_oil")
			player.finish_motion("pour", r.global_position)
			r.finish("burned")
			GameState.flags["dead_" + r.resident_id] = "burned"
			GameState.log_event("finished", {"who": r.resident_id, "how": "burned"})
			hud.show_message(r.words("You pour the oil and strike a match. {He} doesn't make a sound. That's the worst part."), 4.0)
		"axe":
			player.finish_motion("blow", r.global_position + Vector3(0, 0.15, 0))
			r.finish("axe")
			GameState.flags["dead_" + r.resident_id] = "axe"
			GameState.log_event("finished", {"who": r.resident_id, "how": "axe"})
			_wear("fire_axe")
			hud.show_message("One blow. You don't look at what you did.", 3.5)
		"shotgun":
			shotgun_point_blank(r)
			# Barrels to the head of a body on the floor: the head bursts, every time (Jaime,
			# v0.9.36: "their head should explode. The animation should be gruesome and cool")
			var burst: bool = r.has_method("can_burst_head") and r.can_burst_head()
			var head_at: Vector3 = r.get_node("Model").head_point() if burst else Vector3.ZERO
			r.finish("headless" if burst else "shotgun")
			GameState.flags["dead_" + r.resident_id] = "headless" if burst else "shotgun"
			GameState.log_event("finished", {"who": r.resident_id, "how": "shotgun", "head": "burst" if burst else "kept", "shells_left": GameState.shells})
			if burst:
				_head_explode(r, head_at)
				hud.show_message(r.words("You put the barrels to {his} head and fire. There's nothing left of it to get up."), 3.5)
			else:
				hud.show_message(r.words("You put the barrels to {him} and fire. {He} won't get up from that."), 3.5)
		"shot":
			shot_effects(r)
			_shot_finish(r)
			return
		_:
			hud.show_message(r.words("{He} isn't breathing. {He} wasn't breathing before, either. {He} won't stay down."), 4.0)
			return
	_on_finished(r)
	if awake():
		_check_room_cleared(r)


## Close enough that a shot into a body on the floor finishes it, aimed or standing over it.
const FINISH_SHOT_REACH := 2.6

## Whether a round would finish this one where it lies: a body on the floor that can be finished,
## or a body that's only pretending to be one (a Mimic).
func _shot_finishes(r: Node3D) -> bool:
	if r.has_method("custom_active") and r.custom_active():
		return true
	return r.is_down() and not r.is_dead() and r.can_finish()


## The body on the floor in front of you that a shot would finish, if nobody standing is in the
## way of the shot first (see _attack).
func _floor_target() -> Node3D:
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var best: Node3D = null
	var best_d := INF
	for r in residents:
		if not is_instance_valid(r) or not _shot_finishes(r):
			continue
		var to: Vector3 = r.global_position - player.global_position
		to.y = 0.0
		var d := to.length()
		if d > FINISH_SHOT_REACH or d < 0.01 or fwd.dot(to / d) < 0.6:
			continue
		if d < best_d and _clear_line(player.global_position, r.global_position):
			best = r
			best_d = d
	return best


## A shell, point blank, into a body on the floor. It's loud: anyone asleep in the room wakes.
func shotgun_point_blank(r: Node3D) -> void:
	GameState.spend_ammo("shotgun")
	player.finish_motion("shot", r.global_position + Vector3(0, 0.2, 0))
	_gunshot(true)
	_camera_kick(0.07)
	for x in residents:
		if is_instance_valid(x):
			x.hear(player.global_position)


## A round fired into a body from close by, standing over it (the prompt) rather than aimed: a
## round gone, the noise of it (sleepers in the room wake), and the knock of the shot.
func shot_effects(r: Node3D) -> void:
	GameState.spend_ammo("revolver")
	player.finish_motion("shot", r.global_position + Vector3(0, 0.2, 0))
	_gunshot()
	for x in residents:
		if is_instance_valid(x):
			x.hear(player.global_position)
	GameState.log_event("shot", {"hit": r.resident_id, "rounds_left": GameState.ammo, "loaded": GameState.loaded("revolver"), "finish": true})
	_camera_kick(0.05)
	_hit_flash(r)
	_hit_stop([r], 0.05)
	if not GameState.can_fire("revolver"):
		hud.flash_hint("That was the last round.", 3.0)


## A body is finished for good: the endgame's Kept leave what they held, and the last reporter
## gives back everything they carried.
func _on_finished(r: Node3D) -> void:
	endgame.on_finished(r)
	overturned.on_finished(r)
	if r.get("kind") == "reporter":
		_recover_last_carried(r)


## The turned reporter in Cold Storage, put down: their coat and pockets hold everything they had
## on them when they went missing. What doesn't fit is left on the floor beside them.
func _recover_last_carried(r: Node3D) -> void:
	var got: Dictionary = GameState.recover_last_carried()
	if (got.got as Array).is_empty() and (got.left as Array).is_empty():
		return
	var at: Vector3 = r.global_position
	for st in got.left:
		var d := GameState.leave_on_floor(st, at + Vector3(randf_range(-0.5, 0.5), 0.05, randf_range(-0.5, 0.5)))
		_pickup("", Vector3(d.pos[0], d.pos[1], d.pos[2]), Vector3.ZERO, d)
	await get_tree().create_timer(3.6, false).timeout
	if _dead:
		return
	var said: String = story.line("former.recovered", {"room": _room, "list": _and_list(got.got)}) if story else ""
	if said == "":
		return
	if not (got.left as Array).is_empty():
		said += " " + story.line("former.recovered_left", {"room": _room, "list": _and_list((got.left as Array).map(func(st) -> String: return GameState.stack_label(st)))})
	hud.show_message(said, 6.0)


## "a, b and c".
static func _and_list(names: Array) -> String:
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, -1)) + " and " + str(names[-1])


## The round has been fired into the body on the floor: it doesn't get back up.
func _shot_finish(r: Node3D) -> void:
	if r.has_method("shot_on_floor"):
		r.shot_on_floor(self)   # a Mimic, which knows what it was
		return
	r.finish("shot")
	GameState.flags["dead_" + r.resident_id] = "shot"
	GameState.log_event("finished", {"who": r.resident_id, "how": "shot"})
	hud.show_message(r.words("One round, from close. {He} jerks once, and then {he} doesn't."), 3.5)
	_on_finished(r)
	if awake():
		_check_room_cleared(r)


## The Steam overlay opened or closed. Opening it in the middle of a night brings up the pause
## menu, which stays open when the overlay closes. If something else has the screen (a dialog, a
## cutscene), the night is held still while the overlay is up instead.
var _overlay_held := false

func _on_steam_overlay(active: bool) -> void:
	if active:
		if _started and not _busy and not _dead:
			hud.set_prompt("")
			menus.pause()
		elif not get_tree().paused:
			_overlay_held = true
			get_tree().paused = true
	elif _overlay_held:
		_overlay_held = false
		get_tree().paused = false


## After the story runs, the compound is awake: tougher Kept, more of them, and they turn on sight.
func awake() -> bool:
	return GameState.world("story_printed")


## The residents who would come for you, as opposed to the lucid few who only watch.
func _threats() -> Array:
	return residents.filter(func(x) -> bool: return is_instance_valid(x) and x.can_finish() and x.kind != "keeper" and (x.threshold < 99 or x.provoked))


## How many of tonight's Kept are put to rest for good, out of how many.
func put_to_rest() -> Vector2i:
	var all := _threats()
	return Vector2i(all.filter(func(x) -> bool: return x.finished_by != "").size(), all.size())


## Says so when the last of the Kept in a room is finished for good.
func _check_room_cleared(r: Node3D) -> void:
	var left := _threats().filter(func(x) -> bool: return x.bounds == r.bounds and x.finished_by == "")
	if not left.is_empty():
		return
	var room := ""
	for n in _bounds:
		if _bounds[n] == r.bounds:
			room = n
	var n_rest := put_to_rest()
	GameState.log_event("room_cleared", {"room": room})
	await get_tree().create_timer(4.2, false).timeout
	hud.show_message("The %s is quiet now. %d of %d put to rest tonight." % [room, n_rest.x, n_rest.y], 3.5)


func _on_resident_hostile(r: Node3D) -> void:
	GameState.flags["met_" + r.resident_id] = true
	GameState.log_event("resident_hostile", {"who": r.resident_id})
	if r.kind == "choir":
		_choir_turns(r)
	if not GameState.flags.get("hint_shove", false) and r.kind != "stringer":
		GameState.flags["hint_shove"] = true
		var how := "[{interact}] Shove to break free"
		if GameState.equipped != "":
			how = "Hold [{aim}] and [{fire}] to fight, or [{interact}] Shove to break free"
		hud.flash_hint(how + ", then get to a door.", 7.0)


func _on_resident_down(r: Node3D) -> void:
	GameState.log_event("resident_down", {"who": r.resident_id})
	if r.get("headless"):
		return   # nothing to finish: _blow_head_off has said it
	if r.kind == "keeper" and r.can_finish():
		hud.show_message("The Keeper goes down on one knee, and the bandana goes tight round your head. Finish it. Now.", 3.5)
		return
	if r.get("struck_by") == "dracula_sword" and r.can_finish():
		return   # nor here: one cut does it, and _sword_cut says so
	if not r.can_finish():
		hud.show_message("The Keeper goes down on one knee. It won't hold him long. Go.", 3.0)
		return
	if not GameState.meta.get("hint_finish", false):
		GameState.meta["hint_finish"] = true
		GameState.save_meta()
		hud.flash_hint("He'll get back up. Burn the body with lamp oil, or finish it with an axe or a round from close.", 8.0)
	else:
		_say_once("goes_down", r.words("{He} goes down."), 1.5)


## The X button (H on a keyboard): bind the worst of it without opening the bag. It takes the
## smallest thing that brings the reporter all the way back, and if nothing does, the biggest
## thing there is. Returns what was used, or "".
func quick_heal() -> String:
	if player.health >= player.MAX_HEALTH:
		Sfx.play("ui_deny", -6.0)
		hud.show_message("You don't need it yet.", 1.6)
		return ""
	var need: int = player.MAX_HEALTH - player.health
	var pick := ""
	for id in GameState.inventory:
		if str(GameState.ITEMS.get(id, {}).get("kind", "")) != "heal" or GameState.ITEMS[id].get("costs_name", false):
			continue   # the tonic is never taken without choosing it
		if pick == "":
			pick = id
			continue
		var a := int(GameState.ITEMS[id].amount)
		var b := int(GameState.ITEMS[pick].amount)
		if (a >= need and (b < need or a < b)) or (a < need and b < need and a > b):
			pick = id
	if pick == "":
		Sfx.play("ui_deny", -6.0)
		hud.show_message("Nothing to bind it with.", 1.6)
		return ""
	GameState.log_event("use", {"id": pick, "health": player.health, "quick": true})
	player.heal(int(GameState.ITEMS[pick].amount))
	GameState.use_one(pick)
	_ui_cd = 0.3
	hud.show_message("You use the %s." % GameState.item_name(pick), 2.0)
	return pick


const TURN_LESSON_RANGE := 4.5

## The quick turn is taught the first time it would help: something after the reporter, close,
## and behind them. Once per save, like the other lessons.
func _quick_turn_lesson() -> void:
	if GameState.meta.get("hint_quick_turn", false) or _busy or _dead or not player.can_act():
		return
	if not hud.pad and hud.walks_direct():
		return   # with regular WASD, S already turns round: there's nothing to teach
	var fwd := -player.global_transform.basis.z
	for r in residents:
		if not is_instance_valid(r) or not r.is_hostile() or r.state == r.State.STUNNED:
			continue
		var to: Vector3 = r.global_position - player.global_position
		to.y = 0.0
		if to.length() > TURN_LESSON_RANGE or to.length() < 0.3 or fwd.dot(to.normalized()) > -0.5:
			continue
		if not _clear_line(player.global_position, r.global_position):
			continue
		GameState.meta["hint_quick_turn"] = true
		GameState.save_meta()
		GameState.log_event("lesson", {"what": "quick_turn"})
		hud.flash_hint("Behind you. " + ("Flick the right stick down to turn around." if hud.pad else "Hold back and tap [{run}] to turn around."), 6.0)
		return


## A line for something the player can see and hear happen: said the first time tonight, and
## left to the motion and the sound after that.
func _say_once(key: String, text: String, seconds: float) -> void:
	if GameState.flags.get("said_" + key, false):
		return
	GameState.flags["said_" + key] = true
	hud.show_message(text, seconds)


# ---------------------------------------------------------------- fighting

## The resident in front of you, if any: closest one inside `reach`, within the cone `min_dot`.
func _aim_target(reach: float, min_dot: float) -> Node3D:
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var best: Node3D = null
	var best_d := INF
	for r in residents:
		if not is_instance_valid(r) or not r.is_target():
			continue
		var to: Vector3 = r.global_position - player.global_position
		to.y = 0.0
		var d := to.length()
		if d > reach or d < 0.01:
			continue
		if fwd.dot(to / d) < min_dot:
			continue
		if d < best_d and _clear_line(player.global_position, r.global_position):
			best = r
			best_d = d
	return best


## Whether nothing solid stands between two people (walls, pillars, a closed door). Checked at
## chest height, so a table or a bed between them doesn't count.
func _clear_line(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, 1.3, 0), b + Vector3(0, 1.1, 0))
	q.exclude = _people_rids()
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _people_rids() -> Array[RID]:
	var out: Array[RID] = [player.get_rid()]
	for r in residents:
		if is_instance_valid(r):
			out.append(r.get_rid())
	return out


## Who the equipped weapon would hit if you attacked now, or null.
func _weapon_target() -> Node3D:
	var w := GameState.equipped
	if w == "" or not GameState.ITEMS.has(w):
		return null
	var item: Dictionary = GameState.ITEMS[w]
	if w == "shotgun":
		var all := _spread_targets(SHOTGUN_REACH, SHOTGUN_CONE)
		return null if all.is_empty() else all[0]
	if item.kind != "gun":
		return _aim_target(float(item.reach), 0.5)
	var t := _aim_target(GUN_REACH, GUN_CONE)
	return t if t != null or not GameState.can_fire("revolver") else _floor_target()


## The shotgun spreads: it catches everyone in a wide cone in front of you, nearest first, up to
## SHOTGUN_MOST of them, as long as nothing solid stands between.
const SHOTGUN_REACH := 8.0
const SHOTGUN_CONE := 0.8     # about 37 degrees either side (the revolver's GUN_CONE is about 21)
const SHOTGUN_MOST := 3
const SHOTGUN_STUN := 1.4     # seconds a hit that doesn't drop them leaves them reeling
const SHOTGUN_THROW := 1.7    # how much further than a revolver shot it throws them back
const SHOTGUN_RELOAD := 1.5   # breaking it open and loading two more
const SHOTGUN_POINT_BLANK := 1.5
## The chance a shotgun hit takes the head off, by distance: likeliest point blank, never past 5.5 m.
const HEAD_CHANCE := [[1.5, 0.6], [3.0, 0.3], [5.5, 0.08]]


var head_odds := 1.0   # tests set 0 (never) or a big number (always); the game leaves it at 1


static func head_chance(d: float) -> float:
	for step in HEAD_CHANCE:
		if d <= float(step[0]):
			return float(step[1])
	return 0.0


## The head comes off: a spray of red and bone the way the blast was going, and the body goes
## down for good. The compound remembers it (dead_<id> "headless"), so a paused night keeps it.
func _blow_head_off(t: Node3D) -> void:
	var at: Vector3 = t.get_node("Model").head_point() if t.has_node("Model") else t.global_position + Vector3(0, 1.6, 0)
	t.lose_head(player.global_position)
	_hit_flash(t)
	_head_burst(at, (t.global_position - player.global_position).normalized(), t.global_position.y)
	GameState.flags["dead_" + t.resident_id] = "headless"
	GameState.log_event("finished", {"who": t.resident_id, "how": "headless"})
	GameState.rumble(1.0, 1.0, 0.45)
	_on_finished(t)
	if awake():
		_check_room_cleared(t)


## The head of a body on the floor bursts under the shotgun (head_burst.gd): skull and red thrown
## in a ring, blood sprayed across the floor, a pool that spreads, the body kicking once, a hard
## knock of the camera and a wet crack over the shot.
const HEAD_BURST := preload("res://scripts/head_burst.gd")
var bursts := 0

## `standing`: still on its feet (Dracula's Sword), so it doesn't kick on the floor.
func _head_explode(r: Node3D, at: Vector3, standing := false) -> void:
	bursts += 1
	var away: Vector3 = r.global_position - player.global_position
	var head_way: Vector3 = at - r.global_position
	head_way.y = 0.0
	if head_way.length() > 0.3:
		away = away.normalized() * 0.5 + head_way.normalized()   # out past the top of the head, mostly
	# What the head lies on: the bed, a step of the stairs, or the floor the body is on
	var floor_y: float = r.global_position.y
	if r.get("_bed_down"):
		floor_y = at.y - 0.12
	elif r.has_method("surface_at") and r.surface_at(at) > -INF:
		floor_y = r.surface_at(at)
	var gore: Node3D = HEAD_BURST.new()
	add_child(gore)
	gore.setup(at, away, floor_y, _body_room(r, at), GameState.rng("gore"))
	if r.has_method("jolt") and not standing:
		r.jolt()
	_hit_flash(r)
	_camera_kick(0.16)
	GameState.rumble(1.0, 1.0, 0.5)
	Sfx.play_at("head_burst", at, 2.0)


## Chunky PS1 gore: a handful of dark red, skin and bone cubes thrown from `at` along `away`,
## landing on the floor and staying there.
func _head_burst(at: Vector3, away: Vector3, floor_y: float) -> void:
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	var r := GameState.rng("gore")
	var cols := [Color(0.42, 0.04, 0.04), Color(0.30, 0.02, 0.02), Color(0.55, 0.08, 0.06), Color(0.85, 0.80, 0.70)]
	var b: AABB = _bounds.get(_room_at(Vector3(at.x, floor_y, at.z)), AABB())
	for i in 9:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz := r.randf_range(0.04, 0.09)
		bm.size = Vector3(sz, sz * r.randf_range(0.6, 1.2), sz)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[i % cols.size()]
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		mi.material_override = m
		add_child(mi)
		mi.global_position = at
		var side := away.cross(Vector3.UP).normalized()
		var land := at + away * r.randf_range(0.6, 2.2) + side * r.randf_range(-0.7, 0.7)
		land.y = floor_y + sz * 0.4
		if b.size != Vector3.ZERO:
			land.x = clampf(land.x, b.position.x + 0.2, b.end.x - 0.2)
			land.z = clampf(land.z, b.position.z + 0.2, b.end.z - 0.2)
		var peak := (at + land) * 0.5 + Vector3(0, r.randf_range(0.3, 0.7), 0)
		var dur := r.randf_range(0.35, 0.6)
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			if is_instance_valid(mi):
				mi.global_position = at.lerp(peak, k).lerp(peak.lerp(land, k), k)
				mi.rotation = Vector3(k * 9.0, k * 5.0, k * 7.0), 0.0, 1.0, dur)
	var pool := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.7, 0.01, 0.55)
	pool.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.25, 0.02, 0.02)
	pool.material_override = pmat
	add_child(pool)
	pool.global_position = Vector3(at.x, floor_y + 0.005, at.z) + away * 0.9
	pool.rotation.y = atan2(away.x, away.z)
const REVOLVER_RELOAD := 1.4  # swinging the cylinder out and thumbing in up to six

func _spread_targets(reach: float, min_dot: float) -> Array:
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var found := []
	for r in residents:
		if not is_instance_valid(r) or not r.is_target():
			continue
		var to: Vector3 = r.global_position - player.global_position
		to.y = 0.0
		var d := to.length()
		if d > reach or d < 0.01 or fwd.dot(to / d) < min_dot:
			continue
		if _clear_line(player.global_position, r.global_position):
			found.append([d, r])
	found.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	return found.slice(0, SHOTGUN_MOST).map(func(x): return x[1])


## How hard the shotgun hits at a distance: everything close in, less as it spreads.
static func shotgun_damage(base: int, d: float) -> int:
	if d <= SHOTGUN_POINT_BLANK:
		return base + 2   # point blank: the whole load
	if d <= 3.0:
		return base
	if d <= 5.5:
		return base - 2
	return base - 4


const GUN_REACH := 11.0
const GUN_CONE := 0.93
var _aim_mark: MeshInstance3D
## Who the mark is on this frame (null when it's hidden).
var marked: Node3D


## A small mark over whoever your weapon would hit right now. No mark, no hit: the fixed cameras
## make it hard to judge a line by eye, so the game shows it.
func _update_aim_mark() -> void:
	marked = null
	if player.aiming and not _busy and not _dead and not get_tree().paused:
		marked = _weapon_target()
	if marked == null:
		if _aim_mark:
			_aim_mark.visible = false
		return
	if _aim_mark == null:
		# A small arrowhead pointing down at them, drawn over everything
		_aim_mark = _flat_shape([Vector3(-0.09, 0.14, 0), Vector3(0.09, 0.14, 0), Vector3(0, 0, 0)], Color(0.96, 0.9, 0.78), true)
		_aim_mark.name = "AimMark"
		add_child(_aim_mark)
	_aim_mark.visible = true
	var over := 0.7 if _shot_finishes(marked) else _head_height(marked) + 0.12   # lower over a body on the floor
	_aim_mark.global_position = marked.global_position + Vector3(0, over, 0)


func _head_height(r: Node3D) -> float:
	for c in r.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is CapsuleShape3D:
			return c.position.y + ((c as CollisionShape3D).shape as CapsuleShape3D).height * 0.5
	return 1.8


# Hits freeze the two people in them for a few frames, and the camera takes a knock: the blow
# reads as a blow. Kept here rather than on a timer in each of them so that nothing is left
# frozen if one of them is gone by the time it ends.
var _stopped: Array = []   # [{node, t}]
var _kick_tween: Tween
var kicks := 0   # how many times the camera has been knocked (tests read it)


func _hit_stop(nodes: Array, seconds: float) -> void:
	for n in nodes:
		if not is_instance_valid(n) or not (n as Node).is_physics_processing():
			continue
		(n as Node).set_physics_process(false)
		(n as Node).set_process(false)
		_stopped.append({"node": n, "t": seconds})


func _hit_stop_tick(delta: float) -> void:
	if _stopped.is_empty():
		return
	for s in _stopped:
		s.t -= delta
		if s.t <= 0.0 and is_instance_valid(s.node):
			(s.node as Node).set_physics_process(true)
			(s.node as Node).set_process(true)
	_stopped = _stopped.filter(func(s) -> bool: return s.t > 0.0 and is_instance_valid(s.node))


## Knocks the picture `amount` metres off and lets it settle (a fixed camera can't shake any other way).
func _camera_kick(amount: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	kicks += 1
	if _kick_tween and _kick_tween.is_valid():
		_kick_tween.custom_step(1.0)   # finish the last one first, so no camera is left off-centre
		_kick_tween.kill()
	_kick_tween = create_tween()
	_kick_tween.tween_property(cam, "h_offset", amount, 0.03)
	_kick_tween.parallel().tween_property(cam, "v_offset", -amount * 0.6, 0.03)
	_kick_tween.tween_property(cam, "h_offset", -amount * 0.4, 0.05)
	_kick_tween.parallel().tween_property(cam, "v_offset", amount * 0.2, 0.05)
	_kick_tween.tween_property(cam, "h_offset", 0.0, 0.08)
	_kick_tween.parallel().tween_property(cam, "v_offset", 0.0, 0.08)


func _attack_prompt() -> String:
	var w := GameState.equipped
	if w == "":
		return ""
	if GameState.ITEMS[w].kind == "gun":
		if GameState.can_fire() and GameState.loaded(w) <= 0:
			return "[{fire}] Load"   # empty, with spare in the bag: the next press loads it
		return "[{fire}] Fire" if GameState.can_fire() else ("No shells" if w == "shotgun" else "No rounds")
	return "[{fire}] Swing"


func _attack() -> void:
	if last_walk.kind != "":
		return   # there's nobody left to use it on
	var w := GameState.equipped
	var item: Dictionary = GameState.ITEMS[w]
	if w == "shotgun":
		_fire_shotgun(item)
		return
	if item.kind == "gun":
		if not GameState.can_fire():
			hud.show_message("Click. Empty.", 1.5)
			GameState.log_event("dry_fire", {})
			player.attack_cd = 0.5
			return
		if GameState.loaded(w) <= 0:
			_load_revolver()   # rounds in the bag, none in the cylinder: load first, fire next time
			return
		GameState.spend_ammo(w)
		player.attack_motion(true)
		_gunshot()
		for r in residents:
			if is_instance_valid(r):
				r.hear(player.global_position)
		var t := _aim_target(GUN_REACH, GUN_CONE)
		# Nobody standing in the line of the shot: a body on the floor close in front takes it,
		# and stays down
		var f: Node3D = null if t else _floor_target()
		var hit: Node3D = t if t else f
		GameState.log_event("shot", {"hit": hit.resident_id if hit else "", "rounds_left": GameState.ammo, "loaded": GameState.loaded(w), "finish": f != null})
		_camera_kick(0.05)
		if f:
			_hit_flash(f)
			_hit_stop([f], 0.05)
			_shot_finish(f)
		elif t:
			var down: bool = _strike(t, int(item.damage) + GameState.gun_bonus(), w)
			_hit_flash(t)
			_hit_stop([t], 0.05)
			if not down and is_instance_valid(t) and t.has_method("hit_pose"):
				t.hit_pose(w, player.global_position)
			if not down and t.has_method("hit_line"):
				_hit_line(t)
			elif not down:
				_say_once("keeps_coming", t.words("{He} jerks back. {He} keeps coming."), 1.5)
		else:
			_miss_spark()
		if GameState.loaded(w) <= 0:
			if GameState.can_fire(w):
				_load_revolver(0.3)   # the cylinder's empty: rounds from the bag go in
			else:
				hud.flash_hint("That was the last round.", 3.0)
		return

	# A swing winds up before it lands. Who it hits is decided when it lands, not when the
	# button goes down: step out of reach in time and it misses; get hit first and it never lands.
	player.attack_motion(false)
	Sfx.play("swing")
	await get_tree().create_timer(player.SWING_HIT, false).timeout
	if not is_inside_tree() or _dead or not is_instance_valid(player) or player.health <= 0:
		return
	if player._stagger > 0.0:
		GameState.log_event("swing_broken", {"weapon": w})
		return
	if not GameState.has_item(w):
		return
	var t := _aim_target(float(item.reach), 0.5)
	GameState.log_event("swing", {"weapon": w, "hit": t.resident_id if t else ""})
	if t == null:
		return
	if item.get("one_blow", false):
		_sword_cut(t)
		return
	var stunned: bool = t.state == t.State.STUNNED
	var down := _strike(t, int(item.damage), w)
	_hit_flash(t)
	if not down and is_instance_valid(t) and t.has_method("hit_pose"):
		t.hit_pose(w, player.global_position)
	_hit_stop([player, t], 0.07)
	_camera_kick(0.04)
	if stunned and w == "fire_axe" and t.is_down():
		hud.show_message(t.words("While {he} reels, you bring the axe down."), 2.0)
	elif not down and t.has_method("hit_line"):
		_hit_line(t)
	_wear(w)


## Dracula's Sword (the compound turned over): one cut and the body goes down, and once it has
## fallen it's finished for good. Two it doesn't work on: the Keeper goes down on one knee (and has to
## be finished there, if he can be), and Father Ashgrove takes several (overturned.gd BOSS_HP).
func _sword_cut(t: Node3D) -> void:
	var down := false
	if overturned.is_boss(t):
		# A cut counts the same whether he's reeling from the last one or not
		down = _strike(t, int(ceilf(overturned.BOSS_CUT * (0.5 if t.state == t.State.STUNNED else 1.0))), "dracula_sword")
		if not down:
			hud.show_message(overturned.boss_line(t), 1.8)
	else:
		down = t.has_method("cut_down") and t.cut_down(player.global_position)
	_hit_flash(t)
	_hit_stop([player, t], 0.1)
	_camera_kick(0.06)
	if not down:
		return
	var cut := _dismember(t)
	GameState.log_event("sword_cut", {"who": t.resident_id, "off": cut})
	if t.kind == "keeper":
		if not t.can_finish():
			hud.show_message(t.words("The sabre goes through {him}, and {he} goes down on one knee."), 2.5)
		return
	await get_tree().create_timer(t.FALL_TIME + 0.05, false).timeout
	if not is_instance_valid(t) or not t.is_down() or t.is_dead() or _dead:
		return
	t.finish("sword")
	GameState.flags["dead_" + t.resident_id] = "sword"
	GameState.log_event("finished", {"who": t.resident_id, "how": "sword"})
	hud.show_message(t.words(CUT_LINES.get(cut, CUT_LINES[""])), 2.5)
	_on_finished(t)
	if awake():
		_check_room_cleared(t)


## What Dracula's Sword does to the body it puts down (Jaime, 26 Dec: "the Dracula sword should cause
## the enemies to be dismembered sometimes, including blown up heads"): about half the time an arm, a
## leg or the head comes off, or the head bursts. Drawn from the night's own stream; Debug can pick
## one (debug.sword_cut). Returns what came off: "arm", "leg", "head", "burst" or "".
const CUTS := [["arm", 0.18], ["leg", 0.10], ["head", 0.13], ["burst", 0.12]]
const CUT_LINES := {
	"": "One cut. {He} goes down and stays down.",
	"arm": "One cut, and {his} arm comes away at the shoulder. {He} stays down.",
	"leg": "The sabre takes {his} leg. {He} won't be walking again.",
	"head": "One cut, and {his} head is on the floor before the rest of {him}.",
	"burst": "The sabre goes into {his} skull, and it bursts.",
}

func _dismember(t: Node3D, on_floor := false) -> String:
	var roll := GameState.rng("sword_cuts")
	var k := roll.randf()
	var left := roll.randf() < 0.5
	var cut := ""
	for c: Array in CUTS:
		if k < float(c[1]):
			cut = str(c[0])
			break
		k -= float(c[1])
	var asked := str(GameState.debug.get("sword_cut", ""))
	if asked != "":
		cut = "" if asked == "none" else asked
	var body: Node3D = t.get("_body")
	if cut == "" or t.kind in ["keeper", "founder"] or body == null or not body.has_method("sever"):
		return ""
	if cut in ["head", "burst"] and (t.kind == "penitent" or not body.has_head()):
		cut = "arm"   # his head is under the clock's iron face
	var part := cut + ("_l" if left else "_r")
	if cut == "leg" and not body.can_sever(part):
		cut = "arm"   # a robe down to the floor: nothing would show
		part = "arm" + ("_l" if left else "_r")
	if cut == "burst":
		var at: Vector3 = body.head_point()
		body.sever("head", false)
		_head_explode(t, at, not on_floor)
		GameState.flags["cut_" + t.resident_id] = "head"
		return cut
	if cut == "head":
		part = "head"
	var piece: MeshInstance3D = body.sever(part)
	if piece == null:
		return ""
	GameState.flags["cut_" + t.resident_id] = part
	add_child(piece)
	piece.global_transform = piece.get_meta("at")
	piece.layers = (body.get_node("Mesh") as MeshInstance3D).layers
	var away: Vector3 = t.global_position - player.global_position
	var floor_y: float = t.global_position.y
	piece.throw(away, floor_y, _body_room(t, t.global_position), cut, GameState.rng("gore"))
	var gore: Node3D = HEAD_BURST.new()
	add_child(gore)
	gore.setup(piece.global_position, away, floor_y, _body_room(t, piece.global_position), GameState.rng("gore"), 0.45)
	Sfx.play_at("chop", piece.global_position, 0.0, 0.85)
	Sfx.play_at("head_burst", piece.global_position, -6.0, 1.25)
	_camera_kick(0.09)
	GameState.rumble(0.8, 1.0, 0.3)
	return cut


## The room a body is in, for what's thrown out of it: its own if it has one (a body by a side wall can
## lie with its head past it), else the room at `at`.
func _body_room(r: Node3D, at: Vector3) -> AABB:
	if r.get("bounds") is AABB and (r.bounds as AABB).size != Vector3.ZERO and (r.bounds as AABB).grow(1.8).has_point(Vector3(at.x, (r.bounds as AABB).get_center().y, at.z)):
		return r.bounds
	return _bounds.get(_room_at(Vector3(at.x, r.global_position.y, at.z)), AABB())


## The shotgun: one barrel, everyone in the spread, thrown back. After the second barrel it's
## broken open and loaded again, which takes a moment you stand there for.
func _fire_shotgun(item: Dictionary) -> void:
	var w := "shotgun"
	if not GameState.can_fire(w):
		hud.show_message("Click. Both barrels are empty.", 1.5)
		GameState.log_event("dry_fire", {"weapon": w})
		player.attack_cd = 0.5
		return
	if GameState.shotgun_loaded() <= 0:
		_load_shotgun()   # shells picked up since it emptied: load first, fire next time
		return
	GameState.spend_ammo(w)
	player.attack_motion(true)
	player.attack_cd = 0.9
	_gunshot(true)
	for r in residents:
		if is_instance_valid(r):
			r.hear(player.global_position)
	var hits := _spread_targets(SHOTGUN_REACH, SHOTGUN_CONE)
	GameState.log_event("shot", {"weapon": w, "hit": hits[0].resident_id if not hits.is_empty() else "",
		"hits": hits.map(func(x) -> String: return str(x.resident_id)), "shells_left": GameState.shells})
	_camera_kick(0.1)
	GameState.rumble(1.0, 1.0, 0.3)
	if hits.is_empty():
		_miss_spark()
	var thrown := 0
	var heads := 0
	var roll := GameState.rng("shotgun_heads")
	for t in hits:
		var to: Vector3 = t.global_position - player.global_position
		to.y = 0.0
		# Up close the load can take the head clean off (Jaime, after v0.9.33): the closer, the
		# likelier. A headless body goes down for good. One roll for every body hit, always drawn.
		var chance := head_chance(to.length())
		if roll.randf() < chance * head_odds and t.has_method("can_lose_head") and t.can_lose_head():
			_blow_head_off(t)
			heads += 1
			continue
		var down := _strike(t, shotgun_damage(int(item.damage), to.length()), w)
		_hit_flash(t)
		if not is_instance_valid(t):
			continue
		if not down and t.is_hostile() and t.has_method("stagger"):
			# The load stops them where they stand and throws them back, further than a round does
			t.stagger(player.global_position, SHOTGUN_STUN)
			if "_knock" in t:
				t._knock = (t._knock as Vector3) * SHOTGUN_THROW
			if t.has_method("hit_pose"):
				t.hit_pose(w, player.global_position)
			thrown += int(t.kind != "stringer")   # nothing throws him
		if not down and t.has_method("hit_line"):
			_hit_line(t)
	_hit_stop(hits, 0.09)
	if heads > 0:
		hud.show_message(hits[0].words("The blast takes {his} head off. {He} won't be getting up.") if heads == 1 else "The blast takes their heads off.", 2.5)
	elif hits.size() > 1:
		_say_once("shotgun_two", "The spread catches %s at once." % ("both of them" if hits.size() == 2 else "all three"), 1.6)
	elif thrown > 0:
		_say_once("shotgun_thrown", hits[0].words("The blast throws {him} back."), 1.5)
	if GameState.shotgun_loaded() <= 0:
		if GameState.can_fire(w):
			_load_shotgun(0.9)
		else:
			hud.flash_hint("That was the last shell.", 3.0)


## Breaks the shotgun open and pushes in up to two shells. `after`: seconds already spent (the
## shot that emptied it), so the whole pause is the shot plus SHOTGUN_RELOAD.
func _load_shotgun(after := 0.0) -> void:
	GameState.load_from_bag("shotgun")   # only what the barrels have room for; the rest stay spare
	var n := GameState.loaded("shotgun")
	player.attack_cd = after + SHOTGUN_RELOAD
	get_tree().create_timer(maxf(after, 0.01), false).timeout.connect(func() -> void: player.load_motion(SHOTGUN_RELOAD))
	GameState.log_event("reload", {"weapon": "shotgun", "loaded": n})
	# The break, then each shell going in, then it snaps shut
	var clicks := [after + 0.15, after + 0.55, after + 0.85, after + 1.25] if n == 2 else [after + 0.15, after + 0.6, after + 1.0]
	for i in clicks.size():
		var last: bool = i == clicks.size() - 1
		get_tree().create_timer(clicks[i], false).timeout.connect(func() -> void:
			Sfx.play("tick", -2.0 if last else -6.0, 0.6 if (i == 0 or last) else 0.9))
	_say_once("shotgun_load", "You break it open and push the shells in.", 1.6)


## Swings the revolver's cylinder out and thumbs in rounds from the bag, as many as it has room
## for (six). `after`: seconds already spent (the shot that emptied it).
func _load_revolver(after := 0.0) -> void:
	var put := GameState.load_from_bag("revolver")
	player.attack_cd = after + REVOLVER_RELOAD
	get_tree().create_timer(maxf(after, 0.01), false).timeout.connect(func() -> void: player.load_motion(REVOLVER_RELOAD))
	GameState.log_event("reload", {"weapon": "revolver", "loaded": GameState.loaded("revolver"), "put": put})
	# The cylinder swinging out, a few rounds going in, and it snapping shut
	var clicks := [after + 0.15, after + 0.5, after + 0.75, after + 1.0, after + 1.3]
	for i in clicks.size():
		var last: bool = i == clicks.size() - 1
		get_tree().create_timer(clicks[i], false).timeout.connect(func() -> void:
			Sfx.play("tick", -2.0 if last else -7.0, 0.7 if (i == 0 or last) else 1.1))
	_say_once("revolver_load", "You swing the cylinder out and thumb in what rounds you have.", 1.6)


## What's said of a blow that didn't put them down, by whoever has something to say about it.
func _hit_line(t: Node3D) -> void:
	var said := str(t.hit_line())
	if said != "":
		hud.show_message(said, maxf(1.5, hud.read_time(said)) if said.length() > 40 else 1.5)


## A blow that lands. Some of the Kept care what hit them (the Clock Hand cracks the Penitent's face).
func _strike(t: Node3D, amount: int, weapon: String) -> bool:
	amount = overturned.blow_on(t, amount)
	if "struck_by" in t:
		t.struck_by = weapon   # a body goes down the way what struck it sends it (resident.gd FALL_BY)
	var down := false
	if t.has_method("damage_with"):
		down = t.damage_with(amount, player.global_position, weapon)
	else:
		down = t.damage(amount, player.global_position)
	if not down and overturned.is_boss(t):
		overturned.boss_hit(t)
	return down


## Leaving the game (the Steam button, another window, the Deck going to sleep) pauses it,
## so nobody gets eaten while you're away.
func _exit_tree() -> void:
	WAYS.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause_if_playing()


func _on_pad_changed(_device: int, connected: bool) -> void:
	if not connected and is_inside_tree():
		pause_if_playing()


func pause_if_playing() -> bool:
	if not _started or _busy or _dead or get_tree().paused or not is_inside_tree():
		return false
	hud.set_prompt("")
	menus.pause()
	return true


## One line of conversation: everything waits while the player reads it. With anyone hostile on
## their feet in the room (or `bark`, for a line said by one of the Kept as they come for you), the
## game doesn't stop for it: the line is said over the action, as a subtitle (Jaime, v0.9.34 on the
## Deck: "He should talk but the game should not be paused").
func _say(line: String, bark := false, who: Variant = null) -> void:
	if bark or hostile_here():
		await _bark(line, who)
		return
	_busy = true
	get_tree().paused = true
	await hud.say(line, who)
	get_tree().paused = false
	_busy = false
	_ui_cd = 0.3
	GameState.hold_attacks(text_grace())   # a moment to move before anyone can hit you


## A line said while the game goes on: on screen for as long as it takes to read, nothing stops,
## and the reporter keeps the stick. No grace after it: the reporter was never held still.
func _bark(line: String, who: Variant = null) -> void:
	var seconds := clampf(hud.read_time(line), BARK_MIN, BARK_MAX)
	hud.show_message(line, seconds, who)
	GameState.log_event("bark", {"room": _room})
	await get_tree().create_timer(seconds * bark_pace, false).timeout


const BARK_MIN := 2.2
const BARK_MAX := 6.0
## Tests that run a scripted night many times over turn this down, so a bark doesn't hold the
## next event for its whole reading time (the line still shows for that long). 1.0 in the game.
static var bark_pace := 1.0


## Anyone who is after the reporter, on their feet, in the room the reporter is in: one of the
## Kept stalking or swinging, or a member the alert has turned who just hasn't moved yet. One held
## by a scripted event (story_beats.gd) doesn't count until the event lets go.
func hostile_here() -> bool:
	if _room == "":
		return false
	for r in residents:
		if not is_instance_valid(r) or not r.visible or r.is_down() or r.is_dead():
			continue
		var after_you: bool = r.is_hostile() or (r.state == r.State.IDLE and r.wants_you() and not r.story_held())
		if after_you and _room_at(r.global_position) == _room:
			return true
	return false


## Aim assist (a setting, on by default): raising a weapon turns you toward the nearest hostile
## resident within 45° that you could actually hit from here.
const ASSIST_CONE := 45.0
const ASSIST_RANGE := 12.0

func _assist_turn() -> void:
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var best: Node3D = null
	var best_d := INF
	for r in residents:
		if not is_instance_valid(r) or not r.is_hostile():
			continue
		var to: Vector3 = r.global_position - player.global_position
		to.y = 0.0
		var d := to.length()
		if d < 0.01 or d > ASSIST_RANGE:
			continue
		if rad_to_deg(fwd.angle_to(to / d)) > ASSIST_CONE:
			continue
		if d < best_d and _clear_line(player.global_position, r.global_position):
			best = r
			best_d = d
	if best == null:
		return
	var to: Vector3 = best.global_position - player.global_position
	var want := atan2(-to.x, -to.z)
	var t := create_tween()
	t.tween_property(player, "rotation:y", player.rotation.y + angle_difference(player.rotation.y, want), 0.12)
	GameState.log_event("aim_assist", {"at": best.resident_id})


## Aim assist: with a weapon raised, a tap left (side 1) or right (side -1) turns to the next
## threat on that side. With nobody there, the tap is just the start of an ordinary turn.
func _assist_switch(side: int) -> void:
	var best: Node3D = null
	var best_a := INF
	for r in residents:
		if not is_instance_valid(r) or not r.is_hostile() or r == marked:
			continue
		var to: Vector3 = r.global_position - player.global_position
		to.y = 0.0
		var d := to.length()
		if d < 0.01 or d > ASSIST_RANGE:
			continue
		var a := angle_difference(player.rotation.y, atan2(-to.x, -to.z)) * side
		if a < deg_to_rad(4.0) or a > deg_to_rad(130.0) or a >= best_a:
			continue
		if _clear_line(player.global_position, r.global_position):
			best = r
			best_a = a
	if best == null:
		return
	var t := create_tween()
	t.tween_property(player, "rotation:y", player.rotation.y + best_a * side, 0.12)
	GameState.log_event("aim_assist", {"at": best.resident_id, "switched": true})


## Debug switches for playtesting: pause menu > Debug, or F4 (playtest and debug builds only).
## Before the night is written down: who is on the floor, where, and for how much longer.
## Without it a Kept you had put down was standing over the typewriter when you came back.
func note_downed() -> void:
	for r in residents:
		if not is_instance_valid(r) or not r.has_method("down_left"):
			continue
		var key := "down_" + str(r.resident_id)
		if r.down_left() > 0.0:
			GameState.flags[key] = {"t": snappedf(r.down_left(), 0.1), "x": snappedf(r.global_position.x, 0.01), "z": snappedf(r.global_position.z, 0.01)}
		else:
			GameState.flags.erase(key)


## Looks through every camera in the compound and times it. The numbers go on screen and
## into the play log, so a Deck run can be compared with the last one.
func _speed_test() -> void:
	var bench = load("res://scripts/benchmark.gd").new()
	bench.main = self
	bench.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(bench)
	hud.show_card("Speed test\nLooking through every camera.")
	await bench.run()
	hud.hide_card(0.0, 0.2)
	for line in bench.report():
		PlayLog.note(line)
	GameState.log_event("debug", {"speed_test": bench.summary()})
	var page: String = bench.page()
	bench.queue_free()
	await hud.choose("Speed test", ["Back"], true, page)


## Returns true when it has already taken you back to the game (Go to a room), so the pause menu
## it was opened from closes too.
func _debug_menu(from_pause := false) -> bool:
	_busy = true
	get_tree().paused = true
	var shot_note := ""
	while true:
		var on: bool = GameState.debug.infinite_ammo
		var opts := ["Save a screenshot", "Unlimited rounds and shells: " + ("ON" if on else "OFF"), "Send the Keeper now", "Fire a scripted event", "Play the demo's ending", "Run the speed test", "Hand me the shotgun", "Sound check", "Tonight's answers", "Keys on the map: " + ("ON" if GameState.debug.keys_on_map else "OFF"), "Go to a room", "Turn the compound over",
			"Can't be hurt: " + ("ON" if GameState.debug.no_hurt else "OFF"), "Put an enemy in front of me", "The Inverted Compound", "Try an ending", "Fight the Stringer", "Close"]
		var i: int = await hud.choose("Debug", opts, true,
			shot_note if shot_note != "" else "For playtesting. Every run report records which switches were on.")
		shot_note = ""
		if i == 0:
			var shot: String = await DebugShot.take(self, _room)
			shot_note = "Screenshot saved in PMLogs (Home > PMLogs on the Deck)." if shot != "" \
				else "Couldn't save a screenshot here."
		elif i == 1:
			GameState.debug.infinite_ammo = not on
			GameState.log_event("debug", {"infinite_ammo": GameState.debug.infinite_ammo})
			if GameState.debug.infinite_ammo:
				_debug_give_gun()
		elif i == 2:
			GameState.log_event("debug", {"keeper": "sent"})
			if keeper and keeper.where in [keeper.Where.DORMANT, keeper.Where.AWAY]:
				keeper.release_now()
			break
		elif i == 3:
			var ids: Array = story.events.map(func(e) -> String: return str(e.id)) if story else []
			var j: int = await hud.choose("Fire a scripted event", ids + ["Back"], true,
				"Fires it here, now, whatever its trigger and conditions say.")
			if j >= 0 and j < ids.size():
				GameState.log_event("debug", {"story_event": ids[j]})
				story.debug_pending = ids[j]   # fires as soon as the game is running again
				break
		elif i == 4:
			GameState.log_event("debug", {"demo_end": true})
			get_tree().paused = false
			_busy = false
			if story and story.beats:
				await story.beats.demo_end()
			return false
		elif i == 5:
			await _speed_test()
		elif i == 6:
			_debug_give_shotgun()
			hud.show_message("Debug: the shotgun, loaded, and %s spare." % GameState.ammo_words(GameState.SHELLS, GameState.shells), 3.0)
			break
		elif i == 7:
			await _sound_check()
		elif i == 8:
			GameState.log_event("debug", {"answers": "shown"})
			await hud.choose("Tonight's answers", ["Back"], true, puzzles.answers_page())
		elif i == 9:
			GameState.debug.keys_on_map = not GameState.debug.keys_on_map
			GameState.log_event("debug", {"keys_on_map": GameState.debug.keys_on_map})
		elif i == 10:
			var spot: Dictionary = await _debug_pick_room()
			if not spot.is_empty():
				get_tree().paused = false
				_busy = false
				GameState.log_event("debug", {"teleport": spot.room})
				await _travel(spot.pos, spot.yaw, spot.room)
				_ui_cd = 0.3
				return true
		elif i == 11:
			# Straight into the spectacles' ending (scripts/overturned.gd), from wherever you stand
			GameState.log_event("debug", {"overturned": true})
			if GameState.mode == "overturned":
				shot_note = "The compound is already upside down."
				continue
			await _debug_turn_over()
			return true
		elif i == 12:
			GameState.debug.no_hurt = not GameState.debug.no_hurt
			GameState.log_event("debug", {"no_hurt": GameState.debug.no_hurt})
		elif i == 13:
			if await debug_tools.pick_enemy():
				get_tree().paused = false
				_busy = false
				_ui_cd = 0.3
				return true
		elif i == 14:
			if await debug_tools.inverted_menu():
				return true
		elif i == 15:
			if await debug_tools.endings_menu():
				return true
		elif i == 16:
			if debug_tools.stringer():
				_ui_cd = 0.3
				return true
			shot_note = "Bath No. 3 isn't in this compound: start a new one, as the first reporter."
		else:
			break
	if from_pause:
		return false  # back to the pause menu, still paused
	get_tree().paused = false
	_busy = false
	_ui_cd = 0.3
	return false


func _debug_turn_over() -> void:
	_busy = false
	get_tree().paused = false
	if GameState.mode != "story":
		GameState.leads.clear()   # another mode's notebook isn't the story's
	GameState.back_to_story()
	await overturned.turn_over()


## Debug > Go to a room (v0.9.41, Jaime: "I need the ability to teleport to rooms. It would make
## my testing much faster"): every room tonight's compound has, by part of the compound, and
## where you'd stand just inside one of its doors. Locks don't matter: it's for testing.
func debug_room_spots() -> Dictionary:
	var spots := {}
	for e in doors:
		var inward: Vector3 = e.inward
		var at: Vector3 = (e.pos as Vector3) + inward * 1.0 + Vector3(0, 0.05, 0)
		var room := _room_at(at)
		if room == "" or spots.has(room):
			continue
		spots[room] = {"room": room, "pos": at, "yaw": atan2(-inward.x, -inward.z)}
	return spots


func _debug_pick_room() -> Dictionary:
	var spots := debug_room_spots()
	var parts := {"residence": "The house", "grounds": "The grounds", "lab": "The lab", "crypt": "The crypt"}
	var by_part := {}
	for room: String in spots:
		var part: String = str(random_rooms[room].region) if random_rooms.has(room) else str(story.STORY_REGIONS.get(room, "residence")) if story else "residence"
		if not by_part.has(part):
			by_part[part] = []
		(by_part[part] as Array).append(room)
	var names: Array = []
	var keys: Array = []
	for k in ["residence", "grounds", "lab", "crypt"]:
		if by_part.has(k):
			keys.append(k)
			names.append("%s (%d rooms)" % [parts[k], (by_part[k] as Array).size()])
	while true:
		var i: int = await hud.choose("Go to a room", names + ["Back"], true, "You're in: %s. Locks are ignored." % (_room if _room != "" else "nowhere"))
		if i < 0 or i >= keys.size():
			return {}
		var rooms: Array = by_part[keys[i]]
		rooms.sort()
		var j: int = await hud.choose(parts[keys[i]], rooms + ["Back"], true, "Pick a room to go to.")
		if j >= 0 and j < rooms.size():
			return spots[rooms[j]]
	return {}


## Debug > Sound check: shows everything about the way to the speakers, plays a test tone and
## says what became of it, and lets the player move the game to another sound output.
func _sound_check() -> void:
	var SC = GameState.SOUND_CHECK
	var note := ""
	PlayLog.add("sound", "sound check opened: " + " | ".join(SC.status_lines()))
	while true:
		var opts := ["Play test sound", "Next sound output", "Turn P.M. up in the system mixer", "Back"]
		var sub := "\n".join(SC.status_lines())
		if note != "":
			sub = note + "\n\n" + sub
		var i: int = await hud.choose("Sound check", opts, true, sub)
		if i == 0:
			note = await _play_test_sound()
		elif i == 1:
			var before := AudioServer.output_device
			var dev: String = SC.next_device()
			AudioServer.output_device = dev
			GameState.settings["sound_device"] = "" if dev == "Default" else dev
			GameState.save_settings()
			# Moving the output takes a moment; let it settle before the tone.
			for _f in 10:
				await get_tree().process_frame
			PlayLog.add("sound", "sound output moved from \"%s\" to \"%s\" (now \"%s\")" % [before, dev, AudioServer.output_device])
			note = "Moved to \"%s\". " % AudioServer.output_device + await _play_test_sound()
		elif i == 2:
			var said: String = SC.mixer_turn_up()
			PlayLog.add("sound", said)
			GameState.log_event("debug", {"mixer_turn_up": said})
			note = said + " " + await _play_test_sound()
		else:
			break


## Plays a one-second tone on the main bus while paused, watches what Godot mixes, and says what happened.
func _play_test_sound() -> String:
	var SC = GameState.SOUND_CHECK
	var p := AudioStreamPlayer.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.bus = "Master"
	p.stream = SC.test_tone()
	add_child(p)
	p.play()
	var peak := -200.0
	var mixing := true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1200:
		await get_tree().process_frame
		peak = maxf(peak, maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0)))
		if Time.get_ticks_msec() - t0 > 300 and SC.ms_since_mix() > 500:
			mixing = false
	p.queue_free()
	var said: String = SC.verdict(peak, mixing, SC.mixer_state())
	PlayLog.add("sound", "test sound: peak %.0f dB, mixing %s. %s" % [peak, "yes" if mixing else "NO", said])
	GameState.log_event("debug", {"test_sound_peak_db": int(peak), "mixing": mixing, "device": AudioServer.output_device})
	return said


## Hands the reporter the shotgun and ten shells (even with full pockets) and readies it.
func _debug_give_shotgun() -> void:
	GameState.log_event("debug", {"shotgun": true})
	if not GameState.has_item("shotgun"):
		GameState.inventory.append("shotgun")
	GameState.set_loaded("shotgun", 2)
	GameState.shells += 10
	GameState.equipped = "shotgun"


## Hands the reporter the revolver (even with full pockets) and readies it.
func _debug_give_gun() -> void:
	if not GameState.has_item("revolver"):
		GameState.inventory.append("revolver")
	GameState.equipped = "revolver"


## One use off a melee weapon. When it's worn out, it breaks.
func _wear(w: String) -> void:
	if not GameState.wear.has(w) or GameState.ITEMS[w].get("unbreakable", false):
		return
	GameState.wear[w] = int(GameState.wear[w]) - 1
	if GameState.wear[w] <= 0:
		GameState.remove_item(w)
		GameState.log_event("broke", {"weapon": w})
		hud.show_message("The %s gives out. Useless now." % GameState.item_name(w).to_lower(), 2.5)


func _hit_flash(r: Node3D) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.3, 0.2)
	l.light_energy = 1.5
	l.omni_range = 1.5
	l.position = Vector3(0, 1.3, 0)
	r.add_child(l)
	create_tween().tween_property(l, "light_energy", 0.0, 0.25).finished.connect(l.queue_free)


var _shot_sound: AudioStreamPlayer
var _blast_sound: AudioStreamPlayer

## `heavy`: the shotgun, a deeper, longer boom and a bigger flash.
func _gunshot(heavy := false) -> void:
	if heavy:
		_shotgun_blast()
		return
	if _shot_sound == null:
		_shot_sound = AudioStreamPlayer.new()
		var rate := 16000
		var n := rate / 3
		var data := PackedByteArray()
		data.resize(n * 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for i in n:
			var env := exp(-float(i) / (rate * 0.05))
			var v := (rng.randf() * 2.0 - 1.0) * env + sin(TAU * 70.0 * i / rate) * env * 0.6
			data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0 * 0.8))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = rate
		wav.data = data
		_shot_sound.stream = wav
		_shot_sound.volume_db = -4.0
		_shot_sound.bus = "SFX"
		add_child(_shot_sound)
	_shot_sound.play()
	# The shot lights the whole room for an instant, and there's fire at the barrel
	var muzzle := player.global_position + Vector3(0, 1.3, 0) - player.global_transform.basis.z * 0.6
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.85, 0.5)
	flash.light_energy = 7.0
	flash.omni_range = 11.0
	add_child(flash)
	flash.global_position = muzzle
	var ft := create_tween()
	ft.tween_interval(0.035)
	ft.tween_property(flash, "light_energy", 0.0, 0.09)
	ft.finished.connect(flash.queue_free)
	_spark(muzzle - player.global_transform.basis.z * 0.12, 0.16, Color(1.0, 0.9, 0.55), 0.05)


func _shotgun_blast() -> void:
	if _blast_sound == null:
		_blast_sound = AudioStreamPlayer.new()
		var rate := 16000
		var n := rate / 2
		var data := PackedByteArray()
		data.resize(n * 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 23
		var low := 0.0
		for i in n:
			# Noise run through a soft low-pass, longer tail than the revolver, and a deep thump
			var env := exp(-float(i) / (rate * 0.09))
			low = lerpf(low, rng.randf() * 2.0 - 1.0, 0.35)
			var v := low * env * 1.6 + sin(TAU * 48.0 * i / rate) * exp(-float(i) / (rate * 0.12)) * 0.8
			data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0 * 0.85))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = rate
		wav.data = data
		_blast_sound.stream = wav
		_blast_sound.volume_db = -2.0
		_blast_sound.bus = "SFX"
		add_child(_blast_sound)
	_blast_sound.play()
	var muzzle := player.global_position + Vector3(0, 1.3, 0) - player.global_transform.basis.z * 0.75
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.8, 0.45)
	flash.light_energy = 9.0
	flash.omni_range = 13.0
	add_child(flash)
	flash.global_position = muzzle
	var ft := create_tween()
	ft.tween_interval(0.05)
	ft.tween_property(flash, "light_energy", 0.0, 0.12)
	ft.finished.connect(flash.queue_free)
	_spark(muzzle - player.global_transform.basis.z * 0.15, 0.26, Color(1.0, 0.85, 0.5), 0.07)


## Where the last shot that missed everyone struck (Vector3.INF if it hit nothing solid).
var last_miss := Vector3.INF


## A shot that hits nobody still lands somewhere: a spark and a crack where it meets the wall.
func _miss_spark() -> void:
	last_miss = Vector3.INF
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var from := player.global_position + Vector3(0, 1.3, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 30.0)
	q.exclude = _people_rids()
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	last_miss = hit.position
	var at: Vector3 = hit.position + (hit.normal as Vector3) * 0.05
	_spark(at, 0.1, Color(1.0, 0.8, 0.45), 0.12)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.4)
	l.light_energy = 1.6
	l.omni_range = 2.2
	add_child(l)
	l.global_position = at
	create_tween().tween_property(l, "light_energy", 0.0, 0.14).finished.connect(l.queue_free)
	Sfx.play("tick", -6.0, 1.8)


## A flat burst of light that faces the camera for a moment (muzzle fire, a ricochet).
func _spark(at: Vector3, size: float, color: Color, seconds: float) -> void:
	var h := size * 0.5
	var w := size * 0.16
	# A four-pointed star: two thin diamonds crossed
	var s := _flat_shape([
		Vector3(-h, 0, 0), Vector3(0, w, 0), Vector3(h, 0, 0), Vector3(-h, 0, 0), Vector3(h, 0, 0), Vector3(0, -w, 0),
		Vector3(0, h, 0), Vector3(w, 0, 0), Vector3(0, -h, 0), Vector3(0, h, 0), Vector3(0, -h, 0), Vector3(-w, 0, 0)], color, false)
	add_child(s)
	s.global_position = at
	get_tree().create_timer(seconds, false).timeout.connect(s.queue_free)


## Kept, one for each colour: a material nobody uses takes its shader with it, and the next shot would
## have to compile it again (in a browser, a stop of up to half a second at every shot).
var _flat_mats := {}

func _flat_mat(color: Color, on_top: bool) -> StandardMaterial3D:
	var key := [color, on_top]
	if not _flat_mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.no_depth_test = on_top
		_flat_mats[key] = mat
	return _flat_mats[key]


## A flat, unlit shape made of triangles that always faces the camera.
func _flat_shape(points: Array, color: Color, on_top: bool) -> MeshInstance3D:
	var mat := _flat_mat(color, on_top)
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	for p in points:
		m.surface_add_vertex(p)
	m.surface_end()
	var node := MeshInstance3D.new()
	node.mesh = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Shows a lead you just found, then files it in the notebook.
func _read_lead(id: String) -> void:
	_busy = true
	get_tree().paused = true
	await hud.choose(GameState.item_name(id), ["Put it in your notebook"], false, GameState.lead_text(id, "desc"))
	get_tree().paused = false
	_busy = false
	_ui_cd = 0.3
	if id == "lead_trial" and story:
		story.trigger("moment", {"room": _room, "name": "forms_taken"})   # L07
	if not GameState.meta.get("hint_evidence", false):
		GameState.meta["hint_evidence"] = true
		GameState.save_meta()
		hud.flash_hint("Evidence only counts once it's sent home. Find a typewriter.", 7.0)
	else:
		hud.show_message("Noted. It isn't safe until it's sent.", 2.5)


func _cabinet_prompt() -> String:
	if GameState.world("cabinet_open"):
		return "" if GameState.flags.get("cabinet_searched", false) else "Search cabinet"
	return "Open padlock" if GameState.knows("cabinet_code") else "Examine cabinet"


func _cabinet_action() -> void:
	if not GameState.world("cabinet_open"):
		if not GameState.knows("cabinet_code"):
			hud.show_message("A filing cabinet, chained shut with a three-digit padlock. You don't know the code.", 4.0)
			return
		GameState.remember("cabinet_open")
		GameState.log_event("opened", {"what": "the records cabinet"})
		hud.show_message("You dial %s. The padlock falls open." % GameState.fact("cabinet_code"), 3.0)
		return
	GameState.flags["cabinet_searched"] = true
	if not GameState.is_sent("lead_shipping"):
		GameState.add_lead("lead_shipping")
		_read_lead("lead_shipping")
	elif GameState.add_item("bandages"):
		GameState.log_event("pickup", {"id": "bandages"})
		hud.show_message("Behind the files, a first-aid tin. You take the Bandages.", 3.0)
	else:
		hud.show_message("Only files. Nothing you can use.", 2.5)


## The pick-up screen: the item up close, turning, with what it is, and what to do with it.
## Returns "take", "leave", or "swap:<id>" (the item of yours to leave in its place) when your
## hands are full. `title` is the item's name as shown (with a count for rounds and shells).
func _pickup_screen(id: String, count: int, title: String) -> String:
	_busy = true
	get_tree().paused = true
	hud.set_prompt("")
	Sfx.play("ui_open", -6.0)
	var pic: Control = inventory_ui.model_picture(id, count, Vector2(96, 96))
	var desc := str(GameState.ITEMS[id].get("desc", ""))
	var result := "leave"
	var sel := 0
	while true:
		var fits := GameState.fits(id)
		var opts := ["Pick up", "Leave it"] if fits else ["Swap", "Leave it"]
		var sub := desc
		if not fits:
			sub += "\n\nYour hands are full. Swap leaves something of yours here in its place."
		hud.picture_next(pic)
		var c: int = await hud.choose_at(title, opts, true, sub, sel)
		if c != 0:
			break   # Leave it, or backed out
		if fits:
			result = "take"
			break
		var names := []
		for x in GameState.inventory.size():
			names.append(GameState.stack_label(GameState.stack_at(x)))
		names.append("Back")
		hud.picture_next(pic)
		var k: int = await hud.choose("Leave what in its place?", names, true,
			"It stays here on the floor, and you can come back for it. The %s takes its place." % GameState.item_name(id))
		if k >= 0 and k < GameState.inventory.size():
			result = "swap:%d" % k   # by slot: two packs of bandages are two different things to leave
			break
		sel = 0
	pic.queue_free()
	GameState.log_event("pickup_screen", {"id": id, "chose": result})
	get_tree().paused = false
	_busy = false
	_ui_cd = 0.3
	return result


## An item box, as in the first Resident Evil: one in every safe room, by the typewriter, and every
## one of them opens on the same space (GameState.box). `local` is where it stands in the room,
## `front` the way its lid opens to.
func add_item_box(room: Node3D, local: Vector3, front: Vector3) -> Node3D:
	var b := Node3D.new()
	b.name = "ItemBox"
	b.position = local
	b.rotation.y = D.yaw_to(front)
	room.add_child(b)
	# A faint glow on the wood and brass, so the box reads in a dark room through a far camera,
	# the way the item box stands out in the old games.
	var wood := D.mat("leather", Vector2(1, 1), Color.WHITE, 0.12)
	var lid := D.mat("wood", Vector2(1, 1), Color.WHITE, 0.1)
	var iron := D.mat("iron")
	var brass := D.mat("brass", Vector2(1, 1), Color.WHITE, 0.25)
	# A leather-covered trunk: the body, a wooden lid that overhangs it a little, two iron bands over both
	D.box(b, Vector3(0.8, 0.38, 0.46), Vector3(0, 0.19, 0), wood)
	D.box(b, Vector3(0.84, 0.1, 0.5), Vector3(0, 0.43, 0), lid)
	for x in [-0.27, 0.27]:
		D.box(b, Vector3(0.06, 0.5, 0.5), Vector3(x, 0.245, 0), iron)
	D.box(b, Vector3(0.86, 0.04, 0.52), Vector3(0, 0.02, 0), iron)
	# A brass hasp and lock plate on the front, and handles at the ends
	D.box(b, Vector3(0.12, 0.14, 0.02), Vector3(0, 0.33, 0.255), brass)
	D.box(b, Vector3(0.04, 0.06, 0.03), Vector3(0, 0.25, 0.262), D.flat(Color(0.1, 0.08, 0.05)))
	for x in [-0.42, 0.42]:
		D.box(b, Vector3(0.02, 0.04, 0.16), Vector3(x, 0.3, 0), iron)
	_solid(room, Vector3(0.86, 0.5, 0.52), local + Vector3(0, 0.25, 0), b.rotation.y)
	var at := room.global_position + local + front.normalized() * 0.7
	var entry := _add_interactable(
		func() -> Vector3: return at,
		1.1,
		func() -> String: return "Open the item box",
		_item_box)
	entry.item_box = true
	item_boxes.append(b)
	return b


## Opening an item box: put things in, take things out. What's in it is the same in every box.
func _item_box() -> void:
	_busy = true
	get_tree().paused = true
	hud.set_prompt("")
	Sfx.play("ui_open", -6.0)
	GameState.log_event("item_box", {"room": _room, "in_box": GameState.box.size()})
	box_ui.open()
	await box_ui.closed
	Sfx.play("ui_close", -6.0)
	get_tree().paused = false
	_busy = false
	_ui_cd = 0.3


func _save_prompt(title := "The typewriter") -> void:
	if GameState.last_edition != "":
		hud.show_message(EGGS_SCRIPT.NO_TYPEWRITER, 3.5)
		return
	if last_walk.kind != "":
		hud.show_message(story.line("walk.typewriter"), 3.5)
		return
	_busy = true
	get_tree().paused = true
	var blocked: String = endgame.typewriter_block()
	if blocked != "":
		await hud.choose(title, ["Leave it"], true, blocked)
		get_tree().paused = false
		_busy = false
		_ui_cd = 0.3
		return
	var can_send := GameState.sendable()
	var news: bool = OVERTURNED_SCRIPT.can_wire()   # the compound turned over: that's worth a wire by itself
	var opts := []
	if not can_send.is_empty():
		opts.append("Send evidence home (%d)" % can_send.size())
	elif news:
		opts.append("Send word home")
	opts.append("Pause the night")
	opts.append("Leave it")
	var ready_ := can_send.map(func(id) -> String: return GameState.item_name(id))
	if news:
		ready_.append("the compound is upside down")
	var sub := "Nothing to send yet. Evidence you find goes in your notebook until you send it." if ready_.is_empty() \
		else "Ready to send: %s.\nOnce sent, it's safe even if you don't make it out. The night goes on." % ", ".join(ready_)
	if ready_.is_empty() and OVERTURNED_SCRIPT.on():
		sub = "Nothing new to send. The office knows which way up you are. Evidence you find goes in your notebook until you send it."
	# Copies of the files you've read go down the line too, so the next reporter has them
	var copies: int = lore.send_copies() if lore else 0
	if copies > 0:
		sub += "\nYou type up the files you've read (%d). The office will keep copies." % copies
	sub += endgame.typewriter_note()
	var i: int = await hud.choose(title, opts, true, sub)
	var pick: String = opts[i] if i >= 0 else "Leave it"
	if pick.begins_with("Send"):
		endgame.typewriter_used()
		var sent_now: Array = GameState.sendable()
		var lines: Array = GameState.send_leads(OVERTURNED_SCRIPT.WIRE if news else {})
		if story and not sent_now.is_empty():
			story.trigger("dispatch_sent", {"room": _room, "lines": lines, "ids": sent_now})
		hud.paper_next()
		await hud.choose("Dispatch sent", ["Keep going"], false,
			lines[0] + "\n\n" + "\n".join(lines.slice(1)) + "\n\nSafe now, even if you don't come back.")
		if news:
			var back: String = overturned.wired()
			if back != "":
				Sfx.play("typewriter")
				hud.paper_next()
				await hud.choose("The Courier, by wire", ["Keep going"], false, "TO REPORTER %d  %s\n\n%s" % [int(GameState.meta.reporter), GameState.clock_time(), back])
	elif pick == "Pause the night":
		var c: int = await hud.choose("Pause here and return to the title?", ["Pause", "Keep going"], true,
			"You can pick up from this spot later. It won't save you if you die.")
		if c == 0:
			endgame.typewriter_used()
			await menus.suspend()
			return
	get_tree().paused = false
	_busy = false
	_ui_cd = 0.3


func _on_player_hurt(health: int) -> void:
	GameState.log_event("hurt", {"room": _room, "health": health})
	hud.flash()
	_hit_stop([player], 0.08)
	_camera_kick(0.09)
	hud.show_condition(player.condition())


## The reporter is gone. There's no going back to a safe room: the night is reviewed,
## and the next reporter is sent.
func _on_player_died() -> void:
	_dead = true
	hud.set_prompt("")
	hud.set_hint("")
	var hour: String = endgame.hour_name()
	if eggs:
		eggs.leave_satchel(player.global_position, _room)   # Hardcore: the ribbons stay where you fell
	var summary := GameState.end_night("caught in " + _room)
	Recorder.finish("missing", summary)
	if GameState.last_edition != "":
		await eggs.last_edition_lost()
		return
	await get_tree().create_timer(0.8).timeout
	await hud.fade(1.0, 1.6).finished
	hud.show_message("The meeting will begin without you.", 4.0)
	await get_tree().create_timer(3.5).timeout
	hud.show_message("")
	match GameState.mode:
		"long_night":
			# The Long Night is one reporter, once: back to the title
			var best := maxi(int(GameState.story_meta().get("best_long_night", 0)), int(summary.time))
			GameState.story_record("best_long_night", best)
			var rest := put_to_rest()
			hud.paper_next()
			await hud.choose("THE LONG NIGHT", ["Back to the title"], false,
				"%s didn't see the dawn. They held out until the bell for %s, %s in, and were last seen in the %s.\n\nPut to rest: %d of %d Kept.\nLongest so far: until %s." % [
					_who(summary), hour, GameState.minutes_of(float(summary.time)), _room, rest.x, rest.y, ENDGAME_SCRIPT.hour_at(best).name])
			GameState.pending = ""
		"unbroken":
			var pages := _post_mortem_pages(summary)
			pages[-1].blocks.append_array(["", "Unbroken ends with one reporter. The next run starts from nothing."])
			await _show_pages(pages, ["Back to the title"])
			GameState.erase_mode("unbroken")
			GameState.pending = ""
		_:
			await _show_pages(_post_mortem_pages(summary), ["Send the next reporter"])
			GameState.pending = "night"
			GameState.intro_due = true
	get_tree().reload_current_scene()


## The Long Night is over: the reporter saw the dawn.
func _long_night_dawn() -> void:
	if _dead:
		return
	_dead = true
	hud.set_prompt("")
	GameState.story_record("long_night_won", true)
	GameState.story_record("best_long_night", maxi(int(GameState.story_meta().get("best_long_night", 0)), int(GameState.night_time)))
	var rest := put_to_rest()
	var summary := GameState.end_night("saw the dawn")
	Recorder.finish("dawn", summary)
	get_tree().paused = true
	Sfx.play("bell", -4.0)
	await hud.fade(1.0, 2.5).finished
	hud.paper_next()
	await hud.choose("DAWN", ["Back to the title"], false,
		"Grey light comes in under the doors. The Kept stop where they stand, and one by one they lie down.\n\n%s saw the dawn. %d of %d Kept put to rest." % [_who(summary), rest.x, rest.y])
	get_tree().paused = false
	GameState.pending = ""
	get_tree().reload_current_scene()


## The name of the reporter a night's summary is about (the Courier's voice: never the number).
func _who(s: Dictionary) -> String:
	return str(s.name) if s.has("name") and str(s.name) != "" else GameState.reporter_name(int(s.get("reporter", 0)))


## The post-mortem as one text (tests and the shot tools): every page, in order.
func _post_mortem_text(s: Dictionary) -> String:
	var out := []
	for p in _post_mortem_pages(s):
		if not out.is_empty():
			out.append("\n" + str(p.title))
		out.append("\n".join(_trim_blocks(p.blocks)))
	return "\n".join(out)


## The post-mortem (X02). Two pages, written by the office: tonight (who, where and when, what
## reached the office and what it showed, what went with them, what's left open), then the story
## so far (what everything sent home adds up to, what's still unknown, the board). Each page is a
## list of lines ("" for a gap); _show_pages splits a page that's too long for the screen.
func _post_mortem_pages(s: Dictionary) -> Array:
	var t := float(s.get("time", 0.0))
	var room := str(s.get("cause", "")).trim_prefix("caught in ").trim_prefix("the ")
	var tonight := [_pm("press.pm.missing", {"name": _who(s), "room": room, "clock": GameState.clock_time(),
		"minutes": GameState.minutes_of(t)}), ""]
	# What reached the office tonight, and what each piece showed
	var sent_ids: Array = s.get("sent_ids", _lead_ids(s.get("sent", [])))
	if (s.get("sent", []) as Array).is_empty():
		tonight.append(_pm("press.pm.went_well_none"))
	else:
		tonight.append(_pm("press.pm.went_well", {"list": _join(s.sent)}))
		for id in sent_ids:
			var means := _pm("means." + str(id))
			if means != "":
				tonight.append("- " + means)
	if eggs and eggs.dropped_in_first():
		tonight.append(_pm("press.pm.drop_in"))
	var lost: Array = s.get("lost", [])
	var hits := int(s.get("hits", 0))
	tonight.append(_pm("press.pm.didnt_lost", {"list": _join(lost)}) if not lost.is_empty()
		else _pm("press.pm.didnt_hits", {"list": "%d %s" % [hits, "hit" if hits == 1 else "hits"]}))
	# X02: what they had on them. Since v0.9.30 it all waits on them for the next reporter.
	var carried: Array = s.get("carried", [])
	var on_them := []
	if not carried.is_empty():
		on_them.append(_pm("press.postmortem.carried", {"list": _join(carried)}))
	if (not carried.is_empty() or not lost.is_empty()) and str(s.get("cause", "")).begins_with("caught in "):
		on_them.append(_pm("press.pm.find_them"))
	if not on_them.is_empty():
		tonight.append(" ".join(on_them))
	tonight.append(_pm("press.pm.action", {"list": eggs.action_item(s) if eggs else "send home what you find."}))
	var opened: Array = s.get("opened", [])
	if not opened.is_empty():
		tonight.append(_pm("press.pm.left_open", {"list": _join(opened)}))
	if awake():
		var rest := put_to_rest()
		var best := maxi(int(GameState.meta.get("best_rest", 0)), rest.x)
		GameState.meta["best_rest"] = best
		GameState.save_meta()
		tonight.append("")
		tonight.append("Put to rest: %d of %d Kept. Best night so far: %d." % [rest.x, rest.y, best])
	var extra: Array = endgame.post_mortem_lines() if endgame else []
	if not extra.is_empty():
		tonight.append("")
		tonight.append_array(extra)

	# The story so far: everything every reporter sent home, put together
	var file := []
	var known: Array = story.office_file() if story else []
	if known.is_empty():
		file.append(_pm("press.pm.so_far_nothing"))
	else:
		var n := (GameState.meta.get("history", []) as Array).size()
		file.append(_pm("press.pm.so_far_head", {"count": "one reporter" if n <= 1 else "%d reporters" % n}))
		for k in known:
			file.append("- " + str(k))
	var open_q: Array = story.teases() if story else []
	if not open_q.is_empty():
		file.append("")
		file.append(_pm("press.pm.unknown"))
		for q in open_q:
			file.append("- " + str(q))
	if story:
		# The editor's note on the board says what comes next (the next briefing shows the board)
		file.append(story.board_note())
	var lost_names := GameState.lost_names()
	if not lost_names.is_empty():
		file.append(_pm("press.pm.lost_names", {"list": _join(lost_names)}))
	# The small print: how much of tonight's compound has been walked, and the night's seed
	var foot := []
	if eggs:
		var pct: float = eggs.explored(_bounds.keys())
		foot.append(_pm("press.pm.explored_past" if pct > 100.0 else "press.pm.explored", {"list": "%.2f%%" % pct}))
	foot.append("Night seed %d" % int(s.get("night_seed", 0)))
	tonight.append("   ".join(foot))
	if GameState.world("met_observer"):
		tonight.append("Filed by the Observer, Monitor Room.")
	return [{"title": "POST-MORTEM", "blocks": tonight}, {"title": _pm("press.pm.so_far_title"), "blocks": file}]


func _pm(key: String, ctx := {}) -> String:
	return story.line(key, ctx) if story else ""


## Lead ids for lead names (an old summary has only the names).
func _lead_ids(names: Array) -> Array:
	var out := []
	for id in GameState.LEADS:
		if names.has(GameState.LEADS[id].name):
			out.append(id)
	return out


## A page's lines without gaps at its top or bottom.
func _trim_blocks(blocks: Array) -> Array:
	var b := blocks.duplicate()
	while not b.is_empty() and str(b[0]) == "":
		b.pop_front()
	while not b.is_empty() and str(b[-1]) == "":
		b.pop_back()
	return b


## A page's lines cut into screens that each show whole on this screen (or `scr`).
func _fit_page(title: String, blocks: Array, options: Array, scr := Vector2.ZERO) -> Array:
	var out := []
	var cur := []
	for b in blocks:
		if cur.is_empty() and str(b) == "":
			continue
		var tried := _trim_blocks(cur + [b])
		if cur.is_empty() or hud.page_fits(title, "\n".join(tried), options, scr):
			cur.append(b)
		else:
			out.append("\n".join(_trim_blocks(cur)))
			cur = [] if str(b) == "" else [b]
	if not _trim_blocks(cur).is_empty():
		out.append("\n".join(_trim_blocks(cur)))
	return out


## Shows pages on paper, one screen at a time. Every screen but the last has one option: on to the
## next screen ("Read on", or press.pm.to_story into a new page). Returns the last screen's pick.
func _show_pages(pages: Array, options: Array) -> int:
	var shown := []
	# Measured as a screen with one option, the longest any screen here could have
	var widest := ""
	for o in [_pm("press.pm.read_on"), _pm("press.pm.to_story")] + options:
		if str(o).length() > widest.length():
			widest = str(o)
	for p in pages:
		for text in _fit_page(str(p.title), p.blocks, [widest] if options.size() <= 1 else options):
			shown.append({"title": str(p.title), "text": text})
	var picked := -1
	for i in shown.size():
		var last := i == shown.size() - 1
		var opts: Array = options
		if not last:
			opts = [_pm("press.pm.read_on") if shown[i + 1].title == shown[i].title else _pm("press.pm.to_story")]
		hud.paper_next()
		picked = await hud.choose(shown[i].title, opts, false, shown[i].text)
	return picked


func _join(items: Array) -> String:
	if items.size() <= 1:
		return "".join(items)
	return ", ".join(items.slice(0, -1)) + " and " + items[-1]


# ---------------------------------------------------------------- the Observer and the founder

## The Observer ran Perennial's trial, then took the tonic. He knows every reporter by number.
func _observer_lines() -> Array:
	var n := int(GameState.meta.reporter)
	var out := [
		"You: \"I'm with the Courier.\"",
		"\"Reporter number %d. Yes. You're on that screen.\" He taps a monitor. It's you, from above." % n,
	]
	var hist: Array = GameState.meta.history
	if not hist.is_empty():
		var last: Dictionary = hist[-1]
		var where := str(last.get("cause", "")).trim_prefix("caught in ")
		out.append("\"Number %d lasted %s on the tape. Last seen: %s. I wrote it up. I write all of them up.\"" % [int(last.get("reporter", n - 1)), GameState.minutes_of(float(last.get("time", 0.0))), where])
	out.append("\"I ran the trial for Perennial. Then I took the tonic myself. Now I only watch.\"")
	out.append("\"Trial Seven was endurance. They never tire now. We keep them in Cold Storage. Mostly.\"")
	out.append("\"If anyone printed what's on these tapes, nobody would buy another bottle.\" He doesn't seem worried.")
	out.append("\"Father Ashgrove is below. He's expecting the press. He's always expecting the press.\"")
	return out


## What the office already has. Father Ashgrove reads every dispatch.
func _office_has(ids: Array) -> int:
	return ids.filter(func(id) -> bool: return GameState.is_sent(id)).size()


## How Father Ashgrove greets the press. He reads everything that goes down his wire, so what he
## says he has read has to have been sent, and by whom he says: the first reporter has nobody before
## them, only their own words (Jaime, 26 Dec: "He should say that he has read everything I have sent
## back for publishing and can't wait for the story to run").
func founder_opening() -> String:
	var n := int(GameState.meta.reporter)
	var mine: bool = GameState.sent_tonight()
	var theirs: bool = GameState.sent_before_tonight()
	var says := ""
	if n <= 1:
		says = "I have read everything you have sent back for publishing, every word of it. I cannot wait for the story to run." if mine \
			else "Not one line of yours has gone down my wire, and I had so hoped to read you. Send it back for publishing, child. I cannot wait for the story to run."
	else:
		var them := "colleague" if n == 2 else "colleagues"
		if theirs:
			says = "I have read every word your %s sent home%s." % [them, ", and every word of yours" if mine else ""]
		else:
			says = "Your %s sent nothing home. %s" % [them, "You have, and I have read every word of it." if mine else "Nor have you, and I had so hoped to read you."]
	var open := "An old man in a black cassock is reading the Courier at his desk, close to the candle, one finger moving under the lines. His hands are spotted and perfectly steady. He folds the paper in half, and in half again, before he looks up.\n\n\"Number %d. Sit down, child. %s\"" % [n, says]
	var said: Array = GameState.briefing()
	if not said.is_empty():
		open += "\n\nHe recites one %sfrom memory, word for word: \"%s\"" % ["of your lines " if n <= 1 else "", said[-1]]
	return open


## The conversation at the bottom of the compound. He wants the story printed: a headline about
## a man who doesn't die sells his tonic. The evidence the office already has decides what the
## story says, and so how the night ends.
func _founder_talk(r: Node3D) -> void:
	player.face_point(r.global_position)
	GameState.log_event("talk", {"who": "founder"})
	_busy = true
	get_tree().paused = true
	var title := "Father Silas Ashgrove"
	if not GameState.flags.get("met_founder", false):
		GameState.flags["met_founder"] = true
		GameState.remember("knows_founder")
		r.put_paper_down()
		await hud.choose(title, ["Go on"], false, founder_opening())
		var aside: String = story.line("ashgrove.desk")   # from the third reporter on, he has a word about them first
		await hud.choose(title, ["Go on"], false, (aside + "\n\n" if aside != "" else "") +
			"\"I want it printed. All of it. A man who laid that cornerstone in 1931, and still in his pulpit. Have you any notion, child, how many bottles of tonic such a headline will sell?\"")
	await eggs.founder_lenses(title)
	# Clara's last letter stays unspoken: he slit it open this autumn, and never says so (Jaime, 12 Dec).
	var outcome := ""
	while outcome == "":
		var asks := ["Why do you want it printed?", "The story isn't about you living forever.", "Leave"]
		if overturned.can_look():
			asks.insert(2, "Look at him through the spectacles")
		for name_ in FOUNDER_NAMES:   # the two he has numbers for, once the reporter has met them tonight
			if GameState.flags.get(FOUNDER_NAMES[name_][0], false) and not GameState.flags.get("asked_him_" + name_, false):
				asks.insert(asks.size() - 1, FOUNDER_NAMES[name_][1])
		if last_walk.can_say():
			asks.insert(asks.size() - 1, LAUDS_ASK)   # the third ending
		var i: int = await hud.choose(title, asks, true,
			"He waits, pen in hand, as if he's going to take notes on your answer.")
		if i >= 0 and asks[i] == "Look at him through the spectacles":
			if await overturned.founder_reveal(title):
				outcome = "overturned"
			continue
		if i >= 0 and asks[i] == LAUDS_ASK:
			await last_walk.tell(title)
			outcome = "lauds"
			continue
		var of := FOUNDER_NAMES.keys().filter(func(k) -> bool: return i >= 0 and asks[i] == FOUNDER_NAMES[k][1])
		if not of.is_empty():
			GameState.flags["asked_him_" + str(of[0])] = true
			await hud.choose(title, ["Go on"], false, story.line("ashgrove.asked." + str(of[0])))
			continue
		if i == asks.size() - 1:
			i = 2   # Leave
		match i:
			0:
				await hud.choose(title, ["Go on"], false,
					"\"Nobody believes an advertisement. I learned that selling this tonic by post before you were born. But they believe the newspaper. Your editor will put it on the front page, and come Monday there will be a line around the block.\"")
			1:
				outcome = await _founder_challenge(title)
			_:
				await hud.choose(title, ["Leave"], false, "\"The lift is where you left it. Go carefully, and write well.\"")
				outcome = "leave"
	get_tree().paused = false
	_busy = false
	_ui_cd = 0.3
	match outcome:
		"overturned":
			overturned.turn_over()
		"expose":
			hud.show_message(story.line("walk.expose.start"), 5.5)
			last_walk.begin("expose", _ending_expose)
		"his_story":
			hud.show_message(story.line("walk.his_story.start"), 5.5, "founder")
			last_walk.begin("his_story", _ending_his_story)
		"lauds":
			last_walk.run()
		"choir":
			_call_choir()


const LAUDS_ASK := "She wanted to ring Lauds."

## Names he has replaced with numbers: tonight's flag, and what the reporter asks him.
const FOUNDER_NAMES := {
	"june": ["june_named", "What have you done to June Hadley?"],
	"tom": ["tom_asked", "Nell Garrow is looking for her brother."],
}


## You tell him the story will be about what the tonic does. Whether he believes you depends on
## what reached the office: the trial (consent forms and tapes) and who he is (reel or cornerstone).
func _founder_challenge(title: String) -> String:
	var verdict := _founder_verdict()
	if verdict == "expose":
		await hud.choose(title, ["Go on"], false,
			"You tell him what the office has: the consent forms, the tapes, the subjects who answer to \"Father\" and nothing else, and %s.\n\nHe reads it all again, slowly. For the first time, he looks his age." % _proof())
		await hud.choose(title, ["Go on"], false, "\"Sixty-two years,\" he says at last. \"And nobody will wish to live forever, will they, if forever looks like that.\"\n\nBehind you, the singing stops.")
		return "expose"
	if verdict == "choir":
		await hud.choose(title, ["Go on"], false,
			"He smiles less. \"A piece of a trial proves nothing, child. Trials go wrong. Any man of science will tell you so. And none of it says who I am.\"\n\nHe rings a small bell on the desk. Behind you, the singing stops.")
		return "choir"
	var i: int = await hud.choose(title, ["Write the story he wants", "Say nothing"], false,
		"\"Your story is about whatever your office receives. And your office has received only what I let you find.\" He slides a typed page across the desk. A headline is already on it.")
	if i == 0:
		return "his_story"
	await hud.choose(title, ["Go on"], false, "\"Then the next one will. There is always a next one. %s\" He rings a small bell on the desk. Behind you, the singing stops." % _founder_next_one())
	return "choir"


## Which proof of who he is reached the office, as the reporter puts it to him.
func _proof() -> String:
	if GameState.is_sent("lead_reel"):
		return "his own voice on a reel dated last month"
	if GameState.is_sent("lead_congregation"):
		return "a photograph of the congregation of 1931 with his face in the middle of it"
	return "his name on a cornerstone laid in 1931"


## Why he isn't worried about you. The Courier has sent him nobody before the first reporter.
func _founder_next_one() -> String:
	return "When you do not come home, the Courier will send me another." if int(GameState.meta.reporter) <= 1 \
		else "The Courier has never once failed to send me another."


## What he makes of the challenge: "expose" when the office has the whole trial and proof of who
## he is, "choir" when it has part of the trial, "offer" when it has none (he offers his story).
func _founder_verdict() -> String:
	var harm := _office_has(["lead_trial", "lead_tapes"])
	var who := _office_has(["lead_reel", "lead_founding", "lead_congregation"]) > 0
	if harm == 2 and who:
		return "expose"
	if harm > 0:
		return "choir"
	return "offer"


## One of the choir turns on you (you struck one, or Father rang his bell): they all do. The
## singing stops all at once, and the whole Nave comes for you.
func _choir_turns(first: Node3D) -> void:
	var turned := false
	for c in residents:
		if is_instance_valid(c) and c != first and c.kind == "choir" and c.bounds == first.bounds and c.state_name() == "idle":
			c.start_hostile()
			turned = true
	if turned:
		hud.show_message("The singing stops. All of them turn at once.", 2.5)


## He has told the choir to see you out.
func _call_choir() -> void:
	GameState.log_event("choir_called", {})
	for r in residents:
		if is_instance_valid(r) and r.kind == "choir" and not r.is_dead():
			r.provoked = true
	hud.show_message("Run.", 2.0)


## The true ending: the story runs, and it's the one he can't use.
func _ending_expose() -> void:
	_dead = true
	GameState.remember("story_printed")
	GameState.meta["ending"] = "expose"
	ENDINGS_SCRIPT.record("expose")
	if GameState.mode != "story":
		GameState.story_record(GameState.mode + "_won", true)
	var summary := GameState.end_night("came back with the story")
	Recorder.finish("ending_expose", summary)
	get_tree().paused = true
	await hud.fade(1.0, 1.6).finished
	await endings.front_page("TONIC TRIAL LEFT VOLUNTEERS \"KEPT\"",
		"Founder of 1931 still preaching, tapes show",
		expose_story(int(summary.reporter)),
		int(summary.reporter), front_page_byline(summary), func(n: int) -> String: return front_page_byline(summary, n))
	await endings.credits(credits_closing())
	hud.paper_next()
	await hud.choose("POST-MORTEM", ["Close the file"], false, eggs.filed_page(summary))
	get_tree().paused = false
	if GameState.mode == "unbroken":
		GameState.erase_mode("unbroken")
	GameState.pending = ""
	get_tree().reload_current_scene()


## The story that runs. One reporter may have got all of it out on the first night.
func expose_story(n: int) -> String:
	return "Perennial's tonic trial at the Ashgrove compound left its volunteers answering to no one but \"Father.\" Consent forms and tapes, sent home by our %s, show the trial went on long after it went wrong. %s Perennial halted the trial within the week. On Monday, nobody queued for the tonic." % [
		"reporter" if n <= 1 else "reporters one after another",
		"A reel dated last month carries the voice of Father Silas Ashgrove, who laid the cornerstone in 1931." if GameState.is_sent("lead_reel") \
			else ("A photograph taken in 1931 shows Father Silas Ashgrove as he looks today." if GameState.is_sent("lead_congregation") \
			else "Father Silas Ashgrove, who runs it, laid its cornerstone himself in 1931.")]


## The true ending's byline: tonight's reporter, then every reporter the compound kept. `most` is
## how many of those to name when there are too many for the page; the rest are counted.
func front_page_byline(summary: Dictionary, most := -1) -> String:
	var lost: Array = GameState.lost_names()
	var out := "By " + _who(summary)
	if most >= 0 and most < lost.size():
		var rest := lost.size() - most
		lost = lost.slice(0, most)
		lost.append("%d %s" % [rest, "more" if most > 0 else ("other" if rest == 1 else "others")])
	if not lost.is_empty():
		out += ", with " + _join(lost)
	return out


## His ending: you write his headline, and it sells his tonic. The office sends someone else.
func _ending_his_story() -> void:
	_dead = true
	var first: bool = ENDINGS_SCRIPT.record("his_story")
	var summary := GameState.end_night("kept by Father Ashgrove")
	Recorder.finish("ending_his_story", summary)
	get_tree().paused = true
	await hud.fade(1.0, 1.6).finished
	# From reporter five on, the photograph on the page has the ones who came before standing in it
	var there: Array = GameState.meta.history.filter(func(e) -> bool: return int(e.get("reporter", 0)) < int(summary.reporter)).map(func(e) -> int: return int(e.reporter))
	if int(summary.reporter) >= 5 and there.size() >= 3:
		var photo: Texture2D = await PHOTO_SCRIPT.take(self, there.slice(maxi(0, there.size() - 4)))
		await endings.front_page("FOUNDER OF 1931 ALIVE AND WELL", "The tonic that stops the clock",
			"Father Silas Ashgrove was at home to us on Sunday. On Monday there was a line around the block.",
			int(summary.reporter), "", Callable(), photo, "Father Ashgrove, with friends from the press.")
	else:
		await endings.front_page("FOUNDER OF 1931 ALIVE AND WELL",
			"The tonic that stops the clock",
			"Father Silas Ashgrove laid the cornerstone of his compound in 1931, and on Sunday he showed this reporter around it himself. He credits Perennial's tonic, which he takes daily. \"Nobody believes an advertisement,\" he said. \"But they believe the newspaper.\" The tonic is sold at the compound gate and by mail. On Monday there was a line around the block.",
			int(summary.reporter))
	get_tree().paused = false
	if first:
		hud.show_message("An ending, but not the true one.", 3.0)
		await get_tree().create_timer(3.0).timeout
	var lines := [
		"%s wrote the story Father Ashgrove wanted, and didn't come back." % _who(summary),
		"",
		"What went well: " + ("sent %s home." % _join(summary.sent) if not summary.sent.is_empty() else "nothing new reached the office."),
		"What didn't: the office printed his story, not ours.",
		"Action items for the next reporter: bring proof of what the trial does, and of who he is.",
		"",
	]
	if GameState.world("met_observer"):
		lines.append("Filed by the Observer, Monitor Room.")
	lines.append("Night seed %d" % summary.night_seed)
	if GameState.mode == "unbroken":
		lines.append("Unbroken ends with one reporter. The next run starts from nothing.")
		hud.paper_next()
		await hud.choose("POST-MORTEM", ["Back to the title"], false, "\n".join(lines))
		GameState.erase_mode("unbroken")
		GameState.pending = ""
	else:
		hud.paper_next()
		await hud.choose("POST-MORTEM", ["Send the next reporter"], false, "\n".join(lines))
		GameState.pending = "night"
		GameState.intro_due = true
	get_tree().reload_current_scene()


## The map stops the night while it's open, like the pause menu.
func open_map() -> void:
	var was_paused := get_tree().paused
	_busy = true
	get_tree().paused = true
	await map_screen.show_map()
	if not was_paused:
		get_tree().paused = false
		_busy = false
		_ui_cd = 0.3


## The words after the credits' names.
func credits_closing() -> String:
	return ("Everything the Courier printed, you sent home yourself. " if int(GameState.meta.reporter) <= 1 \
		else "Everything the Courier printed was sent home by the reporters before you. ") + CREDITS_CLOSING


const CREDITS_CLOSING := "The compound is still there, and so are the Kept.\n\nP.M. stands for post-mortem. Also past midnight. Also product manager."


# ---------------------------------------------------------------- tutorial

func _tutorial_tick(delta: float) -> void:
	if _tut_step < 0:
		return
	_tut_t += delta
	if _tut_t < 0.0:
		return
	var done := false
	match _tut_step:
		0:
			if hud.walks_direct():
				hud.set_hint("[Left stick] Walk" if hud.pad else "[WASD] Walk")
			else:
				hud.set_hint("[{move}] Walk    [{turn}] Turn")
			done = player.global_position.distance_to(_tut_from) > 1.5
		1:
			hud.set_hint("Hold [{run}] to run")
			if player.running:
				_tut_run_t += delta
			done = _tut_run_t > 0.6 or _tut_t > 10.0
		2:
			_interacted = false if _tut_t < delta * 1.5 else _interacted
			hud.set_hint("[{interact}] Open doors, talk to people, pick things up")
			done = _interacted or _tut_t > 12.0
		3:
			hud.set_hint("[{inventory}] Items    [{pause}] Pause")
			done = _tut_t > 6.0
	if done:
		_tut_step += 1
		_tut_t = 0.0
		if _tut_step > 3:
			_tut_step = -1
			hud.set_hint("")
			GameState.tutorial_seen = true
			GameState.meta["tutorial_done"] = true
			GameState.save_meta()

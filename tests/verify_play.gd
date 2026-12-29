extends SceneTree
## The verify step's play-through: P.M. from the title to the end of the credits, by itself.
##
## It presses the same keys a player does and does what the reporter's notebook says next
## (scripts/next_lead.gd), in order, until the true ending. The compound is as it is for a player:
## the scripted events run, the Kept hunt, and the reporter can die. When one does, the
## post-mortem is read and the next reporter is sent, as in the game.
##
## What it isn't: a person. It knows where things lie and what tonight's puzzle answers are, it
## faces where it's going without turning, and it runs and shoves but never fights.
##
## tools/verify/verify.sh runs it on the packed build:
##   godot --main-pack PM.pck --fixed-fps 20 -s /full/path/to/tests/verify_play.gd -- [options]
##     --seed N        the first night (the next reporter gets N+1, and so on)
##     --out FILE      where the result goes, as JSON
##     --reporters N   give up after this many (8)
##     --lose N        the first N reporters are struck down in the Foyer, so number N+1 plays the
##                     night the later ones get (the barred door, the last one in Cold Storage)
##     --ending X      how to finish: expose (the true one, unless said otherwise) or morning (the
##                     bell: the Lauds Key, the tag on the rope, and what he's told). His own story
##                     needs an office with none of the trial in it, so tests/test_last_walk.gd plays that
##     --lose-first    the first reporter is struck down once the Records Room is open, so the
##                     post-mortem and the next reporter's night (its doors still open) are played too
##     --modern        play it in Modern, which saves as it goes
##     --keep-saves DIR  keep a copy of every one of those saves, for tests/verify_saves.gd
## Exits 0 if the credits were reached and the title came back, 1 if not.

const CELL := 0.25            # the walking grid
const BODY := 0.32            # a little wider than the reporter (0.28)
const GOAL_SECONDS := 300.0   # game time for one lead before the night counts as stuck
const DRY_SECONDS := 60.0     # and for a menu, a line or a fade that never ends

const KEYS := {"move_forward": KEY_W, "move_back": KEY_S, "turn_left": KEY_A, "turn_right": KEY_D,
	"run": KEY_SHIFT, "interact": KEY_E, "cancel": KEY_ESCAPE, "pause": KEY_ESCAPE, "quick_heal": KEY_H, "aim": KEY_Q}

var gs: Node
var main: Node = null         # the night being played (a new one after every reload)
var seed_ := 20261211
var out := ""
var most_reporters := 8
var lose_first := false
var lose := 0                 # this many reporters are struck down as they walk in (--lose)
var ending := "expose"        # which way to finish: expose or morning (--ending)

var modern := false           # New Game in Modern (--modern): the night saves itself as it goes
var keep_saves := ""          # and a copy of each of those saves goes here (--keep-saves)
var autosaves: Array = []     # [why, room, ms]

var fail := ""                # why it stopped, or ""
var steps: Array = []         # {"t", "frame", "reporter", "room", "what"}: what the film is cut from
var deaths: Array = []
var rooms := {}               # every room walked into
var doors_used := {}
var menus_seen := {}
var hurts := 0
var shoves := 0
var heals := 0
var frames: int:              # physics frames since the start: 60 a second of game time
	get: return Engine.get_physics_frames()
var _down := {}
var _grids := {}
var _last_shot := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		match args[i]:
			"--seed": seed_ = int(args[i + 1])
			"--out": out = args[i + 1]
			"--lose-first": lose_first = true
			"--lose": lose = int(args[i + 1])
			"--ending": ending = args[i + 1]
			"--modern": modern = true
			"--keep-saves": keep_saves = args[i + 1]
			"--reporters": most_reporters = int(args[i + 1])
	await process_frame
	gs = root.get_node("GameState")
	gs.reset_all()
	gs.settings.direct_keys = false   # it faces where it is going itself and holds W (tests/test_wasd.gd walks the other way)
	gs.logged.connect(_on_log)
	load("res://scripts/intro.gd").forced = true   # a script's nights get no opening otherwise
	change_scene_to_file("res://scenes/main.tscn")
	await _play()
	for k in _down.keys():
		_key(k, false)
	_finish()


func _finish() -> void:
	var r := {"ok": fail == "", "fail": fail, "seed": seed_, "version": str(ProjectSettings.get_setting("application/config/version", "?")),
		"game_seconds": int(frames / 60.0), "reporters": steps.map(func(s) -> int: return int(s.reporter)).max() if not steps.is_empty() else 0,
		"deaths": deaths, "rooms": rooms.keys(), "doors": doors_used.size(), "hurts": hurts, "shoves": shoves, "heals": heals,
		"menus": menus_seen, "steps": steps}
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(r, "  "))
		f.close()
	print("PLAY %s: %s" % ["PASS" if fail == "" else "FAIL", "title to credits" if fail == "" else fail])
	print("PLAY TALLY %d reporter%s, %d rooms, %d:%02d of game time, %d hits taken, %d shoves" % [
		r.reporters, "" if r.reporters == 1 else "s", rooms.size(), r.game_seconds / 60, r.game_seconds % 60, hurts, shoves])
	if modern:
		print("PLAY AUTOSAVES %d, slowest %s ms" % [autosaves.size(), autosaves.map(func(a) -> float: return float(a[2])).max()])
	gs.settings.autosave = false
	gs.save_settings()
	gs.reset_all()
	quit(0 if fail == "" else 1)


# ---------------------------------------------------------------- the whole game

func _play() -> void:
	if not await _until(func() -> bool: return _menu() == "P.M.", 30.0):
		_stop("the title screen never came up")
		return
	_step("The title screen")
	gs.force_seed = seed_   # new_night() takes it
	await _choose("New Game")
	await _until(func() -> bool: return _menu() == "Game mode", 5.0)
	await _choose("Modern" if modern else "Classic")
	_step("The opening")
	while fail == "":
		if not await _until(func() -> bool: return _fresh_night(), 240.0):
			_stop("the night never started")
			return
		main = current_scene
		_grids.clear()
		_step("%s goes in" % gs.reporter_name())
		await _night()
		if fail != "":
			return
		if gs.meta.get("endings", {}).has(ending):
			break
		if int(gs.meta.reporter) >= most_reporters:
			_stop("%d reporters went in and none finished (the last: %s)" % [most_reporters, deaths[-1] if not deaths.is_empty() else "?"])
			return
	# The front page, the credits, the last page of the file, and the title again
	if not await _until(func() -> bool: return main == null or not is_instance_valid(main) or main.endings.get_child_count() > 0, 60.0):
		_stop("the story ran but no front page came up")
		return
	_hold("interact", false)
	await _tick(150)   # long enough to read the headline in the film
	_step("The front page")
	if not await _until(func() -> bool: return _menu() == "POST-MORTEM", 400.0, true):
		_stop("the credits never ended")
		return
	_step("The last page of the file")
	await _choose("Close the file")
	if not await _until(func() -> bool: return _menu() == "P.M.", 60.0):
		_stop("the title never came back after the credits")
		return
	if not gs.meta.get("endings", {}).has(ending) or (ending == "expose" and not gs.world("story_printed")):
		_stop("the ending wasn't recorded")
		return
	_step("Back at the title, the ending recorded")


func _fresh_night() -> bool:
	var s := current_scene
	return s != null and s != main and s.get("_started") == true


## One reporter's night: follow the notebook until the story runs or they're gone.
func _night() -> void:
	var last := ""
	var since := frames
	var entered: String = ""
	while fail == "":
		await _tick()
		await _settle()
		if not _playing():
			await _after_night()
			return
		if main._room != entered:
			entered = main._room
			await _pick_up_supplies()
			continue
		if main.last_walk.kind != "":
			await _walk_out()
			continue
		var lead: Dictionary = load("res://scripts/next_lead.gd").next(main)
		if lead.is_empty():
			_stop("the notebook has no next lead (in %s)" % main._room)
			return
		var key := str(lead.key).trim_prefix("lead.next.")
		if key != last:
			last = key
			since = frames
		elif (frames - since) / 60.0 > GOAL_SECONDS:
			_stop("stuck on the lead \"%s\" (%s) in %s, night %d: %s" % [key, load("res://scripts/next_lead.gd").text(main), main._room, gs.night_seed, _last_shot])
			return
		if int(gs.meta.reporter) <= lose:
			main.player.take_hit(main.player.global_position + Vector3(0.5, 0, 0), 99)
			await _tick(30)
			continue
		if lose_first and int(gs.meta.reporter) == 1 and gs.world("door_records_open"):
			_step("Struck down on purpose")
			main.player.take_hit(main.player.global_position + Vector3(0.5, 0, 0), 99)
			await _tick(30)
			continue
		await _follow(key, str(lead.room))


## The reporter is gone or the story has run: read what comes, up to the next night.
func _after_night() -> void:
	if gs.meta.get("endings", {}).has(ending):
		return
	if not deaths.is_empty() and str(deaths[-1]).begins_with("#%d " % int(gs.meta.reporter)):
		return
	var how := "#%d %s, %s, after %d:%02d" % [int(gs.meta.reporter), gs.reporter_name(), "caught in " + str(main._room), int(gs.night_time) / 60, int(gs.night_time) % 60]
	deaths.append(how)
	gs.force_seed = seed_ + int(gs.meta.reporter)
	_step("Post-mortem: caught in %s" % main._room)
	_grids.clear()


# ---------------------------------------------------------------- what the notebook asks for

func _follow(key: String, room: String) -> void:
	match key:
		"hymns":
			if await _go_to(room):
				await _hymns()
		"reliquary": await _take("key_infirmary")
		"infirmary_door": await _open("door_infirmary_open", "The Infirmary door")
		"records_key": await _take("key_east")
		"records_door": await _open("door_records_open", "The Records Room door")
		"fuse": await _take("lift_fuse")
		"fuse_in": await _open("lift_powered", "The fuse goes in the lift")
		"lift":
			if await _go_to("Lab Corridor"):
				_step("Down in the lift")
		"forms": await _take("lead_trial")
		"keycard": await _take("key_keycard")
		"keycard_bath": await _stringer(room)
		"tapes": await _take("lead_tapes")
		"iron_key": await _take("key_crypt")
		"who":
			if await _go_to("Ossuary") and await _use(func(it): return _prompt(it) == "Read the cornerstone", "the cornerstone"):
				await _settle()
				_step("The cornerstone")
		"seal_word": await _seal("seal_word", room, _donors)
		"seal_blood": await _seal("seal_blood", room, _coolant)
		"seal_bone": await _seal("seal_bone", room, _niches)
		"send_below", "send_above":
			if await _go_to(room):
				var n: int = gs.meta.sent.size()
				if await _use(func(it): return it.get("map", "") == "save", "the typewriter"):
					await _settle()
					if gs.meta.sent.size() > n:
						_step("Evidence sent home")
		"sanctum_door":
			if await _go_to(room):
				if await _use(func(it): return _prompt(it).begins_with("Set the "), "the Sanctum door"):
					await _settle()
					if gs.world("sanctum_open"):
						_step("The three seals")
		"ashgrove":
			if ending == "morning" and not await _ready_for_lauds():
				return
			if await _go_to(room):
				if not steps[-1].what.begins_with("Father"):
					_step("Father Ashgrove")
				var r = _founder()
				if r == null:
					_stop("Father Ashgrove isn't in his Sanctum")
				elif await _use(func(it): return it.pos.call().distance_to(r.global_position) < 0.01, "Father Ashgrove"):
					await _until(func() -> bool: return not _playing() or not main._busy, DRY_SECONDS, true)
		_:
			_stop("the notebook gave a lead the play-through doesn't know: " + key)


## The Stringer has the keycard on him (bath_hall.gd): in through the door marked OUT OF SERVICE, and the
## fight, with nothing but the two switches. He may win it; the next reporter finds him there.
func _stringer(room: String) -> void:
	if not await _go_to(room):
		return
	_step("Bath No. 3")
	# (from beside this script: a packed game has no tests folder in it)
	var f = load((get_script() as Script).resource_path.get_base_dir().path_join("stringer_fighter.gd")).new(main, false, _key)
	root.add_child(f)
	var h = main.bath
	await _until(func() -> bool: return not _playing() or gs.world(h.BEATEN) and not h._way_out.has("shut"), 240.0)
	f.let_go()
	f.queue_free()
	if _playing():
		_step("The Stringer")
		await _take("key_keycard")


## The morning ending needs its key and a reason to say what he's told: the tag on the bell rope is one.
## Then, once he's been told, the Belfry. False while there's still something to do before he's spoken to.
func _ready_for_lauds() -> bool:
	var walk = main.last_walk
	if not gs.has_item("key_lauds") and not gs.world("door_lauds_belfry"):
		await _take("key_lauds")
		return false
	if gs.flags.get(walk.TOLD, false):
		if await _go_to(walk.BELFRY):
			for prompt in ["Untie the bell rope", "Pull the pin out of the clock", "Ring Lauds"]:
				if not await _use(func(it): return _prompt(it) == prompt, prompt):
					return false
				_step(prompt)
			await _until(func() -> bool: return not _playing() or (walk.kind == "morning" and not walk.route.is_empty()), 30.0)
		return false
	if not walk.knows_why():
		if await _go_to(walk.BELFRY) and main.lore.placed.has("bell_tag"):
			if await _use(func(it): return is_same(it, main.lore.placed.bell_tag.entry), "the tag on the rope"):
				await _settle()
				_step("The tag on the bell rope")
		return false
	return true


## The last walk: out by whichever doors are open, listening to whoever has something to say.
func _walk_out() -> void:
	var walk = main.last_walk
	_step({"expose": "The walk out", "morning": "The minute has gone by"}[walk.kind])
	for i in range(1, walk.route.size()):
		await _tick(90)   # the room as it is now, for the film
		var to: String = walk.route[i]
		var ways: Array = walk._doors_of(main._room).filter(func(d) -> bool: return str(d.room) == to)
		if ways.is_empty():
			_stop("the walk out has no door from %s to %s (night %d)" % [main._room, to, gs.night_seed])
			return
		if not await _use(func(it): return ways.any(func(d) -> bool: return it.pos.call() == d.pos), "the door to " + to):
			return
		await _until(func() -> bool: return not _playing() or main._room == to, 12.0)
		await _settle()
		_step("On the way out")
	if await _use(func(it): return _prompt(it) == "Go out", "the front door"):
		_step("Out by the front door")
		await _until(func() -> bool: return not _playing(), 40.0)


func _founder():
	for r in main.residents:
		if is_instance_valid(r) and r.kind == "founder":
			return r
	return null


## Goes to where `id` lies and picks it up. Evidence goes in the notebook, the rest in a slot.
func _take(id: String) -> void:
	var it = _lying(id)
	if it == null:
		_stop("%s isn't lying anywhere tonight (night %d)" % [gs.item_name(id), gs.night_seed])
		return
	if not await _go_to(main._room_at(it.pos.call())):
		return
	if await _use(func(x): return is_same(x, it), gs.item_name(id)):
		await _settle()
		if gs.has_item(id) or gs.leads.has(id) or gs.key_ring.has(id):
			_step("Found: " + gs.item_name(id))


func _lying(id: String):
	for it in main.interactables:
		if it.get("item", "") == id:
			return it
	return null


func _seal(id: String, room: String, solve: Callable) -> void:
	if _lying(id) != null:
		await _take(id)
	elif await _go_to(room):
		await solve.call()


func _open(flag: String, what: String) -> void:
	for d in main.doors:
		if d.flag == flag:
			var from := _room_of(d)
			if from == "" or (from != main._room and _route(main._room, from).is_empty()):
				continue
			if await _go_to(from) and await _use(_door_entry(d), what):
				await _settle()
				if gs.world(flag):
					_step(what)
			return
	_stop("no way to a door that opens with %s from %s" % [flag, main._room])


# ---------------------------------------------------------------- the puzzles, through their own menus

func _puzzle_entry(name_: String) -> Callable:
	var e = main.puzzles.entries.get(name_)
	return func(it): return is_same(it, e) or (e is Dictionary and it.pos.call() == e.pos.call() and _prompt(it) == str(e.prompt.call()))


func _hymns() -> void:
	if not await _use(_puzzle_entry("hymn_board"), "the hymn board"):
		return
	if not await _until(func() -> bool: return _menu() == "The hymn board", 5.0):
		return
	for i in 3:
		for n in 14:
			if int(main.puzzles.board()[i]) == int(main.puzzles.hymns.answer[i]):
				break
			await _pick_row(i)
			await _until(func() -> bool: return _menu() == "The hymn board", 5.0)
	await _pick_row(3)
	await _settle()
	if gs.world("hymns_set"):
		_step("The hymn board")


func _donors() -> void:
	if not await _use(_puzzle_entry("donor_wall"), "the donor wall"):
		return
	for k in 3:
		if not await _until(func() -> bool: return _menu() == "The donor wall", 5.0):
			return
		await _pick_row(main.puzzles.donor.wall.find(main.puzzles.donor.rank[k]))
	await _settle()
	if _lying("seal_word") != null:
		_step("The donor wall")


func _coolant() -> void:
	if not await _use(_puzzle_entry("coolant_panel"), "the coolant panel"):
		return
	if not await _until(func() -> bool: return _menu() == "Coolant panel", 5.0):
		return
	var want: Array = main.puzzles.coolant_turns()
	for i in 3:
		for n in 5:
			if main.puzzles.valve(i) == int(want[i]):
				break
			await _pick_row(i + 1)
			await _until(func() -> bool: return _menu() == "Coolant panel", 5.0)
	await _pick_row(0)
	await _settle()
	if _lying("seal_blood") != null:
		_step("The coolant valves")


func _niches() -> void:
	if await _use(_puzzle_entry("niche_%d" % int(main.puzzles.ossuary.answer)), "the right niche"):
		await _settle()
		if _lying("seal_bone") != null:
			_step("The founders' niches")


# ---------------------------------------------------------------- menus and lines

func _menu() -> String:
	var s := current_scene
	if s == null or s.get("hud") == null or not s.hud._choice_active:
		return ""
	return s.hud._menu_title.text


## Puts the menu's mark on row `i` with up and down, and presses the action button.
func _pick_row(i: int) -> void:
	var hud = current_scene.hud
	while is_instance_valid(hud) and hud._choice_active and hud._arm > 0:
		await process_frame   # a menu that has just come up doesn't listen yet
	for n in 40:
		if not is_instance_valid(hud) or not hud._choice_active or hud._sel == i:
			break
		await _tap("move_back" if hud._sel < i else "move_forward")
	if is_instance_valid(hud) and hud._choice_active:
		await _tap("interact")


func _choose(option: String) -> void:
	var opts: Array = current_scene.hud._options
	await _pick_row(maxi(0, opts.find(option)))


## Answers whatever menu is up that the play-through didn't open itself.
func _answer() -> void:
	var hud = current_scene.hud
	var title := _menu()
	var opts: Array = hud._options
	menus_seen[title] = int(menus_seen.get(title, 0)) + 1
	if opts.has("Leave it") and str(opts[0]) == "Pause the night":
		await _choose("Leave it")
	elif ending == "morning" and opts.has("She wanted to ring Lauds."):
		await _choose("She wanted to ring Lauds.")
	elif opts.has("The story isn't about you living forever."):
		await _choose("The story isn't about you living forever.")
	elif opts.has("Swap"):
		await _choose("Leave it")
	else:
		await _pick_row(0)


## Waits for `done`, pressing on through lines, menus and credits as a player would.
func _until(done: Callable, seconds: float, fast := false) -> bool:
	var from := frames
	while not done.call():
		if (frames - from) / 60.0 > seconds:
			return false
		var s := current_scene
		if s == null or s.get("hud") == null:
			await _tick()
		elif _menu() == "P.M.":
			await _tick()
		elif _menu() != "":
			await _tick(20 if not fast else 6)
			if done.call():
				return true
			if _menu() != "":
				await _answer()
		elif s.hud.talking or s.get("_started") != true or s._dead:
			await _tick(24 if not fast else 6)
			if not done.call():
				if s._dead and s.endings.get_child_count() > 0 and fast:
					await _tap("interact", 60)   # held down, the credits roll faster
				else:
					await _tap("interact")
		else:
			await _tick()
	return true


## Until the reporter has the stick back: no menu, line, door or scripted hold in the way.
func _settle() -> void:
	var ok := await _until(func() -> bool:
		return not _playing() or (not main._busy and not paused and not main.player.frozen and main.player.can_act()), DRY_SECONDS)
	if not ok:
		_stop("the reporter never got the controls back in %s (menu \"%s\", line \"%s\")" % [main._room, _menu(), main.hud._message.text])


func _playing() -> bool:
	return main != null and is_instance_valid(main) and main == current_scene and main._started and not main._dead and main.player.health > 0


# ---------------------------------------------------------------- getting about

func _room_of(d: Dictionary) -> String:
	return main._room_at(d.pos + d.inward * 0.8)


## Can this door be got through now: open, or opened from this side, or with a key in hand?
func _way(d: Dictionary) -> bool:
	if d.hidden or d.to_room == "" or d.style == "sealed" or _shut(d) not in ["", "bar_here"]:
		return false
	return d.flag == "" or gs.world(d.flag) or d.bar or (d.key != "" and gs.has_item(d.key))


## What the warden has done to this door for now (main.shut_door), or "": "keys" is locked behind the
## reporter for a while, "bar_there" barred from the other side.
func _shut(d: Dictionary) -> String:
	for e in main.door_dicts:
		if e.pos == d.pos:
			return str(e.get("shut", ""))
	return ""


## The doors to go through from one room to another, or [] when there's no way. With `locked`,
## also through doors whose key has to be found first (as few as can be), but none that wants a
## key in `hunting`: that's the key being looked for.
func _route(from: String, to: String, locked := false, hunting := []) -> Array:
	var by := {}
	for d in main.doors:
		if d.to_room == "" or d.hidden or d.style == "sealed":
			continue
		if _way(d) or (locked and _shut(d) == "" and d.key != "" and not hunting.has(d.key)):
			var r := _room_of(d)
			if not by.has(r):
				by[r] = []
			by[r].append(d)
	var came := {from: null}
	var locks := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var r: String = queue.pop_front()
		for d in by.get(r, []):
			var n: int = locks[r] + (0 if _way(d) else 1)
			if n < int(locks.get(d.to_room, 1000)):
				locks[d.to_room] = n
				came[d.to_room] = d
				queue.append(d.to_room)
	var path := []
	var at := to
	while came.get(at) != null:
		path.push_front(came[at])
		at = _room_of(came[at])
	return path


func _go_to(room: String, hunting := []) -> bool:
	for tries in 60:
		await _settle()
		if fail != "" or not _playing():
			return false
		if main._room == room:
			return true
		var path := _route(main._room, room)
		if path.is_empty() and main.doors.any(func(d) -> bool: return _shut(d) == "keys"):
			await _tick(90)   # he takes the lock off again before long
			continue
		if path.is_empty():
			# Behind a lock: its key first
			for d in _route(main._room, room, true, hunting):
				if not _way(d):
					var it = _lying(d.key)
					if it == null:
						break
					_step("%s is behind a lock that wants the %s" % [room, gs.item_name(d.key)])
					if not await _go_to(main._room_at(it.pos.call()), hunting + [d.key]):
						return false
					await _take(d.key)
					if fail != "" or not _playing():
						return false
					path = [d]
					break
			if not path.is_empty():
				continue
			_stop("no way from %s to %s (night %d; doors there: %s)" % [main._room, room, gs.night_seed,
				", ".join(main.doors.filter(func(d) -> bool: return d.to_room == room).map(func(d) -> String: return "%s %s" % [_room_of(d), d.flag]))])
			return false
		var d: Dictionary = path[0]
		var from: String = main._room
		if not await _use(_door_entry(d), "the door to " + str(d.to_room)):
			return false
		# A lock or a bar takes a press of its own first; then the fade
		await _until(func() -> bool: return not _playing() or main._room != from or not main._busy, 12.0)
		await _settle()
		if _playing() and main._room == d.to_room:
			doors_used["%s>%s" % [from, d.to_room]] = true
			rooms[main._room] = true
			await _pick_up_supplies()
	var next := _route(main._room, room)
	_stop("went round in circles on the way to %s (night %d, next door: %s, %s, line \"%s\")" % [room, gs.night_seed,
		next[0].to_room if not next.is_empty() else "none", main.door_dicts.filter(func(d) -> bool: return not next.is_empty() and d.pos == next[0].pos).map(func(d) -> String: return "%s shut %s" % [d.room, d.get("shut", "no")]), main.hud._message.text])
	return false


func _door_entry(d: Dictionary) -> Callable:
	return func(it): return it.pos.call() == d.pos


func _prompt(it: Dictionary) -> String:
	return str(it.prompt.call()) if it.prompt.is_valid() else ""


## Walks to the thing `which` picks out and presses the action button when its prompt is the one
## on screen. False if the reporter died on the way (or the step failed: see `fail`).
func _use(which: Callable, what: String) -> bool:
	var from := frames
	var here: String = main._room
	while fail == "":
		await _settle()
		if not _playing() or main._room != here:
			return false   # dead, or through a door by accident (a press meant for someone in the doorway)
		if (frames - from) / 60.0 > 90.0:
			_stop("can't get to %s in %s (night %d, reporter at %s): %s" % [what, main._room, gs.night_seed, _at(), _last_shot])
			return false
		var target = null
		for it in main.interactables:
			if which.call(it):
				target = it
				break
		if target == null:
			_stop("%s isn't there to use in %s (night %d)" % [what, main._room, gs.night_seed])
			return false
		await _heal_up()
		if _nearest() != null and is_same(_nearest(), target):
			_hold("move_forward", false)
			_hold("run", false)
			main.player.face_point(target.pos.call())
			await _tick(2)
			if not _playing():
				return false
			if _nearest() != null and is_same(_nearest(), target) and main.player.can_act() and not main._busy and main._ui_cd <= 0.0 \
					and main.hud._prompt.text.contains(_prompt(target)):
				await _tap("interact")
				return true
			continue
		if await _fend_off():
			continue
		await _walk_towards(target)
		await _tick()
	return false


## What the action button would use here, worked out the way main.gd does it.
func _nearest(at := Vector3.INF):
	var p: Vector3 = main.player.global_position if at == Vector3.INF else at
	var best = null
	var best_d := INF
	for it in main.interactables:
		if it.has("look"):
			continue   # a picture comes after whatever you're turned to (looks.gd)
		var q: Vector3 = it.pos.call()
		var d := Vector2(p.x - q.x, p.z - q.z).length()
		if d <= it.range and d < best_d and _prompt(it) != "":
			best = it
			best_d = d
	return best


## A stretch of the way to `target`, then back to see how things stand.
func _walk_towards(target: Dictionary) -> void:
	var path := _path(target)
	if path.is_empty():
		_last_shot = "no floor to stand on that reaches it" + _beside(target)
		_hold("move_forward", false)
		await _tick(20)   # someone may be standing in the only way
		return
	var stuck := 0
	var was: Vector3 = main.player.global_position
	if path.size() == 1 and Vector2(path[0].x - was.x, path[0].z - was.z).length() < 0.12:
		# Standing on the right spot, and something else is a hair nearer: lean towards it
		main.player.face_point(target.pos.call())
		_hold("move_forward", true)
		await _tick(4)
		_hold("move_forward", false)
		return
	_hold("run", true)
	var until := frames + 50
	while frames < until and not path.is_empty():
		if not _playing() or main._busy or paused or main.player.frozen:
			break
		var p: Vector3 = main.player.global_position
		while path.size() > 1 and Vector2(path[0].x - p.x, path[0].z - p.z).length() < 0.22:
			path.pop_front()
		if path.size() == 1 and Vector2(path[0].x - p.x, path[0].z - p.z).length() < 0.10:
			break
		main.player.face_point(path[0])
		_hold("move_forward", true)
		await _tick()
		if main.player.global_position.distance_to(was) < 0.01:
			stuck += 1
			if stuck > 20:
				_last_shot = "walked into something at %s" % _at()
				await _step_aside()
				break
		else:
			stuck = 0
		was = main.player.global_position
	_hold("move_forward", false)
	_hold("run", false)


## Who or what stands closest to `target`, for the line that says why it couldn't be reached.
func _beside(target: Dictionary) -> String:
	var p: Vector3 = target.pos.call()
	var who := []
	for it in main.interactables:
		if not is_same(it, target) and _prompt(it) != "" and Vector2(it.pos.call().x - p.x, it.pos.call().z - p.z).length() < 1.6:
			who.append("\"%s\"" % _prompt(it))
	return "" if who.is_empty() else " (beside it: %s)" % ", ".join(who)


func _step_aside() -> void:
	main.player.face(main.player.rotation.y + (PI / 2 if frames % 2 == 0 else -PI / 2) + 0.4)
	_hold("move_forward", true)
	await _tick(16)


func _at() -> String:
	return str(main.player.global_position.snapped(Vector3.ONE * 0.1))


## The floor of `room` as a grid: cell -> height, where a body fits (people don't count).
func _grid(room: String) -> Dictionary:
	if _grids.has(room):
		return _grids[room]
	var b: AABB = main._bounds[room]
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var skip: Array[RID] = [main.player.get_rid()]
	for r in main.residents:
		if is_instance_valid(r):
			skip.append(r.get_rid())
	var sh := CapsuleShape3D.new()
	sh.radius = BODY
	sh.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.exclude = skip
	var lift := 1.25 if room == "Basement Stairs" else 1.0   # clear of the slope at the foot of the ramp
	var g := {}
	for i in range(int(floor(b.position.x / CELL)), int(ceil(b.end.x / CELL)) + 1):
		for j in range(int(floor(b.position.z / CELL)), int(ceil(b.end.z / CELL)) + 1):
			var x := i * CELL
			var z := j * CELL
			var hit := {}
			for off: Vector2 in [Vector2.ZERO, Vector2(0, -0.1), Vector2(0, 0.1)]:   # past a crack between two floors
				var ray := PhysicsRayQueryParameters3D.create(Vector3(x, b.end.y - 0.3, z + off.y), Vector3(x, b.position.y - 0.5, z + off.y))
				ray.exclude = skip
				hit = space.intersect_ray(ray)
				if not hit.is_empty():
					break
			if hit.is_empty():
				continue
			var y: float = hit.position.y
			if room != "Basement Stairs" and y > b.position.y + 1.25:
				continue
			q.transform = Transform3D(Basis(), Vector3(x, y + lift, z))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			if room == "Basement Stairs":   # held up off the slope, it passes over a low box: feel for those
				var low := false
				for off: Vector2 in [Vector2(BODY, 0), Vector2(-BODY, 0), Vector2(0, BODY), Vector2(0, -BODY)]:
					var feel := PhysicsRayQueryParameters3D.create(Vector3(x + off.x, y + 1.0, z + off.y), Vector3(x + off.x, y - 1.0, z + off.y))
					feel.exclude = skip
					var on: Dictionary = space.intersect_ray(feel)
					low = low or (not on.is_empty() and on.position.y > y + 0.3)
				if low:
					continue
			g[Vector2i(i, j)] = y
	_grids[room] = g
	return g


## The way over the floor to the nearest spot where the action button would use `target`.
func _path(target: Dictionary) -> Array:
	var g := _grid(main._room)
	var p: Vector3 = main.player.global_position
	var start := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))
	if not g.has(start):
		var best := INF
		for c: Vector2i in g:
			var d := Vector2(c.x * CELL - p.x, c.y * CELL - p.z).length()
			if d < best:
				best = d
				start = c
	var people := []
	for r in main.residents:
		if is_instance_valid(r) and r.visible and not r.is_down() and not r.is_dead() and r.global_position.distance_to(p) < 14.0:
			people.append(Vector2(r.global_position.x, r.global_position.z))
	var tp: Vector3 = target.pos.call()
	var reach: float = minf(float(target.range) - 0.15, 1.3)
	# Dijkstra by hand: the grid is small, and going near people costs more
	var cost := {start: 0.0}
	var from := {}
	var open := [[0.0, start]]   # a heap, cheapest first
	while not open.is_empty():
		var top: Array = open[0]
		var last: Array = open.pop_back()
		if not open.is_empty():
			var k := 0
			while true:
				var l := k * 2 + 1
				if l >= open.size():
					break
				if l + 1 < open.size() and open[l + 1][0] < open[l][0]:
					l += 1
				if last[0] <= open[l][0]:
					break
				open[k] = open[l]
				k = l
			open[k] = last
		var c: Vector2i = top[1]
		var cc: float = top[0]
		if cc > float(cost[c]) + 0.0001:
			continue
		var at := Vector3(c.x * CELL, g.get(c, p.y), c.y * CELL)
		if Vector2(at.x - tp.x, at.z - tp.z).length() <= reach and absf(at.y - tp.y) < 3.0 and is_same(_nearest(at), target):
			var path := [at]
			while from.has(c):
				c = from[c]
				path.push_front(Vector3(c.x * CELL, g.get(c, p.y), c.y * CELL))
			return path
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var n := c + Vector2i(dx, dz)
				if not g.has(n) or absf(float(g[n]) - at.y) > 0.4:
					continue
				if dx != 0 and dz != 0 and not (g.has(c + Vector2i(dx, 0)) and g.has(c + Vector2i(0, dz))):
					continue   # no cutting a corner
				var w := CELL * (1.414 if dx != 0 and dz != 0 else 1.0)
				for q: Vector2 in people:
					var d := q.distance_to(Vector2(n.x * CELL, n.y * CELL))
					if d < 2.2:
						w += (2.2 - d) * 1.5
				if cc + w < float(cost.get(n, INF)):
					cost[n] = cc + w
					from[n] = c
					var k := open.size()
					open.append(null)
					while k > 0 and open[(k - 1) / 2][0] > cc + w:
						open[k] = open[(k - 1) / 2]
						k = (k - 1) / 2
					open[k] = [cc + w, n]
	return []


# ---------------------------------------------------------------- staying alive

## Shoves whoever is close enough to be shoved. True if a shove was tried.
func _fend_off() -> bool:
	var it = _nearest()
	if it == null or _prompt(it) != "Shove" or main.player.shove_cd > 0.0:
		return false
	_hold("move_forward", false)
	await _tick()
	if _playing() and main.hud._prompt.text.contains("Shove"):
		await _tap("interact")
		shoves += 1
		return true
	return false


func _heal_up() -> void:
	if main.player.health <= 2 and gs.inventory.any(func(id) -> bool: return gs.ITEMS[id].kind == "heal"):
		var was: int = main.player.health
		await _tap("quick_heal")
		await _settle()
		if _playing() and main.player.health > was:
			heals += 1


## Medicine lying in this room comes along, while there's room for it.
func _pick_up_supplies() -> void:
	var tried := {}
	while fail == "" and _playing() and gs.inventory.size() < 5 and not main.hostile_here():
		var it = null
		for x in main.interactables:
			if x.has("item") and str(x.item) in ["bandages", "iodine"] and not tried.has(x.pos.call()) and main._room_at(x.pos.call()) == main._room:
				it = x
		if it == null or _path(it).is_empty():
			return
		tried[it.pos.call()] = true
		if not await _use(func(x): return is_same(x, it), "the medicine"):
			return
		await _settle()


# ---------------------------------------------------------------- keys, time and notes

func _key(action: String, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEYS[action]
	e.keycode = KEYS[action]
	e.pressed = down
	Input.parse_input_event(e)


func _hold(action: String, down: bool) -> void:
	if bool(_down.get(action, false)) != down:
		_down[action] = down
		_key(action, down)


## A press and a release, each long enough for a drawn frame to see it.
func _tap(action: String, hold := 0) -> void:
	_key(action, true)
	await process_frame
	await process_frame
	if hold > 0:
		await _tick(hold)
	_key(action, false)
	await process_frame
	await process_frame


func _tick(n := 1) -> void:
	for i in n:
		await physics_frame


func _step(what: String) -> void:
	var room := ""
	if main != null and is_instance_valid(main):
		room = main._room
		rooms[room] = true
	steps.append({"t": snappedf(frames / 60.0, 0.1), "frame": Engine.get_process_frames(), "reporter": int(gs.meta.reporter), "room": room, "what": what})
	print("PLAY %4d s  #%d  %-18s %s%s" % [frames / 60, int(gs.meta.reporter), room, what,
		"  (%d ms)" % Time.get_ticks_msec() if OS.has_environment("PLAY_TIMES") else ""])


func _stop(why: String) -> void:
	if fail == "":
		fail = why
		_step("STOPPED: " + why)


func _on_log(e: Dictionary) -> void:
	if e.type == "hurt":
		hurts += 1
	if e.type == "autosave":
		autosaves.append([e.why, e.room, e.ms])
		if keep_saves != "" and e.ok:
			var to := keep_saves.path_join("%03d-%s" % [autosaves.size(), e.why])
			DirAccess.make_dir_recursive_absolute(to)
			for f in ["save.json", "meta.json"]:
				DirAccess.copy_absolute(ProjectSettings.globalize_path("user://" + f), to.path_join(f))

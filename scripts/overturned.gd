extends Node
## The compound turned over: the spectacles' ending, after Symphony of the Night's inverted castle
## (Jaime, 19 Dec: "We should have an ending. The whole game should be upside down. Tougher
## enemies. But with a "Dracula" sword that one shots all enemies").
##
## In the 1997 game the Holy Glasses, worn at the last fight, show the green orb that is really in
## control, and breaking it instead of the man it rides turns the castle over: the same castle,
## rotated, with worse things in it, five pieces to gather and the real fight at the end. P.M.
## tells it its own way, with nothing taken from that game but the shape of it:
## - The Observer's spare spectacles ("FOR LOOKING AT HIM"), worn in front of Father Ashgrove,
##   show a small green light above his head, holding him up. It's Subject Zero, from the jar in
##   Cold Storage: WILL TRY ANY BODY. Keep looking and the compound turns over.
## - The compound turned over is a way to play of its own ("overturned", like the Long Night: the
##   story's compound with every door the story opened, awake). A night in it opens upside down;
##   then the whole view turns upright and stays upright (Jaime, 26 Dec: "I think we start the game
##   upside down but then the whole game screen should rotate so the player is left with the normal
##   view while understanding that he's in the inverted castle"). What says where you are from then
##   on: the name as it turns, on the map and on the pause menu, a green film, dust that falls
##   upward, and pictures that hang on their heads.
## - The Kept are worse: quicker, harder to put down, and every blow takes two.
## - Each reporter has Dracula's Sword in hand: one blow puts any of the Kept down, and it stays down.
## - The Observer is turned over too, and knows it. He gives away what he has on: the bandana. No gun
##   runs dry with it, it hits Father Ashgrove three times as hard, and the Keeper can be killed for
##   good (keeper.gd). The Keeper leaves his plate, which takes half of every blow (Jaime, 26 Dec:
##   "give more legendary items to help with the final battle").
## - Subject Zero is in five of the Kept, a green light over each head, seen through the
##   spectacles. Cut all five and it has only Father Ashgrove left; he gets up from his desk and
##   comes for you. Cut him down and the compound is the right way up: the ending.
## Saving is as in the story: at a typewriter, and in Modern as you go (autosave.gd). Owned by main.gd, which calls in at a few points.

const HOSTS := 5           # bodies Subject Zero is in when the compound turns over
const FURY := 1.75         # the Kept, turned over: quicker than the awake compound's 1.4
const HP := 12
const BLOW := 2            # pieces of health each of their blows takes
const DOWN_TIME := 14.0
const ORB_HEIGHT := 2.05
const GREEN := Color(0.45, 1.0, 0.35)
const ENDING := "overturned"
const NO_HOST := ["founder", "keeper", "observer", "benefactor", "reporter", "mimic"]
const NAME := "The Inverted Compound"
const NAME_LINE := "You're the right way up. The house isn't."
const HANG_TIME := 3.0      # seconds upside down, once the picture is up
const TURN_TIME := 3.0      # and how long the view takes to come round
const WORDS := ["no", "one", "two", "three", "four", "five"]

## The last fight. The light holds him up, so he alone takes more than one cut of the sword: four, or
## two with the bandana on.
const BOSS_HP := 40
const BOSS_CUT := 10        # what a cut of Dracula's Sword does to him
const BANDANA_TIMES := 3    # and how much harder everything hits him with the bandana on
const BOSS_REEL := 0.45     # seconds a blow stops him for

const ENDINGS_SCRIPT := preload("res://scripts/endings.gd")

var main: Node   # set by main.gd
var _orbs: Array = []        # [resident, orb] while the light is in them
var _told := {}              # rooms where the light has been pointed out tonight
var _t := 0.0
var _talking := false       # with the Observer
var turning := false        # the view is still coming round: the reporter holds still for it


static func on() -> bool:
	return GameState.mode == "overturned"


## How many of the five the compound remembers cutting down, across every reporter.
static func cut() -> int:
	return int(GameState.meta.get("world", {}).get("zero_cut", 0))


static func left() -> int:
	return maxi(0, HOSTS - cut())


## Whether the overturned compound has been opened and not yet put right (the title offers it).
static func open() -> bool:
	var data = GameState.SAFE.read("user://meta_overturned.json")
	return typeof(data) == TYPE_DICTIONARY and int(data.get("reporter", 0)) > 0


# ---------------------------------------------------------------- the way in

## Carrying the spectacles in the story, in front of Father Ashgrove or his photograph.
func can_look() -> bool:
	return GameState.mode == "story" and GameState.last_edition == "" and GameState.has_item("observer_lenses")


## The founder's conversation: what the spectacles show. Returns true if the reporter keeps looking.
func founder_reveal(title: String) -> bool:
	var hud: CanvasLayer = main.hud
	GameState.log_event("overturned_look", {"where": "founder"})
	await hud.choose(title, ["Go on"], false,
		"You look at him through the amber glass. Above his head, close enough to touch, a small green light hangs in the air, the green of the tonic. It is holding him up the way a hand holds up a glove.\n\nHe stops smiling. \"Take those off, child.\"")
	await hud.choose(title, ["Go on"], false,
		"It isn't his voice. The light swells with every word. Down in Cold Storage there's a jar with its lid pushed off from the inside: SUBJECT 0. WILL NOT STAY DEAD. WILL TRY ANY BODY.")
	return await _keep_looking(title, "He's only an old man again, smiling at you over the newspaper.")


## After the story has run he's gone, but his photograph is on the desk.
func paper_reveal() -> void:
	var hud: CanvasLayer = main.hud
	GameState.log_event("overturned_look", {"where": "photograph"})
	main._busy = true
	get_tree().paused = true
	await hud.choose("The Courier", ["Go on"], false,
		"Through the amber glass, the photograph on the front page has something in it the camera didn't catch: a small green light, just above Father Ashgrove's head.\n\nAs you look, it moves. It turns toward you.")
	var kept: bool = await _keep_looking("The Courier", "Without the spectacles it's only a photograph of an old man.")
	if kept:
		await turn_over()
		return
	get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3


func _keep_looking(title: String, off_line: String) -> bool:
	var i: int = await main.hud.choose(title, ["Take the spectacles off", "Keep looking"], false,
		"The light knows you can see it. Under your shoes, the floor begins to tilt.")
	if i != 1:
		await main.hud.choose(title, ["Go on"], false, "You take the spectacles off. " + off_line)
		return false
	return true


## The compound turns over: the camera rolls the whole way round, and the night goes on there.
func turn_over() -> void:
	GameState.log_event("overturned", {"room": main._room})
	main._busy = true
	main._dead = true   # nothing gets you while the house turns
	get_tree().paused = true
	var hud: CanvasLayer = main.hud
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	Sfx.play("bell", -4.0, 0.5)
	hud.show_message("The floor comes up to meet you.", 3.0)
	if cam:
		var from := cam.rotation.z
		var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		t.tween_property(cam, "rotation:z", from + PI, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await t.finished
	Sfx.play("impact", -2.0, 0.6)
	await hud.fade(1.0, 1.2).finished
	GameState.story_record("overturned_open", true)
	GameState.begin_mode("overturned", true)
	GameState.pending = "night"
	get_tree().paused = false
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- a night turned over

## Called once tonight's compound and its Kept are in place.
func night_began(loaded: bool) -> void:
	if not on():
		return
	_tint()
	if not GameState.has_item("dracula_sword") and GameState.add_item("dracula_sword"):
		GameState.equipped = "dracula_sword"
	for r in main.residents:
		if is_instance_valid(r):
			toughen(r)
	_spawn_founder()
	_pick_hosts()
	_leave_again("keepers_plate")
	if not loaded:
		turning = true


## How a night in here opens: everything hangs from the floor, then the whole view turns upright
## with the place's name over it, and it's upright from then on. Nobody moves and nobody can be hit
## meanwhile. main.gd calls it as the picture comes up; a paused night picked up again skips it.
func open_night() -> void:
	turning = true
	main.player.frozen = true
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam != null:
		var upright := cam.transform
		_roll(cam, upright, 1.0)
		GameState.hold_attacks(HANG_TIME + TURN_TIME + 1.5)
		await get_tree().create_timer(HANG_TIME, false).timeout
		if not is_inside_tree() or main._dead:
			return
		Sfx.play("bell", -4.0, 0.5)
		main.hud.show_place(NAME, NAME_LINE, TURN_TIME + 2.4)
		var t := create_tween()
		t.tween_method(func(k: float) -> void: _roll(cam, upright, k), 1.0, 0.0, TURN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await t.finished
		if not is_inside_tree():
			return
		if is_instance_valid(cam):
			cam.transform = upright
		Sfx.play("impact", -8.0, 0.6)
	turning = false
	main.player.frozen = false
	GameState.log_event("view_upright", {"room": main._room})
	if GameState.debug.has("then"):   # Debug > The Inverted Compound sent you in for something
		var to := str(GameState.debug.then)
		GameState.debug.erase("then")
		await main.debug_tools.arrive(to)
		return
	await _opening()


## The room's camera, `k` of the way over: 1 on its head, 0 as it hangs.
static func _roll(cam: Camera3D, upright: Transform3D, k: float) -> void:
	if is_instance_valid(cam):
		cam.transform = upright * Transform3D(Basis(Vector3.BACK, PI * k), Vector3.ZERO)


## A sicker light: the lamps go amber and the dark goes green. The film (air.gd "inverted") and the
## dust, which falls upward, do the rest.
func _tint() -> void:
	for c in main.get_children():
		if c is WorldEnvironment and c.environment:
			var env: Environment = c.environment
			env.ambient_light_color = Color(0.46, 0.42, 0.30)
			env.fog_light_color = Color(0.03, 0.07, 0.03)


## The Kept turned over are worse in every way but one: the sword still cuts them down.
func toughen(r: Node) -> void:
	if r.kind in main.AWAKE_CALM or r.kind == "founder":
		return
	r.fury = maxf(float(r.fury), FURY)
	r.hp = maxi(int(r.hp), HP)
	r.blow = maxi(int(r.blow), BLOW)
	r.down_time = minf(float(r.down_time), DOWN_TIME)


func _opening() -> void:
	await get_tree().create_timer(2.6, false).timeout
	if not is_inside_tree() or main._dead:
		return
	var n := left()
	var first := "You're standing on what used to be the ceiling. In your hand is a sabre you've never seen before, DRACULA stamped into its guard."
	if not (GameState.meta.get("history", []) as Array).is_empty() or cut() > 0:
		first = "The compound is still upside down, and the sabre is in your hand, as if it had been waiting."
	main.hud.show_message(first, 6.0)
	await get_tree().create_timer(6.4, false).timeout
	if not is_inside_tree() or main._dead:
		return
	if n > 0:
		main.hud.show_message("Through the spectacles: the green light is in %s of the Kept. Cut %s down." % [WORDS[n], "it" if n == 1 else "them"], 5.0)
	else:
		main.hud.show_message("Through the spectacles: the green light has nobody left but Father Ashgrove.", 5.0)


## Father Ashgrove at his desk. Quiet until Subject Zero has nobody else.
func _spawn_founder() -> void:
	var c := {"id": "founder", "kind": "founder", "room": "Ashgrove's Sanctum", "chance": 1.0, "threshold": 99, "turn": ""}
	main._spawn_resident(c, main.SANCTUM + Vector3(0, 0.05, -3.9), PI)
	var f: Node = main.residents[-1]
	f.threshold = 99
	f.fury = 1.0
	f.hp = HP
	f.down_time = 40.0
	if str(GameState.flags.get("dead_founder", "")) == "" and left() <= 0:
		_wake_founder(f, true)


## The bodies the light is in tonight: as many as are left, each in a room of its own, drawn from
## the night's seed, so a night picked up again has them in the same Kept.
func _pick_hosts() -> void:
	var n := left()
	if n <= 0:
		return
	var cands: Array = main.residents.filter(func(r) -> bool:
		return is_instance_valid(r) and r.kind not in NO_HOST and r.can_finish() and not r.is_dead())
	cands.sort_custom(func(a, b) -> bool:
		return hash("%d:%s" % [GameState.night_seed, a.resident_id]) < hash("%d:%s" % [GameState.night_seed, b.resident_id]))
	var rooms := []
	var picked := []
	for r in cands:
		if picked.size() >= n:
			break
		if rooms.has(r.home_room):
			continue
		rooms.append(r.home_room)
		picked.append(r)
	for r in cands:
		if picked.size() >= n:
			break
		if not picked.has(r):
			picked.append(r)
	for r in picked:
		_mark(r)
	Recorder.placed["zero_hosts"] = ", ".join(picked.map(func(r) -> String: return "%s (%s)" % [r.resident_id, r.home_room]))


## A green light over the head: Subject Zero is in this one.
func _mark(r: Node3D) -> void:
	r.set_meta("zero_host", true)
	var orb := Node3D.new()
	orb.name = "ZeroLight"
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.13
	mesh.height = 0.26
	mesh.radial_segments = 8
	mesh.rings = 4
	ball.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = GREEN
	mat.emission_enabled = true
	mat.emission = GREEN
	ball.material_override = mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.add_child(ball)
	# A soft halo round it, so it reads at 320x240 across a room
	var halo := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.26
	hm.height = 0.52
	hm.radial_segments = 8
	hm.rings = 4
	halo.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_color = Color(GREEN, 0.28)
	halo.material_override = hmat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.add_child(halo)
	var light := OmniLight3D.new()
	light.light_color = GREEN
	light.light_energy = 1.4
	light.omni_range = 2.6
	light.shadow_enabled = false
	orb.add_child(light)
	r.add_child(orb)
	orb.position = Vector3(0, ORB_HEIGHT, 0)
	_orbs.append([r, orb])


func is_host(r: Node) -> bool:
	return is_instance_valid(r) and r.has_meta("zero_host")


func tick(delta: float) -> void:
	if not on():
		return
	_t += delta
	for pair in _orbs:
		var r: Node3D = pair[0]
		var orb: Node3D = pair[1]
		if not is_instance_valid(r) or not is_instance_valid(orb):
			continue
		# It bobs over the head, and sinks with the body when it's knocked down
		var h := ORB_HEIGHT if not r.is_down() else 0.9
		orb.position.y = lerpf(orb.position.y, h + sin(_t * 2.6 + float(r.get_instance_id() % 7)) * 0.05, minf(1.0, delta * 4.0))
		var room: String = r.home_room
		if room == main._room and not _told.has(room) and not r.is_dead():
			_told[room] = true
			main.hud.show_message(r.words("Through the amber glass: a green light hangs over {his} head."), 3.0)


# ---------------------------------------------------------------- the typewriter

## There is always one thing to send home from in here (Jaime, 26 Dec: "I'm upside down but I have
## nothing to send back? Very odd"): once a night. Frank wires back.
const WIRE := {"line": "COMPOUND IS UPSIDE DOWN", "said": "The whole compound is upside down, or so the wire says."}

static func can_wire() -> bool:
	return on() and not GameState.flags.get("wired_upside_down", false)


## Marks it sent and returns what the office wires back.
func wired() -> String:
	GameState.flags["wired_upside_down"] = true
	var before := GameState.world("wired_upside_down")
	GameState.remember("wired_upside_down")
	GameState.log_event("wired_upside_down", {})
	return main.story.line("telex.overturned.again" if before else "telex.overturned.first") if main.story else ""


## Two lines for the pause menu: where you are, and how many are left.
func status_line() -> String:
	var n := left()
	if n > 0:
		return NAME + "\nThe green light is in %s of the Kept." % WORDS[n]
	return NAME + "\nThe green light has only Father Ashgrove left."


## Father Ashgrove at his desk, before the light has run out of bodies.
func founder_talk(r: Node3D) -> void:
	main.player.face_point(r.global_position)
	var n := left()
	main._say("\"%s more,\" he says, without looking up. The green light over his head drifts toward the door and back. \"Then there is only me.\"" % WORDS[n].capitalize(), false, r)


## Subject Zero has nobody left: it fills him up, and he comes for you.
func _wake_founder(f: Node, quiet := false) -> void:
	f.takeable = true
	f.threshold = 0
	f.provoked = true
	f.fury = FURY
	f.hp = BOSS_HP
	f.blow = BLOW
	f.rose.connect(func() -> void: f.hp = BOSS_HP / 2)   # left on the floor, he gets up with the light in him
	f.turn_line = "\"I have worn him since 1931,\" he says, standing. \"I shall not give him back.\""
	if not is_host(f):
		_mark(f)
	if not quiet:
		GameState.log_event("founder_woke", {})


# ---------------------------------------------------------------- the Observer, and what he gives

## What he says, in order. He was looking when it happened.
const OBSERVER_FIRST := [
	"\"You kept looking at him through my spectacles.\" He doesn't sound surprised. \"Everyone wants to see what's holding a man up.\"",
	"\"Every screen went over at once. I thought it was the cameras. Then my tea went up.\" His hair and his tie are still hanging toward the ceiling.",
	"\"You're the right way up. I'm not, and neither is the house. That's an advantage. Use it.\"",
]
const OBSERVER_BANDANA := [
	"He unties the red cloth from his forehead. \"Subject Nineteen, from the endurance trial. They gave him a rifle and a target and waited for him to run out. He never ran out.\"",
	"\"Father won't go down to one cut. That thing won't let him. With this on, he'll feel it. And the old one with the keys: when he kneels, you can finish it.\"",
]
const OBSERVER_AGAIN := [
	"\"The Courier again. You're on my screen, on your head.\" He turns his own head to look. \"No. I am.\"",
	"He unties a red cloth from his forehead. \"It fell back up here when the last one was done with it. Everything does. Tie it on. Nothing you load will run out, and the old one with the keys will stay down.\"",
]


## Talking to him in here: he says what has happened, gives you the bandana, and later the plate, if
## the Keeper is dead and nobody has it on.
func observer_talk(r: Node3D) -> void:
	if _talking:
		return
	_talking = true
	GameState.remember("met_observer")
	GameState.log_event("talk", {"who": r.resident_id})
	main.player.face_point(r.global_position)
	r.state = r.State.TALKING
	var gift := ""
	var lines := []
	if not GameState.worn("bandana"):
		gift = "bandana"
		if GameState.world("bandana_given"):
			lines = OBSERVER_AGAIN
		elif GameState.flags.get("observer_told", false):
			lines = [OBSERVER_BANDANA[1]]
		else:
			lines = OBSERVER_FIRST + OBSERVER_BANDANA
	elif GameState.world("keeper_slain") and not GameState.worn("keepers_plate") and not GameState.flags.has("lies_keepers_plate"):
		gift = "keepers_plate"
		lines = ["\"I watched him fall. Then I watched what he had on fall up, past my window.\" It's under his desk: black iron, edged in silver. \"I've no use for it. I don't fight. I watch.\""]
	elif not GameState.world("keeper_slain"):
		lines = ["\"The one with the keys was here before the cameras were. I never had a tape of anyone finishing him.\" He looks at the bandana. \"I'd like one.\""]
	elif left() > 0:
		lines = ["\"It's in %s of them still. When it has nobody else, it'll put Father on again. Be ready before you cut the last one.\"" % WORDS[left()]]
	else:
		lines = ["\"It has only Father left. He's up from his desk. I have him on every screen.\""]
	for line: String in lines:
		await main._say(line, false, r)
		if not is_inside_tree() or main._dead:
			return
	GameState.flags["observer_told"] = true
	if gift != "":
		await _give(r, gift)
	if is_instance_valid(r) and r.state == r.State.TALKING:
		r.state = r.State.IDLE
	_talking = false


func _give(r: Node3D, id: String) -> void:
	var choice: String = await main._pickup_screen(id, 0, GameState.item_name(id))
	if choice != "take":
		main.hud.show_message("He goes on holding it out.", 2.5)
		return
	if id == "bandana":
		GameState.remember("bandana_given")
	main.put_on(id)
	if id != "bandana":
		return
	r._body.rebuild(func() -> void: r._body.build_kind("observer_inverted", r.resident_id))
	# It's no use without a gun
	if GameState.has_item("revolver") or GameState.has_item("shotgun"):
		return
	await get_tree().create_timer(4.2, false).timeout
	if not is_inside_tree() or main._dead:
		return
	if GameState.add_item("revolver"):
		main.hud.show_message("He slides a revolver across the desk to you. It's loaded. It's going to stay loaded.", 4.0)
	else:
		leave("revolver", r.global_position + (main.player.global_position - r.global_position).normalized() * 0.8)
		main.hud.show_message("He puts a revolver down on the floor in front of you, where your hands are full.", 4.0)


## Puts `id` down at `at` for the reporter to pick up; a night picked up again has it there still.
func leave(id: String, at: Vector3) -> void:
	GameState.flags["lies_" + id] = [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)]
	_leave_again(id)


func _leave_again(id: String) -> void:
	var at: Array = GameState.flags.get("lies_" + id, [])
	if at.size() == 3:
		main._pickup(id + "#left", Vector3(at[0], at[1], at[2]))


## The Keeper is dead: what he had on under the habit is on the floor beside him.
func _keeper_dead(r: Node3D) -> void:
	await get_tree().create_timer(1.9, false).timeout
	if not is_inside_tree() or main._dead:
		return
	if not GameState.worn("keepers_plate"):
		# Beside him, not under him: he fell forward, so to one side or the other, wherever there's floor
		var across: Vector3 = r.global_basis.x.normalized() * 1.1
		var ahead: Vector3 = -r.global_basis.z.normalized() * 0.2
		var at: Vector3 = main.rest_spot(r.room, r.global_position, [ahead + across, ahead - across, across, -across, -ahead * 5.0, ahead * 11.0, across * 1.8, across * -1.8])
		leave("keepers_plate", at + Vector3(0, 0.02, 0))
	Sfx.play_at("keys", r.global_position, -2.0, 0.5)
	main.hud.show_message("The keys stop. Something black and silver comes off him and rings on the floor.", 4.5)


# ---------------------------------------------------------------- the last fight

## Debug > Go to the last fight: the light is out of all five, and Father Ashgrove is on his feet.
func skip_to_last() -> void:
	GameState.meta.world["zero_cut"] = HOSTS
	GameState.save_meta()
	for r in main.residents:
		if not is_instance_valid(r):
			continue
		if r.kind != "founder" and is_host(r):
			r.remove_meta("zero_host")
			_release(r)
		elif r.kind == "founder" and not r.is_dead() and not r.takeable:
			_wake_founder(r)


func is_boss(r: Node) -> bool:
	return on() and r != null and r.kind == "founder"


## What a blow of `amount` does to `r`: three times as much to Father Ashgrove with the bandana on.
func blow_on(r: Node, amount: int) -> int:
	return amount * BANDANA_TIMES if is_boss(r) and GameState.worn("bandana") else amount


## Something has hit him and he's still up: he hardly stops for it, so nobody holds him where he
## stands by going on hitting him.
func boss_hit(r: Node) -> void:
	r._timer = minf(r._timer, BOSS_REEL)


func boss_line(r: Node) -> String:
	if GameState.worn("bandana"):
		return "The sabre goes in, and the light over him flickers. He felt that."
	return ["The sabre goes through him. The light holds him up.", "He looks down at the cut, and it closes.", "He staggers. The light over him isn't as bright."][clampi(3 - int(ceilf(float(r.hp) / BOSS_CUT)), 0, 2)]


## A body is finished for good. If the light was in it, it leaves, one fewer.
func on_finished(r: Node) -> void:
	if on() and r.kind == "keeper":
		_keeper_dead(r)
		return
	if not on() or not is_host(r):
		return
	r.remove_meta("zero_host")
	_release(r)
	if r.kind == "founder":
		_ending()
		return
	var n := cut() + 1
	GameState.meta.world["zero_cut"] = n
	GameState.save_meta()
	GameState.log_event("zero_host_cut", {"who": r.resident_id, "cut": n})
	await get_tree().create_timer(3.0, false).timeout
	if not is_inside_tree() or main._dead:
		return
	var l := left()
	if l > 0:
		main.hud.show_message("The green light lifts out of the body and goes looking for another. It has %s left." % WORDS[l], 4.0)
		return
	main.hud.show_message("The green light sinks through the floor. Far below, in the Sanctum, Father Ashgrove gets up from his desk.", 5.0)
	Sfx.play("bell", -8.0, 0.7)
	for x in main.residents:
		if is_instance_valid(x) and x.kind == "founder" and not x.is_dead():
			_wake_founder(x)


## The light leaves a body: up, out and gone.
func _release(r: Node) -> void:
	for pair in _orbs:
		if pair[0] != r or not is_instance_valid(pair[1]):
			continue
		var orb: Node3D = pair[1]
		var t := orb.create_tween()
		t.tween_property(orb, "position:y", orb.position.y + 2.5, 1.6)
		t.parallel().tween_property(orb, "scale", Vector3.ONE * 0.2, 1.6)
		t.tween_callback(orb.queue_free)
	_orbs = _orbs.filter(func(p) -> bool: return p[0] != r)


# ---------------------------------------------------------------- the ending

const HEADLINE := "THE QUIET HOUR IS OVER"
const SUBHEAD := "Founder of 1931 laid to rest; compound found the right way up"
const STORY := "Our reporter went into the Ashgrove compound and found it standing on its head: the pews hung from the floor, the lamps burned upward and the Kept walked the ceilings. Something the Fellowship kept in a jar in its cold room had been living in them since 1931, one body after another, and last of all in Father Silas Ashgrove. Our reporter cut it out of five of them with an old sabre the Fellowship had kept since 1931, and then out of him. By morning the compound was the right way up. Father Ashgrove was buried on Tuesday, a long time late. Nobody has asked for the tonic since."


func _ending() -> void:
	main._dead = true
	GameState.meta["ending"] = ENDING
	var first: bool = not GameState.story_meta().get("overturned_won", false)
	ENDINGS_SCRIPT.record(ENDING)
	GameState.story_record("overturned_won", true)
	var summary: Dictionary = GameState.end_night("put the compound the right way up")
	Recorder.finish("ending_overturned", summary)
	await get_tree().create_timer(2.5, false).timeout
	get_tree().paused = true
	await main.hud.fade(1.0, 1.6).finished
	await main.endings.front_page(HEADLINE, SUBHEAD, STORY, int(summary.reporter), main.front_page_byline(summary),
		func(n: int) -> String: return main.front_page_byline(summary, n))
	await main.endings.credits(main.credits_closing())
	var lines := [
		"%s cut Subject Zero out of the last body it had." % main._who(summary),
		"",
		"What went well: the compound is the right way up, and the light is out.",
		"What didn't: it took %d %s." % [int(summary.reporter), "reporter" if int(summary.reporter) == 1 else "reporters"],
		"Action items: none. Close the file.",
		"",
		"An ending found for the first time." if first else "",
		"Night seed %d" % summary.night_seed,
	]
	main.hud.paper_next()
	await main.hud.choose("POST-MORTEM", ["Close the file"], false, "\n".join(lines))
	get_tree().paused = false
	GameState.erase_mode(ENDING)
	GameState.pending = ""
	get_tree().reload_current_scene()

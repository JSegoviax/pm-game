# Notes for agents working on P.M.

P.M. (Postmortem) is a PS1-style survival horror game. It ships on Steam for Windows, Linux and the Steam Deck. Read `README.md` for how the game plays and `docs/steam.md` for the Steam side.

## Engine: Godot 4.7.2, nothing else

- Use **Godot 4.7.2 stable** (`project.godot` has `config/features=PackedStringArray("4.7", "GL Compatibility")`). Don't write code for Godot 3 or for older 4.x versions, and don't upgrade the engine without being asked.
- Docs for this version: https://docs.godotengine.org/en/4.7/ (the class reference is at https://docs.godotengine.org/en/4.7/classes/index.html). The `stable` and `latest` docs may describe a different version.
- Offline, the engine can write its own class reference for exactly this build: `godot --doctool <folder>` writes one XML file per class.
- GDScript only (no C#). Renderer: GL Compatibility, 320x240 viewport stretched with integer scaling. Keep the Steam Deck's frame rate in mind (draw calls, lights per room).
- Official downloads: https://github.com/godotengine/godot/releases/tag/4.7.2-stable. Check the SHA512 against the release's `SHA512-SUMS.txt`.

## How the code is laid out

- `scenes/main.tscn` + `scripts/main.gd`: builds the whole compound in code, rooms, doors, cameras and the night.
- `scripts/game_state.gd` (autoload `GameState`): the night, the reporter, the inventory and the compound's memory.
- Rooms: `scripts/rooms_*.gd` and `scripts/regions.gd` (random rooms between the story rooms, Dead Cells style).
- Items: `_spawn_pickups` in `main.gd` and the `_spawn_*` after it. `supplies.gd` then counts the night's weapons and rounds against its Kept and tops up what came out short; if you change a weapon's damage, a Kept's health or who is where, run `tests/test_supplies.gd`.
- Enemies: `resident.gd`, `listener.gd`, `tireless.gd`, `keeper.gd`, and the endgame Kept (`penitent.gd`, `mimic.gd`, `choir_pack.gd`, `shepherd.gd`). The one boss of the story proper is the Stringer: `bath_hall.gd` (the room, its water and switches, whether he's there tonight and who has the keycard) and `stringer_boss.gd` (what he does). `docs/story-events.md`, "The Stringer". `tests/test_stringer_fight.gd` beats him with the game's own buttons (`tests/stringer_fighter.gd`): run it if you touch either, the keycard or the lab's sealed door.
- Ways round the furniture: `ways.gd` (`WAYS.find`), a walking map of each room worked out from what's solid in it the first time it's needed. Everyone who comes after the reporter asks it for the way, so a new enemy must too, and nobody may strike or lunge through a table. If you change a room's furniture, its layouts or how an enemy moves, run `tests/test_ways_round.gd`: it walks every kind of enemy through every room in every layout and fails if one stops getting nearer (`-- rooms=<name> debug` looks at one room).
- Play log: `play_log.gd` (autoload `PlayLog`), one readable file per session in `~/PMLogs` (see `docs/play-log.md`). New things the player does should go through `GameState.log_event` so the log sees them.
- Movement: `anim_clips.gd` (the clip library), `character_model.gd` `animate()`/`play()`, the per-weapon table `ARMS` in `player.gd`, the gaits, blows (`BLOWS`) and falls (`FALLS`) in `resident.gd`. How it fits together: `docs/animation.md`. Tools: `tools/anim/`.
- Talk: `voices.gd` (who is speaking: every spoken line passes a speaker), `face.gd` (mouths, eyelids, the jaw), `talk_camera.gd` (the close shot while a line is up), `tells.gd` (what a talk line says someone does, they do), `stringer.gd` (the first night's man in the raincoat, behind the first locked door).
- Sound: `sfx.gd` (effects), `music.gd` (the score), `soundscape.gd` (the night's own). In a browser the game mixes on the page's one thread, so long work needs `web_sound.gd` `hold`/`release` around it (`docs/web.md`).
- Looks: `dressing.gd` (materials, shapes, merging), `props.gd` (furniture), `fittings.gd` (moldings, windows, pipes, wear), `shade.gd` (baked corner shade), `air.gd` + `scripts/shaders/` (light cones, dust, the film pass).
- Words on walls: `lettering.gd` (`P.W.plate`, `P.W.paint`), never a painted texture with small words on it. Give the size of a letter pixel, not of the sign. `tests/test_signs.gd` fails if no camera in the room can read it.
- Pictures and papers to look at: `looks.gd` has the lines, by what the picture is of. `P.picture` and `P.papers` note what they put up, so a new one can be looked at without more work. Stopping at one shows it large with its words under it, never over it (`look_view.gd`). Every line has its own picture in `data/close`, named by where the line is (`portrait_03`), painted by `python3 tools/textures/closeups.py [name]` (people: `faces.py`), then `imports.py`; what the words say is there must be in the picture. `tests/test_looks.gd`, `tests/render_looks.gd`.
- Wear: `DECAY` in `regions.gd` says how run-down each room is (0 at the front door, 1 in the Sanctum), and `D.aged` picks the texture for it. Front rooms stay clean; don't put cracks or litter in them.
- Saves: `game_state.gd` (`save_game`, `load_game`), `safe_file.gd`, and Modern's `autosave.gd`.
- UI: `hud.gd`, `inventory_ui.gd`, `menus.gd`, `map_screen.gd`. Story files: `lore.gd`, and their pictures: `file_art.gd` (every file has a drawing of its own; a new file needs a `_f_<id>` drawing and a `KIND` entry there, or `tests/test_file_art.gd` fails). Steam: `steam_service.gd`, `achievements.gd`.
- The Inverted Compound (`overturned` mode): `overturned.gd` runs it (the turn, the five, the Observer's gifts, the last fight). Things worn there are items of `kind: "worn"` (`GameState.worn`), shown by `build_reporter`; Dracula's Sword is `_sword_cut` and `_dismember` in `main.gd`, `sever` in `character_model.gd` and `severed.gd`. `debug_tools.gd` has the Debug switches to reach all of it.
- How it ends: `last_walk.gd` (the walk out after his conversation, the Founder's Stair, the Belfry, the bell ending) and `press_photo.gd` (his front page's photograph). `docs/story-events.md` ("The way out") says how the three endings run.
- Scripted events: `story_events.gd` (one per night, `main.story`) runs the events in `data/story/events.json` and the lines in `data/story/lines.json`. New story beats and lines go in those files, not in main.gd; the longer beats are in `story_beats.gd` (the house) and `story_beats_below.gd` (the Lab, the Crypt, the Grounds, and `june.gd` for Subject 13); `docs/story-events.md` has the format, and `tests/test_story_events.gd` validates them.

## Rules for the game

- **Two game modes: Classic and Modern.** In Classic, saving is only at a typewriter. In Jaime's words: "Saving is only on type writer. Maybe end game can introduce saves but not before." Modern (Dec 28: "Yes, build both modes") also saves on entering a room, picking something up and clearing a room (`scripts/autosave.gd`). Don't add any other autosave, checkpoint or save menu, never let a save undo a death, and change nothing else between the two. A line, file or screen that speaks of saving has to be true in both. New state that a night can be in the middle of has to survive a save made anywhere, or hold the save up (`can_save`): `tests/test_modes.gd`.
- **It's always 11:52 in the compound.** In Jaime's words: "Yes, always 11:52." Every clock in there is stopped at the minute the Founder's daughter died, so it's always the Quiet Hour, and no line, file or screen inside may give another time of day or say an hour has passed or is coming. The calendar still goes on (dates, "every night"), the bell calls the services, and only people outside measure how long something took. `docs/story-events.md` ("The time") has the rules, and `tests/test_stopped_clocks.gd` reads every string for them. `P.clock` is a stopped clock: don't hang one outside the walls.
- **The first reporter has no colleagues before them.** In Jaime's words: "I'm the first one the courier sent so he has nothing to read." Nothing reporter 1 can hear or read may speak of an earlier reporter (Walter Penn, 1964, is history and may be named), and nobody may claim to have read what was never sent. `docs/story-events.md` ("The first reporter") says how to write a line for later reporters only, and `tests/test_first_reporter.gd` reads every string for them.
- **The town is Atlas City.** In Jaime's words (Dec 26): "Atlas City. a bit like raccoon city and Atlas shrugged." The paper is The Atlas City Courier ("the Courier" for short), the river the Atlas River, the old sanatorium Atlas Springs. It had another name until v0.9.54, and `tests/test_town_name.gd` fails if that one comes back anywhere in the project.
- Every night comes from its seed, so a paused night comes back the same. New randomness must draw from the night's seeded streams in `GameState`, not from `randi()`.
- Keep the PS1 look: chunky flat-shaded meshes, low-res textures, fixed cameras, the dithered 15-bit picture. Textures are painted by our own Python in `tools/textures` and kept in `data/tex` (64 texels a metre, with a relief map). To add or change one: edit `library.py` and its painter, run `python3 tools/textures/paint.py <name>` and `python3 tools/textures/imports.py`, then import. Don't bring in textures from outside.
- A room's builder places what matters (furniture, signs, item spots). `fittings.gd` then fills the bare stretches of its walls, `shade.gd` darkens its corners and `air.gd` adds lit air; none of them needs calling from a room.
- People are built in `character_model.gd`: one skinned body and a head on a 16 bone rig (clips move 15; the jaw is `face.gd`'s), a 128x128 texture painted in code, 2 draw calls each. Pose them through the model's nodes (`hips`, `chest`, `arm_l`, `shin_r`, `hand_r`, ...), not the bones. Things worn go on with `wear`/`wear_on_head`, things held with `hold_item`, so they follow the body. Don't make standing people move every frame (see `idle_life` and `idle_fps`): it makes the room's shadows redraw.
- People move with authored clips (`scripts/anim_clips.gd`, `data/anim/clips.bin`), not sums: `gait` for getting about, `stance` for a pose held, `play()` for one action. The bodies stay code-built; only the motion is baked from outside files (CC0), which are not in the repository. `docs/animation.md` says where they come from and how to add one. A new action means a clip, not a tween of the whole body.
- Books and files to read lie on a stand made with `P.reading_top`, which slopes toward whoever reads: `tests/test_reading_stands.gd`.

## Tests

Run the tests before you hand work back, and add tests with new features.

- **Script tests**, one file per area: `godot --headless --path . -s tests/test_<area>.gd`. Each prints `PASS`/`FAIL` lines and exits 1 on a failure. Run them all with `tools/ci/run_tests.sh`.
- **Play-through tests** (GdUnit4 6.2.3, in `addons/gdUnit4`): suites in `tests/gdunit/` walk the reporter through the compound with real button presses. Run: `addons/gdUnit4/runtest.sh --godot_binary "$(command -v godot)" -a res://tests/gdunit -c`. They need a window, so on Linux without a screen use `xvfb-run -a`. GdUnit4 docs are in the `documentation` folder of https://github.com/MikeSchulze/gdUnit4 (tag v6.2.3); the scene runner page is `documentation/doc/_advanced_testing/sceneRunner.md`.
- **Screenshots**: `tests/render_*.gd` render pictures through the game's own cameras (needs a screen): `godot --path . --rendering-driver opengl3 -s tests/render_ingame.gd -- <folder>`. `tools/ci/render_screenshots.sh` renders every set. Look at them when you change how something looks.
- `tests/known_failures.txt` lists checks that already fail on main (CI shows them, and goes red on any other failure). Don't add a check there to make CI green; fix it, or say plainly why it fails.
- Run `godot --headless --path . --import` once after a fresh clone, so GdUnit4's classes are known.

## Before a build goes to Jaime

Every Deck build is played start to finish, filmed and speed-tested against the last Deck build before he gets it: `tools/verify/verify.sh <the zip>`, about 20 minutes. Follow `.claude/skills/verify/SKILL.md`: it says what a fail is and what the check can't show (the Deck's real frame rate and feel stay with his own play-test). When you add a lock, a puzzle or a step to the road to the ending, teach `tests/verify_play.gd` to do it (`--ending morning` for the bell; `tests/verify_inverted.gd` for the Inverted Compound).

## GitHub Actions

`.github/workflows/tests.yml` runs on every push, on Ubuntu with Godot 4.7.2 from lihop/setup-godot (which gives Godot a virtual screen):

- **Script tests and play-through tests.** Two machines share the script tests (`PART=1/2 tools/ci/run_tests.sh`). Logs and GdUnit4 reports are in the `test-logs-1` and `test-logs-2` artifacts.
- **Screenshots.** Every render set, in the `screenshots` artifact.
- **Windows and Linux builds.** Exported release builds in `PM-windows` and `PM-linux`. The Steam builds are made separately with `tools/steam/build_steam.sh`.

Check the run for your commit before you call work done. Pin any new action to a released version's commit.

## Housekeeping

- Don't commit `.godot/`, `build/` or CI output (`ci-logs/`, `screenshots/`, `reports/`).
- Exports leave out `tests/*` and `addons/gdUnit4/*` (see `export_presets.cfg`); keep it that way.
- The version is `config/version` in `project.godot`; the README's sections say which version added what.

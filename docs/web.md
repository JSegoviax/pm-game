# The web build (for an iPad, or any browser)

`tools/web/build_web.sh` exports P.M. with the **Web** preset in `export_presets.cfg` (Godot 4.7.2
web export templates needed) and writes two folders:

- `build/web`: the plain export. Thread support is off, so it runs from any static host without
  cross-origin isolation headers.
- `build/web-small`: the same build for hosts that cap file sizes or file types (a claude.ai
  artifact takes files up to 32 MB and no `.pck`). `index.wasm` (39 MB) and `index.pck` are
  gzipped and stored as base64 text (`index.wasm.txt`, `index.pck.txt`); a loader that
  `tools/web/small_loader.py` adds to `index.html` turns them back into bytes in the browser.

What's different on the web, and only there:

- **No Steam.** Plain Godot has no `Steam` singleton, so `SteamService` stays off by itself, as in
  the editor: no achievements, overlay or Steam Cloud. Nothing in the code is cut out for it.
- **Touch buttons** (`scripts/touch_controls.gd`, autoload `TouchControls`): on a touchscreen,
  the first touch shows a d-pad and A, B, X, Y buttons laid out like a pad (so the game's pad
  prompts match), an R1 button above them, plus MAP and MENU. Each does what that button does on a
  pad: X is the quick heal and R1 (held) raises a weapon, A fires while it's raised. Until v0.9.21
  the on-screen X raised a weapon while every prompt called X the heal. A keyboard or Bluetooth controller hides them again. Off in
  every desktop build.
- **Music** builds one piece a frame (`music.gd`), because the web build has no worker threads.
  Expect short stutters in the first half minute while it builds.
- **Saves** (at a typewriter, and in Modern as you go, as everywhere) go to the browser's storage for that page. Clearing
  the browser's website data deletes them, and Safari can clear a site's storage after weeks
  without a visit.
- The title menu has no Quit there (a tab doesn't need one).
- **Sound on an iPad or iPhone.** Browsers there keep a page silent until a tap, and Silent Mode
  mutes a page's sound. A small script in the page (`html/head_include` in the Web preset) asks
  for media playback, which plays through Silent Mode, and plays a moment of silence on the first
  tap, which also wakes the sound on older iPads.
- **Sound that stays silent on the iPad** (fixed in v0.9.35). Godot's web sound by default plays
  every sound effect as a browser "sample" that waits for a helper script
  (`index.audio.position.worklet.js`), and mixes music through another (`index.audio.worklet.js`).
  Both load as separate files, and if they don't load (a sandboxed frame, a host's rules), Godot
  never notices and every sound waits forever. Godot also starts its sound output on a touch only
  when it thinks the output is "suspended", and iPadOS can stop it as "interrupted" instead. So the
  web build now (1) mixes everything itself and plays it through the browser's ScriptProcessor
  output, which needs no helper file (`project.godot`: `audio/driver/driver.web="ScriptProcessor"`,
  `audio/general/default_playback_type.web=0`, so the bus effects play on the web as on the
  desktop), and (2) adds `tools/web/pm_audio.js` (inlined by `web_audio.py`), which starts every
  sound output that isn't running on each tap, click or key and when the page comes back into view,
  plays one silent sample on the first tap, and loads a copy of a helper script from the page when
  its file won't load. The play log's Audio line on the web says what it saw
  (`WebShare.audio_summary()`): the output's state, taps, starts asked and any errors.
- **Files out of the page** (`tools/web/pm_share.js`, inlined into `index.html` by
  `small_loader.py`, and `scripts/web_share.gd`): the claude.ai page runs in a sandboxed frame that
  refuses plain downloads ("File downloads aren't available for this artifact"). The page declares
  the `db` and `downloads` capabilities, and `window.pmShare` uses them: **Play log > Send the log
  to Claude** writes the log into the page's data (`playlogs/...`), and **Save the log** and
  **Debug > Save a screenshot** go through the page's Save (the share sheet on iPad). Without
  `pmShare` (the plain `build/web` on any other host) they fall back to Godot's own download.
- **Sound that doesn't tear while the page works** (v0.9.58). The browser asks the page for the next
  twentieth of a second of sound on the same thread the game runs on, and if the game is busy
  (a room's first picture, a shader, a step of the build) it plays the last piece again. Jaime heard
  it in the opening and on the loading card. So Godot's ScriptProcessor isn't a real one here:
  `steadyOutput()` in `tools/web/pm_audio.js` stands in its place, mixes ahead and gives the browser
  each piece with the time it plays at, and the browser's own sound thread does the rest. It keeps
  0.15 to 0.35 seconds in hand by how slow the page has been lately. Work that will hold the page
  longer asks for more first: `WebSound.hold(tree, seconds, wait)` before it and `release()` after
  (`scripts/web_sound.gd`; the opening, the build and every door do). `release(true)` lets go of what
  was mixed ahead, so the next sound isn't late. The play log's Audio line says how often it ran out
  and for how long. The score is made before the export (`tools/web/bake_score.gd`, 1.7 MB,
  `Music.SHIPPED`), since making it on the title screen took ten seconds of half-second holds.
  `tests/test_web_sound.gd` runs the page's half in Node.
- **Loading without a pause in the sound** (v0.9.61). Three seconds in hand were enough for any one
  long step, but not for several in a row: each turn of the page put back only 25 ms of mixing. Now a
  turn may spend 40% of the time since the last one on it while a hold is on, the loading screen holds
  8 seconds, and the title waits up to a second and a half for them before the work starts. Letting go
  of them at the end would skip the music on by as much, so `release()` says how much was thrown away
  and `Music.back()` starts again from what was heard. It lets go of all but half a second, or up to
  1.2 seconds on a machine that has been slow, because the first room's first frames are slow too. N mutes at the page, since the game's own mute
  would only be heard once the 8 seconds had played.
- **Something new in the middle of a fight** (v0.9.64). The first time the current went through the water
  in Bath No. 3, the browser stopped to compile it, and again when the Stringer's shutter first came
  down. `bath_hall.gd` `_first_sight()` draws each of them once, out of sight, while the door locks. A shader
  goes when the last material that uses it does, so one that comes and goes (the fire at a gun's barrel)
  has to be kept: every shot compiled it again until `main.gd` `_flat_mat()`. Do the same for anything else that first shows up mid-fight.
- **A true from the page is the number 1.** `JavaScriptBridge.eval()` gives a JavaScript `true` back
  as 1, and `1 == true` stops the script without a word in an exported build. Ask for a string.
- **Never hold the page still** (v0.9.57). A page that works for more than a few seconds without
  giving the browser a turn is offered to its reader as "Page Unresponsive". So in a browser
  `main.gd` builds the night in breaths (`_breath`, `in_breaths`): a frame every 40 ms with the game
  paused, and the card's bar for how far it is. Long new work in `_start` needs a `_breath` in its
  loop. `warm_up.gd` then draws the first room a few things at a time, because each new shader is
  compiled while the page waits. And nothing in the build may call `surface_get_arrays`: it reads
  the mesh back from the graphics card, and each read waits for the card. Use `D.mesh_of` and
  `D.arrays_of`. `tests/test_web_build.gd` checks all of it, and that the night comes out the same.
- **Controllers** (v0.9.56). The browser hands Godot every controller it knows as a "standard
  gamepad", so the same buttons work as on the desktop. A page sees no controller until one of its
  buttons is pressed. The prompts take the names printed on it from the vendor in the name the
  browser gives (`hud.gd` `PADS`, `kind_of_pad`). A page inside a frame can be refused controllers
  (the frame's `gamepad` permission); Godot then sees none and says nothing, so the Controls page
  and the play log's "Browser controllers" line say so (`WebShare.pad_summary()`).

## Playing a web build without a browser

`tools/web/play_in_node.cjs` runs the page's own scripts and the real web engine in Node, on a
stand-in page with a stand-in graphics card, sound output and browser storage. It shows that a build
loads, that a night can be played through in the web engine without an error, and how long the page is
ever held still (each new shader takes 30 ms there, `--link`). It shows no picture and plays no
sound: a build still wants a look in a real browser.

- The build itself, from the title: `node tools/web/play_in_node.cjs build/web-small --seconds 60`,
  with `--keys "5:Enter 8:Enter"` to press things and `--store <file>` to keep its saves.
- A whole night: `tools/web/play_pack.sh build/web /tmp/play` makes a copy that plays itself
  (`tests/verify_play.gd` inside the pack, since the web engine refuses `-s`), then
  `node tools/web/play_in_node.cjs /tmp/play --fast --seconds 900 --args "--seed 20261211"`.

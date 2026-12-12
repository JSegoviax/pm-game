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
- **Saves** (typewriter only, as everywhere) go to the browser's storage for that page. Clearing
  the browser's website data deletes them, and Safari can clear a site's storage after weeks
  without a visit.
- The title menu has no Quit there (a tab doesn't need one).
- **Sound on an iPad or iPhone.** Browsers there keep a page silent until a tap, and Silent Mode
  mutes a page's sound. A small script in the page (`html/head_include` in the Web preset) asks
  for media playback, which plays through Silent Mode, and plays a moment of silence on the first
  tap, which also wakes the sound on older iPads.
- **Files out of the page** (`tools/web/pm_share.js`, inlined into `index.html` by
  `small_loader.py`, and `scripts/web_share.gd`): the claude.ai page runs in a sandboxed frame that
  refuses plain downloads ("File downloads aren't available for this artifact"). The page declares
  the `db` and `downloads` capabilities, and `window.pmShare` uses them: **Play log > Send the log
  to Claude** writes the log into the page's data (`playlogs/...`), and **Save the log** and
  **Debug > Save a screenshot** go through the page's Save (the share sheet on iPad). Without
  `pmShare` (the plain `build/web` on any other host) they fall back to Godot's own download.

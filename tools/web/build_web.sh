#!/usr/bin/env bash
# Exports P.M. for the web (Safari on an iPad, or any browser) with the "Web" preset.
#   build/web        the plain export. Threads are off, so it runs on any static host with no
#                    special headers (no cross-origin isolation needed).
#   build/web-small  the same build for hosts that cap file sizes (32 MB) and serve only some file
#                    types, like a claude.ai artifact: index.wasm (39 MB) and index.pck are gzipped,
#                    written out as base64 text (index.wasm.txt, about 13 MB; index.pck.txt) and turned
#                    back into bytes in the browser by a small loader in index.html.
# Usage: tools/web/build_web.sh   (GODOT=path/to/godot to pick the binary; needs the 4.7.2 web templates)
# The web build has no Steam (plain Godot has no Steam singleton, so SteamService stays off) and
# shows on-screen buttons on touchscreens (scripts/touch_controls.gd).
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
rm -rf build/web build/web-small
mkdir -p build/web
# The score is made here and shipped with the page (scripts/music.gd SHIPPED), not kept in the
# repository or in any other build
trap 'rm -rf data/web' EXIT
"$GODOT" --headless --path . -s tools/web/bake_score.gd
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
test -s build/web/index.wasm
python3 -I tools/web/web_audio.py build/web/index.html
mkdir -p build/web-small
cp build/web/* build/web-small/
for f in index.wasm index.pck; do
  gzip -9 -n -c "build/web-small/$f" | base64 -w 76 > "build/web-small/$f.txt"
  rm "build/web-small/$f"
done
python3 -I tools/web/small_loader.py build/web-small/index.html
ls -la build/web build/web-small

#!/usr/bin/env bash
# Makes a copy of a web build that plays itself, for tools/web/play_in_node.cjs: the same web engine
# and the same game, with tests/verify_play.gd (or another script that extends SceneTree) in charge.
# The web engine refuses `-s`, so the script goes inside the pack.
# Usage: tools/web/play_pack.sh <build/web folder> <new folder> [script]
# Then:  node tools/web/play_in_node.cjs <new folder> --fast --seconds 900 --args "--seed 20261211"
set -euo pipefail
FROM="$(cd "$1" && pwd)"; mkdir -p "$2"; TO="$(cd "$2" && pwd)"
cd "$(dirname "$0")/../.."
SCRIPT="${3:-tests/verify_play.gd}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
tar cf - --exclude ./build --exclude ./.git --exclude ./ci-logs . | tar xf - -C "$WORK"
{ echo "class_name WebPlay"; cat "$SCRIPT"; } > "$WORK/scripts/web_play.gd"
cp tests/stringer_fighter.gd "$WORK/scripts/"   # verify_play.gd looks for him beside itself
sed -i 's|^\[application\]|[application]\n\nrun/main_loop_type="WebPlay"|' "$WORK/project.godot"
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path "$WORK" -s tools/web/bake_score.gd
"$GODOT" --headless --path "$WORK" --import
cp "$FROM"/* "$TO"/
rm -f "$TO"/*.txt
"$GODOT" --headless --path "$WORK" --export-pack Web "$TO/index.pck"

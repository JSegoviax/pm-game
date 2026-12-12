#!/usr/bin/env bash
# The shot tool: clips of scripted events for review. For each event id, renders numbered frames
# with tools/shots/shoot_event.gd, then makes <id>_sheet.png (a contact sheet, one frame a
# second) and <id>.gif (the clip at 5 frames a second).
# Usage: tools/shots/shoot_events.sh <out folder> <event id>... (GODOT=path/to/godot; SEED=n)
# Needs a screen: run it under xvfb-run on a machine without one.
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
OUT="$(realpath -m "${1:?out folder}")"
shift
mkdir -p "$OUT"
for id in "$@"; do
  frames="$OUT/frames/$id"
  rm -rf "$frames"; mkdir -p "$frames"
  timeout 600 "$GODOT" --path . --rendering-driver opengl3 -s tools/shots/shoot_event.gd -- "$id" "$frames" "${SEED:-4242}" > "$OUT/$id.log" 2>&1
  code=$?
  count=$(find "$frames" -name '*.png' | wc -l)
  echo "$id: exit $code, $count frames"
  [ "$count" -eq 0 ] && continue
  # Contact sheet: one frame a second, five across
  python3 tools/shots/sheet.py "$frames" "$OUT/${id}_sheet.png"
  ffmpeg -loglevel error -y -framerate 5 -pattern_type glob -i "$frames/*.png" \
    -vf "scale=320:-1:flags=neighbor,split[a][b];[a]palettegen[p];[b][p]paletteuse" "$OUT/$id.gif"
done

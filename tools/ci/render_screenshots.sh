#!/usr/bin/env bash
# Renders every tests/render_*.gd picture set into one folder, with a screen.
# Usage: tools/ci/render_screenshots.sh [output folder]   (GODOT=path/to/godot to pick the binary)
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
OUT="$(realpath -m "${1:-screenshots}")"
mkdir -p "$OUT"
failed=0
for t in tests/render_*.gd; do
  name="$(basename "$t" .gd)"
  set_name="${name#render_}"
  mkdir -p "$OUT/$set_name"
  timeout 900 "$GODOT" --path . --rendering-driver opengl3 -s "$t" -- "$OUT/$set_name" > "$OUT/$set_name.log" 2>&1
  code=$?
  count=$(find "$OUT/$set_name" -name '*.png' | wc -l)
  echo "$name: exit $code, $count pictures"
  echo "| $name | exit $code | $count |" >> "$OUT/table.md"
  if [ "$code" -ne 0 ] || [ "$count" -eq 0 ]; then failed=$((failed + 1)); fi
done
{
  echo "## Screenshots"
  echo
  echo "| Set | Result | Pictures |"
  echo "|---|---|---|"
  cat "$OUT/table.md"
  echo
  echo "The pictures are in the **screenshots** artifact."
} >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
rm -f "$OUT/table.md"
[ "$failed" -eq 0 ]

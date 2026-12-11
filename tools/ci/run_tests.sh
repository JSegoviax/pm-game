#!/usr/bin/env bash
# Runs every tests/test_*.gd script test with Godot and writes a summary.
# Usage: tools/ci/run_tests.sh [log folder]   (GODOT=path/to/godot to pick the binary)
# test_recorder runs with a screen (its "flag screenshot saved" check needs one); the rest run headless.
# Exits 1 if a test fails that isn't listed in tests/known_failures.txt.
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
LOGS="${1:-ci-logs}"
mkdir -p "$LOGS"
SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"
NEEDS_SCREEN=" test_recorder.gd "
known() { grep -v '^#' tests/known_failures.txt 2>/dev/null | awk '{print $1}' | grep -qx "$1"; }

unexpected=0
rows=""
for t in tests/test_*.gd; do
  name="$(basename "$t")"
  if [[ "$NEEDS_SCREEN" == *" $name "* ]]; then
    args=(--path . --rendering-driver opengl3 -s "$t")
  else
    args=(--headless --path . -s "$t")
  fi
  start=$(date +%s)
  timeout 1500 "$GODOT" "${args[@]}" > "$LOGS/${name%.gd}.log" 2>&1
  code=$?
  secs=$(( $(date +%s) - start ))
  fails=$(grep -c '^FAIL ' "$LOGS/${name%.gd}.log" || true)
  if [ "$code" -eq 0 ]; then
    if known "$name"; then status="passes now (take it off known_failures.txt)"; else status="pass"; fi
  elif known "$name"; then
    status="known failure"
  else
    status="FAILED"
    unexpected=$((unexpected + 1))
  fi
  [ "$code" -eq 124 ] && status="$status (timed out)"
  echo "$status  $name  (exit $code, $fails FAIL lines, ${secs}s)"
  if [ "$code" -ne 0 ]; then grep '^FAIL ' "$LOGS/${name%.gd}.log" | head -20 | sed 's/^/    /'; fi
  rows+="| $name | $status | $fails | ${secs}s |"$'\n'
done

{
  echo "## Script tests"
  echo
  echo "| Test | Result | FAIL lines | Time |"
  echo "|---|---|---|---|"
  printf '%s' "$rows"
  echo
  echo "Full logs are in the **test-logs** artifact."
} >> "$SUMMARY"

if [ "$unexpected" -gt 0 ]; then
  echo "$unexpected test(s) failed that aren't known failures."
  exit 1
fi

#!/usr/bin/env bash
# Runs every tests/test_*.gd script test with Godot and writes a summary.
# Usage: tools/ci/run_tests.sh [log folder]   (GODOT=path/to/godot to pick the binary)
# test_recorder, test_speed and test_debug_shot run with a screen (a saved screenshot and the draw-call budget need one); the rest run headless.
# PART=1/2 runs every second test from the first, PART=2/2 the others, so two machines can share them.
# Exits 1 if a test fails that isn't listed in tests/known_failures.txt.
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
LOGS="${1:-ci-logs}"
mkdir -p "$LOGS"
SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"
NEEDS_SCREEN=" test_recorder.gd test_speed.gd test_debug_shot.gd "
# known_checks FILE: the checks of FILE listed in tests/known_failures.txt, one per line
known_checks() { grep -v '^#' tests/known_failures.txt 2>/dev/null | awk -F ' [|] ' -v f="$1" '$1 == f {print $2}'; }

PART="${PART:-1/1}"
unexpected=0
rows=""
n=0
for t in tests/test_*.gd; do
  n=$((n + 1))
  [ $(( (n - 1) % ${PART#*/} + 1 )) -eq "${PART%/*}" ] || continue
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
  listed="$(known_checks "$name")"
  failing="$(grep '^FAIL ' "$LOGS/${name%.gd}.log" | sed 's/^FAIL //' || true)"
  # FAIL lines not on the known list
  new_fails="$(printf '%s\n' "$failing" | grep -v '^$' | grep -vxF -f <(printf '%s\n' "$listed" | grep -v '^$') 2>/dev/null || true)"
  [ -z "$listed" ] && new_fails="$failing"
  if [ "$code" -eq 0 ]; then
    if [ -n "$listed" ]; then status="pass (a known failure passed this run; take its line off once it passes every run)"; else status="pass"; fi
  elif [ "$code" -ne 124 ] && [ "$fails" -gt 0 ] && [ -z "$new_fails" ]; then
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
  echo "## Script tests, part $PART"
  echo
  echo "| Test | Result | FAIL lines | Time |"
  echo "|---|---|---|---|"
  printf '%s' "$rows"
  echo
  echo "Full logs are in the **test-logs** artifacts."
} >> "$SUMMARY"

if [ "$unexpected" -gt 0 ]; then
  echo "$unexpected test(s) failed that aren't known failures."
  exit 1
fi

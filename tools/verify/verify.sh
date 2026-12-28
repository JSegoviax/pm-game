#!/usr/bin/env bash
# The verify step: plays, films and speed-tests a P.M. build before it goes to Jaime.
# What passes, what fails and what it can't show: .claude/skills/verify/SKILL.md
#
# Usage: tools/verify/verify.sh [build] [previous build]
#   build           a Deck zip or a PM.pck. Left out, this checkout is packed and tested.
#   previous build  what to compare the speed with. Left out, the newest other Deck zip.
# Settings: GODOT (the 4.7.2 binary), SEED (the filmed night), OUT (where results go),
#           DECK_BUILDS (the folder of Deck zips), PARTS ("play film speed": what to run)
#
# About 20 minutes on 4 cores. Prints a short summary; the logs are in OUT. Exits 1 on a fail.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HERE="$ROOT/tools/verify"
GODOT="${GODOT:-godot}"
SEED="${SEED:-20261211}"
PARTS="${PARTS:-play film speed}"
DECK_BUILDS="${DECK_BUILDS:-/mnt/project-files/pm-steam-deck}"
WORK="$(mktemp -d)"            # homes of their own, so no run touches another's saves, or yours
trap 'rm -rf "$WORK"' EXIT
bad=0
say() { echo "$@" | tee -a "$OUT/summary.txt"; }
fail() { say "FAIL  $*"; bad=1; }

[ "$("$GODOT" --version 2>/dev/null | cut -d. -f1-3)" = "4.7.2" ] || { echo "Needs Godot 4.7.2 (AGENTS.md says where from)"; exit 2; }

# unpack BUILD NAME: puts the build's PM.pck at $WORK/NAME.pck
unpack() {
  case "$1" in
    *.zip) unzip -p "$1" "*PM.pck" > "$WORK/$2.pck" ;;
    *) cp "$1" "$WORK/$2.pck" ;;
  esac
  [ -s "$WORK/$2.pck" ] || { echo "No PM.pck in $1"; exit 2; }
}

BUILD="${1:-}"
if [ -n "$BUILD" ]; then
  LABEL="$(basename "${BUILD%.*}")"
  unpack "$BUILD" new
else
  VERSION="$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$ROOT/project.godot")"
  LABEL="v$VERSION-$(git -C "$ROOT" rev-parse --short HEAD)$(git -C "$ROOT" diff --quiet HEAD || echo -changed)"
  [ -d "$ROOT/.godot/imported" ] || "$GODOT" --headless --path "$ROOT" --import > "$WORK/import.log" 2>&1
  "$GODOT" --headless --path "$ROOT" --export-pack "Linux" "$WORK/new.pck" > "$WORK/pack.log" 2>&1
  [ -s "$WORK/new.pck" ] || { echo "The game didn't pack:"; tail -20 "$WORK/pack.log"; exit 1; }
fi
BEFORE="${2:-}"
if [ -z "$BEFORE" ]; then
  BEFORE="$(ls "$DECK_BUILDS"/PM-v*-SteamDeck.zip 2>/dev/null | grep -vxF "$BUILD" | sort -V | tail -1)"
fi

if [ -z "${OUT:-}" ]; then
  if [ -d /mnt/project-files ]; then OUT="/mnt/project-files/pm-verify/$LABEL"; else OUT="$ROOT/build/verify/$LABEL"; fi
fi
mkdir -p "$OUT"
: > "$OUT/summary.txt"
say "P.M. $LABEL, compared with $(basename "${BEFORE:-nothing}")"

# run NAME PCK SECONDS SCREEN ARGS...: one Godot run with a home and a log of its own
run() {
  local name="$1" pck="$2" secs="$3" screen="$4"; shift 4
  mkdir -p "$WORK/$name"
  local how=("$GODOT" --headless)
  [ "$screen" = none ] || how=(xvfb-run -a -s "-screen 0 ${screen}x24" "$GODOT" --rendering-driver opengl3 --resolution "$screen")
  (cd "$WORK/$name" && HOME="$WORK/$name" XDG_DATA_HOME="$WORK/$name/data" XDG_CONFIG_HOME="$WORK/$name/config" XDG_CACHE_HOME="$WORK/$name/cache" \
    timeout "$secs" "${how[@]}" --main-pack "$pck" --audio-driver Dummy "$@") > "$OUT/$name.log" 2>&1
}

# report NAME WHAT: a play-through's result, from its log
report() {
  local log="$OUT/$1.log" line
  line="$(grep '^PLAY PASS\|^PLAY FAIL' "$log" | tail -1)"
  local errors; errors="$(grep -c '^SCRIPT ERROR\|^USER SCRIPT ERROR\|handle_crash' "$log")"
  case "$line" in
    "PLAY PASS"*) say "PASS  $2: $(grep '^PLAY TALLY' "$log" | cut -c12-)" ;;
    "PLAY FAIL"*) fail "$2: ${line#PLAY FAIL: }" ;;
    *) fail "$2: it crashed or ran out of time after \"$(grep '^PLAY' "$log" | tail -1 | cut -c6-)\"" ;;
  esac
  if [ "$errors" -gt 0 ]; then
    fail "$2: $errors script errors, the first: $(grep -m1 -A1 'SCRIPT ERROR\|handle_crash' "$log" | tr '\n' ' ')"
  fi
}

# --- start to finish: four nights without pictures, and the Inverted Compound to its ending, side by side
# (the fourth reporter's night has what only later reporters get)
if [[ " $PARTS " == *" play "* ]]; then
  run night-2 "$WORK/new.pck" 500 none --fixed-fps 20 -s "$ROOT/tests/verify_play.gd" -- --seed $((SEED + 100)) --out "$OUT/night-2.json" &
  run night-3 "$WORK/new.pck" 500 none --fixed-fps 20 -s "$ROOT/tests/verify_play.gd" -- --seed $((SEED + 200)) --out "$OUT/night-3.json" &
  run night-lost "$WORK/new.pck" 500 none --fixed-fps 20 -s "$ROOT/tests/verify_play.gd" -- --seed $((SEED + 300)) --lose-first --out "$OUT/night-lost.json" &
  run night-fourth "$WORK/new.pck" 500 none --fixed-fps 20 -s "$ROOT/tests/verify_play.gd" -- --seed $((SEED + 400)) --lose 3 --out "$OUT/night-fourth.json" &
  run inverted-2 "$WORK/new.pck" 700 none --fixed-fps 20 -s "$ROOT/tests/verify_inverted.gd" -- --seed $((SEED + 1)) --out "$OUT/inverted-2.json" &
  wait
  report night-2 "Title to credits, second night"
  report night-3 "Title to credits, third night"
  report night-lost "Title to credits after losing the first reporter"
  report night-fourth "Title to credits as the fourth reporter"
  report inverted-2 "The Inverted Compound to its credits"
fi

# --- and the same, filmed at the Steam Deck's own size
if [[ " $PARTS " == *" film "* ]]; then
  # Godot films at the project's base size; an override beside the pack makes that the Deck's
  mkdir -p "$WORK/pack" && ln -sf "$WORK/new.pck" "$WORK/pack/PM.pck"
  printf '[display]\nwindow/size/viewport_width=426\nwindow/size/viewport_height=266\n' > "$WORK/pack/override.cfg"
  run film "$WORK/pack/PM.pck" 1500 426x266 --fixed-fps 15 --write-movie "$WORK/film.avi" -s "$ROOT/tests/verify_play.gd" -- --seed "$SEED" --out "$OUT/film.json" &
  run bell "$WORK/pack/PM.pck" 1500 426x266 --fixed-fps 15 --write-movie "$WORK/bell.avi" -s "$ROOT/tests/verify_play.gd" -- --seed $((SEED + 500)) --ending morning --out "$OUT/bell.json" &
  run inverted "$WORK/pack/PM.pck" 1500 426x266 --fixed-fps 15 --write-movie "$WORK/inverted.avi" -s "$ROOT/tests/verify_inverted.gd" -- --seed $((SEED + 2)) --out "$OUT/inverted.json" &
  wait
  report film "Title to credits, filmed"
  report bell "Title to credits by the bell, filmed"
  report inverted "The Inverted Compound to its credits, filmed"
  for f in film bell inverted; do
    mp4="$OUT/PM-$LABEL-$f.mp4"
    if [ -s "$WORK/$f.avi" ] && [ -s "$OUT/$f.json" ] && python3 "$HERE/cut_film.py" "$WORK/$f.avi" "$OUT/$f.json" "$mp4" > "$WORK/cut.log" 2>&1; then
      say "      $(tail -1 "$WORK/cut.log"): $mp4"
    else
      fail "no film came out ($f): $(tail -1 "$WORK/cut.log" 2>/dev/null)"
    fi
  done
fi

# --- speed, both builds at the same time on two cores each, so they share whatever else slows the machine
if [[ " $PARTS " == *" speed "* ]]; then
  if [ -z "$BEFORE" ]; then
    fail "no earlier Deck build to compare the speed with (give one as the second argument)"
  else
    unpack "$BEFORE" old
    half=$(( $(nproc) / 2 )); [ "$half" -ge 1 ] || half=1
    export LP_NUM_THREADS="$half"
    pin() { if command -v taskset > /dev/null && [ "$(nproc)" -ge 2 ]; then taskset -cp "$1" "$BASHPID" > /dev/null; fi; }
    (pin "0-$((half - 1))"; run speed-before "$WORK/old.pck" 1500 1280x800 -s "$ROOT/tests/bench_walk.gd") &
    (pin "$half-$((half * 2 - 1))"; run speed-now "$WORK/new.pck" 1500 1280x800 -s "$ROOT/tests/bench_walk.gd") &
    wait
    speed="$(python3 "$HERE/compare_speed.py" "$OUT/speed-before.log" "$OUT/speed-now.log")" || bad=1
    say "$speed"
  fi
fi

# What the game itself warned about while it was played, once each
warned="$(cat "$OUT"/night-*.log "$OUT"/film.log "$OUT"/bell.log "$OUT"/inverted*.log 2>/dev/null | grep '^WARNING: \|^ERROR: ' | grep -v 'V-Sync\|leaked at exit\|still in use at exit' | sort | uniq -c | sort -rn | head -8)"
[ -n "$warned" ] && say "The game's own warnings:" && say "$warned"

if [ "$bad" -eq 0 ]; then say "VERIFY PASS, except what only eyes can judge: now look through the film (SKILL.md, step 5)"; else say "VERIFY FAIL"; fi
exit "$bad"

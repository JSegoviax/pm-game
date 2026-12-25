#!/usr/bin/env python3
"""Compares two builds' speed tests (tests/bench_walk.gd), room by room.

    compare_speed.py before.log after.log

What a room draws is the same on every machine, so a rise there is real. Frame times come from a
software renderer sharing a busy machine, so only a clear rise counts, and only as a fail when
the whole compound or a room is well past the noise (two runs of one build differ by a few percent).
Exits 1 on a fail.
"""
import re
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BUDGET = int(re.search(r"DRAW_BUDGET := (\d+)", (ROOT / "tests/test_speed.gd").read_text()).group(1))
SLOWER_ALL = 1.10     # the typical room 10% slower
SLOWER_ROOM = 1.30    # one room 30% slower
MORE_DRAWN = 1.15     # one room drawing 15% more, and at least 10 calls: worth a look

LINE = re.compile(r"BENCH   (.+?)\s+([\d.]+) ms\s+worst\s+(\d+) ms\s+(\d+) draws\s+(\d+) objects\s+(\d+) tris\s+(\d+) lights \((\d+) with")


def rooms(path: str) -> dict:
    out = {}
    for line in open(path, errors="replace"):
        m = LINE.match(line)
        if m:
            out[m[1]] = {"ms": float(m[2]), "draws": int(m[4]), "tris": int(m[6]), "shadows": int(m[8])}
    return out


def main() -> int:
    a, b = rooms(sys.argv[1]), rooms(sys.argv[2])
    if len(a) < 40 or len(b) < 40:
        print(f"SPEED FAIL: the speed test didn't finish ({len(a)} rooms before, {len(b)} now)")
        return 1
    both = [r for r in b if r in a]
    fails, notes = [], []
    top = max(b, key=lambda r: b[r]["draws"])
    for r in b:
        if b[r]["draws"] > BUDGET:
            fails.append(f"{r} draws {b[r]['draws']} things, over the limit of {BUDGET}")
        if b[r]["shadows"] > 2:
            fails.append(f"{r} has {b[r]['shadows']} lights with shadows (2 at most)")
    ratio = {r: b[r]["ms"] / a[r]["ms"] for r in both}
    typical = statistics.median(ratio.values())
    if typical > SLOWER_ALL:
        fails.append(f"the typical room is {typical - 1:.0%} slower than before")
    for r in both:
        if ratio[r] / typical > SLOWER_ROOM or (ratio[r] > SLOWER_ROOM and typical > 1.0):
            fails.append(f"{r} is slower: {a[r]['ms']:.0f} to {b[r]['ms']:.0f} ms a frame")
        if b[r]["draws"] > a[r]["draws"] * MORE_DRAWN and b[r]["draws"] >= a[r]["draws"] + 10:
            notes.append(f"{r} draws more: {a[r]['draws']} to {b[r]['draws']}")
    changed = sum(1 for r in both if b[r]["draws"] != a[r]["draws"])
    new = sorted(set(b) - set(a))
    if new:
        notes.append("rooms with nothing to compare: " + ", ".join(new))
    print(f"SPEED {'FAIL' if fails else 'PASS'}: {len(both)} rooms compared, the typical room {typical - 1:+.1%} on time, "
        f"{changed} draw a different amount, most drawn {b[top]['draws']} of {BUDGET} ({top})")
    for f in fails:
        print("  fail: " + f)
    for n in notes:
        print("  look: " + n)
    return 1 if fails else 0


sys.exit(main())

#!/usr/bin/env python3
"""Cuts the verify step's film: the few seconds up to each thing the play-through did.

    cut_film.py film.avi play.json out.mp4

The whole recording is a night of five or six minutes; this keeps the moments, in order, each
with a caption: the time, the room and what happened.
"""
import json
import subprocess
import sys

BEFORE, AFTER = 4.0, 1.4   # seconds kept before and after each moment
SCALE = 3                  # the Steam Deck's own 3x


def main() -> None:
    film, play, out = sys.argv[1:4]
    rate = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries",
        "stream=r_frame_rate,nb_frames", "-of", "csv=p=0", film], text=True).strip().split(",")
    num, den = rate[0].split("/")
    fps = float(num) / float(den)
    length = int(rate[1]) / fps
    clips = []
    for s in json.load(open(play))["steps"]:
        at = s["frame"] / fps
        a, b = max(0.0, at - BEFORE), min(length, at + AFTER)
        what = "%d:%02d  %s%s" % (s["t"] // 60, s["t"] % 60, s["room"] + ": " if s["room"] else "", s["what"])
        if clips and a < clips[-1][1]:
            a = clips[-1][1]   # moments close together run on, with no second of film shown twice
        if b - a > 0.3:
            clips.append([a, b, what])
    graph, joined = [], ""
    for i, (a, b, what) in enumerate(clips):
        text = what.replace("\\", "").replace("'", "\u2019").replace("%", " percent").replace(":", "\\:")
        graph.append(f"[0:v]trim={a:.3f}:{b:.3f},setpts=PTS-STARTPTS,scale=iw*{SCALE}:ih*{SCALE}:flags=neighbor,"
            f"drawtext=text='{text}':expansion=none:x=12:y=10:fontsize=26:fontcolor=white:box=1:boxcolor=black@0.6:boxborderw=7[v{i}]")
        joined += f"[v{i}]"
    graph.append(f"{joined}concat=n={len(clips)}:v=1,pad=ceil(iw/2)*2:ceil(ih/2)*2,format=yuv420p[v]")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", film, "-filter_complex", ";".join(graph), "-map", "[v]", "-an",
        "-c:v", "libx264", "-crf", "23", "-preset", "veryfast", "-movflags", "+faststart", out], check=True)
    print("FILM %d moments, %d s" % (len(clips), sum(b - a for a, b, _ in clips)))


main()

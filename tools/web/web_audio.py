"""Adds the sound helper (pm_audio.js) to an exported index.html, with copies of Godot's two audio
worklet scripts written into the page (see pm_audio.js and build_web.sh)."""
import json
import os
import sys

path = sys.argv[1]
folder = os.path.dirname(os.path.abspath(path))
here = os.path.dirname(os.path.abspath(__file__))
html = open(path, encoding="utf-8").read()
anchor = '<script src="index.js"></script>'
assert anchor in html, "index.js script tag not found"
copies = {}
for name in ("audio.worklet.js", "audio.position.worklet.js"):
    f = os.path.join(folder, "index." + name)
    assert os.path.exists(f), "missing " + f
    copies[name] = open(f, encoding="utf-8").read()
# "audio.worklet.js" is also the end of "audio.position.worklet.js": match the longer name first.
ordered = dict(sorted(copies.items(), key=lambda kv: -len(kv[0])))
data = json.dumps(ordered).replace("</", "<\\/")
helper = open(os.path.join(here, "pm_audio.js"), encoding="utf-8").read()
block = "<script>\nwindow.__pmWorklets = " + data + ";\n" + helper + "</script>\n\t\t"
html = html.replace(anchor, block + anchor, 1)
open(path, "w", encoding="utf-8").write(html)
print("added the sound helper to", path)

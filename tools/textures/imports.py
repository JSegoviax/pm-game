"""Writes the Godot import settings beside every picture in data/tex and data/close.

Lossless (nearest filtering shows every compression mark), with mipmaps (so a far floor doesn't
crawl), and with Godot's "detect 3D" off, which would otherwise switch them to compressed the
first time the editor opened. The close-ups (data/close) are only ever shown flat, so they have no
mipmaps. Godot fills in the rest of the file when it imports.
"""
import sys
from pathlib import Path

DATA = Path(__file__).resolve().parents[2] / "data"
STUB = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://data/%s"

[params]

compress/mode=0
compress/normal_map=2
mipmaps/generate=%s
mipmaps/limit=-1
roughness/mode=1
process/fix_alpha_border=true
detect_3d/compress_to=0
"""


def write():
    for folder, mipmaps in (("tex", "true"), ("close", "false")):
        for png in sorted((DATA / folder).glob("*.png")):
            imp = png.with_name(png.name + ".import")
            if not imp.exists():
                imp.write_text(STUB % (folder + "/" + png.name, mipmaps))


if __name__ == "__main__":
    write()

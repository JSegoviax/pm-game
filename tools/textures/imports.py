"""Writes the Godot import settings beside every picture in data/tex.

Lossless (nearest filtering shows every compression mark), with mipmaps (so a far floor doesn't
crawl), and with Godot's "detect 3D" off, which would otherwise switch them to compressed the
first time the editor opened. Godot fills in the rest of the file when it imports.
"""
import sys
from pathlib import Path

TEX = Path(__file__).resolve().parents[2] / "data" / "tex"
STUB = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://data/tex/%s"

[params]

compress/mode=0
compress/normal_map=2
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=1
process/fix_alpha_border=true
detect_3d/compress_to=0
"""


def write():
    for png in sorted(TEX.glob("*.png")):
        imp = png.with_name(png.name + ".import")
        if not imp.exists():
            imp.write_text(STUB % png.name)


if __name__ == "__main__":
    write()

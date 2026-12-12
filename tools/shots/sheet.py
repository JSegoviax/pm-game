"""Contact sheet for the shot tool: every fifth frame (one a second), five across, with times."""
import sys, glob
from PIL import Image, ImageDraw
frames, out = sys.argv[1], sys.argv[2]
files = sorted(glob.glob(frames + "/*.png"))[::5]
if not files:
    sys.exit(1)
w, h, cols = 320, 240, 5
rows = (len(files) + cols - 1) // cols
sheet = Image.new("RGB", (cols * (w + 4), rows * (h + 4)), (17, 17, 17))
for i, f in enumerate(files):
    im = Image.open(f).convert("RGB").resize((w, h), Image.NEAREST)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 26, 11), fill=(0, 0, 0))
    d.text((2, 0), "%ds" % i, fill=(230, 200, 120))
    sheet.paste(im, ((i % cols) * (w + 4) + 2, (i // cols) * (h + 4) + 2))
sheet.save(out)

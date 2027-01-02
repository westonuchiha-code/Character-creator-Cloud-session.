# Usage: python3 strip.py <thing.gif> <out.png> [every=6]
# A contact sheet of every Nth frame of a GIF, to look at its moves.
import sys
from PIL import Image, ImageSequence
src, out = sys.argv[1], sys.argv[2]
every = int(sys.argv[3]) if len(sys.argv) > 3 else 6
im = Image.open(src)
frames = [f.convert('RGB') for f in ImageSequence.Iterator(im)]
pick = frames[::every]
cols = 6
w, h = pick[0].size
s = 0.6
tw, th = int(w * s), int(h * s)
rows = (len(pick) + cols - 1) // cols
sheet = Image.new('RGB', (cols * tw, rows * th))
for i, f in enumerate(pick):
    sheet.paste(f.resize((tw, th)), ((i % cols) * tw, (i // cols) * th))
sheet.save(out)
print(len(frames), 'frames ->', out)

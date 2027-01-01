import sys, os
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
os.makedirs(dst, exist_ok=True)
for name in sys.argv[3:]:
    im = Image.open(os.path.join(src, name)).convert('RGB')
    w = 1200
    while True:
        k = w / im.width
        small = im.resize((w, max(1, round(im.height * k))), Image.LANCZOS) if k < 1 else im
        for colours in (160, 96, 64):
            q = small.quantize(colors=colours, method=Image.MEDIANCUT, dither=Image.NONE)
            out = os.path.join(dst, name)
            q.save(out, optimize=True)
            if os.path.getsize(out) < 400_000:
                break
        if os.path.getsize(out) < 400_000:
            break
        w = int(w * 0.85)
    print(name, small.size, colours, os.path.getsize(out))

"""Checks a font_kit .ttf with fontTools (and Pillow/FreeType if present).

  pip install fonttools pillow
  python3 tool/verify_ttf.py review/Dialog.ttf
"""
import sys
from fontTools.ttLib import TTFont

path = sys.argv[1]
f = TTFont(path)
cmap = f.getBestCmap()
glyf = f["glyf"]
assert f["head"].unitsPerEm == f["hhea"].ascent - f["hhea"].descent
assert len(f.getGlyphOrder()) == f["maxp"].numGlyphs
for c in "Aaé" + "あいうえおかきくけこ" + "がぱヴ" + "ァッ" + "、。「」『』・～！？ー":
    assert ord(c) in cmap, c
for cp, name in cmap.items():
    g = glyf[name]
    assert g.numberOfContours >= 0, name
    if g.numberOfContours:
        assert g.xMax > g.xMin and g.yMax > g.yMin
print("glyphs:", len(cmap), "unitsPerEm:", f["head"].unitsPerEm)
print("names:", f["name"].getDebugName(1), "/", f["name"].getDebugName(4))
# Save and reload: fontTools rebuilds every table, so this catches bad data.
import io
buf = io.BytesIO()
f.save(buf)
TTFont(io.BytesIO(buf.getvalue()))
try:
    from PIL import Image, ImageDraw, ImageFont
    em = f["head"].unitsPerEm // 128  # cell height
    font = ImageFont.truetype(path, em * 3)
    im = Image.new("L", (520, 60), 0)
    ImageDraw.Draw(im).text((4, 4), "Hello, Wörld! ようこそ ゲーム", font=font, fill=255, fontmode="1")
    ink = sum(1 for p in im.getdata() if p)
    assert ink > 400, ink
    print("FreeType drew", ink, "dots")
except ImportError:
    print("Pillow not installed: skipped the FreeType check")
print("OK")

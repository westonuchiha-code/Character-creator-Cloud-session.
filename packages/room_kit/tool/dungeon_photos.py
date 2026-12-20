"""Dungeon photo tiles: the owner's own photo textures -> room_kit grain
for caves, ruins, sewers and factories (walls, floors, ceilings).

  python tool/dungeon_photos.py /path/to/photo-game/assets/textures

Reads rock, dirt, stone-block, brick, tile, concrete, rust and tread-plate
photos from the Photo World repo's textures (a read-only clone: nothing of
it is copied here but these small tiles) and writes
lib/src/dungeon_photos.g.dart: each tile as its grey grain only (levelled
to an even contrast, 128 its middle), one byte a texel, base64. The
finish's colour tints it in dungeon_finishes.dart, as the other photo
tiles are (nature_photos.dart).

Each photo is taken whole (a square crop of it), shrunk by averaging to
64 texels: 2 m of wall or floor.
"""
import base64
import math
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.dirname(HERE)
OUT = os.path.join(PKG, 'lib', 'src', 'dungeon_photos.g.dart')

# name: (photo, left, top, size (0: the whole short side), contrast[,
# flatten]). A flattened tile has its broad light and shade taken out
# (a wide blur of itself, wrapping round, subtracted) and its edges
# blended away, and it is laid over itself turned a quarter: a photo
# lit across in a band, one whose edges do not meet, or one whose grain
# runs one way would otherwise stripe a floor where it repeats.
TILES = {
    # Cave: broken rock walls, packed dirt, loose scree.
    'caveRock': ('fr_rock.png', 0, 0, 0, 26),
    'caveDirt': ('tx_dirt.png', 0, 0, 0, 20),
    'caveScree': ('b83_crushedrock.png', 0, 0, 0, 24),
    # Ruin: dressed blocks, coursed stone, flagstones, moss.
    'ruinBlocks': ('g132_stoneblocks.png', 0, 0, 0, 20),
    'ruinCourses': ('pk_stone.png', 0, 0, 0, 22),
    'ruinFlags': ('ot_stone.png', 0, 0, 0, 20),
    'ruinMoss': ('tr_moss.png', 0, 0, 0, 22, True),
    # Sewer: sooty brick, glazed tile, stained concrete.
    'sewerBrick': ('pk_BrickSooty_BaseColor.png', 0, 0, 0, 20),
    'sewerTile': ('subway_tile.png', 0, 0, 0, 14),
    'sewerGrime': ('g137_concrete_stained.png', 0, 0, 0, 16),
    # Old glazed tile under soot and run-off: the tile's joints with the
    # stained concrete's streaks laid over them.
    'sewerTileGrimy': ('subway_tile.png', 0, 0, 0, 18, False,
                       'g137_concrete_stained.png'),
    # Still, murky water (a sewer's channel and pools): the lake photo's
    # ripples, kept low.
    'sewerWater': ('cn_water.png', 0, 0, 0, 10),
    # Factory: rusted wall sheet, dock concrete, cracked slab, tread plate.
    'factoryRust': ('g147_rust_wall.png', 0, 0, 0, 18),
    'factoryConcrete': ('g145_concrete_dock.png', 0, 0, 0, 12),
    'factoryCracked': ('concrete_cracked.png', 0, 0, 576, 14),
    'treadPlate': ('b82_tread_maroon.png', 0, 0, 0, 22),
    # The dungeon dressing's own materials (object textures): plain
    # cardboard (a corner with no printing), plywood, chipped paint on
    # metal, painted steel with rust runs, scratched steel.
    'propCardboard': ('cardboard.png', 300, 118, 56, 14),
    'propWood': ('ab_wood.png', 0, 0, 0, 18),
    'propChipPaint': ('ab_chip_metal.png', 0, 0, 0, 16),
    'propPaint': ('g132_rustpaint.png', 0, 0, 0, 14),
    'propSteel': ('g132_metal_scratched.png', 0, 0, 0, 18),
}


def flattened(grey, n, r):
    """[grey] (n x n) less its wrap-round box blur of radius [r]."""
    def blur_rows(g):
        out = [0.0] * (n * n)
        for y in range(n):
            for x in range(n):
                out[y * n + x] = sum(
                    g[y * n + (x + d) % n] for d in range(-r, r + 1)
                ) / (2 * r + 1)
        return out

    def transpose(g):
        return [g[x * n + y] for y in range(n) for x in range(n)]

    b = transpose(blur_rows(transpose(blur_rows(grey))))
    return [v - w for v, w in zip(grey, b)]


def seamless(grey, n):
    """[grey] (n x n) blended with itself moved half a tile each way,
    the moved copy taking over towards the edges: the photo's own edges
    never meet, so no seam lines up into a stripe."""
    h = n // 2
    out = []
    for y in range(n):
        for x in range(n):
            # (1 in the middle, 0 at the edges.)
            wx = 1 - abs(x + 0.5 - n / 2) / (n / 2)
            wy = 1 - abs(y + 0.5 - n / 2) / (n / 2)
            w = min(wx, wy)
            a = grey[y * n + x]
            b = grey[((y + h) % n) * n + (x + h) % n]
            out.append(a * w + b * (1 - w))
    return out


def grey_of(path, left, top, size, n):
    im = Image.open(path).convert('RGB')
    if size == 0:
        size = min(im.size)
    im = im.crop((left, top, left + size, top + size))
    im = im.resize((n, n), Image.Resampling.BOX)
    raw = im.tobytes()
    return [raw[i] * 0.3 + raw[i + 1] * 0.59 + raw[i + 2] * 0.11
            for i in range(0, len(raw), 3)]


# [over]: a second photo whose grain is laid over the first, as strong
# (both levelled first): grime over a tile.
def tile(path, left, top, size, n, contrast, flatten=False, over=None):
    grey = grey_of(path, left, top, size, n)
    if over:
        def level(g):
            m = sum(g) / len(g)
            sd = math.sqrt(sum((v - m) ** 2 for v in g) / len(g)) or 1
            return [(v - m) / sd for v in g]
        a = level(grey)
        b = level(grey_of(os.path.join(os.path.dirname(path), over),
                          0, 0, 0, n))
        grey = [x * 0.55 + y * 0.8 for x, y in zip(a, b)]
    if flatten:
        grey = seamless(flattened(grey, n, 10), n)
        # (And laid over itself turned a quarter: a grain that runs one
        # way in the photo would line up across a floor.)
        turned = [grey[(n - 1 - x) * n + y] for y in range(n) for x in range(n)]
        grey = [a + b for a, b in zip(grey, turned)]
    mean = sum(grey) / len(grey)
    sd = math.sqrt(sum((v - mean) ** 2 for v in grey) / len(grey))
    k = contrast / sd if sd > 1e-6 else 0
    return bytes(max(0, min(255, round(128 + (v - mean) * k))) for v in grey)


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else '.'
    lines = [
        '// GENERATED by tool/dungeon_photos.py from the owner\'s own photo',
        '// textures. Do not edit by hand.',
        '//',
        '// Per tile: its size (square) and its grey grain (base64, one byte',
        '// a texel, 128 its middle).',
        'part of \'dungeon_finishes.dart\';',
        '',
        'const _tiles = <String, (int, String)>{',
    ]
    for name, (f, x, y, size, c, *flat) in TILES.items():
        data = tile(os.path.join(src, f), x, y, size, 64, c, *flat)
        lines.append("  '%s': (64, '%s')," % (
            name, base64.b64encode(data).decode()))
        print(name)
    lines.append('};')
    with open(OUT, 'w') as fh:
        fh.write('\n'.join(lines) + '\n')


main()

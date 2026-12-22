"""Outdoor photo tiles: the owner's own photo textures -> room_kit grain
(plants, rock, ground, the streets' asphalt, concrete and kerbs, and
buildings' walls, roofs, shutters and glass).

  python tool/nature_photos.py /path/to/photo-game/assets/textures

Reads leaf, needle, bark, rock and ground photos from the Photo World
repo's textures (a read-only clone: nothing of it is copied here but these
small tiles) and writes lib/src/nature_photos.g.dart: each tile as its grey
grain only (levelled to an even contrast, 128 its middle), one byte a
texel, base64. The part's or the ground's colour tints it in
nature_photos.dart, as the other photo tiles are (photo_tiles.dart).

Each photo is taken whole (the textures repeat), shrunk by averaging to
the tile's size: one texel is one PS1 texel (32 a metre on plants and
ground).
"""
import base64
import math
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.dirname(HERE)
OUT = os.path.join(PKG, 'lib', 'src', 'nature_photos.g.dart')

# name: (photo, left, top, size (0: the whole short side), tile, contrast)
TILES = {
    # Broad leaves, lit and shaded, overlapping.
    'leaf': ('g131_pearleaves.png', 0, 0, 0, 32, 30),
    # Pine needles in tufts.
    'needle': ('g131_pine.png', 0, 0, 0, 32, 30),
    # A shrub's small scaly leaves.
    'shrub': ('g131_juniper.png', 0, 0, 0, 32, 28),
    # Furrowed bark.
    'bark': ('bark_oak.png', 0, 0, 512, 32, 30),
    # A pale pitted stone.
    'rock': ('g131_sandstone.png', 0, 0, 0, 32, 18),
    # Ground (64 texels: 2 m).
    'grass': ('g141_dry_grass.png', 0, 0, 0, 64, 22),
    'earth': ('tr_leaf.png', 0, 0, 0, 64, 20),
    'litter': ('leaf_litter.png', 0, 0, 0, 64, 22),
    'gravel': ('g131_gravel.png', 0, 0, 0, 64, 24),
    # Shore: rounded river stones (water.dart's shore).
    'pebbles': ('river_rock.png', 0, 0, 0, 64, 26),
    # Water: wind ripples on a lake (terrain_build.dart's water surface).
    'water': ('cn_water.png', 0, 0, 0, 64, 14),
    # Pavement slabs (32 texels: a metre-square slab, laid 2 x 2).
    'slab': ('sidewalk.png', 0, 0, 0, 32, 12),
    # Streets: fine asphalt, pavement concrete, a kerbstone's face.
    'asphalt': ('g131_asphalt.png', 0, 0, 0, 64, 16),
    'concrete': ('wt_sidewalk.png', 0, 0, 0, 64, 10),
    'kerb': ('g131_concrete.png', 0, 0, 0, 32, 14),
}

# Buildings' walls and roofs (step 9): whole seamless textures, a strip
# stacked [rows] times down to make it about square first.
# name: (photo, crop box (left, top, right, bottom) or None, rows, tile,
# contrast)
WALLS = {
    # Brick courses with mortar (two stacked: about 2.8 m square).
    'brick': ('cy_brick.png', None, 2, 128, 22),
    # Render / plaster: a fine, even grain with soft wear.
    'stucco': ('sg_plaster.png', None, 1, 64, 10),
    # Lapped boards (siding).
    'siding': ('g145_siding_cedar.png', None, 1, 64, 20),
    # Board-marked concrete.
    'cast': ('g147_concrete_board.png', None, 1, 64, 14),
    # Glazed wall tiles.
    'tiles': ('em_tile.png', None, 1, 64, 18),
    # A rolling shutter's slats (above the slot).
    'shutter': ('g147_shutter.png', (0, 0, 512, 170), 3, 32, 24),
    # Corrugated roof sheet.
    'sheet': ('g141_rust_roof.png', None, 1, 64, 20),
    # Roof shingles (the strip stacked).
    'shingle': ('shr_roof.png', None, 6, 64, 20),
    # Window glass: what it reflects.
    'glass': ('op_window.png', None, 2, 64, 16),
    # Timber boards (a deck's; cladding), three strips stacked.
    'boards': ('hs_deck.png', None, 3, 64, 20),
    # Thatch: a bed of reeds, stacked in courses.
    'thatch': ('pd_reeds.png', (0, 28, 512, 70), 12, 64, 22),
    # Sod (a grass roof).
    'sod': ('g141_dry_grass.png', None, 1, 64, 20),
}


def wall_tile(path, box, rows, n, contrast):
    im = Image.open(path).convert('RGB')
    if box:
        im = im.crop(box)
    if rows > 1:
        tall = Image.new('RGB', (im.width, im.height * rows))
        for k in range(rows):
            tall.paste(im, (0, im.height * k))
        im = tall
    im = im.resize((n, n), Image.Resampling.BOX)
    raw = im.tobytes()
    grey = [raw[i] * 0.3 + raw[i + 1] * 0.59 + raw[i + 2] * 0.11
            for i in range(0, len(raw), 3)]
    mean = sum(grey) / len(grey)
    sd = math.sqrt(sum((v - mean) ** 2 for v in grey) / len(grey))
    k = contrast / sd if sd > 1e-6 else 0
    return bytes(max(0, min(255, round(128 + (v - mean) * k))) for v in grey)


def tile(path, left, top, size, n, contrast):
    im = Image.open(path).convert('RGB')
    if size == 0:
        size = min(im.size)
    im = im.crop((left, top, left + size, top + size))
    im = im.resize((n, n), Image.Resampling.BOX)
    raw = im.tobytes()
    grey = [raw[i] * 0.3 + raw[i + 1] * 0.59 + raw[i + 2] * 0.11
            for i in range(0, len(raw), 3)]
    mean = sum(grey) / len(grey)
    sd = math.sqrt(sum((v - mean) ** 2 for v in grey) / len(grey))
    k = contrast / sd if sd > 1e-6 else 0
    return bytes(max(0, min(255, round(128 + (v - mean) * k))) for v in grey)


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else '.'
    lines = [
        '// GENERATED by tool/nature_photos.py from the owner\'s own photo',
        '// textures. Do not edit by hand.',
        '//',
        '// Per tile: its size (square) and its grey grain (base64, one byte',
        '// a texel, 128 its middle).',
        'part of \'nature_photos.dart\';',
        '',
        'const _tiles = <String, (int, String)>{',
    ]
    for name, (f, x, y, size, n, c) in TILES.items():
        data = tile(os.path.join(src, f), x, y, size, n, c)
        lines.append("  '%s': (%d, '%s')," % (
            name, n, base64.b64encode(data).decode()))
        print(name, n)
    for name, (f, box, rows, n, c) in WALLS.items():
        data = wall_tile(os.path.join(src, f), box, rows, n, c)
        lines.append("  '%s': (%d, '%s')," % (
            name, n, base64.b64encode(data).decode()))
        print(name, n)
    lines.append('};')
    with open(OUT, 'w') as fh:
        fh.write('\n'.join(lines) + '\n')


main()

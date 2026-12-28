/// The floor, wall and ceiling finishes: small painted textures (32×32,
/// pixel art: calm bases, few details) that tile across the room.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'dungeon_finishes.dart' show dungeonFinishes;
import 'pack_art.dart';
import 'photo_tiles.dart' show photoFinishes;
import 'skater_art.dart';
import 'snow_ground.dart' show snowFinishes;
import 'wasteland_ground.dart' show wastelandFinishes;

/// Where a finish can go.
enum FinishUse { floor, walls, ceiling }

/// A finish: its id, name, where it goes, its main colour (for menus and
/// untextured views) and how many metres one texture covers.
class RoomFinish {
  const RoomFinish(
    this.id,
    this.label,
    this.uses,
    this.colour,
    this._paint, {
    this.metres = 1,
    this.size = roomTextureSize,
    this.source,
    this.bends = false,
  });
  final String id, label;

  /// Whether ground in this finish may bend to follow curved ground
  /// (natural ground: grass, earth, sand, loose gravel). Man-made ground
  /// (paving, asphalt, concrete, slabs, a kerb) may not: it is laid flat
  /// or on one straight slope, and the ground round it is graded to meet
  /// it (grade.dart). A new finish says which it is; unsaid, it stays
  /// flat.
  final bool bends;
  final Set<FinishUse> uses;
  final int colour;
  final double metres;
  final void Function(_Px p) _paint;

  /// Texels across (and down) its texture.
  final int size;

  /// This finish with its texture [size] texels across (its picture made
  /// elsewhere: the realistic look's).
  RoomFinish sized(int size) => RoomFinish(
    id,
    label,
    uses,
    colour,
    _paint,
    metres: metres,
    size: size,
    bends: bends,
  );

  /// Ready-made texels ([size] square), instead of painting them.
  final Uint32List Function()? source;

  /// The texture, [size] square, ARGB (opaque).
  Uint32List pixels() {
    if (source case final s?) return s();
    final p = _Px(size, colour, id.hashCode);
    _paint(p);
    return p.px;
  }
}

/// Texture size of the painted finishes (the pack's tiles: [RoomFinish.size]).
const roomTextureSize = 32;

class _Px {
  _Px(this.n, int base, int seed) : rnd = math.Random(seed) {
    px.fillRange(0, px.length, base);
  }
  final int n;
  final math.Random rnd;
  late final px = Uint32List(n * n);

  void set(int x, int y, int c) => px[(y % n) * n + (x % n)] = c;
  int get(int x, int y) => px[(y % n) * n + (x % n)];

  void rect(int x, int y, int w, int h, int c) {
    for (var j = y; j < y + h; j++) {
      for (var i = x; i < x + w; i++) {
        set(i, j, c);
      }
    }
  }

  /// A few [c] specks.
  void specks(int count, int c) {
    for (var k = 0; k < count; k++) {
      set(rnd.nextInt(n), rnd.nextInt(n), c);
    }
  }
}

/// [c] lighter (k > 1) or darker.
int shade(int c, double k) {
  int ch(int v) => (v * k).round().clamp(0, 255);
  return 0xFF000000 |
      ch(c >> 16 & 0xFF) << 16 |
      ch(c >> 8 & 0xFF) << 8 |
      ch(c & 0xFF);
}

void Function(_Px) _planks(int base) => (p) {
  // Boards 8 px wide running along v, ends staggered.
  for (var b = 0; b < 4; b++) {
    final c = shade(base, 0.92 + (b * 37 % 5) * 0.04);
    p.rect(b * 8, 0, 8, 32, c);
    p.rect(b * 8, 0, 1, 32, shade(base, 0.7));
    final end = (b * 13 + 5) % 32;
    p.rect(b * 8, end, 8, 1, shade(base, 0.72));
    for (var k = 0; k < 3; k++) {
      final y = p.rnd.nextInt(32);
      p.rect(b * 8 + 2 + p.rnd.nextInt(4), y, 1, 3, shade(c, 0.88));
    }
  }
};

void Function(_Px) _carpet(int base) => (p) {
  p.specks(70, shade(base, 0.9));
  p.specks(40, shade(base, 1.08));
};

void Function(_Px) _tiles(int base, int grout, int size) => (p) {
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      if (x % size == 0 || y % size == 0) p.set(x, y, grout);
    }
  }
  p.specks(10, shade(base, 0.96));
};

void Function(_Px) _plaster(int base) => (p) {
  p.specks(30, shade(base, 0.97));
  p.specks(12, shade(base, 1.02));
};

final roomFinishes = <RoomFinish>[
  // Floors.
  RoomFinish(
    'oak',
    'Oak boards',
    {FinishUse.floor},
    0xFFB08050,
    _planks(0xFFB08050),
  ),
  RoomFinish(
    'walnut',
    'Walnut boards',
    {FinishUse.floor, FinishUse.walls},
    0xFF6E4A30,
    _planks(0xFF6E4A30),
  ),
  RoomFinish(
    'blueCarpet',
    'Blue carpet',
    {FinishUse.floor},
    0xFF4A5E8A,
    _carpet(0xFF4A5E8A),
  ),
  RoomFinish(
    'greyCarpet',
    'Grey carpet',
    {FinishUse.floor},
    0xFF7A7C80,
    _carpet(0xFF7A7C80),
  ),
  RoomFinish('checker', 'Kitchen tiles', {FinishUse.floor}, 0xFFE8E4DA, (p) {
    for (var y = 0; y < 32; y++) {
      for (var x = 0; x < 32; x++) {
        if ((x ~/ 16 + y ~/ 16).isOdd) p.set(x, y, 0xFF2E3238);
      }
    }
  }, metres: 0.8),
  RoomFinish(
    'terracotta',
    'Terracotta',
    {FinishUse.floor},
    0xFFB8603E,
    _tiles(0xFFB8603E, 0xFF8A4A34, 16),
  ),
  RoomFinish(
    'concrete',
    'Concrete',
    {FinishUse.floor, FinishUse.walls, FinishUse.ceiling},
    0xFF9A9894,
    (p) {
      p.specks(50, 0xFF8E8C88);
      p.specks(25, 0xFFA6A4A0);
    },
    metres: 1.5,
  ),
  RoomFinish('marble', 'Marble', {FinishUse.floor}, 0xFFE6E2DA, (p) {
    _tiles(0xFFE6E2DA, 0xFFC8C4BC, 32)(p);
    for (var k = 0; k < 3; k++) {
      var x = p.rnd.nextInt(32), y = 0;
      while (y < 32) {
        p.set(x, y, 0xFFB8B4AE);
        x += p.rnd.nextInt(3) - 1;
        y++;
      }
    }
  }, metres: 1.5),
  // (A palace's floor: cream and rose marble squares 0.8 m across, a
  // gilt line between them, a vein or two in each.)
  RoomFinish('palaceChecker', 'Palace checker', {FinishUse.floor}, 0xFFEADFCB, (
    p,
  ) {
    const cream = 0xFFF0E6D2, creamVein = 0xFFD8CBB4;
    const rose = 0xFFD08C8C, roseVein = 0xFFB87078;
    const gilt = 0xFFD8AC4C;
    for (var y = 0; y < 32; y++) {
      for (var x = 0; x < 32; x++) {
        final odd = (x ~/ 16 + y ~/ 16).isOdd;
        p.set(x, y, x % 16 == 0 || y % 16 == 0 ? gilt : (odd ? rose : cream));
      }
    }
    for (var k = 0; k < 4; k++) {
      final odd = k == 1 || k == 2;
      var x = (k % 2) * 16 + 3 + p.rnd.nextInt(9);
      for (var y = (k ~/ 2) * 16 + 2; y < (k ~/ 2) * 16 + 15; y++) {
        p.set(x, y, odd ? roseVein : creamVein);
        x = (x + p.rnd.nextInt(3) - 1).clamp(
          (k % 2) * 16 + 2,
          (k % 2) * 16 + 14,
        );
      }
    }
  }, metres: 1.6),
  // Walls.
  RoomFinish(
    'cream',
    'Cream paint',
    {FinishUse.walls},
    0xFFE8DCC0,
    _plaster(0xFFE8DCC0),
  ),
  RoomFinish(
    'white',
    'White paint',
    {FinishUse.walls},
    0xFFF0EEE8,
    _plaster(0xFFF0EEE8),
  ),
  RoomFinish(
    'mint',
    'Mint paint',
    {FinishUse.walls},
    0xFFA8D4BC,
    _plaster(0xFFA8D4BC),
  ),
  RoomFinish('stripes', 'Striped paper', {FinishUse.walls}, 0xFFD8C8A8, (p) {
    for (var x = 0; x < 32; x++) {
      if (x % 8 < 3) p.rect(x, 0, 1, 32, 0xFFB89A78);
    }
  }),
  RoomFinish('brick', 'Brick', {FinishUse.walls}, 0xFFA0503A, (p) {
    for (var row = 0; row < 4; row++) {
      final y = row * 8, off = row.isOdd ? 8 : 0;
      p.rect(0, y, 32, 1, 0xFFC8BCA8);
      for (var b = 0; b < 2; b++) {
        p.rect(off + b * 16, y, 1, 8, 0xFFC8BCA8);
        p.rect(
          off + b * 16 + 1,
          y + 1,
          15,
          7,
          shade(0xFFA0503A, 0.9 + p.rnd.nextDouble() * 0.2),
        );
      }
    }
  }),
  RoomFinish(
    'officeGrey',
    'Office grey',
    {FinishUse.walls},
    0xFFB8BCC0,
    _plaster(0xFFB8BCC0),
  ),
  // Ceilings.
  RoomFinish(
    'whitePlaster',
    'White plaster',
    {FinishUse.ceiling, FinishUse.walls},
    0xFFF2F0EC,
    _plaster(0xFFF2F0EC),
  ),
  RoomFinish('ceilingTiles', 'Ceiling tiles', {FinishUse.ceiling}, 0xFFE4E4E0, (
    p,
  ) {
    _tiles(0xFFE4E4E0, 0xFFA8AAAC, 16)(p);
    p.specks(40, 0xFFD0D0CC);
  }, metres: 1.2),
  RoomFinish('beams', 'Wooden beams', {FinishUse.ceiling}, 0xFFE8E0D0, (p) {
    p.rect(0, 0, 32, 6, 0xFF7A5232);
    p.rect(0, 6, 32, 1, 0xFF5A3A22);
  }, metres: 1.2),
  // The skater bedroom's (the owner's concept pack).
  ...skaterFinishes,
  // The kitchen and garage (the owner's second pack).
  ...packFinishes,
  // Outdoors (bigger spaces): ground and a hedge for fences.
  ...groundFinishes,
  // The owner's photo tiles (photo_tiles.dart).
  ...photoFinishes,
  // Dungeons: caves, ruins, sewers, factories (dungeon_finishes.dart).
  ...dungeonFinishes,
  // Winter ground: snow, slush, ice, icy paving (snow_ground.dart).
  ...snowFinishes,
  // Dry country: hard-pan, pebbled sand, cracked earth, dry rock and
  // plain cobbles (wasteland_ground.dart).
  ...wastelandFinishes,
];

/// Ground for outdoor areas (and a mall's paving), painted at 32 texels
/// a metre in the world's muted mid values (ROOM_STYLE.md): grass with
/// a calm base, two soft patches and a few placed tufts (never a fuzz of
/// dither), paving slabs that read as slabs (grout, bevel, tone per
/// slab, a chipped corner), asphalt with sparse grit and one crack; and a
/// clipped hedge for fences.
final groundFinishes = <RoomFinish>[
  RoomFinish('grass', 'Grass', {FinishUse.floor}, 0xFF5E8F45, bends: true, (p) {
    const light = 0xFF78A852, dark = 0xFF4A7638, shadow = 0xFF3E6430;
    // (Soft patches: flat bands, a shade either way.)
    p.rect(3, 4, 9, 5, 0xFF64964A);
    p.rect(5, 3, 5, 1, 0xFF64964A);
    p.rect(18, 20, 10, 6, 0xFF588840);
    p.rect(20, 26, 6, 1, 0xFF588840);
    // (Tufts: a lit blade, two dark ones, a shadow at the root.)
    for (final (x, y) in const [
      (6, 13),
      (24, 6),
      (14, 26),
      (29, 17),
      (2, 24),
      (17, 11),
      (10, 31),
    ]) {
      p.set(x, y, light);
      p.set(x - 1, y + 1, dark);
      p.set(x + 1, y + 1, dark);
      p.set(x, y + 1, shadow);
    }
    // (A small flower or two: a world pop colour, placed.)
    p.set(26, 28, 0xFFFFD84A);
    p.set(8, 20, 0xFFF4EEDC);
  }),
  RoomFinish('paving', 'Paving slabs', {FinishUse.floor}, 0xFFB4AEA2, (p) {
    const grout = 0xFF7E766C;
    for (var ty = 0; ty < 2; ty++) {
      for (var tx = 0; tx < 2; tx++) {
        final x0 = tx * 16, y0 = ty * 16;
        final tone = shade(0xFFB4AEA2, 0.97 + ((tx * 3 + ty * 5) % 4) * 0.02);
        p.rect(x0, y0, 16, 16, tone);
        // (Bevel: lit top and left, shaded bottom and right.)
        p.rect(x0 + 1, y0 + 1, 14, 1, shade(tone, 1.06));
        p.rect(x0 + 1, y0 + 1, 1, 14, shade(tone, 1.06));
        p.rect(x0 + 1, y0 + 14, 14, 1, shade(tone, 0.9));
        p.rect(x0 + 14, y0 + 1, 1, 14, shade(tone, 0.9));
        p.rect(x0, y0, 16, 1, grout);
        p.rect(x0, y0, 1, 16, grout);
      }
    }
    // (A chipped corner and a little grime in the grout.)
    p.rect(17, 17, 2, 1, grout);
    p.set(17, 18, grout);
    p.set(8, 0, 0xFF6A6258);
    p.set(0, 23, 0xFF6A6258);
  }),
  RoomFinish('asphalt', 'Asphalt', {FinishUse.floor}, 0xFF4A4850, (p) {
    // (Sparse grit, both ways, and one hairline crack.)
    p.specks(18, 0xFF5A5862);
    p.specks(12, 0xFF3E3C44);
    var x = 6;
    for (var y = 10; y < 22; y++) {
      p.set(x, y, 0xFF34323A);
      if (y.isEven) x++;
    }
  }, metres: 1.5),
  RoomFinish('hedge', 'Hedge', {FinishUse.walls}, 0xFF4E7A3C, (p) {
    // (Clipped leaves: rows of leaf clumps, lit on top, shaded under.)
    for (var y = 0; y < 32; y += 4) {
      for (var x = (y ~/ 4).isEven ? 0 : 2; x < 32; x += 4) {
        p.rect(x, y, 3, 1, 0xFF649448);
        p.rect(x, y + 2, 3, 1, 0xFF3E6430);
      }
    }
  }),
];

/// The finish with [id] (the first that fits [use] if there is none).
RoomFinish roomFinish(String id, FinishUse use) =>
    roomFinishes.where((f) => f.id == id).firstOrNull ??
    roomFinishes.firstWhere((f) => f.uses.contains(use));

/// The finishes for [use].
List<RoomFinish> finishesFor(FinishUse use) => [
  for (final f in roomFinishes)
    if (f.uses.contains(use)) f,
];

/// Whether ground finish [id] may bend to follow curved ground
/// ([RoomFinish.bends]).
bool groundBends(String id) => roomFinish(id, FinishUse.floor).bends;

/// The cheeses' pictures ([cheeseTextures], spread into roomTextures),
/// painted from the owner's photos, each in its own colours (the parts
/// are white: the picture is the look). Six looks, each a rind's side
/// (tiled, 32 texels a 40 mm repeat), a rind's top (once over the
/// wheel, seen from above) and the cut paste inside (tiled, 64 texels
/// an 80 mm repeat):
///
/// - orange rind: a fine net pressed into the side, rings of short
///   stamped rays round a plain round boss on top; pale gouda paste
///   with a few small eyes;
/// - black wax and red wax: smooth wax, soft smudges and wrinkles;
///   orange cheddar paste (black), pale gouda paste (red);
/// - woven rind: a basket weave pressed into a dark olive rind, the top
///   paler; ivory paste with small uneven eyes;
/// - pepper flecked: no rind to speak of, pale cream with red, orange and
///   green flecks all through;
/// - hard cheese drum: a golden rind with bands of pin dots pressed into
///   the side (plain dots only, never letters), a matte crusty top;
///   grainy straw paste with white crystals.
///
/// Plain patterns only: no words, letters or marks of any maker.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'bake_art.dart' show BkPaint, bkNoise;
import 'bake_geo.dart' show bkHash, bkRand;
import 'pack_art.dart' show to15;
import 'skater_art.dart' show RoomTexture;

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const _step = 1 / 8;

int _lit(int c, double v) {
  int ch(int s) {
    final a = c >> s & 255;
    final o = v < 0 ? a * (1 + v * 0.8) : a + (255 - a) * v * 0.8;
    return o.round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// A picture [w] × [h] of [base], lit by [paint]'s light steps (dithered
/// to flat steps, 15-bit colour like the cookies'), then [over] (a fleck,
/// a crystal) laid on where it gives a colour.
RoomTexture _pic(
  String id,
  int w,
  int h,
  int base,
  void Function(BkPaint p) paint, {
  int? Function(int x, int y)? over,
}) => RoomTexture.made(id, w, h, () {
  final p = BkPaint(w, h);
  paint(p);
  final px = Uint32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final d = (_bayer[(y & 3) * 4 + (x & 3)] / 15 - 0.5) * _step * 0.6;
      final q = ((p.l[i] + d) / _step).round() * _step;
      final c = over?.call(x, y) ?? _lit(base, q.clamp(-1.0, 1.0));
      px[i] = to15(c);
    }
  }
  return px;
});

// ------------------------------------------------------------ colours

const _orange = 0xFFE27A2C, _black = 0xFF26232A, _red = 0xFFD62A2E;
const _olive = 0xFF6C5C34, _oliveTop = 0xFFB4A068;
const _cream = 0xFFF2E6C6, _straw = 0xFFDCB05A;
const _gouda = 0xFFF2D684, _cheddar = 0xFFF08C22, _ivory = 0xFFF2E8C4;
const _grain = 0xFFEED79C;

// ------------------------------------------------------------ helpers

/// Slow mottling, [k] strong (a tiled picture: [period] cells a tile).
void _mottle(BkPaint p, double k, int seed, {double cell = 8}) {
  final period = (p.w / cell).round();
  p.each(
    (x, y, _, _) => bkNoise(x + 0.0, y + 0.0, cell, seed, period: period) * k,
  );
}

/// Round eyes in the paste: [n] of them, [r] texels across, each dark
/// with a lit lower lip.
void _eyes(BkPaint p, int n, double r, int seed) {
  for (var i = 0; i < n; i++) {
    final x = bkRand(i, 0, seed) * p.w, y = bkRand(i, 1, seed) * p.h;
    final s = r * (0.6 + bkRand(i, 2, seed) * 0.8);
    p.blob(x, y, s, -0.55);
    p.add(x.round(), (y + s * 0.7).round(), 0.3);
  }
}

// ------------------------------------------------------------- orange

/// The orange rind's side: a fine diamond net pressed in (grooves every
/// 4 texels both ways), a little mottle and pitting.
void _netSide(BkPaint p) {
  _mottle(p, 0.08, 3);
  p.each((x, y, _, _) {
    final a = (x + y) % 4 == 0, b = (x - y + 64) % 4 == 0;
    return (a ? -0.12 : 0) + (b ? -0.1 : 0);
  });
  p.specks(17, 6, 0.12);
}

/// The orange rind's top, once over the wheel: the net, a plain round
/// boss in the middle, then four rings of short stamped rays (each ray
/// a raised dash, lit on one side, shaded on the other).
void _raysTop(BkPaint p) {
  _mottle(p, 0.07, 5, cell: 16);
  p.each((x, y, _, _) => (x + y) % 4 == 0 ? -0.06 : 0);
  p.each((x, y, u, v) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2; // 0 middle, 1 rim
    final a = math.atan2(dy, dx);
    // (The boss: plain and a touch raised, its edge shaded.)
    if (r < 0.2) return 0.08;
    if (r < 0.23) return -0.18;
    // (Rings of rays between 0.28 and 0.92, more rays outward.)
    for (final (r0, r1, n) in const [
      (0.28, 0.42, 36),
      (0.45, 0.6, 48),
      (0.63, 0.78, 64),
      (0.81, 0.93, 80),
    ]) {
      if (r < r0 || r > r1) continue;
      final f = (a / (2 * math.pi) * n) % 1;
      final g = (f + 1) % 1;
      if (g < 0.22) return 0.2; // lit edge
      if (g < 0.36) return -0.22; // shaded edge
      return 0;
    }
    return 0;
  });
  p.specks(19, 4, 0.1);
}

// ---------------------------------------------------------------- wax

/// Smooth wax: almost flat (the light gives its shine), a few fine
/// wrinkles where it set.
void _wax(BkPaint p) {
  _mottle(p, 0.04, 7, cell: 16);
  for (var i = 0; i < 4; i++) {
    final x0 = bkRand(i, 2, 31) * p.w, y0 = bkRand(i, 3, 31) * p.h;
    final len = 5 + (bkRand(i, 4, 31) * 6).round();
    for (var k = 0; k < len; k++) {
      p.add((x0 + k).round(), (y0 + math.sin(k * 0.8) * 1.2).round(), -0.12);
    }
  }
}

// -------------------------------------------------------------- woven

/// The basket weave: bands 8 texels tall, their ridges leaning one way
/// then the other (a herringbone), each ridge lit above and shaded
/// below.
double _weave(int x, int y) {
  final band = (y ~/ 8).isEven;
  final s = (band ? x + y : x - y + 256) % 4;
  final edge = y % 8 == 0 ? -0.2 : 0.0;
  return edge + (s == 0 ? 0.18 : (s == 1 ? -0.14 : 0.0));
}

void _weaveSide(BkPaint p) {
  _mottle(p, 0.1, 9);
  p.each((x, y, _, _) => _weave(x, y));
}

/// The woven top: the same weave fainter, running in rows, a darker
/// ring round its rim where it turns over.
void _weaveTop(BkPaint p) {
  _mottle(p, 0.08, 11, cell: 16);
  p.each((x, y, u, v) {
    final r = math.sqrt((u - 0.5) * (u - 0.5) + (v - 0.5) * (v - 0.5)) * 2;
    return _weave(x, y) * 0.6 + (r > 0.9 ? -0.18 : 0);
  });
}

// ------------------------------------------------------------- pepper

/// Pale paste with flecks: red, orange and green bits of pepper, a
/// couple of texels each, all through.
int? _fleck(int x, int y, int w, int h, int seed) {
  final cell = 5;
  final cx = x ~/ cell, cy = y ~/ cell;
  final wraps = w ~/ cell, hraps = h ~/ cell;
  final hsh = bkHash(cx % wraps, cy % hraps, seed);
  if (hsh % 100 > 45) return null;
  final fx = cx * cell + hsh ~/ 7 % cell, fy = cy * cell + hsh ~/ 37 % cell;
  final long = hsh % 3 == 0;
  final inside =
      (x == fx && y == fy) ||
      (x == fx + 1 && y == fy) ||
      (long && x == fx + 2 && y == fy + 1);
  if (!inside) return null;
  return switch (hsh % 5) {
    0 || 1 => 0xFFC8362A,
    2 => 0xFFE0782E,
    3 => 0xFF4E6E2C,
    _ => 0xFFA82A22,
  };
}

void _pepperPaste(BkPaint p) {
  _mottle(p, 0.06, 13);
  p.specks(23, 3, 0.08);
}

// --------------------------------------------------------------- drum

/// The hard drum's side: bands of pin dots pressed in (rows of dashes
/// of dots with gaps between, like the dotted bands on such wheels but
/// plain), over a mottled golden rind with oily darker patches.
void _drumSide(BkPaint p) {
  _mottle(p, 0.12, 15);
  p.each((x, y, _, _) {
    if (y % 4 != 1) return 0;
    final row = y ~/ 4;
    final xs = (x + row * 5) % 16;
    if (xs >= 11) return 0; // the gap between dashes
    return x.isEven ? -0.28 : 0.05;
  });
  p.specks(29, 4, 0.1);
}

/// The drum's top: matte and crusty, darker toward the rim.
void _drumTop(BkPaint p) {
  _mottle(p, 0.12, 17, cell: 12);
  p.specks(31, 8, 0.12);
  p.each((x, y, u, v) {
    final r = math.sqrt((u - 0.5) * (u - 0.5) + (v - 0.5) * (v - 0.5)) * 2;
    return r > 0.85 ? -0.2 * (r - 0.85) / 0.15 : 0;
  });
}

/// The drum's paste: grainy and crumbly, white crystals here and there.
void _drumPaste(BkPaint p) {
  _mottle(p, 0.08, 19, cell: 4);
  p.specks(37, 14, 0.14);
}

int? _crystal(int x, int y) => bkHash(x, y, 41) % 1000 < 25 ? 0xFFFCF4DC : null;

// -------------------------------------------------------------- pastes

void _smoothPaste(BkPaint p) {
  _mottle(p, 0.05, 21);
  _eyes(p, 9, 1.4, 43);
}

void _cheddarPaste(BkPaint p) {
  _mottle(p, 0.07, 25, cell: 6);
  p.specks(47, 4, 0.1);
}

void _ivoryPaste(BkPaint p) {
  _mottle(p, 0.05, 27);
  _eyes(p, 16, 0.9, 49);
}

// ------------------------------------------------------------- the set

/// The looks, in order: the original, the swap, then the more looks.
const cheeseLookNames = [
  'Orange rind',
  'Black wax',
  'Red wax',
  'Woven rind',
  'Pepper flecked',
  'Hard cheese drum',
];

/// Each look's pictures: (rind side, rind top, paste).
const cheeseLookPics = [
  ('ch_orangeSide', 'ch_orangeTop', 'ch_goudaPaste'),
  ('ch_blackSide', 'ch_blackTop', 'ch_cheddarPaste'),
  ('ch_redSide', 'ch_redTop', 'ch_goudaPaste'),
  ('ch_weaveSide', 'ch_weaveTop', 'ch_ivoryPaste'),
  ('ch_pepperSide', 'ch_pepperTop', 'ch_pepperPaste'),
  ('ch_drumSide', 'ch_drumTop', 'ch_drumPaste'),
];

final cheeseTextures = <String, RoomTexture>{
  'ch_orangeSide': _pic('ch_orangeSide', 32, 32, _orange, _netSide),
  'ch_orangeTop': _pic('ch_orangeTop', 128, 128, _orange, _raysTop),
  'ch_blackSide': _pic('ch_blackSide', 32, 32, _black, _wax),
  'ch_blackTop': _pic('ch_blackTop', 64, 64, _black, _wax),
  'ch_redSide': _pic('ch_redSide', 32, 32, _red, _wax),
  'ch_redTop': _pic('ch_redTop', 64, 64, _red, _wax),
  'ch_weaveSide': _pic('ch_weaveSide', 32, 32, _olive, _weaveSide),
  'ch_weaveTop': _pic('ch_weaveTop', 128, 128, _oliveTop, _weaveTop),
  'ch_pepperSide': _pic(
    'ch_pepperSide',
    32,
    32,
    _cream,
    _pepperPaste,
    over: (x, y) => _fleck(x, y, 32, 32, 51),
  ),
  'ch_pepperTop': _pic(
    'ch_pepperTop',
    128,
    128,
    _cream,
    _pepperPaste,
    over: (x, y) => _fleck(x, y, 128, 128, 53),
  ),
  'ch_pepperPaste': _pic(
    'ch_pepperPaste',
    64,
    64,
    _cream,
    _pepperPaste,
    over: (x, y) => _fleck(x, y, 64, 64, 55),
  ),
  'ch_drumSide': _pic('ch_drumSide', 32, 32, _straw, _drumSide),
  'ch_drumTop': _pic('ch_drumTop', 128, 128, _straw, _drumTop),
  'ch_drumPaste': _pic(
    'ch_drumPaste',
    64,
    64,
    _grain,
    _drumPaste,
    over: _crystal,
  ),
  'ch_goudaPaste': _pic('ch_goudaPaste', 64, 64, _gouda, _smoothPaste),
  'ch_cheddarPaste': _pic('ch_cheddarPaste', 64, 64, _cheddar, _cheddarPaste),
  'ch_ivoryPaste': _pic('ch_ivoryPaste', 64, 64, _ivory, _ivoryPaste),
};

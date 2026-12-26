/// Dry-country ground ([wastelandFinishes]), from the owner's wasteland
/// battle and town pictures (2026-12-26): hard red-brown dirt, pale sand
/// strewn with small stones, cracked earth, dry rock, and plain cobbles
/// for a town square (snow_ground.dart has only the frosted ones).
///
/// Painted like the snow grounds: 64 texels over 2 m, flat steps of a
/// few placed colours with broad slow patches, never a fuzz of dither;
/// the owner's photo grain gives the fine tooth. Loose ground bends with
/// the land; cobbles are laid flat.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'finishes.dart';
import 'pack_art.dart' show to15;
import 'photo_tiles.dart' show roomPhotos;

int _mix(int a, int b, double t) {
  final k = t.clamp(0.0, 1.0);
  int ch(int s) =>
      ((a >> s & 0xFF) + ((b >> s & 0xFF) - (a >> s & 0xFF)) * k).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

int _hash(int a, int b, int c) {
  var h = (a * 374761393 + b * 668265263 + c * 1274126177) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

/// Smooth noise -1..1 over an [n]-texel square that wraps: [cells]
/// lattice cells across it.
class _Drift {
  _Drift(this.n, this.cells, int seed)
    : _v = Float64List.fromList([
        for (var j = 0; j < cells; j++)
          for (var i = 0; i < cells; i++)
            (_hash(i, j, seed) & 0xFFFF) / 32768 - 1,
      ]);
  final int n, cells;
  final Float64List _v;

  double at(int x, int y) {
    final fx = x * cells / n, fy = y * cells / n;
    final i = fx.floor(), j = fy.floor();
    var tx = fx - i, ty = fy - j;
    tx = tx * tx * (3 - 2 * tx);
    ty = ty * ty * (3 - 2 * ty);
    double v(int a, int b) => _v[(b % cells) * cells + a % cells];
    final top = v(i, j) + (v(i + 1, j) - v(i, j)) * tx;
    final bottom = v(i, j + 1) + (v(i + 1, j + 1) - v(i, j + 1)) * tx;
    return top + (bottom - top) * ty;
  }
}

const _n = 64;

double _grain(String photo, int x, int y) => roomPhotos[photo]?.at(x, y) ?? 0.0;

/// Small stones set on a ground: for texel ([x], [y]) the stone it is
/// part of, if any: (0 its lit top, 1 its body, 2 its shadow on the
/// ground beside it). One stone at most in each [cell]-texel square,
/// in one of every [every] squares; the page wraps.
int? _stoneAt(int x, int y, int cell, int every, int seed) {
  for (final (dx, dy) in const [(0, 0), (-1, 0), (0, -1), (-1, -1)]) {
    final cx = (x ~/ cell + dx) % (_n ~/ cell);
    final cy = (y ~/ cell + dy) % (_n ~/ cell);
    final h = _hash(cx, cy, seed);
    if (h % every != 0) continue;
    final r = 1 + (h >> 8) % 2;
    final sx = cx * cell + 1 + (h >> 4) % (cell - 2);
    final sy = cy * cell + 1 + (h >> 12) % (cell - 2);
    var ox = x - sx, oy = y - sy;
    if (ox > _n ~/ 2) ox -= _n;
    if (oy > _n ~/ 2) oy -= _n;
    if (ox < -_n ~/ 2) ox += _n;
    if (oy < -_n ~/ 2) oy += _n;
    if (ox >= 0 && ox <= r && oy >= 0 && oy < r) return oy == 0 ? 0 : 1;
    if (ox >= 0 && ox <= r && oy == r) return 2;
  }
  return null;
}

/// Hard-pan: packed red-brown dirt in broad lighter and darker patches,
/// a few pebbles, short hairline cracks.
Uint32List _hardpan() {
  final px = Uint32List(_n * _n);
  final broad = _Drift(_n, 2, 311), mid = _Drift(_n, 5, 317);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      final t =
          broad.at(x, y) * 0.6 +
          mid.at(x, y) * 0.3 +
          _grain('leather', x, y) * 0.35;
      var c = t < -0.3
          ? 0xFF8C5440
          : t < 0.05
          ? 0xFF9C6046
          : t < 0.4
          ? 0xFFAC6C4C
          : 0xFFBC7C58;
      // (A hairline crack where two patches meet, here and there.)
      final e = mid.at(x, y).abs();
      if (e < 0.03 && _hash(x ~/ 9, y ~/ 9, 5) % 3 == 0) c = 0xFF6C3C38;
      switch (_stoneAt(x, y, 8, 5, 41)) {
        case 0:
          c = 0xFFD8A888;
        case 1:
          c = 0xFFA87C6C;
        case 2:
          c = 0xFF6C3C38;
      }
      px[y * _n + x] = to15(c);
    }
  }
  return px;
}

/// Pebbled sand: pale tan sand in soft swells, strewn with small dark
/// stones, each with its lit top and its shadow.
Uint32List _pebbleSand() {
  final px = Uint32List(_n * _n);
  final broad = _Drift(_n, 2, 331), mid = _Drift(_n, 4, 337);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      final t =
          broad.at(x, y) * 0.55 +
          mid.at(x, y) * 0.35 +
          _grain('plastic', x, y) * 0.3;
      var c = t < -0.35
          ? 0xFFBCA070
          : t < 0.1
          ? 0xFFCCB280
          : t < 0.45
          ? 0xFFD8C08C
          : 0xFFE4CE9C;
      switch (_stoneAt(x, y, 8, 3, 43)) {
        case 0:
          c = 0xFFB0A49C;
        case 1:
          c = 0xFF7C6C6C;
        case 2:
          c = 0xFF9C8460;
      }
      px[y * _n + x] = to15(c);
    }
  }
  return px;
}

/// The two nearest of a wrapping lattice of jittered points ([cell]
/// texels apart) to ([x], [y]): the nearest one's number, and how much
/// further off the second is.
(int, double) _plate(int x, int y, int cell, int seed) {
  final count = _n ~/ cell;
  var best = 1e9, second = 1e9, id = 0;
  final cx = x ~/ cell, cy = y ~/ cell;
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      final gx = cx + i, gy = cy + j;
      final wx = (gx % count + count) % count,
          wy = (gy % count + count) % count;
      final h = _hash(wx, wy, seed);
      final px = gx * cell + 1 + (h >> 3) % (cell - 2);
      final py = gy * cell + 1 + (h >> 9) % (cell - 2);
      final d = math.sqrt((x - px) * (x - px) + (y - py) * (y - py));
      if (d < best) {
        second = best;
        best = d;
        id = wy * count + wx;
      } else if (d < second) {
        second = d;
      }
    }
  }
  return (id, second - best);
}

/// Cracked earth: dried mud in plates, each its own tone, a pale curled
/// rim on its lit side, dark cracks between.
Uint32List _cracked() {
  final px = Uint32List(_n * _n);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      final (id, gap) = _plate(x, y, 16, 351);
      int c;
      if (gap < 1.1) {
        c = 0xFF5C3A3C;
      } else {
        final tone = _hash(id, 3, 7) % 3;
        c = const [0xFFC89C74, 0xFFD4AC80, 0xFFBC8C6C][tone];
        if (_grain('leather', x, y) < -0.45) c = _mix(c, 0xFF8C5C4C, 0.35);
        // (The rim: lit where the plate's edge faces up the page.)
        if (gap < 2.4) {
          final (_, above) = _plate(x, y - 1, 16, 351);
          c = above < 1.1 ? 0xFFECD0A4 : _mix(c, 0xFF8C5C4C, 0.25);
        }
      }
      px[y * _n + x] = to15(c);
    }
  }
  return px;
}

/// Dry rock: flat bedrock in big plates of warm grey and rust, long
/// joints between them, grit in the joints.
Uint32List _dryRock() {
  final px = Uint32List(_n * _n);
  final broad = _Drift(_n, 3, 361);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      final (id, gap) = _plate(x, y, 32, 367);
      final tone = _hash(id, 5, 9) % 3;
      var c = const [0xFFB08C78, 0xFFA07C70, 0xFFBC9C84][tone];
      final t = broad.at(x, y) + _grain('paper', x, y) * 0.5;
      if (t > 0.45) c = _mix(c, 0xFFE0C4A0, 0.4);
      if (t < -0.5) c = _mix(c, 0xFF7C4C48, 0.4);
      if (gap < 1.2) c = 0xFF6C4A4C;
      px[y * _n + x] = to15(c);
    }
  }
  return px;
}

/// Plain cobbles: rounded setts in rows (8 texels: 25 cm), each its own
/// warm grey, a lit upper edge and a shaded lower one, dark sand in the
/// joints; a few rust-red and blue-grey ones among them.
Uint32List _cobbles() {
  final px = Uint32List(_n * _n);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      final row = y ~/ 8;
      final sx = (x + (row.isOdd ? 4 : 0)) % _n;
      final u = sx % 8, v = y % 8;
      final h = _hash(sx ~/ 8, row, 373);
      final edge = math.min(math.min(u, 7 - u), math.min(v, 7 - v));
      final corner =
          (u == 0 || u == 7) && (v == 0 || v == 7) ||
          (u <= 1 && v <= 1) ||
          (u >= 6 && v >= 6);
      int c;
      if (edge == 0 || corner) {
        c = 0xFF4C4450;
      } else {
        c = h % 11 == 0
            ? 0xFFA86C5C
            : h % 7 == 0
            ? 0xFF7C849C
            : const [0xFF9C948C, 0xFF8C8480, 0xFFA8A098][h % 3];
        if (v == 1 || (v == 2 && u > 2 && u < 5)) {
          c = _mix(c, 0xFFE4DCCC, 0.45);
        } else if (v == 6) {
          c = _mix(c, 0xFF2A2638, 0.25);
        }
      }
      px[y * _n + x] = to15(c);
    }
  }
  return px;
}

Uint32List _page(String id) => switch (id) {
  'wlHardpan' => _hardpan(),
  'wlPebbleSand' => _pebbleSand(),
  'wlCracked' => _cracked(),
  'wlDryRock' => _dryRock(),
  _ => _cobbles(),
};

RoomFinish _own(String id, String label, int colour, {bool bends = true}) =>
    RoomFinish(
      id,
      label,
      const {FinishUse.floor},
      colour,
      (_) {},
      bends: bends,
      metres: 2,
      size: _n,
      source: () => _page(id),
    );

/// The dry-country grounds, offered with the other grounds.
final wastelandFinishes = <RoomFinish>[
  _own('wlHardpan', 'Hard-pan dirt', 0xFFA4664A),
  _own('wlPebbleSand', 'Pebbled sand', 0xFFD0B684),
  _own('wlCracked', 'Cracked earth', 0xFFC89C74),
  _own('wlDryRock', 'Dry rock', 0xFFA8887A),
  _own('wlCobbles', 'Cobbles', 0xFF948C88, bends: false),
];

/// Winter ground (the snowy mountain town, master list step 10c, from the
/// owner's 19 snow photos, 2026-12-21: thick white snow with blue
/// shadows, grey slush on the roads, frost in the joints of paving,
/// glassy ice), in two halves:
///
/// * Grounds of their own, painted like any other ([snowFinishes]):
///   fresh snow, packed snow, slush, ice, icy brick paving and frosted
///   cobbles.
/// * Every other ground made wintry ([snowyGround]), so a whole area
///   turns winter at once when its [RoomDesign.snow] is set, and a ground
///   made later gets it for free: from its own picture (its varied
///   sheet), by what kind of ground it is. Loose ground (grass, earth,
///   sand) is snowed over, a dusting letting its darker texels show
///   through; paving keeps its slabs, frost white in its joints and snow
///   lying over it in drifts; cobbles and stones hold snow between them,
///   their tops peeking out; a road goes wet and dark under lumps of
///   slush. Banks and steps ([snowyGround]'s side) only take a dusting.
///
/// Snow is white with a cool blue shade and a lilac shadow (the Dreamcast
/// winter look), in flat steps with a few placed glints, never a fuzz of
/// dither; its drifts are broad and slow, never one even sheet.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'finishes.dart';
import 'ground_variety.dart' show groundFinish;
import 'pack_art.dart' show to15;
import 'photo_tiles.dart' show roomPhotos;

/// Snow's colours: lit, shaded, in shadow (lilac), a glint.
const snowWhite = 0xFFF2F6FC,
    snowShade = 0xFFD4E0F0,
    snowShadow = 0xFFB8C2E2,
    snowGlint = 0xFFFFFFFF;

/// Slush: light lumps, dirty edges.
const _slushLight = 0xFFC8CED8,
    _slushMid = 0xFF9EA2AC,
    _slushDirty = 0xFF74767E;

/// Ice: glassy, its cracks and scratches white.
const _iceBase = 0xFFB4DCEE;

/// The grounds of their own (ids `snow...`).
const snowGroundIds = [
  'snowFresh',
  'snowPacked',
  'snowSlush',
  'snowIce',
  'snowIcyBrick',
  'snowCobbles',
];

/// How [a] goes to [b] by [t] (0..1).
int _mix(int a, int b, double t) {
  final k = t.clamp(0.0, 1.0);
  int ch(int s) =>
      ((a >> s & 0xFF) + ((b >> s & 0xFF) - (a >> s & 0xFF)) * k).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

double _lum(int c) =>
    0.299 * (c >> 16 & 255) + 0.587 * (c >> 8 & 255) + 0.114 * (c & 255);

/// A whole number from ([a], [b], [c]), the same each time.
int _hash(int a, int b, int c) {
  var h = (a * 374761393 + b * 668265263 + c * 1274126177) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

/// Smooth noise -1..1 over an [n]-texel square that wraps: [cells]
/// lattice cells across it (a drift every n / cells texels).
class _Drift {
  _Drift(this.n, int cells, int seed)
    : cells = math.max(1, cells),
      _v = Float64List.fromList([
        for (var j = 0; j < math.max(1, cells); j++)
          for (var i = 0; i < math.max(1, cells); i++)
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

/// A snow texel from its tone [t] (-1 hollow .. 1 crest) at ([x], [y]):
/// shadow, shade, lit or (now and then on a crest) a glint.
int _snowTexel(double t, int x, int y, int seed) {
  if (t < -0.62) return snowShadow;
  if (t < -0.18) return snowShade;
  if (t > 0.5 && _hash(x, y, seed) % 23 == 0) return snowGlint;
  return snowWhite;
}

/// How a ground takes snow.
enum _Kind { loose, stones, laid, road }

_Kind _kindOf(RoomFinish f) => switch (f.id) {
  'asphalt' || 'phAsphalt' || 'phAsphaltGrey' => _Kind.road,
  'phStones' || 'phPebbles' || 'phGravel' => _Kind.stones,
  'paving' ||
  'phSlabs' ||
  'phPavement' ||
  'phConcrete' ||
  'concrete' ||
  'phKerb' => _Kind.laid,
  _ => f.bends ? _Kind.loose : _Kind.laid,
};

final _snowy = <String, RoomFinish>{};

/// Ground [id] as it lies under snow [level] deep (0..1,
/// [RoomDesign.snow]); [side]: a bank's or a step's face, which only
/// takes a dusting. The grounds of their own ([snowGroundIds]) stay as
/// they are. Made once a level and kept.
RoomFinish snowyGround(String id, double level, {bool side = false}) {
  final f = groundFinish(id);
  if (snowGroundIds.contains(f.id) || level <= 0) return f;
  final lv = ((side ? level * 0.4 : level) * 20).round() / 20;
  if (lv <= 0) return f;
  final kind = side ? _Kind.loose : _kindOf(f);
  final key = '${f.id}|$lv|${kind.name}';
  return _snowy[key] ??= RoomFinish(
    '${f.id}_snow${(lv * 100).round()}',
    '${f.label} under snow',
    f.uses,
    _mix(f.colour, snowWhite, lv),
    (_) {},
    metres: f.metres,
    size: f.size,
    bends: f.bends,
    source: () => _snowed(f, kind, lv),
  );
}

final _snowedTexels = <String, Uint32List>{};

Uint32List _snowed(RoomFinish f, _Kind kind, double lv) {
  final key = '${f.id}|$lv|${kind.name}';
  final made = _snowedTexels[key];
  if (made != null) return Uint32List.fromList(made);
  final n = f.size;
  final src = f.pixels();
  // (Each texel's tone in its own ground: -1 darkest .. 1 lightest.)
  var sum = 0.0;
  for (final c in src) {
    sum += _lum(c);
  }
  final mean = sum / src.length;
  var dev = 0.0;
  for (final c in src) {
    dev += (_lum(c) - mean) * (_lum(c) - mean);
  }
  final spread = math.max(1.0, 2 * math.sqrt(dev / src.length));
  double g(int x, int y) =>
      ((_lum(src[(y % n) * n + x % n]) - mean) / spread).clamp(-1.0, 1.0);
  // (Drifts a few metres across, and smaller lumps in them.)
  final metres = math.max(0.5, f.metres);
  final drift = _Drift(n, (metres / 3).round(), f.id.hashCode & 0xFFF);
  final lumps = _Drift(n, (metres / 0.7).round(), (f.id.hashCode >> 5) & 0xFFF);
  final seed = f.id.hashCode & 0xFF;
  final out = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = y * n + x;
      final o = src[i];
      final gv = g(x, y);
      final dv = drift.at(x, y), lu = lumps.at(x, y);
      // (The snow's own tone: its drifts and lumps, a little of the
      // ground's grain under it.)
      final tone = dv * 0.45 + lu * 0.4 + gv * 0.3;
      int c;
      switch (kind) {
        case _Kind.loose:
          final s = lv * 1.7 - 0.6 + dv * 0.35 + lu * 0.15 + gv * 0.3;
          if (s > 0.1) {
            c = _snowTexel(tone, x, y, seed);
          } else if (s > 0) {
            // (Where it thins out: shaded, half the ground showing.)
            c = (x + y).isEven ? snowShade : _mix(o, 0xFF5A6478, 0.25);
          } else {
            c = _mix(o, 0xFF5A6478, 0.2);
          }
        case _Kind.stones:
          if (gv < -0.15) {
            // (Snow lodged between the stones, in their shadow.)
            c = gv < -0.6 ? snowShadow : snowShade;
          } else {
            final s = lv * 1.6 - 0.95 + dv * 0.35 + gv * 0.35;
            c = s > 0
                ? _snowTexel(tone, x, y, seed)
                : _mix(o, 0xFFC8D4EA, 0.28);
          }
        case _Kind.laid:
          final joint = gv < -0.55;
          final s = lv * 1.7 - 0.8 + dv * 0.5 + lu * 0.1;
          if (s > 0) {
            // (Snow lying on the paving: its joints show through it
            // as shaded lines until it is deep.)
            c = joint && lv < 0.95
                ? snowShade
                : _snowTexel(tone * 0.7, x, y, seed);
          } else if (joint) {
            // (Frost white in the joints.)
            c = snowWhite;
          } else {
            // (The slabs glazed: cooler and a touch lighter.)
            c = _mix(o, 0xFFCAD6EA, 0.3);
            if (gv > 0.55 && _hash(x, y, seed + 3) % 9 == 0) c = snowGlint;
          }
        case _Kind.road:
          // (Wet and dark, lumps of slush over it, dirty at their edges.)
          // (Even deep, the wheels keep a road grey: light slush only on
          // its crests, the rest churned and dirty, wet asphalt between.)
          final s = lv * 1.0 - 0.55 + dv * 0.5 + lu * 0.15 + gv * 0.1;
          c = s > 0.4
              ? _slushLight
              : s > 0.06
              ? _slushMid
              : s > 0
              ? _slushDirty
              : _mix(o, 0xFF262C3A, 0.35);
      }
      out[i] = to15(c);
    }
  }
  _snowedTexels[key] = out;
  return Uint32List.fromList(out);
}

/// [px] (an [n]-texel square picture of a wall) frosted [level] deep
/// (0..1): white along the top of its ledges and in the joints under
/// them (a brick's mortar, siding's laps), where snow and frost lodge on
/// a wall; the faces themselves only a touch cooler. With [ledges] (a
/// wall of laps or logs, each a ledge the whole way along) the snow runs
/// in long unbroken lines with a gap now and then, never in the short
/// dashes of a brick's mortar, which would make it read as brick.
Uint32List frostedWall(
  Uint32List px,
  int n,
  double level, {
  bool ledges = false,
}) {
  final out = Uint32List(n * n);
  if (px.length < n * n) return Uint32List.fromList(px);
  final lum = [for (final c in px) _lum(c)];
  var sum = 0.0;
  for (final l in lum) {
    sum += l;
  }
  final mean = sum / lum.length;
  // (Laps and logs: a joint is a whole row darker than its neighbours,
  // the shadow line under each ledge, found by the row's own mean so a
  // knot or a grain streak never counts as one.)
  final rows = [
    for (var y = 0; y < n; y++)
      () {
        var s = 0.0;
        for (var x = 0; x < n; x++) {
          s += lum[y * n + x];
        }
        return s / n;
      }(),
  ];
  bool jointRow(int y) {
    final here = rows[y % n];
    final up = rows[(y + n - 1) % n], down = rows[(y + 1) % n];
    return here < mean - 6 && here <= up && here <= down;
  }

  for (var y = 0; y < n; y++) {
    // (The joint and the row beside it: a line that still reads from
    // across a street.)
    final ledge = ledges && (jointRow(y) || jointRow(y + 1));
    for (var x = 0; x < n; x++) {
      final i = y * n + x;
      final here = lum[i];
      final above = lum[((y + n - 1) % n) * n + x];
      final below = lum[((y + 1) % n) * n + x];
      // (A horizontal joint: darker than the wall and than what is just
      // above or below it.)
      final joint = ledges
          ? ledge
          : here < mean - 14 && (here < above - 6 || here < below - 6);
      final keep = ledges
          ? (_hash(x ~/ math.max(4, n ~/ 5), y ~/ 2, 77) & 0xFF) / 255 <
                0.6 + level * 0.45
          : (_hash(x ~/ 3, y, 77) & 0xFF) / 255 < 0.35 + level * 0.6;
      out[i] = to15(
        joint && keep
            ? (level > 0.6 ? snowWhite : snowShade)
            : _mix(px[i], 0xFFC4D2EA, 0.08 + level * 0.07),
      );
    }
  }
  return out;
}

/// [px] (a road's paint, [n] texels square) under slush [level] deep:
/// faded and patchy where the slush lies over it.
Uint32List slushedPaint(Uint32List px, int n, double level) {
  final drift = _Drift(n, 4, 91);
  return Uint32List.fromList([
    for (var i = 0; i < px.length; i++)
      () {
        final x = i % n, y = i ~/ n;
        final s = level * 1.2 - 0.55 + drift.at(x, y) * 0.5;
        return to15(
          s > 0.15
              ? _slushLight
              : s > 0
              ? _slushDirty
              : _mix(px[i], 0xFF262C3A, 0.3),
        );
      }(),
  ]);
}

final _slushRoads = <int, RoomFinish>{};

/// A street's road under snow [level] deep (street_build.dart lays it
/// along the road: its picture's u runs across the road, kerb to kerb,
/// its v along it, [RoomFinish.metres] a repeat): banks of white snow
/// pushed to both kerbs, grey churned slush over the road, and each
/// lane's two tyre tracks worn through it to the wet dark asphalt,
/// wandering a little as they go. A dusting leaves the road mostly wet,
/// slush only along the kerbs and between the tracks.
RoomFinish slushRoadFinish(double level) {
  final lv = (level.clamp(0.0, 1.0) * 20).round() / 20;
  return _slushRoads[(lv * 20).round()] ??= RoomFinish(
    'slushRoad${(lv * 100).round()}',
    'Slushy road',
    const {FinishUse.floor},
    _slushMid,
    (_) {},
    metres: 4,
    size: 128,
    source: () {
      const n = 128;
      // (Streaks: the slush's lumps drawn out along the road, as the
      // traffic leaves them.)
      final drift = _Drift(n, 2, 61), lumps = _Drift(n, 3, 62);
      final px = Uint32List(n * n);
      const wet = 0xFF30343E;
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          final u = (x + 0.5) / n;
          final dv = drift.at(x * 3, y), lu = lumps.at(x * 5, y);
          // (How far in from the nearer kerb, 0..0.5.)
          final inn = math.min(u, 1 - u);
          int c;
          final bank = 0.04 + 0.07 * lv + dv * 0.015;
          if (inn < bank) {
            c = _snowTexel(dv * 0.5 + lu * 0.5, x, y, 31);
          } else if (inn < bank + 0.025) {
            c = _slushDirty;
          } else {
            // (Each lane's two wheel tracks: a quarter in from each kerb,
            // 0.09 either side of the lane's middle, running straight along
            // the road, so their edges stay smooth lines.)
            var off = 99.0;
            for (final mid in const [0.25, 0.75]) {
              for (final side in const [-0.09, 0.09]) {
                off = math.min(
                  off,
                  ((x + 0.5) * 64 / n - (mid + side) * 64).abs(),
                );
              }
            }
            // (The slush heaps up between the tracks, where no wheel runs.)
            final ridge = math.min(1.0, off / 6);
            final s = lv * 0.9 - 0.5 + ridge * 0.4 + dv * 0.25 + lu * 0.15;
            final slush = s > 0.62
                ? _slushLight
                : s > 0.05
                ? _slushMid
                : s > -0.15
                ? _slushDirty
                : wet;
            // (A track's edge is soft: wet asphalt, a texel of mixed dirty
            // slush, then the slush.)
            c = off < 1.0
                ? wet
                : off < 2.5
                ? _mix(wet, _slushDirty, (off - 1.0) / 1.5)
                : off < 3.5 && lv > 0.3
                ? _mix(_slushDirty, slush, off - 2.5)
                : slush;
          }
          px[y * n + x] = to15(c);
        }
      }
      return px;
    },
  );
}

// ------------------------------------------------- grounds of their own

/// A 64-texel page (2 m) of one of the snow grounds.
Uint32List _page(String id) {
  if (id == 'snowIcyBrick') return _icyBrick();
  if (id == 'snowCobbles') return _frostedCobbles();
  const n = 64;
  final px = Uint32List(n * n);
  double grain(String photo, int x, int y) =>
      roomPhotos[photo]?.at(x, y) ?? 0.0;
  final drift = _Drift(n, 2, id.hashCode & 0xFFF);
  final lumps = _Drift(n, 5, (id.hashCode >> 4) & 0xFFF);
  final seed = id.hashCode & 0xFF;
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final dv = drift.at(x, y), lu = lumps.at(x, y);
      int c;
      switch (id) {
        case 'snowFresh':
          c = _snowTexel(
            dv * 0.5 + lu * 0.45 + grain('plastic', x, y) * 0.3,
            x,
            y,
            seed,
          );
        case 'snowPacked':
          // (Trodden: greyer, flattened in broad clumps, a little grit.)
          final t = dv * 0.4 + grain('leather', x, y) * 0.5;
          c = t < -0.35
              ? 0xFFB8C2D2
              : t < 0.1
              ? 0xFFCCD4E2
              : 0xFFDCE2EC;
          if (_hash(x, y, seed) % 61 == 0) c = 0xFF9C989C;
        case 'snowSlush':
          final t = dv * 0.35 + lu * 0.35 + grain('paper', x, y) * 0.45;
          c = t > 0.2
              ? _slushLight
              : t > -0.15
              ? _slushDirty
              : 0xFF4A505E;
        case 'snowIce':
          c = _iceTexel(_iceBase, x, y, n, seed, dv, lu);
        default:
          c = snowWhite;
      }
      px[y * n + x] = to15(c);
    }
  }
  return px;
}

/// Ice: glassy in [base], darker where it is clear and deep, long white
/// cracks, short skate scratches, and a little snow blown over it.
int _iceTexel(int base, int x, int y, int n, int seed, double dv, double lu) {
  // (Cracks: a few long lines wandering across the page, the same each
  // time; scratches: short slants.)
  bool crack() {
    for (var k = 0; k < 3; k++) {
      final y0 = (_hash(k, 1, seed) % n);
      final slope = ((_hash(k, 2, seed) % 7) - 3) / 7;
      final wob = ((_hash(x ~/ 4, k, seed) % 3) - 1);
      if (((y0 + x * slope).round() + wob - y) % n == 0) return true;
    }
    return false;
  }

  bool scratch() {
    final h = _hash(x ~/ 8, y ~/ 8, seed + 9);
    if (h % 3 != 0) return false;
    final ox = h % 8, oy = (h >> 4) % 8;
    final dx = x % 8 - ox, dy = y % 8 - oy;
    return dx >= 0 && dx < 5 && dx == dy * 2;
  }

  if (dv > 0.55) return dv > 0.7 ? snowWhite : snowShade;
  if (crack()) return 0xFFEAF6FC;
  if (scratch()) return _mix(base, 0xFFFFFFFF, 0.45);
  final t = dv * 0.6 + lu * 0.5;
  if (t < -0.35) return _mix(base, 0xFF2E5A7A, 0.35);
  if (t > 0.45 && _hash(x, y, seed) % 31 == 0) return snowGlint;
  return t > 0.1 ? _mix(base, 0xFFFFFFFF, 0.15) : base;
}

/// Icy brick paving: warm red bricks in a running bond (16 × 8 texels:
/// 50 × 25 cm), each its own tone, snow white in the joints, a frosted
/// top edge and a glaze glint; snow lying over it in a couple of drifts.
Uint32List _icyBrick() {
  const n = 64;
  final px = Uint32List(n * n);
  final drift = _Drift(n, 2, 404);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final row = y ~/ 8;
      final bx = (x + (row.isOdd ? 8 : 0)) % n;
      final col = bx ~/ 16;
      final u = bx % 16, v = y % 8;
      final tone = 0.9 + (_hash(col, row, 5) % 5) * 0.045;
      var c = _mix(0xFF000000, 0xFFB65A44, tone);
      if (u == 0 || v == 0) {
        c = snowWhite;
      } else if (v == 1) {
        c = _mix(c, 0xFFE6EEF8, 0.55);
      } else if (v == 7 || u == 15) {
        c = _mix(c, 0xFF2A2030, 0.18);
      } else if (u == 3 && v == 3) {
        c = _mix(c, 0xFFFFFFFF, 0.5);
      }
      final s = drift.at(x, y);
      if (s > 0.35) {
        c = s > 0.5 ? snowWhite : snowShade;
      } else if (s > -0.05 && u != 0 && v != 0) {
        // (A glaze of ice over the bricks round the drifts.)
        c = _mix(c, 0xFFC8DCF0, 0.45);
      }
      px[y * n + x] = to15(c);
    }
  }
  return px;
}

/// Frosted cobbles: rounded grey-violet setts (8 texels: 25 cm), snow
/// packed between them, their tops cold and lit, a few under a drift.
Uint32List _frostedCobbles() {
  const n = 64;
  final px = Uint32List(n * n);
  final drift = _Drift(n, 2, 515);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final row = y ~/ 8;
      final sx = (x + (row.isOdd ? 4 : 0)) % n;
      final u = sx % 8, v = y % 8;
      final tone = 0.85 + (_hash(sx ~/ 8, row, 7) % 4) * 0.06;
      final edge = math.min(math.min(u, 7 - u), math.min(v, 7 - v));
      // (Rounded: the corners cut away into the joint.)
      final corner =
          (u == 0 || u == 7) && (v == 0 || v == 7) ||
          (u <= 1 && v <= 1) ||
          (u >= 6 && v >= 6);
      int c;
      if (edge == 0 || corner) {
        c = v >= 6 ? snowShade : snowWhite;
      } else {
        c = _mix(0xFF000000, 0xFF8C8AA0, tone);
        if (v == 1 || (v == 2 && u > 2 && u < 5)) {
          c = _mix(c, 0xFFE2EAF6, 0.6);
        } else if (v == 6) {
          c = _mix(c, 0xFF2A2638, 0.2);
        }
      }
      final s = drift.at(x, y);
      if (s > 0.5) c = s > 0.62 ? snowWhite : snowShade;
      px[y * n + x] = to15(c);
    }
  }
  return px;
}

RoomFinish _own(
  String id,
  String label,
  int colour, {
  bool bends = true,
  double metres = 2,
}) => RoomFinish(
  id,
  label,
  const {FinishUse.floor},
  colour,
  (_) {},
  bends: bends,
  metres: metres,
  size: 64,
  source: () => _page(id),
);

/// The snow grounds of their own (see the library comment), offered with
/// the other grounds.
final snowFinishes = <RoomFinish>[
  _own('snowFresh', 'Fresh snow', snowWhite),
  _own('snowPacked', 'Packed snow', 0xFFD4DAE6),
  _own('snowSlush', 'Slush', 0xFFA8ACB4),
  _own('snowIce', 'Ice', _iceBase, bends: false, metres: 3),
  _own('snowIcyBrick', 'Icy brick paving', 0xFFB65A44, bends: false),
  _own('snowCobbles', 'Frosted cobbles', 0xFF9C9AB0, bends: false),
];

/// A frozen lake's or river's surface ([RoomWater.frozen]): ice in the
/// water's [colour] gone pale, cracked and scratched, snow blown over it
/// in drifts (4 m a repeat).
RoomFinish iceFinish(int colour) {
  final rgb = (colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  final base = _mix(0xFF000000 | colour, 0xFFD4ECF8, 0.6);
  return RoomFinish(
    'ice_$rgb',
    'Ice',
    const {FinishUse.floor},
    base,
    (_) {},
    bends: true,
    metres: 4,
    size: 64,
    source: () {
      const n = 64;
      final drift = _Drift(n, 2, colour & 0xFFF);
      final lumps = _Drift(n, 5, 33);
      return Uint32List.fromList([
        for (var i = 0; i < n * n; i++)
          to15(
            _iceTexel(
              base,
              i % n,
              i ~/ n,
              n,
              colour & 0xFF,
              drift.at(i % n, i ~/ n),
              lumps.at(i % n, i ~/ n),
            ),
          ),
      ]);
    },
  );
}

/// The snow caps' own picture (snow_build.dart: material `tex:snow`,
/// 1.6 m a repeat, 64 texels: 40 a metre, as props have): lit snow,
/// soft lumps shaded blue, a few glints.
Uint32List snowCapPixels() {
  const n = 64;
  final lumps = _Drift(n, 4, 21), fine = _Drift(n, 11, 22);
  return Uint32List.fromList([
    for (var i = 0; i < n * n; i++)
      () {
        final x = i % n, y = i ~/ n;
        final t = lumps.at(x, y) * 0.6 + fine.at(x, y) * 0.45;
        return to15(
          t < -0.55
              ? snowShade
              : (t > 0.45 && _hash(x, y, 4) % 17 == 0)
              ? snowGlint
              : snowWhite,
        );
      }(),
  ]);
}

/// Icicles' picture (material `tex:ice`): clear pale blue, a white streak
/// down each, a darker core.
Uint32List icePixels() {
  const n = 16;
  return Uint32List.fromList([
    for (var i = 0; i < n * n; i++)
      () {
        final x = i % n;
        return to15(
          x % 8 == 2
              ? 0xFFFAFDFF
              : x % 8 == 5
              ? 0xFF8EC4E2
              : 0xFFCCE8F6,
        );
      }(),
  ]);
}

/// Each interior condition's page (parts/interior_wear.dart): the cabin
/// page as built, aged (used: a little faded and dusty; worn: faded,
/// grubby, pilled; wrecked: that and smoked, the roof lining darkest),
/// with the body's own cabin tiles copied on and aged the same, then the
/// tiles a few faces take instead ([WearAtlas]): a panel worn in, stained,
/// split at a seam with the foam showing, charred; the sides worn through
/// and split; a stained carpet and lining; a worn mat; a cracked dash top;
/// the door card scuffed and torn. The dash loses knobs (and its stereo,
/// wrecked). Common sense wear, never gross: stains are pale tide marks,
/// char a little scorch. Pure.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../damage/damage_shape.dart' show damageNoise;
import '../geometry.dart';
import '../paint/cabin_page.dart';
import '../paint/page.dart';
import '../paint/tiles.dart' show mix, shade, to15;
import 'interior.dart';
import 'interior_wear.dart' show bodyTileCopies;

const _foam = 0xFFE4D49C, _foamDark = 0xFFB8A46C, _gap = 0xFF1A1612;
const _tide = 0xFF6E5432, _soot = 0xFF221E1A, _char = 0xFF15110E;
const _scorch = 0xFF5A3820, _dust = 0xFFB4AA98, _yellow = 0xFFC8B070;
const _hole = 0xFF131317;

/// A texel's own number, 0..1.
double _h(int x, int y, int seed) {
  var n = (x * 374761393 + y * 668265263 + seed * 69069) & 0xFFFFFFFF;
  n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF;
  return ((n ^ (n >> 16)) & 0xFFFF) / 0xFFFF;
}

/// Smooth noise at ([x], [y]), -1..1, a lattice step [scale] texels.
double _n(num x, num y, double scale, int seed) =>
    damageNoise(x / scale, y / scale, 0.5, seed);

double _lum(int c) =>
    (((c >> 16) & 255) * 0.3 + ((c >> 8) & 255) * 0.59 + (c & 255) * 0.11) /
    255;

int _grey(int c) {
  final l = (_lum(c) * 255).round().clamp(0, 255);
  return 0xFF000000 | l << 16 | l << 8 | l;
}

/// How the page's parts age.
enum _Kind { cloth, floor, lining, hard }

_Kind _kindAt(int x, int y) {
  bool inT(Tex t) => x >= t.x && x < t.x + t.w && y >= t.y && y < t.y + t.h;
  for (final t in const [
    CabinAtlas.seat,
    CabinAtlas.insert,
    BackAtlas.couch,
    BackAtlas.blanket,
    BackAtlas.mattress,
    BackAtlas.pillow,
    BackAtlas.cushion,
  ]) {
    if (inT(t)) return _Kind.cloth;
  }
  for (final t in const [
    CabinAtlas.carpet,
    CabinAtlas.mat,
    CabinAtlas.pedal,
    CabinAtlas.board,
    WearAtlas.carpet,
    BackAtlas.carpet,
    BackAtlas.shag,
    BackAtlas.rubber,
    BackAtlas.boards,
  ]) {
    if (inT(t)) return _Kind.floor;
  }
  if (inT(WearAtlas.liner)) return _Kind.lining;
  return _Kind.hard;
}

/// [c] (at ([x], [y]) on the page, a part of [kind]) aged to [stage].
int _age(int c, int x, int y, int stage, _Kind kind) {
  final a = c & 0xFF000000;
  var o = c | 0xFF000000;
  final k = stage.toDouble();
  // Faded: a little of the colour gone, towards dusty.
  final fade = const [0.0, 0.22, 0.46, 0.36][stage];
  o = mix(o, _grey(o), fade);
  o = mix(o, _dust, const [0.0, 0.1, 0.2, 0.1][stage]);
  // (Duller: a little light gone from the colour.)
  o = shade(o, const [1.0, 0.93, 0.84, 0.8][stage]);
  final blot = _n(x, y, 6, 11);
  switch (kind) {
    case _Kind.cloth:
      // Pilled and dusty: fine light and dark flecks, faint grime.
      final h = _h(x, y, 3);
      if (h > 1 - 0.05 * k) o = mix(o, 0xFFFFFFFF, 0.12);
      if (h < 0.04 * k) o = shade(o, 0.86);
      if (blot > 0.3) o = shade(o, 1 - 0.08 * k * (blot - 0.3));
    case _Kind.floor:
      // Trodden: grime in blotches, grit.
      // (Worn on: dirty, plainly.)
      final g = const [0.0, 0.16, 0.36, 0.32][stage];
      if (blot > -0.2) o = shade(o, 1 - g * (blot + 0.2));
      if (_h(x, y, 5) < 0.08 * k) o = mix(o, 0xFF6A6050, 0.4);
      if (stage >= 2) o = mix(o, 0xFF5A5040, 0.12);
    case _Kind.lining:
      // Yellowed by the sun (and by smoke).
      o = mix(o, _yellow, const [0.0, 0.1, 0.22, 0.18][stage]);
      if (blot > 0.2) o = shade(o, 1 - 0.06 * k * blot);
    case _Kind.hard:
      if (_h(x, y, 7) < 0.03 * k) o = mix(o, _dust, 0.35);
  }
  if (stage == 3) {
    // Smoke: everything darker and browner, the lining most (smoke
    // rises), in soft clouds.
    final cloud = 0.5 + 0.5 * _n(x, y, 9, 23);
    final s = kind == _Kind.lining ? 0.55 + 0.2 * cloud : 0.24 + 0.14 * cloud;
    o = mix(o, _soot, s);
  }
  return a | (o & 0xFFFFFF);
}

/// Stage [stage]'s page (1..3): [cabin] (the cabin page as built) aged,
/// [body]'s cabin tiles (a modelled body's page; null: a grey box) copied
/// on, and the wear tiles painted, for the interior [spec].
Uint32List interiorWearPage({
  required Uint32List cabin,
  Uint32List? body,
  required int stage,
  required InteriorSpec spec,
}) {
  const n = cabinTexels;
  final out = Uint32List.fromList(cabin);
  if (body != null) {
    for (final (from, to) in bodyTileCopies) {
      _copy(body, pageTexels, from, out, to);
    }
    _copy(body, pageTexels, Atlas.doorCard, out, WearAtlas.doorCard);
  }
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = y * n + x;
      out[i] = to15(_age(out[i], x, y, stage, _kindAt(x, y)));
    }
  }
  final p = _Painter(out, stage, spec);
  p.inserts();
  p.sideTiles();
  p.floor();
  p.dash();
  p.doorCard();
  p.bits();
  return out;
}

void _copy(Uint32List src, int size, Tex from, Uint32List dst, Tex to) {
  for (var y = 0; y < from.h.toInt() && y < to.h.toInt(); y++) {
    for (var x = 0; x < from.w.toInt() && x < to.w.toInt(); x++) {
      dst[(to.y.toInt() + y) * cabinTexels + to.x.toInt() + x] =
          src[(from.y.toInt() + y) * size + from.x.toInt() + x];
    }
  }
}

class _Painter {
  _Painter(this.px, this.stage, this.spec)
    : cover = spec.cover.material,
      sides = SeatSides.resolve(spec.sides, spec.cover);
  final Uint32List px;
  final int stage;
  final InteriorSpec spec;
  final String cover;
  final SeatSides sides;

  int at(int x, int y) => px[y * cabinTexels + x];
  void put(int x, int y, int c) => px[y * cabinTexels + x] =
      (px[y * cabinTexels + x] & 0xFF000000) | (to15(c) & 0xFFFFFF);

  /// Paints [t] from [from] (the same size, or tiled): [f] gets the
  /// texel there, its place in the tile and on the page.
  void tile(Tex t, Tex from, int Function(int c, int tx, int ty) f) {
    final w = t.w.toInt(), h = t.h.toInt();
    final fw = from.w.toInt(), fh = from.h.toInt();
    for (var ty = 0; ty < h; ty++) {
      for (var tx = 0; tx < w; tx++) {
        final c = at(from.x.toInt() + tx % fw, from.y.toInt() + ty % fh);
        put(t.x.toInt() + tx, t.y.toInt() + ty, f(c, tx, ty));
      }
    }
  }

  void edit(Tex t, int Function(int c, int tx, int ty) f) => tile(t, t, f);

  double get k => stage.toDouble();

  bool get _hide => cover == 'leather' || cover == 'vinyl';
  bool _hideSides() =>
      sides == SeatSides.leather ||
      sides == SeatSides.vinyl ||
      (sides == SeatSides.match && _hide);
  bool get _fur => cover == 'fur';

  /// A seat panel's tiles (each the whole panel: across [tx], from its
  /// front or top [ty] down).
  void inserts() {
    const from = CabinAtlas.insert;
    final mean = _mean(from);
    // Worn in where one sits: flattened, lighter; leather and vinyl
    // creased and (worn) cracked; cloth bare and pilled; fur matted.
    tile(WearAtlas.insertWorn, from, (c, tx, ty) {
      final dx = (tx - 15.5) / 12.5, dy = (ty - 15) / 11.5;
      final r = math.sqrt(dx * dx + dy * dy) + 0.2 * _n(tx, ty, 4, 31);
      if (r > 1) return c;
      final t = (1.25 * (1 - r)).clamp(0.0, 1.0) * (0.8 + 0.1 * k);
      return _wornAt(c, mean, tx, ty, t, _hide);
    });
    // Stains: pale tide marks, a darker ring at the edge.
    tile(WearAtlas.insertStain, from, (c, tx, ty) {
      var o = c;
      for (final (cx, cy, rr, from) in const [
        (19.0, 11.0, 7.0, 1),
        (10.0, 22.0, 5.0, 1),
        (24.0, 25.0, 4.0, 3),
      ]) {
        if (stage < from) continue;
        o = _stain(o, tx, ty, cx, cy, rr, 41 + from);
      }
      return o;
    });
    // A seam split open: the foam showing between its lips.
    tile(WearAtlas.insertTorn, from, (c, tx, ty) {
      var o = _wornAt(c, mean, tx, ty, 0.25, _hide);
      o = _tear(o, tx, ty, 5, 21, 26, 15, stage >= 3 ? 2.2 : 1.6, 51);
      if (stage >= 3) o = _tear(o, tx, ty, 16, 17, 13, 5, 1.6, 53);
      return o;
    });
    // Scorched: a dark heart, a brown edge, soot round it.
    tile(WearAtlas.insertChar, from, (c, tx, ty) {
      var o = _stain(c, tx, ty, 9, 24, 4, 61);
      return _burn(o, tx, ty, 18, 11, 8, 63);
    });
  }

  /// A seat's sides' tiles: the face shows the tile from its bottom left,
  /// so what shows on most is low and to the left.
  void sideTiles() {
    const from = CabinAtlas.seat;
    final mean = _mean(from);
    final hide = _hideSides();
    int worn(int c, int tx, int ty) {
      final t = (0.62 + 0.14 * k) * (0.75 + 0.25 * _n(tx, ty, 5, 71));
      return _wornAt(c, mean, tx, ty, t, hide);
    }

    tile(WearAtlas.seatWorn, from, worn);
    tile(WearAtlas.seatTorn, from, (c, tx, ty) {
      var o = worn(c, tx, ty);
      // Split along the bolster's edge and across it.
      o = _tear(o, tx, ty, 2, 8, 2.6, 30, 1.2, 81);
      o = _tear(o, tx, ty, 1, 26, 18, 24, 1.1, 83);
      return o;
    });
    tile(WearAtlas.seatChar, from, (c, tx, ty) {
      // Smoked dark from above, scorched in patches.
      var o = mix(c, _soot, 0.35 + 0.15 * _n(tx, ty, 6, 91));
      o = _burn(o, tx, ty, 8, 24, 6, 93);
      return o;
    });
  }

  /// The carpet's stain, the lining's, the driver's mat.
  void floor() {
    tile(WearAtlas.carpetStain, WearAtlas.carpet, (c, tx, ty) {
      var o = c;
      // Trodden bald, then stained.
      final dx = (tx - 15) / 12, dy = (ty - 18) / 10;
      final r = math.sqrt(dx * dx + dy * dy) + 0.25 * _n(tx, ty, 4, 101);
      if (r < 1) o = mix(o, _grey(o), 0.3 * (1 - r) * k);
      o = _stain(o, tx, ty, 13, 14, 7.5, 103, dark: stage >= 2 ? 0.36 : 0.26);
      if (stage >= 3) o = _stain(o, tx, ty, 23, 24, 5, 105, dark: 0.4);
      return o;
    });
    tile(WearAtlas.linerStain, WearAtlas.liner, (c, tx, ty) {
      var o = _stain(c, tx, ty, 8, 7, 6, 111, dark: 0.45);
      if (stage >= 3) o = mix(o, _soot, 0.25);
      return o;
    });
    // The mat worn under the driver's heel: its ribs worn flat, lighter;
    // wrecked, worn through.
    final mat = CabinAtlas.mat;
    final mean = _mean(mat);
    tile(WearAtlas.matWorn, mat, (c, tx, ty) {
      final dx = (tx - 8) / 5.5, dy = (ty - 9) / 4.5;
      final r = math.sqrt(dx * dx + dy * dy) + 0.2 * _n(tx, ty, 3, 121);
      if (r > 1) return c;
      if (stage >= 3 && r < 0.4) return mix(_gap, 0xFF4A4038, _h(tx, ty, 3));
      // (Scuffed: pale rubs across it, from the first.)
      var o = mix(mix(c, mean, 0.8), 0xFF9A968C, (0.3 + 0.1 * k) * (1 - r));
      if (_n(tx * 0.5, ty * 2, 2, 123) > 0.3) o = mix(o, 0xFFB0ACA2, 0.3);
      return o;
    });
  }

  /// The dash: its top cracked, its knobs gone, the stereo pulled.
  void dash() {
    // The top: a long tile, cracks running front to back (down it).
    tile(WearAtlas.dashTop, WearAtlas.dark, (c, tx, ty) {
      var o = c;
      for (final (x0, seed, from) in const [
        (22.0, 131, 2),
        (44.0, 133, 3),
        (9.0, 135, 2),
      ]) {
        if (stage < from) continue;
        final x = x0 + 3.2 * _n(0, ty, 5, seed) + 0.3 * ty;
        final d = (tx - x).abs();
        if (d < 0.7) {
          o = shade(c, 0.3);
        } else if (d < 1.1 && tx > x) {
          o = mix(c, 0xFFFFFFFF, 0.14);
        }
        // A branch.
        if (from == 2 && ty > 6 && ty < 12) {
          final bx = x + (ty - 6) * 1.4;
          if ((tx - bx).abs() < 0.5) o = shade(c, 0.4);
        }
      }
      return o;
    });
    for (final face in [WearAtlas.dash, CabinAtlas.dash]) {
      edit(face, (c, tx, ty) {
        // The heater's slide knobs: some gone (worn), all (wrecked).
        if (ty == 7 && tx >= 27 && tx <= 36 && tx.isEven) {
          final gone = stage >= 3 || (stage >= 2 && (tx == 30 || tx == 34));
          if (gone) return _hole;
        }
        // The glovebox's catch: gone.
        if (stage >= 2 && tx == 15 && ty == 6) return shade(c, 0.6);
        // The stereo's place: pulled out, wrecked: a dark hole, two wires.
        if (stage >= 3 && tx >= 28 && tx <= 35 && ty >= 10 && ty <= 13) {
          if (tx == 30 && ty == 12) return 0xFFB03428;
          if (tx == 33 && ty == 11) return 0xFFD0A030;
          return 0xFF0C0C0E;
        }
        return c;
      });
    }
  }

  /// The door card: kicked at the foot, the armrest worn, then stained,
  /// torn and smoked.
  void doorCard() {
    const t = WearAtlas.doorCard;
    final mean = _mean(t);
    edit(t, (c, tx, ty) {
      var o = c;
      // Kick marks at the foot.
      if (ty >= 19 && tx > 5 && tx < 42) {
        final streak = _n(tx, ty * 3, 3, 141);
        if (streak > 0.35 - 0.1 * k) o = mix(o, 0xFF9A968E, 0.25 + 0.1 * k);
      }
      // The armrest worn where an elbow sits.
      if (ty >= 11 && ty <= 13 && tx > 12 && tx < 26 && stage >= 2) {
        o = _wornAt(o, mean, tx, ty, 0.4, true);
      }
      if (stage >= 2) o = _stain(o, tx, ty, 34, 8, 3.5, 143);
      if (stage >= 3) {
        // The panel's cloth torn loose at a corner; smoke above.
        o = _tear(o, tx, ty, 26, 6, 35, 9.5, 1.2, 145);
        o = mix(o, _soot, 0.3 * (1 - ty / 24));
      }
      return o;
    });
  }

  /// The rest: the wheel's rim rubbed shiny, a cracked screen and dials.
  void bits() {
    edit(CabinAtlas.grip, (c, tx, ty) {
      final rub = _n(tx, ty, 3, 151);
      return rub > 0.45 - 0.08 * k ? mix(c, 0xFFB8B4AC, 0.1 * k) : c;
    });
    if (stage < 3) return;
    for (final t in [CabinAtlas.screen, CabinAtlas.gauge]) {
      final cx = t.w / 2 + 2, cy = t.h / 2 - 1;
      edit(t, (c, tx, ty) {
        final a = math.atan2(ty - cy, tx - cx);
        final r = math.sqrt((tx - cx) * (tx - cx) + (ty - cy) * (ty - cy));
        // Cracks from a point: five spokes, a ring.
        final spoke = (a * 5 / math.pi + 0.3).remainder(2).abs();
        if (r > 1 && (spoke < 0.12 * (4 / r).clamp(0.4, 1.5))) {
          return mix(c, 0xFFD8DCE0, 0.6);
        }
        if ((r - 4.5).abs() < 0.4 && _h(tx, ty, 7) > 0.4) {
          return mix(c, 0xFFD8DCE0, 0.5);
        }
        return c;
      });
    }
  }

  // ---- the marks.

  int _mean(Tex t) {
    var r = 0, g = 0, b = 0, n = 0;
    for (var y = t.y.toInt(); y < (t.y + t.h).toInt(); y++) {
      for (var x = t.x.toInt(); x < (t.x + t.w).toInt(); x++) {
        final c = at(x, y);
        r += (c >> 16) & 255;
        g += (c >> 8) & 255;
        b += c & 255;
        n++;
      }
    }
    return 0xFF000000 | (r ~/ n) << 16 | (g ~/ n) << 8 | (b ~/ n);
  }

  /// [c] worn by [t] (0..1): flattened towards [mean], lighter; a hide
  /// creased and cracked, cloth bare and pilled, fur matted.
  int _wornAt(int c, int mean, int tx, int ty, double t, bool hide) {
    if (_fur && !hide) {
      // Matted: the tufts' shine gone, clumped.
      final clump = _n(tx, ty, 2.5, 161);
      return shade(mix(c, mean, 0.6 * t), 1 - 0.18 * t * (clump > 0 ? 1 : 0));
    }
    var o = mix(c, mean, 0.7 * t);
    o = mix(o, 0xFFFFFFFF, 0.2 * t);
    if (hide) {
      // Creases across, and (worn on) fine cracks.
      final crease = _n(tx * 0.4, ty, 2, 163);
      if (crease.abs() < 0.07) o = shade(o, 1 - 0.35 * t);
      if (stage >= 2) {
        final crack = _n(tx, ty, 3, 165).abs() + _n(tx, ty, 1.7, 167).abs();
        if (crack < 0.11 * t + 0.02) o = shade(o, 0.55);
      }
    } else if (_h(tx, ty, 169) > 0.8) {
      o = mix(o, 0xFFFFFFFF, 0.18 * t);
    }
    return o;
  }

  /// [c] with a tide-mark stain centred ([cx], [cy]), radius [r]: a
  /// little darker inside, a ring at its edge.
  int _stain(
    int c,
    int tx,
    int ty,
    double cx,
    double cy,
    double r,
    int seed, {
    double dark = 0.22,
  }) {
    final d =
        math.sqrt((tx - cx) * (tx - cx) + (ty - cy) * (ty - cy)) / r +
        0.22 * _n(tx, ty, 3, seed);
    if (d > 1) return c;
    final s = dark * (0.9 + 0.2 * k);
    if (d > 0.78) return mix(c, _tide, s * 1.6);
    return mix(c, _tide, s * 0.8);
  }

  /// [c] with a tear from ([x0], [y0]) to ([x1], [y1]), [w] texels
  /// across: a dark gap, the foam in it, one lip lit and one shaded.
  int _tear(
    int c,
    int tx,
    int ty,
    double x0,
    double y0,
    double x1,
    double y1,
    double w,
    int seed,
  ) {
    final dx = x1 - x0, dy = y1 - y0;
    final len = math.sqrt(dx * dx + dy * dy);
    final t = ((tx - x0) * dx + (ty - y0) * dy) / (len * len);
    if (t < -0.05 || t > 1.05) return c;
    // Across it, wandering; narrower at its ends.
    final across =
        ((tx - x0) * -dy + (ty - y0) * dx) / len +
        0.9 * _n(t * len, 0, 2.5, seed);
    final open = w * math.sin(math.pi * t.clamp(0.0, 1.0)).clamp(0.35, 1.0);
    final a = across.abs();
    if (a < open * 0.55) {
      return mix(_foam, _foamDark, (_h(tx, ty, seed) * 0.8 + a / open) / 2);
    }
    if (a < open * 0.8) return _gap;
    if (a < open * 1.3) {
      return across > 0 ? mix(c, 0xFFFFFFFF, 0.16) : shade(c, 0.62);
    }
    return c;
  }

  /// [c] scorched round ([cx], [cy]), radius [r]: a dark heart, a brown
  /// edge, soot beyond.
  int _burn(int c, int tx, int ty, double cx, double cy, double r, int seed) {
    final d =
        math.sqrt((tx - cx) * (tx - cx) + (ty - cy) * (ty - cy)) / r +
        0.3 * _n(tx, ty, 2.5, seed);
    if (d < 0.45) return mix(_char, 0xFF2E2620, _h(tx, ty, seed));
    if (d < 0.75) return mix(c, _scorch, 0.75);
    if (d < 1.2) return mix(c, _soot, 0.45 * (1.2 - d) / 0.45 + 0.1);
    return c;
  }
}

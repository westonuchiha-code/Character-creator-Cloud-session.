// The realistic bodies' pictures, painted in code: an even, warm skin
// with only soft, broad light and shade on it, and the face's features
// painted on.
//
// A picture is painted from the figure itself: every texel knows where
// on the skin it is (its sheet's row and column, so its place on the
// body and which way the skin faces there), and is given:
//  - the light on a smooth skin through the corners: soft and broad,
//    no muscle lines, creases or folds drawn on it;
//  - a little shade in the hollows (armpits, under the chin, between
//    the legs);
//  - clean features: eyes, brows, nostrils, lips, the nails.
import 'dart:math' as math;
import 'dart:typed_data';

import 'body_figure.dart';
import 'body_shape.dart';
import 'body_spec.dart';
import 'body_wear.dart';
import 'face_art.dart';
import 'face_look.dart';
import 'face_paint.dart';

typedef _Rgb = (double, double, double);

_Rgb _c(int r, int g, int b) => (r / 255, g / 255, b / 255);
_Rgb _mix(_Rgb a, _Rgb b, double t) {
  t = t.clamp(0.0, 1.0);
  return (
    a.$1 + (b.$1 - a.$1) * t,
    a.$2 + (b.$2 - a.$2) * t,
    a.$3 + (b.$3 - a.$3) * t,
  );
}

_Rgb _ramp(List<_Rgb> p, double t) {
  final s = t.clamp(0.0, 1.0) * (p.length - 1);
  final i = math.min(s.floor(), p.length - 2);
  return _mix(p[i], p[i + 1], s - i);
}

double _hash(int x, int y) {
  var n = (x * 374761393 + y * 668265263) & 0x7fffffff;
  n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff;
  n ^= n >> 16;
  return (n & 0xffff) / 65535.0;
}

double _noise(double x, double y) {
  final xi = x.floor(), yi = y.floor();
  var fx = x - xi, fy = y - yi;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  final a = _hash(xi, yi), b = _hash(xi + 1, yi);
  final c = _hash(xi, yi + 1), d = _hash(xi + 1, yi + 1);
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
}

// How far the place (px, py) is from the line (ax, ay) to (bx, by).
double _seg(double px, double py, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final t = (((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)).clamp(
    0.0,
    1.0,
  );
  final ex = px - ax - dx * t, ey = py - ay - dy * t;
  return math.sqrt(ex * ex + ey * ey);
}

/// The paints: a skin's tones, dark to light, and its tints.
class RSkinTone {
  const RSkinTone(this.tones, this.blush, this.lip, this.nail, this.hair);
  final List<(double, double, double)> tones;
  final (double, double, double) blush, lip, nail, hair;

  /// His: a warm tan.
  static final man = RSkinTone(
    [
      _c(70, 30, 26),
      _c(122, 58, 42),
      _c(174, 96, 64),
      _c(212, 140, 96),
      _c(236, 176, 128),
      _c(250, 212, 166),
    ],
    _c(206, 96, 76),
    _c(176, 96, 84),
    _c(240, 204, 190),
    _c(44, 30, 24),
  );

  /// These paints as the skin whose colour, well lit, is [skin] (a
  /// face's own: the body is of its face's tone).
  RSkinTone matched((double, double, double) skin) {
    final at = _ramp(tones, 0.94);
    final k = (skin.$1 / at.$1, skin.$2 / at.$2, skin.$3 / at.$3);
    _Rgb to(_Rgb c) => (
      (c.$1 * k.$1).clamp(0.0, 1.0),
      (c.$2 * k.$2).clamp(0.0, 1.0),
      (c.$3 * k.$3).clamp(0.0, 1.0),
    );
    // (Its shade and its light keep the face's own hue for the most
    // part: a body of the same skin, not a warmer one.)
    double lum(_Rgb c) => 0.3 * c.$1 + 0.59 * c.$2 + 0.11 * c.$3;
    _Rgb own(_Rgb c) {
      final s = to(c), l = lum(s) / lum(skin);
      return _mix(s, (
        (skin.$1 * l).clamp(0.0, 1.0),
        (skin.$2 * l).clamp(0.0, 1.0),
        (skin.$3 * l).clamp(0.0, 1.0),
      ), 0.7);
    }

    return RSkinTone(
      [for (final t in tones) own(t)],
      to(blush),
      to(lip),
      to(nail),
      hair,
    );
  }

  /// Hers: lighter and rosier.
  static final woman = RSkinTone(
    [
      _c(84, 38, 36),
      _c(140, 70, 58),
      _c(192, 112, 90),
      _c(226, 156, 126),
      _c(244, 192, 162),
      _c(253, 222, 198),
    ],
    _c(228, 110, 100),
    _c(198, 80, 88),
    _c(246, 210, 202),
    _c(52, 34, 28),
  );
}

// A place on the skin as the painter sees it.
class _At {
  _At(this.sheet);
  final String sheet;

  // Its sheet's row and column.
  double row = 0, col = 0;

  // Where it is on the figure as drawn.
  double x = 0, y = 0, z = 0;

  // Along a limb (0, 1, 2: its joints) and round it (degrees: 0 the
  // front, 90 out, 180 the back, 270 in); on the head: its share of the
  // head's height above the chin, and its place from the head's middle
  // and out of its upright line (shares too).
  double t = 0, psi = 0, h = 0, hx = 0, hz = 0;

  // 1 on the trunk's (or a leg's) front, 0 behind.
  double front = 0;
}

class _Painter {
  _Painter(this.sex, this.stubble, this.look)
    : m = RModel.of(sex, look.outline),
      face = RFacePainter.of(look, sex) {
    tone = (sex == RealisticSex.female ? RSkinTone.woman : RSkinTone.man)
        .matched(face.skin);
  }
  final RFaceLook look;
  final RFacePainter face;
  final RealisticSex sex;
  final double stubble;
  final RModel m;
  late final RSkinTone tone;
  RFigure get f => m.f;
  bool get fem => f.female;

  // ---- the hollows' shade (1: none)

  double hollow(_At p) {
    var k = 1.0;
    double ball(double cx, double cy, double cz, double r, double a) {
      final dx = p.x.abs() - cx, dy = p.y - cy, dz = p.z - cz;
      return 1 - a * math.exp(-(dx * dx + dy * dy + dz * dz) / (r * r));
    }

    final root = f.armRoot;
    // The armpit; under the chin; between the legs.
    k *= ball(
      f.shoulderX + root[2],
      f.shoulderY + root[3] - 0.01,
      -0.005,
      0.07,
      0.3,
    );
    k *= ball(0, f.chinY - 0.04, 0.02, 0.07, 0.17);
    k *= ball(0, f.crotchY - 0.01, 0, 0.085, 0.22);
    return k;
  }

  // ---- the light

  // The painted light on skin facing (nx, ny, nz): the sky's from above
  // all round, a key from in front and one from behind (a body is seen
  // from behind as often), the sides between turned away.
  static double light(double nx, double ny, double nz) {
    final dome = 0.5 + 0.5 * ny;
    final key = math.max(0.0, 0.3 * ny + 0.95 * nz);
    final rear = math.max(0.0, 0.3 * ny - 0.95 * nz);
    final fb = math.max(key, rear);
    return 0.36 + 0.2 * dome + 0.4 * fb;
  }

  // ---- the colours

  _Rgb skin(_At p, double tn) {
    // An even skin: one tone, lighter and darker only as the broad
    // forms turn.
    var c = _ramp(tone.tones, tn);
    final r = p.psi * math.pi / 180;
    switch (p.sheet) {
      case 'core':
        c = _necked(_trunkTint(c, p), p);
      case 'head':
        c = _head(c, p);
      case 'palm':
        // The palm is paler.
        final palm = math.max(0.0, -math.sin(r));
        c = _mix(c, _mix(tone.tones[5], tone.blush, 0.25), 0.4 * palm);
      case 'finger0' || 'finger1' || 'finger2' || 'finger3' || 'thumb':
        c = _finger(c, p);
      case 'foot':
        c = _foot(c, p);
      case 'earFront':
        c = _ear(p);
      case 'earBack':
        final t = face.skin;
        c = (t.$1 * 0.8, t.$2 * 0.76, t.$3 * 0.74);
    }
    return c;
  }

  _Rgb _trunkTint(_Rgb c, _At p) {
    final ax = p.x.abs();
    if (!fem) {
      // His nipples.
      final dx = ax - 0.098, dy = p.y - 1.303;
      final n = p.front * rSmooth(0.0125, 0.0085, math.sqrt(dx * dx + dy * dy));
      c = _mix(c, _mix(tone.tones[1], tone.blush, 0.45), 0.75 * n);
    }
    // The navel's dark.
    final navel = f.spineY + (fem ? -0.012 : -0.035);
    return _mix(
      c,
      tone.tones[0],
      0.5 * p.front * rBell2(p.x, p.y - navel - 0.002, 0.0045, 0.006),
    );
  }

  _Rgb _finger(_Rgb c, _At p) {
    final thumb = p.sheet == 'thumb';
    final rows = thumb ? 3.0 : 4.0;
    final v = p.row / rows, u = (p.col / 4) % 1;
    // (Its back is the half of its picture about 5/8 across; the palm's
    // side about 1/8.)
    final palm = rSmooth(0.24, 0.14, (u - 0.125).abs());
    c = _mix(c, _mix(tone.tones[5], tone.blush, 0.25), 0.35 * palm);
    // The nail.
    final n0 = thumb ? 0.66 : 0.72;
    final nail =
        rSmooth(0.105, 0.085, (u - 0.625).abs()) *
        rSmooth(n0, n0 + 0.03, v) *
        rSmooth(0.955, 0.925, v);
    return _mix(c, tone.nail, 0.85 * nail);
  }

  _Rgb _foot(_Rgb c, _At p) {
    // (Columns: 0 under the middle, out, over the top at 5, in. Rows:
    // the heel, eight rings, the toes' tip.)
    final top = rSmooth(2.6, 3.6, p.col) * rSmooth(7.4, 6.4, p.col);
    // The toes: five across the front, the big one inside (the higher
    // columns), each with its nail; soft lines between them.
    final across = ((p.col - 3.1) / 4.1).clamp(0.0, 1.0);
    const edges = [0.0, 0.17, 0.33, 0.49, 0.67, 1.0];
    final toes = rSmooth(7.2, 7.7, p.row) * top;
    for (var i = 1; i < 5; i++) {
      c = _mix(c, tone.tones[1], 0.4 * toes * rBell(across - edges[i], 0.02));
    }
    for (var i = 0; i < 5; i++) {
      final mid = (edges[i] + edges[i + 1]) / 2;
      final w = (edges[i + 1] - edges[i]) / 2;
      final nail =
          rSmooth(w * 0.78, w * 0.6, (across - mid).abs()) *
          rSmooth(8.0, 8.1, p.row) *
          rSmooth(8.6, 8.48, p.row) *
          top;
      c = _mix(c, tone.nail, 0.8 * nail);
    }
    return c;
  }

  // ---- the head

  // The head's skin is the face's own pictures (`face_paint.dart`): the
  // bare face from in front, the back of the head from behind, with the
  // light the pictures have in them. Under the jaw it runs into the
  // body's painted skin, which is matched to it.
  _Rgb _head(_Rgb c, _At p) {
    var t = face.headSkin(p.hx, p.h, p.hz);
    final deg = math.atan2(p.hx.abs(), p.hz) * 180 / math.pi;
    if (!face.hasSide) {
      // (A fine grain where the skin is the pictures' broad colour
      // only.)
      final plain = math.max(RFaceMap.turned(p.hx, p.h), rSmooth(60, 75, deg));
      final g =
          1 +
          0.05 *
              plain *
              (_noise(deg * 1.9 * (p.hx < 0 ? -1 : 1) + 40, p.h * 150) +
                  _noise(deg * 4.1 + 9, p.h * 330) -
                  1);
      t = (t.$1 * g, t.$2 * g, t.$3 * g);
    }
    // (What of the head's sheet is neck, under the skull and behind
    // and under the jaw, is the neck's own skin.)
    final own = m.form.headRadius(deg, p.h).$2;
    if (face.hasSide) return _mix(_necked(c, p), t, own);
    return _mix(_necked(c, p), t, own * rSmooth(-0.045, 0.0, p.h));
  }

  // The neck: one skin from the jaw to the chest. Under the jaw and the
  // skull it is the head's own skin in the jaw's shade, and by the
  // collar the body's own [c]: no band where the head's pictures end.
  _Rgb _necked(_Rgb c, _At p) {
    if (p.h > 0.42 || p.h < -0.4) return c;
    if (face.hasSide) {
      // (A whole head: the neck is its plain skin in the head's one
      // light, the body's own by the collar.)
      final deg = math.atan2(p.hx.abs(), p.hz) * 180 / math.pi;
      return _mix(
        face.plainSkin(p.hx, p.h, deg),
        c,
        rSmooth(-0.02, -0.36, p.h),
      );
    }
    // (The head's pictures run on down past their rims in the rims'
    // own broad colour: the jaw's and the nape's shade.)
    final top = face.headSkin(p.hx, p.h, p.hz, broad: true);
    final deg = math.atan2(p.hx.abs(), p.hz) * 180 / math.pi;
    // The jaw's shadow: darkest on the floor under the chin, lighter
    // down the throat and round to the nape.
    final k =
        1 -
        0.2 * rSmooth(0.13, 0.27, p.hz) * rSmooth(-0.2, -0.03, p.h) -
        0.13 *
            rSmooth(0.32, -0.02, p.h) *
            rSmooth(-0.36, -0.1, p.h) *
            rSmooth(135, 60, deg);
    final t = _mix(top, c, rSmooth(0.02, -0.36, p.h));
    return (t.$1 * k, t.$2 * k, t.$3 * k);
  }

  // An ear's outer face: an ear seen from the side, in this skin.
  _Rgb _ear(_At p) {
    if (face.hasEars) return face.earSkin(p.hx, p.hz, p.h);
    final t = RFaceArt.earSide;
    final back = p.hz + 0.02;
    final s = Float64List(4);
    t.sample(44.5 + back * 285, 10 + (0.607 - p.h) * 205, s);
    final k = _earTone;
    return (
      (s[0] * k.$1).clamp(0.0, 1.0),
      (s[1] * k.$2).clamp(0.0, 1.0),
      (s[2] * k.$3).clamp(0.0, 1.0),
    );
  }

  late final _Rgb _earTone = () {
    // (The ear's lit skin in its picture, against this face's.)
    final t = RFaceArt.earSide;
    var all = 0.0;
    for (var i = 0; i < t.w * t.h; i++) {
      all += t.px[i * 4] + t.px[i * 4 + 1] + t.px[i * 4 + 2];
    }
    all /= t.w * t.h;
    var r = 0.0, g = 0.0, b = 0.0, c = 0;
    for (var i = 0; i < t.w * t.h; i++) {
      if (t.px[i * 4] + t.px[i * 4 + 1] + t.px[i * 4 + 2] < all) continue;
      r += t.px[i * 4];
      g += t.px[i * 4 + 1];
      b += t.px[i * 4 + 2];
      c++;
    }
    final side = face.headSkin(0.3, 0.45, 0.0);
    return (side.$1 * c / r, side.$2 * c / g, side.$3 * c / b);
  }();

  // ---- the cloth

  // The underwear's picture at a place: its colour and whether it
  // covers it.
  (_Rgb, double) cloth(_At p, double tn) {
    final at = RWearAt(f, (p.x, p.y, p.z), p.front, leg: p.sheet == 'leg');
    var inside = -1.0;
    RWear? what;
    for (final w in RWear.underwear(sex)) {
      final v = w.inside(at);
      if (v > inside) {
        inside = v;
        what = w;
      }
    }
    if (what == null || inside <= 0) return ((0.92, 0.92, 0.91), 0);
    // Soft cotton, its shade cool, the light painted on it as on the
    // skin under it.
    final shade = fem ? _c(150, 146, 164) : _c(96, 106, 132);
    final mid = fem ? _c(228, 224, 230) : _c(168, 180, 204);
    final lit = fem ? _c(253, 251, 250) : _c(224, 232, 244);
    var c = _ramp([shade, mid, lit], (tn * 1.08 - 0.02).clamp(0.0, 1.0));
    final weave = _noise(p.x * 900 + p.z * 700, p.y * 900) - 0.5;
    c = _mix(c, shade, (0.06 * weave + 0.03).clamp(0.0, 1.0));
    // The hems: a stitched edge all round.
    c = _mix(c, _mix(mid, shade, 0.5), 0.5 * rSmooth(0.0085, 0.006, inside));
    c = _mix(c, shade, 0.5 * rBell(inside - 0.0078, 0.0011));
    if (what.slot == 'bottom') {
      if (!fem) {
        // His trunks' waistband and the pouch's two seams.
        final waist = f.hipsY + 0.022 - 0.014 * p.front;
        final band = p.sheet == 'core'
            ? rSmooth(0.03, 0.027, waist - p.y)
            : 0.0;
        c = _mix(c, _mix(_c(58, 64, 84), _c(30, 34, 48), 0.6 - 0.6 * tn), band);
        final seam = _seg(
          p.x.abs(),
          p.y,
          0.012,
          waist - 0.03,
          0.045,
          f.crotchY - 0.004,
        );
        c = _mix(c, shade, 0.45 * p.front * rBell(seam, 0.0022) * (1 - band));
      } else {
        // Her briefs' soft edge.
        c = _mix(c, lit, 0.35 * rBell(inside - 0.003, 0.002));
      }
    } else {
      // Her bra: the band under the cups and each cup's seam.
      final sy = p.y - f.shoulderY;
      c = _mix(c, _mix(mid, shade, 0.35), 0.5 * rSmooth(-0.154, -0.158, sy));
      final seam = _seg(p.x.abs(), sy, 0.08, -0.05, 0.082, -0.158);
      c = _mix(c, shade, 0.3 * p.front * rBell(seam, 0.0018));
    }
    return (c, 1);
  }
}

/// The pictures of a body, painted: the skin's and its underwear's
/// (RGBA, [size] square; the underwear's is see-through where there is
/// no cloth). They depend on which body it is and on [stubble] only,
/// not on the sliders: paint once, export many.
class RealisticPictures {
  RealisticPictures(
    this.sex,
    this.size,
    this.stubble,
    this.skin,
    this.under, {
    RFaceLook? face,
  }) : face =
           face ??
           (sex == RealisticSex.female ? RFaceLook.woman : RFaceLook.man);
  final RealisticSex sex;

  /// The face whose skin this is (the head's skin is its bare face's,
  /// the body's is matched to it).
  final RFaceLook face;
  final int size;
  final double stubble;
  final Uint8List skin, under;

  /// [fine]: how many times finer each way it is painted before being
  /// brought down to size (its edges come out painted, not stepped).
  factory RealisticPictures.paint(
    RealisticSex sex, {
    int size = 1024,
    int fine = 2,
    double stubble = 0,
    RFaceLook? face,
  }) {
    face ??= sex == RealisticSex.female ? RFaceLook.woman : RFaceLook.man;
    final p = _Painter(sex, stubble, face);
    final m = p.m;
    final n = size * fine;
    final scale = n / RAtlas.size;
    final skin = Float32List(n * n * 3), under = Float32List(n * n * 4);
    final done = Uint8List(n * n);
    final (_, nor) = RealisticBody.place(m, realisticBase(sex));
    for (final s in m.sheets) {
      if (s.page != RPage.skin) continue;
      _sheet(p, s, nor, n, scale, skin, under, done);
    }

    // Down to size.
    final outSkin = Uint8List(size * size * 4);
    final outUnder = Uint8List(size * size * 4);
    final filled = Uint8List(size * size);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        var r = 0.0, g = 0.0, b = 0.0, cnt = 0;
        var ur = 0.0, ug = 0.0, ub = 0.0, ua = 0.0;
        for (var dy = 0; dy < fine; dy++) {
          for (var dx = 0; dx < fine; dx++) {
            final i = (y * fine + dy) * n + x * fine + dx;
            if (done[i] == 1) {
              r += skin[i * 3];
              g += skin[i * 3 + 1];
              b += skin[i * 3 + 2];
              cnt++;
            }
            final a = under[i * 4 + 3];
            ur += under[i * 4] * a;
            ug += under[i * 4 + 1] * a;
            ub += under[i * 4 + 2] * a;
            ua += a;
          }
        }
        final o = (y * size + x) * 4;
        // (Unused corners of the picture: a mid skin.)
        final c = cnt > 0 ? (r / cnt, g / cnt, b / cnt) : p.tone.tones[3];
        outSkin[o] = (c.$1 * 255).round().clamp(0, 255);
        outSkin[o + 1] = (c.$2 * 255).round().clamp(0, 255);
        outSkin[o + 2] = (c.$3 * 255).round().clamp(0, 255);
        outSkin[o + 3] = 255;
        if (ua > 0) {
          outUnder[o] = (ur / ua * 255).round().clamp(0, 255);
          outUnder[o + 1] = (ug / ua * 255).round().clamp(0, 255);
          outUnder[o + 2] = (ub / ua * 255).round().clamp(0, 255);
          filled[y * size + x] = 1;
        } else {
          outUnder[o] = 236;
          outUnder[o + 1] = 234;
          outUnder[o + 2] = 232;
        }
        outUnder[o + 3] = (ua / (fine * fine) * 255).round().clamp(0, 255);
      }
    }
    _bleed(outUnder, filled, size);
    return RealisticPictures(sex, size, stubble, outSkin, outUnder, face: face);
  }

  // Paints one sheet's piece of the pictures.
  static void _sheet(
    _Painter p,
    RSheet s,
    List<V3> nor,
    int n,
    double scale,
    Float32List skin,
    Float32List under,
    Uint8List done,
  ) {
    final m = p.m;
    final r0 = s.zones.map((z) => z.$2).reduce(math.min);
    final r1 = s.zones.map((z) => z.$3).reduce(math.max);
    final x0 = (s.rect.$1 * scale).round(), y0 = (s.rect.$2 * scale).round();
    final w = (s.rect.$3 * scale).round(), h = (s.rect.$4 * scale).round();
    final pad = RAtlas.pad * scale;
    final period = s.cols - 1;
    V3 corner(int i, int j) => m
        .corners[s.at(i.clamp(0, s.rows - 1), ((j % period) + period) % period)]
        .at;
    final wa = Float64List(4), wb = Float64List(4);
    void weights(Float64List o, double t) {
      o[0] = ((-t + 2) * t - 1) * t / 2;
      o[1] = ((3 * t - 5) * t * t + 2) / 2;
      o[2] = ((-3 * t + 4) * t + 1) * t / 2;
      o[3] = (t - 1) * t * t / 2;
    }

    // A smooth skin through the corners.
    V3 surface(double row, double col) {
      final i = row.floor().clamp(r0, r1 - 1);
      final j = col.floor().clamp(0, period - 1);
      weights(wa, row - i);
      weights(wb, col - j);
      var x = 0.0, y = 0.0, z = 0.0;
      for (var di = 0; di < 4; di++) {
        for (var dj = 0; dj < 4; dj++) {
          final c = corner(i - 1 + di, j - 1 + dj);
          final k = wa[di] * wb[dj];
          x += c.$1 * k;
          y += c.$2 * k;
          z += c.$3 * k;
        }
      }
      return (x, y, z);
    }

    double find(List<double> t, double v, int lo, int hi) {
      if (v <= t[lo]) return lo.toDouble();
      for (var i = lo + 1; i <= hi; i++) {
        if (v <= t[i]) {
          final d = t[i] - t[i - 1];
          return d <= 0 ? i.toDouble() : i - 1 + (v - t[i - 1]) / d;
        }
      }
      return hi.toDouble();
    }

    // Which way is out: by a corner's own normal.
    var outSign = 1.0;
    {
      final i = (r0 + r1) / 2, j = period / 4;
      final a = surface(i, j), b = surface(i, j + 0.2), c = surface(i + 0.2, j);
      final tb = (b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3);
      final ta = (c.$1 - a.$1, c.$2 - a.$2, c.$3 - a.$3);
      final cr = (
        tb.$2 * ta.$3 - tb.$3 * ta.$2,
        tb.$3 * ta.$1 - tb.$1 * ta.$3,
        tb.$1 * ta.$2 - tb.$2 * ta.$1,
      );
      final nn = nor[s.at(i.round(), j.round())];
      if (cr.$1 * nn.$1 + cr.$2 * nn.$2 + cr.$3 * nn.$3 < 0) outSign = -1;
    }

    // Every texel's place.
    final count = w * h;
    final rows = Float32List(count), cols = Float32List(count);
    final px = Float32List(count), py = Float32List(count);
    final pz = Float32List(count);
    final core =
        s.name == 'core' || s.name == 'head' || s.name.startsWith('ear');
    final armTab = <double>[
      for (final (i, t) in RModel.armT.indexed) ...[i + 3.0, t],
    ];
    final legTab = <double>[
      for (final (i, t) in RModel.legT.indexed) ...[i + 1.0, t],
    ];
    _At place(int k) {
      final row = rows[k], col = cols[k];
      final at = _At(s.name)
        ..row = row
        ..col = col
        ..x = px[k]
        ..y = py[k]
        ..z = pz[k];
      if (core) {
        at
          ..front = rSmooth(6.6, 5.4, (col - 12).abs())
          ..h = (at.y - p.f.chinY) / p.f.headH
          ..hx = at.x / p.f.headH
          ..hz = (at.z - p.f.headZ) / p.f.headH;
      } else if (s.name == 'arm') {
        at
          ..psi = (270 + col * 36) % 360
          ..t = row <= 3 ? RModel.armT[0] * row / 3 : rTab(armTab, row);
      } else if (s.name == 'leg') {
        at.psi = (270 + col * 360 / (RModel.legCols - 1)) % 360;
        at
          ..front = rSmooth(-0.1, 0.1, math.cos(at.psi * math.pi / 180))
          ..t = row <= 1
              ? 0.14 + (RModel.legT[0] - 0.14) * row
              : rTab(legTab, row);
      } else if (s.name == 'palm') {
        at.psi = (270 + col * 36) % 360;
      }
      return at;
    }

    for (var yy = 0; yy < h; yy++) {
      final v = ((yy + 0.5 - pad) / (h - 2 * pad)).clamp(0.0, 1.0);
      final row = find(s.v, v, r0, r1);
      for (var xx = 0; xx < w; xx++) {
        final u = ((xx + 0.5 - pad) / (w - 2 * pad)).clamp(0.0, 1.0);
        final col = find(s.u, u, 0, s.cols - 1);
        final k = yy * w + xx;
        final q = surface(row, col);
        rows[k] = row;
        cols[k] = col;
        px[k] = q.$1;
        py[k] = q.$2;
        pz[k] = q.$3;
      }
    }
    double headH(double row) {
      final i = row.floor().clamp(0, m.coreY.length - 2);
      final y = m.coreY[i] + (m.coreY[i + 1] - m.coreY[i]) * (row - i);
      return (y - p.f.chinY) / p.f.headH;
    }

    V3 normalAt(
      Float32List ax,
      Float32List ay,
      Float32List az,
      int xx,
      int yy,
    ) {
      final xa = math.max(xx - 1, 0), xb = math.min(xx + 1, w - 1);
      final ya = math.max(yy - 1, 0), yb = math.min(yy + 1, h - 1);
      final ux = ax[yy * w + xb] - ax[yy * w + xa];
      final uy = ay[yy * w + xb] - ay[yy * w + xa];
      final uz = az[yy * w + xb] - az[yy * w + xa];
      final vx = ax[yb * w + xx] - ax[ya * w + xx];
      final vy = ay[yb * w + xx] - ay[ya * w + xx];
      final vz = az[yb * w + xx] - az[ya * w + xx];
      final nx = uy * vz - uz * vy, ny = uz * vx - ux * vz;
      final nz = ux * vy - uy * vx;
      final l = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (l < 1e-13) return (0, 0, 0);
      return (nx * outSign / l, ny * outSign / l, nz * outSign / l);
    }

    // Whether the corner ([i], [j]) is on this sheet's edge: its first
    // or last row, or the rim of an opening.
    bool joined(int i, int j) {
      if (i <= r0 || i >= r1) return true;
      final hole = s.hole;
      if (hole == null) return false;
      for (final (di, dj) in const [(0, 0), (-1, 0), (0, -1), (-1, -1)]) {
        final a = i + di, b = j + dj;
        if (a < 0 || b < 0 || a >= s.rows - 1 || b >= s.cols - 1) continue;
        if (hole(a, b)) return true;
      }
      return false;
    }

    // (The margins take the colour of the edge beside them.)
    final in0 = math.min(pad.ceil() + 1, (math.min(w, h) - 1) ~/ 2);
    final wearable = s.name == 'core' || s.name == 'leg';
    final col = Float32List(count * 3), cl = Float32List(count * 4);
    for (var yy = in0; yy < h - in0; yy++) {
      for (var xx = in0; xx < w - in0; xx++) {
        final k = yy * w + xx;
        var nn = normalAt(px, py, pz, xx, yy);
        // (Where a sheet closes to a point: the way the skin beside it
        // faces.)
        for (final o in const [3, -3, 6, -6, 10, -10]) {
          if (nn != (0.0, 0.0, 0.0)) break;
          final y2 = (yy + o).clamp(in0, h - in0 - 1);
          nn = normalAt(px, py, pz, xx, y2);
        }
        // Where this sheet meets another (a leg under the trunk, an arm
        // in its opening, a hand on the wrist) the skin faces as the
        // figure's own corners do there, which both sheets share: the
        // light runs on across the join.
        {
          final i = rows[k].floor().clamp(r0, r1 - 1);
          final j = cols[k].floor().clamp(0, period - 1);
          final a = rows[k] - i, b = cols[k] - j;
          var e = 0.0, wx = 0.0, wy = 0.0, wz = 0.0;
          for (final (di, dj, wt) in [
            (0, 0, (1 - a) * (1 - b)),
            (1, 0, a * (1 - b)),
            (0, 1, (1 - a) * b),
            (1, 1, a * b),
          ]) {
            final c = s.at(i + di, (j + dj) % period);
            final v = nor[c];
            wx += v.$1 * wt;
            wy += v.$2 * wt;
            wz += v.$3 * wt;
            if (joined(i + di, j + dj)) e += wt;
          }
          // (Everywhere a good half is the corners' own facing: the
          // skin between them is smoother than the curve through them.)
          e = math.max(e, 0.5);
          {
            final plain = normalAt(px, py, pz, xx, yy);
            final t = nn == (0.0, 0.0, 0.0) ? 1.0 : e * e * (3 - 2 * e);
            final x = nn.$1 + (wx + nn.$1 - plain.$1 - nn.$1) * t;
            final y = nn.$2 + (wy + nn.$2 - plain.$2 - nn.$2) * t;
            final z = nn.$3 + (wz + nn.$3 - plain.$3 - nn.$3) * t;
            final l = math.sqrt(x * x + y * y + z * z);
            if (l > 1e-9) nn = (x / l, y / l, z / l);
          }
        }
        if (nn == (0.0, 0.0, 0.0)) nn = (0, 1, 0);
        final at = place(k);
        // (Under the jaw the skin turns faster than its corners can
        // say, and a hard shadow there would show every one of them:
        // the light takes it as nearly upright, and the hollow under
        // the chin, soft, is the shade.)
        if (s.name == 'head' && nn.$2 < 0) {
          // (What it loses of facing down it gains of facing out, as the
          // neck's round does.)
          final d = 0.93 * rSmooth(0.16, 0.08, headH(rows[k]));
          final rx = at.hx, rz = at.hz + 0.07;
          final rl = math.sqrt(rx * rx + rz * rz) + 1e-9;
          final lost = -nn.$2 * d;
          final x = nn.$1 + rx / rl * lost, z = nn.$3 + rz / rl * lost;
          final ny = nn.$2 * (1 - d);
          final l = math.sqrt(x * x + ny * ny + z * z);
          if (l > 1e-9) nn = (x / l, ny / l, z / l);
        }
        final li = _Painter.light(nn.$1, nn.$2, nn.$3);
        final tn = (li * p.hollow(at)).clamp(0.0, 1.0);
        final c = p.skin(at, tn);
        col[k * 3] = c.$1;
        col[k * 3 + 1] = c.$2;
        col[k * 3 + 2] = c.$3;
        if (wearable) {
          final (cc, a) = p.cloth(at, tn);
          cl[k * 4] = cc.$1;
          cl[k * 4 + 1] = cc.$2;
          cl[k * 4 + 2] = cc.$3;
          cl[k * 4 + 3] = a;
        }
      }
    }
    for (var yy = 0; yy < h; yy++) {
      final sy = yy.clamp(in0, h - in0 - 1);
      for (var xx = 0; xx < w; xx++) {
        final gx = x0 + xx, gy = y0 + yy;
        if (gx < 0 || gy < 0 || gx >= n || gy >= n) continue;
        final k = sy * w + xx.clamp(in0, w - in0 - 1), g = gy * n + gx;
        skin[g * 3] = col[k * 3];
        skin[g * 3 + 1] = col[k * 3 + 1];
        skin[g * 3 + 2] = col[k * 3 + 2];
        done[g] = 1;
        if (wearable) {
          under[g * 4] = cl[k * 4];
          under[g * 4 + 1] = cl[k * 4 + 1];
          under[g * 4 + 2] = cl[k * 4 + 2];
          under[g * 4 + 3] = cl[k * 4 + 3];
        }
      }
    }
  }

  // Carries the cloth's colour out over the see-through texels beside
  // it, so a blurred edge never shows a rim of another colour.
  static void _bleed(Uint8List p, Uint8List filled, int size) {
    for (var pass = 0; pass < 6; pass++) {
      final was = Uint8List.fromList(filled);
      for (var y = 0; y < size; y++) {
        for (var x = 0; x < size; x++) {
          if (was[y * size + x] == 1) continue;
          var r = 0, g = 0, b = 0, c = 0;
          for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            final xx = x + dx, yy = y + dy;
            if (xx < 0 || yy < 0 || xx >= size || yy >= size) continue;
            if (was[yy * size + xx] == 0) continue;
            final q = (yy * size + xx) * 4;
            r += p[q];
            g += p[q + 1];
            b += p[q + 2];
            c++;
          }
          if (c == 0) continue;
          final o = (y * size + x) * 4;
          p[o] = r ~/ c;
          p[o + 1] = g ~/ c;
          p[o + 2] = b ~/ c;
          filled[y * size + x] = 1;
        }
      }
    }
  }
}

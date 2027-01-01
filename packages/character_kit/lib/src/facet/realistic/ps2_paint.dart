// The low-poly figures' one picture (`ps2_shape.dart`), painted as the
// early 2000s painted theirs: small, soft, every fold, seam, pocket,
// lace and print brushed in, and the light itself (the shade under a
// hem, the turn of a sleeve) painted with them. Nothing in it is a
// photograph of cloth; the face is the face painter's own
// (`face_paint.dart`), laid round the head.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../parts.dart' show ColorChannel, PartSlot;
import 'body_figure.dart';
import 'face_art.dart' show RFaceArt;
import 'face_look.dart';
import 'face_paint.dart';
import 'body_shape.dart' show RForm;
import 'body_shape.dart' show RPage;
import 'hair_pictures.g.dart';
import 'low_skirt.dart' show LowSkirtBody;
import 'ps2_reach.dart' show ps2BustLift;
import 'ps2_shape.dart';
import 'skin_mark_places.dart';

part 'ps2_bag_paint.dart';
part 'ps2_beard_paint.dart';
part 'ps2_bib_paint.dart';
part 'ps2_coat_paint.dart';
part 'ps2_more_paint.dart';
part 'ps2_photo_paint.dart';
part 'ps2_punk_paint.dart';
part 'ps2_denim_paint.dart';
part 'ps2_film_paint.dart';
part 'ps2_scarf_paint.dart';
part 'ps2_shoe_paint.dart';
part 'ps2_gear_paint.dart';
part 'ps2_glasses_paint.dart';
part 'ps2_hair_paint.dart';
part 'ps2_harness_paint.dart';
part 'ps2_piece_paint.dart';
part 'ps2_plain_paint.dart';
part 'ps2_skin_paint.dart';
part 'ps2_skirt_paint.dart';
part 'ps2_strap_paint.dart';
part 'ps2_tailored_paint.dart';
part 'ps2_top_paint.dart';
part 'ps2_trouser_paint.dart';
part 'ps2_under_paint.dart';
part 'ps2_wear_paint.dart';

typedef _Rgb = (double, double, double);

_Rgb _mix(_Rgb a, _Rgb b, double t) {
  final k = t.clamp(0.0, 1.0);
  return (
    a.$1 + (b.$1 - a.$1) * k,
    a.$2 + (b.$2 - a.$2) * k,
    a.$3 + (b.$3 - a.$3) * k,
  );
}

_Rgb _mul(_Rgb a, double k) => (a.$1 * k, a.$2 * k, a.$3 * k);

double _hash(int x, int y) {
  var h = (x * 374761393 + y * 668265263) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  return ((h ^ (h >> 16)) & 0xffff) / 65535.0;
}

// Smooth noise, 0-1.
double _noise(double x, double y) {
  final x0 = x.floor(), y0 = y.floor();
  final fx = x - x0, fy = y - y0;
  final sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  final a = _hash(x0, y0), b = _hash(x0 + 1, y0);
  final c = _hash(x0, y0 + 1), d = _hash(x0 + 1, y0 + 1);
  return a + (b - a) * sx + (c - a) * sy + (a - b - c + d) * sx * sy;
}

double _fbm(double x, double y) =>
    0.57 * _noise(x, y) +
    0.29 * _noise(x * 2.1 + 7, y * 2.1 + 3) +
    0.14 * _noise(x * 4.3 + 1, y * 4.3 + 9);

double _seg(double px, double py, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final l = dx * dx + dy * dy;
  final t = l == 0
      ? 0.0
      : (((px - ax) * dx + (py - ay) * dy) / l).clamp(0.0, 1.0);
  final ex = px - ax - dx * t, ey = py - ay - dy * t;
  return math.sqrt(ex * ex + ey * ey);
}

// How far inside a box (negative: inside).
double _box(double px, double py, double cx, double cy, double hx, double hy) {
  final dx = (px - cx).abs() - hx, dy = (py - cy).abs() - hy;
  final ox = math.max(dx, 0.0), oy = math.max(dy, 0.0);
  return math.sqrt(ox * ox + oy * oy) + math.min(math.max(dx, dy), 0.0);
}

// How far from a shape's edge (negative: inside it).
double _poly(List<double> v, double px, double py) {
  final n = v.length ~/ 2;
  var d = double.infinity;
  var inside = false;
  for (var i = 0, j = n - 1; i < n; j = i++) {
    final ax = v[i * 2], ay = v[i * 2 + 1];
    final bx = v[j * 2], by = v[j * 2 + 1];
    d = math.min(d, _seg(px, py, ax, ay, bx, by));
    if ((ay > py) != (by > py) && px < (bx - ax) * (py - ay) / (by - ay) + ax) {
      inside = !inside;
    }
  }
  return inside ? -d : d;
}

// A place on a sheet as the painter sees it.
class _At {
  late PSheet sheet;

  /// Across and down its piece (0-1), and its row counted with its part.
  double u = 0, v = 0, row = 0;

  /// What its column and row are on the figure.
  double col = 0, rowP = 0;

  /// Where it is and which way it faces.
  double x = 0, y = 0, z = 0, nx = 0, ny = 0, nz = 0;

  /// How much it is an arm's (0 the trunk's, 0.5 the shoulder's join).
  double arm = 0;

  /// Where it is with the body's sliders, and the same place on the right
  /// side's piece ([sided]), asked only when there are marks on the skin.
  V3 real = (0, 0, 0), realR = (0, 0, 0);
  bool sided = false;
}

/// A low-poly figure's picture.
class Ps2Picture {
  Ps2Picture(this.size, this.rgba, [this.right]);
  final int size;

  /// [size] by [size], RGBA (all of it opaque).
  final Uint8List rgba;

  /// The right arm's, leg's and hand's own, laid out the same: only when
  /// marks on the skin make them differ from the left's.
  final Uint8List? right;

  /// Both beside each other, as a file has them ([width] by [size]).
  int get width => right == null ? size : size * 2;
  late final Uint8List whole = () {
    final r = right;
    if (r == null) return rgba;
    final row = size * 4, out = Uint8List(row * 2 * size);
    for (var y = 0; y < size; y++) {
      out.setRange(y * row * 2, y * row * 2 + row, rgba, y * row);
      out.setRange(y * row * 2 + row, (y + 1) * row * 2, r, y * row);
    }
    return out;
  }();

  static final _made = <String, Ps2Picture>{};
  static final _under = <String, Float32List>{};

  /// The picture of [model] with the face [look], [size] texels a side
  /// (512, or 256 for a console of the time). Kept: it is the same
  /// however the body's sliders stand, but for the muscles painted
  /// on it: [abs] and [tone] (`RBodyShape`), how deep the shade is
  /// between a woman's breasts ([bust], her slider, in tenths), and the
  /// [marks].
  static Ps2Picture of(
    Ps2Model model,
    RFaceLook look, {
    int size = 512,
    double abs = 0,
    double tone = 0,
    double bust = 0,
    SkinMarkPlaces? marks,
    bool openJacket = false,
    bool openShoe = false,
  }) {
    final full = model.f.female ? (bust * 10).round() / 10 : 0.0;
    final plain =
        '${model.sex.name} ${model.wear.paintKey} ${look.key} $size $abs $tone '
        '$full${openJacket ? ' open' : ''}${openShoe ? ' foot' : ''}';
    final key = '$plain ${marks?.key ?? ''}';
    if (_made.length > 6) _made.clear();
    return _made.putIfAbsent(key, () {
      final by = _Ps2Painter(model, look)
        ..abs = abs
        ..tone = tone
        ..bust = full
        ..openJacket = openJacket
        ..openShoe = openShoe;
      if (marks == null) return Ps2Picture(size, by.paint(size));
      // (What is under the marks is kept: only the skin they are on is
      // painted again.)
      if (_under.length > 2) _under.clear();
      final under = _under.putIfAbsent(plain, () => by.pieces(size));
      final (left, right) = by.marksOn(under, size, marks);
      return Ps2Picture(
        size,
        by.finish(left, size),
        right == null ? null : by.finish(right, size),
      );
    });
  }
}

class _Ps2Painter {
  _Ps2Painter(this.m, this.look)
    : f = m.f,
      face = RFacePainter.of(look, m.sex) {
    bare = face.skin;
    front = lipTint(face.picture(RFaceParts.rest));
  }

  final Ps2Model m;
  final RFaceLook look;
  final RFigure f;
  final RFacePainter face;

  /// How much the stomach's muscles show (`RBodyShape.abs`).
  double abs = 0;

  /// How much the others do (`RBodyShape.tone`).
  double tone = 0;

  /// How big her chest is (`BodyTweaks.bust`).
  double bust = 0;

  /// Whether an open jacket is left off the front: what is worn under it is
  /// painted all across (for a picture with an opening of its own).
  bool openJacket = false;

  /// Whether the foot is painted all over where a shoe is, for the same.
  bool openShoe = false;

  /// Whether it is the skirt's own picture that is painted.
  bool onSkirt = false;

  /// Whether only the clear plastic it has on is painted, and how much of
  /// it shows at the place painted last (null: it did not say).
  bool _asFilm = false;
  double? _filmCover;

  // Whether what was painted last is finer denim (`fineDenimAt`).
  bool _fineHere = false;

  /// The skin's own colour, and with the marks where it is painted now.
  late final _Rgb bare;
  _Rgb get skin =>
      (bare.$1 * marked.$1, bare.$2 * marked.$2, bare.$3 * marked.$3);

  /// The marks on the skin, and what they make of it at the place painted
  /// now (times its colour).
  SkinMarkPlaces? marks;
  _Rgb marked = _plain;
  static const _plain = (1.0, 1.0, 1.0);

  void _mark(_At p) =>
      marked = marks?.on(p.real, (p.nx, p.ny, p.nz), bare) ?? _plain;

  late final Uint8List front;

  LowTopPaint get topPaint => m.wear.top.paint as LowTopPaint;

  /// Whether it has gloves on.
  late final bool gloves = m.wear.at(PartSlot.wrists)?.paint is LowGlovePaint;

  LowBottomPaint get jeans => m.wear.bottom.paint as LowBottomPaint;
  LowHairPaint get hairPaint => m.wear.hair.paint as LowHairPaint;

  // The colour chosen for [ch], or [own].
  _Rgb chosen(String ch, _Rgb own) {
    final c = m.wear.colors[ch];
    return c == null ? own : _rgb(c);
  }

  double get s => f.height / (f.female ? 1.66 : 1.78);

  // ------------------------------------------------------------ paints

  // Skin, [l] lit (1: full light).
  _Rgb skinLit(double l) {
    _filmCover = 0;
    final shade = (skin.$1 * 0.6, skin.$2 * 0.5, skin.$3 * 0.47);
    final light = (
      math.min(1.0, skin.$1 * 1.08),
      math.min(1.0, skin.$2 * 1.07),
      math.min(1.0, skin.$3 * 1.05),
    );
    return l <= 1
        ? _mix(shade, skin, ((l - 0.55) / 0.45).clamp(0.0, 1.0))
        : _mix(skin, light, (l - 1) / 0.1);
  }

  // The painted light on a surface facing (nx, ny, nz): from above and
  // a little in front, the same seen from behind.
  static double lit(_At p) =>
      (0.79 + 0.14 * p.ny + 0.12 * p.nz.abs() - 0.08 * p.nx.abs()).clamp(
        0.5,
        1.06,
      );

  // Where two pieces of the picture meet on the skin (the shoulder, the
  // legs' tops) both are painted by the same rule, so no line shows:
  // [atShoulder] is 1 on the join and 0 a little way off, on either side.
  static double atShoulder(_At p) =>
      rSmooth(0, 1, 1 - ((p.arm - 0.5).abs() / 0.42).clamp(0.0, 1.0));

  // The light there: with the armpit's shade.
  double shoulderLight(_At p) =>
      lit(p) - 0.16 * rSmooth(f.shoulderY - 0.02, f.shoulderY - 0.085, p.y);

  // Where the arm's skin and the hand's meet (2 cm above the wrist): how
  // near it, and the light there, by the same rule on both.
  double _pastWrist(_At p) {
    final n = f.upperArm + f.foreArm - 0.02;
    return (p.x - f.shoulderX - RForm.armAlong.$1 * n) * RForm.armAlong.$1 +
        (p.y - f.shoulderY - RForm.armAlong.$2 * n) * RForm.armAlong.$2;
  }

  double atWrist(double l, _At p) {
    final d = _pastWrist(p);
    final near = d >= 0 ? rSmooth(0.05, 0.004, d) : rSmooth(-0.06, -0.004, d);
    if (near <= 0) return l;
    final n = f.upperArm + f.foreArm - 0.02 + d;
    final out =
        (p.x - f.shoulderX - RForm.armAlong.$1 * n) * RForm.armOut.$1 +
        (p.y - f.shoulderY - RForm.armAlong.$2 * n) * RForm.armOut.$2;
    final there = 0.81 + 0.05 * (out / 0.02).clamp(-1.0, 1.0);
    return l + (there - l) * near;
  }

  // How near the legs' tops, on either side.
  double atCrotch(double y) {
    final d = y - m.crotchTop;
    return d >= 0 ? rSmooth(0.055, 0.004, d) : rSmooth(-0.13, -0.004, d);
  }

  // The seat's own light, by the same rule on the trunk and on the legs:
  // each cheek round in the light, a soft dark line between them, the
  // shade of each one's fold where it meets the thigh.
  double seatLight(_At p) {
    if (p.nz > 0.12) return groinLight(p);
    final back = rSmooth(0.12, -0.3, p.nz);
    final c = m.cheek;
    final ax = p.x.abs(), dy = p.y - c.y;
    final ex = (ax - c.x - 0.006) / 0.076;
    final ey = dy / (dy > 0 ? c.up : c.down * 0.82);
    final r = math.sqrt(ex * ex + ey * ey);
    final low = rSmooth(c.up * 1.1, c.up * 0.35, dy);
    var l = 0.15 * rBell(math.sqrt(ex * ex + (ey - 0.25) * (ey - 0.25)), 0.62);
    // (Between them, deeper going down.)
    if (dy > -c.down - 0.02) {
      l -= (0.2 * rBell(p.x, 0.007) + 0.13 * rBell(p.x, 0.024)) * low;
    }
    // (Under them: strongest at the inside, fading out to the hip.)
    if (dy < 0) {
      l -=
          0.27 *
          rBell(r - 1.06, r > 1.06 ? 0.24 : 0.17) *
          rSmooth(-0.25, -0.75, ey) *
          rSmooth(1.0, 0.1, ex);
    }
    return l * back * (m.loose ? 0.5 : 1);
  }

  // The front of the pelvis: one soft light over its middle, a shallow
  // shade running in from each hip bone to where the legs part.
  double groinLight(_At p) {
    final on = rSmooth(0.12, 0.45, p.nz) * (m.loose ? 0.6 : 1);
    final ax = p.x.abs(), dy = p.y - m.crotchTop;
    final fold = _seg(ax, dy, 0.018 * s, -0.004, 0.125 * s, 0.115 * s);
    return on *
        (0.05 * rBell2(ax, dy - 0.055, 0.055, 0.055) -
            0.085 *
                rBell(fold, 0.014) *
                rSmooth(-0.03, 0.01, dy) *
                rSmooth(0.13, 0.07, dy));
  }

  // A front pocket's mouth: from the waistband, well out from the fly,
  // round down to the side seam. How far in from that seam a place is
  // (under 0 past it), and how far out along the curve (1 on it).
  double pocketOut(_At p) =>
      m.form.trunkOutline(90, p.y).$1 + 0.004 - p.x.abs();
  double pocketRound(double px, double py) => math
      .pow(
        math.pow(px / 0.07, 2.4) + math.pow(math.max(0, py) / 0.078, 2.4),
        1 / 2.4,
      )
      .toDouble();

  // How faded the jeans are there: worn on each cheek behind; in front
  // evenly, no lighter on two sides of a dark line.
  double crotchFade(_At p) {
    final back = rSmooth(0.15, -0.15, p.nz);
    return 0.34 * p.nz.abs() * rBell(p.x.abs() - 0.09 * s, 0.055) * back +
        0.14 * p.nz.abs() * rBell(p.x, 0.15) * (1 - back) -
        0.22 * rSmooth(0.62, 1, p.nx.abs()) -
        0.2 * rBell(p.x, 0.02) * back;
  }

  // A crease: a dark line [w] wide at distance [d], a lighter edge
  // beside it.
  static double crease(double d, double w, [double deep = 0.16]) =>
      -deep * rBell(d, w) + deep * 0.45 * rBell(d - 1.7 * w, w);

  // (A colour chosen for it is faded and worn as its own blue is.)
  late final _Rgb denim = chosen(ColorChannel.bottom, jeans._denim);
  late final _Rgb denimLight = m.wear.colors[ColorChannel.bottom] == null
      ? jeans._light
      : _mix(denim, (1, 1, 1), 0.55);
  late final _Rgb denimDark = m.wear.colors[ColorChannel.bottom] == null
      ? jeans._dark
      : _mul(denim, 0.47);

  // Denim at a place: how faded ([fade] 0-1) and how lit.
  _Rgb denimAt(double fade, double l, double x, double y) {
    final grain = _fbm(x * 260, y * 60) - 0.5;
    var c = fade >= 0
        ? _mix(denim, denimLight, fade)
        : _mix(denim, denimDark, -fade);
    c = _mul(c, l * (1 + 0.07 * grain));
    return c;
  }

  // ------------------------------------------------------------ the trunk

  // The jeans' top: the waistband, belt, fly, pockets ([top]: the
  // waistband's upper edge).
  _Rgb jeansHips(_At p, double under, {required bool belt}) {
    final top = under + m.bottom.rise;
    if (jeans._look case final look?) return trouserHips(look, p, top);
    if (jeans._under case final under?) return underHips(under, p);
    if (fineDenim) return fineHips(p, top, belt: belt);
    final d = top - p.y;
    final front = p.nz > 0;
    final ax = p.x.abs();
    final deg = _wrap(p.col);
    var fade =
        (front ? 0.2 * rBell(deg, 60) : 0.5 * rBell(deg.abs() - 150, 30)) -
        (front ? 0 : 0.25) * rBell(ax, 0.02);
    var l = lit(p);
    // The side seams.
    l += crease((deg.abs() - 90).abs() * 0.0028, 0.0035, 0.2);
    if (front) {
      // The fly: a stitched line down the middle and its curve.
      l += crease(
        (p.x - 0.004).abs(),
        0.003,
        0.05 + 0.13 * rSmooth(0.115, 0.095, d),
      );
      if (d > 0.03 && d < 0.125) {
        final cx = 0.034 * math.sqrt(1 - math.pow((d - 0.03) / 0.095, 4));
        l += crease((p.x - 0.004 - cx).abs(), 0.0025, 0.13);
      }
      // The front pockets: a curve from the waistband out to the seam.
      final px = pocketOut(p), py = d - 0.03;
      if (px > 0 && py > -0.005) {
        final r = pocketRound(px, py);
        l += crease((r - 1).abs() * 0.07, 0.004, 0.22);
        if (r < 1) fade -= 0.12;
      }
      // Whiskers from the crotch.
      final w = math.sin((p.x.abs() * 0.9 + d * 1.6) * 150);
      fade += 0.12 * math.pow(math.max(0.0, w), 5) * rSmooth(0.06, 0.14, d);
    } else {
      // The yoke and the back pockets.
      final yoke = 0.045 + 0.035 * (1 - ax / 0.16).clamp(0.0, 1.0);
      l += crease((d - yoke).abs(), 0.003, 0.2);
      l += crease(p.x.abs(), 0.003, 0.18);
    }
    final join = atCrotch(p.y);
    fade += (crotchFade(p) - fade) * join;
    l += (lit(p) - l) * join;
    if (!front) {
      // The back pockets, on the cheeks.
      final pk = _poly(
        const [-0.04, 0, 0.04, 0, 0.037, 0.052, 0, 0.066, -0.037, 0.052],
        ax - 0.08,
        d - (m.overHips ? 0.085 : 0.052) - 0.1 * (ax - 0.08),
      );
      l += crease(pk.abs(), 0.0028, 0.17);
      if (pk < 0) fade += 0.03;
    }
    final seat = seatLight(p);
    l += seat;
    fade += 0.6 * math.max(0.0, seat);
    var c = denimAt(fade, l, p.x, p.y);
    // The waistband.
    const band = 0.034;
    if (d < band) {
      c = denimAt(0.1, l * (0.92 + 0.1 * rBell(d - band / 2, 0.012)), p.x, p.y);
      if (belt && !m.beltWorn) {
        c = _beltOn(c, p, l, d, band);
      } else {
        // A button, belt loops.
        if (front && _seg(p.x, d, 0.012, band / 2, 0.012, band / 2) < 0.006) {
          c = (0.6, 0.55, 0.42);
        }
      }
      c = _mul(c, 1 + crease((d - band).abs(), 0.0025, 0.3));
    }
    return c;
  }

  // A dark belt in the jeans' loops, a silver buckle: on the waistband
  // [c], [d] under its top edge.
  _Rgb _beltOn(_Rgb c, _At p, double l, double d, double band) {
    final front = p.nz > 0;
    final ax = p.x.abs();
    final deg = _wrap(p.col);
    // A dark belt in its loops, a silver buckle.
    if (d > 0.005 && d < band - 0.004) {
      final sheen = 0.5 + 0.5 * rBell(d - 0.012, 0.007);
      c = _mul((0.13, 0.11, 0.1), l * (0.7 + 0.6 * sheen));
      // (Its holes' side: a stitched edge.)
      c = _mul(c, 1 + crease((d - band + 0.008).abs(), 0.002, 0.3));
    }
    final loop = [
      22.0,
      80.0,
      150.0,
    ].map((a) => (deg.abs() - a).abs()).reduce(math.min);
    if (loop * 0.0026 < 0.006 && !(front && ax < 0.03)) {
      c = denimAt(0.25, l * (loop * 0.0026 < 0.004 ? 1.02 : 0.7), p.x, p.y);
    }
    if (front) {
      final frame = _box(p.x, d, 0, band / 2, 0.026, 0.017);
      if (frame < 0) {
        final inner = _box(p.x, d, 0, band / 2, 0.016, 0.009);
        c = inner < 0
            ? (0.16, 0.14, 0.13)
            : _mix(
                (0.52, 0.55, 0.6),
                (0.95, 0.96, 0.98),
                0.5 +
                    0.5 * math.sin((p.x * 60 - d * 90)) +
                    0.4 * rBell(d - 0.006, 0.004),
              );
        // The prong.
        if (_seg(p.x, d, -0.014, band / 2, 0.02, band / 2) < 0.003) {
          c = (0.86, 0.88, 0.9);
        }
      } else if (frame < 0.003) {
        c = _mul(c, 0.55);
      }
    }
    return c;
  }

  static double _wrap(double deg) {
    var d = deg % 360;
    if (d > 180) d -= 360;
    return d;
  }

  // The hoodie's own print: big, blocky, dark (a bolt between two
  // chevrons over a broken bar; no letters).
  static const _bolt = <double>[
    -0.12, 1.0, 0.46, 1.0, 0.1, 0.2, 0.5, 0.2, -0.36, -1.0, -0.04, -0.12, //
    -0.46, -0.12,
  ];
  static const _chevron = <double>[
    0.66, 0.86, 1.04, 0.86, 1.34, 0.0, 1.04, -0.86, 0.66, -0.86, 0.96, 0.0, //
  ];

  // How far from the print's edge (negative: in it), in its own units.
  double printAt(double gx, double gy) {
    var d = _poly(_bolt, gx, gy);
    d = math.min(d, _poly(_chevron, gx.abs(), gy));
    for (final cx in const [-0.78, 0.0, 0.78]) {
      d = math.min(d, _box(gx, gy, cx, -1.33, 0.32, 0.11));
    }
    return d;
  }

  _Rgb trunkHoodie(_At p) {
    final nk = f.neckY, sh = f.shoulderY, ch = f.chestY;
    final sp = f.spineY;
    final front = p.nz > 0;
    final ax = p.x.abs();
    final deg = _wrap(p.col);
    final band = m.marks['band']! + 0.0, hem = m.marks['hem']! + 0.0;
    if (p.row >= hem + 1) {
      // The jeans under its band, in its shade.
      // (The jeans' top: the hoodie's shade on it, soon gone.)
      final c = jeansHips(p, f.hipsY + 0.02, belt: false);
      return _mul(
        c,
        0.66 + 0.34 * rSmooth(m.hoodieHem - 0.004, m.hoodieHem - 0.045, p.y),
      );
    }
    if (p.row >= hem) return (0.2, 0.2, 0.22);
    final grey = chosen(ColorChannel.top, const (0.8, 0.81, 0.83));
    final dark = chosen(ColorChannel.accent, const (0.4, 0.42, 0.47));
    var l = lit(p);
    if (p.row < 1) return _mul(dark, 0.5);
    // Soft folds: it hangs from the shoulders and blouses on its band.
    final hang = _fbm(p.x * 9 + (front ? 0 : 5), p.y * 3.2);
    l += 0.16 * (hang - 0.5);
    final pleat =
        math.sin(deg * 0.23 + 4 * _noise(deg * 0.02, 3)) *
        rSmooth(m.hoodieHem + 0.24, m.hoodieHem + 0.06, p.y);
    l += 0.09 * pleat;
    // The folds from the armpits.
    for (final sx in const [1.0, -1.0]) {
      final d = _seg(p.x, p.y, sx * 0.17, sh - 0.11, sx * 0.07, sp + 0.03);
      l += crease(d, 0.012, 0.11) * (front ? 1 : 0.6);
    }
    var c = grey;
    // The raglan sleeves' top: darker past the line from the neck to
    // the armpit.
    final ax0 = f.neck.$1 * f.headH + 0.03, ay0 = nk + 0.01;
    final bx0 = f.shoulderX + 0.012, by0 = sh - 0.135;
    final side =
        (bx0 - ax0) * (p.y - ay0) - (by0 - ay0) * (ax - ax0); // > 0: sleeve
    final dl = _seg(ax, p.y, ax0, ay0, bx0, by0);
    if (p.row >= 2 && side > 0 && p.y > by0 - 0.01) c = dark;
    if (p.row >= 2) l += crease(dl, 0.003, 0.22);
    if (p.row < 2) {
      // The hood's rim round the neck.
      l += 0.05 - 0.2 * rSmooth(1.75, 2.0, p.row) * (front ? 1 : 0.3);
      l += crease((p.row - 1.12).abs() * 0.03, 0.003, 0.18);
    } else if (front) {
      // The drawstrings: short, their dark ends hanging just clear of the
      // print's top.
      for (final sx in const [1.0, -1.0]) {
        final top = nk - 0.036;
        final end = (ch + sp) / 2 + 0.075 + 0.118 * s;
        final d = _seg(p.x, p.y, sx * 0.032, top, sx * 0.04, end);
        if (d < 0.0046) {
          c = p.y < end + 0.014 ? (0.2, 0.21, 0.25) : (0.62, 0.64, 0.68);
          l = 1;
        } else if (d < 0.009) {
          l -= 0.12 * (1 - (d - 0.0046) / 0.0044);
        }
      }
      // The print on the chest.
      final gy0 = (ch + sp) / 2 + 0.075, gs = 0.094 * s;
      final g = printAt(p.x / gs, (p.y - gy0) / gs);
      if (g < 0) {
        c = chosen(ColorChannel.under, const (0.13, 0.14, 0.18));
        l = 0.96 + 0.3 * (l - 0.96);
      } else if (g < 0.11) {
        // (One pale edge: a second, darker line round it is thinner than
        // the picture's own dots and only smears.)
        c = (0.97, 0.97, 0.98);
      }
      // The pouch pocket.
      final y0 = m.hoodieHem + 0.058, y1 = m.hoodieHem + 0.2;
      final pk = _poly(
        [
          -0.15,
          y0,
          0.15,
          y0,
          0.15,
          y0 + 0.05,
          0.085,
          y1,
          -0.085,
          y1,
          -0.15,
          y0 + 0.05,
        ],
        p.x,
        p.y,
      );
      if (pk < 0) l += 0.03;
      l += crease(pk.abs(), 0.0035, 0.26);
      // (Its openings: a shadow inside each slanted side.)
      final open = _seg(ax, p.y, 0.15, y0 + 0.05, 0.085, y1);
      if (pk < 0 && open < 0.02) l -= 0.3 * (1 - open / 0.02);
      if (pk > 0 && pk < 0.02 && p.y < y0 + 0.05) l -= 0.1 * (1 - pk / 0.02);
    } else if (p.row >= 2) {
      // The hood lying on the back.
      final hx = p.x / 0.135,
          hy = (p.y - (nk - 0.005)) / (nk - 0.005 - (sh - 0.115));
      final r = math.sqrt(hx * hx + hy * hy);
      if (hy < 0) {
        if (r < 1) {
          l += 0.07 - 0.1 * r * r;
          l += crease(p.x.abs(), 0.003, 0.16);
        } else {
          l -= 0.26 * (1 - rSmooth(1.0, 1.3, r));
        }
        l += crease((r - 1).abs() * 0.1, 0.004, 0.2);
      }
    }
    // Its ribbed band.
    if (p.row >= band) {
      l *= 0.93 + 0.07 * math.cos(deg * math.pi / 180 * 56);
      l -= 0.05;
    }
    l += crease((p.row - band).abs() * 0.05, 0.004, 0.2);
    // The shade of the arms on its sides.
    l -=
        0.22 *
        rSmooth(0.7, 1, ax / (f.shoulderX + 0.03)) *
        rSmooth(sp - 0.05, ch, p.y) *
        rSmooth(sh - 0.02, sh - 0.1, p.y);
    // (And of its own blousing on the band under it.)
    l -=
        0.1 *
        rSmooth(band - 0.6, band, p.row) *
        rSmooth(band + 0.3, band, p.row);
    final join = atShoulder(p);
    if (c == dark) l = l / 0.9 + (shoulderLight(p) / 0.9 - l / 0.9) * join;
    return _mul(c, l.clamp(0.3, 1.15));
  }

  _Rgb trunkTank(_At p) {
    final sh = f.shoulderY, ch = f.chestY;
    final hp = f.hipsY;
    final front = p.nz > 0;
    final ax = p.x.abs();
    var l = lit(p);
    final top = hp - 0.012; // (of low jeans: `jeansHips`)
    final hemRow = m.marks['hem']! + 0.0, jeans = m.marks['jeans']! + 0.0;
    if (p.row > hemRow && p.row < hemRow + 1) return (0.05, 0.05, 0.06);
    if (this.jeans._under case final under? when p.row > hemRow) {
      final shade = 0.2 * rSmooth(hemRow + 1.5, hemRow + 1, p.row);
      return _wearing(under, p, bareLight(p) - shade);
    }
    if (p.row >= jeans) return jeansHips(p, top, belt: true);
    if (p.row >= jeans - 0.5) return _mul(skinLit(l), 0.6);
    // Is this the tank? Under its scooped neck, inside its armholes,
    // its straps over the shoulders.
    final hem = p.row <= hemRow;
    var tank = false;
    var edge = 1.0;
    if (hem) {
      final scoopY = front ? sh - 0.088 : sh - 0.05;
      final strapIn = 0.06 * s, strapOut = 0.1 * s;
      // The neck's scoop.
      final t = ax / strapIn;
      final ny = t >= 1
          ? double.infinity
          : scoopY + (sh + 0.03 - scoopY) * (1 - math.sqrt(1 - t * t * t));
      // The armhole: round the shoulder, down to the armpit.
      final ex =
          (ax - (f.shoulderX + 0.022)) / (f.shoulderX + 0.022 - strapOut);
      // (over the shoulder the strap runs straight, front to back)
      final ey = math.min(0.0, (p.y - (sh - 0.012)) / 0.098);
      final arm = math.sqrt(ex * ex + ey * ey);
      tank = p.y < ny && arm > 1;
      edge = math.min((p.y - ny).abs(), (arm - 1).abs() * 0.07);
      if (p.row < 1.2 && ax < strapIn) tank = false;
    }
    if (tank) {
      // Black, its form in a soft sheen.
      if (front) {
        if (f.female) {
          l += 1.35 * _herChest(p, 1);
        } else {
          // The chest: each side round in the light from above, the shade
          // between them and under them, the cloth drawn in to the ribs.
          final ex = (ax - 0.068 * s) / (0.062 * s);
          final ey = (p.y - (ch + 0.004)) / (0.06 * s);
          final r = math.sqrt(ex * ex + ey * ey);
          l +=
              0.13 *
              rBell(math.sqrt(ex * ex * 1.1 + (ey - 0.4) * (ey - 0.4)), 0.8);
          l -= 0.1 * rBell(ax, 0.017 * s) * rBell(ey, 0.9);
          if (ey < 0) {
            l -= 0.17 * rBell(r - 1.05, 0.28) * rSmooth(-0.2, -0.7, ey);
          }
        }
        // (Soft folds from between them out under each.)
        final at = f.female ? ch + ps2BustLift * s : ch;
        final f1 = _seg(ax, p.y, 0.012, at - 0.012, 0.085, at - 0.052);
        l += crease(f1, 0.005, 0.05);
      }
      final sheen = ((l - 0.66) / 0.4).clamp(0.0, 1.0);
      final cloth = m.wear.colors[ColorChannel.top];
      var c = cloth == null
          ? _mix((0.035, 0.035, 0.045), (0.24, 0.24, 0.275), sheen * sheen)
          : _mix(_mul(_rgb(cloth), 0.45), _rgb(cloth), sheen);
      // (Its bound edges and its hem.)
      final bound = _mix(c, (1, 1, 1), 0.15);
      if (edge < 0.006) {
        c = _mix(c, cloth == null ? (0.3, 0.3, 0.33) : bound, 0.6);
      }
      if (p.row > hemRow - 0.6) {
        c = _mix(
          c,
          cloth == null ? (0.26, 0.26, 0.29) : bound,
          rBell(p.row - hemRow + 0.15, 0.12),
        );
      }
      final fold = _fbm(p.x * 22, p.y * 60) - 0.5;
      return _mul(c, 1 + 0.5 * fold * rSmooth(ch + 0.02, ch - 0.06, p.y));
    }
    // Skin.
    l = skinLight(p) - _skinMarks(p);
    if (hem) {
      // (The tank's shade on the skin beside it.)
      l -= 0.1 * (1 - rSmooth(0, 0.012, edge));
    } else {
      l -= 0.2 * rSmooth(hemRow + 1.5, hemRow + 1, p.row);
      l -= 0.2 * rSmooth(jeans - 1.2, jeans - 0.5, p.row);
    }
    return skinLit(l);
  }

  // ------------------------------------------------------------ the legs

  _Rgb leg(_At p, {required bool stacks}) {
    final psi = p.col % 360;
    final kn = f.kneeY;
    final fine = fineDenim;
    final last = p.sheet.rows - 2;
    if (p.row >= last) {
      return _mul(denimDark, 0.45);
    }
    var l = lit(p);
    var shade = 0.0;
    final front = rBell(psi > 180 ? psi - 360 : psi, 50);
    final back = rBell(psi - 180, 50);
    final up = rSmooth(kn - 0.02, kn + 0.12, p.y);
    // Faded where it is worn: the thighs' fronts, the knees, the seat
    // and the calves; dark down its seams.
    var fade =
        0.78 * front * (0.5 + 0.5 * up) +
        0.42 * back * rSmooth(kn + 0.05, kn + 0.3, p.y) +
        0.3 * back * rBell(p.y - (kn - 0.17), 0.1) +
        0.22 * front * rBell(p.y - kn, 0.05);
    fade -= 0.4 * rBell(psi - 90, 16) + 0.45 * rBell(psi - 270, 30);
    // The shade behind the knee and up between the thighs.
    l -= 0.13 * back * rBell(p.y - kn, 0.045);
    l -= 0.1 * rBell(psi - 270, 50) * rSmooth(kn + 0.1, kn + 0.3, p.y);
    fade += 0.25 * (_fbm(psi * 0.05, p.y * 9) - 0.5);
    // Brushed streaks down it (fewer on the finer denim: it has its yarns).
    fade += (fine ? 0.05 : 0.12) * (_noise(psi * 0.45, p.y * 2.5) - 0.5);
    // The side seam.
    l += crease((psi - 90).abs() * 0.0018, 0.003, 0.22);
    // Creases at the knee: in front and, deeper, behind.
    if (fine) {
      final (dl, df) = fineLegSeams(p);
      l += dl;
      fade += df;
    } else {
      for (final (dy, deep) in const [
        (0.035, 0.12),
        (-0.01, 0.16),
        (-0.05, 0.11),
      ]) {
        // (Short soft folds running in from the sides, not closed rings.)
        final wob = 0.014 * math.sin((psi - 180) * math.pi / 180 + dy * 30);
        l +=
            crease((p.y - kn - dy - wob).abs(), 0.009, deep * 0.6) *
            (0.35 * front + back * rSmooth(4, 26, (psi - 180).abs()));
      }
    }
    if (stacks) {
      // It stacks over the shoe: folds one over the next, deeper toward
      // the hem.
      final deep = rSmooth(0.17 * s, 0.05 * s, p.y);
      final wave = math.sin(
        (p.y / s - 0.03) * 2 * math.pi / 0.092 +
            math.pi / 2 +
            1.6 * _noise(psi * 0.02, p.y * 14) +
            0.7 * math.sin(psi * math.pi / 180 * 2),
      );
      final small = math.sin(
        p.y / s * 2 * math.pi / 0.031 + 3 * _noise(psi * 0.03, p.y * 20),
      );
      l += 0.2 * deep * wave + 0.06 * deep * small;
      fade += 0.3 * deep * math.max(0.0, wave);
      // Folds from the crotch across the thigh's top.
      for (final k in const [0.0, 1.0, 2.0]) {
        final d = _seg(
          psi > 180 ? psi - 360 : psi,
          p.y * 300,
          -70,
          (f.crotchY - 0.07 - 0.05 * k) * 300,
          35,
          (f.crotchY - 0.13 - 0.075 * k) * 300,
        );
        l += crease(d * 0.002, 0.012, 0.07);
      }
      // Its shade under the hoodie's band.
      shade =
          topPaint.hoodShade *
          rSmooth(m.hoodieHem - 0.06, m.hoodieHem - 0.01, p.y);
      // Whiskers and the hang from the seat.
      final hang = _seg(
        psi > 180 ? psi - 360 : psi,
        p.y * 300,
        -30,
        (kn + 0.3) * 300,
        60,
        (kn + 0.08) * 300,
      );
      l += crease(hang * 0.0018, 0.012, 0.05);
    } else {
      // The flare's soft folds from the knee to the hem.
      final fl = rSmooth(kn - 0.05, 0.08, p.y);
      final hang = math.sin(
        psi * math.pi / 180 * 5 + 3 * _noise(psi * 0.01, 2),
      );
      l += 0.08 * fl * hang;
      if (fine) {
        // (Each fold's ridge is rubbed paler.)
        fade += 0.1 * fl * math.max(0.0, hang);
      } else {
        // Whiskers across the thigh's top.
        final w = math.sin(
          (p.y * 1.5 + (psi > 180 ? psi - 360 : psi) * 0.0012) * 170,
        );
        fade +=
            0.2 *
            math.pow(math.max(0.0, w), 5) *
            front *
            rSmooth(kn + 0.2, kn + 0.32, p.y);
      }
      l -=
          0.1 *
          rSmooth(f.crotchY - 0.06, f.crotchY - 0.01, p.y) *
          rBell(psi - 270, 60);
    }
    // The hem: a stitched line, a worn pale edge.
    final hemY = (stacks ? 0.035 : 0.022) * s;
    // (By the row, not the height: in front the hem lies up on the shoe.)
    final low = p.y < 0.2 ? p.rowP : p.y;
    var thread = 0.0;
    if (fine) {
      final (dl, df, sewn) = fineHem(p, low - hemY);
      l += dl;
      fade += df;
      thread = sewn;
    } else {
      l += crease((low - hemY - 0.018).abs(), 0.003, 0.2);
      fade += 0.4 * rSmooth(hemY + 0.008, hemY, low);
    }
    final join = atCrotch(p.y);
    fade += (crotchFade(p) - fade) * join;
    l += (lit(p) - l) * join;
    final seat = seatLight(p);
    l += seat;
    fade += 0.6 * math.max(0.0, seat);
    final c = fine
        ? fineDenimAt(p, fade, l, thread * (1 - join))
        : denimAt(fade.clamp(-1.0, 1.0), l, p.x, p.y);
    return shade > 0
        ? _mix(c, denimAt(0, lit(p) * 0.6, psi * 0.002, p.y), shade)
        : c;
  }

  // ------------------------------------------------------------ the arms

  _Rgb armHoodie(_At p) {
    final psi = p.col % 360;
    final t = p.rowP;
    var l = lit(p);
    final last = p.sheet.rows - 2;
    if (p.row >= last) return (0.16, 0.16, 0.18);
    final dark = chosen(ColorChannel.accent, const (0.4, 0.42, 0.47));
    // Creases round the elbow, the sleeve bunched above its cuff.
    for (final (at, deep) in const [(0.9, 0.1), (1.0, 0.16), (1.1, 0.11)]) {
      final wob = 0.05 * math.sin(psi * math.pi / 180 + at * 9);
      l +=
          crease((t - at - wob).abs() * 0.27, 0.01, deep * 0.7) *
          (0.35 + 0.65 * _noise(psi * 0.03, at * 40));
    }
    final bunch = rSmooth(1.3, 1.7, t) * rSmooth(1.96, 1.9, t);
    // (The armpit's shade down the sleeve's inside.)
    l -= 0.14 * rBell(psi - 270, 70) * rSmooth(0.7, 0.1, t);
    l +=
        0.15 *
        bunch *
        math.sin(t * 2 * math.pi / 0.12 + 2.5 * _noise(psi * 0.02, t * 5));
    l += 0.08 * (_fbm(psi * 0.03, t * 3) - 0.5);
    // The seam along it.
    l += crease((psi - 270).abs() * 0.0013, 0.003, 0.12);
    if (p.row >= last - 1) {
      // The ribbed cuff.
      l *= 0.9 + 0.1 * math.cos(psi * math.pi / 180 * 22);
      l -= 0.04;
    }
    l += crease((p.row - (last - 1)).abs() * 0.03, 0.004, 0.22);
    l += (shoulderLight(p) - l) * atShoulder(p);
    return _mul(dark, (l / 0.9).clamp(0.3, 1.15));
  }

  _Rgb armBare(_At p) => skinLit(atWrist(armSkin(p), p));

  // A mitten: the back of the hand and the palm, the fingers only
  // painted lines.
  // The hand, painted as the games of that time painted one: the back
  // nearly plain skin, in soft blocky patches; a few soft darker stripes
  // between the fingers, on the finger part only, from the knuckles
  // down; the thumb a small clear shape tucked along the hand's thumb
  // edge, with its shadow and nail, barely reaching the back.
  _Rgb hand(_At p) {
    final a = p.col % 360;
    final sAt = p.rowP;
    var l = lit(p) + 0.04;
    final back = a > 0 && a < 180;
    final fingers = rSmooth(0.42, 0.56, sAt);
    // Each finger round in the light, a soft line between two.
    final q = (back ? a : a - 180) / 45, across = q - q.floorToDouble() - 0.5;
    final gap = 0.5 - across.abs();
    var nail = 0.0;
    l += 0.05 * fingers * (1 - 4 * across * across) - 0.02 * fingers;
    if (q > 0.5 && q < 3.5) l -= 0.19 * rBell(gap, 0.12) * fingers;
    if (back) {
      l += _tendons(q - 0.5, sAt / 0.42) + _knuckles(across, sAt - 0.46, 0.05);
      l += 0.75 * _joint(across, sAt - 0.68, 0.03);
      final n = _nail(across, (sAt - 0.905) / 0.045);
      nail = n.$1;
      l += n.$2;
    } else {
      // The palm, in its own shade, a soft crease where each finger bends.
      l -= 0.07 + 0.04 * rBell(sAt - 0.42, 0.25);
      l -= 0.05 * (rBell(sAt - 0.5, 0.018) + rBell(sAt - 0.7, 0.016));
    }
    // The thumb.
    final da = a > 180 ? a - 360 : a;
    final wide = 27 * (1 - 0.4 * rSmooth(0.28, 0.58, sAt));
    final ta = (da + 13) / wide, ts = (sAt - 0.3) / 0.28;
    final e = math.sqrt(ta * ta + ts * ts);
    if (e < 1) {
      nail = 0;
      // Its own round light, darker toward the palm.
      l += 0.03 + 0.08 * (1 - e) - 0.05 * ta;
      nail =
          rBell(ta - 0.1, 0.42) *
          rSmooth(0.44, 0.48, sAt) *
          rSmooth(0.57, 0.53, sAt);
    } else if (sAt > 0.1) {
      // The shadow line round it (fainter on the back of the hand), and
      // its soft shadow on the fingers and the palm.
      final side = da > 0 ? 0.5 : 1.0;
      l -= 0.24 * side * rBell(e - 1.1, 0.13) * rSmooth(0.1, 0.2, sAt);
      l -= 0.1 * side * rBell(e - 1.3, 0.22) * rSmooth(0.2, 0.4, sAt);
    }
    // The fingertips turning under.
    l -= 0.1 * rSmooth(0.86, 1.02, sAt);
    return _nailed(atWrist(l, p), nail);
  }

  // What the hands' pieces are all painted with, so they are one hand in
  // every shape: [across] a finger is -0.5 to 0.5, [q] counts the fingers.
  _Rgb _nailed(double l, double nail) => gloves
      ? skinLit(l)
      : _mix(
          skinLit(l),
          _mul(_mix(skin, (1, 0.86, 0.82), 0.38), l + 0.06),
          nail,
        );

  // The cords down the back of the hand, [t] 0 the wrist to 1 the knuckles.
  static double _tendons(double q, double t) => q < -0.4 || q > 3.4
      ? 0
      : 0.045 *
            rSmooth(0.15, 0.55, t) *
            rSmooth(1.1, 0.8, t) *
            (rBell(q - q.roundToDouble(), 0.2) - 0.45);

  // A knuckle: lit, a soft dip to each side; [d] along from its middle.
  static double _knuckles(double across, double d, double w) =>
      0.07 * rBell(across, 0.26) * rBell(d, w) -
      0.07 * rBell(across.abs() - 0.5, 0.2) * rBell(d, w * 1.2);

  // A finger's joint from behind: two soft wrinkles over a light bump.
  static double _joint(double across, double d, double w) {
    final on = rSmooth(0.46, 0.3, across.abs());
    return on *
        (0.06 * rBell(d, w * 1.5) - 0.1 * rBell(d.abs() - w * 0.55, w * 0.36));
  }

  // A nail ([d] -1 its root to 1 its end): how much, and its edge's shade.
  static (double, double) _nail(double across, double d) {
    final r = math.pow((across / 0.3).abs(), 3) + math.pow(d.abs(), 3);
    return (
      0.55 * rSmooth(1.0, 0.6, r.toDouble()),
      -0.07 * rBell(r.toDouble() - 1.25, 0.4),
    );
  }

  // The closed fist: the back of the hand plain, light on the knuckles;
  // four fingers told apart by soft dark lines down the front and under
  // it to their tips, then the shade of the palm they are folded into.
  _Rgb fist(_At p) {
    final c = p.col, z = p.rowP;
    var l = lit(p) + 0.04;
    final fingers = rSmooth(1.75, 2.25, c) * rSmooth(6.5, 6.1, c);
    final q = (z + 1) * 2, across = q - q.floorToDouble() - 0.5;
    if (z.abs() < 1) {
      l += _tendons(q - 0.5, c / 1.9) + _knuckles(across, c - 2.05, 0.26);
      l += 0.06 * fingers * (1 - 4 * across * across) - 0.02 * fingers;
      l += 0.8 * _joint(across, c - 3.5, 0.22) * fingers;
    }
    for (final at in const [-0.5, 0.0, 0.5]) {
      l -= (c < 3 ? 0.07 : 0.11) * rBell(z - at, 0.09) * fingers;
    }
    // The joint the fingers bend at.
    l -= 0.06 * rBell(c - 4.6, 0.25) * fingers;
    // From the side: the finger rolled in on itself, its inner edge a
    // soft dark line from the knuckle round to its tip.
    if (z.abs() > 1) {
      final into = (z.abs() - 1) / 0.3;
      l -=
          0.2 *
          rBell(into - 0.52, 0.09) *
          rSmooth(2.0, 3.0, c) *
          rSmooth(7.0, 6.4, c);
    }
    // The fingertips pressed into the palm.
    l -= 0.22 * rBell(c - 6.6, 0.42);
    l -= 0.1 * rSmooth(6.5, 7.2, c) * rSmooth(9.4, 8.6, c);
    return skinLit(atWrist(l, p));
  }

  // The light where the fingers join the back of the hand: one light for
  // both blocks, so no line shows between them.
  late final double _knuckleLight =
      lit(
        _At()
          ..nx = RForm.armOut.$1
          ..ny = RForm.armOut.$2
          ..nz = RForm.armOut.$3,
      ) +
      0.05;

  // The open hand's block: its back as the fist's, the palm in its own
  // shade with two soft lines across it.
  _Rgb palm(_At p) {
    final c = p.col, z = p.rowP;
    var l = lit(p) + 0.04;
    if (z.abs() < 1) {
      final q = (z + 1) * 2;
      l += _tendons(q - 0.5, c / 1.9);
    }
    if (z.abs() < 1.05) {
      l += (_knuckleLight - l) * rSmooth(1.4, 1.95, c) * rSmooth(3.0, 2.6, c);
    }
    l -= 0.05 * rSmooth(4.5, 5.5, c) * rSmooth(9.4, 8.8, c);
    if (z.abs() < 0.95) {
      l -= 0.075 * rBell(c - 5.7 - 0.25 * z, 0.15);
      l -= 0.075 * rBell(c - 7.1 + 0.4 * z, 0.17);
      // (The pads under the fingers and at the heel of the hand.)
      l += 0.04 * rBell(c - 5.1, 0.3) + 0.045 * rBell(c - 8.1, 0.45);
    }
    return skinLit(atWrist(l, p));
  }

  // Fingers: soft dark lines between them, light on their joints from
  // behind, a crease at each joint inside, a pale hint of nails.
  _Rgb fingers(_At p) {
    final c = p.col, t = p.rowP;
    var l = lit(p) + 0.04;
    final back = c <= 4, inside = c >= 6 && c <= 10;
    var nail = 0.0;
    if (back || inside) {
      final at = back ? c : 10 - c;
      final across = at - at.floorToDouble() - 0.5;
      final gap = 0.5 - across.abs();
      l -= (back ? 0.15 : 0.13) * rBell(gap, 0.11) * rSmooth(-0.02, 0.14, t);
      l += 0.055 * (1 - 4 * across * across) * rSmooth(0, 0.2, t) - 0.02;
      if (back) {
        l += (_knuckleLight - l) * rSmooth(0.16, 0.02, t);
        l += _knuckles(across, t - 0.06, 0.06) * rSmooth(0, 0.06, t);
        l +=
            _joint(across, t - 0.4, 0.032) +
            0.8 * _joint(across, t - 0.7, 0.026);
        final n = _nail(across, (t - 0.9) / 0.065);
        nail = n.$1;
        l += n.$2;
      } else {
        l -= 0.055 * (rBell(t - 0.4, 0.024) + rBell(t - 0.7, 0.022));
        l += 0.03 * rBell(t - 0.88, 0.08);
      }
    } else {
      l -= 0.05;
    }
    return _nailed(l, nail);
  }

  // The thumb folded over the fingers: lit along its middle, dark where
  // it lies on them, its nail near the end.
  _Rgb thumb(_At p) {
    final c = p.col, t = p.rowP;
    var l = lit(p) + 0.06;
    l -= 0.22 * (rSmooth(1.0, 0.2, c) + rSmooth(4.0, 4.8, c));
    l += 0.05 * rBell(c - 2.5, 1.0);
    l += 0.8 * _joint((c - 2.5) / 3, t - 1.15, 0.1);
    final (nail, edge) = _nail((c - 2.5) / 3.2, (t - 2.6) / 0.3);
    return _nailed(l + edge, nail);
  }

  // ------------------------------------------------------------ the shoes

  _Rgb shoe(_At p, {required bool chunky}) {
    final c = p.col, z = p.rowP;
    var l = lit(p) + 0.05;
    final upper = chosen(
      ColorChannel.shoe,
      chunky ? (0.5, 0.51, 0.56) : (0.88, 0.88, 0.89),
    );
    final pale = chunky ? (0.86, 0.86, 0.87) : (0.95, 0.95, 0.95);
    final dark = chosen(
      ColorChannel.shoePanel,
      chunky ? (0.2, 0.21, 0.25) : (0.16, 0.2, 0.36),
    );
    final sole = chosen(ColorChannel.sole, const (0.95, 0.95, 0.94));
    final side = c < 4 ? c : 8 - c; // 0 the sole's middle .. 4 the top
    // The heel's round back: every column runs in to one point there, so
    // the sole is told from the upper by its height.
    if (z < -0.26) {
      final h = p.y / ((chunky ? 1.12 : 0.94) * f.footLen / 0.264);
      if (h < 0.0045) return (0.17, 0.17, 0.19);
      return h < 0.0135 ? _mul(sole, 0.9 * l) : _mul(dark, l.clamp(0.4, 1.1));
    }
    // The sole's under side.
    if (side < 1 && z < -0.3) return _mul(sole, 0.8 * l);
    if (side < 1) {
      return _mul((0.17, 0.17, 0.19), 0.8 + 0.2 * math.cos(z * 90));
    }
    // The sole's side: a thick pale midsole over a dark tread, a line
    // pressed along it.
    if (side < 1.6) {
      if (side < 1.12) return (0.17, 0.17, 0.19);
      // (A stripe along it.)
      if (side > 1.3 && side < 1.44 && z > -0.2 && z < 0.5) {
        return _mul(dark, 1.2);
      }
      return _mul(sole, 0.9 * l);
    }
    var col = upper;
    // The toe: a pale cap, stitched round, a bumper at its tip.
    final cap = z - 0.55 + 0.05 * (side - 2.8).abs();
    if (cap > 0) col = pale;
    l += crease(cap.abs() * 0.3, 0.005, 0.3);
    // The heel's tab and collar.
    if (z < -0.16) col = dark;
    l += crease((z + 0.16).abs() * 0.3, 0.004, 0.18);
    // A plain block on the side, a pale stripe behind it.
    final blk = _poly(
      const [0.02, 1.7, 0.36, 1.7, 0.5, 2.8, 0.22, 2.8],
      z,
      side,
    );
    if (blk < 0) col = dark;
    if (blk > 0 && blk < 0.045 && side > 1.7 && side < 2.8) col = pale;
    l += crease(blk.abs() * 0.1, 0.004, 0.12);
    // The laces over the tongue.
    if (side > 3.0 && z > -0.04 && z < 0.53) {
      final eyelet = side < 3.28;
      final bar = ((z + 0.04) / 0.072) % 1.0;
      col = eyelet ? _mul(upper, 0.8) : _mul(upper, 0.55);
      if (!eyelet && bar > 0.28 && bar < 0.76) {
        col = chosen(ColorChannel.lace, const (0.97, 0.97, 0.96));
        l = math.max(l, 0.96);
      } else if (eyelet && bar > 0.4 && bar < 0.64) {
        col = dark;
      }
    } else if (side > 3.0 && z <= -0.04) {
      // The tongue's top and the collar's lining.
      col = z > -0.13 ? pale : _mul(dark, 0.7);
    }
    l -= 0.1 * rSmooth(0.58, 0.7, z);
    return _mul(col, l.clamp(0.4, 1.1));
  }

  // ------------------------------------------------------------ the head

  // Asked in place of the face's picture, when only what is made of it
  // is wanted (see [Ps2FacePictures]).
  _Rgb Function(double tx, double ty)? probe;

  // A face picture (or a layer of one) of hers with its lips made up a
  // little: whatever is redder than the skin about the mouth.
  Uint8List lipTint(Uint8List px, [int across = 1]) {
    if (!f.female) return px;
    const n = RFacePainter.size;
    final w = n * across, out = Uint8List.fromList(px);
    final own = skin.$2 / skin.$1;
    for (var y = 0; y < w; y++) {
      final ty = y % n;
      if (ty < 104 || ty > 146) continue;
      for (var x = 0; x < w; x++) {
        final tx = x % n;
        if (tx < 52 || tx > 108) continue;
        final i = (y * w + x) * 4;
        if (px[i + 3] == 0 || px[i] < 40) continue;
        final k =
            0.4 *
            rSmooth(0.02, 0.13, own - px[i + 1] / px[i]) *
            rBell(tx - 80.0, 22) *
            // (A ginger moustache is redder than the skin too.)
            (1 - face.hairAt(tx, ty, px[i], px[i + 1], px[i + 2]));
        if (k <= 0) continue;
        for (final (ch, to) in const [(0, 168.0), (1, 76.0), (2, 78.0)]) {
          out[i + ch] = (px[i + ch] + (to - px[i + ch]) * k).round();
        }
      }
    }
    return out;
  }

  // The face painter's picture (the head seen from in front) at a place
  // of it.
  _Rgb faceAt(double tx, double ty) {
    final ask = probe;
    // (Marks lie on the skin of a face: not on its eyes or its lips.)
    final k = marked == _plain ? 0.0 : faceSkin(tx, ty);
    _Rgb on(_Rgb c) => k <= 0
        ? c
        : (
            c.$1 * (1 + (marked.$1 - 1) * k),
            c.$2 * (1 + (marked.$2 - 1) * k),
            c.$3 * (1 + (marked.$3 - 1) * k),
          );
    if (ask != null) return on(ask(tx, ty));
    const n = RFacePainter.size;
    final x = tx.clamp(0.0, n - 1.001), y = ty.clamp(0.0, n - 1.001);
    final x0 = x.floor(), y0 = y.floor();
    final fx = x - x0, fy = y - y0;
    double ch(int k) {
      double at(int xx, int yy) => front[(yy * n + xx) * 4 + k] / 255.0;
      return (at(x0, y0) * (1 - fx) + at(x0 + 1, y0) * fx) * (1 - fy) +
          (at(x0, y0 + 1) * (1 - fx) + at(x0 + 1, y0 + 1) * fx) * fy;
    }

    return on((ch(0), ch(1), ch(2)));
  }

  // How much a place of the face's picture is skin a mark can lie on (0:
  // an eye, the mouth).
  static double faceSkin(double tx, double ty) {
    double off(double x, double y, double w, double h) {
      final dx = (tx - x) / w, dy = (ty - y) / h;
      return rSmooth(0.85, 1.2, math.sqrt(dx * dx + dy * dy));
    }

    return off(57.5, 76, 15, 8) * off(103, 76, 15, 8) * off(80, 123, 21, 9);
  }

  // Its hair, and the light on it.
  static const _brown = (0.2, 0.125, 0.085);
  late final _Rgb hairBrown = switch (m.wear.colors[ColorChannel.hair] ??
      (m.wear.hair.id == 'low_hair_ponytail'
          ? null
          : m.wear.hair.own[ColorChannel.hair])) {
    final int c => _rgb(c),
    null => _brown,
  };
  late final _Rgb hairLight = hairBrown == _brown
      ? const (0.5, 0.33, 0.2)
      : _mix(hairBrown, (1, 0.93, 0.84), 0.3);
  static const _stubble = (0.17, 0.15, 0.14);

  _Rgb head(_At p) {
    final deg = _wrap(p.col);
    final h = p.rowP;
    final ad = deg.abs();
    var l = lit(p) + 0.06;
    if (h < 0) return skinLit(underJaw(p, h));
    final (hx, _) = m.form.headShare(deg, h.clamp(0.0, 1.0));
    final half = m.form.headShare(90, h.clamp(0.0, 1.0)).$1;
    // The face, as far round as its picture is good; skin past it.
    final seen = (1 - RFaceMap.turned(hx, h, half)) * rSmooth(100, 62, ad);
    l += (underJaw(p, h) - l) * rSmooth(0.1, 0.0, h);
    var c = skinLit(l - 0.04 * rSmooth(60, 120, ad) * rSmooth(0.0, 0.1, h));
    if (seen > 0) {
      var tx = RFaceMap.x(hx), ty = RFaceMap.y(h);
      if (f.female) {
        // (Her eyes painted larger, as that time drew a heroine's.)
        for (final ex in const [57.5, 103.0]) {
          final dx = tx - ex, dy = ty - 76.0;
          final r = math.sqrt(dx * dx / (24 * 24) + dy * dy / (13 * 13));
          if (r < 1) {
            final pull = 1 - 0.36 * rSmooth(1, 0.45, r);
            tx = ex + dx * pull;
            ty = 76.0 + dy * pull;
          }
        }
      }
      var fc = faceAt(tx, ty);
      if (f.female) {
        // (Softer in the cheek and jaw.)
        final cheek =
            rBell(hx.abs() - 0.19, 0.11) *
            rBell(h - 0.26, 0.16) *
            0.8 *
            (1 -
                face.hairAt(
                  tx.round().clamp(0, 159),
                  ty.round().clamp(0, 159),
                ));
        fc = _mix(fc, skinLit(l + 0.03), cheek);
      }
      c = _mix(c, fc, seen);
    }
    c = beardRoots(c, deg, h, hx, seen, l);
    // The ear's soft shade on the head behind it.
    final ex = (ad - 108) / 13, ey = (h - 0.43) / 0.13;
    final er = math.sqrt(ex * ex + ey * ey);
    c = _mul(c, 1 - 0.16 * (1 - rSmooth(0.6, 1.2, er)));
    // The hair under what is on the head.
    c = hairPaint._onHead(this, p, c, l, er);
    // (The hat's shade under its edge.)
    if (m.hat == null) return c;
    final line = m.hatLine(deg);
    return _mul(c, 1 - 0.3 * rSmooth(line - 0.07, line, h));
  }

  _Rgb cropped(_At p, _Rgb c, double l, double er) {
    final deg = _wrap(p.col), h = p.rowP;
    final ad = deg.abs();
    final line = m.capLine(deg);
    // Cropped short: round the ears and down the nape, a sideburn.
    final low = rTab(const [
      60,
      0.6,
      75,
      0.44,
      88,
      0.6,
      104,
      0.52,
      120,
      0.3,
      180,
      0.2,
    ], ad);
    var hair = rSmooth(low - 0.02, low + 0.05, h) * rSmooth(58, 70, ad);
    hair *= 0.75 + 0.25 * _noise(deg * 0.6, h * 40);
    if (er < 1) hair = 0;
    c = _mix(c, _mul(_stubble, 0.8 + 0.5 * l), 0.85 * hair);
    // (The beanie's shade.)
    c = _mul(c, 1 - 0.3 * rSmooth(line - 0.07, line, h));
    return c;
  }

  _Rgb drawnBack(_At p, _Rgb c, double l) {
    final deg = _wrap(p.col), h = p.rowP;
    final line = m.capLine(deg);
    final grow = rSmooth(
      line - 0.055,
      line - 0.005,
      h + 0.02 * (_noise(deg * 0.5, 1) - 0.5),
    );
    c = _mix(c, _mul(hairBrown, 0.9 + 0.3 * l), grow);
    return c;
  }

  // The light under the jaw and on the neck at height [h] (shares of the
  // head's height above the chin): the jaw's own shade on it, the two
  // muscles running from behind the ears down to the throat's hollow.
  double underJaw(_At p, double h) {
    final ad = _wrap(p.col).abs();
    var l = lit(p) + 0.02;
    l -= 0.17 * rSmooth(-0.26, -0.03, h) * rSmooth(125, 55, ad);
    l -= 0.06 * rSmooth(-0.2, -0.02, h) * rSmooth(120, 150, ad);
    final line = 22 + 78 * rSmooth(-0.36, 0.02, h);
    final d = (ad - line) / 90;
    l += 0.05 * rBell(d, 0.1) - 0.06 * rBell(d + 0.2, 0.09);
    if (m.covered) l -= 0.15 * rSmooth(-0.1, -0.3, h);
    return l;
  }

  _Rgb neck(_At p) {
    final h = p.rowP;
    final l = underJaw(p, h) + (m.covered ? 0 : _SkinPaint.neckFoot(p, h));
    // (Its light runs on over the trunk's own top: `skinLight`.)
    return skinLit(l);
  }

  // An ear from the side: the rim's light roll, the fold inside it, the
  // hollow, the small flap at its front edge, the soft lobe.
  _Rgb ear(_At p) {
    final u = p.u, v = p.v;
    // (Its back, toward the head.)
    final behind = rSmooth(0.8, 0.9, u);
    // (Seen flat: its outline is the flap's own.)
    var l = 0.87;
    final open = rSmooth(0.84, 0.62, v), lobe = rSmooth(0.7, 0.84, v);
    // The rim, rolled over in the light: up the front, over the top, down
    // the back, thinning out into the lobe.
    double ring(double rx, double ry) {
      final x = (u - 0.4) / rx, y = (v - 0.42) / ry;
      return math.sqrt(x * x + y * y);
    }

    final rim = ring(0.37, 0.39), fold = ring(0.215, 0.27);
    final back = rSmooth(-0.25, 0.12, u - 0.4);
    final over = math.max(back, rSmooth(0.36, 0.2, v));
    l += 0.13 * rBell(rim - 0.94, 0.11) * over * open;
    // The groove inside it.
    l -= 0.2 * rBell(rim - 0.73, 0.085) * over * open;
    // The inner fold, forked at the top, a shallow dip in the fork.
    l += 0.1 * rBell(fold - 0.93, 0.17) * back * open;
    l -= 0.08 * rBell2(u - 0.42, v - 0.27, 0.07, 0.045);
    l += 0.07 * rBell(_seg(u, v, 0.24, 0.375, 0.5, 0.36), 0.035);
    // The hollow, deepest by its front.
    final hx = (u - 0.35) / 0.17, hy = (v - 0.55) / 0.145;
    final ho = math.sqrt(hx * hx + hy * hy);
    l -= 0.24 * (1 - rSmooth(0.45, 1.15, ho));
    l -= 0.1 * rBell2(u - 0.27, v - 0.55, 0.07, 0.07);
    // The small flap in front of it, the notch under it, the bump behind.
    l += 0.13 * rBell2(u - 0.15, v - 0.545, 0.055, 0.075);
    l -= 0.08 * rBell2(u - 0.27, v - 0.695, 0.05, 0.035);
    l += 0.07 * rBell2(u - 0.43, v - 0.715, 0.08, 0.045);
    // The lobe, soft and round.
    l += 0.07 * lobe * rBell2(u - 0.38, v - 0.86, 0.18, 0.08);
    l -= 0.05 * rSmooth(0.93, 1, v);
    // (Its front edge runs into the cheek.)
    l += (0.76 - l) * rSmooth(0.14, 0.02, u);
    l += (0.72 - l) * behind;
    final c = skinLit(l);
    return _mix(c, (
      c.$1,
      c.$2 * 0.88,
      c.$3 * 0.86,
    ), 0.45 * rSmooth(0.05, 0.3, u));
  }

  _Rgb capBeanie(_At p) {
    final deg = _wrap(p.col);
    var l = lit(p) + 0.04;
    if (p.row < 1) return (0.05, 0.05, 0.06);
    if (p.row < 2) {
      // The turned-up band: pale, a row of dark blocks round it.
      final t = p.row - 1;
      var c = chosen(ColorChannel.hatAccent, const (0.72, 0.78, 0.86));
      final cell = ((deg + 180) / 22.5) % 1.0;
      final odd = ((deg + 180) / 22.5).floor().isOdd;
      if (t > 0.26 && t < 0.74) {
        if (odd ? (cell > 0.12 && cell < 0.88) : (cell > 0.3 && cell < 0.7)) {
          c = (0.13, 0.15, 0.22);
        }
      }
      l += crease((t - 0.1).abs() * 0.02, 0.002, 0.16);
      l += crease((t - 0.9).abs() * 0.02, 0.002, 0.16);
      l *= 0.95 + 0.05 * math.cos(deg * math.pi / 180 * 64);
      return _mul(c, l);
    }
    if (p.row < 3) return (0.04, 0.04, 0.05);
    // The knit.
    l *= 0.8 + 0.2 * math.cos(deg * math.pi / 180 * 40);
    final knit = m.wear.colors[ColorChannel.hat];
    return _mix(
      knit == null ? (0.06, 0.06, 0.08) : _mul(_rgb(knit), 0.35),
      knit == null ? (0.3, 0.31, 0.36) : _mul(_rgb(knit), 1.15),
      ((l - 0.55) / 0.6).clamp(0.0, 1.0),
    );
  }

  _Rgb capPonytail(_At p) {
    final deg = _wrap(p.col);
    var l = lit(p) + 0.04;
    // Her hair, drawn back: strands from the hairline to the ponytail.
    if (p.row < 1) return _mul(hairBrown, 0.5);
    final strand =
        _noise(deg * 0.55, p.row * 0.7) * 0.6 +
        _noise(deg * 1.7, p.row * 0.4) * 0.4;
    final shine = rBell(p.row - 2.6, 0.75) * (0.4 + 0.6 * strand);
    var c = _mix(_mul(hairBrown, 0.75 + 0.5 * strand), hairLight, 0.55 * shine);
    c = _mul(c, 0.72 + 0.4 * (l - 0.6));
    c = _mul(c, 1 - 0.25 * rSmooth(1.5, 1.0, p.row));
    return c;
  }

  _Rgb pony(_At p) {
    final l = lit(p);
    final strand =
        _noise(p.col * 0.12, p.v * 1.5) * 0.6 +
        _noise(p.col * 0.3, p.v * 3) * 0.4;
    var c = _mix(
      _mul(hairBrown, 0.75 + 0.5 * strand),
      hairLight,
      0.5 * rBell(p.v - 0.42, 0.16) * strand,
    );
    c = _mul(c, 0.7 + 0.45 * (l - 0.6));
    // (Tied at its root.)
    if ((p.v - 0.2).abs() < 0.035) c = (0.08, 0.08, 0.1);
    return c;
  }

  _Rgb band(_At p) {
    if (p.row < 1 || p.row > 2) return (0.04, 0.04, 0.05);
    final t = p.row - 1;
    final l = lit(p);
    var c = _mul(
      chosen(ColorChannel.wrist, const (0.12, 0.12, 0.14)),
      0.6 + 0.6 * l,
    );
    if ((t - 0.5).abs() > 0.32) c = _mul(c, 1.7);
    return c;
  }

  _Rgb at(_At p) => switch (p.sheet.name) {
    'trunk' => switch (m.wear.at(PartSlot.neck)?.paint) {
      final LowNeckPaint n => n._over(this, p, _trunkWorn(p)),
      _ => _trunkWorn(p),
    },
    'leg' => footwear(p) ?? suit(p) ?? jeans._leg(this, p),
    'arm' => _wristWorn(p),
    'hand' => _gloved(p, hand(p)),
    'fist' => _gloved(p, fist(p)),
    'thumb' => _gloved(p, thumb(p)),
    'palm' => _gloved(p, palm(p)),
    'fingers' => _gloved(p, fingers(p)),
    'shoe' => (m.wear.shoes.paint as LowShoePaint)._shoe(this, p),
    'heel' => heelPost(p),
    'neck' => neck(p),
    'ear' => ear(p),
    'head' => head(p),
    'cap' => hairPaint._cap(this, p),
    'pony' => pony(p),
    'band' || 'watch' || 'beads' =>
      (m.wear.at(PartSlot.wrists)!.paint as LowWristPaint)._on(this, p),
    _ => (1, 0, 1),
  };

  // ------------------------------------------------------------ painting

  // A soft brush over a piece, within itself (its edge texels stay its
  // own: nothing of the piece beside it comes in).
  static void _soften(
    Float32List px,
    int size,
    int x0,
    int y0,
    int w,
    int h, [
    int n = 3,
  ]) {
    final was = Float32List(w * h * n);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        for (var ch = 0; ch < n; ch++) {
          was[(y * w + x) * n + ch] = px[((y0 + y) * size + x0 + x) * n + ch];
        }
      }
    }
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        for (var ch = 0; ch < n; ch++) {
          var sum = 0.0;
          for (var dy = -1; dy <= 1; dy++) {
            final yy = (y + dy).clamp(0, h - 1);
            for (var dx = -1; dx <= 1; dx++) {
              final xx = (x + dx).clamp(0, w - 1);
              sum +=
                  was[(yy * w + xx) * n + ch] *
                  (dx == 0 ? 2 : 1) *
                  (dy == 0 ? 2 : 1);
            }
          }
          px[((y0 + y) * size + x0 + x) * n + ch] =
              was[(y * w + x) * n + ch] * 0.45 + sum / 16 * 0.55;
        }
      }
    }
  }

  Uint8List paint(int size) => finish(pieces(size), size);

  /// Every piece as painted, before it is softened.
  Float32List pieces(int size) {
    // (After the colours, where a pair's denim is finer: how much of each
    // texel is that cloth, for [finish].)
    final fine = fineDenim;
    final px = Float32List(size * size * (fine ? 4 : 3));
    samples(size, [...m.sheets, ...m.handPaint], (sheet, tx, ty, p) {
      _fineHere = false;
      final c = at(p);
      final o = (ty * size + tx) * 3;
      px[o] += c.$1 / (sub * sub);
      px[o + 1] += c.$2 / (sub * sub);
      px[o + 2] += c.$3 / (sub * sub);
      if (_fineHere) px[size * size * 3 + ty * size + tx] += 1 / (sub * sub);
    });
    return px;
  }

  /// [under] ([pieces]) with the marks [on] the skin of it, and the right
  /// limbs' own (null: no mark is on a limb, so both sides are alike).
  (Float32List, Float32List?) marksOn(
    Float32List under,
    int size,
    SkinMarkPlaces on,
  ) {
    marks = on;
    final left = Float32List.fromList(under);
    Float32List? right;
    void add(Float32List to, int o, _Rgb c, _Rgb was) {
      to[o] += (c.$1 - was.$1) / (sub * sub);
      to[o + 1] += (c.$2 - was.$2) / (sub * sub);
      to[o + 2] += (c.$3 - was.$3) / (sub * sub);
    }

    samples(size, [...m.sheets, ...m.handPaint], (sheet, tx, ty, p) {
      final l = on.on(p.real, (p.nx, p.ny, p.nz), bare);
      final r = p.sided ? on.on(p.realR, (-p.nx, p.ny, p.nz), bare) : null;
      if (l == null && r == null) return;
      final o = (ty * size + tx) * 3;
      marked = _plain;
      final was = at(p);
      if (l != null) {
        marked = l;
        add(left, o, at(p), was);
      }
      if (p.sided) right ??= Float32List.fromList(under);
      if (r != null) {
        marked = r;
        add(right!, o, at(p), was);
      }
    }, marked: true);
    marked = _plain;
    final other = right;
    if (other == null) return (left, null);
    // (Plain skin where a piece is no limb's: nothing is seen on it.)
    final k = size / PAtlas.size;
    for (final s in m.sheets) {
      if (s.twin || on.twinOf(s) != null) continue;
      final r = s.rect;
      for (var y = (r.y * k).round(); y < ((r.y + r.h) * k).round(); y++) {
        for (var x = (r.x * k).round(); x < ((r.x + r.w) * k).round(); x++) {
          final o = (y * size + x) * 3;
          other[o] = bare.$1;
          other[o + 1] = bare.$2;
          other[o + 2] = bare.$3;
        }
      }
    }
    return (left, other);
  }

  /// [pieces] softened, the gaps between them filled ([px] is used up).
  Uint8List finish(Float32List px, int size) {
    final k = size / PAtlas.size;
    final fine = px.length > size * size * 3;
    for (final s in [...m.sheets, ...m.handPaint]) {
      if (s.twin) continue;
      final x0 = (s.rect.x * k).round(), y0 = (s.rect.y * k).round();
      final w = (s.rect.w * k).round(), h = (s.rect.h * k).round();
      final was = fine ? fineKept(px, size, x0, y0, w, h) : null;
      _soften(px, size, x0, y0, w, h);
      if (was != null) fineSharp(px, was, size, x0, y0, w, h);
    }
    // (The gaps between the pieces take the nearest piece's edge, so
    // nothing dark comes in when a game shrinks or blurs the picture.)
    var gaps = <int>[
      for (var i = 0; i < size * size; i++)
        if (px[i * 3] == 0 && px[i * 3 + 1] == 0 && px[i * 3 + 2] == 0) i,
    ];
    final empty = Uint8List(size * size);
    for (final i in gaps) {
      empty[i] = 1;
    }
    while (gaps.isNotEmpty) {
      final next = <int>[], done = <(int, int)>[];
      for (final i in gaps) {
        final x = i % size, y = i ~/ size;
        final from = x > 0 && empty[i - 1] == 0
            ? i - 1
            : x + 1 < size && empty[i + 1] == 0
            ? i + 1
            : y > 0 && empty[i - size] == 0
            ? i - size
            : y + 1 < size && empty[i + size] == 0
            ? i + size
            : -1;
        from < 0 ? next.add(i) : done.add((i, from));
      }
      if (done.isEmpty) break;
      for (final (i, from) in done) {
        for (var ch = 0; ch < 3; ch++) {
          px[i * 3 + ch] = px[from * 3 + ch];
        }
      }
      for (final (i, _) in done) {
        empty[i] = 0;
      }
      gaps = next;
    }
    final out = Uint8List(size * size * 4);
    for (var i = 0; i < size * size; i++) {
      for (var ch = 0; ch < 3; ch++) {
        out[i * 4 + ch] = (px[i * 3 + ch] * 255).round().clamp(0, 255);
      }
      out[i * 4 + 3] = 255;
    }
    return out;
  }

  // How finely a texel is looked at (samples a side).
  static const sub = 2;

  // Every sample of the pieces [of] in a picture [size] texels a side:
  // the texel it is in and where on the figure it is ([marked]: only of
  // the squares a mark may be on).
  void samples(
    int size,
    List<PSheet> of,
    void Function(PSheet s, int tx, int ty, _At p) each, {
    bool marked = false,
  }) {
    final k = size / PAtlas.size;
    final corners = [for (final c in m.corners) c.at];
    final p = _At();
    // Every corner's normal over all the pieces it is in (as the figure
    // is lit in a game), so the painted light runs on across a join.
    final whole = List<V3>.filled(corners.length, (0.0, 0.0, 0.0));
    for (final s in [
      ...m.sheets,
      ...m.hairSheets,
      ...m.hatSheets,
      ...m.glassSheets,
      ...m.lensSheets,
      ...m.allGear,
    ]) {
      if (s.flip || s.face < 0) continue;
      final t = m.triangles(s, corners, whole: true);
      for (var i = 0; i < t.length; i += 3) {
        final ia = s.ids[t[i]], ib = s.ids[t[i + 1]], ic = s.ids[t[i + 2]];
        final a = corners[ia], b = corners[ib], c = corners[ic];
        final ux = b.$1 - a.$1, uy = b.$2 - a.$2, uz = b.$3 - a.$3;
        final vx = c.$1 - a.$1, vy = c.$2 - a.$2, vz = c.$3 - a.$3;
        final n = (uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx);
        for (final v in [ia, ib, ic]) {
          whole[v] = (
            whole[v].$1 + n.$1,
            whole[v].$2 + n.$2,
            whole[v].$3 + n.$3,
          );
        }
      }
    }
    for (final s in of) {
      if (s.twin) continue;
      // The sheet's corners and their normals (its own, smooth).
      final nor = List<V3>.filled(s.rows * s.cols, (0.0, 0.0, 0.0));
      final t = m.triangles(s, corners, whole: true);
      for (var i = 0; i < t.length; i += 3) {
        final a = corners[s.ids[t[i]]], b = corners[s.ids[t[i + 1]]];
        final c = corners[s.ids[t[i + 2]]];
        final ux = b.$1 - a.$1, uy = b.$2 - a.$2, uz = b.$3 - a.$3;
        final vx = c.$1 - a.$1, vy = c.$2 - a.$2, vz = c.$3 - a.$3;
        final n = (uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx);
        for (final v in [t[i], t[i + 1], t[i + 2]]) {
          // (A column's first and last corner are one: both get it.)
          for (final w in [
            v,
            if (v % s.cols == 0) v + s.cols - 1,
            if (v % s.cols == s.cols - 1) v - s.cols + 1,
          ]) {
            nor[w] = (nor[w].$1 + n.$1, nor[w].$2 + n.$2, nor[w].$3 + n.$3);
          }
        }
      }
      // (A row closed to a point: one normal for all of it.)
      for (var i = 0; i < s.rows; i++) {
        if (s.at(i, 0) != s.at(i, 1)) continue;
        var sum = (0.0, 0.0, 0.0);
        for (var j = 0; j < s.cols; j++) {
          final n = nor[i * s.cols + j];
          sum = (sum.$1 + n.$1, sum.$2 + n.$2, sum.$3 + n.$3);
        }
        for (var j = 0; j < s.cols; j++) {
          nor[i * s.cols + j] = sum;
        }
      }
      final own =
          m.sheets.contains(s) ||
          m.hairSheets.contains(s) ||
          m.hatSheets.contains(s);
      for (var i = 0; i < nor.length; i++) {
        final n = own ? whole[s.ids[i]] : nor[i];
        final len = math.sqrt(n.$1 * n.$1 + n.$2 * n.$2 + n.$3 * n.$3);
        nor[i] = len < 1e-12 ? (0, 1, 0) : (n.$1 / len, n.$2 / len, n.$3 / len);
      }
      p.sheet = s;
      final real = marks?.at, other = marks?.twinOf(s)?.ids;
      p.sided = other != null;
      final near = !marked
          ? null
          : [
              for (var c = 0; c < s.rows * s.cols; c++)
                c % s.cols < s.cols - 1 &&
                    c ~/ s.cols < s.rows - 1 &&
                    [s.ids, ?other].any(
                      (ids) => marks!.near([
                        for (final d in [0, 1, s.cols, s.cols + 1])
                          real![ids[c + d]],
                      ]),
                    ),
            ];
      final x0 = (s.rect.x * k).round(), y0 = (s.rect.y * k).round();
      final w = (s.rect.w * k).round(), h = (s.rect.h * k).round();
      for (var ty = 0; ty < h; ty++) {
        for (var tx = 0; tx < w; tx++) {
          for (var sy = 0; sy < sub; sy++) {
            for (var sx = 0; sx < sub; sx++) {
              final u =
                  ((tx + (sx + 0.5) / sub - s.rect.pad * k) /
                          (w - 2 * s.rect.pad * k))
                      .clamp(0.0, 1.0);
              final v =
                  ((ty + (sy + 0.5) / sub - s.rect.pad * k) /
                          (h - 2 * s.rect.pad * k))
                      .clamp(0.0, 1.0);
              var j = 0;
              while (j + 2 < s.cols && s.us[j + 1] < u) {
                j++;
              }
              var i = 0;
              while (i + 2 < s.rows && s.vs[i + 1] < v) {
                i++;
              }
              if (near != null && !near[i * s.cols + j]) continue;
              final fu = ((u - s.us[j]) / (s.us[j + 1] - s.us[j])).clamp(
                0.0,
                1.0,
              );
              final fv = ((v - s.vs[i]) / (s.vs[i + 1] - s.vs[i])).clamp(
                0.0,
                1.0,
              );
              // (By the very triangle it is drawn on, so a curve painted
              // across two of them stays a curve on the figure.)
              final low = fu <= fv;
              final w00 = !own ? (1 - fu) * (1 - fv) : (low ? 1 - fv : 1 - fu);
              final w10 = !own ? fu * (1 - fv) : (low ? 0.0 : fu - fv);
              final w01 = !own ? (1 - fu) * fv : (low ? fv - fu : 0.0);
              final w11 = !own ? fu * fv : (low ? fu : fv);
              final a = i * s.cols + j;
              final c00 = corners[s.ids[a]], c10 = corners[s.ids[a + 1]];
              final c01 = corners[s.ids[a + s.cols]];
              final c11 = corners[s.ids[a + s.cols + 1]];
              final n00 = nor[a], n10 = nor[a + 1];
              final n01 = nor[a + s.cols], n11 = nor[a + s.cols + 1];
              final a00 = m.corners[s.ids[a]].arm;
              final a10 = m.corners[s.ids[a + 1]].arm;
              final a01 = m.corners[s.ids[a + s.cols]].arm;
              final a11 = m.corners[s.ids[a + s.cols + 1]].arm;
              p
                ..arm = a00 * w00 + a10 * w10 + a01 * w01 + a11 * w11
                ..u = u
                ..v = v
                ..row = i + fv
                ..col = s.colP[j] + (s.colP[j + 1] - s.colP[j]) * fu
                ..rowP = s.rowP[i] + (s.rowP[i + 1] - s.rowP[i]) * fv
                ..x = c00.$1 * w00 + c10.$1 * w10 + c01.$1 * w01 + c11.$1 * w11
                ..y = c00.$2 * w00 + c10.$2 * w10 + c01.$2 * w01 + c11.$2 * w11
                ..z = c00.$3 * w00 + c10.$3 * w10 + c01.$3 * w01 + c11.$3 * w11;
              final nx =
                  n00.$1 * w00 + n10.$1 * w10 + n01.$1 * w01 + n11.$1 * w11;
              final ny =
                  n00.$2 * w00 + n10.$2 * w10 + n01.$2 * w01 + n11.$2 * w11;
              final nz =
                  n00.$3 * w00 + n10.$3 * w10 + n01.$3 * w01 + n11.$3 * w11;
              final nl = math.sqrt(nx * nx + ny * ny + nz * nz);
              p
                ..nx = nl < 1e-9 ? 0 : nx / nl
                ..ny = nl < 1e-9 ? 1 : ny / nl
                ..nz = nl < 1e-9 ? 0 : nz / nl;
              if (real != null) {
                V3 at4(List<int> ids) {
                  final a4 = real[ids[a]], b4 = real[ids[a + 1]];
                  final c4 = real[ids[a + s.cols]];
                  final d4 = real[ids[a + s.cols + 1]];
                  return (
                    a4.$1 * w00 + b4.$1 * w10 + c4.$1 * w01 + d4.$1 * w11,
                    a4.$2 * w00 + b4.$2 * w10 + c4.$2 * w01 + d4.$2 * w11,
                    a4.$3 * w00 + b4.$3 * w10 + c4.$3 * w01 + d4.$3 * w11,
                  );
                }

                p.real = at4(s.ids);
                if (other != null) p.realR = at4(other);
              }
              each(s, x0 + tx, y0 + ty, p);
            }
          }
        }
      }
    }
  }
}

/// The face's own pictures for a low-poly figure: any picture of the face
/// painter's (a blink, a mood, a speech mouth) laid round the head as the
/// one at rest is in the figure's whole picture, with the very same light
/// and softness: the part [Ps2Model.faceBox] of it. So a face put in the
/// place of another changes nothing round it.
class Ps2FacePictures {
  Ps2FacePictures._(this._by, this.size) {
    final k = size / PAtlas.size;
    const box = Ps2Model.faceBox;
    side = (box.w * k).round();
    // (Two texels more all round, inside the head's piece, so the soft
    // brush does at the edges what it does in the whole picture.)
    const head = PAtlas.head;
    _x0 = math.max((box.x * k).round() - 2, (head.x * k).round());
    _y0 = math.max((box.y * k).round() - 2, (head.y * k).round());
    _w =
        math.min(
          (box.x * k).round() + side + 2,
          ((head.x + head.w) * k).round(),
        ) -
        _x0;
    _h =
        math.min(
          (box.y * k).round() + side + 2,
          ((head.y + head.h) * k).round(),
        ) -
        _y0;
    _inX = (box.x * k).round() - _x0;
    _inY = (box.y * k).round() - _y0;
    // What the head is with no light from the face at all, and how much
    // of the face each sample lets through (the painting is even in it).
    _base = Float32List(_w * _h * 3);
    const n = _Ps2Painter.sub * _Ps2Painter.sub;
    final to = <int>[], at = <double>[];
    var tx = 0.0, ty = 0.0;
    _by.samples(size, [_by.m.sheets.firstWhere((s) => s.name == 'head')], (
      _,
      x,
      y,
      p,
    ) {
      final i = x - _x0, j = y - _y0;
      if (i < 0 || j < 0 || i >= _w || j >= _h) return;
      _by.probe = (x, y) {
        tx = x;
        ty = y;
        return (0, 0, 0);
      };
      _by._mark(p);
      final a = _by.head(p);
      _by.probe = (_, _) => (1, 1, 1);
      final b = _by.head(p);
      final o = j * _w + i;
      _base[o * 3] += a.$1 / n;
      _base[o * 3 + 1] += a.$2 / n;
      _base[o * 3 + 2] += a.$3 / n;
      final through = b.$1 - a.$1;
      if (through < 1e-4) return;
      // (Even in all three but where a mark tints the face.)
      final plain = _by.marked == _Ps2Painter._plain;
      const last = RFacePainter.size - 1.001;
      to.add(o);
      at.addAll([
        tx.clamp(0.0, last),
        ty.clamp(0.0, last),
        through / n,
        plain ? through / n : (b.$2 - a.$2) / n,
        plain ? through / n : (b.$3 - a.$3) / n,
      ]);
    });
    _by
      ..probe = null
      ..marked = _Ps2Painter._plain;
    _to = Int32List.fromList(to);
    _at = Float32List.fromList(at);
  }

  static final _made = <String, Ps2FacePictures>{};

  /// Those of [model] with the face [look], cut from a whole picture
  /// [size] texels a side. Kept, as [Ps2Picture.of]'s are.
  static Ps2FacePictures of(
    Ps2Model model,
    RFaceLook look, {
    int size = 512,
    SkinMarkPlaces? marks,
  }) {
    final key =
        '${model.sex.name} ${model.wear.paintKey} ${look.key} $size '
        '${marks?.key ?? ''}';
    if (_made.length > 6) _made.clear();
    return _made.putIfAbsent(
      key,
      () => Ps2FacePictures._(_Ps2Painter(model, look)..marks = marks, size),
    );
  }

  final _Ps2Painter _by;

  /// The whole picture's size, and the face pictures' ([side] a side).
  final int size;
  late final int side;
  late final int _x0, _y0, _w, _h, _inX, _inY;
  late final Float32List _base, _at;
  late final Int32List _to;

  // [px] (RGBA, [across] face pictures a row; the one at column [cx],
  // row [cy]) laid round the head: RGB, or RGBA if it is a layer.
  Uint8List _lay(Uint8List px, int across, int cx, int cy, bool layer) {
    const n = RFacePainter.size;
    final row = n * across, from = (cy * n * row + cx * n) * 4;
    final chs = layer ? 4 : 3;
    final to = Float32List(_w * _h * chs);
    if (!layer) to.setAll(0, _base);
    final got = Float32List(4);
    for (var s = 0; s < _to.length; s++) {
      final x = _at[s * 5], y = _at[s * 5 + 1];
      final x0 = x.toInt(), y0 = y.toInt();
      final fx = x - x0, fy = y - y0;
      got.fillRange(0, 4, 0);
      for (final (i, w) in [
        (0, (1 - fx) * (1 - fy)),
        (4, fx * (1 - fy)),
        (row * 4, (1 - fx) * fy),
        (row * 4 + 4, fx * fy),
      ]) {
        final o = from + (y0 * row + x0) * 4 + i;
        final a = layer ? px[o + 3] / 255 * w : w;
        if (a == 0) continue;
        got[0] += px[o] / 255 * a;
        got[1] += px[o + 1] / 255 * a;
        got[2] += px[o + 2] / 255 * a;
        got[3] += a;
      }
      final o = _to[s] * chs;
      for (var ch = 0; ch < 3; ch++) {
        to[o + ch] += got[ch] * _at[s * 5 + 2 + ch];
      }
      if (layer) to[o + 3] += got[3] / (_Ps2Painter.sub * _Ps2Painter.sub);
    }
    if (layer) {
      // (A layer over the bare face must come out as the whole picture
      // does: its colour has the head's own under it, as much as it
      // covers.)
      for (var i = 0; i < _w * _h; i++) {
        final a = to[i * 4 + 3];
        for (var ch = 0; ch < 3; ch++) {
          to[i * 4 + ch] += _base[i * 3 + ch] * a;
        }
      }
    }
    _Ps2Painter._soften(to, _w, 0, 0, _w, _h, chs);
    final out = Uint8List(side * side * 4);
    int b(double v) => (v * 255).round().clamp(0, 255);
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        final i = ((y + _inY) * _w + x + _inX) * chs, o = (y * side + x) * 4;
        final a = layer ? to[i + 3] : 1.0;
        if (a <= 0) continue;
        for (var ch = 0; ch < 3; ch++) {
          out[o + ch] = b(to[i + ch] / a);
        }
        out[o + 3] = b(a);
      }
    }
    return out;
  }

  /// A whole face picture of the face painter's, laid round the head.
  Uint8List picture(Uint8List face) => _lay(_by.lipTint(face), 1, 0, 0, false);

  /// A layer of one (its see-through kept).
  Uint8List layer(Uint8List tile) => _lay(_by.lipTint(tile), 1, 0, 0, true);

  /// An atlas of 4 by 4 of them.
  Uint8List atlas(Uint8List tiles) {
    final px = _by.lipTint(tiles, 4);
    final row = side * 4, out = Uint8List(row * row * 4);
    for (var k = 0; k < 16; k++) {
      final t = _lay(px, 4, k % 4, k ~/ 4, true);
      for (var y = 0; y < side; y++) {
        final o = ((k ~/ 4 * side + y) * row + k % 4 * side) * 4;
        out.setRange(o, o + side * 4, t, y * side * 4);
      }
    }
    return out;
  }
}

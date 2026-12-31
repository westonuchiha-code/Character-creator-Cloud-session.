// A top in a picture painted outside the creator, on a flat template of its
// own ([LowTopStrip]): the front as seen from in front on the left half, the
// back as seen from behind on the right half, the sleeves hanging beside
// them. The top then is a piece of its own (`wear_<id>`), as trousers are
// (`low_panels.dart`). Where the picture has no cloth (its ground, or the
// flat green of a jacket's opening) the figure's own paint shows: the skin,
// or what is worn under it.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../design.dart' show BodyTweaks;
import '../parts.dart' show PartSlot;
import '../spec.dart';
import 'body_figure.dart';
import 'body_shape.dart';
import 'body_spec.dart';
import 'low_panels.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_reach.dart';
import 'ps2_shape.dart';

/// Whether [part] can wear a picture on the tops' template.
bool lowTopTakesPicture(LowPart? part) =>
    part != null &&
    part.slot == PartSlot.top &&
    part.cut is LowTopCut &&
    // (A coat's tails are not on the template.)
    (part.cut as LowTopCut).shape?.tails == null &&
    ((part.cut as LowTopCut).shape != null ||
        identical(part.cut, LowTopCut.hoodie));

/// Where a corner of the sheets is on a template, and on the figure's own
/// picture.
typedef LowSpot = (int id, double x, double y, double u, double v);

/// A piece of something worn, laid flat on its template.
typedef LowFlat = ({List<LowSpot> at, List<int> tris, bool right});

/// The top [Ps2Model] wears as a piece of its own on the template.
extension LowTopPiece on Ps2Model {
  /// Whether a square of [s] is the top's cloth, seen from outside.
  bool isTop(PSheet s, int i, int j) => switch (s.name) {
    'trunk' => i < marks['hem']!,
    'arm' => i < _sleeveTo(s),
    _ => false,
  };

  // The last row of the sleeve (0: it has none).
  int _sleeveTo(PSheet arm) =>
      (top.shape?.sleeve ?? 2) == 0 ? 0 : marks['sleeve'] ?? arm.rows - 2;

  /// The top as a piece, laid on [strip]'s picture.
  RPart topPart(
    FacetSpec spec,
    LowTopStrip strip, {
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    final part = RPart('wear_${wear.top.id}', RPage.top, slot: 'top');
    layFlat(part, topPanels(strip), spec, shape, tweaks);
    return part;
  }

  /// Puts [flats] in [part], as the body stands.
  void layFlat(
    RPart part,
    List<LowFlat> flats,
    FacetSpec spec,
    RBodyShape shape,
    BodyTweaks tweaks,
  ) {
    final (at, nor) = place(spec, shape: shape, tweaks: tweaks);
    for (final p in flats) {
      final first = <int>[
        for (final (n, x, y, _, _) in p.at)
          part.add(
            at[n],
            nor[n],
            x / LowPanels.width,
            y / LowPanels.height,
            corners[n].weight,
          ),
      ];
      part.idx.addAll([for (final t in p.tris) first[t]]);
    }
  }

  /// Its corners on the template, a panel each: the front and the back of
  /// the trunk and of each sleeve. (As modelled: the same however the
  /// sliders stand.)
  List<LowFlat> topPanels(LowTopStrip strip) {
    V3 pos(int n) => corners[n].at;
    double gap(int a, int b) {
      final p = pos(a), q = pos(b);
      final x = p.$1 - q.$1, y = p.$2 - q.$2, z = p.$3 - q.$3;
      return math.sqrt(x * x + y * y + z * z);
    }

    final trunk = sheets.firstWhere((s) => s.name == 'trunk');
    final r0 = marks['arm']!, hem = marks['hem']!;
    final open = top.shape?.neck == LowNeck.open;
    final half = trunk.cols ~/ 2;
    final out = <LowFlat>[];

    void grid(
      PSheet s,
      int rows,
      List<int> cols,
      (double, double) Function(int i, int j) place,
    ) {
      final tris = triangles(s, [for (final c in corners) c.at]);
      final at = <LowSpot>[], to = <int, int>{};
      final r = s.rect;
      for (var i = 0; i <= rows; i++) {
        for (final j in cols) {
          final (x, y) = place(i, j);
          to[i * s.cols + j] = at.length;
          at.add((
            s.at(i, j),
            x,
            y,
            (r.x + r.pad + s.us[j] * (r.w - 2 * r.pad)) / PAtlas.size,
            (r.y + r.pad + s.vs[i] * (r.h - 2 * r.pad)) / PAtlas.size,
          ));
        }
      }
      out.add((
        at: at,
        tris: [
          for (var t = 0; t < tris.length; t += 3)
            if ([0, 1, 2].every((k) => to.containsKey(tris[t + k])))
              for (var k = 0; k < 3; k++) to[tris[t + k]]!,
        ],
        right: s.twin,
      ));
    }

    // The armhole's corners, from the middle: the top of the shoulder, in
    // front of it, half way down, the armpit's front, the armpit.
    const shoulder = (172.0, 104.0), over = (160.0, 146.0);
    const mid = (158.0, 205.0), under = (162.0, 262.0), pit = (186.0, 300.0);
    double up(int i, int j) => pos(trunk.at(i, j)).$2;
    for (final back in const [false, true]) {
      final m = back ? LowPanels.backX : LowPanels.frontX;
      final c0 = back ? half : 0, centre = c0 + half ~/ 2;
      final deep = back ? 86.0 : 128.0;
      final y0 = up(r0, centre), y1 = up(hem, centre);
      // (Under the neck's edge as far as it is under it on the figure.)
      final from = deep + (open ? 0 : 26);
      double down(double y) => from + (strip.hem - from) * (y0 - y) / (y0 - y1);
      final s0 = up(r0 + 2, c0), s1 = up(hem, c0);
      grid(trunk, hem, [for (var j = c0; j <= c0 + half; j++) j], (i, j) {
        final side = j >= centre ? 1.0 : -1.0;
        final n = (j - centre).abs(), last = half ~/ 2;
        // The neck: its edge's curve, rim and foot.
        if (i < r0) {
          final a = n / last * math.pi / 2;
          final by = (i == r0 - 1 && !open) ? 16.0 : (i == 0 ? -6.0 : 0.0);
          final wide = 66 + by, low = deep + by - (open ? 16 : 0);
          final x = wide * math.sin(a), y = 62 + (low - 62) * math.cos(a);
          // (Never over the shoulder's edge.)
          return (m + side * x, math.max(y, LowTopStrip.slope(x) + 5));
        }
        if (i <= r0 + 2) {
          if (n == last) {
            final p = i == r0 + 2 ? pit : shoulder;
            return (m + side * p.$1, p.$2);
          }
          final p = [over, mid, under][i - r0];
          double round(int to) {
            var d = 0.0;
            for (var k = 0; k < to; k++) {
              final s = side.toInt();
              d += gap(
                trunk.at(i, centre + s * k),
                trunk.at(i, centre + s * (k + 1)),
              );
            }
            return d;
          }

          final t = round(n) / round(last - 1);
          final y = down(up(i, centre));
          return (m + side * p.$1 * t, y + (p.$2 - y) * t * t);
        }
        double round(int to) {
          var d = 0.0;
          for (var k = 0; k < to; k++) {
            final s = side.toInt();
            d += gap(
              trunk.at(i, centre + s * k),
              trunk.at(i, centre + s * (k + 1)),
            );
          }
          return d;
        }

        final t = n == 0 ? 0.0 : round(n) / round(last);
        final y = i == hem ? strip.hem : down(up(i, centre));
        // (The side seam starts at the armpit: what is level under it is
        // level all the way round again lower down.)
        final at = i == hem
            ? strip.hem
            : pit.$2 + (strip.hem - pit.$2) * (s0 - up(i, c0)) / (s0 - s1);
        return (m + side * 186 * t, y + (at - y) * t * t);
      });
    }

    for (final arm in sheets.where((s) => s.name == 'arm')) {
      final to = _sleeveTo(arm);
      if (to == 0) continue;
      final h = arm.cols ~/ 2;
      final end = arm.rowP[to];
      final low = end > 1.8
          ? strip.sleeve
          : math.min(strip.sleeve, 104 + 398 * end);
      final left = pos(arm.at(to, h)).$1 > 0;
      for (final back in const [false, true]) {
        final m = back ? LowPanels.backX : LowPanels.frontX;
        final sign = left != back ? 1.0 : -1.0;
        const hole = [pit, under, mid, over, shoulder];
        grid(
          arm,
          to,
          [for (var j = back ? h : 0; j <= (back ? 2 * h : h); j++) j],
          (i, j) {
            final n = back ? 2 * h - j : j; // (0 the armpit, 4 the top)
            if (i == 0) return (m + sign * hole[n].$1, hole[n].$2);
            final t = i == to ? 1.0 : arm.rowP[i] / end;
            final yo = shoulder.$2 + (low - shoulder.$2) * t;
            final yi =
                pit.$2 + (low - pit.$2) * (1 - math.pow(1 - t, 1.3).toDouble());
            double round(int to) {
              var d = 0.0;
              for (var k = 0; k < to; k++) {
                final a = back ? 2 * h - k : k, b = back ? a - 1 : a + 1;
                d += gap(arm.at(i, a), arm.at(i, b));
              }
              return d;
            }

            final f = n == 0 ? 0.0 : round(n) / round(h);
            final xi = LowTopStrip.inside(yi), xo = LowTopStrip.outside(yo);
            var x = xi + (xo - xi) * f, y = yi + (yo - yi) * f;
            // (Near the armhole it still has the hole's own shape.)
            final k = math.max(0.0, 1 - i / 3);
            x += k * (hole[n].$1 - (pit.$1 + (shoulder.$1 - pit.$1) * f));
            y += k * (hole[n].$2 - (pit.$2 + (shoulder.$2 - pit.$2) * f));
            return (m + sign * x, y);
          },
        );
      }
    }
    return out;
  }
}

/// A top's picture as a design keeps it, read: where its hem and its
/// sleeves' ends are, and which of it is cloth.
class LowTopStrip {
  LowTopStrip._(this.picture, this.hem, this.sleeve);

  /// The picture on the template, [LowPanels.width] by [LowPanels.height].
  final img.Image picture;

  /// How far down it the hem and the sleeves' ends are.
  final double hem, sleeve;

  static const _out = [
    (172.0, 104.0), (204.0, 132.0), (226.0, 170.0), (243.0, 220.0), //
    (262.0, 300.0), (286.0, 420.0), (307.0, 560.0), (345.0, 900.0),
  ];
  static const _in = [
    (187.0, 300.0), (188.0, 326.0), (198.0, 420.0), (214.0, 560.0), //
    (262.0, 900.0),
  ];
  static double _edge(List<(double, double)> e, double y) {
    if (y <= e.first.$2) return e.first.$1;
    for (var i = 1; i < e.length; i++) {
      if (y > e[i].$2) continue;
      final t = (y - e[i - 1].$2) / (e[i].$2 - e[i - 1].$2);
      return e[i - 1].$1 + (e[i].$1 - e[i - 1].$1) * t;
    }
    return e.last.$1;
  }

  /// How far from a panel's middle a sleeve's outer and inner edges are,
  /// [y] down it.
  static double outside(double y) => _edge(_out, y);
  static double inside(double y) => _edge(_in, y);

  /// How far down the shoulder's edge is, [x] from a panel's middle.
  static double slope(double x) => 62 + (math.max(66.0, x) - 66) * 42 / 106;

  // Whether a place is at the shape's outer edges (not the neck's or an
  // arm hole's, which a picture may cut as it likes).
  bool _rim(double d, double y) {
    const by = 12;
    final x = d.abs();
    if (y > hem + 4 && x < 190 && y > 330) return false;
    if (x < 66 && y < hem - by) return false;
    if (y < 330) return y < slope(x) + by || x > 160 && x > outside(y) - by;
    if (x <= 187) return x > 186 - by || y > hem - by;
    return x > outside(y) - by || x < inside(y) + by || y > sleeve - by;
  }

  /// A picture file's bytes ([file]) as a design keeps it; null when it is
  /// no picture. Slow: off the UI thread.
  static String? pack(Uint8List file, {int quality = 92}) {
    img.Image? p;
    try {
      p = img.decodeImage(file);
    } catch (_) {
      return null;
    }
    if (p == null || p.width < 16 || p.height < 16) return null;
    final q = img.copyResize(
      p.convert(numChannels: 3, format: img.Format.uint8),
      width: LowPanels.width,
      height: LowPanels.height,
      interpolation: img.Interpolation.average,
    );
    // (Full colour at every dot: the ground's edge stays sharp.)
    return base64Encode(
      img.encodeJpg(q, quality: quality, chroma: img.JpegChroma.yuv444),
    );
  }

  static final _read = <String, LowTopStrip>{};

  /// [packed] read.
  static LowTopStrip of(String packed) {
    final key = '${packed.length} ${packed.hashCode}';
    if (_read.length > 4) _read.clear();
    return _read[key] ??= _of(img.decodeJpg(base64Decode(packed))!);
  }

  static LowTopStrip _of(img.Image p) {
    double low(double from, double to) {
      for (var y = p.height - 1; y > 200; y--) {
        var n = 0, all = 0;
        for (final m in const [LowPanels.frontX, LowPanels.backX]) {
          for (var d = from; d < to; d += 4) {
            for (final s in const [-1, 1]) {
              all++;
              if (isCloth(p.getPixel((m + s * d).toInt(), y))) n++;
            }
          }
        }
        if (n * 6 > all) return y + 1.0;
      }
      return 0;
    }

    final hem = low(100, 176);
    // (Sleeves: beside the trunk; none: as long as they would be.)
    final sleeve = low(200, 345);
    return LowTopStrip._(p, hem == 0 ? 960 : hem, sleeve < 340 ? 900 : sleeve);
  }

  /// Whether a dot is cloth: not the magenta ground, nor the flat green of
  /// an opening.
  static bool isCloth(img.Pixel c) => _bare(c) < 0.5;

  /// How much cloth there is at each dot of a picture [size] by [size]
  /// (0-1), and the cloth's colour with nothing of the ground in it.
  (img.Image, Float32List) cloth(int size) => lowCloth(picture, size, (x, y) {
    final m = x < LowPanels.width / 2 ? LowPanels.frontX : LowPanels.backX;
    return _rim(x - m, y);
  });

  /// The empty template as a PNG to paint on.
  static Uint8List template() {
    final p = img.Image(width: LowPanels.width, height: LowPanels.height);
    for (final c in p) {
      final back = c.x >= LowPanels.width ~/ 2;
      final x = (c.x + 0.5 - (back ? LowPanels.backX : LowPanels.frontX)).abs();
      final y = c.y + 0.5, deep = back ? 86.0 : 128.0;
      // The neck's edge, then the shoulder's slope.
      final neck = x >= 66
          ? slope(x)
          : 62 + (deep - 62) * math.sqrt(1 - x * x / (66 * 66));
      final trunk = x < 186 && y < 960 && y > neck && (x < 172 || y > 300);
      final sleeve =
          y > 104 &&
          y < 900 &&
          x < outside(y) &&
          (y < 300 ? x >= 160 : x > inside(y));
      if (!trunk && !sleeve) {
        c.setRgb(255, 0, 255);
        continue;
      }
      final line =
          trunk && (x > 184 && y > 300 || y > 958 || y < neck + 2) ||
          sleeve && (x > outside(y) - 2 || y > 898 || x < inside(y) + 2) ||
          y > 104 && y < 300 && (x - 160).abs() < 1;
      final v = line ? 110 : 190;
      c.setRgb(v, v, v);
    }
    return img.encodePng(p);
  }
}

/// How much cloth there is at each dot of a picture [size] by [size]
/// (0-1), and the cloth's colour with nothing of the ground in it. Where [edge]
/// says a place (on the template) is at the shape's edge, cloth painted a
/// little short of it goes on to it.
(img.Image, Float32List) lowCloth(
  img.Image picture,
  int size,
  bool Function(double x, double y) edge,
) {
  final src = img.copyResize(
    picture,
    width: size,
    height: size,
    interpolation: img.Interpolation.average,
  );
  final on = Float32List(size * size);
  for (final c in src) {
    final g = _bare(c);
    on[c.y * size + c.x] = g < 0.12 ? 1 : math.max(0.0, 1 - g * 1.6);
  }
  // (Where the two mix the colour is the nearest clean cloth's. And past
  // an edge.)
  final out = img.Image.from(src);
  final had = Float32List.fromList(on);
  for (final c in out) {
    final i = c.y * size + c.x;
    if (had[i] == 1) continue;
    final x = (c.x + 0.5) * LowPanels.width / size;
    final y = (c.y + 0.5) * LowPanels.height / size;
    final q = src.getPixel(c.x, c.y);
    final rim = q.g <= math.max(q.r, q.b) && edge(x, y);
    if (had[i] == 0 && !rim) continue;
    search:
    for (var r = 1; r < (rim ? math.max(5, size * 12 ~/ 1024) : 5); r++) {
      for (var dy = -r; dy <= r; dy++) {
        for (var dx = -r; dx <= r; dx++) {
          final x = c.x + dx, y = c.y + dy;
          if (x < 0 || y < 0 || x >= size || y >= size) continue;
          if (had[y * size + x] < 1) continue;
          final q = src.getPixel(x, y);
          c.setRgb(q.r, q.g, q.b);
          if (rim) on[i] = 1;
          break search;
        }
      }
    }
  }
  return (out, on);
}

// How much of the ground's or the opening's colour there is in it.
double _bare(img.Pixel c) {
  final magenta = math.min(c.r, c.b) - c.g;
  final green = c.g - math.max(c.r, c.b);
  return (math.max(magenta, green) / 170).clamp(0.0, 1.0).toDouble();
}

/// [strip] on [model]'s top, in [color] (`LowPanelPicture.of`), over the
/// figure's own [paint].
LowPanelPicture lowTopPicture(
  Ps2Model model,
  LowTopStrip strip,
  Ps2Picture paint, {
  int size = 1024,
  int? color,
}) {
  final (src, on) = strip.cloth(size);
  return lowFlatPicture(
    model,
    model.topPanels(strip),
    src,
    on,
    paint,
    size: size,
    color: color,
  );
}

/// The picture [src] on [flats] of [model], where there is cloth ([on]); the
/// figure's own [paint] where there is none.
LowPanelPicture lowFlatPicture(
  Ps2Model model,
  List<LowFlat> flats,
  img.Image src,
  Float32List on,
  Ps2Picture paint, {
  required int size,
  int? color,
}) {
  final shade = _shade(on, size);
  final (_, nor) = model.place(realisticBase(model.sex));
  final light = Float32List(size * size);
  final u = Float32List(size * size), v = Float32List(size * size);
  final right = Uint8List(size * size);
  for (final p in flats) {
    final lit = [
      for (final a in p.at)
        () {
          final n = nor[a.$1];
          return (0.79 + 0.14 * n.$2 + 0.12 * n.$3.abs() - 0.08 * n.$1.abs())
              .clamp(0.5, 1.06);
        }(),
    ];
    lowRaster(
      [for (final a in p.at) a.$2 / LowPanels.width * size],
      [for (final a in p.at) a.$3 / LowPanels.height * size],
      p.tris,
      size,
      (i, a, b, c, wa, wb, wc) {
        light[i] = wa * lit[a] + wb * lit[b] + wc * lit[c];
        u[i] = wa * p.at[a].$4 + wb * p.at[b].$4 + wc * p.at[c].$4;
        v[i] = wa * p.at[a].$5 + wb * p.at[b].$5 + wc * p.at[c].$5;
        right[i] = p.right ? 1 : 0;
      },
    );
  }
  final dye = LowDye(src, color, (i) => light[i] > 0 && on[i] == 1);
  final out = Uint8List(size * size * 4);
  for (var i = 0; i < light.length; i++) {
    out[i * 4 + 3] = 255;
    if (light[i] == 0) continue;
    dye.put(out, i, i % size, i ~/ size, light[i]);
    final k = 1 - on[i];
    if (k <= 0) continue;
    final own = right[i] == 1 ? paint.right ?? paint.rgba : paint.rgba;
    final n = paint.size;
    final fx = (u[i] * n - 0.5).clamp(0.0, n - 1.001);
    final fy = (v[i] * n - 0.5).clamp(0.0, n - 1.001);
    final x = fx.floor(), y = fy.floor();
    final tx = fx - x, ty = fy - y;
    for (var c = 0; c < 3; c++) {
      double at(int x, int y) => own[(y * n + x) * 4 + c] + 0.0;
      final under =
          (at(x, y) * (1 - tx) + at(x + 1, y) * tx) * (1 - ty) +
          (at(x, y + 1) * (1 - tx) + at(x + 1, y + 1) * tx) * ty;
      out[i * 4 + c] = (out[i * 4 + c] * on[i] + under * k * shade[i]).round();
    }
  }
  // (Past a panel's edge: as the edge, for the picture's smaller sizes.)
  final done = Uint8List(size * size);
  for (var i = 0; i < light.length; i++) {
    if (light[i] > 0) done[i] = 1;
  }
  for (var pass = 1; pass <= 8; pass++) {
    for (var i = 0; i < done.length; i++) {
      if (done[i] != 0) continue;
      for (final d in [-1, 1, -size, size]) {
        final k = i + d;
        if (k < 0 || k >= done.length || done[k] == 0 || done[k] > pass) {
          continue;
        }
        out.setRange(i * 4, i * 4 + 3, out, k * 4);
        done[i] = pass + 1;
        break;
      }
    }
  }
  return LowPanelPicture(size, out);
}

// The shade the cloth's edge throws on what is under it: how light each dot
// is (1: clear of it).
Float32List _shade(Float32List on, int size) {
  final r = size ~/ 80, out = Float32List(size * size);
  for (var y = 0; y < size; y++) {
    var sum = 0.0;
    for (var x = -r; x < size; x++) {
      if (x + r < size) sum += on[y * size + x + r];
      if (x - r - 1 >= 0) sum -= on[y * size + x - r - 1];
      if (x >= 0) out[y * size + x] = 1 - 0.55 * sum / (2 * r + 1);
    }
  }
  return out;
}

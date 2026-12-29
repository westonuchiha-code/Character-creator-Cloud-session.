// A garment in a picture painted outside the creator: a PNG on a fixed
// template, its front and back laid flat. The garment then is a piece of
// its own (`wear_<id>`) on its own picture and material, where otherwise
// it is part of the figure's one mesh and one painted picture.
//
// Trousers ([LowPanels.trousers]): the front as seen from in front on the
// left half of the picture, the back as seen from behind on the right
// half, one outline for every pair and both bodies. Down the picture a
// place is where it is on the body (belt, crotch, knee, floor), so one
// picture fits every cut; across, it is how far round the cloth goes.
//
// Skirts ([LowSkirtStrip]) are pieces of their own already
// (`low_skirt.dart`): one strip round them, laid where their paint is.
export 'low_panel_fit.dart' show LowPanels, LowSkirtStrip;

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
import 'low_panel_fit.dart';
import 'low_parts.dart';
import 'low_skirt.dart';
import 'ps2_paint.dart';
import 'ps2_reach.dart';
import 'ps2_shape.dart';

// Where the hem of shorts ending [end] up the leg (`LowLegs.end`) is
// down the picture: cut-offs 370, to the knee 520, long 650, capris 745.
double _shortsHem(double end) => rTab(const [
  0.27, 745, 0.37, 650, 0.5, 520, 0.655, 370, //
], end);

/// Whether [part] can wear a picture on the trousers' template.
bool lowTakesPicture(LowPart? part) =>
    part != null &&
    part.slot == PartSlot.bottom &&
    part.cut is LowBottomCut &&
    (part.cut as LowBottomCut).skirt == null;

/// The trousers [Ps2Model] wears as a piece of their own on the template.
extension LowPanelPiece on Ps2Model {
  /// The first of the trunk's rows that is the trousers'.
  int get trousersFrom =>
      overHips ? marks['under']! : marks['waist'] ?? marks['jeans']!;

  /// Whether a square of [s] is the trousers' (else the figure's own).
  bool isTrousers(PSheet s, int i, int j) => switch (s.name) {
    'trunk' => i >= trousersFrom,
    'leg' => i < _trousersTo(s),
    _ => false,
  };

  // The leg's last row of trousers: the hem; the boot or the sock a tight
  // leg is tucked in; or its end (the first jeans have nothing under them).
  int _trousersTo(PSheet leg) {
    final hem = marks['legHem'] ?? leg.rows - 1;
    if (hem < leg.rows) return hem;
    return legLayers.values.fold(leg.rows - 1, (a, l) => math.min(a, l.from));
  }

  /// The trousers as a piece, each corner's place in the picture the
  /// template's.
  RPart trousersPart(
    FacetSpec spec, {
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    final (at, nor) = place(spec, shape: shape, tweaks: tweaks);
    final part = RPart('wear_${wear.bottom.id}', RPage.panel, slot: 'bottom');
    for (final p in _panels()) {
      final first = <int>[
        for (final (n, x, y) in p.at)
          part.add(
            at[n],
            nor[n],
            x / LowPanels.width,
            y / LowPanels.height,
            corners[n].weight,
          ),
      ];
      for (final t in p.tris) {
        part.idx.add(first[t]);
      }
    }
    return part;
  }

  // The picture's places are the figure's as modelled: the same however
  // its sliders stand.
  List<({List<(int, double, double)> at, List<int> tris})> _panels() {
    V3 pos(int n) => corners[n].at;
    double gap(int a, int b) {
      final p = pos(a), q = pos(b);
      final x = p.$1 - q.$1, y = p.$2 - q.$2, z = p.$3 - q.$3;
      return math.sqrt(x * x + y * y + z * z);
    }

    final trunk = sheets.firstWhere((s) => s.name == 'trunk');
    final cut = wear.bottom.cut as LowBottomCut;
    final belt = f.hipsY - 0.004 + cut.rise;
    final last = trunk.rows - 1, from = trousersFrom;
    final fork = pos(trunk.at(last, trunk.cols ~/ 2 ~/ 2)).$2;
    final floor = 0.012 * f.height;
    final leg = sheets.firstWhere((s) => s.name == 'leg');
    final shape = cut.shape;
    final hem = shape == null || shape.hem != LowHem.cropped
        ? null
        : (leg.rowP[_trousersTo(leg)], _shortsHem(shape.end));
    double down(double y) {
      const a = LowPanels.beltY, b = LowPanels.forkY;
      const k = LowPanels.kneeY, c = LowPanels.floorY;
      double to(double y0, double y1, double v0, double v1) =>
          v0 + (v1 - v0) * (y0 - y) / (y0 - y1);
      if (y >= fork) return to(belt, fork, a, b).clamp(a, c);
      // (Shorts: their hem at one place on both bodies.)
      if (hem case (final at, final v)) {
        return (at > f.kneeY - 0.02
                ? to(fork, at, b, v)
                : y >= f.kneeY
                ? to(fork, f.kneeY, b, k)
                : to(f.kneeY, at, k, v))
            .clamp(a, c);
      }
      return (y >= f.kneeY ? to(fork, f.kneeY, b, k) : to(f.kneeY, floor, k, c))
          .clamp(a, c);
    }

    double mean(PSheet s, int i) {
      var y = 0.0;
      for (var j = 0; j < s.cols; j++) {
        y += pos(s.at(i, j)).$2;
      }
      return y / s.cols;
    }

    final out = <({List<(int, double, double)> at, List<int> tris})>[];
    // (Each corner of the trunk's last row: its place, for the leg that
    // starts there.)
    final joins = <(bool, int), (double, double)>{};
    void grid(
      PSheet s,
      List<int> rows,
      List<int> cols,
      (double, double) Function(int i, int j) place,
    ) {
      final tris = triangles(s, [for (final c in corners) c.at]);
      final at = <(int, double, double)>[], to = <int, int>{};
      for (final i in rows) {
        for (final j in cols) {
          final (x, y) = place(i, j);
          to[i * s.cols + j] = at.length;
          at.add((s.at(i, j), x, y));
        }
      }
      out.add((
        at: at,
        tris: [
          for (var t = 0; t < tris.length; t += 3)
            if ([0, 1, 2].every((k) => to.containsKey(tris[t + k])))
              for (var k = 0; k < 3; k++) to[tris[t + k]]!,
        ],
      ));
    }

    final half = trunk.cols ~/ 2; // (squares round a half)
    for (final back in const [false, true]) {
      final mid = back ? LowPanels.backX : LowPanels.frontX;
      final c0 = back ? half : 0, centre = c0 + half ~/ 2;
      grid(
        trunk,
        [for (var i = from; i <= last; i++) i],
        [for (var j = c0; j <= c0 + half; j++) j],
        (i, j) {
          // How far round from the middle, of the way to the side.
          double round(int to) {
            var d = 0.0;
            for (var k = centre; k != to; k += to > centre ? 1 : -1) {
              d += gap(trunk.at(i, k), trunk.at(i, k + (to > centre ? 1 : -1)));
            }
            return d;
          }

          final end = j >= centre ? c0 + half : c0;
          final t = j == centre ? 0.0 : round(j) / round(end);
          // (The belt and the seams under it are level; the last row dips
          // to the fork.)
          final y = down(i == last ? pos(trunk.at(i, j)).$2 : mean(trunk, i));
          final x = mid + (j >= centre ? 1 : -1) * t * LowPanels.side(y);
          if (i == last) joins[(back, trunk.at(i, j))] = (x, y);
          return (x, y);
        },
      );
    }
    for (final leg in sheets.where((s) => s.name == 'leg')) {
      final hem = _trousersTo(leg);
      final h = leg.cols ~/ 2;
      final x6 = pos(leg.at(2, h)).$1;
      var low = 0.0;
      final downs = [
        for (var i = 0; i <= hem; i++)
          low = i == 0 ? 0 : math.max(low + 1, down(mean(leg, i))),
      ];
      for (final back in const [false, true]) {
        final mid = back ? LowPanels.backX : LowPanels.frontX;
        final sign = (x6 > 0) != back ? 1.0 : -1.0;
        final inner = back ? leg.cols - 1 : 0;
        grid(
          leg,
          [for (var i = 0; i <= hem; i++) i],
          [for (var j = back ? h : 0; j <= (back ? leg.cols - 1 : h); j++) j],
          (i, j) {
            if (i == 0) {
              // (Between the legs: just under the fork.)
              return joins[(back, leg.at(0, j))] ??
                  (mid + sign * 2, LowPanels.forkY + 8);
            }
            final step = back ? -1 : 1;
            double round(int to) {
              var d = 0.0;
              for (var k = inner; k != to; k += step) {
                d += gap(leg.at(i, k), leg.at(i, k + step));
              }
              return d;
            }

            final all = round(h);
            var t = round(j) / all;
            // (Near the fork the cloth between the legs is drawn in, so
            // that what is in front runs straight down from the trunk; it
            // widens again down the thigh.)
            final near = switch (i) {
              1 => 0.75,
              2 => 0.4,
              3 => 0.12,
              _ => 0.0,
            };
            if (near > 0) {
              final e = round(inner + step * 2) / all;
              final thin = t <= e
                  ? t / e * 0.06
                  : 0.06 + 0.94 * (t - e) / (1 - e);
              t += (thin - t) * near;
            }
            final y = downs[i];
            final a = LowPanels.inside(y), b = LowPanels.side(y);
            return (mid + sign * (a + (b - a) * t), y);
          },
        );
      }
    }
    return out;
  }
}

/// A garment's picture as a file carries it: painted cloth in the
/// garment's colour, with the figure's own painted light on it.
class LowPanelPicture {
  LowPanelPicture(this.size, this.rgba);
  final int size;

  /// [size] by [size], RGBA, opaque.
  final Uint8List rgba;

  static final _made = <String, LowPanelPicture>{};
  static final _skirts = <String, LowSkirtPicture>{};

  /// [packed] (`LowPanels.pack`) on [model]'s trousers. What is painted
  /// grey takes [color], the picture's middle grey becoming it (null:
  /// left as painted); what is painted white or in a colour stays so.
  static LowPanelPicture of(
    Ps2Model model,
    String packed, {
    int size = 1024,
    int? color,
  }) {
    final key =
        '${model.sex.name} ${model.wear.key} $size $color ${packed.length} '
        '${packed.hashCode}';
    if (_made.length > 6) _made.clear();
    return _made[key] ??= _make(model, packed, size, color);
  }

  /// [packed] (`LowSkirtStrip.pack`) on [skirt], laid out as its own
  /// paint is (`LowSkirtBody.outside`, the lining under it), [size] wide.
  static LowSkirtPicture skirt(
    LowSkirtBody skirt,
    String packed, {
    int size = 1024,
    int? color,
  }) {
    final key =
        'skirt ${skirt.deep} ${skirt.hidden} ${skirt.cut.tiers.length} $size '
        '$color ${packed.length} ${packed.hashCode}';
    if (_skirts.length > 6) _skirts.clear();
    return _skirts[key] ??= _skirt(skirt, packed, size, color);
  }

  static LowSkirtPicture _skirt(
    LowSkirtBody skirt,
    String packed,
    int size,
    int? color,
  ) {
    const outside = LowSkirtBody.outside, lining = LowSkirtBody.lining;
    final k = size / LowSkirtBody.pictureW;
    final h = (LowSkirtBody.pictureH * k).round();
    final rows = (outside.height * k).round();
    final src = img.copyResize(
      img.decodeJpg(base64Decode(packed))!,
      width: size,
      height: rows,
      interpolation: img.Interpolation.average,
    );
    final dye = LowDye(src, color, (_) => true);
    final out = Uint8List(size * h * 4);
    // (What is up under a top's hem is not built: the picture starts lower.
    // Tiers keep to their lines.)
    final from = skirt.cut.tiers.isEmpty
        ? skirt.hidden / (skirt.deep + skirt.hidden)
        : 0.0;
    for (var y = 0; y < h; y++) {
      final inner = y >= rows;
      final box = inner ? lining : outside;
      final v =
          (((y + 0.5) / k - box.top - box.pad) / (box.height - 2 * box.pad))
              .clamp(0.0, 1.0);
      final sy = ((from + (1 - from) * v) * rows).floor().clamp(0, rows - 1);
      for (var x = 0; x < size; x++) {
        final u = (((x + 0.5) / k - 2) / (LowSkirtBody.pictureW - 4)).clamp(
          0.0,
          1.0,
        );
        final a = (u - 0.5) * 2 * math.pi;
        var l = 0.86 + 0.13 * math.cos(a).abs() - 0.09 * math.sin(a).abs();
        // (Its inside: in its own shade, darker up in it.)
        if (inner) l *= 0.38 + 0.2 * v;
        final sx = (u * size).floor().clamp(0, size - 1);
        dye.put(out, y * size + x, sx, sy, l);
      }
    }
    return LowSkirtPicture(size, h, out);
  }

  static LowPanelPicture _make(
    Ps2Model model,
    String packed,
    int size,
    int? color,
  ) {
    final src = img.copyResize(
      img.decodeJpg(base64Decode(packed))!,
      width: size,
      height: size,
      interpolation: img.Interpolation.average,
    );
    final light = _light(model, size);
    final dye = LowDye(src, color, (i) => light[i] > 0);
    final out = Uint8List(size * size * 4);
    for (var y = 0; y < size; y++) {
      for (final (from, to) in [(0, size ~/ 2), (size ~/ 2, size)]) {
        var near = -1;
        for (var x = from; x < to; x++) {
          if (light[y * size + x] > 0) {
            near = x;
            break;
          }
        }
        for (var x = from; x < to; x++) {
          var l = light[y * size + x];
          if (l > 0) {
            near = x;
          } else {
            l = near < 0 ? 0.8 : light[y * size + near];
          }
          dye.put(out, y * size + x, x, y, l);
        }
      }
    }
    return LowPanelPicture(size, out);
  }

  // The light on each texel (0: no cloth there).
  static Float32List _light(Ps2Model m, int size) {
    final (_, nor) = m.place(realisticBase(m.sex));
    final out = Float32List(size * size);
    // (In the shade of a top that hangs over them.)
    final under = <int>{};
    if (m.overHips) {
      final t = m.sheets.firstWhere((s) => s.name == 'trunk');
      for (var j = 0; j < t.cols; j++) {
        under.add(t.at(m.trousersFrom, j));
      }
    }
    for (final p in m._panels()) {
      double lit(int n) {
        final v = nor[n];
        final l = (0.79 + 0.14 * v.$2 + 0.12 * v.$3.abs() - 0.08 * v.$1.abs())
            .clamp(0.5, 1.06);
        return under.contains(n) ? l * 0.62 : l;
      }

      final x = [for (final a in p.at) a.$2 / LowPanels.width * size];
      final y = [for (final a in p.at) a.$3 / LowPanels.height * size];
      final l = [for (final a in p.at) lit(a.$1)];
      lowRaster(x, y, p.tris, size, (i, a, b, c, wa, wb, wc) {
        out[i] = wa * l[a] + wb * l[b] + wc * l[c];
      });
    }
    return out;
  }
}

/// Every dot of a picture [size] by [size] the triangles [tris] cover (their
/// corners at [x], [y]), with its triangle's corners and their shares in it.
void lowRaster(
  List<double> x,
  List<double> y,
  List<int> tris,
  int size,
  void Function(int i, int a, int b, int c, double wa, double wb, double wc)
  put,
) {
  for (var t = 0; t < tris.length; t += 3) {
    final a = tris[t], b = tris[t + 1], c = tris[t + 2];
    final area = (x[b] - x[a]) * (y[c] - y[a]) - (x[c] - x[a]) * (y[b] - y[a]);
    if (area.abs() < 1e-6) continue;
    final x0 = [x[a], x[b], x[c]].reduce(math.min).floor() - 1;
    final x1 = [x[a], x[b], x[c]].reduce(math.max).ceil() + 1;
    final y0 = [y[a], y[b], y[c]].reduce(math.min).floor() - 1;
    final y1 = [y[a], y[b], y[c]].reduce(math.max).ceil() + 1;
    for (var py = math.max(0, y0); py < math.min(size, y1); py++) {
      for (var px = math.max(0, x0); px < math.min(size, x1); px++) {
        final dx = px + 0.5, dy = py + 0.5;
        final u =
            ((x[b] - dx) * (y[c] - dy) - (x[c] - dx) * (y[b] - dy)) / area;
        final v =
            ((x[c] - dx) * (y[a] - dy) - (x[a] - dx) * (y[c] - dy)) / area;
        final w = 1 - u - v;
        const e = -0.002;
        if (u < e || v < e || w < e) continue;
        put(py * size + px, a, b, c, u, v, w);
      }
    }
  }
}

/// How a painted picture takes a garment's colour: what is grey takes it,
/// the picture's middle grey becoming it (no colour: left as painted); what
/// is painted white or in a colour stays so.
class LowDye {
  LowDye(this.src, this.color, bool Function(int i) cloth) {
    if (color == null) return;
    final count = List.filled(256, 0);
    var all = 0;
    for (final c in src) {
      if (!cloth(c.y * src.width + c.x) || _chroma(c) > 24) continue;
      count[c.g.toInt()]++;
      all++;
    }
    var sum = 0;
    for (var v = 0; v < 256 && all > 0; v++) {
      sum += count[v];
      if (sum * 2 >= all) {
        _mid = math.max(v, 24);
        break;
      }
    }
    _clean = _white(src);
  }
  final img.Image src;
  final int? color;
  var _mid = 170;
  late final Uint8List _clean;

  /// Writes the picture's dot [x], [y] in the light [l] to [out]'s [i]th.
  void put(Uint8List out, int i, int x, int y, double l) {
    final c = src.getPixel(x, y), color = this.color;
    final grey = color == null || _clean[y * src.width + x] == 1
        ? 0.0
        : 1 - rSmooth(16, 44, _chroma(c));
    double ch(num v, int shift) {
      if (color == null) return v * l;
      final tint = v / _mid * ((color >> shift) & 255);
      return (v + (tint - v) * grey) * l;
    }

    out[i * 4] = ch(c.r, 16).round().clamp(0, 255);
    out[i * 4 + 1] = ch(c.g, 8).round().clamp(0, 255);
    out[i * 4 + 2] = ch(c.b, 0).round().clamp(0, 255);
    out[i * 4 + 3] = 255;
  }

  // What is painted white (a stripe) stays white, its folds too: the light
  // dots near a clean white one. Worn grey cloth has no clean white.
  static Uint8List _white(img.Image p) {
    final wide = p.width, high = p.height;
    final near = Uint8List(wide * high), out = Uint8List(wide * high);
    final r = math.max(1, wide ~/ 128);
    for (final c in p) {
      if (c.g < 245 || _chroma(c) > 12) continue;
      // (Not the glint on a zip or a button: white all round.)
      if ([(-3, 0), (3, 0), (0, -3), (0, 3)].any((d) {
        final x = c.x + d.$1, y = c.y + d.$2;
        return x < 0 ||
            y < 0 ||
            x >= wide ||
            y >= high ||
            p.getPixel(x, y).g < 215;
      })) {
        continue;
      }
      for (var y = math.max<int>(0, c.y - r); y < high && y <= c.y + r; y++) {
        near.fillRange(
          y * wide + math.max<int>(0, c.x - r),
          y * wide + math.min<int>(wide - 1, c.x + r) + 1,
          1,
        );
      }
    }
    for (final c in p) {
      final i = c.y * wide + c.x;
      if (near[i] == 1 && c.g > 200) out[i] = 1;
    }
    return out;
  }

  static double _chroma(img.Pixel c) =>
      (math.max(c.r, math.max(c.g, c.b)) - math.min(c.r, math.min(c.g, c.b))) +
      0.0;
}

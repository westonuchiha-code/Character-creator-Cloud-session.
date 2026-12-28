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
import 'low_parts.dart';
import 'ps2_reach.dart';
import 'ps2_shape.dart';

/// The template's own numbers and how a picture is fitted to it.
abstract final class LowPanels {
  /// The size of a template (and of a picture kept in a design).
  static const width = 1536, height = 1024;

  /// The middle of the front and of the back.
  static const frontX = 384.0, backX = 1152.0;

  /// The belt's top edge, the fork, the knee and the floor, down it.
  static const beltY = 40.0, forkY = 200.0, kneeY = 515.0, floorY = 984.0;

  // (Down the picture, how far from the middle the side seam and the
  // inside seam are.)
  static const _edges = [
    (40.0, 197.0, 0.0),
    (90.0, 215.0, 0.0),
    (150.0, 237.0, 0.0),
    (200.0, 251.0, 0.0),
    (240.0, 260.0, 5.0),
    (310.0, 271.0, 17.0),
    (380.0, 279.0, 40.0),
    (515.0, 285.0, 85.0),
    (750.0, 305.0, 90.0),
    (984.0, 325.0, 75.0),
  ];

  static double _edge(double y, bool side) {
    final e = _edges;
    if (y <= e.first.$1) return side ? e.first.$2 : e.first.$3;
    for (var i = 1; i < e.length; i++) {
      if (y > e[i].$1) continue;
      final t = (y - e[i - 1].$1) / (e[i].$1 - e[i - 1].$1);
      final a = side ? e[i - 1].$2 : e[i - 1].$3;
      final b = side ? e[i].$2 : e[i].$3;
      return a + (b - a) * t;
    }
    return side ? e.last.$2 : e.last.$3;
  }

  /// How far from a panel's middle its side seam is, [y] down it.
  static double side(double y) => _edge(y, true);

  /// How far its inside seam is (0 above the fork).
  static double inside(double y) => _edge(y, false);

  /// Where the hem of shorts ending [end] up the leg (`LowLegs.end`) is
  /// down the picture: cut-offs 370, to the knee 520, long 650, capris 745.
  static double shortsHem(double end) => rTab(const [
    0.27, 745, 0.37, 650, 0.5, 520, 0.655, 370, //
  ], end);

  /// Whether [part] can wear a picture on the trousers' template.
  static bool takes(LowPart? part) =>
      part != null &&
      part.slot == PartSlot.bottom &&
      part.cut is LowBottomCut &&
      (part.cut as LowBottomCut).skirt == null;

  /// A picture file's bytes ([file]: PNG, JPEG...) as a design keeps it:
  /// found on its plain background, laid on the template's own outline
  /// and packed; null when it is no picture. Slow: off the UI thread.
  static String? pack(Uint8List file) {
    img.Image? p;
    try {
      p = img.decodeImage(file);
    } catch (_) {
      return null;
    }
    if (p == null || p.width < 16 || p.height < 16) return null;
    return base64Encode(img.encodeJpg(fit(p), quality: 92));
  }

  /// [from] laid on the template's outline, [width] by [height].
  static img.Image fit(img.Image from) {
    final src = img.Image.from(
      from.convert(numChannels: 4, format: img.Format.uint8),
    );
    final found = _Found.of(src);
    final out = img.Image(width: width, height: height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final back = x >= width ~/ 2;
        final mid = back ? backX : frontX;
        // (Off the cloth: what is on its nearest edge.)
        final ty = (y + 0.5).clamp(beltY, floorY);
        final dx = x + 0.5 - mid;
        final a = inside(ty), b = side(ty);
        final d = dx.abs().clamp(a, b), sign = dx < 0 ? -1.0 : 1.0;
        final (sx, sy) = found == null
            ? ((mid + sign * d) * src.width / width, ty * src.height / height)
            : found.at(back, sign, ty, b > a ? (d - a) / (b - a) : 0);
        final c = _sample(src, sx, sy);
        out.setPixelRgb(x, y, c.$1, c.$2, c.$3);
      }
    }
    return out;
  }

  /// The empty template as a PNG to paint on: plain grey cloth on a flat
  /// background, thin lines where the waistband, the fly and the knees go.
  static Uint8List template() {
    final p = img.Image(width: width, height: height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final back = x >= width ~/ 2;
        final dx = (x + 0.5 - (back ? backX : frontX)).abs();
        final a = inside(y + 0.5), b = side(y + 0.5);
        if (y < beltY || y >= floorY || dx > b || dx < a) {
          p.setPixelRgb(x, y, 255, 0, 255);
          continue;
        }
        final line =
            dx > b - 2 ||
            (a > 0 && dx < a + 2) ||
            y < beltY + 2 ||
            y >= floorY - 2 ||
            (y - _band).abs() < 1 ||
            (y - kneeY).abs() < 1 && x % 16 < 8 ||
            dx < 1 && y < forkY;
        final v = line ? 110 : 190;
        p.setPixelRgb(x, y, v, v, v);
      }
    }
    return img.encodePng(p);
  }

  // The waistband's lower edge.
  static const _band = 78.0;

  static (double, double, double) _sample(img.Image p, double x, double y) {
    final fx = (x - 0.5).clamp(0.0, p.width - 1.0);
    final fy = (y - 0.5).clamp(0.0, p.height - 1.0);
    final x0 = fx.floor(), y0 = fy.floor();
    final x1 = math.min(x0 + 1, p.width - 1);
    final y1 = math.min(y0 + 1, p.height - 1);
    final tx = fx - x0, ty = fy - y0;
    var r = 0.0, g = 0.0, b = 0.0;
    for (final (xx, yy, w) in [
      (x0, y0, (1 - tx) * (1 - ty)),
      (x1, y0, tx * (1 - ty)),
      (x0, y1, (1 - tx) * ty),
      (x1, y1, tx * ty),
    ]) {
      final c = p.getPixel(xx, yy);
      r += c.r * w;
      g += c.g * w;
      b += c.b * w;
    }
    return (r, g, b);
  }
}

// Where the cloth is in a picture: each panel's belt, fork and hem, and
// its edges in each row.
class _Found {
  _Found(this.panels);
  final List<_Panel> panels;

  /// Null when the picture has no plain background to find it on (then it
  /// is taken to be on the template already).
  static _Found? of(img.Image p) {
    final w = p.width, h = p.height;
    final corners = [
      for (final (x, y) in [
        (1, 1),
        (w - 2, 1),
        (1, h - 2),
        (w - 2, h - 2),
        (w ~/ 2, h - 2),
      ])
        p.getPixel(x, y),
    ];
    num off(img.Pixel a, img.Pixel b) => a.a < 40 && b.a < 40
        ? 0
        : (a.a - b.a).abs() +
              (a.r - b.r).abs() +
              (a.g - b.g).abs() +
              (a.b - b.b).abs();
    final ground = corners.first;
    if (corners.any((c) => off(c, ground) > 40)) return null;
    // The background: everything like it that is joined to the edge.
    final bare = Uint8List(w * h);
    final todo = <int>[];
    void look(int x, int y) {
      if (x < 0 || y < 0 || x >= w || y >= h) return;
      final i = y * w + x;
      if (bare[i] != 0 || off(p.getPixel(x, y), ground) > 60) return;
      bare[i] = 1;
      todo.add(i);
    }

    for (var x = 0; x < w; x++) {
      look(x, 0);
      look(x, h - 1);
    }
    for (var y = 0; y < h; y++) {
      look(0, y);
      look(w - 1, y);
    }
    while (todo.isNotEmpty) {
      final i = todo.removeLast(), x = i % w, y = i ~/ w;
      look(x - 1, y);
      look(x + 1, y);
      look(x, y - 1);
      look(x, y + 1);
    }
    final a = _Panel.of(bare, w, h, 0, w ~/ 2);
    final b = _Panel.of(bare, w, h, w ~/ 2, w);
    if (a == null || b == null) return null;
    _bleed(p, bare, a.inset.ceil());
    return _Found([a, b]);
  }

  // Cloth over the ground and [r] dots in from its edge, where the two are
  // mixed: each dot there is as the nearest clean one in its row.
  static void _bleed(img.Image p, Uint8List bare, int r) {
    final w = p.width, h = p.height;
    final off = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (bare[y * w + x] == 0) continue;
        for (var yy = math.max(0, y - r); yy <= math.min(h - 1, y + r); yy++) {
          final to = math.min(w - 1, x + r);
          off.fillRange(yy * w + math.max(0, x - r), yy * w + to + 1, 1);
        }
      }
    }
    for (var y = 0; y < h; y++) {
      final clean = [
        for (var x = 0; x < w; x++)
          if (off[y * w + x] == 0) x,
      ];
      if (clean.isEmpty) continue;
      var k = 0;
      for (var x = 0; x < w; x++) {
        while (k + 1 < clean.length &&
            (clean[k + 1] - x).abs() <= (clean[k] - x).abs()) {
          k++;
        }
        if (off[y * w + x] == 0) continue;
        final c = p.getPixel(clean[k], y);
        p.setPixelRgba(x, y, c.r, c.g, c.b, 255);
      }
    }
  }

  (double, double) at(bool back, double sign, double y, double t) =>
      panels[back ? 1 : 0].at(sign, y, t);
}

class _Panel {
  _Panel(this.top, this.fork, this.bottom, this.rows, this.inset);
  final double top, fork, bottom;

  // Where its hem is on the template: trousers' floor, or the hem of the
  // shorts it is most like by how long its legs are.
  late final double hem = () {
    const a = LowPanels.beltY, b = LowPanels.forkY;
    final long = (bottom - fork) / (fork - top);
    double off(double y) => math.log(long * (b - a) / (y - b)).abs();
    return const [
      370.0,
      520.0,
      650.0,
      745.0,
      LowPanels.floorY,
    ].reduce((x, y) => off(y) < off(x) ? y : x);
  }();

  // Each row's edges: the left side seam, the left leg's inside, the
  // right leg's inside, the right side seam.
  final List<(double, double, double, double)?> rows;
  final double inset;

  static _Panel? of(Uint8List bare, int w, int h, int from, int to) {
    List<(int, int)> runs(int y) {
      final out = <(int, int)>[];
      var start = -1;
      for (var x = from; x <= to; x++) {
        final cloth = x < to && bare[y * w + x] == 0;
        if (cloth && start < 0) start = x;
        if (!cloth && start >= 0) {
          if (x - start > (to - from) * 0.04) out.add((start, x));
          start = -1;
        }
      }
      return out;
    }

    final all = [for (var y = 0; y < h; y++) runs(y)];
    final top = all.indexWhere((r) => r.isNotEmpty);
    final bottom = all.lastIndexWhere((r) => r.isNotEmpty);
    if (top < 0 || bottom - top < h * 0.2) return null;
    // The fork: from where on down there are two legs.
    var fork = bottom + 1;
    while (fork > top && all[fork - 1].length != 1) {
      fork--;
    }
    if (fork < top + (bottom - top) * 0.08 ||
        fork > top + (bottom - top) * 0.7) {
      return null;
    }
    final mid = (all[fork].first.$2 + all[fork].last.$1) / 2;
    final inset = math.max(2.0, w / 512);
    return _Panel(top + 0.0, fork + 0.0, bottom + 1.0, [
      for (var y = 0; y < h; y++)
        if (all[y].isEmpty)
          null
        else if (y < fork)
          (all[y].first.$1 + 0.0, mid, mid, all[y].last.$2 + 0.0)
        else
          (
            all[y].first.$1 + 0.0,
            all[y].first.$2 + 0.0,
            all[y].last.$1 + 0.0,
            all[y].last.$2 + 0.0,
          ),
    ], inset);
  }

  (double, double) at(double sign, double y, double t) {
    const a = LowPanels.beltY, b = LowPanels.forkY;
    final c = hem;
    final sy =
        (y <= b
                ? top + (fork - top) * (y - a) / (b - a)
                : fork + (bottom - fork) * (y - b) / (c - b))
            .clamp(top + inset, bottom - inset - 1);
    var i = sy.floor().clamp(0, rows.length - 1);
    while (rows[i] == null) {
      i += i < rows.length ~/ 2 ? 1 : -1;
    }
    final r = rows[i]!;
    final legs = sy >= fork;
    final inner = sign < 0
        ? r.$2 - (legs ? inset : 0)
        : r.$3 + (legs ? inset : 0);
    final outer = sign < 0 ? r.$1 + inset : r.$4 - inset;
    return (inner + (outer - inner) * t, sy);
  }
}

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
        : (leg.rowP[_trousersTo(leg)], LowPanels.shortsHem(shape.end));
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
    // The middle grey of the cloth.
    var mid = 170;
    if (color != null) {
      final count = List.filled(256, 0);
      var all = 0;
      for (var i = 0; i < light.length; i++) {
        if (light[i] == 0) continue;
        final c = src.getPixel(i % size, i ~/ size);
        if (_chroma(c) > 24) continue;
        count[c.g.toInt()]++;
        all++;
      }
      var sum = 0;
      for (var v = 0; v < 256 && all > 0; v++) {
        sum += count[v];
        if (sum * 2 >= all) {
          mid = math.max(v, 24);
          break;
        }
      }
    }
    final white = color == null ? null : _white(src, size);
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
          final c = src.getPixel(x, y);
          final grey = color == null || white![y * size + x] == 1
              ? 0.0
              : 1 - rSmooth(16, 44, _chroma(c));
          double ch(num v, int shift) {
            if (color == null) return v * l;
            final tint = v / mid * ((color >> shift) & 255);
            return (v + (tint - v) * grey) * l;
          }

          final i = (y * size + x) * 4;
          out[i] = ch(c.r, 16).round().clamp(0, 255);
          out[i + 1] = ch(c.g, 8).round().clamp(0, 255);
          out[i + 2] = ch(c.b, 0).round().clamp(0, 255);
          out[i + 3] = 255;
        }
      }
    }
    return LowPanelPicture(size, out);
  }

  // What is painted white (a stripe) stays white, its folds too: the light
  // dots near a clean white one. Worn grey cloth has no clean white.
  static Uint8List _white(img.Image p, int size) {
    final near = Uint8List(size * size), out = Uint8List(size * size);
    final r = math.max(1, size ~/ 128);
    for (final c in p) {
      if (c.g < 245 || _chroma(c) > 12) continue;
      // (Not the glint on a zip or a button: white all round.)
      if ([(-3, 0), (3, 0), (0, -3), (0, 3)].any((d) {
        final x = c.x + d.$1, y = c.y + d.$2;
        return x < 0 ||
            y < 0 ||
            x >= size ||
            y >= size ||
            p.getPixel(x, y).g < 215;
      })) {
        continue;
      }
      for (var y = math.max<int>(0, c.y - r); y < size && y <= c.y + r; y++) {
        near.fillRange(
          y * size + math.max<int>(0, c.x - r),
          y * size + math.min<int>(size - 1, c.x + r) + 1,
          1,
        );
      }
    }
    for (final c in p) {
      final i = c.y * size + c.x;
      if (near[i] == 1 && c.g > 200) out[i] = 1;
    }
    return out;
  }

  static double _chroma(img.Pixel c) =>
      (math.max(c.r, math.max(c.g, c.b)) - math.min(c.r, math.min(c.g, c.b))) +
      0.0;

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
      for (var t = 0; t < p.tris.length; t += 3) {
        final a = p.tris[t], b = p.tris[t + 1], c = p.tris[t + 2];
        final area =
            (x[b] - x[a]) * (y[c] - y[a]) - (x[c] - x[a]) * (y[b] - y[a]);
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
            out[py * size + px] = u * l[a] + v * l[b] + w * l[c];
          }
        }
      }
    }
    return out;
  }
}

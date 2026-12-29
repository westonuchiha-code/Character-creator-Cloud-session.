// Shoes and boots in a picture painted outside the creator, on a flat
// template of their own ([LowShoeStrip]): the shoe seen from its outer side on
// the left half (its toe to the left), from its inner side on the right half,
// each side opened up to the line along its top; a boot's leg stands on it.
// The shoes then are a piece of their own, as a top is
// (`low_top_panels.dart`); where the picture has none of it, the foot and
// what is on it shows.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../design.dart' show BodyTweaks;
import '../parts.dart' show PartSlot;
import '../spec.dart';
import 'body_figure.dart';
import 'body_shape.dart';
import 'low_panels.dart';
import 'low_parts.dart';
import 'low_top_panels.dart';
import 'ps2_paint.dart';
import 'ps2_reach.dart';
import 'ps2_shape.dart';

/// Whether [part] can wear a picture on the shoes' template.
bool lowShoeTakesPicture(LowPart? part) =>
    part != null &&
    part.slot == PartSlot.shoes &&
    part.cut is LowShoeCut &&
    part.own.isNotEmpty;

/// The shoes [Ps2Model] wears as a piece of their own on the template.
extension LowShoePiece on Ps2Model {
  /// Whether a square of [s] is the shoes', seen from outside.
  bool isShoe(PSheet s, int i, int j) => switch (s.name) {
    'shoe' || 'heel' => true,
    'leg' => i >= _shaft(s).$1 && i < _shaft(s).$2,
    _ => false,
  };

  // The leg's rows that are the boot's.
  (int, int) _shaft(PSheet leg) => switch (legLayers['boot']) {
    null => (leg.rows, leg.rows),
    final k => (k.from, legLayers['over']?.from ?? leg.rows - 1),
  };

  /// The shoes as a piece, laid on [strip]'s picture.
  RPart shoePart(
    FacetSpec spec,
    LowShoeStrip strip, {
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    final part = RPart('wear_${wear.shoes.id}', RPage.shoe, slot: 'shoes');
    layFlat(part, shoePanels(strip), spec, shape, tweaks);
    return part;
  }

  /// Their corners on the template: each shoe's two sides, a boot's leg's,
  /// and the heel under it.
  List<LowFlat> shoePanels(LowShoeStrip strip) {
    V3 pos(int n) => corners[n].at;
    double gap(int a, int b) {
      final p = pos(a), q = pos(b);
      final x = p.$1 - q.$1, y = p.$2 - q.$2, z = p.$3 - q.$3;
      return math.sqrt(x * x + y * y + z * z);
    }

    final all = [for (final c in corners) c.at];
    final out = <LowFlat>[];
    void grid(
      PSheet s,
      int from,
      int to,
      List<int> cols,
      (double, double) Function(int i, int j) place,
    ) {
      final tris = triangles(s, all);
      final at = <LowSpot>[], n = <int, int>{};
      final r = s.rect;
      for (var i = from; i <= to; i++) {
        for (final j in cols) {
          final (x, y) = place(i, j);
          n[i * s.cols + j] = at.length;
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
            if ([0, 1, 2].every((k) => n.containsKey(tris[t + k])))
              for (var k = 0; k < 3; k++) n[tris[t + k]]!,
        ],
        right: s.twin,
      ));
    }

    for (final s in sheets) {
      if (s.name == 'shoe') {
        final z0 = s.rowP.first, z1 = s.rowP.last;
        final wall = s.cols == 10;
        // How far up a side a column is: at the ground, over the sole, and
        // so on to the line along the top.
        double up(int n) => (wall
            ? const [0.0, 1.0, 1.4, 1.75, 2.0]
            : const [-0.3, 0.0, 1.12, 1.72, 2.0])[n];
        for (final inner in const [false, true]) {
          grid(
            s,
            0,
            s.rows - 1,
            inner
                ? [for (var j = 4; j <= 8; j++) j]
                : [for (var j = 0; j <= 4; j++) j],
            (i, j) => strip.shoe(
              (s.rowP[i] - z0) / (z1 - z0),
              up(j <= 4 ? j : 8 - j),
              inner: inner,
            ),
          );
        }
        // (Under it: the flat strip between its two sides.)
        if (wall) {
          grid(s, 0, s.rows - 1, const [8, 9], (i, j) {
            final t = (s.rowP[i] - z0) / (z1 - z0);
            final (x, y) = strip.shoe(t, 0, inner: true);
            return (x, y + (j == 9 ? 14 * strip.scale : 0));
          });
        }
      } else if (s.name == 'heel') {
        grid(s, 0, s.rows - 1, [for (var j = 0; j < s.cols; j++) j], (i, j) {
          final (x, y) = strip.shoe(0.12, 0, inner: false);
          return (
            x + (j - 2) * 22 * strip.scale,
            y + (24 + 46 * i) * strip.scale,
          );
        });
      } else if (s.name == 'leg') {
        final (from, to) = _shaft(s);
        if (from >= to) continue;
        final high = s.rowP[from];
        // The column in front and the one behind, and the way round.
        final mid = [for (var j = 0; j < s.cols - 1; j++) j];
        final front = mid.reduce(
          (a, b) => pos(s.at(from, a)).$3 > pos(s.at(from, b)).$3 ? a : b,
        );
        final back = mid.reduce(
          (a, b) => pos(s.at(from, a)).$3 < pos(s.at(from, b)).$3 ? a : b,
        );
        final sign = s.twin ? -1.0 : 1.0;
        final half = front > back
            ? [for (var j = back; j <= front; j++) j]
            : [for (var j = front; j <= back; j++) j];
        final rest = [
          for (final j in mid)
            if (!half.contains(j) || j == half.first || j == half.last) j,
        ];
        final n = s.cols - 1;
        for (final some in [half, rest]) {
          // (The way round past the picture's own seam: its last column is
          // its first.)
          final wraps = identical(some, rest);
          final cols = wraps
              ? [
                  for (var j = half.last; j <= n; j++) j,
                  for (var j = 0; j <= half.first; j++) j,
                ]
              : some;
          final side = cols[cols.length ~/ 2];
          final middle = pos(s.at(from, front)).$1;
          final inner = (pos(s.at(from, side)).$1 - middle) * sign < 0;
          final starts = cols.first % n == front % n;
          grid(s, from, to, cols, (i, j) {
            final k = cols.indexOf(j);
            var d = 0.0, round = 0.0;
            for (var q = 1; q < cols.length; q++) {
              final g = gap(s.at(i, cols[q - 1]), s.at(i, cols[q]));
              round += g;
              if (q <= k) d += g;
            }
            final f = d / round; // (From the first column on.)
            return strip.leg(
              s.rowP[i] / high,
              starts ? 1 - f : f,
              inner: inner,
            );
          });
        }
      }
    }
    return out;
  }
}

/// A shoe's picture as a design keeps it, read: which of the two templates
/// it is on, and how high its leg comes.
class LowShoeStrip {
  LowShoeStrip._(this.picture, this.scale, this.top);

  /// The template itself, a shoe's or (with [tall]) a boot's ([top]: where
  /// its leg begins).
  LowShoeStrip.plain({bool tall = false, double? top})
    : this._(
        img.Image(width: 1, height: 1),
        tall ? _tall : 1,
        top ?? (tall ? 60 : 420),
      );

  final img.Image picture;

  /// How big the shoe is on it (1: the shoes' template; the boots' is
  /// smaller, for the leg to fit).
  final double scale;

  /// How far down it a boot's leg begins.
  final double top;

  static const _tall = 0.66;

  /// Where the ground is.
  double get ground => scale == 1 ? 800 : 920;

  // How far it is over a shoe, along it from the heel, from the sole's top
  // to the line along its own top.
  static const _ridge = [
    0.0, 18.0, 0.025, 86.0, 0.12, 146.0, 0.3, 178.0, 0.4, 190.0, //
    0.5, 180.0, 0.6, 162.0, 0.71, 146.0, 0.87, 108.0, 0.96, 60.0, 1.0, 14.0,
  ];
  static const _sole = 50.0, _long = 690.0;

  /// A shoe's place [t] along it from the heel, [up] its side: 0 at the
  /// ground, 1 at the sole's top, 2 on the line along its top.
  (double, double) shoe(double t, double up, {required bool inner}) {
    // (Its line along the top a hair inside the edge.)
    final y = up <= 1 ? up * _sole : _sole + (up - 1) * (rTab(_ridge, t) - 5);
    return (_x(t, inner), ground - y * scale);
  }

  double _x(double t, bool inner) {
    final d = (t - 0.5) * _long * scale;
    return inner ? LowPanels.backX + d : LowPanels.frontX - d;
  }

  /// A boot's leg's: how high ([h], of its own height; the ankle is near
  /// 0.2) and how far round from behind ([f], 1 in front).
  (double, double) leg(double h, double f, {required bool inner}) {
    final low = ground;
    return (_x(0.03 + 0.44 * f, inner), low - (low - top) * h);
  }

  /// A picture file's bytes ([file]) as a design keeps it; null when it is
  /// no picture. Slow: off the UI thread.
  static String? pack(Uint8List file, {int quality = 92}) =>
      LowTopStrip.pack(file, quality: quality);

  static final _read = <String, LowShoeStrip>{};

  /// [packed] read.
  static LowShoeStrip of(String packed) {
    final key = '${packed.length} ${packed.hashCode}';
    if (_read.length > 4) _read.clear();
    return _read[key] ??= _of(img.decodeJpg(base64Decode(packed))!);
  }

  static LowShoeStrip _of(img.Image p) {
    // (How high there is any of it: a boot's leg, or a low shoe.)
    double? high;
    for (var y = 0; y < p.height && high == null; y++) {
      var n = 0;
      for (var x = 0; x < p.width; x += 4) {
        if (LowTopStrip.isCloth(p.getPixel(x, y))) n++;
      }
      if (n > 40) high = y + 0.0;
    }
    // (The boots' ground is lower down.)
    var low = 0;
    for (var x = 240; x < p.width - 240; x += 4) {
      if ((x - p.width / 2).abs() < 140) continue;
      if (LowTopStrip.isCloth(p.getPixel(x, 860))) low++;
    }
    final tall = low > 40;
    final at = high ?? 500;
    final bare = tall ? 760.0 : 560.0;
    return LowShoeStrip._(
      p,
      tall ? _tall : 1,
      at < bare ? at : (tall ? 60 : 420),
    );
  }

  /// Which of a picture [size] by [size] is shoe, and its colours.
  (img.Image, Float32List) cloth(int size) => lowCloth(picture, size, (x, y) {
    final inner = x > LowPanels.width / 2;
    final t =
        0.5 +
        (inner ? x - LowPanels.backX : LowPanels.frontX - x) / _long / scale;
    if (y > ground - 14 * scale && y < ground + 4) return true;
    final up = (ground - y) / scale;
    return t < 0.03 || t > 0.97 || (up - _sole - rTab(_ridge, t)).abs() < 14;
  });

  /// The empty template as a PNG to paint on: a shoe's, or a boot's.
  static Uint8List template({bool tall = false}) {
    final s = LowShoeStrip.plain(tall: tall);
    final p = img.Image(width: LowPanels.width, height: LowPanels.height);
    for (final c in p) {
      final inner = c.x >= LowPanels.width ~/ 2;
      final x = c.x + 0.5, y = c.y + 0.5;
      final t =
          0.5 +
          (inner ? x - LowPanels.backX : LowPanels.frontX - x) /
              _long /
              s.scale;
      final up = (s.ground - y) / s.scale;
      final top = t < 0 || t > 1 ? 0.0 : _sole + rTab(_ridge, t);
      final shoe = up > 0 && up < top;
      final leg = tall && t > 0.03 && t < 0.47 && y > s.top && up > _sole;
      if (!shoe && !leg) {
        c.setRgb(255, 0, 255);
        continue;
      }
      final line = shoe && ((up - _sole).abs() < 1.5 || up > top - 3);
      final v = line ? 110 : (up < _sole ? 150 : 190);
      c.setRgb(v, v, v);
    }
    return img.encodePng(p);
  }
}

/// [strip] on [model]'s shoes, in [color], over the figure's own [paint].
LowPanelPicture lowShoePicture(
  Ps2Model model,
  LowShoeStrip strip,
  Ps2Picture paint, {
  int size = 512,
  int? color,
}) {
  final (src, on) = strip.cloth(size);
  return lowFlatPicture(
    model,
    model.shoePanels(strip),
    src,
    on,
    paint,
    size: size,
    color: color,
  );
}

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../layer.dart' show torsoOutlineAt;
import '../mesh.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'bags.dart' show torsoSurface;

const _white = 0xFFFFFFFF, _black = 0xFF101014;

/// Short capes (the back slot, on the gear page): a mantle round the neck
/// and shoulders, closed with a round clasp, and a cape from it down the
/// back to the hips. It keeps inside the arms, so they swing free.
///
/// The picture ([Tex.bags], 32 by 12) lies on its side: down the cape is
/// along it, and its middle to its edge is across it (the other half is
/// the mirror image). The last 4 are the lining and the clasp.
const _down = 28.0;

void _build(FacetBuilder b, FacetSpec s) {
  final u = s.neckY - s.hipsY;
  const wt = Wt(FJ.chest);
  (double, double) at(double across, double down) =>
      Tex.bags.at(down * _down / 32, across);
  TorsoRing ringAt(double y) {
    final a = torsoOutlineAt(s.torso, y) ?? s.torso.last;
    final o = s.outer.isEmpty ? null : torsoOutlineAt(s.outer, y);
    if (o == null) return a;
    return TorsoRing(
      y,
      math.max(a.w, o.w),
      math.max(a.front, o.front),
      math.max(a.back, o.back),
      square: a.square,
    );
  }

  // The mantle: from the neck out over the shoulders, on the clothes.
  final yTop = math.min(s.torso.last.y, s.neckY + 0.06 * u);
  final yLow = s.shoulderY + 0.02 * u;
  const n = 12, rows = 3;
  final mantle = <List<int>>[];
  for (var j = 0; j <= rows; j++) {
    final t = j / rows, y = yTop + (yLow - yTop) * t;
    final r = ringAt(y);
    final pad = (0.022 + 0.012 * t) * u;
    mantle.add([
      for (var k = 0; k < n; k++)
        () {
          final a = 2 * math.pi * k / n;
          // (Down to a point in front.)
          final dip = math.max(0.0, math.cos(a)) * t * 0.1 * u;
          final on = dip > 0 ? ringAt(y - dip) : r;
          final f = math.max(r.front, on.front), w = math.min(r.w, s.shoulderX);
          return b.vert(
            Vector3(
              math.sin(a) * (math.max(w, s.neckR * 1.5) + pad),
              y - dip,
              math.cos(a) * ((math.cos(a) > 0 ? f : r.back) + pad),
            ),
            wt,
          );
        }(),
    ]);
  }
  for (var j = 0; j < rows; j++) {
    for (var k = 0; k < n; k++) {
      final m = (k + 1) % n;
      double across(int k) => 1 - (k <= n ~/ 2 ? k : n - k) / (n / 2);
      final mid = 2 * math.pi * (k + 0.5) / n;
      b.sortBy = Vector3(math.sin(mid), 0.6, math.cos(mid)) * 0.02;
      b.polyFacing(
        [mantle[j][k], mantle[j][m], mantle[j + 1][m], mantle[j + 1][k]],
        [
          at(across(k), j / rows * 0.2),
          at(across(m), j / rows * 0.2),
          at(across(m), (j + 1) / rows * 0.2),
          at(across(k), (j + 1) / rows * 0.2),
        ],
        Vector3(0, yLow - 0.05 * u, 0),
      );
    }
  }

  // The cape: seven columns, folds between them, further off the back
  // the lower it is.
  final y1 = s.hipsY + 0.02 * u;
  final y0 = yLow + 0.03 * u;
  var armR = 0.0;
  for (final r in s.arm) {
    if (r.t > 0.05 && r.t < 1) armR = math.max(armR, r.rx - r.x);
  }
  final chest = ringAt(s.chestY).w;
  final w0 = math.max(s.shoulderX - armR * 0.5, chest * 0.7);
  const cols = 6, down = 6;
  final cape = <List<int>>[];
  for (var j = 0; j <= down; j++) {
    final t = j / down, y = y0 + (y1 - y0) * t;
    final hw = w0 + (chest * 1.02 - w0) * t;
    final step = (y0 - y1) / down / 2;
    var out = 0.0;
    for (final dy in [-step, 0.0, step]) {
      out = math.max(out, -torsoSurface(s, 0, y + dy, false));
      if (s.outer.isNotEmpty && y + dy >= s.outer.first.y) {
        out = math.max(out, -torsoSurface(s, 0, y + dy, false, rings: s.outer));
      }
    }
    out += (0.035 + 0.12 * t) * u;
    cape.add([
      for (var k = 0; k <= cols; k++)
        () {
          final x = (k / cols * 2 - 1);
          final fold = (k.isOdd ? 1.0 : 0.0) * 0.045 * t * u;
          final hem = j == down && k.isOdd ? 0.03 * u : 0.0;
          return b.vert(
            Vector3(x * hw, y - hem, -(out + fold - x * x * 0.05 * u)),
            wt,
          );
        }(),
    ]);
  }
  for (var j = 0; j < down; j++) {
    for (var k = 0; k < cols; k++) {
      double across(int k) => (k / cols * 2 - 1).abs();
      final v0 = 0.2 + 0.8 * j / down, v1 = 0.2 + 0.8 * (j + 1) / down;
      b.sortBy = Vector3(0, 0, -0.03);
      b.polyFacing(
        [cape[j][k], cape[j][k + 1], cape[j + 1][k + 1], cape[j + 1][k]],
        [
          at(across(k), v0),
          at(across(k + 1), v0),
          at(across(k + 1), v1),
          at(across(k), v1),
        ],
        Vector3(0, (y0 + y1) / 2, 0),
      );
    }
  }

  // The clasp, on the mantle's point.
  final p = b.pos(mantle[rows][0]) + Vector3(0, 0.045 * u, 0.02 * u);
  final r = 0.05 * u;
  b.sortBy = Vector3(0, 0, 0.05);
  b.polyFacing(
    [
      for (var i = 0; i < 8; i++)
        b.vert(
          p +
              Vector3(
                math.cos(math.pi * (i + 0.5) / 4) * r,
                math.sin(math.pi * (i + 0.5) / 4) * r,
                0,
              ),
          wt,
        ),
    ],
    [
      for (var i = 0; i < 8; i++)
        (
          Tex.bags.x + 30 + math.cos(math.pi * (i + 0.5) / 4) * 1.6,
          Tex.bags.y + 2 + math.sin(math.pi * (i + 0.5) / 4) * 1.6,
        ),
    ],
    p - Vector3(0, 0, 1),
  );
  b.sortBy = null;
}

/// Paints a cape: [pattern] says whether the texel ([across] 0 the middle
/// .. 12 the edge, [down] 0..28) is in the second colour.
PartPaint _paint(
  (int, int, int) own,
  bool Function(double across, double down) pattern,
) => (p, s) {
  final c = s.palette;
  final a = c.gearColor(ColorChannel.bag, own.$1);
  final d = c.gearColor(ColorChannel.bag2, own.$2);
  final m = c.gearColor(ColorChannel.bagMetal, own.$3);
  p.region(Tex.bags);
  p.plotEach(0, 0, p.w, p.h, (x, y) {
    if (x >= _down) {
      return y < 4
          ? mixColor(m, _white, x + y < 31 ? 0.5 : 0.05)
          : mixColor(d, _black, 0.4);
    }
    // The mantle: bound at the neck and its edge.
    if (x < 5.6) {
      if (x < 1 || x > 4.5) return mixColor(d, _black, x > 5 ? 0.25 : 0);
      return mixColor(a, _white, 0.1);
    }
    if (x > _down - 2) return mixColor(d, _black, x > _down - 1 ? 0.25 : 0);
    final base = pattern(y, x) ? d : a;
    // Folds down it, darker under the mantle.
    var k = math.cos(y / 12 * math.pi * 3) * 0.16 * (x / _down);
    if (x < 8) k -= 0.28 * (8 - x) / 2.4;
    return k < 0 ? mixColor(base, _black, -k) : mixColor(base, _white, k);
  });
};

/// One big five-pointed star in the middle of the back, small ones about
/// it. (Across is half the cape's real width a texel: the star is drawn
/// as wide as it is tall on the back, not on the page.)
bool _bigStar(double x, double y) {
  bool star(double cx, double cy, double r) {
    final dx = x - cx, dy = cy - y;
    final a = math.atan2(dx, dy), d = math.sqrt(dx * dx + dy * dy);
    final k = ((a / (2 * math.pi) * 5) % 1 - 0.5).abs() * 2;
    return d < r * (0.4 + 0.6 * k * k);
  }

  return star(0, 15.5, 6.8) ||
      (x - 9).abs() + (y - 10.5).abs() < 1.7 ||
      (x - 8.4).abs() + (y - 21.4).abs() < 1.7;
}

/// Patches sewn on: squares by turns.
bool _patches(double x, double y) => ((x ~/ 4) + (y ~/ 4.4)).isEven;

/// A round flask, bubbling.
bool _flask(double x, double y) {
  final dx = x * 0.86, dy = y - 18.5, r = math.sqrt(dx * dx + dy * dy);
  // (The glass, the potion in it, the neck and its lip, bubbles.)
  if (r < 5.8) {
    if (r > 4.5) return x > 1.4 || y > 18;
    return y > 17.8 && r < 3.7;
  }
  if (y > 11.2 && y < 14.2 && x > 1.2 && x < 2.5) return true;
  if (y > 9.8 && y <= 11.2 && x < 3.4) return true;
  return (x - 8.4).abs() + (y - 10.5).abs() < 1.5;
}

AccessoryPart _cape(
  String id,
  String label,
  bool Function(double across, double down) pattern,
  List<(String, int, int, int)> ways,
) => AccessoryPart(
  id: id,
  slot: PartSlot.back,
  label: label,
  gear: true,
  build: _build,
  paint: _paint((ways.first.$2, ways.first.$3, ways.first.$4), pattern),
  channels: const [ColorChannel.bag, ColorChannel.bag2, ColorChannel.bagMetal],
  triangles: 150,
  colorways: [
    for (final (name, a, d, m) in ways)
      Colorway(name, {
        ColorChannel.bag: a,
        ColorChannel.bag2: d,
        ColorChannel.bagMetal: m,
      }),
  ],
);

/// Short capes: the back slot.
final List<AccessoryPart> capeParts = [
  _cape('cape_short_star', 'Short cape, big star', _bigStar, const [
    ('Grape, lemon star', 0xFF5A2E9A, 0xFFFBE25A, 0xFFE0B040),
    ('Tangerine, cobalt star', 0xFFF27A2A, 0xFF2440B8, 0xFFDDE4EC),
    ('Teal, pink star', 0xFF12807E, 0xFFFF9AC4, 0xFFE0B040),
    ('Ink, lime star', 0xFF262640, 0xFFB4EC48, 0xFFDDE4EC),
  ]),
  _cape('cape_short_flask', 'Short cape, potion flask', _flask, const [
    ('Cobalt, cream flask', 0xFF2842BE, 0xFFF8EECC, 0xFFE0B040),
    ('Cherry, aqua flask', 0xFFB8243C, 0xFF7AECE4, 0xFFDDE4EC),
    ('Moss, peach flask', 0xFF4E7038, 0xFFFFBC94, 0xFFE08A50),
    ('Lilac, plum flask', 0xFFB49AEC, 0xFF4A2070, 0xFFDDE4EC),
  ]),
  _cape('cape_short_patchwork', 'Short cape, patchwork', _patches, const [
    ('Rust and sky', 0xFFC0562C, 0xFF8ACCEE, 0xFFE0B040),
    ('Pink and forest', 0xFFFF86B4, 0xFF24684A, 0xFFE0B040),
    ('Lemon and violet', 0xFFF6DC5A, 0xFF6A3CB4, 0xFFDDE4EC),
    ('Aqua and oxblood', 0xFF6CDCD4, 0xFF7A2434, 0xFFE08A50),
  ]),
];

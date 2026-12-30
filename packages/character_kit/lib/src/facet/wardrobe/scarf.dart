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

/// Long knitted scarves (the neck slot): a fat roll round the neck, over
/// any collar, one end down the chest and one over the shoulder and down
/// the back (so it shows from behind too), fringed. They lie on whatever the torso wears, and go with it.
///
/// The picture ([Tex.neckwear]): the ends' knit at the left ([_endU] of
/// it, once from the roll to the fringe), the roll's at the right.
const _endU = 0.58;

void _build(FacetBuilder b, FacetSpec s) {
  final u = s.neckY - s.hipsY;
  int v(Vector3 p) => b.vert(p, torsoWeight(s, p.y));

  // The roll: round the collar at its widest near the neck, never up
  // over the chin.
  final top = s.torso.last;
  final gap = s.chinY - s.neckY;
  final yMid = math.min(top.y - 0.012 * u, s.neckY + gap * 0.35);
  final tall = 0.085 * u;
  final o = torsoOutlineAt(s.torso, yMid) ?? top;
  final w = math.max(o.w, s.neckR * 1.5);
  final f = math.max(o.front, s.neckR * 1.5);
  // (Behind, an open jacket is what it goes over, collar and all.)
  final shell = s.outer.isEmpty ? null : torsoOutlineAt(s.outer, yMid);
  final bk = [
    o.back,
    s.neckR * 1.45,
    if (shell != null) shell.back + o.z - shell.z,
  ].reduce(math.max);
  double behind(double x, double y) {
    final z = torsoSurface(s, x, y, false);
    if (s.outer.isEmpty || y < s.outer.first.y || y > s.outer.last.y) return z;
    return math.min(z, torsoSurface(s, x, y, false, rings: s.outer));
  }

  List<int> ring(double y, double k, double out) => [
    for (final p in ringPoints(
      Vector3(0, y, o.z),
      8,
      w * k + out * u,
      f * k + out * u,
      bk * k + out * u,
      square: 0,
    ))
      () {
        // (Lower in front, where it hangs; on the clothes there, however
        // round the belly.)
        final q = p - Vector3(0, math.max(0, p.z) * 0.22, 0);
        if (q.z > f * 0.4) {
          final on = torsoSurface(s, q.x, q.y, true) + 0.014 * u;
          q.z = math.max(q.z, on);
        }
        return v(q);
      }(),
  ];
  final rings = [
    ring(yMid - tall, 1, 0.03),
    ring(yMid - tall * 0.45, 1.02, 0.085),
    ring(yMid + tall * 0.25, 1, 0.075),
    ring(yMid + tall * 0.6, 0.94, 0.008),
  ];
  const vs = [0.98, 0.66, 0.3, 0.02];
  final centre = Vector3(0, yMid, o.z);
  for (var i = 0; i + 1 < rings.length; i++) {
    for (var k = 0; k < 8; k++) {
      final j = (k + 1) % 8;
      // (The knit goes round it four times.)
      final u0 = _endU + 0.02 + (k.isEven ? 0.0 : 1.0) * (0.96 - _endU);
      final u1 = _endU + 0.02 + (k.isEven ? 1.0 : 0.0) * (0.96 - _endU);
      b.polyFacing(
        [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]],
        [
          Tex.neckwear.at(u0, vs[i]),
          Tex.neckwear.at(u1, vs[i]),
          Tex.neckwear.at(u1, vs[i + 1]),
          Tex.neckwear.at(u0, vs[i + 1]),
        ],
        centre,
      );
    }
  }

  // The ends: out from under the roll, each a strip on the clothes.
  final chest = (torsoOutlineAt(s.torso, s.chestY) ?? top).w;
  void end(double x0, double x1, double y1, double off, {bool front = true}) {
    final sign = front ? 1.0 : -1.0;
    final y0 = front ? yMid - tall * 0.7 - f * 0.2 : yMid - tall * 0.5;
    const rows = 7;
    final half = chest * 0.27;
    final l = <int>[], r = <int>[];
    double zAt(double x, double y) {
      final step = (y0 - y1) / (rows - 1) / 2;
      return [
        for (final dy in [-step, 0.0, step])
          front ? torsoSurface(s, x, y + dy, true) : -behind(x, y + dy),
      ].reduce(math.max);
    }

    for (var i = 0; i < rows; i++) {
      final t = i / (rows - 1);
      final y = y0 + (y1 - y0) * t, x = x0 + (x1 - x0) * t;
      final hw = half * (0.82 + 0.18 * t);
      final lift = (off + 0.02 * (1 - t) * (1 - t)) * u;
      final zl = zAt(x - hw, y), zr = zAt(x + hw, y);
      // (Straight across from edge to edge: out by as much as the clothes
      // bulge between them.)
      var bulge = 0.0;
      for (var k = 1; k < 8; k++) {
        final q = k / 8;
        final z = zAt(x - hw + 2 * hw * q, y);
        bulge = math.max(bulge, z - (zl + (zr - zl) * q));
      }
      l.add(v(Vector3(x - hw, y, sign * (zl + bulge + lift))));
      r.add(v(Vector3(x + hw, y, sign * (zr + bulge + lift))));
    }
    const v1 = 0.84;
    // Each piece sorts at the height of the middle of the clothes' own
    // panel under it: those are as tall as from the chest to the hem, and
    // when the body leans what lies low on one would lose to it.
    // (A top's tail, hanging below the hips, is a piece of its own that
    // is drawn a little ahead: ahead of that too. It is cut at the hips.)
    final bands = s.outer.isEmpty ? tailBands(s.torso, s) : const <int>[];
    final cuts = [for (final r in s.torso) r.y, if (bands.isNotEmpty) s.hipsY]
      ..sort();
    final tailTop = bands.isEmpty ? -1.0 : s.torso[bands.last + 1].y;
    Vector3 over(double y) {
      var mid = y;
      for (var i = 0; i + 1 < cuts.length; i++) {
        if (y >= cuts[i] && y < cuts[i + 1]) mid = (cuts[i] + cuts[i + 1]) / 2;
      }
      return Vector3(0, mid - y, sign * (y < tailTop ? 0.055 : 0.03));
    }

    for (var i = 0; i + 1 < rows; i++) {
      final a = i / (rows - 1) * v1, c = (i + 1) / (rows - 1) * v1;
      b.sortBy = over((b.pos(l[i]).y + b.pos(l[i + 1]).y) / 2);
      b.polyFacing(
        [l[i], r[i], r[i + 1], l[i + 1]],
        [
          Tex.neckwear.at(0.02, a),
          Tex.neckwear.at(_endU - 0.02, a),
          Tex.neckwear.at(_endU - 0.02, c),
          Tex.neckwear.at(0.02, c),
        ],
        Vector3(0, y0, 0),
      );
    }
    // The fringe: four tassels.
    final pl = b.pos(l.last), pr = b.pos(r.last);
    b.sortBy = over(pl.y - 0.02 * u);
    for (var i = 0; i < 4; i++) {
      final a = pl + (pr - pl) * (i / 4), c = pl + (pr - pl) * ((i + 1) / 4);
      final m = (a + c) * 0.5 - Vector3(0, 0.07 * u, 0);
      // (Its tip on the clothes too, a round belly's.)
      m.z =
          sign *
          math.max(
            m.z * sign,
            (front ? torsoSurface(s, m.x, m.y, true) : -behind(m.x, m.y)) +
                off * u,
          );
      final tu = 0.03 + (_endU - 0.08) * i / 4;
      b.polyFacing(
        [v(a), v(c), v(m)],
        [
          Tex.neckwear.at(tu, 0.88),
          Tex.neckwear.at(tu + 0.1, 0.88),
          Tex.neckwear.at(tu + 0.05, 0.97),
        ],
        Vector3(0, y0, 0),
      );
    }
    b.sortBy = null;
  }

  final len = yMid - s.hipsY;
  end(chest * 0.16, chest * 0.26, s.hipsY + len * 0.16, 0.02);
  end(-chest * 0.2, -chest * 0.3, s.hipsY + len * 0.2, 0.02, front: false);
}

/// Paints a scarf: [pattern] says whether a stitch ([x], [y]) is in the
/// second colour (ends 14 stitches wide).
PartPaint _paint(bool Function(int x, int y) pattern, (int, int) own) =>
    (p, s) {
      final c = s.palette;
      final a = c.gearColor(ColorChannel.necklace, own.$1);
      final d = c.gearColor(ColorChannel.pendant, own.$2);
      p.region(Tex.neckwear);
      final w = p.w.toInt(), h = p.h.toInt();
      final e = (w * _endU).round();
      p.texels(0, 0, p.w, p.h, (x, y) {
        final end = x < e;
        // The fringe is all the second colour.
        final fringe = end && y >= (h * 0.86).floor();
        final base = fringe || pattern(end ? x : x + 1, y) ? d : a;
        // Knit: every other row a shade down, the edges rolled under.
        var k = y.isOdd ? -0.1 : 0.04;
        if (end && (x == 0 || x == e - 1)) k -= 0.22;
        if (!end) k += 0.14 - 0.36 * y / h;
        if (end && y < 3) k -= 0.3 - y * 0.1;
        return k < 0 ? mixColor(base, _black, -k) : mixColor(base, _white, k);
      });
    };

/// Fat stars, one above the other, a plain gap between.
bool _starsAt(int x, int y) {
  final cy = (y % 10 - 4).abs(), cx = (x % 14 - 6).abs();
  return cx + cy <= 2 || (cx == 0 && cy <= 4) || (cy == 0 && cx <= 4);
}

bool _checksAt(int x, int y) => ((x ~/ 5) + (y ~/ 4)).isEven;

bool _zigzagAt(int x, int y) => (y + (x % 7 - 3).abs()) % 7 < 3;

AccessoryPart _scarf(
  String id,
  String label,
  bool Function(int x, int y) pattern,
  List<(String, int, int)> ways,
) => AccessoryPart(
  id: id,
  slot: PartSlot.neck,
  label: label,
  build: _build,
  paint: _paint(pattern, (ways.first.$2, ways.first.$3)),
  channels: const [ColorChannel.necklace, ColorChannel.pendant],
  triangles: 80,
  colorways: [
    for (final (name, a, d) in ways)
      Colorway(name, {ColorChannel.necklace: a, ColorChannel.pendant: d}),
  ],
);

final List<AccessoryPart> scarfParts = [
  _scarf('neck_scarf_stars', 'Long scarf, stars', _starsAt, const [
    ('Cobalt, lemon stars', 0xFF2A4AD0, 0xFFF8E45A),
    ('Tangerine, plum stars', 0xFFFF8A2A, 0xFF5A1E6E),
    ('Mint, cherry stars', 0xFF8FE8C4, 0xFFD02A4A),
    ('Ink, aqua stars', 0xFF20202E, 0xFF5AE0E8),
  ]),
  _scarf('neck_scarf_checks', 'Long scarf, checks', _checksAt, const [
    ('Pink and black', 0xFFFF6FB0, 0xFF1C1C24),
    ('Lime and violet', 0xFFB0E03A, 0xFF5A34B0),
    ('Cream and teal', 0xFFF4EAD0, 0xFF1A8A8A),
    ('Orange and sky', 0xFFFF7A2A, 0xFF8AD4F4),
  ]),
  _scarf('neck_scarf_zigzag', 'Long scarf, zigzags', _zigzagAt, const [
    ('Teal, peach zigzags', 0xFF157A80, 0xFFFFB48A),
    ('Lilac, moss zigzags', 0xFFC0A0F0, 0xFF3F6A3A),
    ('Mustard, cobalt zigzags', 0xFFE0A828, 0xFF2440B8),
    ('Rust, mint zigzags', 0xFFB84A2A, 0xFFA0F0D0),
  ]),
];

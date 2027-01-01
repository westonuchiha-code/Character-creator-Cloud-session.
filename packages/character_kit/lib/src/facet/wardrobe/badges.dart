import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../accessories.dart' show chestSurface;
import '../body.dart';
import '../layer.dart' show torsoOutlineAt;
import '../mesh.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'bags.dart' show torsoSurface;

const _white = 0xFFFFFFFF, _black = 0xFF101014;

/// Badges on the chest (the neck slot), pinned to whatever is outermost
/// there. Our own signs: stars, moons, a potion; nobody's crest.
///
/// The picture ([Tex.neckwear]): four tiles of 12 by 12, three faces and
/// one of ribbon (its left) and rim (its right).
const _faces = [
  TexRect(104, 104, 12, 12),
  TexRect(116, 104, 12, 12),
  TexRect(104, 116, 12, 12),
];
const _ribbon = TexRect(116, 116, 6, 12), _rim = TexRect(122, 116, 6, 12);

/// How far out the clothes are at ([x], [y]) of the chest: a jacket worn
/// open, where it covers it.
double _on(FacetSpec s, double x, double y) {
  final z = chestSurface(s, x, y);
  if (s.outer.isEmpty) return z;
  final o = torsoOutlineAt(s.outer, y);
  if (o == null) return z;
  // (Open in the middle.)
  if (x.abs() < o.w * 0.3) return z;
  return math.max(z, torsoSurface(s, x, y, true, rings: s.outer));
}

/// A round badge [r] across its half at ([x], [y]): a face standing
/// [proud] off the clothes, and its rim.
void _disc(
  FacetBuilder b,
  FacetSpec s,
  double x,
  double y,
  double r,
  TexRect face, {
  double proud = 0.12,
  int sides = 8,
}) {
  final u = s.neckY - s.hipsY;
  // (Level with the most of the chest it covers, so no edge sinks in.)
  var z = 0.0;
  for (final (dx, dy) in const [
    (0.0, 0.0),
    (1.0, 0.0),
    (-1.0, 0.0),
    (0.0, 1.0),
    (0.0, -1.0),
    (0.93, 0.93),
    (0.93, -0.93),
    (-0.93, 0.93),
    (-0.93, -0.93),
  ]) {
    z = math.max(z, _on(s, x + dx * r, y + dy * r));
  }
  final wt = torsoWeight(s, y);
  Vector3 p(int i, double k, double out) {
    final a = 2 * math.pi * (i + 0.5) / sides;
    return Vector3(x + math.cos(a) * r * k, y + math.sin(a) * r * k, z + out);
  }

  final top = [
    for (var i = 0; i < sides; i++) b.vert(p(i, 0.9, proud * r + 0.01 * u), wt),
  ];
  final foot = [for (var i = 0; i < sides; i++) b.vert(p(i, 1, 0), wt)];
  b.sortBy = Vector3(0, 0, 0.03);
  final back = Vector3(x, y, z - r);
  b.polyFacing(top, [
    for (var i = 0; i < sides; i++)
      face.at(
        0.5 - math.cos(2 * math.pi * (i + 0.5) / sides) * -0.5,
        0.5 - math.sin(2 * math.pi * (i + 0.5) / sides) * 0.5,
      ),
  ], back);
  for (var i = 0; i < sides; i++) {
    final j = (i + 1) % sides;
    b.polyFacing(
      [foot[i], foot[j], top[j], top[i]],
      [_rim.at(0, 0.9), _rim.at(1, 0.9), _rim.at(1, 0.1), _rim.at(0, 0.1)],
      back,
    );
  }
  b.sortBy = null;
}

/// A ribbon's tail from ([x0], [y0]) down to ([x1], [y1]), [half] wide
/// each side, notched at its end.
void _tail(
  FacetBuilder b,
  FacetSpec s,
  double x0,
  double y0,
  double x1,
  double y1,
  double half,
) {
  final u = s.neckY - s.hipsY;
  const rows = 4;
  final l = <int>[], r = <int>[];
  for (var i = 0; i < rows; i++) {
    final t = i / (rows - 1);
    final x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t;
    final step = (y0 - y1) / (rows - 1) / 2;
    double z(double x) => [
      for (final d in [-step, 0.0, step]) _on(s, x, y + d),
    ].reduce(math.max);
    final wt = torsoWeight(s, y);
    final zz = math.max(z(x - half), z(x + half)) + 0.02 * u;
    l.add(b.vert(Vector3(x - half, y, zz), wt));
    r.add(b.vert(Vector3(x + half, y, zz), wt));
  }
  b.sortBy = Vector3(0, 0, 0.028);
  final back = Vector3(0, y0, 0);
  for (var i = 0; i + 1 < rows; i++) {
    final v0 = i / (rows - 1), v1 = (i + 1) / (rows - 1);
    b.polyFacing(
      [l[i], r[i], r[i + 1], l[i + 1]],
      [
        _ribbon.at(0, v0),
        _ribbon.at(1, v0),
        _ribbon.at(1, v1),
        _ribbon.at(0, v1),
      ],
      back,
    );
  }
  // The end, cut to a point at each side.
  final pl = b.pos(l.last), pr = b.pos(r.last);
  final m = (pl + pr) * 0.5;
  final drop = Vector3(0, half * 1.1, 0);
  final wt = torsoWeight(s, y1);
  final mid = b.vert(m, wt);
  for (final (e, p) in [(l.last, pl), (r.last, pr)]) {
    b.polyFacing(
      [e, mid, b.vert(p - drop, wt)],
      [_ribbon.at(0, 0.9), _ribbon.at(1, 0.9), _ribbon.at(0, 1)],
      back,
    );
  }
  b.sortBy = null;
}

/// Where a badge goes: on the figure's left breast (+x), clear of the
/// middle and of the arm.
(double, double) _breast(FacetSpec s) => (
  (torsoOutlineAt(s.torso, s.chestY) ?? s.torso.last).w * 0.46,
  s.chestY + 0.25 * (s.shoulderY - s.chestY),
);

void _buildRosette(FacetBuilder b, FacetSpec s) {
  final u = s.neckY - s.hipsY;
  final (x, y) = _breast(s);
  final r = 0.15 * u;
  _tail(b, s, x - r * 0.3, y, x - r * 0.62, y - r * 2.6, r * 0.34);
  _tail(b, s, x + r * 0.3, y, x + r * 0.62, y - r * 2.3, r * 0.34);
  _disc(b, s, x, y, r, _faces[0], proud: 0.2, sides: 10);
}

void _buildPins(FacetBuilder b, FacetSpec s) {
  final u = s.neckY - s.hipsY;
  final (x, y) = _breast(s);
  _disc(b, s, x - 0.05 * u, y + 0.06 * u, 0.115 * u, _faces[0]);
  _disc(b, s, x + 0.1 * u, y - 0.09 * u, 0.092 * u, _faces[1]);
  _disc(b, s, x - 0.08 * u, y - 0.16 * u, 0.088 * u, _faces[2]);
}

void _buildSash(FacetBuilder b, FacetSpec s) {
  final u = s.neckY - s.hipsY;
  final (x, y) = _breast(s);
  // A big star on a short bar of ribbon.
  _tail(b, s, x, y + 0.09 * u, x, y - 0.06 * u, 0.075 * u);
  _disc(b, s, x, y - 0.13 * u, 0.135 * u, _faces[0], proud: 0.25, sides: 10);
}

bool _starAt(double x, double y, double r) {
  // Five points: how far out against the edge at that angle.
  final a = math.atan2(x, y), d = math.sqrt(x * x + y * y);
  final k = ((a / (2 * math.pi) * 5) % 1 - 0.5).abs() * 2;
  return d < r * (0.42 + 0.58 * k * k);
}

/// Paints the three faces ([face]: which, and where from its middle, -1
/// to 1, up), the ribbon and the rim.
PartPaint _paint(
  (int, int, int) own,
  int Function(int k, double x, double y, int a, int d, int m) face,
) => (p, s) {
  final c = s.palette;
  final a = c.gearColor(ColorChannel.pendant, own.$1);
  final d = c.gearColor(ColorChannel.necklace, own.$2);
  final m = c.metal;
  p.region(Tex.neckwear);
  p.plotEach(0, 0, 24, 24, (x, y) {
    final k = (x < 12 ? 0 : 1) + (y < 12 ? 0 : 2);
    if (k == 3) {
      if (x >= 18) {
        return mixColor(m, _black, 0.1 + 0.4 * (y - 12) / 12);
      }
      // The ribbon: a stripe down it, darker under the badge.
      final edge = x < 13.2 || x >= 16.8;
      return mixColor(edge ? a : d, _black, math.max(0, 0.4 - (y - 12) * 0.13));
    }
    final fx = (x - (k == 1 ? 18 : 6)) / 6, fy = -(y - (k == 2 ? 18 : 6)) / 6;
    final base = face(k, fx, fy, a, d, m);
    // A glint at the top left.
    return fx + 0.45 < 0.22 && fx > -0.7 && fy > 0.45 && fy < 0.62
        ? mixColor(base, _white, 0.6)
        : base;
  });
};

AccessoryPart _badge(
  String id,
  String label,
  void Function(FacetBuilder b, FacetSpec s) build,
  int Function(int k, double x, double y, int a, int d, int m) face,
  List<(String, int, int)> ways, {
  required int triangles,
}) => AccessoryPart(
  id: id,
  slot: PartSlot.neck,
  label: label,
  build: build,
  paint: _paint((ways.first.$2, ways.first.$3, 0), face),
  channels: const [ColorChannel.pendant, ColorChannel.necklace],
  triangles: triangles,
  colorways: [
    for (final (name, a, d) in ways)
      Colorway(name, {ColorChannel.pendant: a, ColorChannel.necklace: d}),
  ],
);

final List<AccessoryPart> badgeParts = [
  _badge(
    'neck_badge_rosette',
    'Rosette badge',
    _buildRosette,
    (k, x, y, a, d, m) {
      final r = math.sqrt(x * x + y * y);
      if (r < 0.62) return r < 0.3 ? a : mixColor(d, _white, 0.75);
      // Pleats round it.
      final pleat = ((math.atan2(x, y) / (2 * math.pi) * 14) % 1) < 0.5;
      return mixColor(r > 0.8 ? d : a, _black, pleat ? 0.25 : 0);
    },
    const [
      ('Cherry and lemon', 0xFFD02A4A, 0xFFF8D84A),
      ('Cobalt and aqua', 0xFF2A4AD0, 0xFF6AE8E0),
      ('Violet and lime', 0xFF6A3AC0, 0xFFB8EC4A),
      ('Orange and cream', 0xFFFF7A2A, 0xFFF4EAD0),
    ],
    triangles: 60,
  ),
  _badge(
    'neck_badge_pins',
    'Three pin badges',
    _buildPins,
    (k, x, y, a, d, m) => switch (k) {
      // A star; a crescent moon; a round flask.
      0 => _starAt(x, y, 0.78) ? d : a,
      1 =>
        x * x + y * y < 0.5 &&
                (x - 0.3) * (x - 0.3) + (y - 0.15) * (y - 0.15) > 0.34
            ? a
            : mixColor(d, _black, 0.15),
      _ =>
        (x * x + (y + 0.2) * (y + 0.2) < 0.26 ||
                (x.abs() < 0.16 && y > 0 && y < 0.7))
            ? (y < -0.1 ? a : _white)
            : 0xFF24243A,
    },
    const [
      ('Pink and lemon', 0xFFFF5AA8, 0xFFFBE65A),
      ('Teal and orange', 0xFF169A98, 0xFFFF9A3A),
      ('Violet and mint', 0xFF7A3AD8, 0xFF9AF4D4),
      ('Red and sky', 0xFFD8302E, 0xFF9ADCF8),
    ],
    triangles: 72,
  ),
  _badge(
    'neck_badge_star_medal',
    'Star medal on a ribbon',
    _buildSash,
    (k, x, y, a, d, m) {
      if (_starAt(x, y, 0.95)) {
        return mixColor(d, x > 0 ? _black : _white, x > 0 ? 0.18 : 0.35);
      }
      return a;
    },
    const [
      ('Cobalt, gold star', 0xFF2440B8, 0xFFF0C040),
      ('Magenta, silver star', 0xFFC8288A, 0xFFDDE4EC),
      ('Forest, copper star', 0xFF1F6A4A, 0xFFE08A50),
      ('Ink, aqua star', 0xFF22222E, 0xFF5AE8E8),
    ],
    triangles: 48,
  ),
];

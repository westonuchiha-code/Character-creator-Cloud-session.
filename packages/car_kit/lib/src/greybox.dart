/// A body's grey box: its true size and outline as plain shaded solids
/// (the lower body with its wheel arches, the glasshouse, the wheels), to
/// check size and proportion before its panels are modelled.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'bodies/body.dart';
import 'model.dart';

/// Grey-box colours (opaque ARGB).
const greyBody = 0xFFB4B4B8, greyGlass = 0xFF6E7C8E, greyTyre = 0xFF3A3A3F;
const greyHub = 0xFF8A8A90;

/// The longest a face runs before it is cut (long faces sort badly next
/// to small ones).
const _slab = 0.3;

/// The grey box of [b]: the body, the glasshouse and four wheels.
List<CarPiece> greyBox(CarBody b) {
  final pieces = <CarPiece>[
    CarPiece('body', _lower(b)),
    CarPiece('glass', _glasshouse(b)),
  ];
  for (final (axle, s, track) in [
    ('front', b.frontAxleS, b.trackF),
    ('rear', b.rearAxleS, b.trackR),
  ]) {
    for (final (side, sign) in [('left', -1.0), ('right', 1.0)]) {
      pieces.add(
        CarPiece(
          'wheel.$axle.$side',
          _wheel(b.wheelRadius, b.wheelWidth, sign),
          position: Vector3(b.x(s), b.wheelRadius, sign * track / 2),
          wheel: true,
        ),
      );
    }
  }
  return pieces;
}

/// Flat-shaded triangles with the light baked into vertex colours.
class _Flat {
  final _p = <double>[], _n = <double>[], _c = <int>[], _i = <int>[];
  static final _light = Vector3(0.35, 0.85, 0.4)..normalize();

  int _shade(int argb, Vector3 n) {
    final k = 0.5 + 0.5 * math.max(0.0, n.dot(_light));
    int ch(int s) => (((argb >> s) & 255) * k).round().clamp(0, 255);
    return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }

  void tri(Vector3 a, Vector3 b, Vector3 c, int color) {
    final n = (b - a).cross(c - a);
    if (n.length < 1e-9) return;
    n.normalize();
    final shade = _shade(color, n);
    for (final v in [a, b, c]) {
      _i.add(_p.length ~/ 3);
      _p.addAll([v.x, v.y, v.z]);
      _n.addAll([n.x, n.y, n.z]);
      _c.add(shade);
    }
  }

  /// A quad a b c d, counter-clockwise seen from [outward]'s side (it is
  /// turned round if not), cut into pieces no longer than [_slab].
  void quad(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d,
    int color,
    Vector3 outward,
  ) {
    final n = (b - a).cross(c - a) + (c - a).cross(d - a);
    if (n.dot(outward) < 0) {
      final t = b;
      b = d;
      d = t;
    }
    final nu = math.max(
      1,
      (math.max((b - a).length, (c - d).length) / _slab).ceil(),
    );
    final nv = math.max(
      1,
      (math.max((d - a).length, (c - b).length) / _slab).ceil(),
    );
    Vector3 at(int i, int j) {
      final u = i / nu, v = j / nv;
      final bottom = a + (b - a) * u, top = d + (c - d) * u;
      return bottom + (top - bottom) * v;
    }

    for (var j = 0; j < nv; j++) {
      for (var i = 0; i < nu; i++) {
        final p00 = at(i, j), p10 = at(i + 1, j);
        final p11 = at(i + 1, j + 1), p01 = at(i, j + 1);
        tri(p00, p10, p11, color);
        tri(p00, p11, p01, color);
      }
    }
  }

  Mesh build() => Mesh(
    positions: Float32List.fromList(_p),
    normals: Float32List.fromList(_n),
    uvs: Float32List(_p.length ~/ 3 * 2),
    indices: Uint32List.fromList(_i),
    colors: Uint32List.fromList(_c),
  );
}

/// [line] (s ascending, steps allowed) at [s], from the right of [s]
/// ([after]) or from its left.
double _at(List<SideAt> line, double s, {required bool after}) {
  for (var i = 0; i + 1 < line.length; i++) {
    final (s0, y0) = line[i];
    final (s1, y1) = line[i + 1];
    if (s1 - s0 < 1e-9) continue;
    final inside = after
        ? s >= s0 - 1e-9 && s < s1 - 1e-9
        : s > s0 + 1e-9 && s <= s1 + 1e-9;
    if (inside) return y0 + (y1 - y0) * ((s - s0) / (s1 - s0)).clamp(0.0, 1.0);
  }
  return after ? line.last.$2 : line.first.$2;
}

/// The lower body's bottom: the clearance, cut by the two arches.
List<SideAt> _bottom(CarBody b) {
  final r = b.archRadius, hub = b.wheelRadius, clr = b.clearance;
  final out = <SideAt>[(0, clr)];
  for (final a in [b.frontAxleS, b.rearAxleS]) {
    out
      ..add((a - r, clr))
      ..add((a - r, hub));
    const steps = 8;
    for (var k = 1; k < steps; k++) {
      final t = math.pi - math.pi * k / steps;
      out.add((a + r * math.cos(t), hub + r * math.sin(t)));
    }
    out
      ..add((a + r, hub))
      ..add((a + r, clr));
  }
  out.add((b.length, clr));
  return out;
}

/// Points along s: [marks] and enough between them that no gap is over
/// [_slab].
List<double> _stations(Iterable<double> marks) {
  final m = marks.toSet().toList()..sort();
  final out = <double>[];
  for (var i = 0; i < m.length; i++) {
    if (out.isNotEmpty && m[i] - out.last < 1e-6) continue;
    if (i > 0) {
      final n = ((m[i] - m[i - 1]) / _slab).ceil();
      for (var k = 1; k < n; k++) {
        out.add(m[i - 1] + (m[i] - m[i - 1]) * k / n);
      }
    }
    out.add(m[i]);
  }
  return out;
}

/// The outward normal of a side line's segment from [p] to [q] (s
/// ascending): of a top line ([top]) the side away from the body above,
/// of a bottom line below.
Vector3 _outward(CarBody b, SideAt p, SideAt q, {required bool top}) {
  final dx = b.x(q.$1) - b.x(p.$1), dy = q.$2 - p.$2;
  return (top ? Vector3(dy, -dx, 0) : Vector3(-dy, dx, 0))..normalize();
}

Mesh _lower(CarBody b) {
  final f = _Flat();
  final w2 = b.width / 2;
  final foot = b.cabinHalfWidth(0);
  final bottom = _bottom(b);
  final at = _stations([
    for (final p in b.lower) p.$1,
    for (final p in bottom) p.$1,
    for (final p in b.cabin) p.$1,
  ]);
  Vector3 v(double s, double y, double z) => Vector3(b.x(s), y, z);
  // Sides.
  for (var i = 0; i + 1 < at.length; i++) {
    final s0 = at[i], s1 = at[i + 1];
    final t0 = _at(b.lower, s0, after: true),
        t1 = _at(b.lower, s1, after: false);
    final b0 = _at(bottom, s0, after: true), b1 = _at(bottom, s1, after: false);
    for (final z in [w2, -w2]) {
      f.quad(
        v(s1, b1, z),
        v(s0, b0, z),
        v(s0, t0, z),
        v(s1, t1, z),
        greyBody,
        Vector3(0, 0, z),
      );
    }
  }
  // Top and bottom, in bands across.
  final bands = [-w2, -foot, 0.0, foot, w2];
  for (final (line, top) in [(b.lower, true), (bottom, false)]) {
    for (var i = 0; i + 1 < line.length; i++) {
      final p = line[i], q = line[i + 1];
      final out = _outward(b, p, q, top: top);
      final cuts = p.$1 == q.$1
          ? [p.$1, q.$1]
          : [
              for (final s in at)
                if (s >= p.$1 - 1e-9 && s <= q.$1 + 1e-9) s,
            ];
      for (var k = 0; k + 1 < cuts.length; k++) {
        final sa = cuts[k], sb = cuts[k + 1];
        final ya = p.$1 == q.$1 ? p.$2 : _at(line, sa, after: true);
        final yb = p.$1 == q.$1 ? q.$2 : _at(line, sb, after: false);
        for (var j = 0; j + 1 < bands.length; j++) {
          final za = bands[j], zb = bands[j + 1];
          f.quad(
            v(sa, ya, za),
            v(sa, ya, zb),
            v(sb, yb, zb),
            v(sb, yb, za),
            greyBody,
            out,
          );
        }
      }
    }
  }
  // Nose and tail.
  for (final (s, out) in [
    (0.0, Vector3(1, 0, 0)),
    (b.length, Vector3(-1, 0, 0)),
  ]) {
    final yb = _at(bottom, s, after: s == 0),
        yt = _at(b.lower, s, after: s == 0);
    for (var j = 0; j + 1 < bands.length; j++) {
      f.quad(
        v(s, yb, bands[j]),
        v(s, yb, bands[j + 1]),
        v(s, yt, bands[j + 1]),
        v(s, yt, bands[j]),
        greyBody,
        out,
      );
    }
  }
  return f.build();
}

Mesh _glasshouse(CarBody b) {
  final f = _Flat();
  final c = b.cabin;
  final s0 = c.first.$1, s1 = c.last.$1;
  final roof = c.map((p) => p.$2).reduce(math.max);
  // Its top line, the ends standing on the lower body.
  final top = [
    (s0, b.lowerTop(s0)),
    for (var i = 1; i + 1 < c.length; i++) c[i],
    (s1, _at(b.lower, s1, after: false)),
  ];
  double foot(double s) => _at(b.lower, s, after: true);
  double half(double s, double y) {
    final f0 = foot(s);
    return b.cabinHalfWidth(roof - f0 < 1e-6 ? 0 : (y - f0) / (roof - f0));
  }

  Vector3 v(double s, double y, double z) => Vector3(b.x(s), y, z);
  final at = _stations([
    for (final p in top) p.$1,
    for (final p in b.lower)
      if (p.$1 > s0 && p.$1 < s1) p.$1,
  ]);
  // Sides.
  for (var i = 0; i + 1 < at.length; i++) {
    final sa = at[i], sb = at[i + 1];
    final ta = _at(top, sa, after: true), tb = _at(top, sb, after: false);
    final fa = _at(b.lower, sa, after: true),
        fb = _at(b.lower, sb, after: false);
    for (final k in [1.0, -1.0]) {
      f.quad(
        v(sb, fb, k * half(sb, fb)),
        v(sa, fa, k * half(sa, fa)),
        v(sa, ta, k * half(sa, ta)),
        v(sb, tb, k * half(sb, tb)),
        greyGlass,
        Vector3(0, 0, k),
      );
    }
  }
  // Windscreen, roof and back glass.
  for (var i = 0; i + 1 < top.length; i++) {
    final p = top[i], q = top[i + 1];
    final out = _outward(b, p, q, top: true);
    final cuts = p.$1 == q.$1
        ? [p.$1, q.$1]
        : [
            for (final s in at)
              if (s >= p.$1 - 1e-9 && s <= q.$1 + 1e-9) s,
          ];
    for (var k = 0; k + 1 < cuts.length; k++) {
      final sa = cuts[k], sb = cuts[k + 1];
      final ya = p.$1 == q.$1 ? p.$2 : _at(top, sa, after: true);
      final yb = p.$1 == q.$1 ? q.$2 : _at(top, sb, after: false);
      final ha = half(sa, ya), hb = half(sb, yb);
      f.quad(
        v(sa, ya, -ha),
        v(sa, ya, 0),
        v(sb, yb, 0),
        v(sb, yb, -hb),
        greyGlass,
        out,
      );
      f.quad(
        v(sa, ya, 0),
        v(sa, ya, ha),
        v(sb, yb, hb),
        v(sb, yb, 0),
        greyGlass,
        out,
      );
    }
  }
  return f.build();
}

/// A wheel centred on its hub, its axle along Z; [sign]: which side's
/// face is the outer one (-1 left, 1 right).
Mesh _wheel(double r, double w, double sign) {
  final f = _Flat();
  const n = 10;
  final h = w / 2;
  Vector3 rim(int i, double z) {
    final a = 2 * math.pi * i / n - math.pi / 2;
    return Vector3(r * math.cos(a), r * math.sin(a), z);
  }

  for (var i = 0; i < n; i++) {
    final a = 2 * math.pi * (i + 0.5) / n - math.pi / 2;
    f.quad(
      rim(i, -h),
      rim(i + 1, -h),
      rim(i + 1, h),
      rim(i, h),
      greyTyre,
      Vector3(math.cos(a), math.sin(a), 0),
    );
    for (final z in [h, -h]) {
      final outer = z * sign > 0;
      f.tri(
        Vector3(0, 0, z),
        z > 0 ? rim(i, z) : rim(i + 1, z),
        z > 0 ? rim(i + 1, z) : rim(i, z),
        outer ? greyHub : greyTyre,
      );
    }
  }
  return f.build();
}

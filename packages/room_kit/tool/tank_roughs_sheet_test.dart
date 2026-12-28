// Four rough tanks, and with SET=dog four rough dogs with a gun on
// the back, for the owner to pick from (2026-12-26): quick shapes
// only, none in the catalogue. One numbered tile each, drawn by
// the GPU renderer.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/tank_roughs_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/tanks');
const _sky = 0xFFBCD4EC;

typedef _T = ({int light, int mid, int dark});
const _T _steel = (light: 0xFF8C8CA0, mid: 0xFF5C5C74, dark: 0xFF3C3850);
const _T _rubber = (light: 0xFF5C5464, mid: 0xFF3C3644, dark: 0xFF2A2434);

int _mix(int a, int b, double t) {
  int ch(int s) =>
      (((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * t).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

_T _tones(int c) =>
    (light: _mix(c, 0xFFFFF4D8, 0.3), mid: c, dark: _mix(c, 0xFF2C2040, 0.38));

class _K {
  _K(this.n);
  final NtKit n;

  /// A flat face through [p] (in order round it), facing away from
  /// [inside].
  void face(List<Vector3> p, Vector3 inside, int c, {String? tex}) {
    var mid = Vector3.zero();
    for (final v in p) {
      mid += v;
    }
    mid /= p.length.toDouble();
    final nn = (p[1] - p[0]).cross(p[2] - p[0]);
    final out = nn.dot(mid - inside) > 0;
    for (var i = 1; i + 1 < p.length; i++) {
      if (out) {
        n.tri(p[0], p[i], p[i + 1], c, tex: tex);
      } else {
        n.tri(p[0], p[i + 1], p[i], c, tex: tex);
      }
    }
  }

  /// A shape with the outline [zy] (z, y: convex, in order) run from
  /// [x0] to [x1]: faces looking up light, down dark, the rest mid.
  void prism(
    List<(double, double)> zy,
    double x0,
    double x1,
    _T t, {
    String? tex,
  }) {
    var cz = 0.0, cy = 0.0;
    for (final (z, y) in zy) {
      cz += z / zy.length;
      cy += y / zy.length;
    }
    final inside = Vector3((x0 + x1) / 2, cy, cz);
    for (var i = 0; i < zy.length; i++) {
      final (z0, y0) = zy[i];
      final (z1, y1) = zy[(i + 1) % zy.length];
      final a = Vector3(x0, y0, z0), b = Vector3(x1, y0, z0);
      final c = Vector3(x1, y1, z1), e = Vector3(x0, y1, z1);
      final nn = (b - a).cross(c - a)..normalize();
      final up =
          nn.dot(
                Vector3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2) - inside,
              ) >
              0
          ? nn.y
          : -nn.y;
      face(
        [a, b, c, e],
        inside,
        up > 0.5 ? t.light : (up < -0.3 ? t.dark : t.mid),
        tex: tex,
      );
    }
    face(
      [for (final (z, y) in zy) Vector3(x0, y, z)],
      inside,
      t.dark,
      tex: tex,
    );
    face(
      [for (final (z, y) in zy) Vector3(x1, y, z)],
      inside,
      t.dark,
      tex: tex,
    );
  }

  void box(
    double x0,
    double y0,
    double z0,
    double x1,
    double y1,
    double z1,
    _T t, {
    String? tex,
  }) => prism([(z0, y0), (z1, y0), (z1, y1), (z0, y1)], x0, x1, t, tex: tex);

  /// A tube along z through rings of (z, radius), round ([cx], [cy]).
  void tube(
    double cx,
    double cy,
    List<(double, double)> zr,
    _T t, {
    int sides = 8,
    int? cap,
  }) {
    Vector3 at(int i, double z, double r) {
      final a = i * 2 * math.pi / sides;
      return Vector3(cx + math.cos(a) * r, cy + math.sin(a) * r, z);
    }

    final inside = Vector3(cx, cy, (zr.first.$1 + zr.last.$1) / 2);
    for (var k = 0; k + 1 < zr.length; k++) {
      for (var i = 0; i < sides; i++) {
        final a = (i + 0.5) * 2 * math.pi / sides;
        final c = math.sin(a) > 0.4
            ? t.light
            : (math.sin(a) < -0.4 ? t.dark : t.mid);
        face(
          [
            at(i, zr[k].$1, zr[k].$2),
            at(i + 1, zr[k].$1, zr[k].$2),
            at(i + 1, zr[k + 1].$1, zr[k + 1].$2),
            at(i, zr[k + 1].$1, zr[k + 1].$2),
          ],
          Vector3(cx, cy, (zr[k].$1 + zr[k + 1].$1) / 2),
          c,
        );
      }
    }
    face(
      [for (var i = 0; i < sides; i++) at(i, zr.last.$1, zr.last.$2)],
      inside,
      cap ?? _rubber.dark,
    );
  }

  /// A track [half] long each way from the middle, [h] high, from [x0]
  /// to [x1], with [wheels] road wheels showing on its outer side.
  void track(
    double x0,
    double x1,
    double half,
    double h,
    int wheels, {
    double lift = 0.28,
  }) {
    prism(
      [
        (-half + 0.35, 0),
        (half - 0.35, 0),
        (half, lift),
        (half - 0.12, h),
        (-half + 0.12, h),
        (-half, lift),
      ],
      x0,
      x1,
      _rubber,
    );
    final out = x1.abs() > x0.abs() ? x1 : x0;
    final s = out > 0 ? 1.0 : -1.0;
    final r = math.min(h * 0.36, (2 * half - 0.9) / wheels / 2 * 0.92);
    for (var i = 0; i < wheels; i++) {
      final z =
          -half +
          0.55 +
          (2 * half - 1.1) * (wheels == 1 ? 0.5 : i / (wheels - 1));
      for (final (rr, off, c) in [
        (r, 0.02, _steel.mid),
        (r * 0.45, 0.05, _steel.light),
      ]) {
        final x = out + s * off;
        face(
          [
            for (var j = 0; j < 8; j++)
              Vector3(
                x,
                r + 0.06 + math.sin(j * math.pi / 4) * rr,
                z + math.cos(j * math.pi / 4) * rr,
              ),
          ],
          Vector3(0, r, z),
          c,
        );
      }
    }
  }

  NtRing ring(
    double y,
    double r,
    int c, {
    double? rz,
    double cz = 0,
    double cx = 0,
    double square = 0,
  }) => NtRing(y, r, c, rz: rz, cz: cz, cx: cx, square: square);
}

void _make(ShapeKit k, void Function(_K) f) {
  final n = NtKit(k);
  f(_K(n));
  n.done();
}

// 1: the long low one. A flat hull with a sloped nose, a round turret
// in the middle, one long gun, five wheels a side.
void _tankLow(ShapeKit k) => _make(k, (t) {
  final c = _tones(0xFFE0B048), a = _tones(0xFFD0503C);
  for (final s in const [-1.0, 1.0]) {
    t.track(s * 1.0, s * 1.55, 3.0, 0.85, 5);
  }
  t.prism(
    [(-2.9, 0.4), (2.5, 0.4), (3.1, 0.75), (2.2, 1.25), (-2.9, 1.25)],
    -1.0,
    1.0,
    c,
  );
  // (Mudguards over the tracks, and a stripe box at the back.)
  for (final s in const [-1.0, 1.0]) {
    t.box(s < 0 ? -1.6 : 1.0, 0.87, -2.95, s < 0 ? -1.0 : 1.6, 0.95, 2.7, c);
  }
  t.box(-0.9, 1.25, -2.8, 0.9, 1.5, -1.9, a);
  t.n.skin(
    [
      t.ring(1.25, 1.0, c.dark, rz: 1.15, cz: 0.1),
      t.ring(1.6, 0.95, c.mid, rz: 1.1, cz: 0.1),
      t.ring(1.85, 0.7, c.light, rz: 0.85, cz: 0.05),
    ],
    10,
    apex: 1.92,
  );
  t.tube(0, 1.55, [
    (1.15, 0.2),
    (1.6, 0.16),
    (4.4, 0.11),
    (4.4, 0.15),
    (4.75, 0.15),
  ], _steel);
  t.n.skin(
    [
      t.ring(1.9, 0.3, a.mid, cz: -0.35, cx: 0.3),
      t.ring(2.02, 0.26, a.light, cz: -0.35, cx: 0.3),
    ],
    8,
    apex: 2.06,
  );
});

// 2: the tall brick. Slab sides with skirts over the tracks, a square
// turret set forward, a short fat gun, a box on the back.
void _tankBrick(ShapeKit k) => _make(k, (t) {
  final c = _tones(0xFF3CA8A4), a = _tones(0xFFF4E8C8);
  for (final s in const [-1.0, 1.0]) {
    t.track(s * 1.05, s * 1.6, 2.6, 1.0, 4);
    // (The skirt: a plate hanging over the track's top half.)
    t.box(s < 0 ? -1.72 : 1.6, 0.62, -2.5, s < 0 ? -1.6 : 1.72, 1.5, 2.3, c);
  }
  t.prism(
    [(-2.6, 0.45), (2.3, 0.45), (2.7, 0.9), (2.5, 1.9), (-2.6, 1.9)],
    -1.6,
    1.6,
    c,
  );
  t.n.skin(
    [
      t.ring(1.9, 1.1, c.dark, rz: 1.0, cz: 0.9, square: 0.9),
      t.ring(2.55, 1.0, c.mid, rz: 0.9, cz: 0.85, square: 0.9),
      t.ring(2.7, 0.85, c.light, rz: 0.75, cz: 0.8, square: 0.9),
    ],
    8,
    apex: 2.72,
  );
  t.tube(0, 2.25, [(1.7, 0.3), (3.3, 0.26), (3.3, 0.36), (3.85, 0.36)], _steel);
  // (A stowage box and two cans on the back deck; a stripe round the
  // turret's foot.)
  t.box(-1.2, 1.9, -2.5, 1.2, 2.3, -1.5, a);
  t.box(-1.5, 1.9, -1.2, -1.0, 2.35, -0.6, _tones(0xFFD0503C));
  t.box(1.0, 1.9, -1.2, 1.5, 2.35, -0.6, _tones(0xFFD0503C));
  t.box(-0.02, 2.72, 0.2, 0.02, 3.9, 0.24, _steel);
});

// 3: the wedge. A long sloped nose, the turret at the back, twin thin
// guns, exhaust pipes up the sides.
void _tankWedge(ShapeKit k) => _make(k, (t) {
  final c = _tones(0xFFD0503C), a = _tones(0xFF4C4458);
  for (final s in const [-1.0, 1.0]) {
    t.track(s * 1.1, s * 1.7, 3.1, 0.8, 6, lift: 0.22);
  }
  t.prism(
    [(-3.0, 0.4), (2.9, 0.4), (3.3, 0.55), (-0.2, 1.55), (-3.0, 1.55)],
    -1.1,
    1.1,
    c,
  );
  for (final s in const [-1.0, 1.0]) {
    t.box(s < 0 ? -1.75 : 1.1, 0.82, -3.05, s < 0 ? -1.1 : 1.75, 0.9, 2.2, c);
    t.tube(s * 1.42, 1.25, [(-2.9, 0.12), (-1.2, 0.12)], _steel, sides: 6);
  }
  t.n.skin(
    [
      t.ring(1.55, 1.0, c.dark, rz: 1.2, cz: -1.5, square: 0.5),
      t.ring(1.95, 0.95, c.mid, rz: 1.1, cz: -1.5, square: 0.5),
      t.ring(2.2, 0.6, c.light, rz: 0.8, cz: -1.6, square: 0.5),
    ],
    8,
    apex: 2.25,
  );
  for (final s in const [-1.0, 1.0]) {
    t.tube(
      s * 0.4,
      1.9,
      [(-0.5, 0.14), (-0.1, 0.1), (3.2, 0.08), (3.2, 0.12), (3.5, 0.12)],
      _steel,
      sides: 6,
    );
  }
  t.box(-0.8, 2.25, -2.3, 0.8, 2.45, -1.7, a);
});

// 4: the bubble. A short round hull, a big dome, a stubby cannon, three
// big wheels a side, an aerial with a ball.
void _tankBubble(ShapeKit k) => _make(k, (t) {
  final c = _tones(0xFF7CC860), a = _tones(0xFFF08C3C);
  for (final s in const [-1.0, 1.0]) {
    t.track(s * 1.1, s * 1.7, 2.1, 1.0, 3, lift: 0.4);
  }
  t.n.skin(
    [
      t.ring(0.45, 1.0, c.dark, rz: 1.9),
      t.ring(0.9, 1.1, c.mid, rz: 2.2),
      t.ring(1.45, 1.05, c.mid, rz: 2.0),
      t.ring(1.75, 0.8, c.light, rz: 1.5),
    ],
    10,
    apex: 1.82,
  );
  t.n.skin(
    [
      t.ring(1.75, 0.95, a.dark, cz: 0.1),
      t.ring(2.2, 1.0, a.mid, cz: 0.1),
      t.ring(2.6, 0.8, a.mid, cz: 0.1),
      t.ring(2.85, 0.45, a.light, cz: 0.1),
    ],
    10,
    apex: 2.95,
  );
  t.tube(0, 2.2, [
    (0.9, 0.34),
    (1.5, 0.3),
    (2.5, 0.27),
    (2.5, 0.38),
    (2.9, 0.38),
  ], _steel);
  t.box(0.5, 2.6, -0.5, 0.54, 3.7, -0.46, _steel);
  t.n.skin(
    [
      t.ring(3.7, 0.08, a.mid, cx: 0.52, cz: -0.48),
      t.ring(3.8, 0.1, a.light, cx: 0.52, cz: -0.48),
    ],
    6,
    apex: 3.9,
  );
  // (Two round lamps on the nose.)
  for (final s in const [-1.0, 1.0]) {
    t.tube(
      s * 0.55,
      1.1,
      [(2.05, 0.16), (2.25, 0.16)],
      _tones(0xFFFFF0B0),
      sides: 8,
    );
  }
});

// ------------------------------------------------------------- dogs
// (SET=dog: four rough dogs with a gun on the back.)

/// A dog's four legs [h] tall, [w] thick, [dx] out from the middle,
/// at [zf] and [zb].
void _legs(
  _K t,
  double h,
  double w,
  double dx,
  double zf,
  double zb,
  _T c, {
  _T? paw,
}) {
  for (final x in [-dx, dx]) {
    for (final z in [zf, zb]) {
      t.box(x - w / 2, 0.06, z - w / 2, x + w / 2, h, z + w / 2, c);
      t.box(
        x - w * 0.6,
        0,
        z - w / 2,
        x + w * 0.6,
        0.06,
        z + w * 0.8,
        paw ?? c,
      );
    }
  }
}

/// Two ears on a head at ([y], [z]), [dx] apart: upright points, or
/// with [flop] hanging flaps.
void _ears(
  _K t,
  double y,
  double z,
  double dx,
  double size,
  _T c, {
  bool flop = false,
}) {
  for (final s in const [-1.0, 1.0]) {
    final x = s * dx;
    if (flop) {
      t.box(
        x - 0.02 + s * 0.02,
        y - size * 1.4,
        z - size * 0.5,
        x + 0.02 + s * 0.02,
        y,
        z + size * 0.5,
        c,
      );
    } else {
      final a = Vector3(x - size * 0.5, y, z),
          b = Vector3(x + size * 0.5, y, z);
      final top = Vector3(x + s * size * 0.2, y + size * 1.3, z - size * 0.1);
      t.n.tri(a, b, top, c.mid);
      t.n.tri(b, a, top, c.dark);
    }
  }
}

// 1: the lean one. Long legs, a long muzzle, pointed ears, one long
// gun on a harness.
void _dogLean(ShapeKit k) => _make(k, (t) {
  final c = _tones(0xFFD89448), d = _tones(0xFF5C4048), h = _tones(0xFFD0503C);
  _legs(t, 0.42, 0.07, 0.11, 0.3, -0.32, c, paw: d);
  t.tube(
    0,
    0.55,
    [(-0.45, 0.1), (-0.3, 0.15), (0.1, 0.16), (0.36, 0.19), (0.46, 0.12)],
    c,
    cap: c.mid,
  );
  // (Neck and head, muzzle, nose.)
  t.prism([(0.36, 0.6), (0.5, 0.6), (0.62, 0.84), (0.44, 0.9)], -0.08, 0.08, c);
  t.box(-0.1, 0.8, 0.44, 0.1, 0.98, 0.66, c);
  t.box(-0.055, 0.8, 0.66, 0.055, 0.9, 0.86, _tones(0xFFF2DCA6));
  t.box(-0.03, 0.87, 0.86, 0.03, 0.91, 0.89, d);
  _ears(t, 0.98, 0.5, 0.07, 0.07, d);
  t.tube(0, 0.62, [(-0.44, 0.035), (-0.62, 0.03), (-0.74, 0.02)], c, sides: 5);
  // (The harness and the gun.)
  t.box(-0.17, 0.5, -0.08, 0.17, 0.72, 0.1, h);
  t.box(-0.05, 0.72, -0.05, 0.05, 0.8, 0.07, _steel);
  t.tube(
    0,
    0.86,
    [
      (-0.25, 0.06),
      (0.15, 0.06),
      (0.15, 0.035),
      (0.75, 0.03),
      (0.75, 0.045),
      (0.82, 0.045),
    ],
    _steel,
    sides: 6,
  );
});

// 2: the squat one. A barrel body on short legs, a flat face, twin
// short barrels side by side.
void _dogSquat(ShapeKit k) => _make(k, (t) {
  final c = _tones(0xFFF2E4C8), d = _tones(0xFF8C5C44), h = _tones(0xFF3CA8A4);
  _legs(t, 0.24, 0.1, 0.16, 0.24, -0.26, c, paw: d);
  t.tube(
    0,
    0.42,
    [(-0.4, 0.14), (-0.25, 0.22), (0.15, 0.24), (0.36, 0.2)],
    c,
    cap: c.mid,
  );
  t.box(-0.17, 0.4, 0.36, 0.17, 0.72, 0.62, c);
  t.box(-0.11, 0.4, 0.62, 0.11, 0.54, 0.7, d);
  t.box(-0.035, 0.54, 0.62, 0.035, 0.585, 0.66, _rubber);
  _ears(t, 0.72, 0.42, 0.13, 0.07, d, flop: true);
  t.tube(0, 0.52, [(-0.4, 0.04), (-0.47, 0.03)], d, sides: 5);
  t.box(-0.25, 0.4, -0.1, 0.25, 0.68, 0.08, h);
  t.box(-0.14, 0.68, -0.12, 0.14, 0.82, 0.1, _steel);
  for (final s in const [-1.0, 1.0]) {
    t.tube(
      s * 0.075,
      0.76,
      [(0.1, 0.05), (0.5, 0.05), (0.5, 0.065), (0.56, 0.065)],
      _steel,
      sides: 6,
    );
  }
});

// 3: the fox-eared one. A curled tail, big upright ears, a rocket pod
// of four tubes.
void _dogFox(ShapeKit k) => _make(k, (t) {
  final c = _tones(0xFFE8843C), w = _tones(0xFFF6ECD8), h = _tones(0xFF8048A0);
  _legs(t, 0.34, 0.075, 0.11, 0.25, -0.26, c, paw: w);
  t.tube(
    0,
    0.48,
    [(-0.38, 0.11), (-0.2, 0.16), (0.15, 0.17), (0.36, 0.14)],
    c,
    cap: c.mid,
  );
  t.prism(
    [(0.3, 0.5), (0.46, 0.5), (0.52, 0.72), (0.36, 0.78)],
    -0.08,
    0.08,
    w,
  );
  t.prism(
    [(0.36, 0.68), (0.62, 0.68), (0.62, 0.9), (0.36, 0.9)],
    -0.12,
    0.12,
    c,
  );
  t.prism([(0.62, 0.69), (0.8, 0.7), (0.62, 0.8)], -0.05, 0.05, w);
  _ears(t, 0.9, 0.44, 0.08, 0.1, c);
  // (The tail: curled up over the back.)
  t.tube(0, 0.64, [(-0.36, 0.05), (-0.5, 0.08)], c, sides: 6);
  t.n.skin(
    [
      t.ring(0.62, 0.09, c.mid, cz: -0.5),
      t.ring(0.78, 0.1, c.light, cz: -0.46),
      t.ring(0.9, 0.07, w.mid, cz: -0.4),
    ],
    6,
    apex: 0.96,
  );
  t.box(-0.18, 0.44, -0.1, 0.18, 0.66, 0.08, h);
  t.box(-0.13, 0.66, -0.16, 0.13, 0.9, 0.16, _steel);
  for (final x in const [-0.065, 0.065]) {
    for (final y in const [0.72, 0.84]) {
      t.tube(x, y, [(0.16, 0.045), (0.2, 0.045)], _tones(0xFFD0503C), sides: 6);
    }
  }
});

// 4: the big shaggy one. A round woolly body, hanging ears, a dish
// that fires a beam.
void _dogShaggy(ShapeKit k) => _make(k, (t) {
  final c = _tones(0xFF9CC4E0), d = _tones(0xFF4C5C8C), h = _tones(0xFFF2C43C);
  _legs(t, 0.3, 0.13, 0.19, 0.3, -0.32, c, paw: d);
  t.n.skin(
    [
      t.ring(0.26, 0.26, c.dark, rz: 0.5),
      t.ring(0.5, 0.33, c.mid, rz: 0.6),
      t.ring(0.74, 0.28, c.light, rz: 0.52),
    ],
    9,
    apex: 0.84,
  );
  t.n.skin(
    [
      t.ring(0.5, 0.17, c.dark, cz: 0.66),
      t.ring(0.7, 0.21, c.mid, cz: 0.68),
      t.ring(0.88, 0.16, c.light, cz: 0.68),
    ],
    8,
    apex: 0.95,
  );
  t.box(-0.09, 0.52, 0.86, 0.09, 0.66, 1.0, _tones(0xFFF6ECD8));
  t.box(-0.04, 0.62, 1.0, 0.04, 0.67, 1.03, _rubber);
  _ears(t, 0.86, 0.66, 0.2, 0.09, d, flop: true);
  t.tube(0, 0.6, [(-0.5, 0.07), (-0.66, 0.09), (-0.74, 0.05)], c, sides: 6);
  // (The harness band, a mast and the dish.)
  t.box(-0.3, 0.84, -0.1, 0.3, 0.88, 0.12, h);
  t.box(-0.03, 0.88, -0.02, 0.03, 1.1, 0.04, _steel);
  t.tube(0, 1.2, [(-0.02, 0.05), (0.1, 0.2), (0.12, 0.2)], h, sides: 8);
  t.tube(0, 1.2, [(0.12, 0.03), (0.3, 0.02)], _steel, sides: 5);
});

const _set = String.fromEnvironment('SET');

Camera _look(Vector3 from, Vector3 to, double fov) {
  final dd = to - from;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.05,
  )..position = from;
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
  }
  await l.load();
}

void _text(ui.Canvas c, String s, double x, double y, {double size = 30}) {
  for (final (dx, dy, col) in [
    (2.0, 2.0, 0xFF1A1620),
    (0.0, 0.0, 0xFFFFF6E0),
  ]) {
    final pb =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
          )
          ..pushStyle(ui.TextStyle(color: ui.Color(col)))
          ..addText(s);
    final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2000));
    c.drawParagraph(p, ui.Offset(x + dx, y + dy));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });

  test('tank roughs', timeout: const Timeout(Duration(minutes: 10)), () async {
    const tw = 960, th = 640;
    final renderer = GpuRenderer();
    final tiles = <(String, ui.Image)>[];
    const dog = _set == 'dog';
    // (A dog is a fifth of a tank's size: the camera comes in.)
    const near = dog ? 0.235 : 1.0;
    for (final (label, shape)
        in dog
            ? [
                ('The lean one, long gun', _dogLean),
                ('The squat one, twin barrels', _dogSquat),
                ('The fox-eared one, rocket pod', _dogFox),
                ('The big shaggy one, beam dish', _dogShaggy),
              ]
            : [
                ('The long low one', _tankLow),
                ('The tall brick', _tankBrick),
                ('The wedge, twin guns', _tankWedge),
                ('The bubble', _tankBubble),
              ]) {
      final type = RoomObjectType(
        'rough${tiles.length}',
        label,
        'Rough',
        8,
        14,
        3,
        shape,
      );
      for (final back in [false, true]) {
        final ground = (await loadGltfModel(
          exportRoomGlb(
            RoomDesign(
              name: 'Sheet',
              width: 60,
              depth: 60,
              floor: 'wlHardpan',
              outdoor: true,
            ),
            look: FacetLook.clean,
          ),
        )).node;
        final s = Scene(
          sky: _sky,
          ambient: 0xFFC4BCC8,
          sunDirection: Vector3(-0.5, -1, -0.35),
          fogColor: _sky,
          fogNear: 60,
          fogFar: 200,
        )..root.add(ground);
        s.root.add(objectNode(type));
        final eye =
            (back ? Vector3(-7.5, 4.2, -7.5) : Vector3(6.5, 3.6, 8.5)) * near;
        tiles.add((
          back ? '' : '${tiles.length ~/ 2 + 1}  $label',
          await renderer.renderImage(
            s,
            _look(eye, Vector3(0, 1.2, 0.4) * (dog ? 0.45 : 1.0), 36),
            RenderOptions.clean,
            width: tw,
            height: th,
          ),
        ));
      }
    }
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    const w = tw * 2, h = th * 4;
    for (final (i, (label, img)) in tiles.indexed) {
      final x = (i % 2) * tw.toDouble(), y = (i ~/ 2) * th.toDouble();
      c.drawImage(img, ui.Offset(x, y), ui.Paint());
      if (label.isNotEmpty) _text(c, label, x + 14, y + 10);
    }
    final img = await rec.endRecording().toImage(w, h);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/${dog ? 'dog' : 'tank'}_roughs.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  });
}

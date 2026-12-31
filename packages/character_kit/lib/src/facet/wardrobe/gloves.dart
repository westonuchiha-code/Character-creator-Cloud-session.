import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../mesh.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';

const _white = 0xFFFFFFFF, _black = 0xFF101014;

/// Gloves (the hands slot): painted on the hands ([Tex.hand] and
/// [Tex.palm]), so every shape a hand takes wears them, with a cuff of
/// their own round the wrist, over whatever sleeve is there.
///
/// The hand's top rows ([_cuffRows] of 16) are the cuff's picture too.
const _cuffRows = 2.6;

/// The cuff: from the wrist up the forearm by [up] (of the forearm),
/// standing [flare] (of the hand's width) wider at its top.
void _cuff(FacetBuilder b, FacetSpec s, double up, double flare) {
  final wristY = s.shoulderY - s.upperArm - s.foreArm;
  LimbRing at(double t) {
    for (var i = 0; i + 1 < s.arm.length; i++) {
      final a = s.arm[i], c = s.arm[i + 1];
      if (t < a.t || t > c.t) continue;
      final k = c.t - a.t < 1e-9 ? 1.0 : (t - a.t) / (c.t - a.t);
      double mix(double p, double q) => p + (q - p) * k;
      return LimbRing(
        t,
        mix(a.rx, c.rx),
        rz: mix(a.rz, c.rz),
        x: mix(a.x, c.x),
        z: mix(a.z, c.z),
      );
    }
    return s.arm.last;
  }

  // (As wide as the sleeve is anywhere under it: it goes over a cuff.)
  var rx = 0.0, rz = 0.0;
  for (var i = 0; i <= 6; i++) {
    final r = at(2 - up * i / 6);
    rx = math.max(rx, r.rx);
    rz = math.max(rz, r.rz);
  }
  final pad = 0.05 * s.handW, out = flare * s.handW;
  final foot = at(2);
  for (final side in [1.0, -1.0]) {
    Wt wt(Wt w) => side < 0 ? w.mirrored : w;
    Vector3 p(double a, double y, double x, double z) => Vector3(
      side * (s.shoulderX + foot.x + math.cos(a) * x),
      y,
      foot.z + math.sin(a) * z,
    );
    const n = 8;
    // Its foot over the heel of the hand, its rim, and the rim's inside.
    final low = <int>[], mid = <int>[], rim = <int>[], inn = <int>[];
    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * (i + 0.5) / n;
      final hx = math.max(rx * 0.92, s.handW * 0.26) + pad;
      final hz = math.max(rz * 0.92, s.handW * 0.36) + pad;
      low.add(b.vert(p(a, wristY - 0.1 * s.handLen, hx, hz), wt(wristShare)));
      final my = wristY + up * s.foreArm * 0.3;
      mid.add(b.vert(p(a, my, rx + pad, rz + pad), wt(const Wt(FJ.lowerArmL))));
      final ry = wristY + up * s.foreArm;
      rim.add(
        b.vert(
          p(a, ry, rx + pad + out, rz + pad + out),
          wt(const Wt(FJ.lowerArmL)),
        ),
      );
      inn.add(
        b.vert(
          p(a, ry - 0.02 * s.foreArm, rx * 0.8, rz * 0.8),
          wt(const Wt(FJ.lowerArmL)),
        ),
      );
    }
    final c = Vector3(side * (s.shoulderX + foot.x), wristY, foot.z);
    void band(List<int> lo, List<int> hi, double v0, double v1, Vector3 from) {
      for (var i = 0; i < n; i++) {
        final j = (i + 1) % n;
        final u0 = (i % 4) / 4, u1 = u0 + 0.25;
        b.polyFacing(
          [lo[i], lo[j], hi[j], hi[i]],
          [
            Tex.hand.at(u0, v0),
            Tex.hand.at(u1, v0),
            Tex.hand.at(u1, v1),
            Tex.hand.at(u0, v1),
          ],
          from,
        );
      }
    }

    band(low, mid, _cuffRows / 16, 0.07, c);
    band(mid, rim, _cuffRows / 16, 0.0, c);
    band(rim, inn, 0.0, 0.0, Vector3(c.x, c.y - s.foreArm, c.z));
  }
}

typedef _Look = int? Function(double x, double y, int main, int second);

/// Paints gloves: [back] the back of the hand (16 by 16, from the wrist
/// down to the finger tips; null: bare), the palm plain down to the row
/// [to] (of 16).
PartPaint _paint((int, int) own, _Look back, {double to = 16}) => (p, s) {
  final c = s.palette;
  final a = c.gearColor(ColorChannel.ring, own.$1);
  final d = c.gearColor(ColorChannel.ring2, own.$2);
  p.region(Tex.hand);
  p.plotEach(0, 0, 16, 16, (x, y) {
    if (y < _cuffRows) {
      // The cuff: piped in the second colour at its rim.
      return y < 1 ? d : (y < 1.7 ? mixColor(d, _black, 0.3) : a);
    }
    final col = back(x, y, a, d);
    if (col == null) return null;
    // The knuckles, the gaps between the fingers, the far side.
    var k = 0.0;
    if (y > 8.3 && y < to) {
      for (final g in [0.34, 0.5, 0.66]) {
        if ((x - 16 * g).abs() < 0.5) k = -0.4;
      }
    }
    if (y > 6.7 && y < 8 && (x * 0.36).floor().isEven) k += 0.16;
    if (x > 13.4) k -= 0.2;
    if (y > to - 1 && to < 16) k -= 0.3;
    if (y < _cuffRows + 1) k -= 0.25;
    return k < 0 ? mixColor(col, _black, -k) : mixColor(col, _white, k);
  });
  p.region(Tex.palm);
  p.plotEach(0, 0, 8, to / 2, (x, y) {
    if (y < _cuffRows / 2) return mixColor(a, _black, 0.2);
    final crease = (y - 3.6).abs() < 0.4 || y > to / 2 - 0.6;
    return mixColor(a, _black, crease ? 0.42 : (x < 1 || x > 7 ? 0.3 : 0.12));
  });
};

/// A fat star on the back of the hand.
int? _star(double x, double y, int a, int d) {
  final dx = (x - 8).abs(), dy = (y - 5.6).abs();
  return dx + dy < 1.8 || (dx < 0.8 && dy < 2.9) || (dy < 0.8 && dx < 3.4)
      ? d
      : a;
}

/// Stripes round the hand to the knuckles, the fingers bare.
int? _striped(double x, double y, int a, int d) => y >= 9.4
    ? null
    : ((y - _cuffRows) / 1.7).floor().isEven
    ? a
    : d;

/// Heavy gloves splashed with what was brewed: drips and burns.
int? _splashed(double x, double y, int a, int d) {
  for (final (cx, cy, r) in const [
    (4.5, 5.0, 1.7),
    (10.8, 7.2, 1.4),
    (6.8, 11.4, 1.2),
    (12.2, 12.6, 1.0),
  ]) {
    final dx = x - cx, dy = y - cy;
    if (dx * dx + dy * dy < r * r) return d;
    if (dx.abs() < 0.5 && dy > 0 && dy < r + 1.6) return d;
  }
  return a;
}

AccessoryPart _gloves(
  String id,
  String label,
  _Look back,
  List<(String, int, int)> ways, {
  required double up,
  required double flare,
  double to = 16,
}) => AccessoryPart(
  id: id,
  slot: PartSlot.hands,
  label: label,
  build: (b, s) => _cuff(b, s, up, flare),
  paint: _paint((ways.first.$2, ways.first.$3), back, to: to),
  channels: const [ColorChannel.ring, ColorChannel.ring2],
  triangles: 96,
  colorways: [
    for (final (name, a, d) in ways)
      Colorway(name, {ColorChannel.ring: a, ColorChannel.ring2: d}),
  ],
);

final List<AccessoryPart> gloveParts = [
  _gloves(
    'glove_star_cuff',
    'Star gloves, flared cuffs',
    _star,
    const [
      ('Plum, lemon stars', 0xFF6A2A8E, 0xFFF8E45A),
      ('Teal, coral stars', 0xFF16807E, 0xFFFF7A6A),
      ('Cream, cobalt stars', 0xFFF2E8D0, 0xFF2A4AD0),
      ('Cherry, mint stars', 0xFFC8283E, 0xFFA8F0D0),
    ],
    up: 0.36,
    flare: 0.24,
  ),
  _gloves(
    'glove_fingerless_stripes',
    'Fingerless gloves, striped',
    _striped,
    const [
      ('Lime and violet', 0xFFB0E03A, 0xFF5A34B0),
      ('Orange and sky', 0xFFFF7A2A, 0xFF8AD4F4),
      ('Pink and ink', 0xFFFF6FB0, 0xFF22222C),
      ('Teal and cream', 0xFF1A8A8A, 0xFFF4EAD0),
    ],
    up: 0.2,
    flare: 0.03,
    to: 9.4,
  ),
  _gloves(
    'glove_potion_gauntlets',
    "Potion maker's gauntlets",
    _splashed,
    const [
      ('Tan, lime splashes', 0xFFB4783E, 0xFF9AF03A),
      ('Oxblood, aqua splashes', 0xFF7A2230, 0xFF5AE8E0),
      ('Moss, pink splashes', 0xFF55703A, 0xFFFF7AC0),
      ('Slate, orange splashes', 0xFF4A5470, 0xFFFF9A3A),
    ],
    up: 0.52,
    flare: 0.34,
  ),
];

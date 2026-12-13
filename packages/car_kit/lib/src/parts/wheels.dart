/// Wheels: the stock pressed-steel wheel with its tyre.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../paint/page.dart';
import '../paint/tiles.dart';

/// The tyre's rubber.
const tyreBlack = 0xFF2A2A2E;

/// A steel wheel and tyre centred on its hub, its axle along Z: the tyre
/// [radius] to its tread and [width] across, on a rim [rimRadius] to its
/// lip. [sign]: which side is the outer one (-1 left, 1 right). The
/// face is a dished disc with a hub cap, as pressed steel wheels are.
Mesh steelWheel({
  required double radius,
  required double width,
  required double sign,
  double rimRadius = 0.178,
  int sides = 12,
}) {
  final f = Facets();
  final h = width / 2;
  Vector3 at(int i, double r, double z) {
    final a = 2 * math.pi * i / sides;
    return Vector3(r * math.cos(a), r * math.sin(a), sign * z);
  }

  final polar = Mapped(
    (p) => Atlas.wheel.at(0.5 + p.x / (2 * radius), 0.5 - p.y / (2 * radius)),
  );
  final hidden = Mapped((_) => Atlas.well.mid);

  // A band between two rings; (hr, hz): which way it faces, out along
  // the radius and along the axle.
  void band(
    double r0,
    double z0,
    double r1,
    double z1,
    Cover Function(int i) cover,
    double hr,
    double hz,
  ) {
    for (var i = 0; i < sides; i++) {
      final a = 2 * math.pi * (i + 0.5) / sides;
      f.face(
        [at(i, r0, z0), at(i + 1, r0, z0), at(i + 1, r1, z1), at(i, r1, z1)],
        cover(i),
        toward: Vector3(math.cos(a) * hr, math.sin(a) * hr, sign * hz),
      );
    }
  }

  void fan(double r, double z, double zc, Cover cover, double hz) {
    for (var i = 0; i < sides; i++) {
      f.face(
        [Vector3(0, 0, sign * zc), at(i, r, z), at(i + 1, r, z)],
        cover,
        toward: Vector3(0, 0, sign * hz),
      );
    }
  }

  // The tread: each side of the wheel shows half the tread tile, so its
  // sipes run on round the tyre.
  const edge = 0.012;
  band(
    radius,
    -h + edge,
    radius,
    h - edge,
    (i) {
      final a0 = 2 * math.pi * i / sides, step = 2 * math.pi / sides;
      return Mapped((p) {
        var t = (math.atan2(p.y, p.x) - a0) % (2 * math.pi);
        if (t > math.pi) t -= 2 * math.pi;
        final u = (i.isEven ? 0.0 : 0.5) + (t / step).clamp(0.0, 1.0) * 0.5;
        return Atlas.tread.at(u, (sign * p.z + h - edge) / (width - 2 * edge));
      });
    },
    1,
    0,
  );
  // Outside: shoulder, sidewall, the rim's dish, the disc, the hub cap.
  const wall = 0.016;
  band(radius, h - edge, radius - wall, h, (_) => polar, 0.6, 0.8);
  band(radius - wall, h, rimRadius, h - 0.006, (_) => polar, 0, 1);
  band(
    rimRadius,
    h - 0.006,
    rimRadius - 0.022,
    h - 0.03,
    (_) => polar,
    -1,
    0.3,
  );
  band(rimRadius - 0.022, h - 0.03, 0.062, h - 0.014, (_) => polar, 0, 1);
  fan(0.062, h - 0.014, h - 0.008, polar, 1);
  // Inside: shoulder, sidewall, and the back of the wheel.
  band(radius, -h + edge, radius - wall, -h, (_) => polar, 0.6, -0.8);
  band(radius - wall, -h, rimRadius, -h + 0.006, (_) => polar, 0, -1);
  fan(rimRadius, -h + 0.006, -h + 0.03, hidden, -1);
  return f.build();
}

/// Paints the wheel's face ([Atlas.wheel]: seen along the axle, the tyre
/// [radius] to the region's edge) and the tread ([Atlas.tread]) for a
/// steel wheel in [rim].
void paintSteelWheel(
  Page page, {
  required int rim,
  required double radius,
  double rimRadius = 0.178,
}) {
  final rubber = grain('rubber'), steel = grain('gunmetal');
  final worn = grain('tread');
  const holes = 8;
  page.fill(Atlas.wheel, (x, y, u, v) {
    final dx = (u - 0.5) * 2 * radius, dy = (0.5 - v) * 2 * radius;
    final rho = math.sqrt(dx * dx + dy * dy);
    if (rho > rimRadius) {
      // Tyre: the shoulder, a raised ring on the sidewall, the bead.
      var c = rubber.tint(tyreBlack, x, y, 0.1);
      final mid = (radius - 0.016 + rimRadius) / 2;
      if (rho > radius - 0.018) c = shade(c, 0.8);
      if ((rho - mid).abs() < 0.006) c = mix(c, 0xFF6A6A70, 0.3);
      if (rho < rimRadius + 0.008) c = shade(c, 0.7);
      return c;
    }
    if (rho > rimRadius - 0.022) {
      // The rim's lip (bright) and the wall of its dish (in shadow).
      return rho > rimRadius - 0.008
          ? mix(rim, 0xFFFFFFFF, 0.3)
          : shade(rim, dy > 0 ? 0.5 : 0.66);
    }
    if (rho > 0.062) {
      // The disc: pressed steel, a ring of vent holes.
      final a = math.atan2(dy, dx);
      final step = 2 * math.pi / holes;
      final near = (a / step - (a / step).round()).abs() * step * rho;
      if ((rho - 0.118).abs() < 0.017 && near < 0.02) return 0xFF141418;
      var c = steel.tint(rim, x, y, 0.1);
      // (Light from above: the dish's upper half is in its own shadow.)
      c = shade(c, 0.92 - 0.1 * (dy / radius));
      if ((rho - 0.118).abs() < 0.026 && near < 0.03) c = shade(c, 0.8);
      if (rho > rimRadius - 0.034) c = shade(c, 0.82);
      return c;
    }
    // The hub cap: a dome with a dark seam and four nuts.
    if (rho > 0.052) return shade(rim, 0.45);
    for (var k = 0; k < 4; k++) {
      final a = math.pi / 4 + k * math.pi / 2;
      final nx = dx - 0.034 * math.cos(a), ny = dy - 0.034 * math.sin(a);
      if (nx * nx + ny * ny < 0.008 * 0.008) return shade(rim, 0.4);
    }
    return mix(rim, 0xFFFFFFFF, dy > 0.008 ? 0.45 : 0.2);
  });
  page.fill(Atlas.tread, (x, y, u, v) {
    final tx = x - Atlas.tread.x.toInt(), ty = y - Atlas.tread.y.toInt();
    var c = worn.tint(tyreBlack, x, y, 0.16);
    // Two grooves round the tyre; sipes across its shoulders.
    if (ty == 5 || ty == 10) return shade(tyreBlack, 0.4);
    if ((ty < 3 || ty > 12) && tx % 4 == 0) return shade(tyreBlack, 0.45);
    if (ty > 5 && ty < 10 && (tx + ty) % 8 == 0) c = shade(c, 0.6);
    return mix(c, 0xFF55555A, 0.12);
  });
}

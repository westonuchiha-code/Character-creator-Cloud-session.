/// Someone walking about a place: where they are, which way they face and
/// how fast they go. Pure Dart.
library;

import 'dart:math' as math;

import 'solids.dart';

class Walker {
  Walker(
    this.solids, {
    this.x = 0,
    double y = 0,
    this.z = 0,
    this.facing = 0,
    this.step = 0.3,
    this.walks = 1.5,
    this.runs = 3.6,
    this.keepsOff,
  }) {
    this.y = solids.floorBelow(x, z, y + 1)?.y ?? y;
  }

  final Solids solids;

  /// Ground they will not step on (deep water).
  final bool Function(double x, double y, double z)? keepsOff;

  /// What they step up on without a thought (indoors next to nothing:
  /// nobody walks over a games console).
  final double step;

  /// Metres a second; what their own file says their feet do.
  final double walks, runs;

  static const radius = 0.24, tall = 1.6;

  double x, z, facing;
  late double y;

  /// How fast they really went, just now.
  double speed = 0;

  /// [dt] on, pushed towards ([mx], [mz]) (right and to the front of the
  /// picture, no longer than 1).
  void advance(double dt, double mx, double mz, {bool run = false}) {
    final push = math.sqrt(mx * mx + mz * mz);
    if (push < 0.2) {
      speed = 0;
      return;
    }
    final to = math.atan2(mx, mz);
    facing = turned(facing, to, dt * 14);
    // (A small push walks slower.)
    final fast = (run ? runs : walks) * math.min(1, math.max(0.5, push));
    final wasX = x, wasZ = z;
    var left = dt;
    while (left > 1e-6) {
      final t = math.min(left, 0.05 / fast);
      left -= t;
      final nx = x + mx / push * fast * t, nz = z + mz / push * fast * t;
      final (ox, oz) = solids.pushOut(nx, nz, radius, y + step, y + tall);
      final (px, pz) = solids.within(ox, oz, radius);
      if ((px, pz) != (ox, oz)) {
        // (Along the edge, but not into what stands there.)
        final (sx, sz) = solids.pushOut(px, pz, radius, y + step, y + tall);
        if ((sx - px).abs() + (sz - pz).abs() > 1e-3) break;
      }
      // (Squeezed between two things: not out on the far side of one.)
      final low = y + step + 0.02;
      if (solids.clear(x, low, z, px, low, pz) < 1) break;
      final floor = solids.floorBelow(px, pz, y + step);
      // (Nothing to stand on there: no further.)
      if (floor == null || floor.y < y - 1) break;
      if (keepsOff?.call(px, floor.y, pz) ?? false) break;
      x = px;
      z = pz;
      y = floor.y;
    }
    speed = dt <= 0
        ? 0
        : math.sqrt((x - wasX) * (x - wasX) + (z - wasZ) * (z - wasZ)) / dt;
  }

  /// [from] turned towards [to] by at most [most] (the short way round).
  static double turned(double from, double to, double most) {
    var d = (to - from) % (2 * math.pi);
    if (d > math.pi) d -= 2 * math.pi;
    return d.abs() <= most ? to : from + most * d.sign;
  }
}

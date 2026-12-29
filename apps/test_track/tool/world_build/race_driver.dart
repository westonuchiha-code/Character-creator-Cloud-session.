// A simple driver at race pace: a line through the road that uses its
// width, a speed for every metre of it from the bends ahead, and the drift
// button through the bends that want it. And the road as ground to drive
// on before it is exported.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart' show StreetRails;
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';

import 'land.dart';

/// The way through a road: [road] (a point a metre) drawn toward the
/// inside of its bends, never nearer than [edge] to its middle's sides.
class RaceLine {
  RaceLine(List<RoadPoint> road, double free, {this.loop = false})
    : middle = [for (final p in road) Vec3(p.x, p.y, p.z)],
      s = [for (final p in road) p.s] {
    if (loop) {
      middle.removeLast();
      s.removeLast();
    }
    final n = middle.length;
    int w(int i) => loop ? i % n : i.clamp(0, n - 1);
    final right = [
      for (var i = 0; i < n; i++)
        () {
          final d = (middle[w(i + 1)] - middle[w(i - 1 + (loop ? n : 0))]);
          final l = math.sqrt(d.x * d.x + d.z * d.z);
          return Vec3(-d.z / l, 0, d.x / l);
        }(),
    ];
    final out = List.filled(n, 0.0);
    // Pulled straight over and over, held inside the road.
    for (final step in [12, 8, 5, 3, 2, 1]) {
      for (var pass = 0; pass < 160; pass++) {
        for (var i = loop ? 0 : step; i < (loop ? n : n - step); i++) {
          final a = w(i - step + (loop ? n : 0)), b = w(i + step);
          final pa = middle[a] + right[a] * out[a];
          final pb = middle[b] + right[b] * out[b];
          final mid = (pa + pb) * 0.5 - middle[i];
          final to = mid.x * right[i].x + mid.z * right[i].z;
          out[i] = (out[i] + (to - out[i]) * 0.5).clamp(-free, free);
        }
      }
    }
    points = [for (var i = 0; i < n; i++) middle[i] + right[i] * out[i]];
  }

  final bool loop;
  final List<Vec3> middle;
  final List<double> s;
  late final List<Vec3> points;

  /// How sharply it turns at each point (1/m, left more than 0), over
  /// [span] metres either way.
  List<double> bends([int span = 5]) {
    final n = points.length;
    return [
      for (var i = 0; i < n; i++)
        () {
          if (!loop && (i < span || i >= n - span)) return 0.0;
          final a = points[(i - span + n) % n], b = points[i];
          final c = points[(i + span) % n];
          final u = b - a, v = c - b;
          final lu = math.sqrt(u.x * u.x + u.z * u.z);
          final lv = math.sqrt(v.x * v.x + v.z * v.z);
          return wrapAngle(math.atan2(v.x, v.z) - math.atan2(u.x, u.z)) /
              ((lu + lv) / 2);
        }(),
    ];
  }
}

class RaceDriver {
  RaceDriver(
    this.line,
    CarBody car, {
    this.pace = 0.86,
    this.driftFrom = 1 / 70,
    this.drifts = true,
    this.jumps = const [],
  }) : bends = line.bends() {
    final t = car.tuning, n = line.points.length;
    // (A car that slides on a wide line takes its bends slower.)
    final hold =
        pace *
        t.gravity *
        t.grip *
        0.92 *
        (drifts ? math.min(1.0, car.setup.drift.line) : 1);
    // As fast as each bend holds, then slowed for what is ahead.
    speed = [
      for (final k in bends)
        math.min(70.0, math.sqrt(hold / math.max(1e-4, k.abs()))),
    ];
    final slow = t.brakeDeceleration * 0.62;
    for (var pass = 0; pass < (line.loop ? 2 : 1); pass++) {
      for (var i = n - 1; i >= 0; i--) {
        if (!line.loop && i == n - 1) continue;
        final j = (i + 1) % n;
        final a = line.points[i], b = line.points[j];
        final d = (b - a).length;
        final down = (a.y - b.y) / math.max(0.1, d) * t.gravity;
        speed[i] = math.min(
          speed[i],
          math.sqrt(speed[j] * speed[j] + 2 * math.max(2, slow - down) * d),
        );
      }
    }
  }

  final RaceLine line;
  final double pace;

  /// The gentlest bend (1/m) it drifts; whether it drifts at all.
  final double driftFrom;
  final bool drifts;
  final List<double> jumps;
  final List<double> bends;
  late final List<double> speed;

  int index = 0, passed = 0;
  bool button = false;
  double _since = 1, _stick = 0;
  bool get done => !line.loop && index >= line.points.length - 6;

  int _w(int i) =>
      line.loop ? i % line.points.length : math.min(i, line.points.length - 1);

  CarControls drive(CarBody car, double dt) {
    final o = car.origin, pts = line.points;
    var best = index, bestD = double.infinity;
    for (var k = 0; k <= 12; k++) {
      final i = _w(index + k);
      final dx = pts[i].x - o.x, dz = pts[i].z - o.z;
      final d = dx * dx + dz * dz;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    passed += (best - index + pts.length) % pts.length;
    index = best;
    final v = math.sqrt(
      car.velocity.x * car.velocity.x + car.velocity.z * car.velocity.z,
    );
    final g = car.tuning.gravity;
    double bendAt(double metres) => bends[_w(index + metres.round())];
    final soon = bendAt(v * 0.25);
    _since += dt;
    if (!button) {
      button =
          drifts &&
          _since > 0.4 &&
          v > 9 &&
          !car.airborne &&
          soon.abs() > driftFrom &&
          v * v * soon.abs() / g > 0.3 &&
          bendAt(v * 0.25 + 7) * soon > 0 &&
          bendAt(v * 0.25 + 7).abs() > driftFrom;
    } else if (soon.abs() < driftFrom * 0.6 ||
        v < 6 ||
        car.drifting && soon * car.drift.side > driftFrom * 0.6) {
      button = false;
      _since = 0;
    }
    // Where it is going against a point ahead: the pull that takes it
    // there and the stick that asks for it.
    final reach = math.max(6.0, v * 0.55);
    final to = pts[_w(index + reach.round())] - o;
    final along = v > 3 ? math.atan2(car.velocity.x, car.velocity.z) : car.yaw;
    final off = wrapAngle(math.atan2(to.x, to.z) - along);
    final flat = math.sqrt(to.x * to.x + to.z * to.z);
    final pull = 2 * math.sin(off) / math.max(4.0, flat) * v * v / g;
    double want;
    if (car.drifting) {
      final side = car.drift.side, t = car.tuning;
      final into = -pull * side / car.setup.drift.line;
      want =
          side *
          (car.drift.time < 0.25
              ? 0.55
              : into > t.lineMiddle
              ? (into - t.lineMiddle) / (t.lineTight - t.lineMiddle)
              : (into - t.lineMiddle) / (t.lineMiddle - t.lineWide));
    } else if (button) {
      want = -soon.sign * (v * v * soon.abs() / g).clamp(0.45, 0.85);
    } else if (car.slideAngle.abs() > 0.1) {
      want = -pull * 1.1;
    } else {
      final turn = wrapAngle(math.atan2(to.x, to.z) - car.yaw);
      want = -turn * 2.6;
    }
    want = want.clamp(-1.0, 1.0);
    _stick += (want - _stick).clamp(-8 * dt, 8 * dt);
    final most = speed[_w(index + (v * 0.12).round())];
    final over = v - most;
    return CarControls(
      steer: _stick,
      throttle: over > 0.5
          ? 0
          : over > -1
          ? 0.6
          : 1,
      brake: over > 1 ? (car.drifting ? 0.4 : math.min(1, over * 0.35)) : 0,
      handbrake: button && (car.drifting || _stick * want > 0) ? 1 : 0,
    );
  }
}

/// The land and its road as ground, straight from the shaping (no export):
/// for trying lines. [rails]: walls at its edges.
class DraftGround implements DriveGround {
  DraftGround(
    this.land,
    this.road,
    this.half,
    this.ox,
    this.oz, {
    this.rails = StreetRails.both,
  });
  final Land land;

  /// The road in the area's metres, evenly spaced.
  final List<RoadPoint> road;
  final double half, ox, oz;
  final StreetRails rails;

  static const _grass = SurfaceInfo(
    material: 'floor',
    finish: 'phGrass',
    skidSet: 'turf',
    kind: SurfaceKind.turf,
  );

  (double, double, double, double)? _spot(double x, double z) {
    // (The land knows the nearest point of its own list, twice as fine.)
    final i = ((x + ox - land.x0) / land.step).round();
    final j = ((z + oz - land.z0) / land.step).round();
    if (i < 0 || j < 0 || i >= land.nx || j >= land.nz) return null;
    final q = land.near[j * land.nx + i];
    if (q < 0) return null;
    var k = (q * road.length ~/ _of).clamp(1, road.length - 2);
    var best = double.infinity, at = k;
    for (
      var a = math.max(1, k - 6);
      a <= math.min(road.length - 2, k + 6);
      a++
    ) {
      final dx = road[a].x - x, dz = road[a].z - z;
      final d = dx * dx + dz * dz;
      if (d < best) {
        best = d;
        at = a;
      }
    }
    k = at;
    final a = road[k - 1], b = road[k + 1];
    final ux = b.x - a.x, uz = b.z - a.z;
    final l2 = ux * ux + uz * uz;
    final t = ((x - a.x) * ux + (z - a.z) * uz) / l2;
    final l = math.sqrt(l2);
    final o = ((x - a.x) * -uz + (z - a.z) * ux) / l;
    final m = road[k];
    final y = t < 0.5
        ? a.y + (m.y - a.y) * t * 2
        : m.y + (b.y - m.y) * (t * 2 - 1);
    return (o, y, ux / l, uz / l);
  }

  late final int _of = land.near.fold(0, math.max) + 1;

  double _height(double x, double z) {
    final p = _spot(x, z);
    if (p != null && p.$1.abs() <= half + 0.2) return p.$2;
    return land.at(x + ox, z + oz);
  }

  @override
  bool surfaceBelow(double x, double z, double yMax, GroundHit out) {
    if (x + ox < land.x0 ||
        z + oz < land.z0 ||
        x + ox > land.x0 + (land.nx - 1) * land.step ||
        z + oz > land.z0 + (land.nz - 1) * land.step) {
      return false;
    }
    final y = _height(x, z);
    const e = 0.35;
    final gx = (_height(x + e, z) - _height(x - e, z)) / (2 * e);
    final gz = (_height(x, z + e) - _height(x, z - e)) / (2 * e);
    final l = math.sqrt(gx * gx + 1 + gz * gz);
    final p = _spot(x, z);
    out
      ..y = y
      ..nx = -gx / l
      ..ny = 1 / l
      ..nz = -gz / l
      ..surface = p != null && p.$1.abs() <= half ? SurfaceInfo.plain : _grass;
    return true;
  }

  @override
  bool ceilingAbove(double x, double z, double yMin, GroundHit out) => false;

  @override
  bool deepestWall(
    double fromX,
    double fromZ,
    double x,
    double z,
    double radius,
    double yLow,
    double yHigh,
    double leanX,
    double leanZ,
    WallHit out,
  ) {
    final p = _spot(x, z);
    if (p == null || p.$1.abs() > half + 3 || !rails.on(right: p.$1 > 0)) {
      return false;
    }
    if (yLow > p.$2 + 0.8 || yHigh < p.$2) return false;
    final depth = p.$1.abs() + radius - (half + 0.35);
    if (depth <= 0) return false;
    final side = p.$1.sign;
    // (Right of the way (ux, uz) is (-uz, ux).)
    out
      ..nx = p.$4 * side
      ..nz = -p.$3 * side
      ..depth = depth
      ..kind = WallKind.rail
      ..source = 'rail';
    return true;
  }
}

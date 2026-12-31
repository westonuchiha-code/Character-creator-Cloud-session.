// A simple driver at race pace: a line through the road that uses its
// width, a speed for every metre of it from the bends ahead, and the drift
// button through the bends that want it. And the road as ground to drive
// on before it is exported.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:room_kit/room_kit.dart'
    show HillRun, RoomDesign, hillLandOf, soilAtGrid;
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/street_drift.dart';
import 'package:test_track/src/sim/vec.dart';

import 'land.dart';
import 'to_design.dart';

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
    double driftFrom = 1 / 70,
    this.drifts = true,
    this.jumps = const [],
  }) : bends = line.bends(),
       // (The street drift is for real corners; the rest is steered.)
       driftFrom = car.drift.pushes ? driftFrom : math.max(driftFrom, 1 / 42) {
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

  /// How fast the slide opens on its side (radians a second).
  double _opens = 0, _angle = 0, _pull = 0;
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
    final a = car.slideAngle * car.drift.side;
    _opens += ((a - _angle) / dt - _opens) * math.min(1, dt * 15);
    _angle = a;
    final street = car.drift;
    if (car.drifting && street is StreetDrift) {
      // Deep enough to be a slide and to turn it there, held on the
      // stick; the stick aims it as well.
      final side = street.side;
      final asked = -pull * side;
      final deep = math.max(asked > 0.45 ? 0.36 : 0.0, street.angleFor(asked));
      final short = asked / street.car.line - street.lineAt(a, 0);
      // (Eased as it opens or closes, or a heavy tail swings past.)
      want = side * ((deep - a) * 2.4 - _opens * 0.5 + short * 1.2);
    } else if (car.drifting) {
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
    if (street is StreetDrift && button) {
      // Thrown in with a pull of the handbrake, then on the gas.
      _pull = car.drifting ? _pull : (_pull + dt) % 0.5;
      return CarControls(
        steer: _stick,
        throttle: over > 2
            ? 0.3
            : over > 0
            ? 0.6
            : 1,
        brake: over > 2.5 ? 0.35 : 0,
        handbrake: car.drifting
            ? (street.time < 0.2 ? 1 : 0)
            : (_stick * want > 0 && _pull < 0.35 ? 1 : 0),
      );
    }
    _pull = 0;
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

/// The kit's own land and road as ground, straight from the design (no
/// export): for trying lines. [rails]: its guardrails are there.
class DraftGround implements DriveGround {
  DraftGround(this.b, {this.rails = true})
    : design = b.design,
      road = b.points(0.5),
      half = b.track.width / 2,
      nx = (b.design.widthM * 2).round() + 1,
      nz = (b.design.depthM * 2).round() + 1 {
    _seen = Float32List(nx * nz)..fillRange(0, nx * nz, double.nan);
    // Which of the road's points each square metre is nearest (none: -1).
    final w = nx ~/ 2 + 1, h = nz ~/ 2 + 1;
    _near = Int32List(w * h)..fillRange(0, w * h, -1);
    final d = Float32List(w * h)..fillRange(0, w * h, 1e9);
    for (var k = 0; k < road.length; k++) {
      final p = road[k];
      final ci = (p.x + design.widthM / 2).round();
      final cj = (p.z + design.depthM / 2).round();
      for (var j = math.max(0, cj - 11); j <= math.min(h - 1, cj + 11); j++) {
        for (var i = math.max(0, ci - 11); i <= math.min(w - 1, ci + 11); i++) {
          final ex = i - design.widthM / 2 - p.x;
          final ez = j - design.depthM / 2 - p.z;
          final e = ex * ex + ez * ez;
          if (e < d[j * w + i]) {
            d[j * w + i] = e;
            _near[j * w + i] = k;
          }
        }
      }
    }
    final hills = hillLandOf(design);
    for (final right in [false, true]) {
      _rail[right] = [
        for (final p in road)
          rails &&
              (b.track.rails.on(right: right) ||
                  (hills?.rail(0, p.s, right: right) ?? false)),
      ];
      final face = List.filled(road.length, false);
      for (final r in hills?.runs ?? const <HillRun>[]) {
        if (r.right != right || !r.up) continue;
        for (
          var k = (r.points.first.s * 2).floor();
          k <= r.points.last.s * 2 && k < face.length;
          k++
        ) {
          face[k] = true;
        }
      }
      _face[right] = face;
    }
  }

  final BuiltTrack b;
  final RoomDesign design;
  final List<RoadPoint> road;
  final double half;
  final int nx, nz;
  final bool rails;
  late final Float32List _seen;
  late final Int32List _near;
  final _rail = <bool, List<bool>>{}, _face = <bool, List<bool>>{};

  /// Metres with a rail, and with rock beside them, on each side.
  int railed(bool right) => _rail[right]!.where((v) => v).length ~/ 2;
  int faced(bool right) => _face[right]!.where((v) => v).length ~/ 2;

  /// What its land and a dirt road are to drive on.
  late final SurfaceInfo _land = switch (b.track.ground) {
    'snowFresh' => const SurfaceInfo(
      material: 'floor',
      finish: 'snowFresh',
      skidSet: 'snow',
      kind: SurfaceKind.snow,
    ),
    final g when g.startsWith('phSand') => const SurfaceInfo(
      material: 'floor',
      finish: 'phSand',
      skidSet: 'sand',
      kind: SurfaceKind.sand,
    ),
    final g when g.startsWith('wl') || g == 'phDirt' || g == 'phEarth' => _dirt,
    _ => _grass,
  };
  static const _dirt = SurfaceInfo(
    material: 'floor',
    finish: 'phDirt',
    skidSet: 'mud',
    kind: SurfaceKind.mud,
  );
  static const _dirtRoad = SurfaceInfo(
    material: 'ground:phDirt',
    finish: 'phDirt',
    skidSet: 'mud',
    kind: SurfaceKind.mud,
    road: true,
  );
  static const _grass = SurfaceInfo(
    material: 'floor',
    finish: 'phGrass',
    skidSet: 'turf',
    kind: SurfaceKind.turf,
  );

  /// Metres right of the road's middle, its height there, its way, its point.
  (double, double, double, double, int)? _spot(double x, double z) {
    final i = (x + design.widthM / 2).round();
    final j = (z + design.depthM / 2).round();
    if (i < 0 || j < 0 || i > nx ~/ 2 || j > nz ~/ 2) return null;
    final q = _near[j * (nx ~/ 2 + 1) + i];
    if (q < 0) return null;
    var best = double.infinity, k = 1;
    for (
      var a = math.max(1, q - 3);
      a <= math.min(road.length - 2, q + 3);
      a++
    ) {
      final dx = road[a].x - x, dz = road[a].z - z;
      if (dx * dx + dz * dz < best) {
        best = dx * dx + dz * dz;
        k = a;
      }
    }
    final a = road[k - 1], c = road[k + 1], m = road[k];
    final ux = c.x - a.x, uz = c.z - a.z;
    final l2 = ux * ux + uz * uz, l = math.sqrt(l2);
    final t = ((x - a.x) * ux + (z - a.z) * uz) / l2;
    final o = ((x - a.x) * -uz + (z - a.z) * ux) / l;
    final y = t < 0.5
        ? a.y + (m.y - a.y) * t * 2
        : m.y + (c.y - m.y) * (t * 2 - 1);
    return (o, y, ux / l, uz / l, k);
  }

  double _soil(int i, int j) {
    final q = j * nx + i;
    final v = _seen[q];
    return v.isNaN
        ? _seen[q] = soilAtGrid(design, i.toDouble(), j.toDouble())
        : v;
  }

  double _height(double x, double z) {
    final p = _spot(x, z);
    if (p != null && p.$1.abs() <= half + 0.2 && !b.way.gap(road[p.$5].s)) {
      return p.$2 + b.tilt(road[p.$5].s, p.$1);
    }
    final fx = ((x + design.widthM / 2) * 2).clamp(0.0, nx - 1.001);
    final fz = ((z + design.depthM / 2) * 2).clamp(0.0, nz - 1.001);
    final i = fx.floor(), j = fz.floor();
    final u = fx - i, v = fz - j;
    return (_soil(i, j) * (1 - u) + _soil(i + 1, j) * u) * (1 - v) +
        (_soil(i, j + 1) * (1 - u) + _soil(i + 1, j + 1) * u) * v;
  }

  @override
  bool surfaceBelow(double x, double z, double yMax, GroundHit out) {
    if (x.abs() > design.widthM / 2 || z.abs() > design.depthM / 2) {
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
      ..surface = p != null && p.$1.abs() <= half
          ? (b.way.dirt ? _dirtRoad : SurfaceInfo.plain)
          : _land;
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
    if (p == null || p.$1.abs() > half + 3) return false;
    final right = p.$1 > 0;
    final rock = _face[right]![p.$5];
    if (!rock && !_rail[right]![p.$5]) return false;
    if (yLow > p.$2 + (rock ? 3 : 0.8) || yHigh < p.$2) return false;
    final depth = p.$1.abs() + radius - (half + (rock ? 0.5 : 0.35));
    if (depth <= 0) return false;
    final side = p.$1.sign;
    // (Right of the way (ux, uz) is (-uz, ux).)
    out
      ..nx = p.$4 * side
      ..nz = -p.$3 * side
      ..depth = depth
      ..kind = WallKind.rail
      ..source = rock ? 'rock' : 'rail';
    return true;
  }
}

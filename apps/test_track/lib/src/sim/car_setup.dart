/// A car's own physics numbers, worked out once from its exported
/// [CarSpec] and the [DrivingTuning]: springs sized to the weight each
/// wheel carries, how hard the body is to turn, its drag, its shape
/// against walls and the ground.
library;

import 'dart:math' as math;

import 'car_spec.dart';
import 'drift.dart';
import 'tuning.dart';
import 'vec.dart';

class CarSetup {
  CarSetup(this.spec, this.tuning) {
    final n = spec.wheels.length;
    if (n < 3) {
      throw ArgumentError('${spec.id}: a car needs wheels (has $n)');
    }
    final g = tuning.gravity;
    mass = spec.massKg;
    com = spec.centreOfMass;

    // The weight each wheel carries standing still, from where the
    // weight is centred between the axles and the sides.
    var zf = 0.0, zr = 0.0, nf = 0, nr = 0;
    for (final w in spec.wheels) {
      if (w.front) {
        zf += w.hub.z;
        nf++;
      } else {
        zr += w.hub.z;
        nr++;
      }
    }
    if (nf == 0 || nr == 0) {
      throw ArgumentError('${spec.id}: needs front and rear wheels');
    }
    zf /= nf;
    zr /= nr;
    frontShare = ((com.z - zr) / (zf - zr)).clamp(0.15, 0.85);
    staticLoad = List.filled(n, 0);
    axleMate = List.filled(n, -1);
    for (var i = 0; i < n; i++) {
      final w = spec.wheels[i];
      final axle = [
        for (var j = 0; j < n; j++)
          if (spec.wheels[j].front == w.front) j,
      ];
      var side = 1.0 / axle.length;
      if (axle.length == 2) {
        final o = spec.wheels[axle[0] == i ? axle[1] : axle[0]];
        axleMate[i] = axle[0] == i ? axle[1] : axle[0];
        final span = w.hub.x - o.hub.x;
        if (span.abs() > 1e-6) {
          side = ((com.x - o.hub.x) / span).clamp(0.2, 0.8);
        }
      }
      staticLoad[i] = mass * g * (w.front ? frontShare : 1 - frontShare) * side;
    }

    springK = List.filled(n, 0);
    sag = List.filled(n, 0);
    droop = List.filled(n, 0);
    bumpDamper = List.filled(n, 0);
    reboundDamper = List.filled(n, 0);
    antiRollK = List.filled(n, 0);
    gripFactor = List.filled(n, 1);
    for (var i = 0; i < n; i++) {
      final w = spec.wheels[i];
      final hz = w.front ? tuning.frontBounceHz : tuning.rearBounceHz;
      final omega = 2 * math.pi * hz;
      final m = staticLoad[i] / g;
      springK[i] = m * omega * omega;
      sag[i] = g / (omega * omega);
      droop[i] = sag[i] * tuning.droopShare;
      final critical = 2 * math.sqrt(springK[i] * m);
      bumpDamper[i] = critical * tuning.bumpDamping;
      reboundDamper[i] = critical * tuning.reboundDamping;
      antiRollK[i] = axleMate[i] < 0
          ? 0
          : springK[i] * (w.front ? tuning.frontAntiRoll : tuning.rearAntiRoll);
      gripFactor[i] =
          1 +
          tuning.tyreWidthGrip *
              (w.width - tuning.referenceTyreWidth) /
              tuning.referenceTyreWidth;
    }

    final wd = spec.width, ht = spec.height, ln = spec.length;
    inertia = Vec3(
      mass / 12 * (ht * ht + ln * ln) * tuning.pitchInertia,
      mass / 12 * (wd * wd + ln * ln) * tuning.yawInertia,
      mass / 12 * (wd * wd + ht * ht) * tuning.rollInertia,
    );
    inverseInertia = Vec3(1 / inertia.x, 1 / inertia.y, 1 / inertia.z);

    power = spec.powerKw * 1000 * tuning.powerScale;
    dragK = tuning.drag * wd * ht * tuning.frontalShare;
    drift = DriftCharacter(
      spec,
      tuning,
      gripFactor.fold(0.0, (a, v) => a + v) / n,
    );
    drivenCount = spec.wheels.where((w) => w.driven).length;

    // Against walls: three circles along its length, one in each
    // corner. Against the
    // ground: the corners of its floor and its roof.
    wallRadius = wd / 2;
    final reach = math.max(0.0, ln / 2 - wallRadius);
    final mid = (spec.boundsMax.z + spec.boundsMin.z) / 2;
    final across = (spec.boundsMax.x + spec.boundsMin.x) / 2;
    // And a small one in each corner, or turned sideways the corners would
    // go into a wall the round ends only touch.
    final r = math.min(tuning.wallCorner, wallRadius);
    wallCircles = [
      for (final z in [mid + reach, mid, mid - reach])
        (x: 0.0, z: z, r: wallRadius),
      for (final z in [ln / 2 - r, r - ln / 2])
        for (final x in [wd / 2 - r, r - wd / 2])
          (x: across + x, z: mid + z, r: r),
    ];
    final x0 = spec.boundsMin.x + 0.08, x1 = spec.boundsMax.x - 0.08;
    final z0 = spec.boundsMin.z + 0.12, z1 = spec.boundsMax.z - 0.12;
    final y0 = tuning.groundClearance, y1 = spec.boundsMax.y - 0.04;
    bodyCorners = [
      for (final y in [y0, y1])
        for (final z in [z0, z1])
          for (final x in [x0, x1]) Vec3(x, y, z),
      // And its floor's middle and sides, for a car hung over an edge
      // (a ramp's side): its corners are clear of the ground there.
      for (final x in [x0, 0.0, x1]) Vec3(x, y0, mid),
    ];
  }

  final CarSpec spec;
  final DrivingTuning tuning;

  late final double mass;

  /// Where the weight is centred, in the car's own space.
  late final Vec3 com;

  /// The share of the weight on the front wheels, from [com].
  late final double frontShare;

  /// Each wheel: the load it carries standing still (newtons), its
  /// spring (N/m), how far the car's weight squeezes it, how far it can
  /// drop, its damper squeezing and stretching (N per m/s), its
  /// anti-roll bar (N/m), the other wheel of its axle (-1: none) and
  /// its tyre's grip against the reference width's.
  late final List<double> staticLoad, springK, sag, droop;
  late final List<double> bumpDamper, reboundDamper, antiRollK, gripFactor;
  late final List<int> axleMate;

  /// How hard the body is to turn about its own X (nose up and down),
  /// Y (turning) and Z (leaning), kg m², and one over each.
  late final Vec3 inertia, inverseInertia;

  /// The engine's power as driven (watts) and the air drag's factor.
  late final double power, dragK;
  late final int drivenCount;

  /// How it drifts.
  late final DriftCharacter drift;

  /// The circles that meet walls: where each one's middle is across and
  /// along the car, and its radius. First the three as wide as the car
  /// ([wallRadius]), then its corners.
  late final double wallRadius;
  late final List<({double x, double z, double r})> wallCircles;

  /// The body's corners that meet the ground, in the car's own space.
  late final List<Vec3> bodyCorners;

  /// The speed it tops out at on the level, m/s (power against drag).
  double get topSpeed => math.pow(power / dragK, 1 / 3).toDouble();
}

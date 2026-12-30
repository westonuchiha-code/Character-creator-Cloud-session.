/// Where everything happens in the first street (its plan is in
/// tool/export/lib/morning_street.dart).
library;

import 'dart:math' as math;

import '../exports/glb.dart' show Json;
import '../scene/place_view.dart' show Doorway, PlaceData;
import '../sim/hero.dart';
import '../sim/pickups.dart';
import '../sim/solids.dart';
import '../sim/street_life.dart';
import '../sim/traffic.dart';
import 'play_session.dart' show Goal;

/// The middle of the place, on the plan.
const planX = 36.0, planZ = 13.0;

/// A point of the plan, in the place.
(double, double) _at(double x, double z) => (x - planX, z - planZ);

/// The way is shown by coins.
const _coins = [
  (27.0, 60.0), (30.0, 57.6), (33.5, 57.6), // out of the gate
  (47.0, 49.8), (50.5, 49.8), (54.0, 49.8), (57.5, 49.8), // along the shops
  (59.8, 45.0), (59.8, 41.5), // the alley
  (61.5, 37.0), (63.5, 33.5), (65.7, 30.0), // the yard behind
  (65.7, 25.0), (65.7, 21.0), // out again
  (71.0, 15.8), (75.0, 13.0), (78.5, 10.8), // over the street
  (84.0, 9.6), (89.5, 6.0), (89.5, 1.0), // round the last house
  (84.0, -4.0), (80.0, -5.0), (74.0, -4.0), // through the backyards
  (68.0, -4.0), (62.0, -5.0), (56.0, -5.0), (50.0, -4.0), (44.0, -4.0), //
  (38.0, -8.0), (35.7, -14.0), (35.7, -21.0), // out to the busy street
  (31.0, -27.0), (26.0, -30.0), (21.0, -31.0), // to the gate
];

List<Pickup> streetCoins(Solids s) => [
  for (final (px, pz) in _coins)
    () {
      final (x, z) = _at(px, pz);
      return Pickup('coin', 1, x, s.floorBelow(x, z, 1.2)!.y + 0.75, z);
    }(),
];

/// The end: in through any of the school's front doors.
SchoolDoors streetEnd(PlaceData d) => SchoolDoors([
  for (final e in d.doors)
    if (e.name.startsWith('school_')) e,
]);

class SchoolDoors extends Goal {
  /// (Its own spot is the middle pair's threshold.)
  SchoolDoors(this.doors) : super(doors[0].x, doors[0].y, doors[0].z);
  final List<Doorway> doors;

  /// How far in over the threshold she is in school.
  static const inside = 0.6;

  /// The pair she is running in at, or already in through (null: none).
  /// [now]: the one it was, hers until she is well away from it.
  Doorway? at(Hero h, [Doorway? now]) {
    for (final d in doors) {
      final (deep, aside) = d.within(h.x, h.z);
      final inward = -(h.vx * math.sin(d.facing) + h.vz * math.cos(d.facing));
      if (d == now
          ? deep > -4.6 && deep < 3 && aside < 1.4
          : deep > -4 && deep < 3 && aside < 1 && inward > 2) {
        return d;
      }
    }
    return null;
  }

  @override
  bool reached(Hero h) => doors.any((d) {
    final (deep, aside) = d.within(h.x, h.z);
    return deep > inside && deep < 3 && aside < d.width / 2 + 0.3;
  });
}

/// The two ways round the block, from the file's own lanes: outside and
/// inside.
(CarPath, CarPath) roundTheBlock(PlaceData d) {
  final lanes = <String, ((double, double), (double, double))>{};
  for (final r in (d.extras['roads']! as List).cast<Json>()) {
    for (final l in (r['lanes']! as List).cast<Json>()) {
      (double, double) point(Object? p) {
        final v = (p! as List).cast<num>();
        return (v[0].toDouble(), v[2].toDouble());
      }

      final p = l['points']! as List;
      lanes[l['id']! as String] = (point(p.first), point(p.last));
    }
  }
  CarPath round(List<String> ids, double radius) =>
      CarPath.round([for (final i in ids) lanes[i]!], radius: radius);
  return (
    round(['home_f0', 'east_b0', 'next_b0', 'west_f0'], 4.5),
    round(['home_b0', 'west_b0', 'next_f0', 'east_f0'], 3),
  );
}

/// The cars there are, [heights] their own, and the last one waiting in
/// the drive beside her house.
Traffic streetTraffic(PlaceData d, List<double> heights) {
  final (outer, inner) = roundTheBlock(d);
  StreetCar on(CarPath p, double x, double z, int k) {
    final (px, pz) = _at(x, z);
    return StreetCar(p, p.nearest(px, pz), height: heights[k]);
  }

  // Out of the drive, to the right, into the near lane.
  final (dx, dz) = _at(38, 62.1);
  final (_, laneZ) = outer.at(outer.nearest(dx + 6, dz));
  const r = 3.2;
  final (ex, ez) = (dx + r, laneZ);
  final out = CarPath([
    (dx, dz + 1),
    (dx, dz),
    ...CarPath.bend(dx, laneZ, 0, -1, 1, 0, r),
  ]);
  return Traffic([
    on(outer, 16, 40, 0),
    on(inner, 84, 40, 1),
    on(outer, 60, 14, 2),
    on(inner, 24, 13, 3),
    StreetCar(out, 1, height: heights[4])
      ..then = (outer, outer.nearest(ex, ez))
      ..waiting = true,
  ]);
}

/// Near enough to the drive that the car there sets off: coming out of
/// her gate toward it.
bool nearDrive(double x, double z) {
  final (dx, dz) = _at(38, 60);
  return z < dz + 1.5 && z > dz - 9 && x < dx + 3 && x > dx - 12.5;
}

DogPack streetDogs() {
  final (x0, line) = _at(40, 44.5);
  return DogPack(
    [
      Dog(x0 + 1.75, line - 0.55, 2.4),
      Dog(x0 + 0.8, line - 0.25, 2.3),
      Dog(x0 + 2.8, line - 0.3, 2.4),
    ],
    x0: x0,
    x1: x0 + 3.5,
    line: line,
  );
}

/// On the edge of the garage's roof in the yard behind.
RoofCat streetCat(Solids s) {
  final (x, z) = _at(69.35, 33);
  return RoofCat(x, s.floorBelow(x, z, 8)!.y, z, [
    _at(62.5, 34.5),
    _at(47, 35.5),
    _at(46, 31),
  ]);
}

/// She is out of the first alley, in the yard behind.
bool catSees(double x, double z) {
  final (_, z0) = _at(0, 40.6);
  final (x0, z1) = _at(45, 29);
  return z < z0 && z > z1 && x > x0;
}

Carrier streetCarrier(Solids s) =>
    Carrier(s, [_at(68.4, 17.7), _at(60, 17.7), _at(50, 17.7), _at(44, 17.9)]);

/// He comes by as she runs down the second alley.
bool carrierGoes(double x, double z) {
  final (x0, z0) = _at(62, 30.5);
  return z < z0 && x > x0 || z < z0 - 11;
}

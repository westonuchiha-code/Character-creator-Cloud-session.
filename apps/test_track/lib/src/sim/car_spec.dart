/// A car as the driving sees it: the numbers read from its exported
/// .glb (`exports/car_export.dart` fills this in from the file's
/// `gameData` and wheel nodes; EXPORTS.md, Cars). Plain data, in the
/// export's axes: metres, +Y up, the car facing +Z with its left side
/// toward +X, its wheels standing on Y = 0 and its length centred on
/// Z = 0.
library;

import 'vec.dart';

class WheelSpec {
  const WheelSpec({
    required this.node,
    required this.hub,
    required this.radius,
    required this.width,
    required this.steers,
    required this.driven,
    required this.tread,
  });

  /// The wheel's node in the car's .glb (`wheel.front.left`).
  final String node;

  /// Its hub where the car stands still.
  final Vec3 hub;

  /// The tyre's radius and its width along the axle, metres.
  final double radius, width;

  /// The steering turns it; the engine drives it.
  final bool steers, driven;

  /// Its tread id: which skid marks it leaves (EXPORTS.md, Skid marks).
  final String tread;

  bool get front => hub.z > 0;
  bool get left => hub.x > 0;
}

class CarSpec {
  const CarSpec({
    required this.id,
    required this.name,
    required this.body,
    required this.boundsMin,
    required this.boundsMax,
    required this.massKg,
    required this.centreOfMass,
    required this.frontShare,
    required this.powerKw,
    required this.layout,
    required this.wheels,
  });

  /// The asset's id (`car_hotHatch`) and the car's name.
  final String id, name;

  /// The Car Creator body it is built on (`hotHatch`).
  final String body;

  /// The box round the car.
  final Vec3 boundsMin, boundsMax;

  /// Its kerb weight, kilograms, and where its weight is centred.
  final double massKg;
  final Vec3 centreOfMass;

  /// The share of its weight on the front wheels (0..1), as exported.
  final double frontShare;

  /// The engine's power, kilowatts.
  final double powerKw;

  /// The drivetrain's layout as exported (`FF`, `MR`, `RR`, `4WD`).
  final String layout;

  /// The wheels (front before rear is not promised: ask each).
  final List<WheelSpec> wheels;

  double get width => boundsMax.x - boundsMin.x;
  double get height => boundsMax.y - boundsMin.y;
  double get length => boundsMax.z - boundsMin.z;

  /// Metres between the front and rear axles.
  double get wheelbase {
    var f = 0.0, r = 0.0;
    var nf = 0, nr = 0;
    for (final w in wheels) {
      if (w.front) {
        f += w.hub.z;
        nf++;
      } else {
        r += w.hub.z;
        nr++;
      }
    }
    return f / (nf == 0 ? 1 : nf) - r / (nr == 0 ? 1 : nr);
  }

  /// Which wheels the engine drives, in words.
  String get drivenWheels {
    final f = wheels.any((w) => w.front && w.driven);
    final r = wheels.any((w) => !w.front && w.driven);
    return f && r ? 'all' : (f ? 'front' : (r ? 'rear' : 'none'));
  }
}

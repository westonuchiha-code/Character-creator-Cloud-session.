/// The engine bay and the underside: the engine, its intake and
/// intercooler, the dress-up (a strut brace, the battery, the radiator)
/// and what hangs under the floor (the tank, the exhaust run, the arms
/// or axles, a spare wheel, skid plates). As the kits and the interior,
/// every part reads only the body's mounts (the engine bay's box and
/// where it is, the floor's outline, the arches, the grille, the
/// exhaust's cut-out); one a body has no room for says why
/// ([CarOption.fit]).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../design.dart';
import '../mounts.dart';

T _named<T extends Enum>(List<T> values, String? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return values.first;
}

String _mm(double m) => '${(m * 1000).round()}';

/// What each body's stock engine gives (kilowatts): the same small three,
/// tuned as it leaves the factory: revvy in the sports cars, for pulling
/// from low down in the vans and the truck. (A body not here: the
/// engine's own [Engine.kw].) All of them under the turbo's.
const stockTuneKw = <String, int>{
  'roadster': 45,
  'gullwingCoupe': 44,
  'hotHatch': 41,
  'kei4x4': 38,
  'tallWagon': 36,
  'keiVan': 35,
  'retroCoupe': 34,
  'microVan': 33,
  'keiTruck': 32,
};

/// The engine. [cylinders]: 0 for a motor; [kw]: its rough power;
/// [mass]: with its gearbox, kilograms; [sound]: the class of sound a
/// game plays for it.
enum Engine {
  stockThree(
    'Stock three-cylinder',
    'A small single-cam three, across the car',
    cylinders: 3,
    cc: 660,
    kw: 37,
    mass: 105,
    power: 'economy',
    sound: 'triple',
  ),
  turboThree(
    'Twin-cam turbo three',
    'Twin cams, a turbo on the manifold',
    cylinders: 3,
    cc: 660,
    kw: 47,
    mass: 120,
    twinCam: true,
    turbo: true,
    power: 'turbo',
    sound: 'tripleTurbo',
  ),
  fourSwap(
    'Four-cylinder swap',
    'A bigger twin-cam turbo four from a larger car',
    cylinders: 4,
    cc: 1300,
    kw: 88,
    mass: 160,
    twinCam: true,
    turbo: true,
    power: 'swap',
    sound: 'fourTurbo',
  ),
  electric(
    'Electric motor',
    'A motor and its inverter, orange cables, a pack under the floor',
    cylinders: 0,
    cc: 0,
    kw: 47,
    mass: 75,
    power: 'electric',
    sound: 'electric',
  );

  const Engine(
    this.label,
    this.note, {
    required this.cylinders,
    required this.cc,
    required this.kw,
    required this.mass,
    this.twinCam = false,
    this.turbo = false,
    required this.power,
    required this.sound,
  });
  final String label, note, power, sound;
  final int cylinders, cc, kw, mass;
  final bool twinCam, turbo;
  static const slot = 'engine';
  static Engine of(CarDesign d) => _named(values, d.parts[slot]);

  bool get isElectric => this == electric;

  /// The engines with a turbo (an intercooler).
  static Set<String> get turbos => {
    for (final e in values)
      if (e.turbo) e.name,
  };

  /// The engines that burn fuel (an exhaust, an air filter).
  static Set<String> get burning => {
    for (final e in values)
      if (!e.isElectric) e.name,
  };
}

/// Where the engine's air comes in.
enum Intake {
  box('Stock box', 'A black air box with a hose'),
  pod('Pod filter', 'An open cone filter on the pipe');

  const Intake(this.label, this.note);
  final String label, note;
  static const slot = 'intake';
  static Intake of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A turbo's intercooler.
enum Intercooler {
  none('None', 'The turbo blows straight to the throttle'),
  top('Top-mount', 'A flat core over the engine'),
  front('Front-mount', 'A wide core behind the grille');

  const Intercooler(this.label, this.note);
  final String label, note;
  static const slot = 'intercooler';
  static Intercooler of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A bar between the strut towers.
enum StrutBrace {
  none('None', 'Bare strut tops'),
  bar('Strut brace', 'A polished bar across the bay');

  const StrutBrace(this.label, this.note);
  final String label, note;
  static const slot = 'strutBrace';
  static StrutBrace of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The 12 volt battery.
enum CarBattery {
  stock('Stock', 'A full-size battery'),
  race('Small race', 'A small light battery under a clamp');

  const CarBattery(this.label, this.note);
  final String label, note;
  static const slot = 'battery';
  static CarBattery of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The radiator.
enum Radiator {
  stock('Stock', 'A thin core, black tanks, a fan'),
  race('Alloy race', 'A thick bright core, polished tanks');

  const Radiator(this.label, this.note);
  final String label, note;
  static const slot = 'radiator';
  static Radiator of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Plates under the floor.
enum SkidPlates {
  none('None', 'The sump and the tank bare'),
  plates('Skid plates', 'A plate under the engine, a tray under the tank');

  const SkidPlates(this.label, this.note);
  final String label, note;
  static const slot = 'skidPlates';
  static SkidPlates of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A spare wheel under the floor.
enum SpareWheel {
  none('None', 'No spare under the floor'),
  under('Under the floor', 'A spare wheel flat in a well, on a cradle');

  const SpareWheel(this.label, this.note);
  final String label, note;
  static const slot = 'spareWheel';
  static SpareWheel of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A design's engine bay and underside choices.
class EngineSpec {
  const EngineSpec({
    this.engine = Engine.stockThree,
    this.intake = Intake.box,
    this.intercooler = Intercooler.none,
    this.brace = StrutBrace.none,
    this.battery = CarBattery.stock,
    this.radiator = Radiator.stock,
    this.skid = SkidPlates.none,
    this.spare = SpareWheel.none,
  });

  factory EngineSpec.of(CarDesign d) => EngineSpec(
    engine: Engine.of(d),
    intake: Intake.of(d),
    intercooler: Intercooler.of(d),
    brace: StrutBrace.of(d),
    battery: CarBattery.of(d),
    radiator: Radiator.of(d),
    skid: SkidPlates.of(d),
    spare: SpareWheel.of(d),
  );

  final Engine engine;
  final Intake intake;
  final Intercooler intercooler;
  final StrutBrace brace;
  final CarBattery battery;
  final Radiator radiator;
  final SkidPlates skid;
  final SpareWheel spare;

  /// The intercooler it is built with (only a turbo has one).
  Intercooler get cooler => engine.turbo ? intercooler : Intercooler.none;
}

BoxMount? _bay(CarMounts m) {
  final b = m.find(MountKind.engineBay);
  return b is BoxMount ? b : null;
}

/// The room the engines are drawn for (the Hot Hatch's bay): along the
/// car, across it, and up.
const bayLength = 0.645, bayWidth = 0.97, bayHeight = 0.37;

/// How much smaller than drawn the engine is built in the bay [b] (1:
/// full size). The three-cylinder and the motor are small enough to be
/// fitted to any body's box; a grey box's is a guess until its body is
/// modelled.
double bayScale(BoxMount b) {
  final s = b.size;
  return [
    1.0,
    s.x / bayLength,
    s.z / bayWidth,
    s.y / bayHeight,
  ].reduce(math.min);
}

/// The four-cylinder is longer than the three: it needs a bay as wide
/// as it is drawn for.
String? fitFourSwap(CarMounts m) {
  final b = _bay(m);
  if (b == null) return null;
  const wide = 0.92, long = 0.54, tall = 0.36;
  final s = b.size;
  if (s.z + 1e-9 < wide) {
    return 'Needs an engine bay ${_mm(wide)} mm wide: the four is '
        '${_mm(0.1)} mm longer than the three (here: ${_mm(s.z)} mm)';
  }
  if (s.x + 1e-9 < long) {
    return 'Needs an engine bay ${_mm(long)} mm long (here: ${_mm(s.x)} mm)';
  }
  if (s.y + 1e-9 < tall) {
    return 'Needs an engine bay ${_mm(tall)} mm tall (here: ${_mm(s.y)} mm)';
  }
  return null;
}

/// What stands on the strut towers or before the engine (a strut brace,
/// a race radiator, a front-mount intercooler) needs the engine in
/// front, under a bonnet.
String? fitFrontBay(CarMounts m) {
  final b = _bay(m);
  return b != null && b.place != EnginePlace.front
      ? 'Needs the engine in front (here: ${b.place!.label.toLowerCase()})'
      : null;
}

/// Where things hang under a floor: worked out from the mounts alone.
/// Along the car (x): the free floor between the arches, the sump under
/// the engine, the tank and a spare wheel.
class UnderPlan {
  UnderPlan._({
    required this.floorY,
    required this.halfWidth,
    required this.rearX,
    required this.frontX,
    required this.side,
    required this.sumpX,
    required this.zoneRear,
    required this.zoneFront,
    required this.driven,
    required this.place,
    required this.spareRadius,
    required this.front,
    required this.rear,
  });

  /// The plan for a body with the mounts [m] (null: it publishes no
  /// floor, engine bay or arches).
  static UnderPlan? of(CarMounts m) {
    final under = m.find(MountKind.under);
    final bay = _bay(m);
    if (under is! PanelMount || bay == null) return null;
    ArchMount? arch(Axle a) {
      for (final x in m.arches) {
        if (x.axle == a && x.side == CarSide.right) return x;
      }
      return null;
    }

    final f = arch(Axle.front), r = arch(Axle.rear);
    if (f == null || r == null) return null;
    final xs = under.outline.map((p) => p.x);
    final zs = under.outline.map((p) => p.z.abs());
    final rearX = xs.reduce(math.min), frontX = xs.reduce(math.max);
    final pipe =
        m.find(MountKind.exhaust, CarSide.left) ??
        m.find(MountKind.exhaust, CarSide.right);
    final side = pipe is PointMount && pipe.at.z > 0 ? 1.0 : -1.0;
    final sumpX = ((bay.min.x + bay.max.x) / 2).clamp(
      rearX + sumpHalf + 0.05,
      frontX - sumpHalf - 0.05,
    );
    // The free floor between the arches, less the sump where it is in
    // it (the longer side of it).
    var z0 = r.hub.x + r.archRadius + 0.04;
    var z1 = f.hub.x - f.archRadius - 0.04;
    final s0 = sumpX - sumpHalf - 0.2, s1 = sumpX + sumpHalf + 0.04;
    if (s1 > z0 && s0 < z1) {
      if (s0 - z0 >= z1 - s1) {
        z1 = s0;
      } else {
        z0 = s1;
      }
    }
    return UnderPlan._(
      floorY: under.outline.first.y,
      halfWidth: zs.reduce(math.min),
      rearX: rearX,
      frontX: frontX,
      side: side,
      sumpX: sumpX,
      zoneRear: z0,
      zoneFront: math.max(z0, z1),
      driven: bay.driven,
      place: bay.place ?? EnginePlace.front,
      spareRadius: r.wheelRadius,
      front: f,
      rear: r,
    );
  }

  /// Half the sump's length along the car.
  static const sumpHalf = 0.11;

  /// The tank's length along the car, and the gap between two things
  /// under the floor.
  static const tankLength = 0.42, gap = 0.03;

  /// The floor's height, its half width, its ends.
  final double floorY, halfWidth, rearX, frontX;

  /// The side the exhaust runs on (-1: left); the tank and the spare
  /// are on the other.
  final double side;

  /// Where the sump is (the middle of the engine), and the free floor
  /// between the arches behind or ahead of it.
  final double sumpX, zoneRear, zoneFront;
  final DrivenWheels driven;
  final EnginePlace place;

  /// A spare wheel's radius (the body's stock wheel).
  final double spareRadius;
  final ArchMount front, rear;

  /// A shaft runs down the middle of the floor to a rear axle (the
  /// engine ahead of the rear wheels, driving them).
  bool get propshaft =>
      driven == DrivenWheels.all ||
      (driven == DrivenWheels.rear &&
          (place == EnginePlace.front || place == EnginePlace.underSeat));

  /// A beam axle with a differential at this end.
  bool live(Axle a) => a == Axle.front ? driven == DrivenWheels.all : propshaft;

  double get zoneLength => zoneFront - zoneRear;

  /// The floor a spare wheel needs between the arches: its own width,
  /// the tank's, and the gaps.
  double get spareNeeds => 2 * spareRadius + tankLength + 3 * gap;
}

/// A spare lies flat under the floor between the arches, beside the
/// exhaust: it needs that much free floor, and no shaft down the
/// middle.
String? fitSpare(CarMounts m) {
  final p = UnderPlan.of(m);
  if (p == null) return 'Needs a floor';
  if (p.propshaft) {
    return 'No room: a propshaft runs down the middle of the floor '
        '(the engine ${p.place.label.toLowerCase()}, '
        '${p.driven == DrivenWheels.all ? 'four' : 'rear'}-wheel drive)';
  }
  if (p.zoneLength + 1e-9 < p.spareNeeds) {
    return 'Needs ${_mm(p.spareNeeds)} mm of flat floor between the arches '
        '(here: ${_mm(p.zoneLength)} mm)';
  }
  return null;
}

/// A drivetrain's letters: engine place, driven wheels.
String driveLayout(EnginePlace place, DrivenWheels driven) {
  if (driven == DrivenWheels.all) return '4WD';
  return switch ((place, driven)) {
    (EnginePlace.front, DrivenWheels.front) => 'FF',
    (EnginePlace.front, _) => 'FR',
    (EnginePlace.rear, _) => 'RR',
    _ => 'MR',
  };
}

/// What a game needs to know about a car's drivetrain, engine and
/// weight: labels and estimates, no physics. [size]: the body's length,
/// height and width; [lift]: its ride height over stock; [add]: what
/// the other choices weigh (a cage), kilograms; [body]: the car body's id,
/// for its stock engine's tune.
Map<String, Object?> engineGameData(
  EngineSpec s,
  CarMounts m, {
  required Vector3 size,
  double lift = 0,
  double add = 0,
  String exhaust = 'stock',
  String? body,
}) {
  final bay = _bay(m);
  final plan = UnderPlan.of(m);
  final place = bay?.place ?? EnginePlace.front;
  final driven = bay?.driven ?? DrivenWheels.front;
  final e = s.engine;
  // Rough power: an intercooler helps a turbo, a pod filter a little.
  final kw =
      (e == Engine.stockThree ? stockTuneKw[body] ?? e.kw : e.kw) +
      switch (s.cooler) {
        Intercooler.none => 0,
        Intercooler.top => 4,
        Intercooler.front => 7,
      } +
      (s.intake == Intake.pod && !e.isElectric ? 1 : 0);
  // Weights, kilograms, each where it is: the shell (by its size), the
  // engine in its bay, the tank or the pack under the floor.
  final shell = 88.0 * size.x * size.y * size.z + add;
  final parts = <(double, Vector3)>[
    (shell, Vector3(-0.02 * size.x, 0.36 * size.y, 0)),
  ];
  if (bay != null) {
    parts.add((
      e.mass.toDouble(),
      Vector3(
        (bay.min.x + bay.max.x) / 2,
        bay.min.y + 0.4 * bay.size.y,
        (bay.min.z + bay.max.z) / 2,
      ),
    ));
  }
  if (plan != null) {
    final mid = Vector3(
      (plan.zoneRear + plan.zoneFront) / 2,
      plan.floorY,
      e.isElectric ? 0 : -plan.side * 0.25,
    );
    parts.add((e.isElectric ? 160 : 28, mid));
    if (s.spare == SpareWheel.under) parts.add((12, mid));
    if (s.skid == SkidPlates.plates) {
      parts.add((14, Vector3(plan.sumpX, plan.floorY, 0)));
    }
  }
  parts.add((
    s.battery == CarBattery.race ? 5 : 12,
    bay == null
        ? Vector3.zero()
        : Vector3(bay.max.x, bay.min.y + 0.1, bay.min.z * 0.8),
  ));
  var mass = 0.0;
  final at = Vector3.zero();
  for (final (kg, p) in parts) {
    mass += kg;
    at.x += kg * p.x;
    at.y += kg * p.y;
    at.z += kg * p.z;
  }
  at.scale(1 / mass);
  double r3(double v) => (v * 1000).round() / 1000;
  final fx = plan?.front.hub.x, rx = plan?.rear.hub.x;
  return {
    'drivetrain': {
      'layout': driveLayout(place, driven),
      'driven': driven.name,
      'enginePlace': place.name,
      'engineAcross': place == EnginePlace.front && driven != DrivenWheels.rear,
      'gearbox': e.isElectric ? 'singleSpeed' : 'manual',
    },
    'engine': {
      'id': e.name,
      'kind': e.isElectric ? 'electric' : 'petrol',
      'cylinders': e.cylinders,
      'displacementCc': e.cc,
      'cams': e.isElectric ? 0 : (e.twinCam ? 2 : 1),
      'aspiration': e.isElectric ? 'none' : (e.turbo ? 'turbo' : 'natural'),
      'intercooler': s.cooler.name,
      'intake': e.isElectric ? 'none' : s.intake.name,
      'powerClass': e.power,
      'powerKw': kw,
      'soundClass': e.sound,
      'exhaust': e.isElectric ? 'none' : exhaust,
      if (bay != null)
        'bay': {
          'min': [bay.min.x, r3(bay.min.y + lift), bay.min.z],
          'max': [bay.max.x, r3(bay.max.y + lift), bay.max.z],
        },
    },
    'mass': {
      'estimate': true,
      'kerbKg': (mass / 5).round() * 5,
      'centre': [r3(at.x), r3(at.y + lift), r3(at.z)],
      if (fx != null && rx != null && fx != rx)
        'frontShare': r3(((at.x - rx) / (fx - rx)).clamp(0.0, 1.0)),
    },
  };
}

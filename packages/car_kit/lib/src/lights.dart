/// Which of a car's lamps are on: a view state (in [CarPose], never in
/// the design), and what each lamp piece is. A lamp shows its unlit look
/// from the car's page, or its lit look from the lit page (made once,
/// beside it: `CarModel.litPage`); nothing is painted or uploaded when a
/// light changes.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'design.dart';

/// T of [values] named [name] ([values]' first if none is).
T _named<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return values.first;
}

/// The headlamps' switch.
enum Beam {
  off('Off'),

  /// Side lights: the tails and the dials, no headlamps.
  parking('Parking'),
  low('Low beam'),
  high('High beam');

  const Beam(this.label);
  final String label;
}

/// The indicators' stalk.
enum Indicate {
  off('Off'),
  left('Left'),
  right('Right'),
  hazard('Hazard');

  const Indicate(this.label);
  final String label;
}

/// What a lamp piece does.
enum LampKind {
  /// A headlamp's main beam (on low and high).
  head,

  /// A lamp that lights on high beam only (a twin set's inner lamp).
  high,

  /// An indicator (front or rear).
  indicator,

  /// A tail lamp: dim with the lights on, bright on the brakes.
  tail,
  reverse,
  fog,

  /// A lamp on the roof (a light bar, a rally rack).
  roof,

  /// The dials, a screen: backlit with the lights on.
  dash,

  /// An underglow tube.
  glow,

  /// The under-dash glow.
  dashGlow,

  /// A taxi's roof sign (parts/service.dart).
  sign,

  /// A patrol car's beacon: a light bar's half (by its side) or a single
  /// beacon (the middle).
  beacon,

  /// A taxi's fare meter: its display.
  meter,
}

/// A lamp piece: what it does, on which side (-1 left, 0 middle, 1
/// right).
class CarLamp {
  const CarLamp(this.kind, [this.side = 0]);
  final LampKind kind;
  final int side;

  /// The lamp a piece called [name] is (null: it is none). Lamp pieces
  /// are named by what they do: `light.head.<side>` (a main beam, its
  /// `.high` and `.ind` parts), `light.tail.<side>` (`.ind`, `.rev`),
  /// `light.corner.<side>` (an indicator in the bumper's corner),
  /// `light.day.<side>`, `light.strip` and `light.bar` (show lamps),
  /// `light.fog.<side>`, `light.pods`, `light.roof`, `dials` (a body's
  /// own dash), `dash.dials`, `glow.<where>`, `glow.dash`, `light.sign`,
  /// `light.beacon` and `light.beacon.<side>`, `light.meter`.
  static CarLamp? of(String name) {
    final p = name.split('.');
    int side() => p.length > 2
        ? switch (p[2]) {
            'right' => 1,
            'left' => -1,
            _ => 0,
          }
        : 0;
    final last = p.last;
    if (p.first == 'glow') {
      if (p.length > 1 && p[1] == 'ground') return null;
      return CarLamp(
        p.length > 1 && p[1] == 'dash' ? LampKind.dashGlow : LampKind.glow,
      );
    }
    if (name == 'dials' || (p.first == 'dash' && last == 'dials')) {
      return const CarLamp(LampKind.dash);
    }
    if (p.first != 'light' || p.length < 2) return null;
    switch (p[1]) {
      case 'head':
        return CarLamp(switch (last) {
          'high' => LampKind.high,
          'ind' => LampKind.indicator,
          _ => LampKind.head,
        }, side());
      case 'tail':
        return CarLamp(switch (last) {
          'ind' => LampKind.indicator,
          'rev' => LampKind.reverse,
          _ => LampKind.tail,
        }, side());
      case 'corner':
        return CarLamp(LampKind.indicator, side());
      // (Day lights at the headlamps, a strip across the nose: lit with
      // the headlamps. A bar across the tail: a tail lamp.)
      case 'day':
        return CarLamp(LampKind.head, side());
      case 'strip':
        return const CarLamp(LampKind.head);
      case 'bar':
        return const CarLamp(LampKind.tail);
      case 'fog' || 'pods':
        return CarLamp(LampKind.fog, side());
      case 'roof':
        return const CarLamp(LampKind.roof);
      case 'sign':
        return const CarLamp(LampKind.sign);
      case 'beacon':
        return CarLamp(LampKind.beacon, side());
      case 'meter':
        return const CarLamp(LampKind.meter);
      // (Fairy lights in the back: lit with the dials.)
      case 'fairy':
        return const CarLamp(LampKind.dash);
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is CarLamp && other.kind == kind && other.side == side;

  @override
  int get hashCode => Object.hash(kind, side);

  @override
  String toString() => 'CarLamp(${kind.name}, $side)';
}

/// The light a lamp throws on the world round it, for a game's spotlight
/// (or its point light, all round): how far, how wide, how strong and
/// how far it dips under level. Suggestions, on the scale of engine3d's
/// `SpotLight` and a room's lights: a game turns them up or down.
class LampBeam {
  const LampBeam(
    this.range,
    this.inner,
    this.cone, {
    this.strength = 1,
    this.dip = 0,
  });

  /// Metres it reaches.
  final double range;

  /// Degrees from its middle: whole to [inner], fading to nothing at
  /// [cone] (180: all round).
  final double inner, cone;
  final double strength;

  /// Degrees under level it is aimed.
  final double dip;

  /// The beam of the lamp piece [name], a [kind] lamp ([brake]: a tail
  /// lamp on the brakes; [main]: a headlamp on high beam). Null: it
  /// lights nothing outside the car (its dials, its meter).
  static LampBeam? of(
    LampKind kind,
    String name, {
    bool brake = false,
    bool main = false,
  }) {
    final part = name.split('.').elementAtOrNull(1);
    return switch (kind) {
      // (Diodes, a halo ring, a strip across the nose: a soft glow.)
      LampKind.head when part != 'head' => const LampBeam(
        5,
        45,
        75,
        strength: 0.35,
        dip: 10,
      ),
      LampKind.head when main => const LampBeam(
        55,
        12,
        20,
        strength: 2.8,
        dip: 2,
      ),
      // (Strong: it meets a flat road at a graze, where little shows.)
      LampKind.head => const LampBeam(28, 14, 24, strength: 1.6, dip: 5),
      LampKind.high => const LampBeam(60, 9, 16, strength: 2.8, dip: 1.5),
      LampKind.indicator => const LampBeam(4, 45, 75, strength: 0.6, dip: 10),
      LampKind.tail when brake => const LampBeam(
        6,
        40,
        70,
        strength: 0.8,
        dip: 10,
      ),
      LampKind.tail => const LampBeam(3, 40, 70, strength: 0.3, dip: 10),
      LampKind.reverse => const LampBeam(8, 30, 50, strength: 0.8, dip: 15),
      // (Rally pods are driving lamps: far and narrow.)
      LampKind.fog when part == 'pods' => const LampBeam(
        50,
        10,
        18,
        strength: 3,
        dip: 3,
      ),
      LampKind.fog => const LampBeam(14, 28, 42, strength: 1.6, dip: 9),
      LampKind.roof => const LampBeam(55, 12, 22, strength: 3, dip: 6),
      LampKind.glow => const LampBeam(1.6, 60, 80, strength: 0.8, dip: 90),
      LampKind.sign => const LampBeam(3, 180, 180, strength: 0.4),
      LampKind.beacon => const LampBeam(14, 180, 180),
      LampKind.dash || LampKind.dashGlow || LampKind.meter => null,
    };
  }

  /// Which way it is aimed, for a lamp whose face looks along [face]: a
  /// lamp is set level in its housing however its glass is raked, so
  /// straight out the way it faces along the ground, [dip] degrees down;
  /// [ahead]: along the car (the model's x), not off to a side.
  Vector3 aim(Vector3 face, {bool ahead = false}) {
    if (dip >= 90) return Vector3(0, -1, 0);
    var flat = Vector3(face.x, 0, ahead ? 0 : face.z);
    if (flat.length < 1e-3) flat = Vector3(face.x < 0 ? -1 : 1, 0, 0);
    flat.normalize();
    final a = dip * math.pi / 180;
    return flat * math.cos(a) + Vector3(0, -math.sin(a), 0);
  }
}

/// How bright a lamp is: off (its unlit look), or lit at a level (the
/// lit page's look, darkened by [shade]).
enum LampLevel {
  off(0),

  /// A tail lamp with the lights on (the brakes are brighter).
  dim(0.6),

  /// A headlamp on low beam (high is brighter).
  low(0.84),
  full(1);

  const LampLevel(this.shade);
  final double shade;
}

/// Which lights are on. Plain data: a game sets it each time a switch
/// moves (an indicator's [blink] twice a second); the car swaps each
/// lamp between two looks made once, so nothing is uploaded a frame.
class CarLights {
  const CarLights({
    this.beam = Beam.off,
    this.brake = false,
    this.reverse = false,
    this.indicate = Indicate.off,
    this.blink = true,
    this.fogs = false,
    this.roof = false,
    this.dials = false,
    this.glow = false,
    this.sign = false,
    this.meter = false,
    this.beacon = false,
    this.beaconLeft = true,
    this.beaconRight = true,
  });

  /// Everything off.
  static const off = CarLights();

  /// Low beam, the tails and the dials.
  static const night = CarLights(beam: Beam.low);

  final Beam beam;
  final bool brake, reverse;
  final Indicate indicate;

  /// The indicators' flash: on (true) or between flashes.
  final bool blink;

  /// The fog lamps (any on the bumper) and the roof lamps.
  final bool fogs, roof;

  /// The dials lit with the lights off (the ignition on).
  final bool dials;

  /// The underglow and the under-dash glow (where the car has them).
  final bool glow;

  /// A taxi's roof sign lit, and its fare meter's display on.
  final bool sign, meter;

  /// A patrol car's beacons on. Steady: both halves ([beaconLeft],
  /// [beaconRight]) lit; flashing: a game sets the halves each step of
  /// the flash pattern (`BeaconPattern.lights`; in the car's file:
  /// EXPORTS.md, Cars: Taxi and patrol parts). A single beacon in the
  /// middle goes with [beaconLeft].
  final bool beacon, beaconLeft, beaconRight;

  /// How bright [lamp] is.
  LampLevel level(CarLamp lamp) {
    final on = beam != Beam.off;
    final lit = beam == Beam.low || beam == Beam.high;
    bool flashing(int side) =>
        blink &&
        (indicate == Indicate.hazard ||
            (indicate == Indicate.left && side < 0) ||
            (indicate == Indicate.right && side > 0));
    LampLevel when(bool b) => b ? LampLevel.full : LampLevel.off;
    return switch (lamp.kind) {
      LampKind.head =>
        !lit
            ? LampLevel.off
            : beam == Beam.high
            ? LampLevel.full
            : LampLevel.low,
      LampKind.high => when(beam == Beam.high),
      LampKind.indicator => when(flashing(lamp.side)),
      LampKind.tail =>
        brake
            ? LampLevel.full
            : on
            ? LampLevel.dim
            : LampLevel.off,
      LampKind.reverse => when(reverse),
      LampKind.fog => when(fogs),
      LampKind.roof => when(roof),
      LampKind.dash => when(on || dials),
      LampKind.glow || LampKind.dashGlow => when(glow),
      LampKind.sign => when(sign),
      LampKind.meter => when(meter),
      LampKind.beacon => when(
        beacon && (lamp.side > 0 ? beaconRight : beaconLeft),
      ),
    };
  }

  CarLights copyWith({
    Beam? beam,
    bool? brake,
    bool? reverse,
    Indicate? indicate,
    bool? blink,
    bool? fogs,
    bool? roof,
    bool? dials,
    bool? glow,
    bool? sign,
    bool? meter,
    bool? beacon,
    bool? beaconLeft,
    bool? beaconRight,
  }) => CarLights(
    beam: beam ?? this.beam,
    brake: brake ?? this.brake,
    reverse: reverse ?? this.reverse,
    indicate: indicate ?? this.indicate,
    blink: blink ?? this.blink,
    fogs: fogs ?? this.fogs,
    roof: roof ?? this.roof,
    dials: dials ?? this.dials,
    glow: glow ?? this.glow,
    sign: sign ?? this.sign,
    meter: meter ?? this.meter,
    beacon: beacon ?? this.beacon,
    beaconLeft: beaconLeft ?? this.beaconLeft,
    beaconRight: beaconRight ?? this.beaconRight,
  );

  Map<String, Object?> toJson() => {
    'beam': beam.name,
    'brake': brake,
    'reverse': reverse,
    'indicate': indicate.name,
    'blink': blink,
    'fogs': fogs,
    'roof': roof,
    'dials': dials,
    'glow': glow,
    // (Left out while off: a state saved before them reads the same.)
    if (sign) 'sign': true,
    if (meter) 'meter': true,
    if (beacon) ...{
      'beacon': true,
      'beaconLeft': beaconLeft,
      'beaconRight': beaconRight,
    },
  };

  /// Reads what [toJson] writes; anything missing or unknown is off.
  factory CarLights.fromJson(Object? j) {
    final m = j is Map ? j : const {};
    bool flag(String k, [bool or = false]) => m[k] is bool ? m[k] as bool : or;
    return CarLights(
      beam: _named(Beam.values, m['beam']),
      brake: flag('brake'),
      reverse: flag('reverse'),
      indicate: _named(Indicate.values, m['indicate']),
      blink: flag('blink', true),
      fogs: flag('fogs'),
      roof: flag('roof'),
      dials: flag('dials'),
      glow: flag('glow'),
      sign: flag('sign'),
      meter: flag('meter'),
      beacon: flag('beacon'),
      beaconLeft: flag('beaconLeft', true),
      beaconRight: flag('beaconRight', true),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CarLights &&
      other.beam == beam &&
      other.brake == brake &&
      other.reverse == reverse &&
      other.indicate == indicate &&
      other.blink == blink &&
      other.fogs == fogs &&
      other.roof == roof &&
      other.dials == dials &&
      other.glow == glow &&
      other.sign == sign &&
      other.meter == meter &&
      other.beacon == beacon &&
      other.beaconLeft == beaconLeft &&
      other.beaconRight == beaconRight;

  @override
  int get hashCode => Object.hash(
    beam,
    brake,
    reverse,
    indicate,
    blink,
    fogs,
    roof,
    dials,
    glow,
    sign,
    meter,
    beacon,
    beaconLeft,
    beaconRight,
  );
}

/// The underglow: tubes under the sills (and across the ends), a soft
/// patch of its light on the ground.
enum Underglow {
  none('None', ''),
  sides('Sides', 'A tube under each sill'),
  full('Full', 'Tubes under the sills and across both ends');

  const Underglow(this.label, this.note);
  final String label, note;
  static const slot = 'underglow';
  static Underglow of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A glow tube under the dash, lighting the footwells.
enum DashGlow {
  none('None', ''),
  on('Under-dash glow', 'A tube under the dash, lighting the footwells');

  const DashGlow(this.label, this.note);
  final String label, note;
  static const slot = 'dashGlow';
  static DashGlow of(CarDesign d) => _named(values, d.parts[slot]);
}

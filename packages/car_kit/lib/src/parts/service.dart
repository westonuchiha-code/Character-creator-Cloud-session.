/// Taxi and patrol parts: what stands on the roof (a taxi's sign, a
/// patrol car's light bar or beacon) and a taxi's fare meter on the
/// dash. As the roof racks, every roof part reads only the body's roof
/// mount (the meter: the cabin mount), so it goes on every body; the
/// marks on them are made up (no force's, no company's). What a game
/// switches (the sign lit, the beacons off, steady or flashing) is in
/// [CarLights]; how a flash goes is data ([BeaconPattern]).
library;

import '../design.dart';
import '../lights.dart';
import '../mounts.dart';
import 'aero.dart' show RoofRack;

T _named<T extends Enum>(List<T> values, String? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return values.first;
}

/// What a taxi or a patrol car carries on its roof.
enum RoofSign {
  none('None', ''),
  taxiLantern(
    'Taxi lantern',
    'A wide lantern sign across the roof, its mark front and back',
  ),
  taxiGlobe('Taxi globe', 'A round lamp on a collar, a band round it'),
  patrolBar(
    'Patrol light bar',
    'Two long lenses and a siren speaker between them, on a raised stand',
  ),
  patrolVee(
    'Swept light bar',
    'The light bar with its lenses swept back from the speaker',
  ),
  beacon('Beacon', 'One round beacon on a magnet foot, over the driver');

  const RoofSign(this.label, this.note);
  final String label, note;
  static const slot = 'roofSign';
  static RoofSign of(CarDesign d) => _named(values, d.parts[slot]);

  bool get isTaxi => this == taxiLantern || this == taxiGlobe;
  bool get isPatrol => this == patrolBar || this == patrolVee || this == beacon;

  /// A light bar: two lenses, flashed a side at a time.
  bool get isBar => this == patrolBar || this == patrolVee;

  /// The flash pattern its beacons start with (the game data's
  /// 'pattern'; a game may pick any of [BeaconPattern.all]).
  BeaconPattern get pattern =>
      isBar ? BeaconPattern.alternate : BeaconPattern.sweep;
}

/// The least flat roof a sign or a bar stands on, across the car and
/// along it.
const signRoomAcross = 0.3, signRoomAlong = 0.3;

/// A sign or a bar stands on the roof's flat middle.
String? fitRoofSign(CarMounts m) {
  final r = m.find(MountKind.roof);
  if (r is! PanelMount) return 'Needs a roof';
  var x0 = double.infinity, x1 = -double.infinity, half = double.infinity;
  for (final p in r.outline) {
    if (p.x < x0) x0 = p.x;
    if (p.x > x1) x1 = p.x;
    if (p.z > 0 && p.z < half) half = p.z;
  }
  String mm(double v) => '${(v * 1000).round()}';
  if (2 * half + 1e-9 < signRoomAcross) {
    return 'Needs a flat roof at least ${mm(signRoomAcross)} mm wide '
        '(this one: ${mm(2 * half)} mm)';
  }
  if (x1 - x0 + 1e-9 < signRoomAlong) {
    return 'Needs a flat roof at least ${mm(signRoomAlong)} mm long '
        '(this one: ${mm(x1 - x0)} mm)';
  }
  return null;
}

/// A taxi's fare meter.
enum FareMeter {
  none('None', ''),
  dash(
    'Fare meter',
    'A meter on the dash before the passenger, turned to the driver',
  );

  const FareMeter(this.label, this.note);
  final String label, note;
  static const slot = 'fareMeter';
  static FareMeter of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A fare meter's display, lit (its digits' colour).
const meterGlow = 0xFFFF6A30;

/// A sign or a bar takes the roof rack's place.
String? roofSignCombo(CarDesign d) {
  final rack = RoofRack.of(d);
  return rack == RoofRack.none
      ? null
      : 'The ${rack.label.toLowerCase()} is in its place: take it off first';
}

/// A design's taxi and patrol choices, and their colours: the sign's
/// lens and its mark, the beacons' lenses (a bar's left half and a
/// single beacon in [beacon], a bar's right half in [beacon2]).
class ServiceSpec {
  const ServiceSpec({
    this.roof = RoofSign.none,
    this.meter = FareMeter.none,
    this.crest = 'none',
    this.sign = signStart,
    this.signMark = signMarkStart,
    this.beacon = beaconStart,
    this.beacon2 = beaconStart,
    this.frontLamps = false,
  });

  factory ServiceSpec.of(CarDesign d) => ServiceSpec(
    roof: RoofSign.of(d),
    meter: FareMeter.of(d),
    crest: d.parts[crestSlot] ?? 'none',
    sign: 0xFF000000 | (d.colors['sign'] ?? signStart),
    signMark: 0xFF000000 | (d.colors['signMark'] ?? signMarkStart),
    beacon: 0xFF000000 | (d.colors['beacon'] ?? beaconStart),
    beacon2: 0xFF000000 | (d.colors['beacon2'] ?? beaconStart),
    frontLamps: d.parts['noseStrip'] == 'redLamps',
  );

  static const signStart = 0xFFF2D640, signMarkStart = 0xFF202226;
  static const beaconStart = 0xFFD8201C;

  final RoofSign roof;
  final FareMeter meter;

  /// The doors' crest ('none': none; paint/service_crests.dart).
  final String crest;
  final int sign, signMark, beacon, beacon2;

  /// The door crest's slot (the livery's [StickerSlots.crest]).
  static const crestSlot = 'doorCrest';

  bool get hasMeter => meter != FareMeter.none;

  /// Red lamps on the nose (a fire or rescue van's), lit as beacons.
  final bool frontLamps;

  /// The flash pattern the beacons start with: the roof's, or side to
  /// side for the nose's red lamps alone.
  BeaconPattern get pattern =>
      roof.isPatrol ? roof.pattern : BeaconPattern.alternate;

  bool get isNone =>
      roof == RoofSign.none && !hasMeter && crest == 'none' && !frontLamps;
}

/// How a patrol car's beacons flash: [steps], each [stepMs] long, round
/// and round; a step says which halves are lit (a single beacon goes
/// with the left).
class BeaconPattern {
  const BeaconPattern(this.id, this.label, this.stepMs, this.steps);
  final String id, label;
  final int stepMs;

  /// Each step: (left lit, right lit).
  final List<(bool, bool)> steps;

  /// Side to side, a slow wig-wag.
  static const alternate = BeaconPattern('alternate', 'Side to side', 280, [
    (true, false),
    (false, true),
  ]);

  /// Two quick flashes a side.
  static const doubleFlash = BeaconPattern('double', 'Double flash', 70, [
    (true, false),
    (false, false),
    (true, false),
    (false, false),
    (false, true),
    (false, false),
    (false, true),
    (false, false),
  ]);

  /// Both halves together, on and off.
  static const together = BeaconPattern('together', 'Together', 240, [
    (true, true),
    (false, false),
  ]);

  /// A turning beacon's sweep: on, a short dark.
  static const sweep = BeaconPattern('sweep', 'Sweep', 150, [
    (true, false),
    (true, true),
    (false, true),
    (false, false),
  ]);

  static const all = [alternate, doubleFlash, together, sweep];

  /// The pattern called [id] (null: none is).
  static BeaconPattern? byId(String? id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// How long one round takes (milliseconds).
  int get roundMs => stepMs * steps.length;

  /// The step at [ms] since the flashing began.
  (bool, bool) at(int ms) => steps[(ms ~/ stepMs) % steps.length];

  /// [lights] with the beacons as they are at [ms] since the flashing
  /// began.
  CarLights lights(CarLights lights, int ms) {
    final (l, r) = at(ms);
    return lights.copyWith(beacon: true, beaconLeft: l, beaconRight: r);
  }

  Map<String, Object?> toJson() => {
    'label': label,
    'stepMs': stepMs,
    // (Each step: left, right; 1 lit.)
    'steps': [
      for (final (l, r) in steps) [l ? 1 : 0, r ? 1 : 0],
    ],
  };
}

/// What a game needs to know of [s]'s parts on a car whose lamp pieces
/// are named [lamps] (JSON; null: it has none): the sign's lamp and
/// colours; the beacons' lamps by side, their colours, the modes a game
/// may set and the flash patterns; the fare meter's lamp; the doors'
/// crest (EXPORTS.md, Cars: Taxi and patrol parts).
Map<String, Object?>? serviceGameData(ServiceSpec s, Iterable<String> lamps) {
  if (s.isNone) return null;
  final sign = [
    for (final n in lamps)
      if (CarLamp.of(n)?.kind == LampKind.sign) n,
  ];
  List<String> beacons(int side) => [
    for (final n in lamps)
      if (CarLamp.of(n) case CarLamp(kind: LampKind.beacon, side: final at))
        if (at == side) n,
  ];
  final left = beacons(-1), right = beacons(1), middle = beacons(0);
  final meter = [
    for (final n in lamps)
      if (CarLamp.of(n)?.kind == LampKind.meter) n,
  ];
  return {
    'roof': s.roof.name,
    // (A meter with a patrol car's lights: the lights say what it is. A
    // crest alone does not say.)
    if (s.roof.isPatrol)
      'role': 'patrol'
    else if (s.roof.isTaxi || s.hasMeter)
      'role': 'taxi',
    if (s.crest != 'none') 'crest': s.crest,
    if (meter.isNotEmpty)
      'meter': {
        'nodes': meter,
        'color': meterGlow,
        // (Running or not is the game's.)
        'states': ['off', 'lit'],
      },
    if (sign.isNotEmpty)
      'sign': {
        'nodes': sign,
        'color': s.sign,
        'mark': s.signMark,
        // (Lit or not is the game's: for hire, hired, off duty.)
        'states': ['off', 'lit'],
      },
    if (left.isNotEmpty || right.isNotEmpty || middle.isNotEmpty)
      'beacon': {
        'nodes': {
          if (left.isNotEmpty) 'left': left,
          if (right.isNotEmpty) 'right': right,
          // (A single beacon: lit with a pattern's left.)
          if (middle.isNotEmpty) 'middle': middle,
        },
        'colors': {
          if (left.isNotEmpty || middle.isNotEmpty) 'left': s.beacon,
          if (right.isNotEmpty) 'right': s.beacon2,
        },
        'modes': ['off', 'steady', 'flash'],
        'pattern': s.pattern.id,
        'patterns': {for (final p in BeaconPattern.all) p.id: p.toJson()},
      },
  };
}

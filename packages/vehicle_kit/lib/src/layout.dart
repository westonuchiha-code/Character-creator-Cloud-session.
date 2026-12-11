/// Where everything of a vehicle goes, worked out from its chassis, its
/// body and its seats before anything is built. The chassis gives a
/// [Mount] (the body's footprint, its base and the cockpit) and its
/// running gear; every body is built to the mount, so any body fits any
/// chassis. (A plane or a hover chassis later: a new [ChassisSpec] with
/// its own running gear and the same kind of mount.)
library;

import 'dart:math' as math;

import 'design.dart';

/// What a chassis rides on.
enum Gear {
  /// Four wheels on axles or springs.
  wheels,

  /// A floating hull (no wheels; a prop at the back).
  hull,
}

/// A chassis: its size and its running gear. Metres; the vehicle lies
/// along X with its front at +X, +Y up.
class ChassisSpec {
  const ChassisSpec({
    required this.id,
    required this.length,
    required this.deckY,
    required this.minHalfW,
    required this.hipX,
    required this.travel,
    required this.mass,
    this.gear = Gear.wheels,
    this.wheelR = 0,
    this.wheelW = 0,
    this.axleX = 0,
    this.frameT = 0.04,
    this.frameHalfW = 0.3,
    this.springs = false,
    this.keelY = 0,
  });
  final String id;
  final Gear gear;

  /// The body's length on it, and the top of its deck (the body's base).
  final double length, deckY;

  /// The body's least half width.
  final double minHalfW;

  /// Where a driver's hips go along X.
  final double hipX;

  /// Suspension travel (a hint for games) and mass (kg, a hint).
  final double travel, mass;
  final double wheelR, wheelW, axleX;

  /// The frame plate under the body: thickness and half width.
  final double frameT, frameHalfW;

  /// Coil springs between the arms and the deck.
  final bool springs;

  /// A hull's lowest point (the keel), below the waterline at Y = 0.
  final double keelY;
}

const chassisSpecs = <String, ChassisSpec>{
  'kart': ChassisSpec(
    id: 'kart',
    length: 2.0,
    // (Above the axles' arms.)
    deckY: 0.2,
    minHalfW: 0.5,
    hipX: -0.22,
    travel: 0.02,
    mass: 160,
    wheelR: 0.17,
    wheelW: 0.16,
    axleX: 0.7,
    frameT: 0.04,
    frameHalfW: 0.3,
  ),
  'car': ChassisSpec(
    id: 'car',
    length: 2.4,
    deckY: 0.36,
    minHalfW: 0.6,
    hipX: -0.2,
    travel: 0.12,
    mass: 650,
    wheelR: 0.27,
    wheelW: 0.2,
    axleX: 0.86,
    frameT: 0.05,
    frameHalfW: 0.42,
    springs: true,
  ),
  'monster': ChassisSpec(
    id: 'monster',
    length: 2.6,
    deckY: 0.98,
    minHalfW: 0.66,
    hipX: -0.25,
    travel: 0.35,
    mass: 1600,
    wheelR: 0.52,
    wheelW: 0.4,
    axleX: 0.98,
    frameT: 0.1,
    frameHalfW: 0.4,
    springs: true,
  ),
  'boat': ChassisSpec(
    id: 'boat',
    gear: Gear.hull,
    length: 2.6,
    deckY: 0.14,
    minHalfW: 0.68,
    hipX: -0.3,
    travel: 0,
    mass: 450,
    keelY: -0.24,
  ),
};

/// Where a body goes on its chassis: its footprint ([x0]..[x1], at most
/// [halfW] each side), its base, and the cockpit cut into it (the seats
/// go on its floor).
class Mount {
  Mount({
    required this.x0,
    required this.x1,
    required this.halfW,
    required this.baseY,
    required this.floorY,
    required this.ck0,
    required this.ck1,
    required this.ckHalfW,
    required this.hipX,
    required this.seatZ,
  });
  final double x0, x1, halfW, baseY, floorY;
  final double ck0, ck1, ckHalfW, hipX;

  /// The middle of each seat across (the driver's first: on the left).
  final List<double> seatZ;

  double get length => x1 - x0;

  /// The top of the seat cushions.
  double get cushionY => floorY + cushion;

  /// The underside of any roof: clears the tallest seated head.
  double get roofY => cushionY + headroom;

  /// Where the driver's steering wheel is: its hub.
  double get steerX => hipX + 0.42;
  double get steerY => cushionY + 0.38;

  /// How thick the seat cushion is, and the room above it for a head.
  static const cushion = 0.075, headroom = 1.04;

  /// How far the seated hips' joint is above the cushion.
  static const hipLift = 0.05;
}

/// The mount of [chassis] for a design with [seats] seats.
Mount mountFor(ChassisSpec chassis, int seats) {
  final ckHalfW = seats >= 2 ? 0.48 : 0.27;
  final halfW = math.max(chassis.minHalfW, ckHalfW + 0.12);
  final baseY = chassis.deckY + 0.004;
  return Mount(
    x0: -chassis.length / 2,
    x1: chassis.length / 2,
    halfW: halfW,
    baseY: baseY,
    floorY: baseY + 0.03,
    ck0: chassis.hipX - 0.27,
    ck1: chassis.hipX + 0.72,
    ckHalfW: ckHalfW,
    hipX: chassis.hipX,
    seatZ: seats >= 2 ? const [-0.24, 0.24] : const [0.0],
  );
}

/// The chassis spec of [d] (the kart's if unknown).
ChassisSpec chassisOf(VehicleDesign d) =>
    chassisSpecs[d.chassis] ?? chassisSpecs['kart']!;

int seatsOf(VehicleDesign d) => d.part('seats', '1') == '2' ? 2 : 1;

/// Where the wheels' middles are across (each side): outside the body.
double wheelZ(ChassisSpec c, Mount m) => m.halfW + c.wheelW / 2 + 0.04;

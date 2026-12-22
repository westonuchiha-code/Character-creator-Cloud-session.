/// Where a rider stands on a board: each deck's foot zones (from the
/// bolts inward, as far as a rider may stand inside them) and the
/// stance classes the Character Creator's riding moves are made for.
///
/// A rider stands at their own stance width, centred between the bolts:
/// on a short deck the feet are over the bolts (a stance is wider than
/// the deck allows), on a long one (a pintail, a longboard) a small
/// rider stands inside them. Decks whose bolts are nearly as far apart
/// share a class: one set of riding moves fits all of them (its widest
/// stance is the class's closest bolts, its narrowest the zones' inner
/// edges, so the feet are inside every one of its decks' zones).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'model.dart';
import 'skateboard/shapes.dart';
import 'skateboard/snow.dart';

/// How far inward from its bolts a rider may stand on a deck whose
/// front and back bolts are [wheelbase] metres apart: a few centimetres
/// on a short deck, on a long one as far as a 0.30 m stance between
/// them.
double footZoneDepth(double wheelbase) =>
    math.max(0.04, (wheelbase - minStance) / 2);

/// The narrowest stance any deck's zones take (metres between the
/// soles' middles).
const minStance = 0.30;

/// How far apart decks' bolts may be and still share a stance class.
const stanceClassSpread = 0.025;

/// A stance class: decks whose bolts are about as far apart.
class RideStance {
  const RideStance({
    required this.id,
    required this.shapes,
    required this.widest,
    required this.narrowest,
    required this.tailBack,
    required this.tailRise,
    required this.popDegrees,
    this.bound = false,
    this.deckY = 0.1,
    this.pivotBack = 0,
    this.boardLength,
  });

  /// 's37': the widest stance in centimetres.
  final String id;

  /// The deck shapes in it.
  final List<String> shapes;

  /// The widest and narrowest stance that fits every one of its decks
  /// (metres between the soles' middles): the closest bolts, and the
  /// widest of the zones' inner edges.
  final double widest, narrowest;

  /// Where the back foot goes to pop an ollie: this far back from the
  /// back sole, this much higher than the deck (the kick, on the class's
  /// steepest tail, under the whole width of the foot).
  final double tailBack, tailRise;

  /// How far the deck tips nose up when the tail is popped (degrees):
  /// the shallowest of its decks' (the tail's tip on the ground).
  final double popDegrees;

  /// The feet are strapped into bindings (a snowboard's class): they
  /// stay where the bindings are, the front one turned as its binding.
  final bool bound;

  /// How high the soles stand above the ground in its clips (metres): a
  /// street deck's top, or a snowboard's binding plates.
  final double deckY;

  /// How far behind the back sole the deck tips about in an ollie
  /// (metres): 0 the back wheels; a snowboard's tail.
  final double pivotBack;

  /// A snowboard class's board length (metres; null on wheels).
  final double? boardLength;

  /// The stance a rider whose own stance is [natural] takes on it.
  double stanceFor(double natural) => natural.clamp(narrowest, widest);

  Map<String, Object?> toJson() => {
    'id': id,
    'shapes': shapes,
    'widest': _r(widest),
    'narrowest': _r(narrowest),
    if (bound) ...{
      'bound': true,
      'deckY': _r(deckY),
      'pivotBack': _r(pivotBack),
      'boardLength': _r(boardLength ?? 0),
    },
  };
}

double _r(double v) => (v * 10000).round() / 10000;

/// A deck's bolts, front minus back (metres).
double deckWheelbase(DeckShape s) => (s.trucks.$2 - s.trucks.$1) * s.length;

/// Every stance class, narrowest first.
final List<RideStance> rideStances = () {
  final byBase = [...deckShapes]
    ..sort((a, b) => deckWheelbase(a).compareTo(deckWheelbase(b)));
  final groups = <List<DeckShape>>[];
  for (final s in byBase) {
    if (groups.isNotEmpty &&
        deckWheelbase(s) - deckWheelbase(groups.last.first) <=
            stanceClassSpread) {
      groups.last.add(s);
    } else {
      groups.add([s]);
    }
  }
  return [
    for (final g in groups)
      () {
        final widest = g.map(deckWheelbase).reduce(math.min);
        final narrowest = g
            .map((s) => deckWheelbase(s) - 2 * footZoneDepth(deckWheelbase(s)))
            .reduce(math.max);
        // The ball of the back foot on the tail: back from the back
        // bolts by most of the way to the tail's foot spot.
        final back = g
            .map((s) => (s.trucks.$1 - _tailS(s)) * s.length * 0.75)
            .reduce(math.min);
        var rise = 0.0, pop = 90.0;
        for (final s in g) {
          final at = s.trucks.$1 - back / s.length;
          final half = 0.05 / s.length;
          for (var k = -4; k <= 4; k++) {
            rise = math.max(rise, s.lift(at + half * k / 4));
          }
          // The tail's tip (its underside, the deck about 8 cm up) on the
          // ground, the deck turning about its back wheels.
          final tip = 0.075 + s.lift(0);
          pop = math.min(pop, math.atan2(tip, s.trucks.$1 * s.length) * 57.3);
        }
        return RideStance(
          id: 's${(widest * 100).round()}',
          shapes: [
            for (final s in g) s.id,
            // (A snowboard's shape on trucks is cut to the popsicle.)
            if (g.any((s) => s.id == 'popsicle'))
              for (final s in snowShapes)
                if (!s.snowOnly) s.id,
          ],
          widest: widest,
          narrowest: math.min(narrowest, widest),
          tailBack: back,
          tailRise: rise,
          popDegrees: pop,
        );
      }(),
    ...snowStances,
  ];
}();

/// The snowboard classes, one a length: every shape on snow at that
/// length, the feet in its bindings (the stance set by the length), the
/// deck tipping about its tail in an ollie.
final List<RideStance> snowStances = [
  for (final l in snowLengths)
    RideStance(
      id: 'b${(l.stance * 100).round()}',
      shapes: [for (final s in allDeckShapes) s.id],
      widest: l.stance,
      narrowest: l.stance,
      tailBack: 0,
      tailRise: 0,
      popDegrees: 14,
      bound: true,
      deckY: snowFootY,
      pivotBack: (l.length - l.stance) / 2,
      boardLength: l.length,
    ),
];

/// How high a snowboard rider's soles stand in the clips: the board, its
/// bend and the binding plates (each board's own height is within a
/// centimetre or so; a game lines the board up by its feet).
const snowFootY = 0.03;

/// The snowboard class of length [lengthId] (snow.dart's lengths).
RideStance snowStanceOf(String lengthId) =>
    snowStances[snowLengths.indexOf(snowLength(lengthId))];

double _tailS(DeckShape s) => s.tailKick.$2 > 0 ? s.tailKick.$1 * 0.5 : 0.08;

/// The stance class of deck shape [shapeId] on trucks.
RideStance stanceOfShape(String shapeId) =>
    rideStances.firstWhere((c) => !c.bound && c.shapes.contains(shapeId));

/// The stance class by its id (null: none).
RideStance? stanceById(String id) {
  for (final c in rideStances) {
    if (c.id == id) return c;
  }
  return null;
}

/// Where a ride goes under a rider whose soles stand at [front] and
/// [back] (the rider's own axes, unturned: the ride along X, its nose at
/// +X, as a riding clip's `rideFeet`): moved so the middle of its bolts
/// is under the middle of the soles, lifted [lift] metres and tipped
/// [pitch] degrees nose up about its back wheels (an ollie's deck; a
/// snowboard's about its tail, `RideAttach.pivotBack` behind the back
/// foot).
/// Returns the ride root's place and turn.
(Vector3, Quaternion) rideUnderFeet(
  RideAttach a,
  Vector3 front,
  Vector3 back, {
  double lift = 0,
  double pitch = 0,
}) {
  final offset = (front + back) * 0.5 - (a.frontFoot + a.backFoot) * 0.5;
  final turn = Quaternion.axisAngle(Vector3(0, 0, 1), pitch * math.pi / 180);
  final pivot = Vector3(a.backFoot.x - a.pivotBack, 0, 0) + offset;
  final at =
      pivot +
      Vector3(0, lift, 0) +
      turn.asRotationMatrix().transform(offset - pivot);
  return (at, turn);
}

// Everyday life: what the people of a town do when nobody is fighting.
//
//  * bar and rest: getting onto a tall stool at a counter, sitting there
//    with the fore arms on it, drinking from a glass that stands on it,
//    getting off; dropping onto a sofa and slumping there; getting into
//    a bed, asleep on the back, getting up again;
//  * asleep (moves_everyday_sleep.dart): a nap on a sofa, nodding off on
//    a seat, the head turning over in bed, snoring, tipping over on a sofa
//    and curling up;
//  * work (moves_everyday_work.dart): a wrench at a bench, a repair
//    crouched at something low, on the back under a vehicle, welding,
//    sweeping, hammering;
//  * shops (moves_everyday_shop.dart): behind a counter with the hands
//    on it, waving a customer over, handing something across, wiping a
//    glass, cooking at a stove;
//  * with things (moves_everyday_things.dart): a hand radio, a map,
//    typing standing up, binoculars, carrying a box (standing, walking,
//    putting it down, picking it up), petting an animal, a throw with a
//    pull first;
//  * a hatch (moves_everyday_hatch.dart): down into it, standing in it,
//    out again.
//
// The body is scored from where the weight is (moves_body.dart: the feet
// stay where they are put). Each move is played at furniture, and says
// where that is (base figure metres from the root; a figure's own are
// times its size, [everydayScale]) so a game can stand its stool, counter,
// sofa or bed there; the hands go to it, to the figure's own lap, lips or
// eyes on every body (hand_everyday.dart). What a hand holds, and when it
// is taken and put down, is said too. glb_moves.dart writes it all into
// each clip's extras ([everydayExtras]; EXPORTS.md "Everyday moves").
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show roomObjects;

import 'free_arm.dart' show freeArm, freeArmLeft;
import 'hand_place.dart' show DeckFeet, HandAim, HandGoal, HandScene, faceReach;
import 'moves.dart';
import 'moves_body.dart';
import 'moves_gait.dart';
import 'moves_human.dart';
import 'moves_planted.dart';
import 'rig.dart';
import 'stack_track.dart';

part 'moves_everyday_beats.dart';
part 'moves_everyday_first.dart';
part 'moves_everyday_hatch.dart';
part 'moves_everyday_phone.dart';
part 'moves_everyday_seat.dart';
part 'moves_everyday_shop.dart';
part 'moves_everyday_sleep.dart';
part 'moves_everyday_stack.dart';
part 'moves_everyday_stand.dart';
part 'moves_everyday_talk.dart';
part 'moves_everyday_things.dart';
part 'moves_everyday_work.dart';

/// A piece of furniture a move is played at: its [kind], the middle of
/// its top ([x], [top], [z]) and how wide ([w], along X) and deep ([d],
/// along Z) the top is; base figure metres from the root.
class Furniture {
  const Furniture(
    this.kind,
    this.x,
    this.top,
    this.z,
    this.w,
    this.d, {
    this.out = 0,
    this.arms,
  });
  final String kind;

  /// An armchair's arms: how far out from its middle, and their top.
  final (double, double)? arms;
  final double x, top, z, w, d;

  /// How much further ahead (+Z) it stands while the figure sits down to
  /// it or gets up: a table is drawn in over the knees once she sits.
  final double out;
}

/// A thing a hand holds in a move: [item] (what a game shows: `glass`,
/// `wrench`...), the [hand] (`right`, `left` or `both`: on the right
/// hand's attach node, the left hand placed on it too), when it is taken
/// ([take]) and let go ([release]; null: held from the start, to the
/// end), and where it stands before and after ([from], [to]: base
/// figure metres from the root; null: brought and taken away in the
/// hand).
class Held {
  const Held(
    this.item,
    this.hand, {
    this.take,
    this.release,
    this.from,
    this.to,
    this.size,
    this.turn,
    this.shape = 'fist',
    this.open = false,
  });
  final String item, hand;

  /// How far (degrees about Y; 0: facing +Z) what it is taken from or put
  /// back on is turned, where that matters (a phone).
  final double? turn;

  /// The shape of the hand round it.
  final String shape;

  /// Held with open hands (flat on a box's sides), not in a fist.
  final bool open;

  /// How big the thing is the hands are placed for, where that matters
  /// (a box, a map: wide between the hands, tall, deep; base figure).
  final (double, double, double)? size;
  final double? take, release;
  final (double, double, double)? from, to;
}

/// One everyday move: its score, its hands, what it is played at and
/// what it holds.
class Everyday {
  const Everyday(
    this.id,
    this.label,
    this.duration,
    this.score, {
    this.loop = false,
    this.left,
    this.right,
    this.furniture = const [],
    this.held = const [],
    this.seatAt,
    this.rests = const [(0, 1)],
    this.group = 'townRest',
    this.workAt,
    this.cues = const [],
    this.made,
    this.startsAt,
    this.endsAt,
    this.deck,
    this.stack,
    this.asleep = const [],
    this.shapes = const {},
  });
  final String id, label;
  final double duration;
  final bool loop;
  final BodyScore score;

  /// The move itself where it is not played from [score] (a walk made
  /// by moves_gait.dart); the hands are placed on it all the same.
  final Move Function()? made;
  final HandAim? left, right;
  final List<Furniture> furniture;
  final List<Held> held;

  /// When (seconds) the body rests on the first of [furniture] (a seat,
  /// a bed), if it does: every figure's own underside is on its top
  /// then (hand_everyday.dart rests the body on it).
  final double? seatAt;

  /// How far (0 to 1) the body's weight is on that furniture, as (time,
  /// weight) keys: it is fitted to its top by that much.
  final List<(double, double)> rests;

  /// The point the work is done at (a bolt, a nail, a seam's middle;
  /// base figure metres from the root), if the move works on one.
  final (double, double, double)? workAt;

  /// Where the figure stands as the move starts and as it ends, where
  /// that is not at the root (climbing into and out of a hatch: on the
  /// deck); base figure metres from the root.
  final (double, double, double)? startsAt, endsAt;

  /// The feet while they stand on something higher than the floor the
  /// root is on.
  final DeckFeet? deck;

  /// What it does with two monitors carried one on the other.
  final StackPlay? stack;

  /// Moments a game may want to mark (a hammer's `hit`, a weld's
  /// `sparksOn` and `sparksOff`): (name, seconds).
  final List<(String, double)> cues;

  /// When the eyes are shut, asleep: (from, to), seconds.
  final List<(double, double)> asleep;

  /// The shapes its empty hands are shown in (`L`, `R`), where they are
  /// not open.
  final Map<String, String> shapes;

  /// Its group in a game export (`townRest`, `townSleep`, `townWork`, `townShop`,
  /// `townThings`, `townStand`, `townTalk`,
  /// `townBeats`, `townSeat`, `townHatch`).
  final String group;
}

// ------------------------------------------------------------- helpers

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

double _smooth(double u) {
  final v = u.clamp(0.0, 1.0);
  return v * v * (3 - 2 * v);
}

/// (time, value) keys read at [t], eased between them.
double _key(List<(double, double)> keys, double t) {
  if (t <= keys.first.$1) return keys.first.$2;
  for (var i = 1; i < keys.length; i++) {
    if (t <= keys[i].$1) {
      final (t0, v0) = keys[i - 1];
      final (t1, v1) = keys[i];
      return v0 + (v1 - v0) * _smooth(t1 > t0 ? (t - t0) / (t1 - t0) : 1);
    }
  }
  return keys.last.$2;
}

/// The arms' channels, hanging: the hands are placed (hand_everyday.dart).
const _armsPlaced = <String, List<(double, double, double, double)>>{
  'upperArmL': [(0, 0, 0, 6)],
  'upperArmR': [(0, 0, 0, -6)],
  'lowerArmL': [(0, -8, 0, 0)],
  'lowerArmR': [(0, -8, 0, 0)],
};

/// [score] ([from] seconds long) played backwards over [d] seconds.
BodyScore _reversed(BodyScore score, double from, double d) {
  List<double> s(List<double> v) {
    final out = <double>[];
    for (var i = v.length - 2; i >= 0; i -= 2) {
      out.addAll([(from - v[i]) * d / from, v[i + 1]]);
    }
    // (a track that ends before the move does holds its last value)
    if (out.first > 0) out.insertAll(0, [0, out[1]]);
    return out;
  }

  List<(double, double, double, double)> j(
    List<(double, double, double, double)> v,
  ) {
    final out = [
      for (final e in v.reversed) ((from - e.$1) * d / from, e.$2, e.$3, e.$4),
    ];
    if (out.first.$1 > 0) {
      out.insert(0, (0, out.first.$2, out.first.$3, out.first.$4));
    }
    return out;
  }

  return BodyScore(
    s: {for (final e in score.s.entries) e.key: s(e.value)},
    j: {for (final e in score.j.entries) e.key: j(e.value)},
  );
}

/// [aim] of a move [from] seconds long, played backwards over [d].
HandAim? _reversedAim(HandAim? aim, double from, double d) =>
    aim == null ? null : (s) => aim(s.shifted(from - s.t * from / d));

// ------------------------------------------------- a stool at a counter

/// The stool (its seat's top and middle, its foot rest's height) and the
/// counter (its top, its near edge and how deep it is); base figure.
const _stoolTop = 0.74, _stoolZ = -0.22, _stoolWide = 0.36;
const _counterTop = 1.04, _counterEdge = 0.19, _counterDeep = 0.6;
const _counterWide = 1.6;
const _stool = Furniture(
  'stool',
  0,
  _stoolTop,
  _stoolZ,
  _stoolWide,
  _stoolWide,
);
const _counter = Furniture(
  'counter',
  0,
  _counterTop,
  _counterEdge + _counterDeep / 2,
  _counterWide,
  _counterDeep,
);

/// Where the glass stands on the counter, by the right hand.
const _glassAt = (-0.27, _counterTop, 0.34);

/// A hand resting on the counter: the fore arm lying on it, the fingers
/// turned in.
HandGoal _onCounter(
  HandScene s,
  double side, {
  double by = 1,
  double in_ = 0,
}) => HandGoal(
  s.base(side * (0.115 - in_), _counterTop, _counterEdge + 0.13),
  palm: _v(0, -1, 0),
  fingers: _v(-side * 0.75, 0, 0.65),
  pole: _v(side * 0.9, -0.35, -0.25),
  by: by,
);

/// A hand flat on the counter near its edge, the arm pushing down on it
/// (getting on and off the stool).
HandGoal _pressCounter(HandScene s, double side, double by) => HandGoal(
  s.base(side * 0.2, _counterTop, _counterEdge + 0.1),
  palm: _v(0, -1, 0),
  fingers: _v(-side * 0.25, 0, 0.97),
  pole: _v(side * 0.7, -0.2, -0.7),
  by: by,
);

HandGoal _blend(HandGoal a, HandGoal b, double u, {double? by}) => HandGoal(
  fist: a.fist + (b.fist - a.fist) * u,
  a.at + (b.at - a.at) * u,
  palm: a.palm + (b.palm - a.palm) * u,
  fingers: a.fingers + (b.fingers - a.fingers) * u,
  pole:
      (a.pole ?? _v(0, -1, 0)) +
      ((b.pole ?? _v(0, -1, 0)) - (a.pole ?? _v(0, -1, 0))) * u,
  by: by ?? a.by + (b.by - a.by) * u,
);

/// Getting onto the stool: a hand each side on the counter, the left
/// foot up on the rest, a push off the right leg that lifts the hips
/// back and up onto the seat, the right foot following, and settling
/// forward onto the fore arms.
const _stoolSit = BodyScore(
  s: {
    'px': [0, 0, 0.45, -0.035, 1.2, -0.04, 1.9, -0.01, 2.5, 0],
    'pz': [
      0,
      0,
      0.5,
      0.015,
      1.15,
      -0.04,
      1.95,
      -0.2,
      2.45,
      -0.235,
      3.3,
      _stoolZ,
    ],
    'py': [
      0, 0, 0.5, -0.025, 1.1, -0.04, 1.6, 0.03, 1.95, 0.012, 2.35, -0.05, //
      2.75, -0.03, 3.3, -0.036,
    ],
    'pp': [0, 0, 0.6, 7, 1.5, 17, 2.05, 12, 2.5, 5, 3.3, 14],
    'pyaw': [0, 0, 0.9, 5, 1.7, 3, 2.4, -2, 3.3, 0],
    'lx': [0, 0, 0.4, 0, 0.9, 0.035],
    'ly': [0, 0, 0.4, 0, 0.75, 0.34, 1.05, 0.3],
    'lz': [0, 0, 0.4, 0, 0.75, -0.01, 1.05, -0.05],
    'lp': [0, 0, 0.3, 0, 0.55, 34, 1.05, 26],
    'rx': [0, 0, 1.5, 0, 2.2, -0.035],
    'ry': [0, 0, 1.55, 0, 1.9, 0.19, 2.25, 0.315, 2.55, 0.285],
    'rz': [0, 0, 1.55, 0, 1.9, -0.02, 2.3, -0.085],
    'rp': [0, 0, 1.2, 0, 1.55, 26, 1.9, 40, 2.5, 30],
    'lk': [0, 0, 1.0, 9],
    'rk': [0, 0, 2.2, 9],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.6, 5, 0, 0),
      (1.5, 9, 0, 0),
      (2.4, 2, 0, 0),
      (3.3, 6, 0, 0),
    ],
    'chest': [(0, 0, 0, 0), (1.5, 5, 0, 0), (2.5, 0, 0, 0), (3.3, 4, 0, 0)],
    'neck': [(0, 0, 0, 0), (1.5, -6, 0, 0), (3.3, -5, 0, 0)],
    'head': [
      (0, 0, 0, 0),
      (0.5, 12, 0, 0),
      (1.3, 4, 0, 0),
      (2.3, -8, 0, 0),
      (3.3, -8, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _stoolSitHand(HandScene s, double side) {
  final on = _key([(0.15, 0), (0.7, 1)], s.t);
  final rest = _key([(2.5, 0), (3.2, 1)], s.t);
  return _blend(_pressCounter(s, side, on), _onCounter(s, side), rest, by: on);
}

/// Seated at the counter (loop): the weight on the fore arms, shifting
/// a little, a glance to one side and back.
const _stoolIdle = BodyScore(
  s: {
    'pz': [0, _stoolZ],
    'py': [0, -0.036, 3.0, -0.039, 6.0, -0.036],
    'pp': [0, 14, 2.0, 15.5, 4.2, 13.5, 6.0, 14],
    'px': [0, 0, 1.6, 0.007, 4.4, -0.006, 6.0, 0],
    'lx': [0, 0.035],
    'rx': [0, -0.035],
    'ly': [0, 0.3],
    'ry': [0, 0.285],
    'lz': [0, -0.05],
    'rz': [0, -0.085],
    'lp': [0, 26],
    'rp': [0, 30, 2.4, 34, 3.4, 27, 6.0, 30],
    'lk': [0, 9],
    'rk': [0, 9],
  },
  j: {
    'spine': [(0, 6, 0, 0), (3.0, 7, 0, 1), (6.0, 6, 0, 0)],
    'chest': [(0, 4, 0, 0), (2.4, 4, -3, 0), (4.4, 4, 2, 0), (6.0, 4, 0, 0)],
    'neck': [(0, -5, 0, 0)],
    'head': [
      (0, -8, 0, 0),
      (1.6, -8, 0, 0),
      (2.5, -6, -22, 0),
      (3.7, -6, -24, 2),
      (4.7, -8, 3, 0),
      (6.0, -8, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// Drinking at the counter (from and back to the seated loop): the right
/// hand takes the glass, the body comes up off the counter, the glass
/// to the lips, the head back for a long swallow, the glass set down
/// and the weight back on the fore arms.
const _stoolDrink = BodyScore(
  s: {
    'pz': [0, _stoolZ],
    'py': [0, -0.036, 1.4, -0.028, 3.0, -0.028, 4.6, -0.036],
    'pp': [0, 14, 0.7, 16, 1.7, 7, 2.9, 5, 3.9, 15, 4.6, 14],
    'lx': [0, 0.035],
    'rx': [0, -0.035],
    'ly': [0, 0.3],
    'ry': [0, 0.285],
    'lz': [0, -0.05],
    'rz': [0, -0.085],
    'lp': [0, 26],
    'rp': [0, 30],
    'lk': [0, 9],
    'rk': [0, 9],
  },
  j: {
    'spine': [(0, 6, 0, 0), (1.7, 2, 0, 0), (3.0, 1, 0, 0), (4.6, 6, 0, 0)],
    'chest': [
      (0, 4, 0, 0),
      (0.6, 5, -6, 0),
      (1.7, 0, 0, 0),
      (2.8, -3, 0, 0),
      (3.7, 5, -5, 0),
      (4.6, 4, 0, 0),
    ],
    'neck': [(0, -5, 0, 0), (2.0, -9, 0, 0), (2.8, -12, 0, 0), (3.6, -5, 0, 0)],
    'head': [
      (0, -8, 0, 0),
      (0.6, -2, -14, 0),
      (1.6, -6, 0, 0),
      (2.1, -14, 0, 0),
      (2.8, -24, 0, 0),
      (3.2, -8, 0, 0),
      (3.8, -2, -12, 0),
      (4.6, -8, 0, 0),
    ],
    'fistR': [
      (0, 0, 0, 0),
      (0.55, 0, 0, 0),
      (0.85, 0.55, 0, 0),
      (3.75, 0.55, 0, 0),
      (4.0, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// When the glass is in the hand, and at the lips.
const _drinkTake = 0.85, _drinkPut = 3.75;

HandGoal? _stoolDrinkRight(HandScene s) {
  final t = s.t;
  final rest = _onCounter(s, -1);
  final g = s.base(_glassAt.$1, _glassAt.$2 + 0.055, _glassAt.$3);
  // Round the glass as it stands: the palm to it from its right, the
  // fingers round its far side.
  final onGlass = HandGoal(
    g + _v(-0.03 * s.k, 0, 0),
    palm: _v(1, 0, 0.15),
    fingers: _v(0.1, 0.05, 1),
    pole: _v(-0.9, -0.4, -0.2),
  );
  // At the lips: its rim on the lower lip, tipped up as the head goes
  // back.
  final tip = _key([(1.9, 0), (2.7, 1), (3.0, 0.2)], t);
  final atLips = HandGoal(
    s.lips + _v(-0.035, -0.05 + 0.012 * tip, 0.055 - 0.012 * tip) * s.k,
    palm: _v(1, 0, -0.1),
    fingers: _v(0.1, 0.25 + 0.6 * tip, 1 - 0.3 * tip),
    pole: _v(-0.8, -0.6, 0.1),
  );
  final toGlass = _key([(0.1, 0), (0.6, 1), (3.95, 1), (4.5, 0)], t);
  final toLips = _key([(0.95, 0), (1.85, 1), (2.9, 1), (3.65, 0)], t);
  final low = _blend(rest, onGlass, toGlass);
  final out = _blend(low, atLips, toLips);
  // (up off the counter in an arc, not along it)
  final arc = math.sin(math.pi * toLips) * 0.04 * s.k;
  final lift = math.sin(math.pi * toGlass) * 0.035 * s.k;
  return HandGoal(
    out.at + _v(0, arc + lift, 0),
    palm: out.palm,
    fingers: out.fingers,
    pole: out.pole,
    face: toLips == 1 ? 'mouth' : null,
  );
}

/// Getting off the stool: the hands press the counter, the right foot
/// down to the floor, the hips slide off the seat onto it, the left
/// foot down, standing.
const _stoolOff = BodyScore(
  s: {
    'px': [0, 0, 0.9, -0.03, 1.5, -0.035, 2.3, 0],
    'pz': [0, _stoolZ, 0.5, -0.2, 1.0, -0.12, 1.5, -0.03, 2.0, 0.01, 2.6, 0],
    'py': [
      0, -0.036, 0.45, -0.02, 0.9, -0.012, 1.3, -0.03, 1.75, -0.012, 2.6, 0, //
    ],
    'pp': [0, 14, 0.5, 18, 1.2, 12, 1.9, 4, 2.6, 0],
    'pyaw': [0, 0, 0.9, 4, 1.8, 1, 2.6, 0],
    'rx': [0, -0.035, 0.4, -0.035, 0.95, 0],
    'ry': [0, 0.285, 0.3, 0.285, 0.6, 0.2, 0.95, 0],
    'rz': [0, -0.085, 0.3, -0.085, 0.95, 0],
    'rp': [0, 30, 0.6, 36, 0.95, 14, 1.15, 0],
    'lx': [0, 0.035, 1.2, 0.035, 1.9, 0],
    'ly': [0, 0.3, 1.2, 0.3, 1.5, 0.2, 1.9, 0],
    'lz': [0, -0.05, 1.2, -0.05, 1.9, 0],
    'lp': [0, 26, 1.5, 30, 1.9, 12, 2.1, 0],
    'lk': [0, 9, 1.2, 9, 2.0, 0],
    'rk': [0, 9, 0.4, 9, 1.1, 0],
  },
  j: {
    'spine': [(0, 6, 0, 0), (0.6, 9, 0, 0), (1.6, 3, 0, 0), (2.6, 0, 0, 0)],
    'chest': [(0, 4, 0, 0), (1.4, 3, 0, 0), (2.6, 0, 0, 0)],
    'neck': [(0, -5, 0, 0), (1.5, -3, 0, 0), (2.6, 0, 0, 0)],
    'head': [
      (0, -8, 0, 0),
      (0.5, 6, -10, 0),
      (1.3, 4, 0, 0),
      (2.0, -2, 0, 0),
      (2.6, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _stoolOffHand(HandScene s, double side) {
  final press = _key([(0, 0), (0.45, 1)], s.t);
  final off = _key([(1.85, 1), (2.5, 0)], s.t);
  return _blend(_onCounter(s, side), _pressCounter(s, side, 1), press, by: off);
}

// ---------------------------------------------------------------- a sofa

/// The sofa behind: its seat's top, its front edge and how deep it is.
const _sofaTop = 0.42, _sofaFront = -0.1, _sofaDeep = 0.62, _sofaWide = 1.7;
const _sofa = Furniture(
  'sofa',
  0,
  _sofaTop,
  _sofaFront - _sofaDeep / 2,
  _sofaWide,
  _sofaDeep,
);

/// Dropping onto a sofa, worn out: the hips fall back onto the cushion
/// (no lowering: the legs just give), it takes the weight and gives it
/// back a little, the back falls against the rest, the feet slide out
/// one after the other, the head rolls back, the arms fall where they
/// lie.
const _sofaFlop = BodyScore(
  s: {
    'pz': [
      0, 0, 0.25, 0.01, 0.85, -0.37, 1.1, -0.39, 1.5, -0.385, 2.2, -0.345, //
      3.2, -0.33,
    ],
    'py': [
      0, 0, 0.25, -0.03, 0.78, -0.375, 0.98, -0.345, 1.25, -0.356, 2.2, //
      -0.35, 3.2, -0.352,
    ],
    'pp': [0, 0, 0.4, 16, 0.8, 6, 1.15, -14, 1.5, -20, 2.4, -28, 3.2, -30],
    'pr': [0, 0, 1.2, 0, 2.2, -2, 3.2, -1],
    'lx': [0, 0, 1.5, 0, 2.1, 0.06],
    'lz': [0, 0, 1.5, 0, 2.1, 0.2],
    'ly': [0, 0, 1.5, 0, 1.8, 0.02, 2.1, 0],
    'lp': [0, 0, 0.8, 0, 1.2, -5, 1.6, -4, 2.1, -14],
    'lyaw': [0, 0, 1.5, 0, 2.1, 16],
    'lk': [0, 0, 0.8, 6, 2.1, 16],
    'rx': [0, 0, 2.0, 0, 2.7, -0.09],
    'rz': [0, 0, 2.0, 0, 2.7, 0.27],
    'ry': [0, 0, 2.0, 0, 2.35, 0.02, 2.7, 0],
    'rp': [0, 0, 0.8, 0, 1.2, -5, 2.1, -4, 2.7, -22],
    'ryaw': [0, 0, 2.0, 0, 2.7, 24],
    'rk': [0, 0, 0.8, 6, 2.7, 22],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.4, 10, 0, 0),
      (0.85, 16, 0, 0),
      (1.3, 12, 0, 0),
      (2.4, 16, 0, 2),
      (3.2, 17, 0, 2),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.85, 10, 0, 0),
      (1.3, 6, 0, 0),
      (2.4, 11, 0, 0),
      (3.2, 12, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (0.8, 6, 0, 0),
      (1.2, -6, 0, 0),
      (2.0, -8, 0, 0),
      (3.2, -10, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.3, 6, 0, 0),
      (0.85, 14, 0, 0),
      (1.2, -6, 0, 0),
      (1.7, -16, 0, 0),
      (2.5, -22, 8, 5),
      (3.2, -22, 10, 6),
    ],
    ..._armsPlaced,
  },
);

/// The slumped arms: the left hand fallen on its thigh, the right lying
/// palm up on the cushion beside.
HandGoal _slumpLeft(HandScene s, double by) => HandGoal(
  s.thigh('L', 0.42),
  palm: _v(0.1, -1, 0),
  fingers: _v(-0.5, -0.1, 1),
  pole: _v(1, -0.4, -0.3),
  by: by,
);

HandGoal _slumpRight(HandScene s, double by) {
  final h = s.at('hips');
  return HandGoal(
    _v(h.x - 0.27 * s.k, _sofaTop * s.k, h.z + 0.1 * s.k),
    palm: _v(-0.15, 1, 0),
    fingers: _v(-0.25, 0, 1),
    pole: _v(-1, -0.2, -0.5),
    by: by,
  );
}

/// Slumped on the sofa (loop): slow breaths, the head rolling a little
/// from one side to the other.
const _sofaSlump = BodyScore(
  s: {
    'pz': [0, -0.33],
    'py': [0, -0.352, 2.6, -0.349, 5.6, -0.352],
    'pp': [0, -30, 2.4, -31, 5.6, -30],
    'pr': [0, -1],
    'lx': [0, 0.06],
    'rx': [0, -0.09],
    'lz': [0, 0.2],
    'rz': [0, 0.27],
    'lp': [0, -14],
    'rp': [0, -22],
    'lyaw': [0, 16],
    'ryaw': [0, 24],
    'lk': [0, 16],
    'rk': [0, 22],
  },
  j: {
    'spine': [(0, 17, 0, 2), (2.4, 16, 0, 2), (5.6, 17, 0, 2)],
    'chest': [(0, 12, 0, 0), (2.2, 9, 0, 0), (5.6, 12, 0, 0)],
    'neck': [(0, -10, 0, 0)],
    'head': [
      (0, -22, 10, 6),
      (2.0, -23, 10, 6),
      (3.4, -21, -6, -4),
      (4.6, -21, -5, -4),
      (5.6, -22, 10, 6),
    ],
    ..._armsPlaced,
  },
);

// ------------------------------------------------------------ an armchair

/// The armchair behind: the sofa's seat, one wide, with arms.
const _chairArm = (0.36, 0.6);
const _armchair = Furniture(
  'armchair',
  0,
  _sofaTop,
  _sofaFront - _sofaDeep / 2,
  0.6,
  _sofaDeep,
  arms: _chairArm,
);

const _loungeLength = 7.0;

/// Lounging in an armchair as if it were a throne (loop): low in it, the
/// knees apart; the right hand plays with the hair, lets it go and drops
/// back onto the chair's arm, the head tips over, and rolls the other way.
const _chairLounge = BodyScore(
  s: {
    'pz': [0, -0.27],
    'px': [0, 0, 1.4, 0.012, 3.4, -0.01, 5.0, -0.012, _loungeLength, 0],
    'py': [0, -0.352],
    'pp': [0, -31, 3.2, -33, _loungeLength, -31],
    'pr': [0, 2, 1.4, 3, 3.6, -2, 5.2, -2, _loungeLength, 2],
    'lx': [0, 0.1],
    'rx': [0, -0.07],
    'lz': [0, 0.14],
    'rz': [0, 0.28],
    'lp': [0, -4],
    'rp': [0, -18],
    'lyaw': [0, 24],
    'ryaw': [0, 20],
    'lk': [0, 22, 3.4, 26, _loungeLength, 22],
    'rk': [0, 20, 3.4, 16, _loungeLength, 20],
  },
  j: {
    'spine': [
      (0, 13, 0, -3),
      (1.4, 12, -2, -4),
      (3.6, 14, 2, 3),
      (5.2, 14, 2, 3),
      (_loungeLength, 13, 0, -3),
    ],
    'chest': [
      (0, 8, 0, -2),
      (1.4, 6, -3, -3),
      (3.6, 9, 3, 2),
      (5.2, 7, 3, 2),
      (_loungeLength, 8, 0, -2),
    ],
    'neck': [(0, 0, 0, 0), (3.4, -4, 0, 0), (_loungeLength, 0, 0, 0)],
    'head': [
      (0, -4, 0, 6),
      (1.0, -2, -8, 15),
      (2.0, -4, -10, 13),
      (3.0, -9, 4, -5),
      (4.0, -6, 9, -16),
      (5.4, -4, 10, -16),
      (6.3, -5, 2, 0),
      (_loungeLength, -4, 0, 6),
    ],
    ..._armsPlaced,
  },
);

/// A hand lying over the end of the chair's arm.
HandGoal _onChairArm(HandScene s, double side) => HandGoal(
  s.base(side * _chairArm.$1, _chairArm.$2 + 0.012, -0.03),
  palm: _v(0, -1, 0),
  fingers: _v(side * 0.05, -0.18, 1),
  pole: _v(side * 0.45, -0.9, -0.45),
);

/// The right hand: up to the hair beside the face, drawn out along it
/// twice, and dropped on the chair's arm.
HandGoal _hairHand(HandScene s) {
  final off = _key([
    (0, 0),
    (0.75, 1),
    (2.35, 1),
    (3.05, 0),
    (_loungeLength, 0),
  ], s.t);
  final along = _key([
    (0.7, 0),
    (1.15, 1),
    (1.5, 0),
    (2.1, 1.15),
    (2.5, 1.15),
  ], s.t);
  final out = s.way('head', _v(-1, 0, 0)), down = s.way('head', _v(0, -1, 0));
  final back = s.way('head', _v(0, 0, -1));
  final hair = HandGoal(
    s.eyes +
        out * ((0.078 + 0.12 * along) * s.k) +
        down * ((0.02 + 0.13 * along) * s.k) +
        back * (0.045 * s.k),
    palm: back * 0.5 - out * 0.6 - down * 0.1,
    fingers: -down + out * (0.2 + 0.5 * along),
    pole: _v(-1, -0.5, 0.1),
  );
  return _blend(_onChairArm(s, -1), hair, off);
}

// ----------------------------------------------------------------- a bed

/// The bed behind, lying across (along X): its top, its near edge, how
/// wide it is (along Z) and how long (the head end to the figure's
/// right).
const _bedTop = 0.46, _bedEdge = -0.13, _bedWide = 0.95, _bedLong = 2.05;
const _bedX = 0.02;
const _bed = Furniture(
  'bed',
  _bedX,
  _bedTop,
  _bedEdge - _bedWide / 2,
  _bedLong,
  _bedWide,
);

/// Where the hips lie, and the pelvis's height lying on the back.
const _lieX = 0.12, _lieZ = -0.6, _lieY = -0.303;

/// Getting into bed: sitting down on its edge, the hands on it behind;
/// the legs swing up and round as the body turns on its seat and
/// shuffles in to the middle; lowered onto the back on the elbows, the
/// head down last; the arms come to rest at the sides.
const _bedIn = BodyScore(
  s: {
    'pz': [0, 0, 0.2, 0.012, 1.05, -0.36, 1.5, -0.36, 2.9, _lieZ, 5.8, _lieZ],
    'px': [0, 0, 1.5, 0, 2.9, _lieX, 5.8, _lieX],
    'py': [
      0, 0, 0.2, -0.02, 0.98, -0.318, 1.2, -0.305, 1.5, -0.31, 2.9, -0.306, //
      4.6, _lieY, 5.8, _lieY,
    ],
    'pp': [
      0, 0, 0.5, 22, 0.95, 12, 1.3, -6, 1.6, -12, 2.9, -30, 3.3, -34, 4.4, //
      -78, 4.9, -90, 5.8, -90,
    ],
    'pyaw': [0, 0, 1.55, 0, 2.9, 90, 5.8, 90],
    // The left leg leads up and round, the right follows.
    'lx': [0, 0, 1.55, 0, 2.1, 0.33, 2.8, 0.74, 3.3, 0.955, 5.8, 0.955],
    'ly': [0, 0, 1.55, 0, 2.1, 0.5, 2.8, 0.5, 3.3, 0.428, 5.8, 0.428],
    'lz': [0, 0, 1.55, 0, 2.1, -0.2, 2.8, -0.6, 3.3, -0.69, 5.8, -0.69],
    'lp': [0, 0, 1.5, 0, 2.0, 30, 2.8, -40, 3.3, -78, 5.8, -78],
    'lyaw': [0, 0, 1.55, 0, 2.9, 90, 5.8, 90],
    'lk': [0, 4, 1.55, 6, 2.9, -90, 5.8, -90],
    'rx': [0, 0, 1.85, 0, 2.4, 0.3, 3.1, 0.84, 3.6, 1.1, 5.8, 1.1],
    'ry': [0, 0, 1.85, 0, 2.4, 0.5, 3.1, 0.5, 3.6, 0.428, 5.8, 0.428],
    'rz': [0, 0, 1.85, 0, 2.4, -0.16, 3.1, -0.46, 3.6, -0.5, 5.8, -0.5],
    'rp': [0, 0, 1.8, 0, 2.3, 30, 3.1, -40, 3.6, -78, 5.8, -78],
    'ryaw': [0, 0, 1.55, 0, 2.9, -90, 5.8, -90],
    'rk': [0, 4, 1.55, 6, 2.9, 90, 5.8, 90],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.5, 14, 0, 0),
      (1.0, 8, 0, 0),
      (1.5, 6, 0, 0),
      (2.9, 16, 0, 0),
      (4.3, 14, 0, 0),
      (5.0, 3, 0, 0),
      (5.8, 2, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.5, 6, 0, 0),
      (1.5, 2, 0, 0),
      (2.9, 12, 0, 0),
      (4.3, 12, 0, 0),
      (5.0, 4, 0, 0),
      (5.8, 3, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (0.5, -6, 0, 0),
      (1.5, 0, 0, 0),
      (2.9, 8, 0, 0),
      (4.5, 12, 0, 0),
      (5.2, 9, 0, 0),
      (5.8, 8, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.3, 8, 0, 0),
      (0.7, 0, 20, 0),
      (1.4, 4, 0, 0),
      (2.3, 10, -20, 0),
      (3.3, 14, 0, 0),
      (4.5, 20, 0, 0),
      (5.1, 12, 0, 0),
      (5.5, 7, 0, 0),
      (5.8, 7, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// The hands on the bed through getting in: behind the hips sitting,
/// going round with the body as it turns, the elbows taking the weight
/// on the way down, then lying at the sides.
HandGoal? _bedInHand(HandScene s, double side) {
  final t = s.t;
  final by = _key([(0.55, 0), (1.05, 1)], t);
  if (by <= 0) return null;
  final hips = s.at('hips');
  final turned = _key([(1.55, 0), (2.9, 1)], t);
  final across = _v(
    math.cos(turned * math.pi / 2),
    0,
    -math.sin(turned * math.pi / 2),
  );
  final fwd = _v(
    math.sin(turned * math.pi / 2),
    0,
    math.cos(turned * math.pi / 2),
  );
  // How far out to the side and how far behind the hips (or, lying,
  // down beside the thighs).
  final out = _key([(1.0, 0.25), (2.9, 0.27), (4.5, 0.3), (5.5, 0.235)], t);
  final behind = _key([
    (1.0, -0.13),
    (2.9, -0.2),
    (4.0, -0.24),
    (4.7, -0.02),
    (5.5, 0.14),
  ], t);
  final at = hips + (across * (side * out) + fwd * behind) * s.k
    ..y = _bedTop * s.k;
  final lying = _key([(4.3, 0), (5.3, 1)], t);
  return HandGoal(
    at,
    palm: _v(0, -1, 0),
    // (the fingers out and back while they prop the body, ahead lying)
    fingers:
        (across * (side * 0.8) - fwd * 0.5) * (1 - lying) +
        (fwd + across * (side * 0.1)) * lying,
    pole:
        (fwd * -1 + across * (side * 0.5)) * (1 - lying) +
        (across * side + _v(0, -0.6, 0)) * lying,
    by: by,
    reach: 0.985,
  );
}

/// Asleep on the back (loop): deep slow breaths, the right hand on the
/// belly rising with them, the head rolled a little to one side.
const _bedSleep = BodyScore(
  s: {
    'pz': [0, _lieZ],
    'px': [0, _lieX],
    'py': [0, _lieY],
    'pp': [0, -90],
    'pyaw': [0, 90],
    'lx': [0, 0.955],
    'ly': [0, 0.428],
    'lz': [0, -0.69],
    'lp': [0, -78],
    'lyaw': [0, 90],
    'lk': [0, -90],
    'rx': [0, 1.1],
    'ry': [0, 0.428],
    'rz': [0, -0.5],
    'rp': [0, -78],
    'ryaw': [0, -90],
    'rk': [0, 90],
  },
  j: {
    'spine': [(0, 2, 0, 0), (2.4, 0.5, 0, 0), (6.0, 2, 0, 0)],
    'chest': [(0, 3, 0, 0), (2.4, -1, 0, 0), (6.0, 3, 0, 0)],
    'neck': [(0, 8, 0, 0), (2.5, 9, 0, 0), (6.0, 8, 0, 0)],
    'head': [(0, 7, 14, 4), (2.6, 6, 14, 4), (6.0, 7, 14, 4)],
    ..._armsPlaced,
  },
);

HandGoal? _bedSleepHand(HandScene s, double side, {double by = 1}) {
  if (side > 0) {
    // (the left: at the side, as getting in leaves it)
    final hips = s.at('hips');
    return HandGoal(
      _v(hips.x + 0.14 * s.k, _bedTop * s.k, hips.z - 0.235 * s.k),
      palm: _v(0, -1, 0),
      fingers: _v(1, 0, -0.1),
      pole: _v(0, -0.6, -1),
      by: by,
      reach: 0.985,
    );
  }
  // The right: on the belly, where the belly is now.
  final c = s.on('spine', _v(0.02, 0.03, 0));
  final top = s.trunkTop(c.x, c.z) ?? c.y + 0.1 * s.k;
  return HandGoal(
    _v(c.x, top, c.z),
    palm: _v(0, -1, 0),
    fingers: _v(-0.25, 0, -1),
    pole: _v(0.2, -0.3, 1),
    by: by,
  );
}

/// The right hand through getting in, then onto the belly for sleep (so
/// getting in ends where the sleeping loop starts).
HandGoal? _bedInRight(HandScene s) {
  final a = _bedInHand(s, -1);
  final toBelly = _key([(5.0, 0), (5.75, 1)], s.t);
  if (a == null || toBelly <= 0) return a;
  final b = _bedSleepHand(s, -1)!;
  final g = _blend(a, b, toBelly, by: 1);
  // (lifted over the hip on the way)
  return HandGoal(
    g.at + _v(0, math.sin(math.pi * toBelly) * 0.07 * s.k, 0),
    palm: g.palm,
    fingers: g.fingers,
    pole: g.pole,
  );
}

const _bedInLength = 5.8, _bedUpLength = 6.4;

// ---------------------------------------------------------------- the set

Everyday _stoolMove(
  String id,
  String label,
  double d,
  BodyScore score, {
  bool loop = false,
  HandAim? left,
  HandAim? right,
  List<Held> held = const [],
  double? seatAt,
  List<(double, double)> rests = const [(0, 1)],
}) => Everyday(
  id,
  label,
  d,
  score,
  loop: loop,
  left: left,
  right: right,
  furniture: const [_stool, _counter],
  held: held,
  seatAt: seatAt,
  rests: rests,
);

/// The bar and rest moves.
final everydayRest = <Everyday>[
  _stoolMove(
    'stoolSit',
    'Get onto a bar stool (once; stool behind, counter ahead)',
    3.3,
    _stoolSit,
    left: (s) => _stoolSitHand(s, 1),
    right: (s) => _stoolSitHand(s, -1),
    seatAt: 3.3,
    rests: const [(1.85, 0), (2.45, 1)],
  ),
  _stoolMove(
    'stoolIdle',
    'Sit at a counter on a stool (loop)',
    6.0,
    _stoolIdle,
    loop: true,
    left: (s) => _onCounter(s, 1),
    right: (s) => _onCounter(s, -1),
    seatAt: 0,
  ),
  _stoolMove(
    'stoolDrink',
    'Drink at the counter (once; a glass by the right hand)',
    4.6,
    _stoolDrink,
    left: (s) => _onCounter(s, 1),
    right: _stoolDrinkRight,
    held: const [
      Held(
        'glass',
        'right',
        take: _drinkTake,
        release: _drinkPut,
        from: _glassAt,
        to: _glassAt,
      ),
    ],
    seatAt: 0,
  ),
  _stoolMove(
    'stoolOff',
    'Get off a bar stool (once)',
    2.6,
    _stoolOff,
    left: (s) => _stoolOffHand(s, 1),
    right: (s) => _stoolOffHand(s, -1),
    seatAt: 0,
    rests: const [(0.35, 1), (1.0, 0)],
  ),
  Everyday(
    'sofaFlop',
    'Drop onto a sofa, worn out (once, then held; sofa behind)',
    3.2,
    _sofaFlop,
    left: (s) => _slumpLeft(s, _key([(1.3, 0), (2.3, 1)], s.t)),
    right: (s) => _slumpRight(s, _key([(1.1, 0), (2.0, 1)], s.t)),
    furniture: const [_sofa],
    seatAt: 3.2,
    rests: const [(0.6, 0), (0.85, 1)],
  ),
  Everyday(
    'sofaSlump',
    'Slumped on a sofa (loop)',
    5.6,
    _sofaSlump,
    loop: true,
    left: (s) => _slumpLeft(s, 1),
    right: (s) => _slumpRight(s, 1),
    furniture: const [_sofa],
    seatAt: 0,
  ),
  Everyday(
    'chairLounge',
    'Lounge in an armchair, playing with the hair (loop)',
    _loungeLength,
    _chairLounge,
    loop: true,
    left: (s) => _onChairArm(s, 1),
    right: _hairHand,
    furniture: const [_armchair],
    seatAt: 0,
  ),
  Everyday(
    'bedGetIn',
    'Get into bed (once; bed behind, the pillow to the right)',
    _bedInLength,
    _bedIn,
    left: (s) => _bedInHand(s, 1),
    right: _bedInRight,
    furniture: const [_bed],
    seatAt: _bedInLength,
    rests: const [(0.7, 0), (1.05, 1)],
  ),
  Everyday(
    'bedSleep',
    'Asleep in bed, on the back (loop)',
    6.0,
    _bedSleep,
    loop: true,
    left: (s) => _bedSleepHand(s, 1),
    right: (s) => _bedSleepHand(s, -1),
    furniture: const [_bed],
    seatAt: 0,
  ),
  Everyday(
    'bedGetUp',
    'Get out of bed (once)',
    _bedUpLength,
    _reversed(_bedIn, _bedInLength, _bedUpLength),
    left: _reversedAim((s) => _bedInHand(s, 1), _bedInLength, _bedUpLength),
    right: _reversedAim(_bedInRight, _bedInLength, _bedUpLength),
    furniture: const [_bed],
    seatAt: 0,
    rests: const [
      (0, 1),
      ((_bedInLength - 1.05) * _bedUpLength / _bedInLength, 1),
      ((_bedInLength - 0.7) * _bedUpLength / _bedInLength, 0),
    ],
  ),
];

/// Every everyday move, in the order the Moves page lists them.
final everydayAll = <Everyday>[
  ...everydayRest,
  ...everydayWork,
  ...everydayShop,
  ...everydayThings,
  ...everydayStack,
  ...everydayPhone,
  ...everydayStand,
  ...everydayTalk,
  ...everydayBeats,
  ...everydaySeat,
  ...everydaySleep,
  ...everydayHatch,
];

/// The everyday moves by id.
final everydayById = <String, Everyday>{
  for (final e in everydayAll) e.id: e,
  for (final e in everydayFirst) e.id: e,
};

/// The everyday moves' ids, in order.
final everydayIds = [for (final e in everydayAll) e.id];

/// The groups the Moves page shows them in.
final everydayGroups = <(String, List<String>)>[
  ('Everyday: bar and rest', [for (final e in everydayRest) e.id]),
  ('Everyday: work', [for (final e in everydayWork) e.id]),
  ('Everyday: shops', [for (final e in everydayShop) e.id]),
  ('Everyday: with things', [for (final e in everydayThings) e.id]),
  ('Everyday: carrying a stack', [for (final e in everydayStack) e.id]),
  ('Everyday: on the phone', [for (final e in everydayPhone) e.id]),
  ('Everyday: standing about', [for (final e in everydayStand) e.id]),
  ('Everyday: talking', [for (final e in everydayTalk) e.id]),
  ('Everyday: scene beats', [for (final e in everydayBeats) e.id]),
  ('Everyday: sitting and talking', [for (final e in everydaySeat) e.id]),
  ('Everyday: asleep', [for (final e in everydaySleep) e.id]),
  ('Everyday: in a hatch', [for (final e in everydayHatch) e.id]),
];

/// The hands hand_place.dart puts for each ([HandAim]s).
final everydayHands =
    <
      String,
      ({
        HandAim? left,
        HandAim? right,
        double? top,
        List<(double, double)> rests,
        DeckFeet? deck,
        StackPlay? stack,
      })
    >{
      for (final e in [...everydayAll, ...everydayFirst])
        if (e.left != null || e.right != null || e.seatAt != null)
          e.id: (
            left: e.left,
            right: e.right,
            top: e.seatAt == null ? null : e.furniture.first.top,
            rests: e.rests,
            deck: e.deck,
            stack: e.stack,
          ),
    };

/// The everyday moves as played.
final everydayMoves = <Move>[
  for (final e in everydayAll)
    e.made?.call() ??
        humanMove(
          scoredMove(
            Move(e.id, e.label, e.duration, const [], loop: e.loop),
            e.score,
          ),
        ),
];

/// A figure's size against the base figure's: its furniture is this much
/// bigger than the numbers here.
double everydayScale(Character c) => c.hipsY / 0.865;

double _r4(double v) => (v * 10000).round() / 10000;

/// A clip's `fit`: whether the hands of move [id] that belong at the face
/// (the mouth, the brow, the eyes) get there on the figure [rig], measured
/// on its own solved arms when the move was built for it (a big head on
/// short arms stays out of reach). Graded like the other fit markers: up
/// to 10 mm short is yellow, more is red; under 1 mm it is there. Null for
/// a move with no hand at the face. It never refuses anything. An arm that
/// hangs free in it and stays in the body or its clothes (free_arm.dart
/// could not clear it) is a conflict too.
Map<String, Object>? _faceFit(String id, Character rig) {
  final reach = faceReach[rig.root]?[id];
  if (reach == null) return null;
  var worst = 0.0;
  for (final r in reach) {
    worst = math.max(worst, r.short);
  }
  final far = [
    for (final r in reach)
      if (r.short >= 0.001) r,
  ];
  String level(double short) => short > 0.01 ? 'red' : 'yellow';
  final hangs = freeArmLeft[rig.root]?[id] ?? 0.0;
  final sunk = hangs > 0.012;
  return {
    'marker': sunk
        ? 'red'
        : far.isEmpty
        ? 'green'
        : level(worst),
    'handReachesFace': worst <= 0.01,
    'short': far.isEmpty ? 0.0 : _r4(worst),
    if (far.isNotEmpty || sunk)
      'conflicts': [
        for (final r in far)
          {
            'code': 'handShortOfFace',
            'level': level(r.short),
            'part': '${r.hand} hand',
            'into': r.place,
            'mm': (r.short * 1000).round(),
            'says':
                'the ${r.hand} hand stays ${(r.short * 1000).round()} mm short '
                'of the ${r.place}: the arm is too short for the head',
          },
        if (sunk)
          {
            'code': 'armInBody',
            'level': 'red',
            'part': '${freeArm(id) == 'L' ? 'left' : 'right'} arm',
            'into': 'body',
            'mm': (hangs * 1000).round(),
            'says':
                'the arm that hangs free is ${(hangs * 1000).round()} mm in '
                'the body or its clothes',
          },
      ],
    'blocks': false,
  };
}

/// The `fit` of a move played under a vehicle: whether the head, with its
/// hair and what is worn on it (a tall hat), stays under the vehicle's
/// underside on the figure [rig], measured on its own posed shape. Graded
/// like [_faceFit]. Null for any other move.
Map<String, Object>? _underFit(Everyday e, Character rig) {
  final under = e.furniture.where((f) => f.kind == 'vehicleUnderside');
  if (under.isEmpty) return null;
  final f = under.first, k = everydayScale(rig);
  final was = {for (final n in rig.joints.values) n: n.rotation.clone()};
  final hips = rig.joints['hips'], at = hips?.position.clone();
  final clip = buildClip(moveById(e.id)!, rig);
  final through = <String, double>{};
  for (var t = 0.0; t < clip.duration; t += 0.2) {
    restPose(rig);
    clip.apply(t);
    updateSkins(rig.root);
    for (final n in rig.root.children) {
      final skin = n.skin, mesh = n.mesh;
      if (skin == null || mesh == null) continue;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      final p = mesh.positions;
      for (var v = 0; v < mesh.vertexCount; v++) {
        final deep = p[v * 3 + 1] - f.top * k;
        if (deep <= 0 || (p[v * 3 + 2] - f.z * k).abs() > f.d / 2 * k) continue;
        var b = v * per;
        for (var q = 1; q < per; q++) {
          if (skin.weights[v * per + q] > skin.weights[b]) b = v * per + q;
        }
        if (skin.joints[skin.jointIndices[b]].name != 'head') continue;
        through[n.name] = math.max(through[n.name] ?? 0, deep);
      }
    }
  }
  for (final j in was.entries) {
    j.key.rotation = j.value;
  }
  if (at != null) hips!.position = at;
  var worst = 0.0;
  for (final v in through.values) {
    worst = math.max(worst, v);
  }
  final clear = worst < 0.001;
  final level = worst > 0.01 ? 'red' : 'yellow';
  return {
    'marker': clear ? 'green' : level,
    'headFitsUnder': worst <= 0.01,
    'through': clear ? 0.0 : _r4(worst),
    if (!clear)
      'conflicts': [
        {
          'code': 'headThroughVehicle',
          'level': level,
          'part': 'head',
          'into': 'vehicleUnderside',
          'mm': (worst * 1000).round(),
          'says':
              'the head or what is worn on it goes ${(worst * 1000).round()} '
              'mm through the underside of the vehicle',
        },
      ],
    'blocks': false,
  };
}

/// What a game needs to set move [id] up, for the figure [rig] its
/// [clip] is built for (a clip's extras `everyday`): the size of this
/// figure against the base figure's (`scale`), each piece of
/// `furniture` (`kind`, `at`: the middle of its top, `size`: how wide
/// along X and deep along Z; metres from the root, for this figure; the
/// piece the body sits or lies on has `rests`: the figure's own underside
/// is on its top), and what the hands hold
/// (`held`: `item`, `hand`, `attach`, when it is taken and let go, where
/// it stands before and after). Null for any other move.
Map<String, Object>? everydayExtras(String id, Character rig) {
  final e = everydayById[id];
  if (e == null) return null;
  final k = everydayScale(rig);
  List<double> p3((double, double, double) p) => [
    _r4(p.$1 * k),
    _r4(p.$2 * k),
    _r4(p.$3 * k),
  ];
  return {
    'everyday': {
      'scale': _r4(k),
      'fit': ?(_faceFit(id, rig) ?? _underFit(e, rig)),
      'furniture': [
        for (final (i, f) in e.furniture.indexed)
          {
            'kind': f.kind,
            'at': [_r4(f.x * k), _r4(f.top * k), _r4(f.z * k)],
            'size': [_r4(f.w * k), _r4(f.d * k)],
            if (f.out > 0)
              'pushedOut': [
                _r4(f.x * k),
                _r4(f.top * k),
                _r4((f.z + f.out) * k),
              ],
            if (f.arms case (final x, final top)?)
              'arms': {'out': _r4(x * k), 'top': _r4(top * k)},
            if (i == 0 && e.seatAt != null) 'rests': true,
          },
      ],
      if (e.startsAt case final p?) 'startsAt': p3(p),
      if (e.endsAt case final p?) 'endsAt': p3(p),
      if (e.workAt case final p?) 'workAt': p3(p),
      if (e.asleep.isNotEmpty) 'faces': _sleepFaces(e),
      if (e.cues.isNotEmpty)
        'cues': [
          for (final (name, at) in e.cues) {'name': name, 'at': at},
        ],
      if (e.held.isNotEmpty)
        'held': [
          for (final h in e.held)
            {
              'item': h.item,
              'hand': h.hand,
              'attach': h.hand == 'left' ? 'grip_L' : 'grip_R',
              'take': ?h.take,
              'release': ?h.release,
              if (h.from case final p?) 'from': p3(p),
              if (h.to case final p?) 'to': p3(p),
              if (h.size case final p?) 'size': p3(p),
              'turn': ?h.turn,
            },
        ],
    },
  };
}

/// The hand shapes move [id] is posed for where a hand holds something
/// ([Held.shape]); empty for a move that holds nothing.
Map<String, String> everydayHandShapes(String id) => {
  ...?everydayById[id]?.shapes,
  for (final h in everydayById[id]?.held ?? const <Held>[])
    if (!h.open) ...{
      if (h.hand != 'left') 'R': h.shape,
      if (h.hand != 'right') 'L': h.shape,
    },
};

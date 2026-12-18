/// Seating: who fits a seat, and a Character Creator person sat in it.
///
/// A sitter is measured from a character's spec ([Sitter.of]). A seat is
/// set for them ([fitSeat]): slid along its rails so the legs reach the
/// pedals and the hands the wheel, then, if the head does not clear the
/// roof, set down and reclined as far as the seat goes. The car is never
/// made bigger or smaller; the tallest person a seat takes is recorded
/// on it ([tallestFor], `CarSeat.tallest`).
///
/// [seatedPose] is the sit move for a car: hips on the seat's spot, the
/// back along the backrest, the head upright, feet on the pedals (or the
/// floor) and hands on the wheel (or the knees). Pure: [SeatedPose.apply]
/// puts it on a `FacetCharacter`.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show
        FacetCharacter,
        FacetLook,
        FacetModel,
        FacetSpec,
        FJ,
        facetBindJoints,
        facetJoints,
        flatHair,
        flattenHair,
        setClothFloor;
import 'package:engine3d/engine3d.dart';

import 'model.dart';
import 'mounts.dart';
import 'parts/interior.dart';
import 'parts/interior_build.dart' show steeringRim;

/// A person's measures, standing (metres).
class Sitter {
  const Sitter({
    required this.height,
    required this.hipsY,
    required this.legTopY,
    required this.kneeY,
    required this.ankleY,
    required this.neckY,
    required this.shoulderY,
    required this.shoulderX,
    required this.upperArm,
    required this.foreArm,
    required this.hand,
    required this.legX,
    required this.foot,
    this.headwear = const [],
    this.hair = const [],
    double? headY,
  }) : headY = headY ?? neckY + 0.0372 * height;

  /// A Character Creator person's. [headwear]: the shape of their head
  /// with what is on it that keeps its shape (a hat), and [hair]: their
  /// hair's ([headwearProfile]); none if not given.
  factory Sitter.of(
    FacetSpec s, {
    List<(double, double)> headwear = const [],
    List<(double, double)> hair = const [],
  }) => Sitter(
    height: s.height,
    hipsY: s.hipsY,
    legTopY: s.legTopY,
    kneeY: s.kneeY,
    ankleY: s.ankleY,
    neckY: s.neckY,
    shoulderY: s.shoulderY,
    shoulderX: s.shoulderX,
    upperArm: s.upperArm,
    foreArm: s.foreArm,
    hand: s.handLen,
    legX: s.legX,
    foot: s.footLen,
    headwear: headwear,
    hair: hair,
    headY: facetBindJoints(s)['head']!.y,
  );

  /// A person [height] tall with the base body's proportions.
  factory Sitter.ofHeight(double height) => Sitter(
    height: height,
    hipsY: 0.564 * height,
    legTopY: 0.538 * height,
    kneeY: 0.298 * height,
    ankleY: 0.054 * height,
    neckY: 0.799 * height,
    shoulderY: 0.781 * height,
    shoulderX: 0.127 * height,
    upperArm: 0.146 * height,
    foreArm: 0.135 * height,
    hand: 0.097 * height,
    legX: 0.053 * height,
    foot: 0.195 * height,
  );

  final double height, hipsY, legTopY, kneeY, ankleY, neckY;

  /// The head joint, standing (the head turns on it).
  final double headY;
  final double shoulderY, shoulderX, upperArm, foreArm, hand, legX, foot;

  /// The head with what keeps its shape on it (a hat), standing, seen
  /// from the side: how high it reaches over the top of the head
  /// (metres; below 0 under it) at each distance ahead of the neck
  /// (behind: below 0).
  final List<(double ahead, double up)> headwear;

  /// The hair, the same way: it can be flattened against a roof.
  final List<(double ahead, double up)> hair;

  /// How far the hair (or hat) stands over the head.
  double get hairOver =>
      [...headwear, ...hair].fold(0.0, (m, e) => math.max(m, e.$2));

  double get thigh => legTopY - kneeY;
  double get shin => kneeY - ankleY;
  double get leg => thigh + shin;

  /// Shoulder to the middle of the palm.
  double get reach => upperArm + foreArm + hand * 0.55;

  /// How far the hip joint sits above the cushion.
  double get rise => 0.046 * height;
}

/// The least a head clears the roof lining.
const headClearance = 0.02;

/// The least hair (or a hat) clears it: hair may come nearer than the
/// head, so short hair sits as if there were none.
const hairClearance = 0.005;

/// Where the head of [p] sitting with the hip joint at [hipX] and the
/// back leaning [lean] is (car x), measured as from the neck standing:
/// the neck leans with the back, the neck bone half as much, the head
/// upright ([seatedPose]).
double _neckX(Sitter p, double hipX, double lean) =>
    hipX -
    (p.neckY - p.hipsY) * math.sin(lean) -
    (p.headY - p.neckY) * math.sin(lean / 2);

/// How far [p] sitting with the hip joint at [hipX], [hipY] and the back
/// leaning [lean] is too high for the roof lining of [c] (0 or less:
/// clear): the top of the head under the roof, every part of the hair
/// (or hat) under the roof over it, its back slope included.
double _overRoof(
  Sitter p,
  CabinMount c,
  double hipX,
  double hipY,
  double lean, {
  bool head = true,
  bool hair = true,
}) {
  final top = _headTop(p, hipY, lean);
  final neckX = _neckX(p, hipX, lean);
  var over = head ? top + headClearance - c.headroomY : -1.0;
  // (The head with the hair over it flattened as far as it goes.)
  final hairAt = {for (final (a, u) in p.hair) a: u};
  for (final (ahead, up) in [
    if (head)
      for (final (a, u) in p.headwear)
        (a, u + math.min(flatHair, math.max(0.0, (hairAt[a] ?? u) - u))),
    if (hair) ...p.hair,
  ]) {
    over = math.max(
      over,
      top + up + hairClearance - c.headroomAt(neckX + ahead),
    );
  }
  return over;
}

/// How far the head of [p] (with a hat, not the hair) sitting as for
/// [_overRoof] (with hair flattened against it) is too far back for the
/// back glass of [c] (0 or less: clear).
double _overBack(
  Sitter p,
  CabinMount c,
  double hipX,
  double hipY,
  double lean,
) {
  final top = _headTop(p, hipY, lean);
  final neckX = _neckX(p, hipX, lean);
  var over = -1.0;
  for (final (ahead, up) in p.headwear) {
    // (The profile has the top of the head at each place: the back of
    // it reaches lower, to where the back glass may stand further
    // forward.)
    final back = math.max(backAt(c, top + up), backAt(c, top + up - 0.15));
    over = math.max(over, back + hairClearance + flatHair - (neckX + ahead));
  }
  return over;
}

/// How far a front seat slides on its rails: forward, back, and back
/// when a cage's hoop stands behind it.
const slideForward = 0.18, slideBack = 0.1, slideBackCage = 0.03;

/// How a seat is set for a sitter, and whether they fit.
class SeatFit {
  const SeatFit({
    required this.seat,
    required this.drop,
    required this.recline,
    required this.lean,
    required this.slide,
    required this.hip,
    required this.headTop,
    required this.top,
    required this.overRoof,
    this.hairOverRoof = 0,
    required this.roof,
    required this.reaches,
    required this.grips,
  });
  final CarSeat seat;

  /// The cushion set down by this much, the backrest leaning back this
  /// far (radians), the seat slid forward by this much (back: below 0).
  final double drop, recline, slide;

  /// How far the sitter's own back leans: with the backrest, or more
  /// upright where a driver sits up to reach the wheel.
  final double lean;

  /// The sitter's hip joint, the top of their head, and the top of
  /// their hair (or hat) over it.
  final Vector3 hip;
  final double headTop, top;

  /// How far the head (or a hat) is too high for the roof lining (0 or
  /// less: clear).
  final double overRoof;

  /// How far the hair is, with the seat set as far as it goes (0 or
  /// less: clear; over 0: it is flattened against the lining,
  /// [seatCharacter]).
  final double hairOverRoof;

  /// The hair is flattened against the roof lining to fit.
  bool get flattensHair => hairOverRoof > 1e-9;

  /// The roof lining over them.
  final double roof;

  /// The driver: the feet reach the pedals, the hands the wheel (true
  /// for a passenger).
  final bool reaches, grips;

  /// The head, hair and all, clears the roof.
  bool get headroom => overRoof <= 1e-9;

  bool get fits => headroom && reaches && grips;

  /// Why not, in words (null: they fit).
  String? get why => fits
      ? null
      : [
          if (!headroom)
            'the head is ${(overRoof * 1000).round()} '
                'mm too high for the roof',
          if (!reaches) 'the feet do not reach the pedals',
          if (!grips) 'the hands do not reach the wheel',
        ].join('; ');
}

/// Where the hands hold the rim: this far up from across (radians): ten
/// to two.
const _hold = 0.35;

/// Where the driver's ankle rests for a pedal at [z] across.
Vector3 _pedalAnkle(CabinMount c, Sitter p, double z) => Vector3(
  c.pedalMax.x - 0.035 - 0.66 * p.foot,
  c.floorY + p.ankleY + 0.015,
  z,
);

/// The top of the head of [p] sitting with the hip joint [hipY] up, the
/// back leaning [recline]: the neck leans with the back, the head stays
/// upright.
double _headTop(Sitter p, double hipY, double recline) =>
    hipY + (p.neckY - p.hipsY) * math.cos(recline) + (p.height - p.neckY);

/// [seat] (as the body has it: not raised by the ride height) set for
/// [p] in the cabin [c] with the interior [s].
SeatFit fitSeat(CabinMount c, InteriorSpec s, CarSeat seat, Sitter p) {
  final base = seat.cushionY + p.rise;
  // Along the rails (the driver's seat): so that the legs are bent as
  // on a chair, then forward as far as it takes to reach the pedals and
  // the wheel.
  var slide = 0.0;
  var reaches = true, grips = true;
  double Function(double drop, double recline)? check;
  if (seat.driver) {
    final back = s.cage == RollCage.none ? slideBack : slideBackCage;
    final (centre, axis, radius) = steeringRim(s.wheel, c);
    // (A hand's place on the rim, as [seatedPose] puts it.)
    final upw = axis.cross(Vector3(0, 0, 1)).normalized();
    final grip = centre + upw * (radius * math.sin(_hold)) + axis * 0.02;
    final across = radius * math.cos(_hold);
    double legGap(double sl, double hipY) {
      final root = Vector3(
        seat.hip.x + sl,
        hipY - (p.hipsY - p.legTopY),
        seat.hip.z,
      );
      return (_pedalAnkle(c, p, seat.hip.z) - root).length;
    }

    double armGap(double sl, double hipY, double lean) {
      final sh = p.shoulderY - p.hipsY;
      final shoulder = Vector3(
        seat.hip.x + sl - sh * math.sin(lean),
        hipY + sh * math.cos(lean),
        seat.hip.z + p.shoulderX,
      );
      final rim = Vector3(grip.x, grip.y, seat.hip.z + across);
      return (rim - shoulder).length;
    }

    // (Worked out at the seat as built; a seat set down or back for the
    // head is checked again below.)
    double solve(double Function(double) gap, double want) {
      var lo = -back, hi = slideForward;
      if (gap(hi) > want) return hi;
      if (gap(lo) <= want) return lo;
      for (var i = 0; i < 24; i++) {
        final mid = (lo + hi) / 2;
        gap(mid) > want ? lo = mid : hi = mid;
      }
      return hi;
    }

    final comfy = solve((sl) => legGap(sl, base), 0.84 * p.leg);
    final arms = solve((sl) => armGap(sl, base, seat.recline), 0.94 * p.reach);
    // (Never so far forward that the knees jam.)
    final jam = solve((sl) => legGap(sl, base), 0.5 * p.leg);
    slide = math.min(math.max(comfy, arms), math.max(jam, comfy));
    check = (drop, recline) {
      // (The seat set down or back for the head: forward again as far
      // as the arms need.)
      final arms = solve(
        (sl) => armGap(sl, base - drop, recline),
        0.94 * p.reach,
      );
      slide = math.min(math.max(slide, arms), math.max(jam, slide));
      reaches = legGap(slide, base - drop) <= 0.99 * p.leg;
      // Arms too short for the wheel from the backrest: the driver sits
      // up off it, as far as the roof lets the head.
      final most = 0.985 * (p.upperArm + p.foreArm) + 0.55 * p.hand;
      var l = recline;
      while (armGap(slide, base - drop, l) > most &&
          l > 0 &&
          _overRoof(
                p,
                c,
                seat.hip.x + slide,
                base - drop,
                math.max(0, l - 0.01),
              ) <=
              1e-9) {
        l = math.max(0, l - 0.01);
      }
      grips = armGap(slide, base - drop, l) <= most;
      return l;
    };
  }
  // Down, then back, until the head (and the hair) clears the roof.
  var drop = 0.0, recline = seat.recline;
  bool clear() =>
      _overRoof(p, c, seat.hip.x + slide, base - drop, recline) <= 1e-9;
  while (!clear() && drop + 1e-9 < seat.maxDrop) {
    drop = math.min(seat.maxDrop, drop + 0.005);
  }
  // (Back no further than the head itself, hair flattened, stays clear
  // of the roof's back slope and the back glass.)
  double headOver(double r) =>
      _overRoof(p, c, seat.hip.x + slide, base - drop, r, hair: false);
  double headBack(double r) =>
      _overBack(p, c, seat.hip.x + slide, base - drop, r);
  while (!clear() && recline + 1e-9 < seat.maxRecline) {
    final next = math.min(seat.maxRecline, recline + 0.01);
    if (headOver(recline) <= 1e-9 && headOver(next) > 1e-9) break;
    if (headBack(next) > 1e-9 && headBack(next) > headBack(recline)) break;
    recline = next;
  }
  final lean = check?.call(drop, recline) ?? recline;
  return SeatFit(
    seat: seat,
    drop: drop,
    recline: recline,
    lean: lean,
    slide: slide,
    hip: Vector3(seat.hip.x + slide, base - drop, seat.hip.z),
    headTop: _headTop(p, base - drop, lean),
    top: _headTop(p, base - drop, lean) + p.hairOver,
    overRoof: _overRoof(
      p,
      c,
      seat.hip.x + slide,
      base - drop,
      lean,
      hair: false,
    ),
    hairOverRoof: _overRoof(
      p,
      c,
      seat.hip.x + slide,
      base - drop,
      lean,
      head: false,
    ),
    roof: c.headroomY,
    reaches: reaches,
    grips: grips,
  );
}

/// The tallest person (of the base proportions, to the centimetre) who
/// fits [seat], set down and back as far as it goes: the head clears the
/// roof (and a driver still holds the wheel).
double tallestFor(CabinMount c, InteriorSpec s, CarSeat seat) {
  var best = 0.0;
  for (var cm = 90; cm <= 240; cm++) {
    final f = fitSeat(c, s, seat, Sitter.ofHeight(cm / 100));
    if (!f.headroom) break;
    if (f.fits) best = cm / 100;
  }
  return best;
}

/// The shortest person (of the base proportions) who drives from [seat]:
/// the feet on the pedals, the hands on the wheel, the seat slid right
/// forward.
double shortestFor(CabinMount c, InteriorSpec s, CarSeat seat) {
  for (var cm = 90; cm <= 240; cm++) {
    final f = fitSeat(c, s, seat, Sitter.ofHeight(cm / 100));
    if (f.reaches && f.grips) return cm / 100;
  }
  return 0;
}

/// [seats] with the tallest (and for the driver the shortest) person
/// each takes worked out.
List<CarSeat> measuredSeats(
  CabinMount c,
  InteriorSpec s,
  List<CarSeat> seats,
) => [
  for (final seat in seats)
    seat.copyWith(
      tallest: tallestFor(c, s, seat),
      shortest: seat.driver ? shortestFor(c, s, seat) : 0,
    ),
];

// --- The pose ---------------------------------------------------------------

/// How far back hair may reach at height [y] in [c] (car x): the back
/// glass (or a folding top's back) over its foot, the end of the floor
/// under it.
double backAt(CabinMount c, double y) {
  final foot = c.backFoot;
  if (foot == null) return c.rearX;
  if (y < foot.$2 || c.headroomY <= foot.$2) {
    return math.max(c.rearX, foot.$1);
  }
  final t = ((y - foot.$2) / (c.headroomY - foot.$2)).clamp(0.0, 1.0);
  return foot.$1 + (c.roofRearX - foot.$1) * t;
}

/// A person sat in a seat: where the character's root goes in the car,
/// the hips in the character and each joint's turn.
class SeatedPose {
  SeatedPose._(this.fit, this.root, this.hips, this.rotations, this.joints);

  /// How the seat is set for them.
  final SeatFit fit;

  /// The character's root in car space (it faces the car's front).
  final Vector3 root;

  /// The hips joint in the character.
  final Vector3 hips;

  /// Each joint's turn against its parent, by joint name.
  final Map<String, Quaternion> rotations;

  /// Where each joint is in car space, and the 'headTop', 'palmL',
  /// 'palmR', 'toeL' and 'toeR' points.
  final Map<String, Vector3> joints;

  static final _yaw = Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2);

  /// Sits [who] this way (call `who.animate` after, as after any pose).
  void apply(FacetCharacter who) {
    who.root
      ..position = root.clone()
      ..rotation = _yaw;
    for (final name in facetJoints) {
      who.joints[name]!.rotation = rotations[name] ?? Quaternion.identity();
    }
    who.joints['hips']!.position = hips.clone();
  }
}

const _parent = {
  'spine': 'hips',
  'chest': 'spine',
  'neck': 'chest',
  'head': 'neck',
  'upperArmL': 'chest',
  'lowerArmL': 'upperArmL',
  'handL': 'lowerArmL',
  'upperArmR': 'chest',
  'lowerArmR': 'upperArmR',
  'handR': 'lowerArmR',
  'upperLegL': 'hips',
  'lowerLegL': 'upperLegL',
  'footL': 'lowerLegL',
  'upperLegR': 'hips',
  'lowerLegR': 'upperLegR',
  'footR': 'lowerLegR',
};

/// [v] turned by [q], the way the engine turns a node.
Vector3 _turn(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

/// The turn that takes the frame ([d0] along, [p0] beside it) to the
/// frame ([d1], [p1]).
Quaternion _aim(Vector3 d0, Vector3 p0, Vector3 d1, Vector3 p1) {
  List<Vector3> frame(Vector3 d, Vector3 p) {
    final e1 = d.normalized();
    var e3 = p - e1 * p.dot(e1);
    if (e3.length < 1e-6) {
      e3 = Vector3(1, 0, 0) - e1 * e1.x;
      if (e3.length < 1e-6) e3 = Vector3(0, 1, 0) - e1 * e1.y;
    }
    e3.normalize();
    return [e1, e3.cross(e1), e3];
  }

  final a = frame(d0, p0), b = frame(d1, p1);
  // R = B * A^T.
  double m(int r, int c) =>
      b[0][r] * a[0][c] + b[1][r] * a[1][c] + b[2][r] * a[2][c];
  final tr = m(0, 0) + m(1, 1) + m(2, 2);
  double x, y, z, w;
  if (tr > 0) {
    final s = math.sqrt(tr + 1) * 2;
    w = s / 4;
    x = (m(2, 1) - m(1, 2)) / s;
    y = (m(0, 2) - m(2, 0)) / s;
    z = (m(1, 0) - m(0, 1)) / s;
  } else if (m(0, 0) > m(1, 1) && m(0, 0) > m(2, 2)) {
    final s = math.sqrt(1 + m(0, 0) - m(1, 1) - m(2, 2)) * 2;
    w = (m(2, 1) - m(1, 2)) / s;
    x = s / 4;
    y = (m(0, 1) + m(1, 0)) / s;
    z = (m(0, 2) + m(2, 0)) / s;
  } else if (m(1, 1) > m(2, 2)) {
    final s = math.sqrt(1 + m(1, 1) - m(0, 0) - m(2, 2)) * 2;
    w = (m(0, 2) - m(2, 0)) / s;
    x = (m(0, 1) + m(1, 0)) / s;
    y = s / 4;
    z = (m(1, 2) + m(2, 1)) / s;
  } else {
    final s = math.sqrt(1 + m(2, 2) - m(0, 0) - m(1, 1)) * 2;
    w = (m(1, 0) - m(0, 1)) / s;
    x = (m(0, 2) + m(2, 0)) / s;
    y = (m(1, 2) + m(2, 1)) / s;
    z = s / 4;
  }
  return Quaternion(x, y, z, w)..normalize();
}

/// [spec] sat in [seat] of [car], the seat set for them ([fit]: as
/// [fitSeat] sets it if not given). The driver holds the wheel and has
/// the feet on the pedals; a passenger's feet are on the floor, the
/// hands on the knees.
SeatedPose seatedPose(
  FacetSpec spec,
  CarModel car,
  CarSeat seat, {
  SeatFit? fit,
  List<(double, double)> headwear = const [],
  List<(double, double)> hair = const [],
}) {
  final c = car.mounts.cabin, lift = car.lift;
  final p = Sitter.of(spec, headwear: headwear, hair: hair);
  // (The model's seats stand at the ride height; the cabin mount does
  // not.)
  final asBuilt = seat.copyWith(
    hip: seat.hip - Vector3(0, lift, 0),
    pivot: seat.pivot,
  );
  final f = fit ?? fitSeat(c, car.interior, asBuilt, p);
  final bind = facetBindJoints(spec);
  // The character's own space: x to its left (the car's -z), z ahead
  // (the car's +x), its root under the hips on the car's ground line.
  final root = Vector3(f.hip.x, lift, f.hip.z);
  Vector3 toLocal(Vector3 v) => Vector3(root.z - v.z, v.y - lift, v.x - root.x);
  Vector3 toCar(Vector3 v) => Vector3(root.x + v.z, v.y + lift, root.z - v.x);

  final world = <String, Quaternion>{};
  final at = <String, Vector3>{};
  final local = <String, Quaternion>{};
  void place(String name, Quaternion q) {
    final up = _parent[name];
    if (up == null) {
      at[name] = Vector3(0, f.hip.y, 0);
    } else {
      at[name] = at[up]! + _turn(world[up]!, bind[name]! - bind[up]!);
    }
    world[name] = q;
    local[name] = up == null ? q : world[up]!.conjugated() * q;
  }

  final side = Vector3(1, 0, 0);
  final lean = Quaternion.axisAngle(side, -f.lean);
  place('hips', lean);
  place('spine', lean);
  place('chest', lean);
  // The neck and the head bring the face back upright.
  place('neck', Quaternion.axisAngle(side, -f.lean * 0.5));
  place('head', Quaternion.identity());

  // Two bones from [from] to [to] ([a] and [b] long), bent towards
  // [pole]: the middle joint.
  (Vector3 mid, Vector3 end) reach2(
    Vector3 from,
    Vector3 to,
    double a,
    double b,
    Vector3 pole,
  ) {
    var d = to - from;
    final most = (a + b) * 0.985;
    if (d.length > most) d = d.normalized() * most;
    final len = math.max(d.length, (a - b).abs() + 1e-4);
    final dir = d.normalized();
    final x = (a * a - b * b + len * len) / (2 * len);
    final h = math.sqrt(math.max(0, a * a - x * x));
    var n = pole - dir * pole.dot(dir);
    n = n.length < 1e-6 ? Vector3(0, 1, 0) : n.normalized();
    return (from + dir * x + n * h, from + dir * len);
  }

  final (rimC, rimAxis, rimR) = steeringRim(car.interior.wheel, c);
  final frontSeat = car.seats.where((s) => s.row == 0).firstOrNull;
  for (final (n, k) in [('L', 1.0), ('R', -1.0)]) {
    // The leg.
    place('upperLeg$n', Quaternion.identity());
    final hipAt = at['upperLeg$n']!;
    final thigh = (bind['lowerLeg$n']! - bind['upperLeg$n']!).length;
    final shin = (bind['foot$n']! - bind['lowerLeg$n']!).length;
    final Vector3 ankle;
    var pitch = 0.0;
    var splay = 0.3;
    if (seat.driver) {
      // (The pedals do not change sides with the wheel: the right foot
      // is over the accelerator.)
      ankle = toLocal(
        _pedalAnkle(c, p, asBuilt.hip.z - k * 0.1) + Vector3(0, lift, 0),
      );
      pitch = 0.6;
    } else {
      // Feet on the floor, as far ahead as there is room.
      final room = seat.row == 0
          ? c.pedalMax.x - 0.12 - f.hip.x
          : (frontSeat == null ? 0.5 : frontSeat.hip.x - 0.3 - f.hip.x);
      final ahead = math.min(0.78 * (thigh + shin), math.max(0.25, room));
      ankle = Vector3(
        hipAt.x + k * 0.02,
        c.floorY + p.ankleY + 0.008,
        hipAt.z + ahead,
      );
    }
    var (knee, foot) = reach2(
      hipAt,
      ankle,
      thigh,
      shin,
      Vector3(k * splay, 1, 0),
    );
    if (seat.driver) {
      // A knee that would come up under the wheel goes out beside it,
      // as far as the door leaves room.
      final rimLow = rimC.y - rimR - 0.09;
      final wall = c.doorHalfWidth - 0.1 * p.height / 1.75;
      // (And not over the middle into the next seat.)
      bool inside(Vector3 v) {
        final z = root.z - v.x;
        return z.abs() <= wall && (root.z.abs() < 0.05 || z * root.z > 0);
      }

      if (knee.y > rimLow) {
        for (splay = 1.1; splay > 0.3; splay -= 0.1) {
          (knee, foot) = reach2(
            hipAt,
            ankle,
            thigh,
            shin,
            Vector3(k * splay, 1, 0),
          );
          if (inside(knee)) break;
        }
      }
    }
    final bend = knee - (hipAt + foot) / 2.0;
    final front = bend.length < 1e-5 ? Vector3(0, 1, 0) : bend;
    final ahead = Vector3(0, 0, 1);
    place(
      'upperLeg$n',
      _aim(
        bind['lowerLeg$n']! - bind['upperLeg$n']!,
        ahead,
        knee - hipAt,
        front,
      ),
    );
    place(
      'lowerLeg$n',
      _aim(bind['foot$n']! - bind['lowerLeg$n']!, ahead, foot - knee, front),
    );
    final footTurn = Quaternion.axisAngle(side, -pitch);
    place('foot$n', footTurn);
    at['toe$n'] = at['foot$n']! + _turn(footTurn, Vector3(0, 0, 0.7 * p.foot));

    // The arm.
    place('upperArm$n', Quaternion.identity());
    final shoulder = at['upperArm$n']!;
    final Vector3 palm;
    if (seat.driver) {
      // Ten to two on the rim.
      final across = Vector3(0, 0, 1);
      final upw = rimAxis.cross(across).normalized();
      palm = toLocal(
        rimC +
            across * (-k * rimR * math.cos(_hold)) +
            upw * (rimR * math.sin(_hold)) +
            rimAxis * 0.02 +
            Vector3(0, lift, 0),
      );
    } else {
      palm =
          hipAt + (knee - hipAt) * 0.8 + Vector3(0, 0.07 * p.height / 1.75, 0);
    }
    final toPalm = palm - shoulder;
    final wrist = palm - toPalm.normalized() * (p.hand * 0.55);
    // (The elbows out, as far as the door leaves room.)
    final room = c.doorHalfWidth - 0.07 * p.height / 1.75;
    var (elbow, hand) = reach2(
      shoulder,
      wrist,
      p.upperArm,
      p.foreArm,
      Vector3(k * 0.7, -1, -0.25),
    );
    for (var o = 0.5; (root.z - elbow.x).abs() > room && o > -0.75; o -= 0.2) {
      (elbow, hand) = reach2(
        shoulder,
        wrist,
        p.upperArm,
        p.foreArm,
        Vector3(k * o, -1, -0.25),
      );
    }
    final out = elbow - (shoulder + hand) / 2.0;
    final behind = out.length < 1e-5 ? Vector3(0, 0, -1) : out;
    final aft = Vector3(0, 0, -1);
    place(
      'upperArm$n',
      _aim(
        bind['lowerArm$n']! - bind['upperArm$n']!,
        aft,
        elbow - shoulder,
        behind,
      ),
    );
    final fore = _aim(
      bind['hand$n']! - bind['lowerArm$n']!,
      aft,
      hand - elbow,
      behind,
    );
    place('lowerArm$n', fore);
    // The hand turns to its hold.
    final grasp = palm - hand;
    final turn = grasp.length < 1e-5
        ? fore
        : _aim(Vector3(0, -1, 0), aft, grasp, behind);
    place('hand$n', turn);
    at['palm$n'] = at['hand$n']! + _turn(turn, Vector3(0, -p.hand * 0.55, 0));
  }
  at['headTop'] = at['head']! + Vector3(0, spec.height - bind['head']!.y, 0);
  return SeatedPose._(f, root, Vector3(0, f.hip.y, 0), local, {
    for (final e in at.entries) e.key: toCar(e.value),
  });
}

/// [m]'s head seen from the side, standing, for [Sitter.headwear] (the
/// head and what keeps its shape on it, a hat; [hair] false) or
/// [Sitter.hair] (the hair; [hair] true): in 2 cm steps ahead of the
/// neck (behind: below 0), how far over the top of the head it reaches
/// there. Measured on the model's own corners, those that move with the
/// head.
List<(double, double)> headwearProfile(FacetModel m, {bool hair = false}) {
  const step = 0.02;
  final neck = facetBindJoints(m.spec)['neck']!;
  final height = m.spec.height;
  final most = <int, double>{};
  for (final e in m.parts.entries) {
    if ((e.key == 'hair') != hair) continue;
    final part = e.value;
    final pos = part.mesh.positions, j = part.joints, w = part.weights;
    for (var v = 0; v < part.mesh.vertexCount; v++) {
      var head = 0.0;
      for (var k = 0; k < 4; k++) {
        if (j[v * 4 + k] == FJ.head) head += w[v * 4 + k];
      }
      if (head < 0.5) continue;
      final at = ((pos[v * 3 + 2] - neck.z) / step).round();
      final up = pos[v * 3 + 1] - height;
      if (up > (most[at] ?? double.negativeInfinity)) most[at] = up;
    }
  }
  final keys = most.keys.toList()..sort();
  return [
    for (final k in keys)
      if (most[k]! > -0.3) (k * step, most[k]!),
  ];
}

/// Whether whoever sits in [seat] holds the steering wheel: the driver's
/// hands close round its rim ([seatedModel]; in a character's file the
/// seat's clip closes them, `SeatedExport.clip`).
bool seatGrips(CarSeat seat) => seat.driver;

/// [spec] built to sit in [seat]: for the driver's seat with both hands
/// closed round the wheel ([seatGrips]), otherwise open. Build the people
/// put in a car's seats with this, then [seatCharacter] them.
FacetModel seatedModel(
  FacetSpec spec,
  CarSeat seat, [
  FacetLook look = FacetLook.ps1,
]) => FacetModel.holding(
  spec,
  look,
  left: seatGrips(seat),
  right: seatGrips(seat),
);

/// [who] sat in [seat] of [car]: the seat is set for them
/// (`Car.setSeat`) and they are put in the car's scene. Returns how
/// they sit. (A driver built with [seatedModel] holds the wheel.)
SeatedPose seatCharacter(FacetCharacter who, Car car, CarSeat seat) {
  final pose = seatedPose(
    who.model.spec,
    car.model,
    seat,
    headwear: headwearProfile(who.model),
    hair: headwearProfile(who.model, hair: true),
  );
  car.setSeat(
    seat,
    drop: pose.fit.drop,
    recline: pose.fit.recline,
    slide: pose.fit.slide,
  );
  pose.apply(who);
  if (!car.root.children.contains(who.root)) car.root.add(who.root);
  // (Long clothes hang to the cabin floor and lie on it, not through it
  // to the road; `setClothFloor(who.root, clothFloor)` when they get out.)
  setClothFloor(
    who.root,
    car.model.mounts.cabin.floorY + car.model.lift - who.root.position.y,
  );
  who.animate(0);
  final (ceiling, back, sides) = hairLimits(car.model, pose, who.model.spec);
  flattenHair(who, ceiling, back: back, sides: sides);
  return pose;
}

/// Where the hair of a person sat as [pose] in [car] may reach, in their
/// own standing space (as `flattenHair` takes it): hair still too tall
/// with the seat as far down and back as it goes is flattened against the
/// lining over it (the head sits upright, so up is up and ahead is the
/// car's +x, the person's left the car's -z); hair poking out at the back
/// glass or the sides is pressed in flat against them.
(
  double Function(double z) ceiling,
  double Function(double y) back,
  (double, double) sides,
)
hairLimits(CarModel car, SeatedPose pose, FacetSpec spec) {
  final c = car.mounts.cabin, lift = car.lift;
  final head = pose.joints['head']!;
  final bind = facetBindJoints(spec)['head']!;
  final side = math.min(
    c.halfWidth,
    math.min(c.doorHalfWidth, c.roofHalfWidth),
  );
  return (
    // (Where the seat was not set for flattening, only what would still
    // go through the lining.)
    (z) =>
        c.headroomAt(head.x + (z - bind.z)) +
        lift -
        (pose.fit.flattensHair ? hairClearance : 0) -
        head.y +
        bind.y,
    (y) =>
        backAt(c, head.y + (y - bind.y) - lift) +
        hairClearance -
        head.x +
        bind.z,
    (
      bind.x + head.z - side + hairClearance,
      bind.x + head.z + side - hairClearance,
    ),
  );
}

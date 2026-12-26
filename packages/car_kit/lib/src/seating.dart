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

import 'driver_moves.dart' show DriverAct;
import 'model.dart';
import 'mounts.dart';
import 'parts/interior.dart';
import 'parts/interior_build.dart' show steeringRim;
import 'seated_export.dart' show hatOffNode, hatSpot, seatedHatOff;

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
    this.legRings,
  }) : headY = headY ?? neckY + 0.0372 * height;

  /// A Character Creator person's. [headwear]: the shape of their head
  /// with what is on it that keeps its shape (a hat), and [hair]: their
  /// hair's ([headwearProfile]); none if not given. [legs]: how thick
  /// the legs are with all they wear ([legProfile]; not given: the
  /// legs' own rings).
  factory Sitter.of(
    FacetSpec s, {
    List<(double, double)> headwear = const [],
    List<(double, double)> hair = const [],
    List<(double, double)>? legs,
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
    legRings: [for (final r in s.leg) (r.t, math.max(r.rx, r.rz) + r.z.abs())],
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

  /// How thick the leg is, clothes and all: its half thickness at each
  /// place along it (0 the hip, 1 the knee, 2 the ankle), in order (not
  /// given: the base body's, for its height).
  final List<(double t, double r)>? legRings;

  /// The leg's half thickness at [t] along it ([legRings]); with the knee
  /// bent [bend] (radians, 0: straight), on the outside of the bend: the
  /// knee's own ring is drawn in there (each of its corners goes half
  /// with the thigh, half with the shin) to cos(bend / 2) of its size,
  /// and the leg runs straight from it to the rings either side.
  double legR(double t, {double bend = 0}) => _ringAt(legRingsBent(bend), t);

  /// The leg's rings ([legRings]) with the knee bent [bend] (radians).
  List<(double, double)> legRingsBent(double bend) {
    var rings =
        legRings ??
        [(0.0, 0.05 * height), (1.0, 0.032 * height), (2.0, 0.03 * height)];
    if (bend > 0) {
      final knee = (1 + math.cos(bend / 2)) / 2;
      final hasKnee = rings.any((r) => (r.$1 - 1).abs() < 0.05);
      final straight = _ringAt(rings, 1);
      rings = [
        for (final r in rings)
          if ((r.$1 - 1).abs() < 0.05) (r.$1, r.$2 * knee) else r,
        if (!hasKnee) (1.0, straight * knee),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
    }
    return rings;
  }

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
  var over = head ? top + headClearance - c.ceilingY : -1.0;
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
      top + up + hairClearance - c.ceilingAt(neckX + ahead),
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

/// Where a sitter's leg is furthest into the car: which leg ('left',
/// 'right': the sitter's own), which part of it ('thigh', 'knee',
/// 'shin'), into what ('steering wheel', 'steering column', 'dash') and
/// how far (metres; 0 or less: clear by that much).
class LegHit {
  const LegHit(this.side, this.part, this.what, this.into);
  final String side, part, what;
  final double into;
}

/// The worst of [a] and [b] (the one furthest in).
LegHit? _worse(LegHit? a, LegHit? b) =>
    a == null || (b != null && b.into > a.into) ? b : a;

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
    this.hold = holdHigh,
    this.knees = true,
    this.kneesFirst = false,
    this.kneesInto = -1,
    this.handsShort = 0,
    this.legHit,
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
  /// for a passenger). Whether the feet reach is not judged ([fits]):
  /// only what a player sees counts. Where the hands do not reach it, the seated pose
  /// rests them on the knees ([seatedPose]).
  final bool reaches, grips;

  /// Where the driver's hands hold the rim: this far up from straight
  /// across (radians): [holdHigh] (ten to two) where the arms reach it,
  /// lower, down to [holdLow] (a quarter to three), where they only
  /// reach that far.
  final double hold;

  /// The driver's legs clear the steering wheel (rim, spokes, hub and
  /// column) and the dash: the seat goes back as far as it takes, the
  /// knees out beside the wheel. False: they do not even with the seat
  /// right back.
  final bool knees;

  /// The driver's hands would reach the wheel from further forward, but
  /// there the knees would hit it: the seat stays back, the hands short.
  final bool kneesFirst;

  /// How far the legs are into the steering wheel, its column or the
  /// dash, the worst (metres; 0 or less: clear).
  final double kneesInto;

  /// How far the driver's hands are short of the wheel's rim at the
  /// lowest hold (metres; 0 or less: they hold it).
  final double handsShort;

  /// Where the legs come nearest to (or furthest into) the steering
  /// wheel, its column or the dash (null: not worked out, a rear seat).
  final LegHit? legHit;

  /// The head, hair and all, clears the roof.
  bool get headroom => overRoof <= 1e-9;

  /// Judged only on what a player sees: the head under the roof, the
  /// hands on the wheel, the knees clear of it and the dash (the feet
  /// and the pedals are not judged: [reaches] says where they miss).
  bool get fits => headroom && grips && knees;

  /// Why not, in words (null: they fit).
  String? get why => fits
      ? null
      : [
          if (!headroom)
            'the head is ${(overRoof * 1000).round()} '
                'mm too high for the roof',
          if (!grips)
            kneesFirst
                ? 'the hands do not reach the wheel with the knees clear '
                      'of it'
                : 'the hands do not reach the wheel',
          if (!knees)
            seat.driver
                ? 'the knees hit the steering wheel or the dash'
                : 'the knees hit the dash',
        ].join('; ');
}

/// Where the hands hold the rim, up from straight across (radians): ten
/// to two where the arms reach it, down to a quarter to three where
/// they only reach that far.
const holdHigh = 0.35, holdLow = 0.0;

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

/// The palm's place on the rim [rim] (`steeringRim`) held [hold] up
/// from across, the left hand ([k] 1: the car's -z side) or the right
/// (-1).
Vector3 _rimHold((Vector3, Vector3, double) rim, double hold, double k) =>
    rimHold(rim, hold, k);

/// The palm's place on the rim [rim] (`steeringRim`, car space as built)
/// held [hold] up from across, the left hand ([k] 1: the car's -z side)
/// or the right (-1), the wheel turned [turn] (radians about the rim's
/// axis, which points at the driver: + turns left, the rim's top going to
/// the driver's left; the hand goes round with it).
Vector3 rimHold(
  (Vector3, Vector3, double) rim,
  double hold,
  double k, {
  double turn = 0,
}) {
  final (centre, axis, radius) = rim;
  final across = Vector3(0, 0, 1);
  final upw = axis.cross(across).normalized();
  final off =
      across * (-k * radius * math.cos(hold)) + upw * (radius * math.sin(hold));
  return centre +
      (turn == 0 ? off : _turn(Quaternion.axisAngle(axis, turn), off)) +
      axis * 0.02;
}

/// Two bones from [from] to [to] ([a] and [b] long), bent towards
/// [pole]: the middle joint and the end (short of [to] where it is out
/// of reach).
(Vector3 mid, Vector3 end) _reach2(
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

/// The driver's leg, in the cabin [c] as built: from the hip joint [hip]
/// to the ankle at the pedal [ankle], [thigh] and [shin] long, as thick
/// as [p]'s, the left ([k] 1) or the right (-1), the seat's middle
/// [seatZ] across. A knee that would come up under the wheel [w] goes
/// out beside it, as far as the door (and the car's middle) leaves room;
/// a leg that would still be into the wheel or the dash is bent the way,
/// in or out, that keeps it clearest. The knee and the ankle.
(Vector3 knee, Vector3 foot) _driverLeg(
  CabinMount c,
  SteeringWheel w,
  Sitter p,
  Vector3 hip,
  Vector3 ankle,
  double thigh,
  double shin,
  double k,
  double seatZ,
) {
  // (Bent up and a little out: the person's left is the car's -z.)
  (Vector3, Vector3) bent(double splay) =>
      _reach2(hip, ankle, thigh, shin, Vector3(0, 1, -k * splay));
  var (knee, foot) = bent(0.3);
  final (centre, _, radius) = steeringRim(w, c);
  final rimLow = centre.y - radius - 0.09;
  final wall = c.doorHalfWidth - 0.1 * p.height / 1.75;
  // (And not over the middle into the next seat.)
  bool inside(Vector3 v) =>
      v.z.abs() <= wall && (seatZ.abs() < 0.05 || v.z * seatZ > 0);
  if (knee.y > rimLow) {
    for (var splay = 1.1; splay > 0.3; splay -= 0.1) {
      (knee, foot) = bent(splay);
      if (inside(knee)) break;
    }
  }
  var into = _legInto(c, w, p, hip, knee, foot);
  if (into > -_legClearance) {
    for (var splay = 1.1; splay > -0.65; splay -= 0.1) {
      final (kn, ft) = bent(splay);
      if (!inside(kn)) continue;
      final i = _legInto(c, w, p, hip, kn, ft);
      if (i < into - 1e-4) (knee, foot, into) = (kn, ft, i);
    }
  }
  return (knee, foot);
}

/// A passenger's leg in the front row, in the cabin [c] as built (the
/// wheel [w]): from the hip joint [hip], the hips [hipX] along, [thigh]
/// and [shin] long, the left ([k] 1) or the right (-1): the foot flat on
/// the floor as far ahead as there is room before the footwell's end,
/// or, where the leg would be into the dash there, as much nearer as
/// keeps it clear. The knee and the ankle.
(Vector3 knee, Vector3 foot) _passengerLeg(
  CabinMount c,
  SteeringWheel w,
  Sitter p,
  Vector3 hip,
  double hipX,
  double k,
  double thigh,
  double shin,
) {
  final room = c.pedalMax.x - 0.12 - hipX;
  final most = math.min(0.78 * (thigh + shin), math.max(0.25, room));
  (Vector3, Vector3) leg(double ahead) => _reach2(
    hip,
    Vector3(hip.x + ahead, c.floorY + p.ankleY + 0.008, hip.z - k * 0.02),
    thigh,
    shin,
    Vector3(0, 1, -k * 0.3),
  );
  for (var ahead = most; ahead > 0.25 - 1e-9; ahead -= 0.02) {
    final (knee, foot) = leg(ahead);
    if (_legInto(c, w, p, hip, knee, foot, flatFoot: true) <=
        -_passengerClearance) {
      return (knee, foot);
    }
  }
  return leg(most);
}

/// How far a leg ([hip] to [knee] to [ankle], as thick as [p]'s) is into
/// the steering wheel of [w] (rim, spokes and hub: a disc the rim's size
/// and the wheel's depth), its column or the dash of [c] (0 or less:
/// clear). [flatFoot]: the foot stands flat on the floor, the skin over
/// the ankle going with it, upright, not with the leaning shin. [hit]
/// hears, at each place along the leg, how far it is into the worst of
/// them, which ('steering wheel', 'steering column', 'dash') and which
/// part of the leg ('thigh', 'knee', 'shin').
double _legInto(
  CabinMount c,
  SteeringWheel w,
  Sitter p,
  Vector3 hip,
  Vector3 knee,
  Vector3 ankle, {
  bool flatFoot = false,
  void Function(double into, String what, String part)? hit,
}) {
  final (centre, axis, radius) = steeringRim(w, c);
  final outer = w.radius;
  final front = w.rim * 0.4, behind = -w.dish - 0.03;
  // The column: from the hub back to the dash's face.
  final hub = c.columnTo;
  final run = hub.x - c.columnFrom.x;
  final t0 = run.abs() < 1e-6
      ? 0.0
      : ((c.dashX - 0.014 - c.columnFrom.x) / run).clamp(0.0, 0.85);
  final colFrom = c.columnFrom + (hub - c.columnFrom) * t0;
  var into = -1.0;
  // (Plain numbers: this runs for every step of every seat's search.)
  final cx = centre.x, cy = centre.y, cz = centre.z;
  final ax = axis.x, ay = axis.y, az = axis.z;
  final fx = colFrom.x, fy = colFrom.y, fz = colFrom.z;
  final dx = hub.x - fx, dy = hub.y - fy, dz = hub.z - fz;
  final cl2 = dx * dx + dy * dy + dz * dz;
  final dashX = c.dashX, lowY = c.dashLowY, topY = c.dashTopY;
  void at(double qx, double qy, double qz, double r, [String part = '']) {
    // (How far a ball [r] round q is into a box: [a] out from it
    // across, [b] along, each 0 or less inside it, [inside] how deep
    // when both are.)
    double ball(double a, double b, double inside) {
      if (a <= 0 && b <= 0) return r + inside;
      final a0 = math.max(a, 0.0), b0 = math.max(b, 0.0);
      return r - math.sqrt(a0 * a0 + b0 * b0);
    }

    // The wheel: a disc the rim's size, as deep as the wheel.
    final px = qx - cx, py = qy - cy, pz = qz - cz;
    final off = px * ax + py * ay + pz * az;
    final rx = px - ax * off, ry = py - ay * off, rz = pz - az * off;
    final ring = math.sqrt(rx * rx + ry * ry + rz * rz);
    final wheel = ball(
      ring - outer,
      math.max(off - front, behind - off),
      math.min(outer - ring, math.min(front - off, off - behind)),
    );
    into = math.max(into, wheel);
    // The column (a bar 4.5 cm across).
    final ct = cl2 < 1e-12
        ? 0.0
        : (((qx - fx) * dx + (qy - fy) * dy + (qz - fz) * dz) / cl2).clamp(
            0.0,
            1.0,
          );
    final ex = fx + dx * ct - qx, ey = fy + dy * ct - qy;
    final ez = fz + dz * ct - qz;
    final column = 0.025 + r - math.sqrt(ex * ex + ey * ey + ez * ez);
    into = math.max(into, column);
    // The dash: a block from its face forward, between its edges.
    final dash = ball(
      dashX - qx,
      math.max(lowY - qy, qy - topY),
      math.min(qx - dashX, math.min(qy - lowY, topY - qy)),
    );
    into = math.max(into, dash);
    if (hit != null) {
      final worst = math.max(wheel, math.max(column, dash));
      hit(
        worst,
        worst == wheel
            ? 'steering wheel'
            : worst == column
            ? 'steering column'
            : 'dash',
        part,
      );
    }
  }

  // (How far the knee is bent.)
  final thighDir = (knee - hip).normalized(), shinDir = (ankle - knee);
  final bend = shinDir.length < 1e-9
      ? 0.0
      : math.acos(thighDir.dot(shinDir.normalized()).clamp(-1.0, 1.0));
  final rings = p.legRingsBent(bend);
  final shinLength = shinDir.length;
  const steps = 16;
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    at(
      hip.x + (knee.x - hip.x) * t,
      hip.y + (knee.y - hip.y) * t,
      hip.z + (knee.z - hip.z) * t,
      _legSides * _ringAt(rings, t),
      t >= 0.75 ? 'knee' : 'thigh',
    );
    final shin = _legSides * _ringAt(rings, 1 + t);
    at(
      knee.x + (ankle.x - knee.x) * t,
      knee.y + (ankle.y - knee.y) * t,
      knee.z + (ankle.z - knee.z) * t,
      shin,
      t <= 0.25 ? 'knee' : 'shin',
    );
    if (flatFoot && t >= 0.5) {
      at(ankle.x, ankle.y + shinLength * (1 - t), ankle.z, shin, 'shin');
    }
  }
  return into;
}

/// [rings]' size at [t] (in a straight line between them).
double _ringAt(List<(double, double)> rings, double t) {
  if (t <= rings.first.$1) return rings.first.$2;
  for (var i = 1; i < rings.length; i++) {
    final (t0, r0) = rings[i - 1];
    final (t1, r1) = rings[i];
    if (t > t1) continue;
    return t1 - t0 < 1e-9 ? r1 : r0 + (r1 - r0) * (t - t0) / (t1 - t0);
  }
  return rings.last.$2;
}

/// A leg is six-sided: its faces lie between cos(30 degrees) of a ring's
/// size (their middles) and all of it (the corners).
const _legSides = 0.93;

/// The least the legs keep off the wheel and the dash.
const _legClearance = 0.01;

/// (A passenger's legs, straighter, keep a little further off.)
const _passengerClearance = 0.015;

/// [seat] (as the body has it: not raised by the ride height) set for
/// [p] in the cabin [c] with the interior [s].
SeatFit fitSeat(CabinMount c, InteriorSpec s, CarSeat seat, Sitter p) {
  final base = seat.cushionY + p.rise;
  // Along the rails (the driver's seat): so that the legs are bent as
  // on a chair, then forward as far as it takes to reach the pedals and
  // the wheel, never so far that the knees jam or hit the wheel.
  var slide = 0.0;
  ({
    double slide,
    double lean,
    double? hold,
    bool reaches,
    bool knees,
    bool kneesFirst,
    double kneesInto,
    double handsShort,
    LegHit? legHit,
  })
  Function(double drop, double recline)?
  settle;
  if (seat.driver) {
    final back = s.cage == RollCage.none ? slideBack : slideBackCage;
    final rim = steeringRim(s.wheel, c);
    double legGap(double sl, double hipY) {
      final root = Vector3(
        seat.hip.x + sl,
        hipY - (p.hipsY - p.legTopY),
        seat.hip.z,
      );
      return (_pedalAnkle(c, p, seat.hip.z) - root).length;
    }

    // (Both hands: the shoulder over each, the hand on the rim at
    // [hold].)
    double armGap(double sl, double hipY, double lean, [double h = holdHigh]) {
      final sh = p.shoulderY - p.hipsY;
      var gap = 0.0;
      for (final k in [1.0, -1.0]) {
        final shoulder = Vector3(
          seat.hip.x + sl - sh * math.sin(lean),
          hipY + sh * math.cos(lean),
          seat.hip.z - k * p.shoulderX,
        );
        gap = math.max(gap, (_rimHold(rim, h, k) - shoulder).length);
      }
      return gap;
    }

    // As far as the arm goes (the pose's own reach to the palm).
    final most = 0.985 * (p.upperArm + p.foreArm) + 0.55 * p.hand;
    // The highest hold the hands reach (null: none).
    double? holdAt(double sl, double hipY, double lean) {
      for (var i = 0; i <= 7; i++) {
        final h = holdHigh + (holdLow - holdHigh) * i / 7;
        if (armGap(sl, hipY, lean, h) <= most) return h;
      }
      return null;
    }

    // How far the legs are into the wheel or the dash ([worst]: hears
    // where, each leg).
    double legsInto(
      double sl,
      double hipY,
      double lean, [
      void Function(LegHit)? worst,
    ]) {
      final d = p.hipsY - p.legTopY;
      var into = -1.0;
      for (final k in [1.0, -1.0]) {
        final hip = Vector3(
          seat.hip.x + sl + d * math.sin(lean),
          hipY - d * math.cos(lean),
          seat.hip.z - k * p.legX,
        );
        final ankle = _pedalAnkle(c, p, seat.hip.z - k * 0.1);
        final (knee, foot) = _driverLeg(
          c,
          s.wheel,
          p,
          hip,
          ankle,
          p.thigh,
          p.shin,
          k,
          seat.hip.z,
        );
        LegHit? h;
        into = math.max(
          into,
          _legInto(
            c,
            s.wheel,
            p,
            hip,
            knee,
            foot,
            hit: worst == null
                ? null
                : (d, what, part) => h = _worse(
                    h,
                    LegHit(k > 0 ? 'left' : 'right', part, what, d),
                  ),
          ),
        );
        if (h != null) worst!(h!);
      }
      return into;
    }

    // The furthest forward the seat goes, [from] [from] back, with the
    // legs clear (null: nowhere on its rails).
    double? kneeRoom(double hipY, double lean, double from) {
      for (var sl = from; sl > -back - 1e-9; sl -= 0.005) {
        if (legsInto(sl, hipY, lean) <= -_legClearance) return sl;
      }
      return null;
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
    final first = math.min(math.max(comfy, arms), math.max(jam, comfy));
    slide = math.max(-back, kneeRoom(base, seat.recline, first) ?? -back);
    settle = (drop, recline) {
      final hipY = base - drop;
      // (The seat set down or back for the head: forward again as far
      // as the arms need, not so far that the knees jam or hit the
      // wheel.)
      final arms = solve((sl) => armGap(sl, hipY, recline), 0.94 * p.reach);
      var sl = math.min(math.max(first, arms), math.max(jam, first));
      final want = sl;
      final room = kneeRoom(hipY, recline, sl);
      sl = math.max(-back, room ?? -back);
      // Arms too short for the wheel from the backrest: the driver sits
      // up off it, as far as the roof lets the head (the hair is
      // flattened against it, [seatCharacter]).
      var l = recline;
      while (holdAt(sl, hipY, l) == null &&
          l > 0 &&
          _overRoof(
                p,
                c,
                seat.hip.x + sl,
                hipY,
                math.max(0, l - 0.01),
                hair: false,
              ) <=
              1e-9) {
        l = math.max(0, l - 0.01);
      }
      final hold = holdAt(sl, hipY, l);
      LegHit? legHit;
      final into = legsInto(sl, hipY, l, (h) => legHit = _worse(legHit, h));
      return (
        slide: sl,
        lean: l,
        hold: hold,
        reaches: legGap(sl, hipY) <= 0.99 * p.leg,
        knees: into <= 0,
        kneesInto: into,
        handsShort: hold != null ? 0.0 : armGap(sl, hipY, l, holdLow) - most,
        legHit: legHit,
        kneesFirst:
            hold == null &&
            room != null &&
            sl < want - 1e-9 &&
            holdAt(want, hipY, l) != null,
      );
    };
  }
  // Beside the driver: the seat goes back along its rails as far as the
  // legs need to clear the dash (the feet on the floor as far ahead as
  // there is room, [seatedPose]).
  (double, LegHit?) Function(double drop, double recline)? legsClear;
  if (!seat.driver && seat.row == 0 && seat.cushion != null) {
    final back = s.cage == RollCage.none ? slideBack : slideBackCage;
    double into(
      double sl,
      double hipY, [
      double? lean,
      void Function(LegHit)? worst,
    ]) {
      final d = p.hipsY - p.legTopY;
      final r = lean ?? seat.recline;
      var into = -1.0;
      for (final k in [1.0, -1.0]) {
        final hip = Vector3(
          seat.hip.x + sl + d * math.sin(r),
          hipY - d * math.cos(r),
          seat.hip.z - k * p.legX,
        );
        final (knee, foot) = _passengerLeg(
          c,
          s.wheel,
          p,
          hip,
          seat.hip.x + sl,
          k,
          p.thigh,
          p.shin,
        );
        LegHit? h;
        into = math.max(
          into,
          _legInto(
            c,
            s.wheel,
            p,
            hip,
            knee,
            foot,
            flatFoot: true,
            hit: worst == null
                ? null
                : (d, what, part) => h = _worse(
                    h,
                    LegHit(k > 0 ? 'left' : 'right', part, what, d),
                  ),
          ),
        );
        if (h != null) worst!(h!);
      }
      return into;
    }

    double slideFor(double hipY, [double? lean]) {
      for (var sl = 0.0; sl > -back - 1e-9; sl -= 0.005) {
        if (into(sl, hipY, lean) <= -_passengerClearance) return sl;
      }
      return -back;
    }

    slide = slideFor(base);
    // (Set again for the seat as it is let down for the head.)
    legsClear = (drop, recline) {
      slide = slideFor(base - drop, recline);
      LegHit? hit;
      final d = into(slide, base - drop, recline, (h) => hit = _worse(hit, h));
      return (d, hit);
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
  // of the roof's back slope and the back glass; for the driver, no
  // further for the hair alone than the hands keep the wheel: the hair
  // is flattened instead.)
  double headOver(double r) =>
      _overRoof(p, c, seat.hip.x + slide, base - drop, r, hair: false);
  double headBack(double r) =>
      _overBack(p, c, seat.hip.x + slide, base - drop, r);
  while (!clear() && recline + 1e-9 < seat.maxRecline) {
    final next = math.min(seat.maxRecline, recline + 0.01);
    if (headOver(recline) <= 1e-9 && headOver(next) > 1e-9) break;
    if (headBack(next) > 1e-9 && headBack(next) > headBack(recline)) break;
    if (settle != null &&
        headOver(recline) <= 1e-9 &&
        settle(drop, next).hold == null) {
      break;
    }
    recline = next;
  }
  final set = settle?.call(drop, recline);
  if (set != null) slide = set.slide;
  final passenger = legsClear?.call(drop, recline);
  final passengerInto = passenger?.$1;
  final lean = set?.lean ?? recline;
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
    roof: c.ceilingY,
    reaches: set?.reaches ?? true,
    grips: set == null || set.hold != null,
    hold: set?.hold ?? holdHigh,
    knees: set?.knees ?? (passengerInto == null || passengerInto <= 0),
    kneesFirst: set?.kneesFirst ?? false,
    kneesInto: set?.kneesInto ?? passengerInto ?? -1,
    handsShort: set?.handsShort ?? 0,
    legHit: set?.legHit ?? passenger?.$2,
  );
}

/// The tallest person (of the base proportions, to the centimetre) who
/// fits [seat], set down and back as far as it goes: the head clears the
/// roof, the knees clear the wheel and the dash (and a driver still
/// holds the wheel).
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
/// the hands on the wheel with the knees clear of it, the seat slid
/// right forward (the feet and the pedals are not judged).
double shortestFor(CabinMount c, InteriorSpec s, CarSeat seat) {
  for (var cm = 90; cm <= 240; cm++) {
    final f = fitSeat(c, s, seat, Sitter.ofHeight(cm / 100));
    if (f.grips && f.knees) return cm / 100;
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
  // (No roof, no back glass: hair goes where it likes.)
  if (c.roofless) return c.rearX - CabinMount.openSky;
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
  List<(double, double)>? legs,
  DriverAct? act,
}) {
  final c = car.mounts.cabin, lift = car.lift;
  final p = Sitter.of(spec, headwear: headwear, hair: hair, legs: legs);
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
  if (act == null) {
    place('spine', lean);
    place('chest', lean);
    // The neck and the head bring the face back upright.
    place('neck', Quaternion.axisAngle(side, -f.lean * 0.5));
    place('head', Quaternion.identity());
  } else {
    // A driver's move (driver_moves.dart): the back leans to a side and
    // turns above the hips, which stay on the seat; the head turns on.
    Quaternion yaw(double t) => Quaternion.axisAngle(Vector3(0, 1, 0), t);
    Quaternion roll(double r) => Quaternion.axisAngle(Vector3(0, 0, 1), -r);
    final a = act;
    place('spine', yaw(a.twist * 0.4) * roll(a.roll * 0.45) * lean);
    place('chest', yaw(a.twist) * roll(a.roll) * lean);
    place(
      'neck',
      yaw(a.twist + a.headYaw * 0.3) *
          roll(a.roll * 0.6) *
          Quaternion.axisAngle(side, -f.lean * 0.5),
    );
    place(
      'head',
      yaw(a.twist + a.headYaw) *
          roll(a.roll * 0.3 + a.headRoll) *
          Quaternion.axisAngle(side, a.headPitch),
    );
  }

  final rim = steeringRim(car.interior.wheel, c);
  final frontSeat = car.seats.where((s) => s.row == 0).firstOrNull;
  for (final (n, k) in [('L', 1.0), ('R', -1.0)]) {
    // The leg.
    place('upperLeg$n', Quaternion.identity());
    final hipAt = at['upperLeg$n']!;
    final thigh = (bind['lowerLeg$n']! - bind['upperLeg$n']!).length;
    final shin = (bind['foot$n']! - bind['lowerLeg$n']!).length;
    final Vector3 ankle;
    var pitch = 0.0;
    const splay = 0.3;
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
    Vector3 knee, foot;
    // (In the car as built.)
    Vector3 asBuiltCar(Vector3 v) => toCar(v) - Vector3(0, lift, 0);
    Vector3 back(Vector3 v) => toLocal(v + Vector3(0, lift, 0));
    if (seat.driver) {
      // (The knees out beside the wheel as the seat was set for them:
      // [fitSeat].)
      final (kn, ft) = _driverLeg(
        c,
        car.interior.wheel,
        p,
        asBuiltCar(hipAt),
        asBuiltCar(ankle),
        thigh,
        shin,
        k,
        asBuilt.hip.z,
      );
      (knee, foot) = (back(kn), back(ft));
    } else if (seat.row == 0) {
      // (Clear of the dash, as the seat was set for them: [fitSeat].)
      final (kn, ft) = _passengerLeg(
        c,
        car.interior.wheel,
        p,
        asBuiltCar(hipAt),
        f.hip.x,
        k,
        thigh,
        shin,
      );
      (knee, foot) = (back(kn), back(ft));
    } else {
      (knee, foot) = _reach2(
        hipAt,
        ankle,
        thigh,
        shin,
        Vector3(k * splay, 1, 0),
      );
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
    final moved = k > 0 ? act?.palmL : act?.palmR;
    if (moved != null) {
      palm = toLocal(moved);
    } else if (seat.driver && f.grips) {
      // On the rim: ten to two, or lower where the arms only reach that
      // far ([SeatFit.hold]).
      palm = toLocal(_rimHold(rim, f.hold, k) + Vector3(0, lift, 0));
    } else {
      // (A driver whose hands do not reach the wheel rests them on the
      // knees, as a passenger does: the pose says what the fit says.)
      palm =
          hipAt + (knee - hipAt) * 0.8 + Vector3(0, 0.07 * p.height / 1.75, 0);
    }
    final toPalm = palm - shoulder;
    final wrist = palm - toPalm.normalized() * (p.hand * 0.55);
    // (The elbows out, as far as the door leaves room.)
    final room = c.doorHalfWidth - 0.07 * p.height / 1.75;
    // (A driver's move may bend the elbow its own way: [DriverAct].)
    final pole = k > 0 ? act?.poleL : act?.poleR;
    Vector3 poleAt(double o) => pole == null
        ? Vector3(k * o, -1, -0.25)
        : Vector3(pole.x - k * (0.7 - o), pole.y, pole.z);
    var (elbow, hand) = _reach2(
      shoulder,
      wrist,
      p.upperArm,
      p.foreArm,
      poleAt(0.7),
    );
    for (var o = 0.5; (root.z - elbow.x).abs() > room && o > -0.75; o -= 0.2) {
      (elbow, hand) = _reach2(
        shoulder,
        wrist,
        p.upperArm,
        p.foreArm,
        poleAt(o),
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

/// How thick [m]'s legs are with everything worn on them, standing, for
/// [Sitter.legRings]: at each tenth of the way along the leg (0 the hip,
/// 1 the knee, 2 the ankle), the furthest any corner that moves with the
/// thigh or the shin stands from the bone. Measured on the model's own
/// corners, both legs.
List<(double, double)> legProfile(FacetModel m) {
  final bind = facetBindJoints(m.spec);
  final most = <int, double>{};
  for (final (upper, lower, hip, knee, ankle) in [
    (FJ.upperLegL, FJ.lowerLegL, 'upperLegL', 'lowerLegL', 'footL'),
    (FJ.upperLegL + 3, FJ.lowerLegL + 3, 'upperLegR', 'lowerLegR', 'footR'),
  ]) {
    final h = bind[hip]!, k = bind[knee]!, a = bind[ankle]!;
    for (final part in m.parts.values) {
      final pos = part.mesh.positions, j = part.joints, w = part.weights;
      for (var v = 0; v < part.mesh.vertexCount; v++) {
        var on = 0.0;
        for (var i = 0; i < 4; i++) {
          final joint = j[v * 4 + i];
          if (joint == upper || joint == lower) on += w[v * 4 + i];
        }
        if (on < 0.5) continue;
        final q = Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]);
        (double, double) along(Vector3 from, Vector3 to) {
          final d = to - from;
          final t = ((q - from).dot(d) / d.length2).clamp(0.0, 1.0);
          return (t, (from + d * t - q).length);
        }

        final (t1, d1) = along(h, k);
        final (t2, d2) = along(k, a);
        final (t, r) = d1 <= d2 ? (t1, d1) : (1 + t2, d2);
        final at = (t * 10).round();
        if (r > (most[at] ?? 0)) most[at] = r;
      }
    }
  }
  final keys = most.keys.toList()..sort();
  return [for (final k in keys) (k / 10, most[k]!)];
}

/// [m]'s head seen from the side, standing, for [Sitter.headwear] (the
/// head and what keeps its shape on it, a hat; [hair] false) or
/// [Sitter.hair] (the hair; [hair] true): in 2 cm steps ahead of the
/// neck (behind: below 0), how far over the top of the head it reaches
/// there. Measured on the model's own corners, those that move with the
/// head. [hat] false: as if the hat were taken off (the head alone).
List<(double, double)> headwearProfile(
  FacetModel m, {
  bool hair = false,
  bool hat = true,
}) {
  const step = 0.02;
  final neck = facetBindJoints(m.spec)['neck']!;
  final height = m.spec.height;
  final most = <int, double>{};
  for (final e in m.parts.entries) {
    if ((e.key == 'hair') != hair) continue;
    if (!hat && e.key == 'hat') continue;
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
/// seat's clip closes them, `SeatedExport.clip`). With [fit]: only where
/// the hands reach it ([SeatFit.grips]; otherwise they rest open on the
/// knees).
bool seatGrips(CarSeat seat, [SeatFit? fit]) =>
    seat.driver && (fit?.grips ?? true);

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
  SeatedPose sat({bool hat = true}) => seatedPose(
    who.model.spec,
    car.model,
    seat,
    headwear: headwearProfile(who.model, hat: hat),
    hair: headwearProfile(who.model, hair: true),
    legs: legProfile(who.model),
  );
  var pose = sat();
  // A hat too tall for the roof comes off and lies on the empty seat.
  final hatSeat = seatedHatOff(who.model, car.model, seat, pose);
  if (hatSeat != null) pose = sat(hat: false);
  final hatName = 'hatOff:${who.model.spec.name}';
  car.root.children.removeWhere((n) => n.name == hatName);
  for (final n in who.root.children) {
    if (n.name != 'skin:hat' || n.mesh == null) continue;
    n.visible = hatSeat == null;
    if (hatSeat == null) continue;
    car.root.add(
      hatOffNode(
        n,
        hatSpot(hatSeat),
        // (The character's ahead, +z, is the car's +x.)
        turn: Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2),
        name: hatName,
      ),
    );
  }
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
        c.ceilingAt(head.x + (z - bind.z)) +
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

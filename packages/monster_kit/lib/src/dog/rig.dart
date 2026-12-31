/// The dog's skeleton: the body (at the hips), the loin and the chest
/// along the back, the neck and the head (jaw, tongue, two joints an
/// ear), a tail of five, and four legs with their real joints. Front:
/// shoulder, elbow, wrist, paw. Hind: hip, knee, hock, paw; the knee is
/// up by the belly and bends forward, the hock bends backwards.
///
/// A pose says where each paw is (on the ground, or held), and the legs
/// are worked out to reach it from wherever the body is, so a paw that is
/// down stays exactly where it was put while the body moves over it. One
/// move fits every build, leg length and size.
///
/// Bind pose: standing on all fours, facing +Z, no joint turned (the
/// joints' frames are the world's; EXPORTS.md, "Skeleton").
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../bat/rig.dart' show mirrorTurn;
import 'spec.dart';

/// One leg's pose.
class DogLeg {
  const DogLeg({
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.pastern = 0,
    this.toes = 0,
    this.out = 0,
    this.fold = 0,
    this.held = false,
    this.toward,
    this.mix = 0,
  });

  /// The paw moved from where it stands at rest: to its own side (+x),
  /// up off the ground (y), forward (+z). Metres, over the ground, the
  /// dog's facing +Z; or, [held], in the body's own frame (it then goes
  /// with the body: a paw tucked up, a dog on its side).
  final double x, y, z;

  /// The pastern (wrist or hock to paw) swung from its rest slope: its
  /// lower end forward (+) or back (-). The paw's toes turned up (+) or
  /// pointed down (-) from flat. The elbow or knee turned out (+).
  final double pastern, toes, out;
  final bool held;

  /// Folded tighter than a leg stands (1: sat down on).
  final double fold;

  /// Part way ([mix], 0..1) to another leg's pose told in the other
  /// frame (a planted paw being picked up and held, or set down again).
  final DogLeg? toward;
  final double mix;

  DogLeg lerp(DogLeg o, double t) => held != o.held
      ? (t <= 0
            ? this
            : t >= 1
            ? o
            : DogLeg(
                x: x,
                y: y,
                z: z,
                pastern: pastern,
                toes: toes,
                out: out,
                fold: fold,
                held: held,
                toward: o,
                mix: t,
              ))
      : DogLeg(
          x: x + (o.x - x) * t,
          y: y + (o.y - y) * t,
          z: z + (o.z - z) * t,
          pastern: pastern + (o.pastern - pastern) * t,
          toes: toes + (o.toes - toes) * t,
          out: out + (o.out - out) * t,
          fold: fold + (o.fold - fold) * t,
          held: held,
        );
}

/// One moment of a move.
class DogPose {
  DogPose({
    Vector3? offset,
    this.yaw = 0,
    this.pitch = 0,
    this.roll = 0,
    this.loin = 0,
    this.loinYaw = 0,
    this.chest = 0,
    this.chestYaw = 0,
    this.chestRoll = 0,
    this.neck = 0,
    this.neckYaw = 0,
    this.headPitch = 0,
    this.headYaw = 0,
    this.headRoll = 0,
    this.jaw = 0,
    this.lids = 0,
    this.tongue = 0,
    this.ears = 0,
    this.earsRight,
    this.earFlop = 0,
    this.frontL = const DogLeg(),
    DogLeg? frontR,
    this.hindL = const DogLeg(),
    DogLeg? hindR,
    this.tailLift = 0,
    this.tailSway = 0,
    this.tailWave = 0,
    this.tailPhase = 0,
    this.tailCurl = 0,
    this.tailFlat = 0,
    this.settle = 0,
  }) : offset = offset ?? Vector3.zero(),
       frontR = frontR ?? frontL,
       hindR = hindR ?? hindL;

  /// The body joint (the hips) moved from where it stands at rest.
  final Vector3 offset;

  /// The body turned about the hips: about up (+ to its left), its front
  /// up (+), rolled (+ its left side down).
  final double yaw, roll;
  double pitch;

  /// The back bent at the loin and at the chest: the front part up (+),
  /// turned to its left (+), the chest rolled.
  final double loin, loinYaw, chest, chestYaw, chestRoll;

  /// The neck raised (+) and turned; the head: nose up (+), turned to its
  /// left (+), tilted.
  double neck;
  double neckYaw;
  final double headPitch, headYaw, headRoll;

  /// The jaw open (0 shut .. 1 wide); the tongue out (0 in .. 1 lolling).
  final double jaw, tongue;

  /// The eyelids down (0 open .. 1 shut).
  final double lids;

  /// The ears pricked forward (+) or laid back (-), the right one
  /// [earsRight] if it differs; their flaps swung out (+).
  final double ears;
  final double? earsRight;
  double earFlop;

  DogLeg frontL, frontR, hindL, hindR;

  /// The tail raised (+), swung to its left (+), a wave along it of
  /// [tailWave] radians a joint at [tailPhase], curled up further (+).
  double tailLift;
  final double tailSway, tailWave, tailPhase, tailCurl;

  /// The tail laid out along the ground behind it (0 carried as told ..
  /// 1 laid flat), whatever way the body is tipped: sat, lying.
  final double tailFlat;

  /// Its tail's joints turned this far ([tailLaidBy], 0..1) from how it is
  /// carried to [tailLaid] (each against the one before it).
  Map<String, Quaternion>? tailLaid;
  double tailLaidBy = 0;

  /// Set down on the ground (0 held up by its legs as posed .. 1 its
  /// body resting on the ground wherever it is lowest): lying, fallen.
  final double settle;
}

/// [t] of the way from [a] to [b], the short way round.
Quaternion _between(Quaternion a, Quaternion b, double t) {
  var by = a.conjugated() * b;
  if (by.w < 0) by = Quaternion(-by.x, -by.y, -by.z, -by.w);
  final axis = Vector3(by.x, by.y, by.z);
  final sin = axis.length;
  if (sin < 1e-6) return a;
  return (a * _axis(axis / sin, 2 * math.atan2(sin, by.w) * t))..normalize();
}

Quaternion _axis(Vector3 a, double angle) =>
    Quaternion.axisAngle(a.normalized(), angle);

/// [v] turned by [q], the way a node's matrix turns it (the library's
/// own `rotated` turns the other way).
Vector3 _turn(Quaternion q, Vector3 v) => q.conjugated().rotated(v);

final _x = Vector3(1, 0, 0), _y = Vector3(0, 1, 0), _z = Vector3(0, 0, 1);

/// The turn that takes the frame (a along, n across) to (b along, m
/// across); each pair need not be square, the across way is squared up.
Quaternion _frameTurn(Vector3 a, Vector3 n, Vector3 b, Vector3 m) {
  Matrix4 frame(Vector3 along, Vector3 across) {
    final y = along.normalized();
    var x = across - y * across.dot(y);
    if (x.length < 1e-9) x = Vector3(1, 0, 0) - y * y.x;
    x.normalize();
    final z = x.cross(y);
    return Matrix4(
      x.x,
      x.y,
      x.z,
      0, //
      y.x,
      y.y,
      y.z,
      0, //
      z.x,
      z.y,
      z.z,
      0, //
      0,
      0,
      0,
      1,
    );
  }

  final from = frame(a, n), to = frame(b, m);
  return Quaternion.fromRotation((to * from.transposed()).getRotation())
    ..normalize();
}

/// How far an eyelid turns from open (drawn back into the head) to shut.
const dogLidTurn = 2.9;

/// The axis an eye's lid turns about to open, for an eye looking along
/// [normal].
Vector3 dogLidAxis(Vector3 normal) {
  final n = normal.normalized();
  final a = (_y - n * n.y).normalized();
  return n.cross(a);
}

/// The dog's skeleton and how it poses.
class DogRig {
  DogRig(this.spec) {
    _setUp();
  }
  final DogSpec spec;

  /// Joint names, parents first.
  final joints = <String>[];
  final parent = <String, String?>{};

  /// Where each joint is at rest (world).
  final bind = <String, Vector3>{};

  Vector3 get bodyRest => Vector3(0, spec.standHeight, 0);

  static const sides = ['L', 'R'];
  static const tailJoints = ['tail1', 'tail2', 'tail3', 'tail4', 'tail5'];

  /// A front leg's joints, top down, and a hind leg's (add the side).
  static const frontJoints = ['shoulder', 'elbow', 'wrist', 'pawF'];
  static const hindJoints = ['hip', 'knee', 'hock', 'pawH'];

  void _add(String name, String? up, Vector3 at) {
    joints.add(name);
    parent[name] = up;
    bind[name] = at;
  }

  static Vector3 mirror(Vector3 v) => Vector3(-v.x, v.y, v.z);

  void _setUp() {
    final s = spec, body = bodyRest;
    _add('body', null, body);
    _add('loin', 'body', body + s.loinJoint);
    _add('chest', 'loin', body + s.chestJoint);
    _add('neck', 'chest', body + s.neckJoint);
    _add('head', 'neck', body + s.headJoint);
    _add('jaw', 'head', body + s.jawJoint);
    _add('tongue', 'jaw', body + s.tongueJoint);
    for (final side in sides) {
      Vector3 at(Vector3 v) => body + (side == 'L' ? v : mirror(v));
      _add('lid$side', 'head', at(s.eyeCentre));
      _add('ear$side', 'head', at(s.ear.base));
      _add('earTip$side', 'ear$side', at(s.ear.foldAt));
    }
    for (final side in sides) {
      Vector3 at(Vector3 v) => body + (side == 'L' ? v : mirror(v));
      _add('shoulder$side', 'chest', at(s.front.top));
      _add('elbow$side', 'shoulder$side', at(s.front.mid));
      _add('wrist$side', 'elbow$side', at(s.front.low));
      _add('pawF$side', 'wrist$side', at(s.front.paw));
    }
    for (final side in sides) {
      Vector3 at(Vector3 v) => body + (side == 'L' ? v : mirror(v));
      _add('hip$side', 'body', at(s.hind.top));
      _add('knee$side', 'hip$side', at(s.hind.mid));
      _add('hock$side', 'knee$side', at(s.hind.low));
      _add('pawH$side', 'hock$side', at(s.hind.paw));
    }
    for (var i = 0; i < tailJoints.length; i++) {
      _add(
        tailJoints[i],
        i == 0 ? 'body' : tailJoints[i - 1],
        body + s.tailPoints[i],
      );
    }
  }

  /// One leg worked out: its four joints' turns in the world, for the
  /// paw at [pose] from a top joint now at [top], its parent turned
  /// [frame].
  List<Quaternion> _solve(
    DogLegSpec leg,
    bool front,
    bool left,
    DogLeg pose,
    Vector3 top,
    Quaternion frame,
    Vector3 bodyAt,
    Quaternion bodyTurn,
  ) {
    Vector3 side(Vector3 v) => left ? v : mirror(v);
    final rTop = side(leg.top),
        rMid = side(leg.mid),
        rLow = side(leg.low),
        rPaw = side(leg.paw);
    final sx = left ? 1.0 : -1.0;
    final pasternRest = (rPaw - rLow).normalized();
    // Where the paw joint goes, and the frame its angles are told in:
    // the ground's (the dog's facing), or the body's own. With them the
    // side axis, the pastern's way (wrist or hock to paw) swung about
    // it, and the paw's own turn.
    (Vector3, Vector3, Vector3, Quaternion) put(DogLeg p) {
      final move = Vector3(p.x * sx, p.y, p.z);
      final told = p.held ? bodyTurn : Quaternion.identity();
      final at = p.held
          ? bodyAt + _turn(bodyTurn, rPaw + move)
          : bodyRest + rPaw + move;
      final across = _turn(told, _x);
      return (
        at,
        across,
        _turn(_axis(across, -p.pastern), _turn(told, pasternRest)),
        told * _axis(_x, -p.toes),
      );
    }

    var (paw, across, way, pawTurn) = put(pose);
    var out = pose.out;
    final toward = pose.toward;
    if (toward != null) {
      // (Part way from a paw on the ground to one held by the body, or
      // back: where each would put it, blended.)
      final k = pose.mix;
      final (paw2, across2, way2, turn2) = put(toward);
      paw = paw + (paw2 - paw) * k;
      across = (across + (across2 - across) * k).normalized();
      way = (way + (way2 - way) * k).normalized();
      final same =
          pawTurn.x * turn2.x +
              pawTurn.y * turn2.y +
              pawTurn.z * turn2.z +
              pawTurn.w * turn2.w >=
          0;
      final f = same ? k : -k;
      pawTurn = Quaternion(
        pawTurn.x * (1 - k) + turn2.x * f,
        pawTurn.y * (1 - k) + turn2.y * f,
        pawTurn.z * (1 - k) + turn2.z * f,
        pawTurn.w * (1 - k) + turn2.w * f,
      )..normalize();
      out += (toward.out - out) * k;
    }
    final l3 = leg.pastern;
    final l1 = leg.upper, l2 = leg.lower;
    final most = (l1 + l2) * 0.985,
        least = math.sqrt(
          l1 * l1 +
              l2 * l2 -
              // (A leg picked up folds tighter than one stood on.)
              2 *
                  l1 *
                  l2 *
                  math.cos(
                    pose.held || toward != null ? 0.5 : 0.9 - 0.4 * pose.fold,
                  ),
        );
    Vector3 wayAt(double more) => _turn(_axis(across, -more), way);
    // (A hock never straightens: it keeps at least this much of its
    // bend, the way it bends at rest.)
    final hockRest = (rLow - rMid).cross(rPaw - rLow).x;
    bool reaches(double more) {
      final way = wayAt(more);
      final lowAt = paw - way * l3;
      final d = (lowAt - top).length;
      if (d > most || d < least) return false;
      // (A leg held up by the body is turned every which way: only one
      // on the ground is held to its hock's bend.)
      if (front || pose.held || toward != null) return true;
      // Where the knee would be, to see the hock's bend.
      final al = (lowAt - top) / d;
      var b = _turn(frame, _z);
      b = b - al * b.dot(al);
      if (b.length < 1e-6) return true;
      b.normalize();
      final a0 = (l1 * l1 - l2 * l2 + d * d) / (2 * d);
      final h0 = math.sqrt(math.max(0.0, l1 * l1 - a0 * a0));
      final knee = top + al * a0 + b * h0;
      final bend = (lowAt - knee).cross(way * l3).dot(across);
      return bend * hockRest.sign > 0.12 * l2 * l3;
    }

    // Out of reach with the pastern as told: the paw stays where it was
    // put and the pastern gives, by the least that brings the wrist or
    // hock back in reach.
    var give = 0.0;
    if (!reaches(0)) {
      const step = 0.05;
      for (var i = 1; i <= 36 && give == 0; i++) {
        for (final sign in const [1.0, -1.0]) {
          if (!reaches(sign * i * step)) continue;
          var bad = sign * (i - 1) * step, good = sign * i * step;
          for (var k = 0; k < 18; k++) {
            final mid = (bad + good) / 2;
            if (reaches(mid)) {
              good = mid;
            } else {
              bad = mid;
            }
          }
          give = good;
          break;
        }
      }
    }
    final pasternDir = wayAt(give);
    var low = paw - pasternDir * l3;
    // Two bones from the top joint to there: the elbow points back, the
    // knee forward.
    var reach = low - top;
    var dist = reach.length;
    if (dist > most || dist < least) {
      // (Still out of reach, or folded tighter than an elbow or knee
      // closes: as far as the leg goes that way.)
      dist = dist.clamp(least, most);
      reach = reach.normalized() * dist;
      low = top + reach;
    }
    final along = reach / dist;
    final fwd = _turn(frame, _z);
    // (A front leg reaching straight out ahead still has its elbow
    // under it, never over.)
    var pole = (front ? -fwd - _turn(frame, _y) * 0.5 : fwd);
    if (!front) {
      // (A hind leg reaching right forward, to scratch: its knee goes
      // out to its own side and up, never in through the body.)
      var ahead = ((along.dot(fwd) - 0.5) / 0.35).clamp(0.0, 1.0);
      if (toward != null) {
        final k = pose.mix * pose.mix * (3 - 2 * pose.mix);
        ahead = math.max(ahead, k);
      }
      pole += _turn(frame, _x) * (sx * 0.6 * ahead);
    }
    pole = _turn(_axis(along, out * (front ? -sx : sx)), pole);
    var bend = pole - along * pole.dot(along);
    if (bend.length < 1e-6) bend = _turn(frame, _y);
    bend.normalize();
    final a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist);
    final hgt = math.sqrt(math.max(0.0, l1 * l1 - a * a));
    final mid = top + along * a + bend * hgt;
    final end = low + pasternDir * l3;
    // Each bone's turn from its rest way to its way now, the leg's
    // plane kept square to the side.
    final plane = (front ? along.cross(bend) : bend.cross(along)).normalized();
    final restPlane = Vector3(1, 0, 0);
    final q1 = _frameTurn(rMid - rTop, restPlane, mid - top, plane);
    final q2 = _frameTurn(rLow - rMid, restPlane, low - mid, plane);
    final q3 = _frameTurn(rPaw - rLow, restPlane, end - low, across);
    return [q1, q2, q3, pawTurn];
  }

  /// Every joint's turn against its parent, and the body joint's place,
  /// for [p]: what a scene's nodes (or a clip's keys) take.
  (Vector3, Map<String, Quaternion>) local(DogPose p) {
    final out = <String, Quaternion>{};
    final body = _axis(_y, p.yaw) * _axis(_x, -p.pitch) * _axis(_z, p.roll);
    out['body'] = body;
    out['loin'] = _axis(_y, p.loinYaw) * _axis(_x, -p.loin);
    out['chest'] =
        _axis(_y, p.chestYaw) * _axis(_x, -p.chest) * _axis(_z, p.chestRoll);
    out['neck'] = _axis(_y, p.neckYaw) * _axis(_x, -p.neck);
    out['head'] =
        _axis(_y, p.headYaw) * _axis(_x, -p.headPitch) * _axis(_z, p.headRoll);
    for (final side in sides) {
      final n = side == 'L' ? spec.eye.$2 : mirror(spec.eye.$2);
      out['lid$side'] = _axis(
        dogLidAxis(n),
        -dogLidTurn * p.lids.clamp(0.0, 1.0),
      );
    }
    out['jaw'] = _axis(_x, p.jaw.clamp(0.0, 1.2) * 0.62);
    // (The tongue lolls out and down as it comes out; its place along
    // the jaw is the clip's to move: [tongueOut].)
    out['tongue'] = _axis(_x, p.tongue.clamp(0.0, 1.0) * 0.5);
    final e = spec.ear;
    final stands = e.fold >= 1;
    for (final (side, v) in [('L', p.ears), ('R', p.earsRight ?? p.ears)]) {
      // (A standing ear swings at its foot; a folded one lifts its foot
      // a little and swings its flap.)
      final foot = _axis(e.across, -v * (stands ? 0.55 : 0.28));
      final flap =
          _axis(e.across, -v * (stands ? 0.0 : 0.3)) *
          _axis(_z, -p.earFlop * (stands ? 0.15 : 1));
      out['ear$side'] = side == 'L' ? foot : mirrorTurn(foot);
      out['earTip$side'] = side == 'L' ? flap : mirrorTurn(flap);
    }
    for (var i = 0; i < tailJoints.length; i++) {
      final k = i == 0 ? 1.0 : 0.5;
      out[tailJoints[i]] =
          _axis(
            _y,
            -p.tailSway * k + p.tailWave * math.sin(p.tailPhase - i * 0.9),
          ) *
          _axis(_x, p.tailLift * k + p.tailCurl * (i == 0 ? 0.2 : 0.5));
    }
    if (p.tailLaid case final laid? when p.tailLaidBy > 0) {
      for (final j in tailJoints) {
        out[j] = _between(out[j]!, laid[j]!, p.tailLaidBy);
      }
    } else if (p.tailFlat > 0) {
      // Laid on the ground: down from the rump as steeply as it needs,
      // then along the ground behind it, swept round to a side by its
      // sway, whatever the body's tip.
      final f = _turn(body, _z);
      final heading = math.atan2(f.x, f.z);
      final k = p.tailFlat.clamp(0.0, 1.0);
      var above = body, told = body;
      var here = bodyRest + p.offset + _turn(body, spec.tailPoints[0]);
      for (var i = 0; i < tailJoints.length; i++) {
        final rest = spec.tailPoints[i + 1] - spec.tailPoints[i];
        final len = rest.length;
        final floor = spec.tailRadii[i + 1] * 1.3 + 0.006 * spec.u;
        var fall = ((here.y - floor) / len).clamp(-0.9, 0.94);
        if (spec.plumed) {
          // (Its plume trails on past it: it comes down no steeper than
          // keeps every tuft's tip off the ground.)
          bool clear(double fall) {
            final flat = math.sqrt(1 - fall * fall);
            for (final f in const [0.125, 0.875]) {
              final tuft = spec.plume * (1.3 - 0.1 * (i + f));
              final tip =
                  here.y -
                  len * f * fall -
                  tuft * (0.98 * math.max(0.0, fall) + 0.26 * flat);
              if (tip < 0.006 * spec.u) return false;
            }
            return true;
          }

          while (fall > -0.6 && !clear(fall)) {
            fall -= 0.02;
          }
        }
        final flat = math.sqrt(1 - fall * fall);
        final turn =
            heading -
            p.tailSway * (0.35 + 0.42 * i) +
            p.tailWave * math.sin(p.tailPhase - i * 0.9);
        final back = Vector3(-math.sin(turn), 0, -math.cos(turn));
        final way = back * flat - _y * fall;
        here = here + way * len;
        final want = _frameTurn(
          rest,
          _x,
          way,
          Vector3(math.cos(turn), 0, -math.sin(turn)),
        );
        // (Part way there: between how it is carried and this.)
        final was = told * out[tailJoints[i]]!;
        told = was;
        final sign =
            was.x * want.x + was.y * want.y + was.z * want.z + was.w * want.w <
                0
            ? -1.0
            : 1.0;
        final now = Quaternion(
          was.x + (want.x * sign - was.x) * k,
          was.y + (want.y * sign - was.y) * k,
          was.z + (want.z * sign - was.z) * k,
          was.w + (want.w * sign - was.w) * k,
        )..normalize();
        out[tailJoints[i]] = (above.conjugated() * now)..normalize();
        above = now;
      }
    }
    // The legs: from where the body has put their top joints.
    final at = bodyRest + p.offset;
    final loinW = body * out['loin']!;
    final chestW = loinW * out['chest']!;
    final loinAt = at + _turn(body, bind['loin']! - bind['body']!);
    final chestAt = loinAt + _turn(loinW, bind['chest']! - bind['loin']!);
    for (final (side, fl, hl) in [
      ('L', p.frontL, p.hindL),
      ('R', p.frontR, p.hindR),
    ]) {
      final left = side == 'L';
      for (final front in const [true, false]) {
        final names = front ? frontJoints : hindJoints;
        final up = front ? chestW : body;
        final upAt = front ? chestAt : at;
        final upName = front ? 'chest' : 'body';
        final top = upAt + _turn(up, bind['${names[0]}$side']! - bind[upName]!);
        final w = _solve(
          front ? spec.front : spec.hind,
          front,
          left,
          front ? fl : hl,
          top,
          up,
          at,
          body,
        );
        var above = up;
        for (var i = 0; i < 4; i++) {
          out['${names[i]}$side'] = (above.conjugated() * w[i])..normalize();
          above = w[i];
        }
      }
    }
    return (at, out);
  }

  /// How far along the jaw the tongue's joint is pushed for [p] (metres;
  /// a clip keys it as the tongue's place).
  double tongueOut(DogPose p) => spec.tongueLength * 0.6 * p.tongue.clamp(0, 1);

  /// Every joint's world matrix in [p].
  Map<String, Matrix4> world(DogPose p) {
    final (at, turns) = local(p);
    final out = <String, Matrix4>{};
    for (final j in joints) {
      final up = parent[j];
      var pos = up == null ? at : bind[j]! - bind[up]!;
      if (j == 'tongue') pos = pos + Vector3(0, 0, tongueOut(p));
      final m = Matrix4.compose(
        pos,
        turns[j] ?? Quaternion.identity(),
        Vector3.all(1),
      );
      out[j] = up == null ? m : out[up]! * m;
    }
    return out;
  }
}

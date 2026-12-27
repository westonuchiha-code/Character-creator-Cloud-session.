/// The junkyard bird's skeleton: a body slung between two legs, a bent
/// neck, a fan of a tail, and two wings that fold as a bird's do: arm,
/// forearm and hand in one flat plane, every feather hinged in it on a
/// layer of its own, so it all shuts like a fan and nothing cuts through
/// anything. Metres, +Y up, facing +Z, its left +X.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../junk/assemble.dart' show JunkFrame;
import '../junk_snake/rig.dart' show quatFromAxes, quatTurn, snakeTurn;

/// How many big feathers are on each arm (two on the upper arm, three on
/// the forearm), on each hand, and in its tail.
const birdArmFeathers = 5, birdHandFeathers = 5, birdTailFeathers = 5;

const birdArm = 2.3, birdFore = 2.5;
const birdThigh = 1.75, birdShin = 1.75;

/// How high the foot's joint is when it stands on the ground.
const birdAnkle = 0.44;

/// Its body joints and what each hangs from, parents first.
final List<(String, String?)> junkBirdJoints = [
  ('root', null),
  ('body', 'root'),
  ('neck', 'body'),
  ('neck2', 'neck'),
  ('head', 'neck2'),
  ('jaw', 'head'),
  ('tail', 'body'),
  for (var k = 0; k < birdTailFeathers; k++) ('tail_$k', 'tail'),
  for (final s in ['L', 'R']) ...[
    ('collar_$s', 'body'),
    ('wing_$s', 'body'),
    ('fore_$s', 'wing_$s'),
    ('hand_$s', 'fore_$s'),
    for (var k = 0; k < birdArmFeathers; k++)
      ('feather_${k}_$s', k < 2 ? 'wing_$s' : 'fore_$s'),
    for (var k = 0; k < birdHandFeathers; k++) ('quill_${k}_$s', 'hand_$s'),
    ('thigh_$s', 'body'),
    ('shin_$s', 'thigh_$s'),
    ('foot_$s', 'shin_$s'),
  ],
];

/// A pose. Angles in radians, up and left positive.
class BirdPose {
  /// The middle of the body, and how it is turned.
  final body = Vector3(0, 3.75, 0);
  double pitch = 0.42, yaw = 0, roll = 0;

  /// How steeply the two halves of the neck and the head climb (from
  /// level, whatever the body does), and the head's turn.
  double neck = 1.0, neck2 = 0.45, head = -0.12;
  double neckYaw = 0, headYaw = 0, headRoll = 0, jaw = 0.05;

  /// The wings: shut (0) to spread (1), raised, their outer halves bent
  /// up from there, their front edges tipped up.
  double open = 0, lift = 0.2, curl = 0, twist = 0;

  /// The tail's climb from the body, and its fan (0 shut, 1 spread).
  double tail = -0.05, fan = 0.35;

  /// Where the feet's joints are, and how far their toes point up.
  final feet = [
    Vector3(0.95, birdAnkle, 0.35),
    Vector3(-0.95, birdAnkle, 0.35),
  ];
  final toes = [0.0, 0.0];

  BirdPose mix(BirdPose b, double k) {
    double m(double x, double y) => x + (y - x) * k;
    final o = BirdPose()
      ..body.setFrom(body + (b.body - body) * k)
      ..pitch = m(pitch, b.pitch)
      ..yaw = m(yaw, b.yaw)
      ..roll = m(roll, b.roll)
      ..neck = m(neck, b.neck)
      ..neck2 = m(neck2, b.neck2)
      ..head = m(head, b.head)
      ..neckYaw = m(neckYaw, b.neckYaw)
      ..headYaw = m(headYaw, b.headYaw)
      ..headRoll = m(headRoll, b.headRoll)
      ..jaw = m(jaw, b.jaw)
      ..open = m(open, b.open)
      ..lift = m(lift, b.lift)
      ..curl = m(curl, b.curl)
      ..twist = m(twist, b.twist)
      ..tail = m(tail, b.tail)
      ..fan = m(fan, b.fan);
    for (var i = 0; i < 2; i++) {
      o.feet[i].setFrom(feet[i] + (b.feet[i] - feet[i]) * k);
      o.toes[i] = m(toes[i], b.toes[i]);
    }
    return o;
  }
}

double _ease(double t) {
  final x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

double _mix(double a, double b, double k) => a + (b - a) * k;

/// Where every body joint is in pose [p]: its place and its turn.
JunkFrame birdFrame(BirdPose p) {
  final f = JunkFrame()
    ..at['root'] = Vector3.zero()
    ..turn['root'] = Quaternion.identity();
  void put(String j, Vector3 at, Quaternion q) {
    f.at[j] = at;
    f.turn[j] = q;
  }

  Vector3 from(String up, Vector3 v) => f.at[up]! + quatTurn(f.turn[up]!, v);
  put('body', p.body.clone(), snakeTurn(p.yaw, p.pitch, p.roll));
  final yaw = p.yaw + p.neckYaw;
  put(
    'neck',
    from('body', Vector3(0, 0.35, 1.5)),
    snakeTurn(yaw, p.neck, p.roll),
  );
  put(
    'neck2',
    from('neck', Vector3(0, 0, 1.25)),
    snakeTurn(yaw + p.headYaw * 0.4, p.neck2, p.roll),
  );
  put(
    'head',
    from('neck2', Vector3(0, 0.05, 1.3)),
    snakeTurn(yaw + p.headYaw, p.head, p.headRoll),
  );
  put(
    'jaw',
    from('head', Vector3(0, -0.36, 0.55)),
    f.turn['head']! * snakeTurn(0, -p.jaw),
  );
  put(
    'tail',
    from('body', Vector3(0, 0.22, -2.0)),
    f.turn['body']! * snakeTurn(0, -p.tail),
  );
  for (var k = 0; k < birdTailFeathers; k++) {
    final side = k - (birdTailFeathers - 1) / 2;
    put(
      'tail_$k',
      from(
        'tail',
        Vector3(side * 0.12, -0.1 * (2 * side.abs() - (side > 0 ? 1 : 0)), 0),
      ),
      f.turn['tail']! * snakeTurn(-side * _mix(0.08, 0.34, p.fan), 0),
    );
  }

  // (Opening, it swings up off the body's side before it spreads.)
  final shut = 1 - p.open.clamp(0.0, 1.0);
  for (final (i, s) in ['L', 'R'].indexed) {
    final sx = i == 0 ? 1.0 : -1.0;
    // The wing's plane: flat out when spread, on edge at the body's side
    // when shut. In it, a way is an angle from straight out to forward.
    final plane =
        f.turn['body']! *
        Quaternion.axisAngle(
          Vector3(0, 0, 1),
          sx * _mix(p.lift, -1.42, shut * shut * shut),
        ) *
        Quaternion.axisAngle(Vector3(1, 0, 0), -p.twist * (1 - shut));
    Quaternion bent(double k) =>
        plane *
        Quaternion.axisAngle(Vector3(0, 0, 1), sx * p.curl * k * (1 - shut));
    Quaternion way(Quaternion pl, double open, double closed) =>
        pl *
        Quaternion.axisAngle(Vector3(0, 1, 0), -sx * _mix(open, closed, shut));
    final outer = bent(1), tip = bent(1.7);
    // (Its collar bone slides out of the body with the shoulder.)
    put(
      'collar_$s',
      from('body', Vector3(sx * (1.4 + 0.62 * shut), 0.74, 0.8)),
      f.turn['body']!.clone(),
    );
    put(
      'wing_$s',
      from('body', Vector3(sx * (1.4 + 0.62 * shut), 0.8, 0.8)),
      way(plane, 0.18, -1.32),
    );
    put(
      'fore_$s',
      from('wing_$s', Vector3(sx * birdArm, 0.75 * _ease(shut * 2), 0)),
      way(outer, -0.12, 1.2),
    );
    put(
      'hand_$s',
      from('fore_$s', Vector3(sx * birdFore, 0, 0)),
      way(tip, -0.2, -1.4),
    );
    // Each feather a layer under the one before it.
    for (var k = 0; k < birdArmFeathers; k++) {
      final arm = k < 2;
      put(
        'feather_${k}_$s',
        from(
          arm ? 'wing_$s' : 'fore_$s',
          Vector3(
            sx * (arm ? 0.74 + 0.96 * k : 0.64 + 0.68 * (k - 2)),
            -0.2 - _mix(0.05, 0.06, shut) * (arm ? k : k - _mix(0, 2, shut)),
            0,
          ),
        ),
        way(arm ? plane : outer, -1.56 + 0.05 * k, -1.5 + 0.02 * k),
      );
    }
    for (var k = 0; k < birdHandFeathers; k++) {
      put(
        'quill_${k}_$s',
        from(
          'hand_$s',
          Vector3(
            sx * 0.1 * k,
            -_mix(0.56, 1.1, _ease(shut * 2)) - 0.06 * k,
            0,
          ),
        ),
        way(tip, -1.2 + 0.29 * k, -1.52 + 0.03 * k),
      );
    }

    // The leg: hip to foot, its middle joint bent back (a bird's heel).
    final hip = from('body', Vector3(sx * 0.85, -0.78, -0.15));
    var to = p.feet[i].clone();
    var d = to - hip;
    const most = birdThigh + birdShin - 0.03;
    if (d.length > most) {
      d = d.normalized() * most;
      to = hip + d;
    }
    final len = math.max(d.length, 0.4), dir = d / len;
    final a =
        (birdThigh * birdThigh - birdShin * birdShin + len * len) / (2 * len);
    final h = math.sqrt(math.max(0, birdThigh * birdThigh - a * a));
    final behind = quatTurn(f.turn['body']!, Vector3(sx * 0.12, 0.25, -1));
    final back = (behind - dir * behind.dot(dir))..normalize();
    final heel = hip + dir * a + back * h;
    Quaternion along(Vector3 v) {
      // (-Y down the bone, +Z to the front.)
      final y = -v.normalized();
      final z = (-back - y * (-back).dot(y))..normalize();
      return quatFromAxes(y.cross(z), y, z);
    }

    put('thigh_$s', hip, along(heel - hip));
    put('shin_$s', heel, along(to - heel));
    put('foot_$s', to, snakeTurn(p.yaw + sx * 0.12, p.toes[i]));
  }
  return f;
}

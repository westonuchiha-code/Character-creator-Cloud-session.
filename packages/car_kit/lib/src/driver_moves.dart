/// Driver moves: a character sat in a car's driver's seat leaning into a
/// corner, looking back over a shoulder, throwing out of the window,
/// spinning out and celebrating (EXPORTS.md, Character: Driver moves).
///
/// Each move is made from the seat as it is set for the character
/// ([seatedPose], the seat's `carSeats` entry): the hips stay on the
/// seat, the back leans and turns above them, the hands go round the
/// wheel's rim as it turns (or leave it and come back), and every move
/// ends in the seated pose, hands on the wheel. Each key is checked on
/// the character's own corners in the car: the head and hair under the
/// roof lining, inside the sides and the back glass; the arms inside the
/// doors and under the roof (the throwing arm out only through the
/// driver's door window, over its sill). A move that clearly clips (red)
/// is made smaller ([DriverMoveExport.amount]); one that still does at
/// its smallest is exported all the same. Each is graded green, yellow
/// or red as the seat is (fit_markers.dart), the seat's own conflicts
/// and the move's, each explained.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'model.dart';
import 'mounts.dart' show CarSide;
import 'parts/interior.dart' show CarSeat;
import 'parts/interior_build.dart' show steeringRim;
import 'fit_markers.dart';
import 'seated_export.dart';
import 'seating.dart';

/// How a driver's pose is moved from the seated pose at one moment
/// ([seatedPose]'s `act`): the back's lean to a side ([roll], + to the
/// character's left) and turn ([twist], + to the left) above the hips,
/// the head's own turn on it ([headYaw] + left, [headPitch] + down,
/// [headRoll] + to the left), and the palms' places (car space, the
/// model's, as `SeatedPose.joints`; null: where the seat pose has them)
/// with the elbows bent towards [poleL] / [poleR] (the character's own
/// axes; null: out and down, as the seat pose bends them).
class DriverAct {
  const DriverAct({
    this.roll = 0,
    this.twist = 0,
    this.headYaw = 0,
    this.headPitch = 0,
    this.headRoll = 0,
    this.palmL,
    this.palmR,
    this.poleL,
    this.poleR,
  });

  final double roll, twist, headYaw, headPitch, headRoll;
  final Vector3? palmL, palmR, poleL, poleR;
}

/// The moves, each with its id (the clip's `carDrive_<body>_<id>`), its
/// label and its length (seconds, a whole number of keys).
enum DriverMove {
  leanLeft('leanLeft', 'Lean left into a corner', 1.4),
  leanRight('leanRight', 'Lean right into a corner', 1.4),
  lookBackLeft('lookBackLeft', 'Look back over the left shoulder', 1.8),
  lookBackRight('lookBackRight', 'Look back over the right shoulder', 1.8),
  throwOut('throw', 'Throw out of the window', 1.6),
  spinOut('spinOut', 'Spin out: jolted, braced on the wheel', 1.6),
  celebrate('celebrate', 'Celebrate: a fist pump', 2.0);

  const DriverMove(this.id, this.label, this.duration);
  final String id, label;
  final double duration;
}

/// Keys a second in a driver move's clip.
const driverMoveFps = 15;

/// The amounts a move is tried at, the full move first: the first that
/// is not red is kept.
const driverMoveAmounts = [1.0, 0.8, 0.6, 0.45];

/// What each conflict of a move means (racing, beside the seat's own:
/// fit_markers.dart's [racingConflicts]): its `code`. A move's mm is
/// how much further the move takes it than the seat pose does.
const driverMoveConflicts = {
  'moveHeadInRoof':
      'the head or hair goes up into the roof lining during the move: mm '
      'into it',
  'moveHeadInSide':
      'the head or hair goes into the side window or door during the '
      'move: mm into it',
  'moveHeadInBack':
      'the head or hair goes into the back glass during the move: mm into '
      'it',
  'moveArmInDoor':
      'an arm goes into the door or past the side glass during the move '
      '(not the throwing arm out of the open window): mm into it',
  'moveArmInRoof':
      'a hand or arm goes up into the roof lining during the move: mm '
      'into it',
  'moveHandOffWheel':
      'a hand that should stay on the steering wheel comes off the rim '
      'during the move: mm off it',
  'throwShort':
      'the throwing hand does not get out of the driver\'s window: mm '
      'short of it',
  'fistLow':
      'the celebrating fist stays at or below the shoulder: the roof is '
      'too low to pump it higher (mm: how far under the top of the '
      'shoulder it stays)',
  'noMove':
      'no move is made: the hands do not reach the steering wheel (the '
      'seat\'s handsShort)',
};

/// What a note on a move means (not a conflict).
const driverMoveNotes = {
  'madeSmaller':
      'the move is made smaller than its whole (amount) so that it fits',
};

/// How far a hand that stays on the wheel may come off its rim in a
/// move and still be yellow (metres): more is red.
const driverMoveHandYellow = 0.02;

/// 0 before [a], up to 1 by [b], 1 to [c], down to 0 by [d], smoothly.
double _env(double t, double a, double b, double c, double d) {
  double s(double x) => x <= 0
      ? 0
      : x >= 1
      ? 1
      : x * x * (3 - 2 * x);
  if (t <= a || t >= d) return 0;
  if (t < b) return s((t - a) / (b - a));
  if (t <= c) return 1;
  return 1 - s((t - c) / (d - c));
}

/// 0 to 1 between [a] and [b], smoothly.
double _rise(double t, double a, double b) => t <= a
    ? 0
    : t >= b
    ? 1
    : (() {
        final x = (t - a) / (b - a);
        return x * x * (3 - 2 * x);
      })();

/// One key of a driver move: how the pose is moved, how closed each
/// hand is (1 a fist, 0 open), how far the wheel is turned and which
/// hands hold its rim.
class DriverKey {
  const DriverKey(
    this.act,
    this.fistL,
    this.fistR,
    this.wheelTurn, {
    this.rimL = true,
    this.rimR = true,
  });
  final DriverAct act;
  final double fistL, fistR, wheelTurn;
  final bool rimL, rimR;
}

/// A driver move made for one character in one car.
class DriverMoveExport {
  DriverMoveExport._(
    this.seated,
    this.move, {
    required this.times,
    required this.poses,
    required this.keys,
    required this.amount,
    required this.marker,
    required this.conflicts,
    this.release,
  });

  /// The seat it is made from (its `carSeats` entry, its clip and hair).
  final SeatedExport seated;
  final DriverMove move;
  final List<double> times;
  final List<SeatedPose> poses;
  final List<DriverKey> keys;

  /// How much of the move is made: 1 the whole of it, less where the
  /// whole does not fit in the car (the back leans and turns less, the
  /// hand goes less far).
  final double amount;

  /// How well it works (fit_markers.dart's levels): the worst of
  /// [conflicts], the seat's own among them, so the move is never
  /// better than the seat it is made from.
  final FitMarker marker;

  /// Its conflicts, as the file has them: the seat's own (`during:
  /// seat`, the same entries as `fitMarkers.racing.seats`) and the move's
  /// ([driverMoveConflicts], `during: move`, with `time`: seconds, when it
  /// is worst).
  final List<Map<String, Object?>> conflicts;

  /// The throw's release: its time and the palm's place then (car
  /// space, the model's) and where it throws towards.
  final (double, Vector3, Vector3)? release;

  CarModel get car => seated.car;
  CarSeat get seat => seated.seat;

  /// Its name in the file: `carDrive_<body>_<move>`.
  String get name => 'carDrive_${car.body.id}_${move.id}';

  /// The notes ([driverMoveNotes]).
  List<String> get notes => [if (amount < 1) 'madeSmaller'];

  /// The lean moves' held middle (a game can hold the pose there while
  /// it corners: from, to, seconds).
  (double, double)? get hold => switch (move) {
    DriverMove.leanLeft || DriverMove.leanRight => (0.3, 0.95),
    DriverMove.lookBackLeft || DriverMove.lookBackRight => (0.45, 1.25),
    _ => null,
  };

  List<double> get _wheelTurns => [
    for (final k in keys) (k.wheelTurn * 10000).round() / 10000,
  ];

  /// The move as a clip, keyed [driverMoveFps] times a second: every
  /// joint, the hips, the hands' fists (`handL` / `handR` scale).
  FacetClip get clip {
    final rotations = <String, Float32List>{};
    for (final j in facetJoints) {
      final out = Float32List(poses.length * 4);
      Quaternion? last;
      for (var i = 0; i < poses.length; i++) {
        var q = poses[i].rotations[j] ?? Quaternion.identity();
        // (No sign flips between neighbours.)
        if (last != null &&
            q.x * last.x + q.y * last.y + q.z * last.z + q.w * last.w < 0) {
          q = Quaternion(-q.x, -q.y, -q.z, -q.w);
        }
        last = q;
        out.setAll(i * 4, [q.x, q.y, q.z, q.w]);
      }
      rotations[j] = out;
    }
    final hips = Float32List(poses.length * 3);
    for (var i = 0; i < poses.length; i++) {
      final h = poses[i].hips;
      hips.setAll(i * 3, [h.x, h.y, h.z]);
    }
    Float32List fists(double Function(DriverKey) f) {
      final out = Float32List(keys.length * 3);
      final (fx, fy, fz) = seatFist;
      for (var i = 0; i < keys.length; i++) {
        final t = f(keys[i]);
        out.setAll(i * 3, [
          1 + (fx - 1) * t,
          1 + (fy - 1) * t,
          1 + (fz - 1) * t,
        ]);
      }
      return out;
    }

    final pose = seated.pose;
    return FacetClip(
      name: name,
      times: Float32List.fromList(times),
      rotations: rotations,
      hips: hips,
      scales: {'handL': fists((k) => k.fistL), 'handR': fists((k) => k.fistR)},
      clothFloor: car.mounts.cabin.floorY + car.lift - pose.root.y,
      extras: {
        'label': '${move.label} (${car.body.id})',
        'duration': move.duration,
        'fps': driverMoveFps,
        'loop': false,
        'group': 'carDrive',
        'gear': 'stowed',
        'driverMove': move.id,
        'body': car.body.id,
        'seat': seat.id,
        'seatClip': seated.name,
        'marker': marker.name,
        'amount': amount,
        if (hold case (final a, final b)?) ...{'holdFrom': a, 'holdTo': b},
        if (release case (final t, _, _)?)
          'events': [
            {'name': 'release', 'time': t, 'joint': _throwHand(seat)},
          ],
        'wheelTurn': _wheelTurns,
      },
    );
  }

  /// What the file's `driverMoves` lists for it (car file axes: nose
  /// +Z, on the wheels).
  Map<String, Object?> get json {
    double round(double v) => (v * 10000).round() / 10000;
    List<double> file(Vector3 v) => [round(-v.z), round(v.y), round(v.x)];
    final c = car.mounts.cabin;
    final (centre, axis, _) = steeringRim(car.interior.wheel, c);
    return {
      'body': car.body.id,
      'seat': seat.id,
      'move': move.id,
      'label': move.label,
      'clip': name,
      'seatClip': seated.name,
      'clipMade': poses.isNotEmpty,
      'marker': marker.name,
      if (conflicts.isNotEmpty) 'conflicts': conflicts,
      if (notes.isNotEmpty) 'notes': notes,
      'amount': amount,
      'duration': move.duration,
      if (hold case (final a, final b)?) ...{'holdFrom': a, 'holdTo': b},
      // (The wheel's turn at each key, radians about its axis, which
      // points at the driver: + turns left. The hands go round with the
      // rim, so a game that turns the steering wheel turns it so.)
      'wheelTurn': {
        'centre': file(centre + Vector3(0, car.lift, 0)),
        'axis': file(axis),
        'fps': driverMoveFps,
        'angles': _wheelTurns,
      },
      if (release case (final t, final at, final toward)?)
        'release': {
          'time': t,
          'joint': _throwHand(seat),
          'at': file(at),
          'toward': file(toward),
          // (Out of the driver's door window: a game winds it down, or
          // leaves it open, for the throw.)
          'window': 'driverDoor',
        },
    };
  }
}

/// The driver's door's side, as a sign of car z (+1: the car's +z, the
/// driver's right).
double _doorSide(CarSeat seat) => seat.hip.z >= 0 ? 1.0 : -1.0;

/// The hand that throws out of the driver's door window.
String _throwHand(CarSeat seat) => _doorSide(seat) > 0 ? 'handR' : 'handL';

/// Corners of a model: each one's place standing and the joints it
/// moves with (up to four, indices into [facetJoints]) and how much.
class _Corners {
  final seen = <String>{};
  final at = <Vector3>[];
  final joints = <int>[];
  final weights = <double>[];
}

/// [model]'s corners that move with the head (with [hair] in the hair's
/// place where given; without the hat where [hat] is false), and with
/// each arm (upper arm, forearm, hand).
(_Corners head, _Corners armL, _Corners armR) _cornersOf(
  FacetModel model, {
  Float32List? hair,
  bool hat = true,
  bool Function(String part)? only,
}) {
  final head = _Corners();
  final arms = [_Corners(), _Corners()];
  for (final e in model.parts.entries) {
    if (!hat && e.key == 'hat') continue;
    if (only != null && !only(e.key)) continue;
    final part = e.value;
    final pos = e.key == 'hair' && hair != null ? hair : part.mesh.positions;
    final j = part.joints, w = part.weights;
    for (var v = 0; v < part.mesh.vertexCount; v++) {
      var onHead = 0.0;
      final onArm = [0.0, 0.0];
      for (var i = 0; i < 4; i++) {
        final joint = j[v * 4 + i], wt = w[v * 4 + i];
        if (joint == FJ.head) onHead += wt;
        if (joint >= FJ.upperArmL && joint <= FJ.handL) onArm[0] += wt;
        if (joint >= FJ.upperArmL + 3 && joint <= FJ.handL + 3) {
          onArm[1] += wt;
        }
      }
      void add(_Corners to) {
        // (A corner shared by faces is checked once.)
        final id = [
          for (var i = 0; i < 3; i++) (pos[v * 3 + i] * 1e4).round(),
          for (var i = 0; i < 4; i++) j[v * 4 + i],
          for (var i = 0; i < 4; i++) (w[v * 4 + i] * 1e3).round(),
        ].join(',');
        if (!to.seen.add(id)) return;
        to.at.add(Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]));
        for (var i = 0; i < 4; i++) {
          final joint = j[v * 4 + i];
          // (What is no joint of the skeleton, a tail's hinge, goes with
          // the hips.)
          to.joints.add(joint < facetJoints.length ? joint : FJ.hips);
          to.weights.add(w[v * 4 + i].toDouble());
        }
      }

      if (onHead >= 0.5) add(head);
      for (var s = 0; s < 2; s++) {
        if (onArm[s] >= 0.5) add(arms[s]);
      }
    }
  }
  return (head, arms[0], arms[1]);
}

/// [a] and [b] together.
(_Corners, _Corners, _Corners) _merge(
  (_Corners, _Corners, _Corners) a,
  (_Corners, _Corners, _Corners) b,
) {
  _Corners both(_Corners x, _Corners y) => _Corners()
    ..at.addAll([...x.at, ...y.at])
    ..joints.addAll([...x.joints, ...y.joints])
    ..weights.addAll([...x.weights, ...y.weights]);
  return (both(a.$1, b.$1), both(a.$2, b.$2), both(a.$3, b.$3));
}

/// Each joint's turn in car space for [pose] (the character faces the
/// car's +x).
Map<String, Quaternion> _worldTurns(SeatedPose pose) {
  const parent = {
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
  final yaw = Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2);
  final out = <String, Quaternion>{
    'hips': yaw * (pose.rotations['hips'] ?? Quaternion.identity()),
  };
  for (final j in parent.keys) {
    out[j] = out[parent[j]]! * (pose.rotations[j] ?? Quaternion.identity());
  }
  return out;
}

/// Each joint's place in car space as [pose]'s turns put it, out from
/// the hips down the skeleton (as the file plays the clip: where an arm
/// cannot reach its target, the joints are where the turns take them).
Map<String, Vector3> _placed(
  SeatedPose pose,
  Map<String, Vector3> bind,
  Map<String, Quaternion> turns,
) {
  const parent = {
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
  final out = <String, Vector3>{'hips': pose.joints['hips']!};
  for (final j in parent.keys) {
    final p = parent[j]!;
    out[j] =
        out[p]! + turns[p]!.asRotationMatrix().transformed(bind[j]! - bind[p]!);
  }
  return out;
}

/// How far a pose's head and arms are into the car (metres, the worst
/// of each; 0 or less: clear): the roof, the sides and the back glass
/// for the head; the doors and the roof for the arms.
class _Into {
  _Into(
    this.roof,
    this.side,
    this.back,
    this.door,
    this.armRoof,
    this.handTop,
    this.shoulderTop,
  );
  final double roof, side, back;

  /// Each arm's hand's highest corner and its upper arm's (car y).
  final List<double> handTop, shoulderTop;

  /// The left arm's, then the right's.
  final List<double> door, armRoof;
}

/// The car's driver's door window beside [seat]: its front and back
/// (car x) and its sill at [x] (car y, the model's).
({double front, double rear, double Function(double x) sill}) _window(
  CarModel car,
  CarSeat seat,
) {
  final b = car.body;
  final s = b.length / 2 - seat.hip.x;
  final side = seat.hip.z >= 0 ? CarSide.right : CarSide.left;
  final doors = [
    for (final d in b.doors)
      if (d.oneSide == null || d.oneSide == side) d,
  ];
  final door =
      doors.where((d) => d.fromS <= s && s <= d.toS).firstOrNull ??
      doors.firstOrNull;
  final front = door == null ? seat.hip.x + 0.3 : b.x(door.fromS) - 0.06;
  final rear = door == null ? seat.hip.x - 0.3 : b.x(door.toS) + 0.06;
  return (
    front: front,
    rear: rear,
    sill: (x) => b.lowerTop(b.length / 2 - x) + car.lift,
  );
}

/// The cabin's side at [x], [y] (car space, the model's) by the driver:
/// the door cards up to the window's sill ([sill]), then the side glass
/// leaning in to the roof lining's edge.
double driverSideWall(
  CarModel car,
  double x,
  double y,
  double Function(double x) sill,
) {
  final c = car.mounts.cabin;
  final s = sill(x), top = c.headroomY + car.lift;
  if (y <= s || top <= s) return c.doorHalfWidth;
  final t = ((y - s) / (top - s)).clamp(0.0, 1.0);
  return c.doorHalfWidth + (c.roofHalfWidth - c.doorHalfWidth) * t;
}

_Into _into(
  CarModel car,
  CarSeat seat,
  FacetSpec spec,
  SeatedPose pose,
  (_Corners, _Corners, _Corners) corners, {
  bool throwArm = false,
  double fistL = 0,
  double fistR = 0,
}) {
  final c = car.mounts.cabin, lift = car.lift;
  final bind = facetBindJoints(spec);
  final turns = _worldTurns(pose);
  final placed = _placed(pose, bind, turns);
  final (head, armL, armR) = corners;
  // (Skinned as the engine skins: each joint's share of the corner,
  // M v + (to - M from) a joint, M its turn R, a fist's R S.)
  final n = facetJoints.length;
  final m = Float64List(n * 9), t = Float64List(n * 3);
  for (var j = 0; j < n; j++) {
    final o = j * 9;
    m.setRange(o, o + 9, turns[facetJoints[j]]!.asRotationMatrix().storage);
    // (A fist is the hand scaled in its own axes, as the clip keys it:
    // R S.)
    final fist = j == FJ.handL
        ? fistL
        : j == FJ.handL + 3
        ? fistR
        : 0.0;
    if (fist != 0) {
      final (fx, fy, fz) = seatFist;
      final k = [1 + (fx - 1) * fist, 1 + (fy - 1) * fist, 1 + (fz - 1) * fist];
      for (var col = 0; col < 3; col++) {
        for (var row = 0; row < 3; row++) {
          m[o + col * 3 + row] *= k[col];
        }
      }
    }
    final f = bind[facetJoints[j]]!, p = placed[facetJoints[j]]!;
    // (Column-major: m[col * 3 + row].)
    for (var row = 0; row < 3; row++) {
      t[j * 3 + row] =
          p[row] -
          (m[o + row] * f.x + m[o + 3 + row] * f.y + m[o + 6 + row] * f.z);
    }
  }
  var qx = 0.0, qy = 0.0, qz = 0.0;
  void at(_Corners c, int i) {
    final v = c.at[i];
    final vx = v.x, vy = v.y, vz = v.z;
    qx = qy = qz = 0;
    for (var k = 0; k < 4; k++) {
      final w = c.weights[i * 4 + k];
      if (w <= 0) continue;
      final j = c.joints[i * 4 + k], o = j * 9, u = j * 3;
      qx += w * (m[o] * vx + m[o + 3] * vy + m[o + 6] * vz + t[u]);
      qy += w * (m[o + 1] * vx + m[o + 4] * vy + m[o + 7] * vz + t[u + 1]);
      qz += w * (m[o + 2] * vx + m[o + 5] * vy + m[o + 8] * vz + t[u + 2]);
    }
  }

  final win = _window(car, seat);
  // (The sill and the side by the centimetre along the car.)
  final sills = <int, double>{};
  double sill(double x) => sills[(x * 100).round()] ??= win.sill(x);
  var roof = -1.0, side = -1.0, back = -1.0;
  for (var i = 0; i < head.at.length; i++) {
    at(head, i);
    roof = math.max(roof, qy - (c.headroomAt(qx) + lift));
    side = math.max(side, qz.abs() - driverSideWall(car, qx, qy, sill));
    back = math.max(back, backAt(c, qy - lift) - qx);
  }
  final doorSide = _doorSide(seat);
  final door = [-1.0, -1.0], armRoof = [-1.0, -1.0];
  final handTop = [-9.0, -9.0], shoulderTop = [-9.0, -9.0];
  for (final (a, (arm, k)) in [(armL, -1.0), (armR, 1.0)].indexed) {
    // (k: the side of car z the arm is on, the left arm the car's -z.)
    final throwing = throwArm && k == doorSide;
    for (var i = 0; i < arm.at.length; i++) {
      at(arm, i);
      // (Half or more on the hand, or on the upper arm.)
      var onHand = 0.0, onUpper = 0.0;
      for (var k = 0; k < 4; k++) {
        final jt = arm.joints[i * 4 + k], wt = arm.weights[i * 4 + k];
        if (jt == FJ.handL + 3 * a) onHand += wt;
        if (jt == FJ.upperArmL + 3 * a) onUpper += wt;
      }
      if (onHand >= 0.5) handTop[a] = math.max(handTop[a], qy);
      if (onUpper >= 0.5) shoulderTop[a] = math.max(shoulderTop[a], qy);
      final roofY = c.headroomAt(qx) + lift;
      armRoof[a] = math.max(armRoof[a], qy - roofY);
      final out = qz.abs() - driverSideWall(car, qx, qy, sill);
      if (out <= 0) continue;
      // (Out through the window: over the sill, under the roof, between
      // the window's front and back.)
      if (throwing &&
          qz * doorSide > 0 &&
          qy > sill(qx) + 0.01 &&
          qy < roofY - 0.02 &&
          qx < win.front &&
          qx > win.rear) {
        continue;
      }
      door[a] = math.max(door[a], out);
    }
  }
  return _Into(roof, side, back, door, armRoof, handTop, shoulderTop);
}

/// The key of [move] at [t] for the driver sat as [base] in [car],
/// [amount] of it; [pose] the pose at [t] with the hands on the rim
/// (to place hands that leave it by the body as it is then).
DriverKey _keyAt(
  DriverMove move,
  double t,
  double amount,
  CarModel car,
  CarSeat seat,
  SeatedPose base,
  FacetSpec spec, {
  SeatedPose? pose,
  double turnScale = 1,
}) {
  final a = amount;
  final f = base.fit;
  final c = car.mounts.cabin, lift = car.lift;
  final rim = steeringRim(car.interior.wheel, c);
  Vector3 onRim(double k, double turn) =>
      rimHold(rim, f.hold, k, turn: turn) + Vector3(0, lift, 0);
  Vector3 mix(Vector3 p, Vector3 q, double w) => p + (q - p) * w;
  final h = spec.height / 1.75;
  // (The door's side in the character's own axes: + its left.)
  final door = _doorSide(seat) > 0 ? -1.0 : 1.0;
  final up = Vector3(0, 1, 0), ahead = Vector3(1, 0, 0);
  // (Towards the driver's door, car space.)
  final out = Vector3(0, 0, _doorSide(seat));
  final j = (pose ?? base).joints;
  String sideOf(double k) => k > 0 ? 'L' : 'R';
  switch (move) {
    case DriverMove.leanLeft || DriverMove.leanRight:
      final dir = move == DriverMove.leanLeft ? 1.0 : -1.0;
      final e = _env(t, 0, 0.3, 0.95, 1.3) * a;
      final turn = dir * 0.75 * e * turnScale;
      return DriverKey(
        DriverAct(
          roll: dir * 0.2 * e,
          twist: dir * 0.06 * e,
          headYaw: dir * 0.14 * e,
          headRoll: -dir * 0.1 * e,
          palmL: onRim(1, turn),
          palmR: onRim(-1, turn),
        ),
        1,
        1,
        turn,
      );
    case DriverMove.lookBackLeft || DriverMove.lookBackRight:
      final dir = move == DriverMove.lookBackLeft ? 1.0 : -1.0;
      final e = _env(t, 0, 0.45, 1.25, 1.8) * a;
      // (The hand on the side looked over leaves the wheel for the
      // thigh, the other keeps it.)
      final off = _env(t, 0.05, 0.4, 1.3, 1.72);
      final n = sideOf(dir);
      final hip = j['upperLeg$n']!, knee = j['lowerLeg$n']!;
      final thigh = hip + (knee - hip) * 0.5 + up * (0.075 * h);
      final rimPalm = onRim(dir, 0);
      final palm = mix(rimPalm, thigh, off);
      return DriverKey(
        DriverAct(
          twist: dir * 0.5 * e,
          headYaw: dir * 1.05 * e,
          roll: dir * 0.04 * e,
          headPitch: 0.05 * e,
          palmL: dir > 0 ? palm : onRim(1, 0),
          palmR: dir < 0 ? palm : onRim(-1, 0),
        ),
        dir > 0 ? 1 - off : 1,
        dir < 0 ? 1 - off : 1,
        0,
        rimL: dir < 0 || off < 0.01,
        rimR: dir > 0 || off < 0.01,
      );
    case DriverMove.throwOut:
      // (The door's hand: wound up beside the shoulder, flung out of the
      // window over its sill, back on the wheel.)
      final n = door > 0 ? 'L' : 'R';
      final k = door;
      final shoulder = j['upperArm$n']!;
      final win = _window(car, seat);
      var wind =
          shoulder + up * (0.24 * h) - ahead * (0.04 * h) - out * (0.06 * h);
      final roofY = c.headroomAt(shoulder.x + 0.15) + lift;
      if (wind.y > roofY - 0.1 * h) {
        wind = Vector3(wind.x, roofY - 0.1 * h, wind.z);
      }
      final double relY = (shoulder.y + 0.05 * h).clamp(
        math.min(win.sill(shoulder.x + 0.15) + 0.25, roofY - 0.12),
        roofY - 0.12,
      );
      final release = Vector3(
        math.min(shoulder.x + 0.15 * h, win.front - 0.08),
        relY,
        _doorSide(seat) * (c.doorHalfWidth + (0.06 + 0.16 * a) * h),
      );
      final follow = release + ahead * (0.06 * h);
      final inside = Vector3(
        follow.x,
        follow.y,
        _doorSide(seat) * (c.doorHalfWidth - 0.12 * h),
      );
      final rimPalm = onRim(k, 0);
      final Vector3 palm;
      if (t < 0.45) {
        palm = mix(rimPalm, wind, _rise(t, 0.05, 0.45));
      } else if (t < 0.6) {
        palm = mix(wind, release, _rise(t, 0.45, 0.6));
      } else if (t < 0.78) {
        palm = mix(release, follow, _rise(t, 0.6, 0.78));
      } else if (t < 1.0) {
        // (Back in through the window before down to the wheel.)
        palm = mix(follow, inside, _rise(t, 0.78, 1.0));
      } else {
        palm = mix(inside, rimPalm, _rise(t, 1.0, 1.4));
      }
      final windUp = _env(t, 0.05, 0.42, 0.45, 0.6);
      final fling = _env(t, 0.45, 0.6, 0.75, 1.35);
      final fist = t < 0.58
          ? 1.0
          : t < 1.2
          ? 1 - _rise(t, 0.58, 0.64)
          : _rise(t, 1.2, 1.4);
      final elbowUp = -0.4 + 0.8 * _env(t, 0.4, 0.5, 0.8, 1.0);
      // (Back while winding up and throwing, down coming back in.)
      final aft = -1 + 0.7 * _rise(t, 0.75, 0.95);
      final act = DriverAct(
        twist: (-door * 0.12 * windUp + door * 0.2 * fling) * a,
        roll: door * 0.06 * fling * a,
        headYaw: door * 0.45 * fling * a,
        palmL: k > 0 ? palm : onRim(1, 0),
        palmR: k < 0 ? palm : onRim(-1, 0),
        // (The elbow back and in while the hand is off the wheel.)
        // (Lifted over the sill as the hand goes out.)
        poleL: k > 0 && t > 0.08 && t < 1.3
            ? Vector3(-0.3, elbowUp, aft)
            : null,
        poleR: k < 0 && t > 0.08 && t < 1.3 ? Vector3(0.3, elbowUp, aft) : null,
      );
      final held = t < 0.05 || t >= 1.4;
      return DriverKey(
        act,
        k > 0 ? fist : 1,
        k < 0 ? fist : 1,
        0,
        rimL: k < 0 || held,
        rimR: k > 0 || held,
      );
    case DriverMove.spinOut:
      // (A jolt, the body thrown one way and back, dying away; the hands
      // braced on the wheel, sawing at it.)
      final fade = 1 - _rise(t, 1.1, 1.55);
      double g(double s) =>
          s <= 0 ? 0 : math.exp(-2.2 * s) * math.sin(2 * math.pi * 1.6 * s);
      final jolt = t <= 0 ? 0.0 : math.exp(-6 * t) * math.min(1, t / 0.08);
      final turn = 1.1 * a * fade * g(t + 0.05) / 0.75 * turnScale;
      return DriverKey(
        DriverAct(
          roll: 0.22 * a * fade * g(t) / 0.75,
          twist: 0.1 * a * fade * g(t - 0.03) / 0.75,
          headRoll: -0.12 * a * fade * g(t - 0.07) / 0.75,
          headYaw: 0.25 * a * fade * g(t - 0.09) / 0.75,
          headPitch: -0.22 * a * jolt,
          palmL: onRim(1, turn),
          palmR: onRim(-1, turn),
        ),
        1,
        1,
        turn,
      );
    case DriverMove.celebrate:
      // (The hand away from the door punches up, three times, as high as
      // the roof leaves room for, then back on the wheel.)
      final k = -door;
      final n = sideOf(k);
      final shoulder = j['upperArm$n']!;
      final inward = -out;
      final hand = spec.height * 0.06;
      var top = shoulder + up * (0.55 * h * a) + inward * 0.05 + ahead * 0.06;
      final roofY = c.headroomAt(top.x) + lift;
      if (top.y > roofY - hand - 0.05) {
        top = Vector3(top.x, roofY - hand - 0.05, top.z);
      }
      final w = _env(t, 0.02, 0.38, 1.35, 1.85);
      final pump = t < 0.38 || t > 1.34
          ? 0.0
          : 0.5 - 0.5 * math.cos(2 * math.pi * (t - 0.38) / 0.32);
      final target = top - up * (0.1 * h * pump);
      final palm = mix(onRim(k, 0), target, w);
      final e = _env(t, 0, 0.35, 1.35, 1.9) * a;
      return DriverKey(
        DriverAct(
          headPitch: -0.16 * e,
          headRoll: k * 0.05 * e,
          roll: -k * 0.04 * e,
          palmL: k > 0 ? palm : onRim(1, 0),
          palmR: k < 0 ? palm : onRim(-1, 0),
          poleL: k > 0 && w > 0.05 ? Vector3(0.8, -0.4, 0.1) : null,
          poleR: k < 0 && w > 0.05 ? Vector3(-0.8, -0.4, 0.1) : null,
        ),
        1,
        1,
        0,
        rimL: k < 0 || w < 0.01,
        rimR: k > 0 || w < 0.01,
      );
  }
}

/// How far the hands meant to hold the rim at [key] are from where it
/// puts them, the worse (the arms too short to reach it).
double _rimShort(DriverKey key, SeatedPose pose) => [
  if (key.rimL && key.act.palmL != null)
    (key.act.palmL! - pose.joints['palmL']!).length,
  if (key.rimR && key.act.palmR != null)
    (key.act.palmR! - pose.joints['palmR']!).length,
].fold(0.0, math.max);

/// One of a move's own conflicts, its worst over the move: [code]
/// ([driverMoveConflicts]), what of the character ([part]) goes into
/// what of the car ([into], its node [node]), [by] metres, at [time].
class _Worst {
  _Worst(this.code, this.part, this.into, this.node, {this.yellowTo});
  final String code, part, into, node;

  /// The most that is still yellow (null: [fitYellowClip]).
  final double? yellowTo;
  double by = 0;
  double time = 0;

  void see(double v, double t) {
    if (v > by) {
      by = v;
      time = t;
    }
  }

  int get mm => (by * 1000).round();

  /// Null: none (under a millimetre).
  FitMarker? get level => mm < 1
      ? null
      : mm <= ((yellowTo ?? fitYellowClip) * 1000).round()
      ? FitMarker.yellow
      : FitMarker.red;

  Map<String, Object?> json(String says) => {
    'code': code,
    'level': level!.name,
    'part': part,
    'into': into,
    'node': node,
    'mm': mm,
    'says': says,
    'during': 'move',
    'time': (time * 1000).round() / 1000,
  };
}

/// Every driver move for [model] in the driver's seat of each car of
/// [seated] (its seats as [seatedExports] makes them; only the drivers'
/// are used), graded against the seat's own markers ([seatMarkers]:
/// [characterFitMarkers] of the same seats, worked out if not given).
List<DriverMoveExport> driverMoveExports(
  FacetModel model,
  List<SeatedExport> seated, {
  Map<String, Object?>? seatMarkers,
}) {
  final spec = model.spec;
  final legs = legProfile(model);
  final hairProfile = headwearProfile(model, hair: true);
  final out = <DriverMoveExport>[];
  final markers = seatMarkers ?? characterFitMarkers(model, seated);
  final seatEntries = (markers['seats']! as List).cast<Map<String, Object?>>();
  // (The corners once: the hair's for each way it is flattened.)
  final body = _cornersOf(model, only: (p) => p != 'hair' && p != 'hat');
  final hatCorners = _cornersOf(model, only: (p) => p == 'hat');
  final hairCorners = <Float32List?, (_Corners, _Corners, _Corners)>{};
  for (final s in seated) {
    if (!s.seat.driver) continue;
    // (The seat's own level and conflicts: the move starts and ends in
    // it, so it is never better than they are.)
    final seatEntry = seatEntries.firstWhere(
      (e) => e['body'] == s.car.body.id && e['seat'] == s.seat.id,
    );
    final seatLevel = FitMarker.values.byName(seatEntry['marker']! as String);
    final seatConflicts = [
      for (final c in (seatEntry['conflicts'] as List? ?? const []))
        {...(c as Map).cast<String, Object?>(), 'during': 'seat'},
    ];
    final hatOn = s.hatSeat == null;
    final headwear = headwearProfile(model, hat: hatOn);
    final corners = _merge(
      body,
      _merge(
        hatOn ? hatCorners : (_Corners(), _Corners(), _Corners()),
        hairCorners[s.hair] ??= _cornersOf(
          model,
          hair: s.hair,
          only: (p) => p == 'hair',
        ),
      ),
    );
    SeatedPose poseOf(DriverAct act) => seatedPose(
      spec,
      s.car,
      s.seat,
      fit: s.pose.fit,
      headwear: headwear,
      hair: hairProfile,
      legs: legs,
      act: act,
    );
    final base = poseOf(const DriverAct());
    final restShort = _rimShort(
      _keyAt(DriverMove.leanLeft, 0, 1, s.car, s.seat, base, spec),
      base,
    );
    final rest = _into(
      s.car,
      s.seat,
      spec,
      base,
      corners,
      throwArm: true,
      fistL: 1,
      fistR: 1,
    );
    final doorSide = _doorSide(s.seat);
    final doorNode = s.car.movers.any((m) => m.id.startsWith('door.front.'))
        ? (doorSide > 0 ? 'door.front.right' : 'door.front.left')
        : (doorSide > 0 ? 'door.right' : 'door.left');
    for (final move in DriverMove.values) {
      final n = (move.duration * driverMoveFps).round();
      final times = [for (var i = 0; i <= n; i++) i / driverMoveFps];
      if (!s.pose.fit.grips) {
        // (Hands that do not reach the wheel: no move is made of them.)
        out.add(
          DriverMoveExport._(
            s,
            move,
            times: const [],
            poses: const [],
            keys: const [],
            amount: 0,
            marker: FitMarker.red,
            conflicts: [
              ...seatConflicts,
              {
                'code': 'noMove',
                'level': FitMarker.red.name,
                'part': 'hands',
                'into': 'steering wheel',
                'node': 'steering',
                'says':
                    'no ${move.label.toLowerCase()} is made: the hands do '
                    'not reach the steering wheel',
                'during': 'move',
              },
            ],
          ),
        );
        continue;
      }
      var keys = <DriverKey>[], poses = <SeatedPose>[];
      var amount = 0.0;
      var worst = <_Worst>[];
      var level = FitMarker.green;
      for (final a in driverMoveAmounts) {
        amount = a;
        keys = [];
        poses = [];
        final arm = ['left arm', 'right arm'];
        worst = [
          _Worst('moveHeadInRoof', 'head', 'roof lining', 'cabin.lining'),
          _Worst('moveHeadInSide', 'head', 'side window', doorNode),
          _Worst('moveHeadInBack', 'head', 'back glass', 'cabin'),
          for (final i in [0, 1])
            _Worst('moveArmInDoor', arm[i], 'door', doorNode),
          for (final i in [0, 1])
            _Worst('moveArmInRoof', arm[i], 'roof lining', 'cabin.lining'),
          _Worst(
            'moveHandOffWheel',
            'hand',
            'steering wheel',
            'steering',
            yellowTo: driverMoveHandYellow,
          ),
        ];
        final [roof, side, back, doorL, doorR, armRoofL, armRoofR, hand] =
            worst;
        final fistLow = _Worst(
          'fistLow',
          doorSide > 0 ? 'left hand' : 'right hand',
          'roof lining',
          'cabin.lining',
          yellowTo: 1,
        );
        if (move == DriverMove.celebrate) worst.add(fistLow);
        level = FitMarker.green;
        for (final t in times) {
          // (First with the body moved, to place the hands by it; the
          // wheel turned less where the hands on it would not reach it
          // turned the whole way.)
          late DriverKey key;
          late SeatedPose pose;
          var short = 0.0;
          for (final turn in const [1.0, 0.75, 0.5, 0.25, 0.0]) {
            // (Only a hand placed by the shoulder needs the body first.)
            SeatedPose? body;
            if (move == DriverMove.throwOut || move == DriverMove.celebrate) {
              final first = _keyAt(move, t, a, s.car, s.seat, base, spec);
              body = poseOf(
                DriverAct(
                  roll: first.act.roll,
                  twist: first.act.twist,
                  headYaw: first.act.headYaw,
                  headPitch: first.act.headPitch,
                  headRoll: first.act.headRoll,
                ),
              );
            }
            key = _keyAt(
              move,
              t,
              a,
              s.car,
              s.seat,
              base,
              spec,
              pose: body,
              turnScale: turn,
            );
            pose = poseOf(key.act);
            short = _rimShort(key, pose);
            if (short <= restShort + 0.01 || key.wheelTurn == 0) break;
          }
          keys.add(key);
          poses.add(pose);
          // (A smaller amount will be tried: no need to finish this one.)
          if (level == FitMarker.red && a != driverMoveAmounts.last) break;
          final into = _into(
            s.car,
            s.seat,
            spec,
            pose,
            corners,
            throwArm: move == DriverMove.throwOut,
            fistL: key.fistL,
            fistR: key.fistR,
          );
          // (How much further than the seat pose: the seat's own clips
          // are the seat's conflicts.)
          double worse(double now, double was) => now - math.max(was, 0);
          // (A hand within half the rim's thickness is on it.)
          hand.see(short - restShort - 0.005, t);
          roof.see(worse(into.roof, rest.roof), t);
          side.see(worse(into.side, rest.side), t);
          back.see(worse(into.back, rest.back), t);
          doorL.see(worse(into.door[0], rest.door[0]), t);
          doorR.see(worse(into.door[1], rest.door[1]), t);
          armRoofL.see(worse(into.armRoof[0], rest.armRoof[0]), t);
          armRoofR.see(worse(into.armRoof[1], rest.armRoof[1]), t);
          if (move == DriverMove.celebrate && keys.length == 10) {
            // (The fist up over the shoulder at the first pump.)
            final a = doorSide > 0 ? 0 : 1;
            fistLow.see(into.shoulderTop[a] - into.handTop[a] + 0.001, t);
          }
          for (final w in worst) {
            final l = w.level;
            if (l != null && l.index > level.index) level = l;
          }
        }
        if (move == DriverMove.throwOut && poses.length == times.length) {
          // (Out of the window at the release.)
          final i = (0.6 * driverMoveFps).round();
          final palm = poses[i]
              .joints[_throwHand(s.seat) == 'handR' ? 'palmR' : 'palmL']!;
          final throwShort =
              _Worst(
                'throwShort',
                _throwHand(s.seat) == 'handR' ? 'right hand' : 'left hand',
                "driver's window",
                doorNode,
                yellowTo: 0,
              )..see(
                s.car.mounts.cabin.doorHalfWidth + 0.03 - palm.z * doorSide,
                times[i],
              );
          worst.add(throwShort);
          if (throwShort.level != null) level = FitMarker.red;
        }
        if (level != FitMarker.red) break;
      }
      (double, Vector3, Vector3)? release;
      if (move == DriverMove.throwOut) {
        final i = (0.6 * driverMoveFps).round();
        final palm =
            poses[i].joints[_throwHand(s.seat) == 'handR' ? 'palmR' : 'palmL']!;
        final toward = (Vector3(0.35, 0.15, doorSide)).normalized();
        release = (times[i], palm, toward);
      }
      String says(_Worst w) => switch (w.code) {
        'moveHandOffWheel' =>
          'a hand comes ${w.mm} mm off the steering wheel rim',
        'fistLow' =>
          'the roof keeps the celebrating fist ${w.mm} mm under the top of '
              'the shoulder',
        'throwShort' =>
          'the ${w.part} stops ${w.mm} mm short of getting out of the '
              "driver's window",
        _ => 'the ${w.part} goes ${w.mm} mm into the ${w.into}',
      };
      final moveConflicts = [
        for (final w in worst)
          if (w.level != null) w.json(says(w)),
      ];
      final all = [...seatConflicts, ...moveConflicts];
      var marker = seatLevel;
      for (final c in moveConflicts) {
        final l = FitMarker.values.byName(c['level']! as String);
        if (l.index > marker.index) marker = l;
      }
      out.add(
        DriverMoveExport._(
          s,
          move,
          times: times,
          poses: poses,
          keys: keys,
          amount: amount,
          marker: marker,
          conflicts: all,
          release: release,
        ),
      );
    }
  }
  return out;
}

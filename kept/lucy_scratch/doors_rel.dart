/// How the junkyard ape's forearm doors get out of the way of its hands,
/// arms, chest and head: each slides along its arm and swings on its
/// hinges, off the arm, never into it.
///
/// The way each goes through each move is worked out once, from the
/// pieces' own triangles, by tool/junk_ape_doors_test.dart, and kept in
/// doors.g.dart: run that again after changing a move or the arms.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'doors.g.dart';
import 'rig.dart';

/// Where a forearm door is, from where its slide alone would have it:
/// on along the arm (m), hinged off it at one end (above 0: the hand's
/// end lifts; below: the elbow's) and swung open on one long edge or the
/// other, as a car's door is (rad).
typedef ApeDoorPlace = (double, double, double);

/// One step of each of [ApeDoorPlace]'s in doors.g.dart.
const apeDoorSteps = (0.15, 0.3, 0.3);

/// Off: the doors only slide (the tool that works their ways out starts
/// from that).
bool apeDoorsSwing = true;

/// A forearm door: its hinges, and where it stands at a place.
class ApeDoor {
  /// [points] are its corners about [rest], where it hangs; [elbow] and
  /// [fist] are its arm's joints; [way] is the way it slides.
  ApeDoor(
    Iterable<Vector3> points,
    Vector3 rest,
    Vector3 elbow,
    Vector3 fist,
    this.way,
  ) {
    final out = rest - (elbow + fist) / 2.0;
    across = way.cross((out - way * out.dot(way)).normalized());
    (double, double) reach(Vector3 d) {
      var lo = double.infinity, hi = -double.infinity;
      for (final p in points) {
        lo = math.min(lo, p.dot(d));
        hi = math.max(hi, p.dot(d));
      }
      return (lo, hi);
    }

    _along = reach(way);
    _over = reach(across);
  }

  final Vector3 way;
  late final Vector3 across;
  late final (double, double) _along, _over;

  /// It at [p], where it would else be at [at], turned [turn].
  (Vector3, Quaternion) placed(Vector3 at, Quaternion turn, ApeDoorPlace p) {
    final (v, tilt, open) = p;
    if (v == 0 && tilt == 0 && open == 0) return (at, turn);
    final dir = quatTurn(turn, way), side = quatTurn(turn, across);
    final r = Quaternion.axisAngle(side, tilt);
    final o = Quaternion.axisAngle(dir, -open);
    final pin = dir * (tilt >= 0 ? _along.$1 : _along.$2);
    final edge = side * (open >= 0 ? _over.$1 : _over.$2);
    final q = pin + quatTurn(r, edge - quatTurn(o, edge) - pin);
    return (at + dir * v + q, r * o * turn);
  }
}

/// The place of forearm door [joint] (`p_forearm_door_in_L`...) at [key]
/// of move [move], on an ape with [knuckles] (its hands are not the same
/// size with each kind, so the doors go other ways).
ApeDoorPlace apeDoorPlace(
  String knuckles,
  String move,
  String joint,
  double key,
) {
  final path = apeDoorsSwing
      ? junkApeDoorPaths['$knuckles/$move/$joint']
      : null;
  if (path == null) return (0, 0, 0);
  final last = path.length ~/ 3 - 1;
  final k = key.clamp(0.0, last.toDouble());
  final i = math.min(k.floor(), last - 1), s = k - i;
  double at(int n, double step) {
    final a = path.codeUnitAt(i * 3 + n), b = path.codeUnitAt(i * 3 + 3 + n);
    return (a * (1 - s) + b * s - apeDoorZero) * step;
  }

  return (
    at(0, apeDoorSteps.$1),
    at(1, apeDoorSteps.$2),
    at(2, apeDoorSteps.$3),
  );
}

/// The letter for no steps in doors.g.dart: 'm'.
const apeDoorZero = 0x6d;

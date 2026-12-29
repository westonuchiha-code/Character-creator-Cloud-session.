// The two spins into a wheelstand on the cars they are hardest for: low ones, high
// ones, a tail that sticks out. While its nose is up the tail never touches
// the road and the back tyres stay on it, and the move keeps to the room
// EXPORTS.md says it needs.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/acts/acts.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the swing carries it up: it never slows before its nose lifts', () {
    final act = carActs.firstWhere((a) => a.name == 'stunt_swing_wheelstand');
    for (final b in carBodies) {
      final stance = CarStance(
        buildCarModel(
          CarKit.repair(CarDesign(name: 'Stunt', parts: {'body': b.id})),
        ),
      );
      (double, double) going(double t) {
        final a = stance.poseOf(act, t - 0.02),
            z = stance.poseOf(act, t + 0.02);
        return (
          math.sqrt(math.pow(z.x - a.x, 2) + math.pow(z.z - a.z, 2)) / 0.04,
          (z.yaw - a.yaw) / 0.04,
        );
      }

      final (_, spun) = going(1);
      for (var t = 1.0; t < 2.6; t += 0.05) {
        final (speed, turn) = going(t);
        expect(speed, greaterThan(5), reason: '${b.id} at $t');
        expect(turn, greaterThan(spun * 0.65), reason: '${b.id} at $t');
      }
      // (Up in the middle of the spin, before it is once round.)
      final lifts = stance.poseOf(act, 1.6);
      expect(lifts.stand, greaterThan(0.15));
      expect(lifts.yaw, lessThan(2 * math.pi));
    }
  });

  for (final (b, name) in [
    for (final b in carBodies) ...[
      (b, 'stunt_spin_wheelstand'),
      (b, 'stunt_swing_wheelstand'),
    ],
  ]) {
    test('${b.id}: $name on any build', () {
      final act = carActs.firstWhere((a) => a.name == name);
      for (final parts in const [
        <String, String>{},
        {'ride': 'slammed', 'bumperR': 'diffuser', 'exhaust': 'takeyari'},
        {'ride': 'slammed', 'exhaust': 'quad', 'bumperR': 'towHitch'},
        {'ride': 'raised', 'bumperR': 'longTail', 'mudFlaps': 'black'},
        {'ride': 'sky', 'tyre': 'mudLug', 'tyreHeight': 'big'},
      ]) {
        final m = buildCarModel(
          CarKit.repair(
            CarDesign(name: 'Stunt', parts: {'body': b.id, ...parts}),
          ),
        );
        final stance = CarStance(m);
        var left = 0.0, right = 0.0, along = 0.0, high = 0.0;
        for (var i = 0; i <= act.seconds * actRate; i++) {
          final t = i / actRate;
          final pose = stance.poseOf(act, t), s = stance.of(pose);
          final why = '${b.id} $parts at $t';
          final whole = Matrix4.compose(s.at, s.turn, Vector3.all(1));
          for (final (k, c) in stance.corners.indexed) {
            final up = whole.transformed3(s.corners[k].at).y - c.hub.y;
            if (c.front) {
              high = math.max(high, up);
            } else if (pose.stand > 0.1) {
              expect(up.abs(), lessThan(0.006), reason: '$why ${c.wheel}');
            }
          }
          final body =
              whole * Matrix4.compose(s.bodyAt, s.bodyTurn, Vector3.all(1));
          for (final p in m.pieces) {
            if (p.wheel || p.unsprung || p.ground || p.kingpin != null) {
              continue;
            }
            final v = p.mesh.positions;
            for (var k = 0; k + 2 < v.length; k += 3) {
              final at = body.transformed3(
                p.position + Vector3(v[k], v[k + 1], v[k + 2]),
              );
              if (pose.stand > 0 && at.y < 0.005) {
                fail('$why: ${p.name} at ${at.y}');
              }
              left = math.max(left, -at.z);
              right = math.max(right, at.z);
              along = math.max(along, at.x.abs());
            }
          }
        }
        expect(left, lessThan(6));
        expect(right, lessThan(3.5));
        expect(along, lessThan(4.5));
        // ignore: avoid_print
        print(
          '${b.id} $parts: up ${high.toStringAsFixed(2)}, left '
          '${left.toStringAsFixed(1)}, right ${right.toStringAsFixed(1)}, '
          'along ${along.toStringAsFixed(1)}',
        );
        expect(high, greaterThan(0.2), reason: '${b.id} $parts');
        expect(stance.spare, greaterThan(-0.0005), reason: '${b.id} $parts');
      }
    });
  }
}

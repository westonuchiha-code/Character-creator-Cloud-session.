// Turning a rotation into the three angles the moves are keyed in and
// back again gives the same rotation, straight up and down too (x at 90
// or -90 degrees, where y and z turn about one line and the usual
// formula answers with rounding noise: an arm held straight out flew
// about in Confused).
import 'dart:math' as math;

import 'package:character_creator/src/moves/moves_dance.dart' show turnBetween;
import 'package:character_creator/src/moves/turns.dart';
import 'package:flutter_test/flutter_test.dart';

/// The angle between two rotations, degrees.
double _apart(Turn a, Turn b) {
  final dot = (a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3 + a.$4 * b.$4).abs();
  return 2 * math.acos(dot.clamp(0.0, 1.0)) * 180 / math.pi;
}

void main() {
  test('angles and back: the same rotation, at 90 up and down as well', () {
    for (final x in [-90.0, -89.99, -45.0, 0.0, 30.0, 89.9, 89.99, 90.0]) {
      for (var y = -170.0; y <= 180; y += 25) {
        for (var z = -170.0; z <= 180; z += 25) {
          final q = turnOfAngles((x, y, z));
          final back = turnOfAngles(anglesOfTurn(q));
          expect(_apart(q, back), lessThan(0.15), reason: '$x $y $z');
        }
      }
    }
  });

  test('part of the way between two poses is between them', () {
    // (The Robot's arm: held at -90, and on the way there.)
    for (final (a, b) in [
      ((-90.0, 0.0, -10.0), (-90.0, 0.0, -10.0)),
      ((0.0, 0.0, -90.0), (-90.0, 0.0, -10.0)),
      ((90.0, 0.0, 10.0), (90.0, 20.0, 40.0)),
    ]) {
      final p = turnOfAngles(a), q = turnOfAngles(b);
      final whole = _apart(p, q);
      for (var t = 0.0; t <= 1; t += 0.05) {
        final m = turnOfAngles(turnBetween(a, b, t));
        expect(_apart(p, m), closeTo(whole * t, 0.3), reason: '$a $b $t');
        expect(_apart(q, m), closeTo(whole * (1 - t), 0.3));
      }
    }
  });
}

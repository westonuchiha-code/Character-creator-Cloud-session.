import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/laps.dart';
import 'package:test_track/src/track.dart';

void main() {
  final t = Track.circuit();

  test('the circuit is a closed loop about a kilometre long', () {
    expect(t.length, inInclusiveRange(800, 1300));
    expect(t.points, greaterThan(300));
    // Even steps, also from the last point back to the first.
    for (var i = 0; i < t.points; i++) {
      final j = (i + 1) % t.points;
      final d = math.sqrt(
        math.pow(t.xs[j] - t.xs[i], 2) + math.pow(t.zs[j] - t.zs[i], 2),
      );
      expect(d, closeTo(t.length / t.points, 0.15));
    }
  });

  test('the road never runs over itself', () {
    // Points far apart along the lap are never closer than the road's
    // width (plus the kerbs).
    for (var i = 0; i < t.points; i += 2) {
      for (var j = i + 1; j < t.points; j += 2) {
        final along = (t.distances[j] - t.distances[i]).abs();
        if (math.min(along, t.length - along) < 40) continue;
        final d = math.sqrt(
          math.pow(t.xs[j] - t.xs[i], 2) + math.pow(t.zs[j] - t.zs[i], 2),
        );
        expect(d, greaterThan(t.width + 6), reason: 'points $i and $j');
      }
    }
  });

  test('no bend is tighter than the road and its kerbs can follow', () {
    for (var i = 0; i < t.points; i++) {
      expect(1 / t.curvature(i).abs(), greaterThan(15), reason: 'point $i');
    }
  });

  test('it starts on the straight', () {
    for (var i = -15; i <= 15; i++) {
      expect(t.curvature((i + t.points) % t.points).abs(), lessThan(0.004));
    }
  });

  test('locate finds where a point is along and across the road', () {
    for (final s in [0.0, 100.0, 333.0, t.length - 5]) {
      final (x, z) = t.at(s, offset: 3);
      final spot = t.locate(x, z);
      final d = (spot.distance - s).abs();
      // (On a bend the distance at the side differs a little.)
      expect(math.min(d, t.length - d), lessThan(1));
      expect(spot.offset, closeTo(3, 0.3));
      expect(t.onRoad(spot.offset), isTrue);
      final (fx, fz) = t.at(s, offset: -20);
      expect(t.onRoad(t.locate(fx, fz).offset), isFalse);
      // The hint finds the same.
      expect(t.locate(x, z, near: spot.index).index, spot.index);
    }
  });

  test('a lap counts after going all the way round', () {
    final laps = LapTimer(t.length);
    // Behind the line, across it (the clock starts), then round.
    var s = t.length - 10;
    laps.update(s, 0);
    var finished = 0;
    for (var i = 0; i < 3000; i++) {
      s = (s + 1) % t.length;
      if (laps.update(s, 0.05)) finished++;
    }
    expect(laps.running, isTrue);
    // 3000 m driven from 10 m before the line: two whole laps (and some).
    final whole = ((3000 - 10) / t.length).floor();
    expect(finished, whole);
    expect(laps.laps, whole);
    expect(laps.last, closeTo(t.length * 0.05, 0.06));
    expect(laps.best, laps.last);
  });

  test('backing over the line and forward again counts nothing', () {
    final laps = LapTimer(1000);
    laps.update(990, 0);
    laps.update(2, 1); // the clock starts
    expect(laps.running, isTrue);
    laps.update(995, 1); // back over the line
    expect(laps.update(3, 1), isFalse); // forward again: undone only
    // Round to just before the line and over it: that is a lap.
    var finished = false;
    for (var s = 3.0; s < 1003; s += 1) {
      if (laps.update(s % 1000, 0.1)) finished = true;
    }
    expect(finished, isTrue);
    expect(laps.laps, 1);
  });

  test('a short cut across the infield is no lap', () {
    final laps = LapTimer(1000);
    laps.update(990, 0);
    laps.update(5, 1); // started
    laps.update(100, 1);
    laps.update(980, 1); // jumped straight to the end (cut across)
    expect(laps.update(10, 1), isFalse);
    expect(laps.laps, 0);
    expect(laps.current, greaterThan(2.9)); // the clock went on
  });

  test('lap times read as m:ss.cc', () {
    expect(lapText(null), '-:--.--');
    expect(lapText(0), '0:00.00');
    expect(lapText(65.437), '1:05.43');
  });
}

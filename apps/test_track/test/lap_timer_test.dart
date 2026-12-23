import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/game/lap_timer.dart';

void main() {
  test('a lap counts after going all the way round', () {
    const length = 258.0;
    final laps = LapTimer(length);
    // Behind the line, across it (the clock starts), then round.
    var s = length - 10;
    laps.update(s, 0);
    var finished = 0;
    for (var i = 0; i < 3000; i++) {
      s = (s + 1) % length;
      if (laps.update(s, 0.05)) finished++;
    }
    expect(laps.running, isTrue);
    // 3000 m driven from 10 m before the line.
    final whole = ((3000 - 10) / length).floor();
    expect(finished, whole);
    expect(laps.laps, whole);
    expect(laps.last, closeTo(length * 0.05, 0.06));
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

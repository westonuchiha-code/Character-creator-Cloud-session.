import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pad_input/pad_input.dart';
import 'package:test_track/src/game/input.dart';
import 'package:test_track/src/sim/controls.dart';

void main() {
  test('inputs merge: the stronger of each', () {
    const a = PlayerInput(CarControls(throttle: 1, steer: -0.3));
    const b = PlayerInput(
      CarControls(brake: 0.5, steer: 0.8, handbrake: 1),
      reset: true,
    );
    for (final m in [a.merge(b), b.merge(a)]) {
      expect(m.car.throttle, 1);
      expect(m.car.brake, 0.5);
      expect(m.car.steer, 0.8);
      expect(m.car.handbrake, 1);
      expect(m.reset, isTrue);
    }
  });

  test('a controller: every control has a button', () {
    final i = padInput({
      PadButton.left,
      PadButton.west,
      PadButton.north,
    }, const PadAxes(lx: 0.7, rt: 0.4, lt: 0.2));
    expect(i.car.steer, -1); // the d-pad over the stick
    expect(i.car.throttle, 0.4);
    expect(i.car.brake, 0.2);
    expect(i.car.handbrake, 1);
    expect(i.reset, isTrue);
    expect(padInput({PadButton.south}, PadAxes.zero).car.throttle, 1);
    expect(padInput({PadButton.east}, PadAxes.zero).car.brake, 1);
    expect(padInput({}, const PadAxes(lx: 0.5)).car.steer, 0.5);
  });

  test('the keyboard, and a controller as Android sends it', () {
    final k = keyboardInput({
      LogicalKeyboardKey.keyW,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.space,
      LogicalKeyboardKey.keyR,
    }, false);
    expect(k.car.throttle, 1);
    expect(k.car.steer, 1);
    expect(k.car.handbrake, 1);
    expect(k.reset, isTrue);
    final pad = {
      LogicalKeyboardKey.gameButtonRight2,
      LogicalKeyboardKey.gameButtonX,
      LogicalKeyboardKey.gameButtonY,
    };
    final a = keyboardInput(pad, true);
    expect(a.car.throttle, 1);
    expect(a.car.handbrake, 1);
    expect(a.reset, isTrue);
    // (Elsewhere the same presses are read from the controller itself.)
    final w = keyboardInput(pad, false);
    expect(w.car.throttle, 0);
    expect(w.reset, isFalse);
  });

  test('keys swing the wheel over in a moment, a stick goes straight', () {
    final s = SteerSmoother();
    const dt = 1 / 60;
    expect(s.step(1, dt), inExclusiveRange(0, 0.2));
    var frames = 1;
    while (s.step(1, dt) < 0.99) {
      frames++;
    }
    expect(frames * dt, inInclusiveRange(0.1, 0.3));
    // Let go: back to the middle sooner than it went out.
    var back = 0;
    while (s.step(0, dt) > 0.01) {
      back++;
    }
    expect(back, lessThan(frames));
    expect(s.step(0.4, dt), closeTo(0.4, 1e-9));
  });
}

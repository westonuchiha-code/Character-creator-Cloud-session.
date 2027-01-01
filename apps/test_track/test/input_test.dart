import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pad_input/pad_input.dart';
import 'package:test_track/src/game/android_pad.dart';
import 'package:test_track/src/game/input.dart';
import 'package:test_track/src/sim/controls.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('half a stick steers half, half a trigger is half the pedal', () {
    final i = padInput({
      // (A trigger half way down is also a held button: how far it is
      // counts.)
      PadButton.r2,
      PadButton.l2,
    }, const PadAxes(lx: -0.5, rt: 0.5, lt: 0.5, rx: 0.4, ry: -0.6));
    expect(i.car.steer, closeTo(-0.5, 1e-9));
    expect(i.car.throttle, 0.5);
    expect(i.car.brake, 0.5);
    expect(i.lookX, 0.4);
    expect(i.lookY, -0.6);
    expect(i.smooth && i.pad, isTrue);
    // The curve: gentle at the middle and the end, never a step, all the
    // way at the end.
    var last = 0.0;
    for (var k = 1; k <= 100; k++) {
      final y = steerCurve(k / 100);
      expect(y, inExclusiveRange(last, last + 0.03));
      last = y;
    }
    expect(last, 1);
    expect(steerCurve(0.15), lessThan(0.12));
    expect(steerCurve(-1), -1);
  });

  test('the layout, by where the buttons sit', () {
    PlayerInput press(PadButton b) => padInput({b}, PadAxes.zero);
    expect(press(PadButton.r1).car.handbrake, 1);
    expect(press(PadButton.south).car.handbrake, 1);
    expect(press(PadButton.start).pause, isTrue);
    expect(press(PadButton.select).reset, isTrue);
    expect(press(PadButton.r3).lookBehind, isTrue);
    // A Nintendo controller's triggers are only on or off.
    expect(press(PadButton.r2).car.throttle, 1);
    expect(press(PadButton.l2).car.brake, 1);
    // Every button of every family does what the layout says or what it
    // always did; none drives by surprise.
    const gas = {PadButton.r2}, brakes = {PadButton.l2, PadButton.east};
    for (final b in PadButton.values) {
      final i = press(b);
      expect(i.pad, isTrue);
      expect(i.car.throttle > 0, gas.contains(b), reason: b.name);
      expect(i.car.brake > 0, brakes.contains(b), reason: b.name);
      expect(
        i.car.steer != 0,
        b == PadButton.left || b == PadButton.right,
        reason: b.name,
      );
    }
    expect(padInput({}, PadAxes.zero).pad, isFalse);
  });

  test('the three families as SDL reads them give the same', () {
    // SDL's gamepad buttons go by position on an Xbox, a PlayStation and
    // a Nintendo controller; a Nintendo one's triggers are all or nothing.
    Set<PadButton> held(Set<int> down, Map<int, int> axes) =>
        sdlPadPressed(button: down.contains, axis: (a) => axes[a] ?? 0);
    leftStickAsDpad = false;
    addTearDown(() => leftStickAsDpad = true);
    for (final (family, trigger, gas) in [
      ('xbox', 16384 + 1966, 0.5),
      ('playstation', 16384 + 1966, 0.5),
      ('nintendo', 32767, 1.0),
    ]) {
      final axes = {sdlAxisRightTrigger: trigger, sdlAxisLeftX: 20383};
      // (0: the bottom face button.)
      final i = padInput(held({0}, axes), sdlPadAxes((a) => axes[a] ?? 0));
      expect(i.car.handbrake, 1, reason: family);
      expect(i.car.throttle, closeTo(gas, 0.03), reason: family);
      expect(i.car.steer, closeTo(0.5, 0.02), reason: family);
    }
  });

  test('Android: the axes arrive as amounts, with a round slack', () {
    PadAxes axes(List<double> v) => AndroidPad.axesOf(v);
    expect(axes([0.1, 0.05, 0, 0, 0, 0, 0, 0]).idle, isTrue);
    final half = axes([0.545, 0, 0, 0, 0.5, 0.5, 0, 0]);
    expect(half.lx, closeTo(0.5, 0.001));
    expect(half.rt, closeTo(0.5, 0.03));
    expect(half.lt, closeTo(0.5, 0.03));
    // Worn sticks do not reach their ends.
    expect(axes([-0.97, 0, 0, 0, 0, 0, 0, 0]).lx, -1);
    expect(axes([0, 0, 0.96, -0.02, 0, 0, 0, 0]).rx, closeTo(1, 0.01));
    // Up is up.
    expect(axes([0, 0, 0, -0.8, 0, 0, 0, 0]).ry, greaterThan(0.7));
  });

  test('Android: heard while driving; a trigger that says how far beats its '
      'key', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    MockStreamHandlerEventSink? to;
    var listening = false;
    messenger.setMockStreamHandler(
      AndroidPad.channel,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          to = sink;
          listening = true;
        },
        onCancel: (_) => listening = false,
      ),
    );
    addTearDown(() => messenger.setMockStreamHandler(AndroidPad.channel, null));
    final reader = PadReader(android: true)..start();
    await pumpEventQueue();
    expect(listening, isTrue);
    final keys = {
      LogicalKeyboardKey.gameButtonRight2,
      LogicalKeyboardKey.gameButtonRight1,
    };
    PlayerInput all() => keyboardInput(
      keys,
      true,
      reader.phone.analogTriggers,
    ).merge(reader.read());
    // Nothing but its key: on or off.
    expect(all().car.throttle, 1);
    expect(all().car.handbrake, 1);
    to!.success([-0.545, 0.0, 0.0, 0.0, 0.0, 0.525, 0.0, 0.0]);
    await pumpEventQueue();
    expect(all().car.throttle, closeTo(0.5, 0.01));
    expect(all().car.steer, closeTo(-0.5, 0.01));
    expect(all().smooth, isTrue);
    // The d-pad as an axis.
    to!.success([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0]);
    await pumpEventQueue();
    expect(all().car.steer, 1);
    expect(all().car.throttle, 0);
    // In the menus the sticks are Android's again (arrow keys).
    reader.stop();
    await pumpEventQueue();
    expect(listening, isFalse);
    expect(reader.read().car.steer, 0);
  });

  test('a stick on the PC has the same slack as on Android, while driving '
      'only', () {
    final reader = PadReader()..start();
    expect(stickDeadZone, AndroidPad.stickSlack);
    expect(stickDeadZone, 0.13);
    expect(PadAxes.stick(0.5, 1), closeTo((0.5 - 0.13) / 0.87, 0.02));
    reader.stop();
    expect(stickDeadZone, defaultStickDeadZone);
  });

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
    expect(padInput({PadButton.south}, PadAxes.zero).car.handbrake, 1);
    expect(padInput({PadButton.south}, PadAxes.zero).car.throttle, 0);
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

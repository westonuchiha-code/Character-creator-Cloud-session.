/// The player's controls, all at once: the keyboard, a controller and
/// the touch controls, merged into one [CarControls] each frame.
///
/// Controller, by where its buttons sit (the same on an Xbox, a
/// PlayStation and a Nintendo one): left stick steers (or the d-pad);
/// right trigger gas; left trigger brake, held at a standstill reverse;
/// right shoulder or the bottom face button (A, cross, Nintendo's B) the
/// drift button; right stick looks round, clicked it looks behind; Start
/// pauses; Select puts the car back on the road. The left shoulder and
/// the left face button drift too, the right face button brakes and the
/// top one is another Select, as they always were here.
/// Keyboard: W / ↑ gas, S / ↓ brake and reverse, A / ← and D / → steer,
/// Space drift and handbrake, R back on the road, Esc pause.
/// On Android a controller's buttons arrive as keys and its sticks and
/// triggers through `android_pad.dart`; elsewhere it is read as it is
/// held, through pad_input's sources (SDL3, XInput, joystick devices).
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:pad_input/pad_input.dart';

import '../sim/controls.dart';
import 'android_pad.dart';

/// What the player asks for now: how to drive, where to look, to be put
/// back on the road, to pause.
class PlayerInput {
  const PlayerInput(
    this.car, {
    this.reset = false,
    this.pause = false,
    this.lookBehind = false,
    this.lookX = 0,
    this.lookY = 0,
    this.smooth = false,
    this.pad = false,
  });
  final CarControls car;
  final bool reset, pause, lookBehind;

  /// Looking round: 1 all the way right, and up.
  final double lookX, lookY;

  /// Its steering says how far (a stick, a thumb), not only which way.
  final bool smooth;

  /// A controller is being used.
  final bool pad;

  static const none = PlayerInput(CarControls.none);

  /// Both at once: the harder press of each wins.
  PlayerInput merge(PlayerInput o) {
    double harder(double a, double b) => b.abs() > a.abs() ? b : a;
    return PlayerInput(
      CarControls(
        throttle: math.max(car.throttle, o.car.throttle),
        brake: math.max(car.brake, o.car.brake),
        steer: harder(car.steer, o.car.steer),
        handbrake: math.max(car.handbrake, o.car.handbrake),
      ),
      reset: reset || o.reset,
      pause: pause || o.pause,
      lookBehind: lookBehind || o.lookBehind,
      lookX: harder(lookX, o.lookX),
      lookY: harder(lookY, o.lookY),
      smooth: o.car.steer.abs() > car.steer.abs() ? o.smooth : smooth,
      pad: pad || o.pad,
    );
  }
}

/// Reads the controllers held now. (Android's buttons come as key
/// events: [keyboardInput] reads them.)
class PadReader {
  PadReader({bool? android}) : _android = android ?? Platform.isAndroid;

  final bool _android;
  final phone = AndroidPad();
  List<PadSource> _open = const [];
  int _reads = 0;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    if (_android) phone.start();
    // The left stick as a stick (steering), not as the d-pad.
    leftStickAsDpad = false;
    // (The same slack as on Android: steering is fine work.)
    stickDeadZone = AndroidPad.stickSlack;
    _open = [
      for (final s in GamepadInput.platformSources())
        if (s.open()) s,
    ];
    _reads = 0;
  }

  void stop() {
    if (!_started) return;
    if (_android) phone.stop();
    for (final s in _open) {
      s.close();
    }
    _open = const [];
    _started = false;
    leftStickAsDpad = true;
    stickDeadZone = defaultStickDeadZone;
  }

  /// What the controllers ask for now.
  PlayerInput read() {
    if (_android) return padInput(phone.dpad, phone.axes);
    if (_open.isEmpty || !PadInput.defaultIsActive()) return PlayerInput.none;
    final held = <PadButton>{};
    // (Looking for newly plugged-in controllers is slow: about once a
    // second.)
    final rescan = _reads++ % 60 == 0;
    var axes = PadAxes.zero;
    for (final s in _open) {
      s.read(rescan, held);
      if (s is PadAxesSource) {
        final a = (s as PadAxesSource).axes();
        if (a != null && a.amount > axes.amount) axes = a;
      }
    }
    return padInput(held, axes);
  }
}

/// The steering a stick pushed [x] of the way asks for: finer near the
/// middle and near the end, half for half.
double steerCurve(double x) {
  final a = x.abs().clamp(0.0, 1.0);
  double part(double t) => 0.5 * math.pow(2 * t, 1.3);
  return x.sign * (a < 0.5 ? part(a) : 1 - part(1 - a));
}

/// What held [buttons] and [axes] ask for.
PlayerInput padInput(Set<PadButton> buttons, PadAxes axes) {
  bool any(List<PadButton> b) => b.any(buttons.contains);
  // (A trigger that says how far it is pulled is also a held button from
  // half way on: how far it is wins.)
  double pull(double amount, PadButton b) =>
      amount > 0 ? amount : (buttons.contains(b) ? 1 : 0);
  var steer = steerCurve(axes.lx);
  if (buttons.contains(PadButton.left)) steer = -1;
  if (buttons.contains(PadButton.right)) steer = 1;
  return PlayerInput(
    CarControls(
      throttle: pull(axes.rt, PadButton.r2),
      brake: math.max(
        pull(axes.lt, PadButton.l2),
        buttons.contains(PadButton.east) ? 1 : 0,
      ),
      steer: steer,
      handbrake:
          any([PadButton.r1, PadButton.south, PadButton.l1, PadButton.west])
          ? 1
          : 0,
    ),
    reset: any([PadButton.select, PadButton.north]),
    pause: buttons.contains(PadButton.start),
    lookBehind: buttons.contains(PadButton.r3),
    lookX: axes.rx,
    lookY: axes.ry,
    smooth: !any([PadButton.left, PadButton.right]),
    pad: buttons.isNotEmpty || !axes.idle,
  );
}

/// What the keys held now ask for (and, on [android], its controller's
/// buttons: elsewhere a controller is read as held buttons, not keys, and
/// Windows also sends its presses as game-button keys). With
/// [analogTriggers] the triggers' own keys are left out: how far they are
/// pulled is read apart.
PlayerInput keyboardInput([
  Set<LogicalKeyboardKey>? held,
  bool? android,
  bool analogTriggers = false,
]) {
  final keys = held ?? HardwareKeyboard.instance.logicalKeysPressed;
  bool any(List<LogicalKeyboardKey> k) => k.any(keys.contains);
  final left = any([LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft]);
  final right = any([LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight]);
  final typed = PlayerInput(
    CarControls(
      throttle: any([LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp])
          ? 1
          : 0,
      brake: any([LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown])
          ? 1
          : 0,
      steer: (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0),
      handbrake: any([LogicalKeyboardKey.space]) ? 1 : 0,
    ),
    reset: any([LogicalKeyboardKey.keyR]),
    pause: any([LogicalKeyboardKey.escape]),
  );
  if (!(android ?? Platform.isAndroid)) return typed;
  final buttons = {
    for (final k in keys)
      if (PadKeys.buttons[k] case final PadButton b)
        if (!analogTriggers || (b != PadButton.l2 && b != PadButton.r2)) b,
  };
  if (buttons.isEmpty) return typed;
  return typed.merge(padInput(buttons, PadAxes.zero));
}

/// The touch controls held now (`touch_controls.dart` draws them and
/// fills this in).
class TouchInput {
  /// -1 full left .. 1 full right, as far as the thumb has slid.
  double steer = 0;
  bool gas = false, brake = false;

  /// The drift button.
  bool handbrake = false;

  PlayerInput read() => PlayerInput(
    CarControls(
      throttle: gas ? 1 : 0,
      brake: brake ? 1 : 0,
      steer: steer,
      handbrake: handbrake ? 1 : 0,
    ),
    smooth: true,
  );
}

/// Turns keys and buttons (all or nothing) into a wheel that swings
/// over quickly instead of at once, so a tap is a small correction; a
/// stick or a thumb's own place passes straight through.
class SteerSmoother {
  double _at = 0;

  /// [smooth]: [want] comes from a stick or a thumb, which moved there
  /// itself.
  double step(double want, double dt, {bool smooth = false}) {
    final full = !smooth && (want.abs() >= 0.999 || want == 0);
    // (Back to the middle quicker than out.)
    final out = want != 0 && want.sign != -_at.sign;
    final rate = full ? (out ? 5.5 : 9.0) : 30.0;
    final d = (want - _at).clamp(-rate * dt, rate * dt);
    return _at = _at + d;
  }

  void reset() => _at = 0;
}

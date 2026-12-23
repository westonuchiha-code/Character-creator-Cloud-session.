/// The player's controls, all at once: the keyboard, a controller and
/// the touch controls, merged into one [CarControls] each frame.
///
/// Keyboard: W / ↑ throttle, S / ↓ brake (held at a standstill:
/// reverse), A / ← and D / → steer, Space handbrake, R back on the road.
/// Controller: left stick or d-pad steers, the right trigger or A (✕) is
/// the throttle, the left trigger or B (○) the brake, X (□) or a
/// shoulder button the handbrake, Y (△) back on the road.
/// On Android a controller arrives as keys (the d-pad as arrows, the
/// face buttons as game buttons); elsewhere it is read as it is held,
/// through pad_input's sources (SDL3, XInput, joystick devices).
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:pad_input/pad_input.dart';

import '../sim/controls.dart';

/// What the player asks for now: how to drive, and to be put back on
/// the road.
class PlayerInput {
  const PlayerInput(this.car, {this.reset = false});
  final CarControls car;
  final bool reset;

  static const none = PlayerInput(CarControls.none);

  /// Both at once: the harder press of each wins.
  PlayerInput merge(PlayerInput o) => PlayerInput(
    CarControls(
      throttle: math.max(car.throttle, o.car.throttle),
      brake: math.max(car.brake, o.car.brake),
      steer: o.car.steer.abs() > car.steer.abs() ? o.car.steer : car.steer,
      handbrake: math.max(car.handbrake, o.car.handbrake),
    ),
    reset: reset || o.reset,
  );
}

/// Reads the controllers held now (Windows, Linux). Android's come as
/// key events ([keyboardInput] reads them).
class PadReader {
  List<PadSource> _open = const [];
  int _reads = 0;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    // The left stick as a stick (steering), not as the d-pad.
    leftStickAsDpad = false;
    _open = [
      for (final s in GamepadInput.platformSources())
        if (s.open()) s,
    ];
  }

  void stop() {
    for (final s in _open) {
      s.close();
    }
    _open = const [];
    _started = false;
  }

  /// What the controllers ask for now.
  PlayerInput read() {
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

/// What held [buttons] and [axes] ask for.
PlayerInput padInput(Set<PadButton> buttons, PadAxes axes) {
  bool any(List<PadButton> b) => b.any(buttons.contains);
  var steer = axes.lx;
  if (buttons.contains(PadButton.left)) steer = -1;
  if (buttons.contains(PadButton.right)) steer = 1;
  return PlayerInput(
    CarControls(
      throttle: any([PadButton.south, PadButton.r2]) ? 1 : axes.rt,
      brake: any([PadButton.east, PadButton.l2]) ? 1 : axes.lt,
      steer: steer,
      handbrake: any([PadButton.west, PadButton.l1, PadButton.r1]) ? 1 : 0,
    ),
    reset: buttons.contains(PadButton.north),
  );
}

/// What the keys held now ask for (and, on [android], its controller
/// keys: elsewhere a controller is read as held buttons, not keys, and
/// Windows also sends its presses as game-button keys).
PlayerInput keyboardInput([Set<LogicalKeyboardKey>? held, bool? android]) {
  final keys = held ?? HardwareKeyboard.instance.logicalKeysPressed;
  final pad = android ?? Platform.isAndroid;
  bool any(List<LogicalKeyboardKey> k, [List<LogicalKeyboardKey>? onPad]) =>
      k.any(keys.contains) || (pad && (onPad ?? const []).any(keys.contains));
  final left = any([LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft]);
  final right = any([LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight]);
  return PlayerInput(
    CarControls(
      throttle:
          any(
            [LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp],
            [
              LogicalKeyboardKey.gameButtonA,
              LogicalKeyboardKey.gameButtonRight2,
            ],
          )
          ? 1
          : 0,
      brake:
          any(
            [LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown],
            [
              LogicalKeyboardKey.gameButtonB,
              LogicalKeyboardKey.gameButtonLeft2,
            ],
          )
          ? 1
          : 0,
      steer: (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0),
      handbrake:
          any(
            [LogicalKeyboardKey.space],
            [
              LogicalKeyboardKey.gameButtonX,
              LogicalKeyboardKey.gameButtonLeft1,
              LogicalKeyboardKey.gameButtonRight1,
            ],
          )
          ? 1
          : 0,
    ),
    reset: any([LogicalKeyboardKey.keyR], [LogicalKeyboardKey.gameButtonY]),
  );
}

/// The touch controls held now (`touch_controls.dart` draws them and
/// fills this in).
class TouchInput {
  /// -1 full left .. 1 full right, as far as the thumb has slid.
  double steer = 0;
  bool gas = false, brake = false, handbrake = false;

  PlayerInput read() => PlayerInput(
    CarControls(
      throttle: gas ? 1 : 0,
      brake: brake ? 1 : 0,
      steer: steer,
      handbrake: handbrake ? 1 : 0,
    ),
  );
}

/// Turns keys and buttons (all or nothing) into a wheel that swings
/// over quickly instead of at once, so a tap is a small correction; a
/// stick or a thumb's own place passes straight through.
class SteerSmoother {
  double _at = 0;

  double step(double want, double dt) {
    final full = want.abs() >= 0.999 || want == 0;
    // (Back to the middle quicker than out.)
    final out = want != 0 && want.sign != -_at.sign;
    final rate = full ? (out ? 5.5 : 9.0) : 30.0;
    final d = (want - _at).clamp(-rate * dt, rate * dt);
    return _at = _at + d;
  }

  void reset() => _at = 0;
}

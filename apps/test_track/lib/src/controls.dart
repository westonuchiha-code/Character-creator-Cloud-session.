/// The driver's controls, all at once: the keyboard, a controller and
/// the touch pedals and wheel buttons, merged into one [DriveInput]
/// each frame.
///
/// Keyboard: W / ↑ throttle, S / ↓ brake (held at a standstill:
/// reverse), A / ← and D / → steer.
/// Controller: left stick or d-pad steers, A (✕) or the right trigger
/// is the throttle, B / X (○ / □) or the left trigger the brake.
/// On Android a controller arrives as keys (the d-pad as arrows, the
/// face buttons as game buttons); elsewhere it is read as it is held,
/// through pad_input's sources (SDL3, XInput, joystick devices).
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pad_input/pad_input.dart';

import 'driving.dart';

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
  DriveInput read() {
    if (_open.isEmpty || !PadInput.defaultIsActive()) return DriveInput.none;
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
DriveInput padInput(Set<PadButton> buttons, PadAxes axes) {
  var steer = axes.lx;
  if (buttons.contains(PadButton.left)) steer = -1;
  if (buttons.contains(PadButton.right)) steer = 1;
  return DriveInput(
    throttle:
        buttons.contains(PadButton.south) || buttons.contains(PadButton.r2)
        ? 1
        : axes.rt,
    brake:
        buttons.contains(PadButton.east) ||
            buttons.contains(PadButton.west) ||
            buttons.contains(PadButton.l2)
        ? 1
        : axes.lt,
    steer: steer,
  );
}

/// What the keys held now ask for (and Android's controller keys).
DriveInput keyboardInput([Set<LogicalKeyboardKey>? held]) {
  final keys = held ?? HardwareKeyboard.instance.logicalKeysPressed;
  bool any(List<LogicalKeyboardKey> k) => k.any(keys.contains);
  final android = Platform.isAndroid;
  final left = any([LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft]);
  final right = any([LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight]);
  // (Elsewhere a controller is read as held buttons, not keys: Windows
  // also sends its presses as game-button keys.)
  return DriveInput(
    throttle:
        any([
          LogicalKeyboardKey.keyW,
          LogicalKeyboardKey.arrowUp,
          if (android) ...[
            LogicalKeyboardKey.gameButtonA,
            LogicalKeyboardKey.gameButtonRight2,
          ],
        ])
        ? 1
        : 0,
    brake:
        any([
          LogicalKeyboardKey.keyS,
          LogicalKeyboardKey.arrowDown,
          if (android) ...[
            LogicalKeyboardKey.gameButtonB,
            LogicalKeyboardKey.gameButtonX,
            LogicalKeyboardKey.gameButtonLeft2,
          ],
        ])
        ? 1
        : 0,
    steer: (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0),
  );
}

/// The touch controls held now: two steering buttons on the left, the
/// brake and the throttle on the right.
class TouchInput {
  bool left = false, right = false, gas = false, brake = false;

  DriveInput read() => DriveInput(
    throttle: gas ? 1 : 0,
    brake: brake ? 1 : 0,
    steer: (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0),
  );
}

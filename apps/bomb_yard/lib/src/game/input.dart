/// What the player asks for now, from the keyboard and a controller. (The
/// touch controls are in touch.dart.)
///
/// Controller: d-pad or left stick walks, the bottom button puts a bomb
/// down, Start pauses. Keyboard: arrows or W A S D, Space, Escape.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pad_input/pad_input.dart';

import 'android_pad.dart';

class Asked {
  const Asked({this.x = 0, this.z = 0, this.bomb = false, this.pause = false});

  /// Walking: to the right and to the front of the picture.
  final double x, z;
  final bool bomb, pause;

  bool get any => x != 0 || z != 0 || bomb || pause;

  Asked merge(Asked o) {
    final mine = x * x + z * z >= o.x * o.x + o.z * o.z;
    return Asked(
      x: mine ? x : o.x,
      z: mine ? z : o.z,
      bomb: bomb || o.bomb,
      pause: pause || o.pause,
    );
  }
}

Asked askedByPad(Set<PadButton> held, PadAxes a) {
  double way(PadButton plus, PadButton minus) =>
      (held.contains(plus) ? 1.0 : 0.0) - (held.contains(minus) ? 1.0 : 0.0);
  final dx = way(PadButton.right, PadButton.left);
  final dz = way(PadButton.down, PadButton.up);
  final pad = dx != 0 || dz != 0;
  return Asked(
    x: pad ? dx : a.lx,
    z: pad ? dz : -a.ly,
    bomb: held.contains(PadButton.south),
    pause: held.contains(PadButton.start),
  );
}

Asked askedByKeys(Set<LogicalKeyboardKey> keys, {required bool android}) {
  double way(
    LogicalKeyboardKey plus,
    LogicalKeyboardKey plus2,
    LogicalKeyboardKey minus,
    LogicalKeyboardKey minus2,
  ) =>
      (keys.contains(plus) || keys.contains(plus2) ? 1.0 : 0.0) -
      (keys.contains(minus) || keys.contains(minus2) ? 1.0 : 0.0);
  final typed = Asked(
    x: way(
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.keyD,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.keyA,
    ),
    z: way(
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.keyS,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.keyW,
    ),
    bomb:
        keys.contains(LogicalKeyboardKey.space) ||
        keys.contains(LogicalKeyboardKey.enter),
    pause: keys.contains(LogicalKeyboardKey.escape),
  );
  if (!android) return typed;
  final buttons = {
    for (final k in keys)
      if (PadKeys.buttons[k] case final PadButton b) b,
  };
  return buttons.isEmpty
      ? typed
      : typed.merge(askedByPad(buttons, PadAxes.zero));
}

/// Reads the controllers held now.
class PadReader {
  PadReader({bool? android}) : android = android ?? Platform.isAndroid;

  final bool android;
  final phone = AndroidPad();
  List<PadSource> _open = const [];
  int _reads = 0;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    if (android) phone.start();
    leftStickAsDpad = false;
    _open = [
      for (final s in GamepadInput.platformSources())
        if (s.open()) s,
    ];
    _reads = 0;
  }

  void stop() {
    if (!_started) return;
    if (android) phone.stop();
    for (final s in _open) {
      s.close();
    }
    _open = const [];
    _started = false;
    leftStickAsDpad = true;
  }

  Asked read() {
    if (android) return askedByPad(phone.dpad, phone.axes);
    if (_open.isEmpty || !PadInput.defaultIsActive()) return const Asked();
    final held = <PadButton>{};
    // (Looking for newly plugged-in controllers is slow: once a second.)
    final rescan = _reads++ % 60 == 0;
    var axes = PadAxes.zero;
    for (final s in _open) {
      s.read(rescan, held);
      if (s is PadAxesSource) {
        final a = (s as PadAxesSource).axes();
        if (a != null && a.amount > axes.amount) axes = a;
      }
    }
    return askedByPad(held, axes);
  }
}

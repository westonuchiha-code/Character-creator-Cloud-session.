/// What the player asks for now, from the keyboard and a controller. (The
/// touch controls are in touch.dart.)
///
/// Controller: d-pad or left stick walks (the stick all the way: runs), the
/// right stick turns the camera, the bottom button looks, talks and picks, the
/// right one goes back and runs, the top one or Start opens the menu. Keyboard: arrows or W A S D, Q and E turn the
/// camera, Space or Enter, Shift or Backspace, M or Escape.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pad_input/pad_input.dart';

import 'android_pad.dart';

class Asked {
  const Asked({
    this.x = 0,
    this.z = 0,
    this.use = false,
    this.back = false,
    this.menu = false,
    this.run = false,
    this.lookX = 0,
    this.lookY = 0,
    this.dragX = 0,
    this.dragY = 0,
  });

  /// Walking: to the right and to the front of the picture.
  final double x, z;
  final bool use, back, run, menu;

  /// Turning the camera: the stick (right, up; at most 1), and how far a
  /// finger or the mouse was dragged since the last time.
  final double lookX, lookY, dragX, dragY;

  /// How far a stick is pushed to run.
  static const runsAt = 0.92;

  bool get any =>
      x != 0 || z != 0 || use || back || menu || lookX != 0 || lookY != 0;

  Asked merge(Asked o) {
    final mine = x * x + z * z >= o.x * o.x + o.z * o.z;
    return Asked(
      x: mine ? x : o.x,
      z: mine ? z : o.z,
      use: use || o.use,
      back: back || o.back,
      run: run || o.run,
      menu: menu || o.menu,
      lookX: lookX.abs() >= o.lookX.abs() ? lookX : o.lookX,
      lookY: lookY.abs() >= o.lookY.abs() ? lookY : o.lookY,
      dragX: dragX + o.dragX,
      dragY: dragY + o.dragY,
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
    use: held.contains(PadButton.south),
    back: held.contains(PadButton.east),
    menu: held.contains(PadButton.north) || held.contains(PadButton.start),
    run: !pad && a.lx * a.lx + a.ly * a.ly > Asked.runsAt * Asked.runsAt,
    // (Gently near its middle.)
    lookX: a.rx * a.rx.abs(),
    lookY: a.ry * a.ry.abs(),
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
    use:
        keys.contains(LogicalKeyboardKey.space) ||
        keys.contains(LogicalKeyboardKey.enter),
    back:
        keys.contains(LogicalKeyboardKey.shiftLeft) ||
        keys.contains(LogicalKeyboardKey.backspace),
    menu:
        keys.contains(LogicalKeyboardKey.keyM) ||
        keys.contains(LogicalKeyboardKey.escape),
    lookX:
        (keys.contains(LogicalKeyboardKey.keyE) ? 0.7 : 0) -
        (keys.contains(LogicalKeyboardKey.keyQ) ? 0.7 : 0),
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

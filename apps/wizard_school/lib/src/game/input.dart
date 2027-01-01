/// What the player asks for now, from the keyboard and a controller. (The
/// touch controls are in touch.dart; drags come through the engine's view.)
///
/// Controller, by where its buttons sit: left stick runs (a little: walks),
/// right stick turns the camera, the bottom button jumps, the
/// right face button talks, the left shoulder or a click of the right stick puts the camera behind her,
/// Start pauses. The left face
/// button held draws in a spell and let go blows it. Kept free: right
/// shoulder lock on, top one the spider.
/// Keyboard: W A S D or up and down run, Shift walks, Space jumps, E
/// talks, F or J casts, left and right arrows or the mouse turn the camera, C puts it behind her.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:pad_input/pad_input.dart';

import 'android_pad.dart';

class Asked {
  const Asked({
    this.x = 0,
    this.y = 0,
    this.lookX = 0,
    this.lookY = 0,
    this.jump = false,
    this.behind = false,
    this.talk = false,
    this.cast = false,
    this.walk = false,
    this.pause = false,
  });

  /// Running: right and forward as the camera sees it, at most 1 long.
  final double x, y;
  final double lookX, lookY;
  final bool jump, behind, talk, cast, walk, pause;

  /// Whether anything is asked for at all.
  bool get any =>
      x != 0 ||
      y != 0 ||
      lookX != 0 ||
      lookY != 0 ||
      jump ||
      behind ||
      talk ||
      cast ||
      walk ||
      pause;

  Asked merge(Asked o) {
    final mine = x * x + y * y >= o.x * o.x + o.y * o.y;
    double harder(double a, double b) => b.abs() > a.abs() ? b : a;
    return Asked(
      x: mine ? x : o.x,
      y: mine ? y : o.y,
      lookX: harder(lookX, o.lookX),
      lookY: harder(lookY, o.lookY),
      jump: jump || o.jump,
      behind: behind || o.behind,
      talk: talk || o.talk,
      cast: cast || o.cast,
      walk: walk || o.walk,
      pause: pause || o.pause,
    );
  }
}

Asked askedByPad(Set<PadButton> held, PadAxes a) {
  double way(PadButton plus, PadButton minus) =>
      (held.contains(plus) ? 1.0 : 0.0) - (held.contains(minus) ? 1.0 : 0.0);
  var x = a.lx, y = a.ly;
  final dx = way(PadButton.right, PadButton.left);
  final dy = way(PadButton.up, PadButton.down);
  if (dx != 0 || dy != 0) {
    x = dx;
    y = dy;
  }
  final l = math.sqrt(x * x + y * y);
  if (l > 1) {
    x /= l;
    y /= l;
  }
  // (Finer near the middle.)
  double look(double v) => v * v.abs();
  return Asked(
    x: x,
    y: y,
    lookX: look(a.rx),
    lookY: look(a.ry),
    jump: held.contains(PadButton.south),
    talk: held.contains(PadButton.east),
    cast: held.contains(PadButton.west),
    behind: held.contains(PadButton.l1) || held.contains(PadButton.r3),
    pause: held.contains(PadButton.start),
  );
}

Asked askedByKeys(Set<LogicalKeyboardKey> keys, {required bool android}) {
  bool any(List<LogicalKeyboardKey> k) => k.any(keys.contains);
  final typed = Asked(
    jump: keys.contains(LogicalKeyboardKey.space),
    behind: keys.contains(LogicalKeyboardKey.keyC),
    talk: any([LogicalKeyboardKey.keyE, LogicalKeyboardKey.enter]),
    cast: any([LogicalKeyboardKey.keyF, LogicalKeyboardKey.keyJ]),
    walk: any([LogicalKeyboardKey.shiftLeft, LogicalKeyboardKey.shiftRight]),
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

/// How far a controller's sticks and triggers are pushed on Android,
/// where Flutter only passes on its buttons (as keys). `MainActivity.kt`
/// sends the axes while this listens, and only then keeps the sticks
/// from also arriving as arrow keys: in the menus those move the focus.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:pad_input/pad_input.dart';

class AndroidPad {
  static const channel = EventChannel('creature_collector/pad');

  /// The slack round the middle of a stick and at the top of a trigger,
  /// and how far out a stick counts as all the way (worn ones do not
  /// reach their corners).
  static const stickSlack = 0.13, stickFull = 0.96, triggerSlack = 0.05;

  StreamSubscription<Object?>? _heard;

  PadAxes axes = PadAxes.zero;

  /// The d-pad, on controllers that send it as an axis.
  Set<PadButton> dpad = const {};

  /// Its triggers say how far they are pulled: their all-or-nothing keys
  /// are then not read.
  bool analogTriggers = false;

  void start() {
    _heard ??= channel.receiveBroadcastStream().listen(
      _take,
      onError: (Object _) {},
    );
  }

  void stop() {
    _heard?.cancel();
    _heard = null;
    axes = PadAxes.zero;
    dpad = const {};
  }

  void _take(Object? event) {
    if (event is! List || event.length < 8) return;
    final v = [for (final e in event) (e as num).toDouble()];
    axes = axesOf(v);
    if (v[4] > 0 || v[5] > 0) analogTriggers = true;
    dpad = {
      if (v[6] < -0.5) PadButton.left,
      if (v[6] > 0.5) PadButton.right,
      if (v[7] < -0.5) PadButton.up,
      if (v[7] > 0.5) PadButton.down,
    };
  }

  /// The raw axes (left stick x y, right stick x y, left and right
  /// trigger, d-pad x y; Android's y grows downward) with their slack
  /// taken out.
  static PadAxes axesOf(List<double> v) {
    // (The slack is a round one: a stick pushed straight up steers
    // nothing, one pushed a little aside steers a little.)
    (double, double) stick(double x, double y) {
      final far = math.sqrt(x * x + y * y);
      if (far <= stickSlack) return (0, 0);
      final k =
          ((far - stickSlack) / (stickFull - stickSlack)).clamp(0.0, 1.0) / far;
      return ((x * k).clamp(-1.0, 1.0), (-y * k).clamp(-1.0, 1.0));
    }

    final (lx, ly) = stick(v[0], v[1]);
    final (rx, ry) = stick(v[2], v[3]);
    return PadAxes(
      lx: lx,
      ly: ly,
      rx: rx,
      ry: ry,
      lt: PadAxes.trigger(v[4], 1, triggerSlack),
      rt: PadAxes.trigger(v[5], 1, triggerSlack),
    );
  }
}

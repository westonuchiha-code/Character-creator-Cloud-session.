/// The game going on: what the player presses made into wishes, the world
/// moved on and its picture with it. The page and the film both run this.
library;

import 'dart:math' as math;

import '../scene/world_view.dart';
import '../world/boxes.dart';
import '../world/world.dart';
import 'input.dart';

class Session {
  Session(this.view);
  final WorldView view;
  World get world => view.world;

  double time = 0;
  Asked _was = const Asked(use: true, back: true);

  /// For how long up or down has been held (a clock is set by holding it).
  double _heldFor = 0;

  void advance(double dt, Asked a) {
    dt = math.min(dt, 0.1);
    time += dt;
    final down = a.z > 0.5, up = a.z < -0.5;
    final first = (down && _was.z <= 0.5) || (up && _was.z >= -0.5);
    var again = false;
    if ((up || down) && !first) {
      final before = _heldFor;
      _heldFor += dt;
      // After a moment, over and over.
      again =
          world.box is SettingClock &&
          _heldFor > 0.4 &&
          (before / 0.07).floor() != (_heldFor / 0.07).floor();
    } else {
      _heldFor = 0;
    }
    world.advance(
      dt,
      Wish(
        x: a.x,
        z: a.z,
        run: a.back,
        use: a.use && !_was.use,
        back: a.back && !_was.back,
        up: up && (first || again),
        down: down && (first || again),
      ),
    );
    _was = a;
    view.advance(dt);
  }
}

/// The game going on: what the player presses made into wishes, the world
/// moved on and its picture with it. The page and the film both run this.
library;

import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:engine3d/engine3d.dart' show Camera, Scene;

import '../scene/battle_camera.dart' show Part;
import '../scene/world_view.dart';
import '../world/boxes.dart';
import '../world/world.dart';
import 'battle_play.dart';
import 'input.dart';

class Session {
  Session(this.view);
  final WorldView view;
  World get world => view.world;

  /// The fight going on (null: none).
  BattlePlay? battle;

  Scene get scene => battle?.view.scene ?? view.scene;
  Camera get camera => battle?.view.camera ?? view.camera;

  double get black => battle?.black ?? world.black;

  /// The picture's shape, wide over high.
  void shape(Size size, List<Part> Function() boxes) {
    view.aspect = size.width / size.height;
    battle?.view.frame(view.aspect, boxes());
  }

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
          (world.box is SettingClock || world.box is Spelling) &&
          _heldFor > 0.4 &&
          (before / 0.07).floor() != (_heldFor / 0.07).floor();
    } else {
      _heldFor = 0;
    }
    final right = a.x > 0.5 && _was.x <= 0.5,
        left = a.x < -0.5 && _was.x >= -0.5;
    final wish = Wish(
      x: a.x,
      z: a.z,
      run: a.back,
      use: a.use && !_was.use,
      back: a.back && !_was.back,
      up: up && (first || again),
      down: down && (first || again),
      left: left,
      right: right,
    );
    _was = a;
    if (battle case final b?) {
      b.advance(dt, wish, sideways: right ? 1 : (left ? -1 : 0));
      return;
    }
    world.advance(dt, wish);
    view.advance(dt);
  }
}

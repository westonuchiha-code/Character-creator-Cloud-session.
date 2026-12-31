/// The game going on: what the player presses made into wishes, the world
/// moved on and its picture with it. The page and the film both run this.
library;

import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:engine3d/engine3d.dart' show Camera, Scene;

import '../battle/battle.dart';
import '../scene/battle_camera.dart' show Part;
import '../scene/battle_view.dart';
import '../scene/world_view.dart';
import '../world/boxes.dart';
import '../world/story.dart';
import '../world/world.dart';
import 'battle_play.dart';
import 'input.dart';

class Session {
  Session(this.view, [this.arena]);
  final WorldView view;

  /// Where the fights are shown.
  final BattleView? arena;
  World get world => view.world;

  /// The fight going on (null: none).
  BattlePlay? battle;

  Scene get scene => battle?.view.scene ?? view.scene;
  Camera get camera => battle?.view.camera ?? view.camera;

  double get black =>
      battle == null ? world.black : math.max(battle!.black, _gone);

  /// How dark it is again after the fight.
  double _gone = 0;

  /// The picture's shape, wide over high.
  void shape(Size size, List<Part> Function() boxes) {
    view.aspect = size.width / size.height;
    _boxes = boxes;
    battle?.view.frame(view.aspect, boxes());
  }

  List<Part> Function() _boxes = () => const [];

  void _fight(Meeting f) {
    final a = arena!
      ..at(f.wild ? view.ground() : null)
      ..frame(view.aspect, _boxes());
    _gone = 0;
    battle = BattlePlay(
      a,
      Battle(f.mine, f.theirs, wild: f.wild, team: world.team.mine, seed: seed),
      team: world.team,
      opening: [
        for (final l in f.wild ? wildComes : rivalSendsOut)
          world.named(l).replaceAll('{wild}', f.theirs.name),
        world.named(youSendOut).replaceAll('{out}', f.mine.name),
      ],
      closing: (b) => [
        if (!f.wild)
          for (final l in b.won == Side.mine ? youWon : youLost) world.named(l),
        if (f.wild && b.won == Side.theirs)
          for (final l in allDown) world.named(l),
      ],
    );
  }

  /// The same luck in every fight (null: new luck each time).
  int? seed;
  double time = 0;
  Asked _was = const Asked(use: true, back: true);

  /// For how long up or down has been held (a clock is set by holding it).
  double _heldFor = 0;

  /// What is said or asked now, in a fight or out of it (null: nothing).
  Box? get asked => battle == null ? world.box : battle!.box;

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
          (asked is SettingClock || asked is Spelling) &&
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
      if (world.fight != null && b.done && (_gone += dt / 0.5) >= 1) {
        world.fought(b.battle);
        battle = null;
      }
      return;
    }
    world.advance(dt, wish);
    if (world.fight case final f?) _fight(f);
    view.advance(dt);
  }
}

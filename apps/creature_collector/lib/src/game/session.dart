/// The game going on: what the player presses made into wishes, the world
/// moved on and its picture with it. The page and the film both run this.
library;

import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:engine3d/engine3d.dart' show Camera, Scene;

import '../battle/battle.dart';
import '../battle/team.dart' show dollars;
import '../scene/battle_camera.dart' show Part;
import '../scene/battle_view.dart';
import '../scene/walk_camera.dart' show wrap;
import '../scene/world_view.dart';
import '../world/boxes.dart';
import '../world/words.dart';
import '../world/world.dart';
import 'battle_play.dart';
import 'fight_opening_view.dart';
import 'input.dart';

class Session {
  Session(this.view, [this.arena]);
  final WorldView view;

  /// Where the fights are shown.
  final BattleView? arena;
  World get world => view.world;

  /// The fight going on (null: none).
  BattlePlay? battle;

  /// How the screen goes into a fight (null: it only comes up out of the
  /// dark).
  FightOpeningView? opening;

  Scene get scene =>
      battle?.view.scene ?? (_open == null ? view.scene : arena!.scene);
  Camera get camera =>
      battle?.view.camera ?? (_open == null ? view.camera : arena!.camera);

  /// The page with a monster on it that is open (null: none).
  Paged? _open;

  /// How the hour colors the picture: not what is on a screen of its own.
  (double, double, double) get tint =>
      _open != null || (battle?.view.alone ?? false) ? (1, 1, 1) : _opened;

  /// The hour's color, and what a fight's opening does to the picture.
  (double, double, double) get _opened {
    final t = view.tint, o = opening;
    if (o == null || !o.playing) return t;
    final m = o.multiply;
    return (t.$1 * m.$1, t.$2 * m.$2, t.$3 * m.$3);
  }

  double get black => battle == null
      ? world.black
      : (opening?.playing ?? false)
      ? _gone
      : math.max(battle!.black, _gone);

  /// How dark it is again after the fight.
  double _gone = 0;

  /// The picture's shape, wide over high.
  /// ([pages]: what the boxes of the journal cover.)
  void shape(
    Size size,
    List<Part> Function() boxes, [
    List<Part> Function(Paged)? pages,
  ]) {
    view.aspect = size.width / size.height;
    _boxes = boxes;
    battle?.view.frame(view.aspect, boxes());
    _pages = pages ?? _pages;
    if (_open case final p?) arena!.frame(view.aspect, _pages(p));
  }

  List<Part> Function(Paged) _pages = (_) => const [];

  /// Another page, or none.
  void _turnTo(Paged? page) {
    final a = arena;
    if (identical(page, _open) || a == null) return;
    if (page != null &&
        !a.wants({(Side.mine, page.kind)}, also: battle != null))
      return;
    if (_open != null) a.endPortrait();
    if (page != null) {
      a
        ..frame(view.aspect, _pages(page))
        ..portrait(page.kind);
    }
    _open = page;
  }

  List<Part> Function() _boxes = () => const [];

  void _fight(Meeting f) {
    // (It is dark until all who may come out have been read.)
    final all = {
      for (final m in world.team.mine) ...[
        (Side.mine, m.kindId),
        if (m.kind.becomes case (final at, final to) when m.level >= at - 3)
          (Side.mine, to),
      ],
      (Side.mine, f.mine.kindId),
      for (final m in [f.theirs, ...f.others]) (Side.theirs, m.kindId),
    };
    if (!arena!.wants(all)) return;
    // (The walking picture is covered first.)
    if (opening case final o?) {
      final which = fightOpeningCase(
        wild: f.wild,
        warden: f.warden != null,
        night: world.isNight,
      );
      if (!o.covered(which)) return;
    }
    final a = arena!
      ..at(f.wild || f.warden != null ? view.ground() : null)
      ..frame(view.aspect, _boxes());
    _gone = 0;
    battle = BattlePlay(
      a,
      Battle(
        f.mine,
        f.theirs,
        wild: f.wild,
        keen: f.warden != null,
        team: world.team.mine,
        against: f.warden?.name ?? '',
        others: f.others,
        seed: seed,
      ),
      team: world.team,
      night: world.isNight,
      opening: [
        if (f.warden case final p?) ...[
          '${p.name} wants to fight!',
          '${p.name} sends out ${f.theirs.name}!',
        ] else
          for (final l in f.wild ? wildComes : rivalSendsOut)
            world.named(l).replaceAll('{wild}', f.theirs.name),
        world.named(youSendOut).replaceAll('{out}', f.mine.name),
      ],
      closing: (b) => [
        if (f.warden case final p?) ...[
          if (b.won == Side.mine) ...[
            '${world.story.you} beat ${p.name}!',
            '${p.name}: ${p.beatenSays}',
            '${world.story.you} got ${dollars(world.prizeOf(p))} for winning!',
          ],
        ] else if (!f.wild)
          for (final l in b.won == Side.mine ? youWon : youLost) world.named(l),
        if ((f.wild || f.warden != null) && b.won == Side.theirs)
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

  /// Which way up is: as the camera looks. After a door, for as long as the
  /// stick is held, the way you were going, until the camera is round behind
  /// you: a held stick never turns you about.
  double get heading => _kept ?? view.walking.yaw;
  double? _kept;
  double _pushed = 0;

  void _keeps(Asked a) {
    final kept = _kept;
    if (kept == null) return;
    final yaw = view.walking.yaw;
    // (Round behind you, not only passing the way the stick is held: that may
    // be to a side, as the room was seen.)
    final round =
        wrap(kept - yaw).abs() < 0.03 &&
        wrap(world.you.facing + math.pi - yaw).abs() < 0.1;
    if (a.x * a.x + a.z * a.z < 0.04 ||
        wrap(math.atan2(a.x, a.z) - _pushed).abs() > 0.5 ||
        round) {
      _kept = null;
    }
  }

  void advance(double dt, Asked a) {
    dt = math.min(dt, 0.1);
    time += dt;
    opening?.advance(dt, hurried: a.use && !_was.use);
    final down = a.z > 0.5, up = a.z < -0.5;
    final first = (down && _was.z <= 0.5) || (up && _was.z >= -0.5);
    var again = false;
    if ((up || down) && !first) {
      final before = _heldFor;
      _heldFor += dt;
      // After a moment, over and over.
      again =
          (asked is SettingClock || asked is Spelling || asked is Counting) &&
          _heldFor > 0.4 &&
          (before / 0.07).floor() != (_heldFor / 0.07).floor();
    } else {
      _heldFor = 0;
    }
    final right = a.x > 0.5 && _was.x <= 0.5,
        left = a.x < -0.5 && _was.x >= -0.5;
    // (Pushed as the camera sees it; the lists and letters know no camera.)
    final walks = battle == null && asked == null;
    _keeps(a);
    final turned = walks ? heading : 0.0;
    final c = math.cos(turned), s = math.sin(turned);
    final wish = Wish(
      x: a.x * c + a.z * s,
      z: a.z * c - a.x * s,
      run: a.back || a.run,
      use: a.use && !_was.use,
      back: a.back && !_was.back,
      menu: a.menu && !_was.menu,
      up: up && (first || again),
      down: down && (first || again),
      left: left,
      right: right,
    );
    _was = a;
    if (battle case final b?) {
      world.played += dt;
      b.advance(dt, wish, sideways: right ? 1 : (left ? -1 : 0));
      if (world.fight != null && b.done && (_gone += dt / 0.5) >= 1) {
        world.fought(b.battle);
        battle = null;
      }
      return;
    }
    final was = world.you;
    world.advance(dt, wish);
    arena?.moments?.watch(world, dt, hurry: wish.use);
    if (world.fight case final f?) _fight(f);
    _turnTo(switch (world.box) {
      final Paged p => p,
      _ => null,
    });
    if (_open != null) arena!.advancePortrait(dt);
    view
      ..looks(a.lookX, a.lookY, a.dragX, a.dragY)
      ..comeRound = _kept != null
      ..advance(dt);
    if (!identical(was, world.you) && a.x * a.x + a.z * a.z > 0.04) {
      _pushed = math.atan2(a.x, a.z);
      // (Up is a stick pushed to -z, and the camera looks along -z.)
      _kept = wrap(world.you.facing - _pushed);
    }
  }
}

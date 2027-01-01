// Films the stand-in player: raw pictures for ffmpeg, and a PNG at each
// second named in STILL. --dart-define=SCENE=bedroom FROM=0 FOR=20
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/game/touch.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/people.dart' show Follower;
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_test/flutter_test.dart';

import 'package:creature_collector/src/world/boxes.dart' show Wish;
import 'package:creature_collector/src/world/saved.dart';

import '../test/support/files.dart';
import '../test/support/player.dart';
import '../test/support/stand_in.dart';

final scenes = <String, List<Do> Function()>{
  'battle': () => [Rest(1000)],
  // Getting up: the clock, then down the stairs.
  'bedroom': () => [
    Rest(1),
    Go(-0.4, -2.3),
    Go(0.7, -2.5),
    LookAt('clock'),
    Read(),
    SetTo(8, 5),
    Pick('Yes'),
    Read(),
    Go(-0.6, -1.5),
    Go(-0.9, 1),
    Go(2.2, 1),
    LookAt('tv'),
    Read(),
    Go(-1.5, 1),
    Go(-1.6, 2.4),
    Go(-0.7, 2.5),
    Rest(1.5),
  ],
  // Down the stairs, the phone, Mom.
  'phone': () => [
    Go(-1.5, 1),
    Go(-1.6, 2.4),
    Go(-0.7, 2.5),
    Rest(1.2),
    Go(0.2, -3),
    Go(0.6, -2.8),
    LookAt('phone'),
    Read(),
    Rest(4),
  ],
  // Your bag: a medicine for one of yours, one that does nothing, and some
  // thrown away.
  'bag': () => [
    Go(-15, 13.7),
    OpenMenu(),
    Rest(1),
    Pick('Bag'),
    Rest(0.8),
    Pick('Better Potion'),
    Rest(0.6),
    Pick('Use'),
    Rest(0.8),
    Pick('Soot L9'),
    Read(),
    Rest(0.6),
    Pick('Antidote'),
    Pick('Use'),
    Rest(0.6),
    Pick('Water Crab L7'),
    Read(),
    Rest(0.6),
    Pick('Ball'),
    Pick('Toss'),
    HowMany(3),
    Rest(0.6),
    Pick('Yes'),
    Read(),
    Rest(1),
    Pick('Close'),
    Rest(1),
  ],
  // Your team: one looked at, the giant put first, a move's uses given back.
  'team': () => [
    Go(-15, 13.7),
    OpenMenu(),
    Rest(1),
    Pick('Team'),
    Rest(1.2),
    Pick('Soot L9'),
    Rest(1),
    Pick('Look'),
    Rest(2.5),
    Then((w) => w.advance(0.01, const Wish(use: true))),
    Rest(2.5),
    Then((w) => w.advance(0.01, const Wish(use: true))),
    Rest(0.5),
    Pick('Fire Cat L5'),
    Pick('Swap'),
    Rest(1),
    Pick('Thorny Giant L20'),
    Rest(1),
    Pick('Close'),
    Rest(1),
    Go(-8, 13.5),
    OpenMenu(),
    Pick('Bag'),
    Pick('Strong Move Drops'),
    Pick('Use'),
    Pick('Soot L9'),
    Rest(1.2),
    Pick('Reek'),
    Read(),
    Rest(0.5),
  ],
  // The journal: some had, one only seen, one not even that.
  'journal': () => [
    Go(-15, 13.7),
    OpenMenu(),
    Rest(1),
    Pick('Journal'),
    Rest(1),
    for (final k in const [
      '1  Fire Cat',
      '2  Burning Panther',
      '3  Water Crab',
      '4  Giant Armored Crab',
      '5  Poison Mushroom',
      '6  Thorny Giant',
    ]) ...[
      Pick(k),
      Rest(2.2),
      Then((w) => w.advance(0.01, const Wish(use: true))),
    ],
    Rest(0.5),
    Pick('Close'),
    Rest(1),
  ],
  // Saved from your menu; closed; opened again, and on.
  'save': () => [
    Go(-12, 13.4),
    OpenMenu(),
    Rest(1),
    Pick('Save'),
    Rest(0.8),
    Pick('Yes'),
    Read(),
    Rest(0.5),
    Then((w) => w.open(Saved.of(w.toKeep(), w.places.keys))),
    Rest(1.5),
    Pick('Continue'),
    Rest(1),
    Go(-4, 14),
    Rest(1),
  ],
  // The names, before you wake.
  'names': () => [
    Rest(1.2),
    Read(),
    Pick('My own'),
    Spell('Nico'),
    Read(),
    Rest(0.8),
    Pick('Dex'),
    Read(),
    Rest(4),
  ],
  // With no partner yet, up the track out of town.
  'edge': () => [Go(-2, -10), Go(-1, -20, run: true), Read(), Rest(1)],
  // On the way out your rival's fight, and the end.
  for (final k in partners)
    'rival-$k': () => [Go(0, 1.6), Go(0, 3), Read(), Rest(1000)],
  // Into the tall grass until something comes out.
  'wild': () => [
    for (var i = 0; i < 8; i++) ...[Go(-6, -24), Go(-10, -30)],
  ],
  // The same, yours hurt and poisoned from before.
  'wildHurt': () => [
    for (var i = 0; i < 8; i++) ...[Go(-6, -24), Go(-10, -30)],
  ],
  // Out of the lab, through its gate and the town, with one behind you.
  'wildTown': () => [
    Go(28, 0),
    Go(22.3, 8.2, run: true),
    Go(13, 13.4, run: true),
    Go(2, 14.6),
    Rest(1),
    Go(12, 13.4),
    Rest(1),
  ],
  // Along the lane to its west end.
  'wildLane': () => [
    Go(-44, 16.5, run: true),
    Go(-55, 16.5, run: true),
    Go(-59.7, 16.5, run: true),
    Rest(1.5),
  ],
  // A STAND-IN Warden sees you go by (none is in the game): the fight, on
  // your way again, and a word afterward.
  'warden': () => [
    Go(0.5, -12),
    Read(),
    Go(0.5, -17),
    Go(0.5, -13),
    Rest(0.5),
    TalkTo('standIn'),
    Read(),
    Rest(1),
  ],
  // Up the track to the very end of what there is.
  'wildRoad': () => [
    Go(-2, -26, run: true),
    Go(-3, -46, run: true),
    Go(-3, -69.7, run: true),
    Rest(1.5),
  ],
  // Picking a partner, and out with it.
  for (final (i, k) in partners.indexed)
    'partner-$k': () => [
      Go(1, 1.6),
      Go(1, -1.9),
      TalkTo('professor'),
      Read(),
      Go(1, 1.4),
      Go((i - 1) * 2.0, 1.2),
      LookAt('partner_${i + 1}'),
      Read(),
      Rest(0.6),
      Pick('Yes'),
      Read(),
      Pick('No'),
      Read(),
      Go(-3, 1.6),
      Go(3, 2),
      Go(0, 1.8),
      Go(0, 4),
      Rest(1),
      Go(28, -3),
      Go(22.3, 8.2, run: true),
      Go(16, 13.2, run: true),
      Go(6, 14.4),
      Rest(3),
    ],
  // Out of the house and through the town to the lab.
  'town': () => [
    Go(-0.5, 3.6),
    Rest(1),
    Go(-23, 18.9),
    Go(-23, 14.5),
    Go(-12, 13, run: true),
    Go(0, 14.6, run: true),
    Go(13, 13.4, run: true),
    Go(18.3, 13.2),
    Go(22.3, 8.2),
    Go(27, 2.2),
    Go(28, -5),
    Go(28, -8),
    Rest(1),
  ],
  // Out of both doors, stopping there, and round the houses.
  'doors': () => [
    Go(-0.5, 3.6),
    Rest(2),
    Go(-23, 15, run: true),
    Go(-12, 14, run: true),
    Go(-12, 24, run: true),
    Go(-16, 28, run: true),
    Go(-16, 14, run: true),
    Go(-3.3, 14, run: true),
    Go(-8, 9, run: true),
    Go(6, 13.4, run: true),
    Go(18.3, 13.2, run: true),
    Go(22.3, 8.2, run: true),
    Go(27, 2.2, run: true),
    Go(28, -5),
    Go(28, -8),
    Rest(0.6),
    Go(0, 1),
    Go(-2.5, 0.5),
    Go(0, 1.5),
    Go(0, 4),
    Rest(2),
    Go(28, 0),
  ],
  // Round the downstairs.
  'downstairs': () => [
    Go(-1.5, 1),
    Go(-1.6, 2.4),
    Go(-0.7, 2.5),
    Rest(1),
    Go(0.2, -3),
    Go(3.4, -1.9),
    LookAt('fridge'),
    Read(),
    Go(0, -1.7),
    Go(-4.4, -1.6),
    Go(-4.5, -0.3),
    LookAt('tv'),
    Read(),
    Go(-4.4, -1.6),
    Go(-0.8, -1.6),
    Go(-0.5, 2),
    Go(-0.5, 3.2),
    Read(),
    Rest(0.5),
  ],
};

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/film');
  const scene = String.fromEnvironment('SCENE', defaultValue: 'bedroom');
  const from = int.fromEnvironment('FROM');
  const length = int.fromEnvironment('FOR', defaultValue: 20);
  const stills = String.fromEnvironment('STILL');
  const w = int.fromEnvironment('W', defaultValue: 744);
  const h = int.fromEnvironment('H', defaultValue: 648);
  const ratio = int.fromEnvironment('RATIO100', defaultValue: 165) / 100;
  const withTouch = bool.fromEnvironment('TOUCH');
  const hour = int.fromEnvironment('HOUR', defaultValue: 9);
  const seed = int.fromEnvironment('SEED', defaultValue: 3);
  const picks = String.fromEnvironment('PICKS', defaultValue: '0');
  const level = int.fromEnvironment('LEVEL');
  const says = String.fromEnvironment('SAYS');
  const fps = 20;

  test('film', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final view = await WorldView.load(exported);
    view.world.clock.set(hour, 0);
    final s = Session(
      view,
      scene.startsWith('rival') ||
              scene.startsWith('wild') ||
              scene == 'warden' ||
              scene == 'journal' ||
              scene == 'team'
          ? await BattleView.load(exported, partners)
          : null,
    );
    final player = Player(
      view.world,
      (scenes[scene] ?? scenes[scene.split('-').first]!)(),
    );
    final fighter = Fighter([
      for (final p in picks.split(',')) int.parse(p),
    ], says: says.split(','));
    final hud = await Hud.load(exported);
    const size = ui.Size(w / ratio, h / ratio);
    final touch = withTouch ? await TouchControls.load(exported) : null;
    touch?.lay(size, ratio);
    final band = withTouch ? TouchControls.bandOf(size) : 0.0;
    final tall = size.height - band;
    if (scene.startsWith('battle')) {
      final kinds = scene.split('-').sublist(1);
      final fight = await BattleView.load(exported, kinds);
      s.battle = BattlePlay(
        fight,
        Battle(
          Monster(kinds[0], level > 0 ? level : 5),
          Monster(kinds[1], 5),
          seed: seed,
        ),
        opening: ['Your rival sends out ${Monster(kinds[1], 5).name}!'],
      );
    }
    if (scene != 'bedroom') view.world.story.clockSet = true;
    if (scene == 'names') view.world.begin();
    if (const ['save', 'bag', 'journal', 'team'].contains(scene)) {
      view.world
        ..story.you = 'Nico'
        ..story.momCalled = true
        ..goTo('lab_inside', 'start_0')
        ..picked('fireCat')
        ..story.won = true
        ..keeps = ((_) async => true)
        ..goTo('town', 'home_door_out')
        ..you.x = -19
        ..you.z = 14
        ..follower!.through(view.world.you)
        ..played = 2540;
      if (scene == 'team') {
        view.world.team
          ..mine.add(Monster('thornyGiant', 20))
          ..mine.add(
            Monster('poisonMushroom', 9)
              ..called = 'Soot'
              ..hp = 17
              ..status = Status.poisoned
              ..left[0] = 2,
          )
          ..put('potion')
          ..put('strongMoveDrops');
      }
      if (scene == 'journal') {
        view.world
          ..story.journal = true
          ..journal.got('burningPanther')
          ..journal.got('waterCrab')
          ..journal.got('thornyGiant')
          ..journal.got('giantCrab')
          ..journal.saw('poisonMushroom');
      }
      if (scene == 'bag') {
        view.world.team
          ..mine.add(Monster('waterCrab', 7)..status = Status.poisoned)
          ..mine.add(
            Monster('poisonMushroom', 9)
              ..called = 'Soot'
              ..hp = 4,
          )
          ..put('potion', 2)
          ..put('ball', 8)
          ..put('betterPotion')
          ..put('antidote', 3)
          ..put('sleepCure')
          ..put('reviver')
          ..put('fullCure');
      }
    }
    if (scene == 'edge') {
      view.world
        ..story.you = 'Nico'
        ..story.rival = 'Dex'
        ..story.momCalled = true
        ..goTo('town', 'lab_door_out')
        ..you.x = -1
        ..you.z = -5;
    }
    if (scene.startsWith('partner-')) {
      view.world
        ..story.you = 'Nico'
        ..story.rival = 'Dex'
        ..story.momCalled = true
        ..goTo('lab_inside', 'start_0');
    }
    if (scene.startsWith('rival-')) {
      final mine = scene.split('-').last;
      view.world
        ..story.you = 'Nico'
        ..story.rival = 'Dex'
        ..story.momCalled = true
        ..goTo('lab_inside', 'start_0')
        ..you.z = 0.6
        ..picked(mine);
    }
    if (scene.startsWith('wild')) {
      s.seed = seed;
      view.world
        ..story.you = 'Nico'
        ..story.momCalled = true
        ..goTo('lab_inside', 'start_0')
        ..picked(scene.split('-').elementAtOrNull(1) ?? 'waterCrab')
        ..story.won = true
        ..luck = math.Random(seed)
        ..team.put('ball', 5)
        ..team.put('potion', 2)
        ..goTo('town', 'lab_door_out')
        ..you.x = scene.startsWith('wildTown')
            ? 28
            : (scene.startsWith('wildLane') ? -34 : -1)
        ..you.z = scene.startsWith('wildTown')
            ? -6
            : (scene.startsWith('wildLane') ? 16.5 : -16);
      // (With another behind you: wild-fireCat-burningPanther.)
      if (scene.split('-').elementAtOrNull(2) case final k?) {
        final you = view.world.you;
        view.world
          ..team.mine[0] = Monster(k, 16)
          ..follower = Follower(k, you.x, you.y, you.z, you.facing);
      }
      view.world.follower!.through(view.world.you);
      // (A little short of [level].)
      if (level > 0) {
        final t = view.world.team, kind = t.mine.first.kindId;
        t.mine[0] = Monster(kind, level - 1)
          ..learnt = Monster.learntAt(level) - 1;
      }
    }
    if (scene.startsWith('wildHurt')) {
      view.world.team
        ..mine.first.hp = 6
        ..mine.first.status = Status.poisoned
        ..mine.add(Monster('fireCat', 6)..hp = 0)
        ..put('antidote');
    }
    if (scene == 'warden') {
      s.seed = seed;
      view.world
        ..story.you = 'Nico'
        ..story.momCalled = true
        ..goTo('lab_inside', 'start_0')
        ..picked('waterCrab')
        ..story.won = true
        ..team.mine[0] = Monster('waterCrab', 6)
        ..team.mine.add(Monster('poisonMushroom', 5))
        ..people.add(standIn())
        ..goTo('town', 'lab_door_out')
        ..you.x = 0.5
        ..you.z = -6
        ..follower!.through(view.world.you);
    }
    if (scene == 'town' || scene == 'doors') {
      view.world
        ..story.momCalled = true
        ..goTo('home_downstairs', 'start_1');
    }
    final seen = ui.Size(size.width, tall);
    s.shape(
      seen,
      () => Hud.battleBoxes(hud, seen, ratio),
      (p) => Hud.pageBoxes(hud, seen, ratio, p),
    );
    Directory(out).createSync(recursive: true);
    final raw = File('$out/film.rgba').openSync(mode: FileMode.write);
    final wanted = {
      for (final t in stills.split(','))
        if (t.isNotEmpty) (double.parse(t) * fps).round(),
    };
    var most = 0;
    for (var f = 0; f < (from + length) * fps; f++) {
      if (player.done || (scene.startsWith('battle') && s.battle!.done)) {
        // ignore: avoid_print
        print(
          'done, $most triangles at most, at ${(f / fps).toStringAsFixed(1)} s',
        );
        break;
      }
      for (var k = 0; k < 3; k++) {
        if (s.battle case final b?) {
          s.advance(1 / 60, fighter.play(b, 1 / 60));
        } else {
          s.advance(1 / 60, asPushed(player.play(1 / 60), s));
        }
      }
      if (f < from * fps && !wanted.contains(f)) continue;
      if (view.drawn > most) most = view.drawn;
      final bare = await renderer.renderImage(
        s.scene,
        s.camera,
        worldOptions.copyWith(drawDistance: 200, fog: s.scene.fogNear < 100),
        width: w,
        height: (tall * ratio).round(),
      );
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawImage(
          bare,
          ui.Offset.zero,
          ui.Paint()..colorFilter = tinted(s.tint),
        );
      c.scale(ratio);
      final picture = ui.Size(size.width, tall);
      HudPainter(
        hud,
        () => view.world.box,
        () => s.battle,
        () => s.black,
        () => s.time,
        ratio,
        null,
        ValueNotifier(0),
      ).paint(c, picture);
      touch?.paint(c);
      final img = await rec.endRecording().toImage(w, h);
      bare.dispose();
      if (f >= from * fps) {
        final d = await img.toByteData();
        raw.writeFromSync(d!.buffer.asUint8List());
      }
      if (wanted.contains(f)) {
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/${(f / fps).toStringAsFixed(1)}.png')
            .writeAsBytesSync(d!.buffer.asUint8List());
      }
      img.dispose();
    }
    raw.closeSync();
  }, timeout: const Timeout(Duration(minutes: 8)));
}

// A new player's whole game, through the app's own page and with the presses
// a person makes: fingers on the touch controls (SCREEN=phone) or a
// controller's sticks and buttons (SCREEN=handheld); SCREEN=sideways is the
// phone on its side. Nothing is set up or
// skipped. PNGs of the screen as it is go to OUT.
//   flutter test --enable-impeller --enable-flutter-gpu tool/playthrough_test.dart
//     --dart-define=OUT=dir PARTNER=fireCat SCREEN=phone TO=16
// ERRAND=true: instead of the grass, on to the second town and back with the
// parcel, in at every door and a word with everybody; EVERY=2: a still every
// so many seconds of walking; FROM=town_2: on from there at once.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:creature_collector/main.dart';
import 'package:creature_collector/src/battle/battle.dart' show Side;
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/game/android_pad.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/game/touch.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';
import '../test/support/player.dart';
import 'playthrough/route.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/playthrough');
const partner = String.fromEnvironment('PARTNER', defaultValue: 'fireCat');
const screen = String.fromEnvironment('SCREEN', defaultValue: 'phone');
const upTo = int.fromEnvironment('TO', defaultValue: 16);
const errand = bool.fromEnvironment('ERRAND');
const every = int.fromEnvironment('EVERY');
const from = String.fromEnvironment('FROM');

class Play {
  Play(this.t, this.services);
  final WidgetTester t;
  final ShellServices services;
  static const dt = 1 / 30;
  static const phone = screen != 'handheld';
  int frames = 0, stills = 0;
  final _real = Stopwatch()..start();
  double get seconds => frames * dt;
  final eyes = GlobalKey();

  PlayPageState get page => t.state<PlayPageState>(find.byType(PlayPage));
  Session get s => page.session!;
  World get w => s.world;

  void log(String what) {
    // ignore: avoid_print
    print(
      'PLAY ${seconds.toStringAsFixed(0)}s (${_real.elapsed.inSeconds}) '
      '[${ProcessInfo.currentRss >> 20} MB, most ${ProcessInfo.maxRss >> 20}] $what',
    );
  }

  Future<void> open() async {
    _stick = null;
    _held.clear();
    final clock = Stopwatch()..start();
    await t.pumpWidget(
      RepaintBoundary(
        key: eyes,
        child: ShellApp(
          key: UniqueKey(),
          services: services,
          home: (_) => const PlayPage(file: exported, android: true),
        ),
      ),
    );
    while (page.session == null) {
      expect(find.textContaining('Could not'), findsNothing);
      expect(clock.elapsed.inSeconds, lessThan(120));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await t.pump();
    }
    log('opened in ${clock.elapsedMilliseconds} ms');
    await rest(0.3);
  }

  /// The app is closed.
  Future<void> close() async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }

  TestGesture? _stick;
  final _held = <TouchControl, TestGesture>{};
  final _down = <LogicalKeyboardKey>{};
  static final _keys = {
    TouchControl.use: LogicalKeyboardKey.gameButtonA,
    TouchControl.back: LogicalKeyboardKey.gameButtonB,
    TouchControl.top: LogicalKeyboardKey.gameButtonY,
  };

  /// Holds the controls as [a] has them, and lets go of the rest.
  Future<void> hands(Asked a) async {
    final d = Offset(a.x, a.z);
    final buttons = {
      if (a.use) TouchControl.use,
      if (a.back) TouchControl.back,
      if (a.menu) TouchControl.top,
    };
    if (phone) {
      final c = page.touch!, centre = c.centreOf(TouchControl.stick);
      if (d == Offset.zero) {
        await _stick?.up();
        _stick = null;
      } else {
        _stick ??= await t.startGesture(centre, pointer: 7);
        await _stick!.moveTo(centre + d * c.travel);
      }
      for (final (i, b) in _keys.keys.indexed) {
        if (buttons.contains(b)) {
          _held[b] ??= await t.startGesture(c.centreOf(b), pointer: 8 + i);
        } else {
          await _held.remove(b)?.up();
        }
      }
      return;
    }
    // (Android's y grows downward.)
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      AndroidPad.channel.name,
      const StandardMethodCodec().encodeSuccessEnvelope([
        a.x, a.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, //
      ]),
      (_) {},
    );
    for (final MapEntry(key: b, value: k) in _keys.entries) {
      if (buttons.contains(b) && _down.add(k)) {
        await t.sendKeyDownEvent(k, platform: 'android');
      } else if (!buttons.contains(b) && _down.remove(k)) {
        await t.sendKeyUpEvent(k, platform: 'android');
      }
    }
  }

  Future<void> frame(Asked a) async {
    await hands(a);
    // (Drawn only now and then: the game itself goes on every frame.)
    await t.pump(
      const Duration(microseconds: 33333),
      frames % 60 == 0 ? EnginePhase.sendSemanticsUpdate : EnginePhase.layout,
    );
    // (The picture finished before the next is asked for: this machine may
    // draw slower than the game is played, and what waits fills its memory.)
    if (frames % 60 == 0) {
      await t.runAsync(() async {
        final on = ui.PictureRecorder();
        ui.Canvas(on).drawPaint(ui.Paint());
        final pic = on.endRecording();
        final image = await pic.toImage(1, 1);
        await image.toByteData();
        image.dispose();
        pic.dispose();
      });
    }
    // (What is read on the way takes the machine's own time, not the game's.)
    if (s.view.busy) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    _blacks();
    frames++;
    if (t.takeException() case final Object e) fail('at $seconds: $e');
    final y = w.you, c = s.camera.position;
    expect(
      (y.x + y.y + y.z + c.x + c.y + c.z).isFinite,
      isTrue,
      reason: 'you ${y.x} ${y.z}, camera $c',
    );
    // (A camera right at your back is a fault: where, and a picture of it.)
    final off = Vector3(y.x, y.y + 1.4, y.z) - c;
    final tight = s.battle == null && w.black == 0 && off.length < 0.8;
    _tight = tight ? _tight + 1 : 0;
    if (_tight == 1) log('camera close at ${w.place.id} ${_at()}');
    if (_tight == 6) await still('close');
    final given = w.people.any((p) => p.gives != null);
    _given = given ? _given + 1 : 0;
    if (_given == 28) await still('handed over');
    if (every > 0 && frames % (every * 30) == 0 && s.battle == null) {
      if (w.black == 0) await still('${w.place.id} ${_at()}');
    }
    // (The save is written by the machine, not by the game's clock.)
    if (w.acting && w.box == null) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
    }
  }

  /// How long it has been all black on the way into a place, frames.
  int _black = 0;
  String _from = '';
  void _blacks() {
    if (s.battle != null || w.fight != null) return;
    if (w.black == 1 && w.box == null) {
      _black++;
      return;
    }
    if (w.black == 0) _from = w.place.id;
    if (_black == 0) return;
    log(
      '$_from to ${w.place.id}: black for ${(_black * dt).toStringAsFixed(1)} s'
      ' (read: ${s.view.read.join(' ')})',
    );
    _black = 0;
  }

  String _at() => '${w.you.x.toStringAsFixed(1)} ${w.you.z.toStringAsFixed(1)}';

  /// Where it was when something went wrong.
  String get here =>
      '${w.place.id} ${w.you.x.toStringAsFixed(2)} '
      '${w.you.z.toStringAsFixed(2)}, ${w.box.runtimeType}, fights $fights';

  Future<void> rest(double seconds) async {
    for (var i = 0; i < seconds / dt; i++) {
      await frame(const Asked());
    }
  }

  /// (A fifth move takes the place of one that does no harm.)
  Fighter _fighter() => Fighter(
    [0],
    says: [
      for (final m in moves.values)
        if (m.power == 0) m.name,
    ],
  );

  /// What is happening is fought or done to its end.
  /// False: not done [within] so many seconds.
  Future<bool> act(List<Do> what, {double? within}) async {
    final p = Player(w, what);
    var walked = 0;
    while (!p.done || s.battle != null || w.fight != null) {
      if (s.battle != null || w.fight != null) {
        await fight();
        continue;
      }
      if (++walked > 30 * 300) fail('no further: $here');
      if (within != null && walked > 30 * within) return false;
      await frame(asPushed(p.play(dt), s));
    }
    return true;
  }

  /// On foot to ([x], [z]) of the place you are in, round what is in the way
  /// and round the tall grass where there is another way. False: it ended
  /// elsewhere.
  Future<bool> walk(double x, double z, {double near = 0.4}) async {
    final place = w.place;
    for (var tries = 0; tries < 60; tries++) {
      if (!identical(w.place, place)) return false;
      if (math.sqrt(math.pow(x - w.you.x, 2) + math.pow(z - w.you.z, 2)) <
          near) {
        return true;
      }
      final way = routeTo(w, x, z, near);
      if (way == null) {
        // (Against the door already: straight on from here.)
        final to = math.sqrt(
          math.pow(x - w.you.x, 2) + math.pow(z - w.you.z, 2),
        );
        if (to < 1.5) return true;
        fail('no way to $x $z: $here');
      }
      for (final (gx, gz) in way) {
        final had = fights;
        final far = math.sqrt(
          math.pow(gx - w.you.x, 2) + math.pow(gz - w.you.z, 2),
        );
        // (Held up on the way: another look at the map.)
        if (!await act([Go(gx, gz, run: place.outdoor)], within: 2 + far)) {
          break;
        }
        if (w.box != null || w.acting) await act([Read()]);
        if (!identical(w.place, place) || fights != had) break;
      }
    }
    return false;
  }

  /// In at the door, up the stairs or over the edge at [spot].
  Future<void> into(String spot, String place) async {
    final from = w.place.id;
    for (var i = 0; w.place.id != place; i++) {
      expect(i, lessThan(12), reason: 'into $place: $here');
      if (w.place.id != from) await _backTo(from);
      if (w.place.id == place) return;
      final s = w.place.spot(spot)!;
      final near = [
        0.3, 0.7, 1.0, 1.3, //
      ].firstWhere((n) => routeTo(w, s.x, s.z, n, y: s.y) != null);
      if (await walk(s.x, s.z, near: near) && w.place.id != place) {
        // (Out of one area and into the next: on past its edge.)
        final on = w.place.outdoor && spot.startsWith('exit_')
            ? (s.z < 0 ? -1.5 : 1.5)
            : 0.0;
        await act([Go(s.x, s.z + on), Rest(1.4)]);
      }
      await rest(0.5);
    }
  }

  /// From where you woke up after a fight that was lost, on foot to [place].
  Future<void> _backTo(String place) async {
    await act([Read()]);
    log('beaten on the way: from ${w.place.id} back to $place');
    const on = {
      'home_bedroom': ('exit_0', 'home_downstairs'),
      'home_downstairs': ('exit_1', 'town'),
      'heal_inside': ('exit_0', 'town_2'),
      'town': ('exit_0', 'road_1'),
      'road_1': ('exit_1', 'town_2'),
    };
    for (var i = 0; w.place.id != place; i++) {
      expect(i, lessThan(8), reason: 'no way back to $place: $here');
      // (From the second town it is the other way.)
      final (spot, next) = w.place.id == 'town_2'
          ? ('exit_0', 'road_1')
          : w.place.id == 'road_1' && place == 'town'
          ? ('exit_0', 'town')
          : on[w.place.id]!;
      await into(spot, next);
    }
  }

  /// A word with everybody here.
  Future<void> greet() async {
    final place = w.place.id;
    for (final p in [...w.people.where((p) => p.place == place)]) {
      if (w.place.id != place) await _backTo(place);
      if (routeTo(w, p.x, p.z, p.reach * 0.9) == null) {
        log('${p.id}: out of reach');
        continue;
      }
      while (!await walk(p.x, p.z, near: p.reach * 0.9)) {
        if (w.place.id != place) await _backTo(place);
      }
      await act([TalkTo(p.id)]);
      await rest(1);
      await still('${w.place.id} ${p.id}');
      while (w.box != null || w.acting) {
        if (w.box is Choosing) {
          await act([Pick('Yes')]);
        } else {
          await act([Read()]);
        }
        await rest(0.2);
      }
    }
    // (Beaten by the last of them: back to where this was.)
    if (w.place.id != place) await _backTo(place);
  }

  int _tight = 0;
  int fights = 0, lost = 0, _given = 0;
  bool shotFight = false, shotLevel = false, shotChange = false;
  bool changes = false;

  Future<void> fight() async {
    while (s.battle == null) {
      await frame(const Asked());
    }
    final f = _fighter(), b = s.battle!, m = b.battle.monster(Side.mine);
    final level = m.level, kind = m.kindId, from = frames;
    fights++;
    var alone = 0;
    while (s.battle != null) {
      expect(frames - from, lessThan(30 * 1800), reason: 'a fight with no end');
      if (frames % 1800 == 0) log('memory ${ProcessInfo.currentRss >> 20} MB');
      // (A long one: how it goes.)
      if (frames - from > 30 * 90 && (frames - from) % 300 == 0) {
        String of(Side side) {
          final m = b.battle.monster(side);
          return '${m.kindId} L${m.level} ${m.hp}/${m.maxHp} ${m.status} '
              '${m.left}';
        }

        log(
          'long: ${of(Side.mine)} - ${of(Side.theirs)}, '
          '${b.box.runtimeType} ${b.picking} ${b.choosing} ${b.view.busy}',
        );
      }
      if (b.choosing && !shotFight) {
        shotFight = true;
        await still('fight');
      }
      if (!shotLevel && m.level > level && !b.view.busy) {
        shotLevel = true;
        await still('level');
      }
      if (b.view.alone && ++alone % 100 == 50 && alone < 500) {
        await still('change');
      }
      final best = _best(b), flees = b.battle.wild && lost > 0 && hits(m) == 0;
      f.picks
        ..clear()
        ..add(b.picking == Picking.move ? best : (flees ? 3 : 0));
      await frame(f.play(b, dt));
    }
    if (b.battle.wild && b.battle.won == Side.theirs) lost++;
    if (m.level != level || m.kindId != kind) {
      log(
        'fight $fights: ${m.kindId} L${m.level} ${m.hp}/${m.maxHp} '
        '${m.moveIds} (${b.battle.wild ? "wild" : "rival"})',
      );
    }
    if (m.kindId != kind) changes = true;
    await rest(0.6);
  }

  /// How often it still can do harm.
  static int hits(Monster m) => [
    for (final (i, id) in m.moveIds.indexed)
      if (moves[id]!.power > 0) m.left[i],
  ].fold(0, (a, b) => a + b);

  /// The strongest move that still can be used, as a player finds out.
  int _best(BattlePlay b) {
    final m = b.battle.monster(Side.mine);
    final can = b.battle.usable(Side.mine);
    if (can.isEmpty) return 0;
    var best = can.first;
    for (final i in can) {
      if (moves[m.moveIds[i]]!.power > moves[m.moveIds[best]]!.power) best = i;
    }
    return best;
  }

  Future<void> still(String name) async {
    await hands(const Asked());
    // (Everything is drawn anew.)
    for (final e in [find.byType(PlayPage).evaluate().single]) {
      e.markNeedsBuild();
      e.findRenderObject()!.markNeedsPaint();
    }
    await t.pump(const Duration(milliseconds: 16));
    final r = eyes.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final image = await r.toImage(pixelRatio: 1.5);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final n = '${++stills}'.padLeft(2, '0');
      File('$out/$n-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });
    log('still $stills $name');
  }
}

void main() {
  testWidgets('from waking up to a changed monster', (t) async {
    final view = screen == 'sideways'
        ? (size: const Size(915, 412), ratio: 2.625)
        : Play.phone
        ? (size: const Size(412, 915), ratio: 2.625)
        : (size: const Size(1240 / 2.75, 1080 / 2.75), ratio: 2.75);
    t.view
      ..devicePixelRatio = view.ratio
      ..physicalSize = view.size * view.ratio;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      MethodChannel(AndroidPad.channel.name),
      (_) async => null,
    );
    addTearDown(t.view.reset);
    final dir = Directory.systemTemp.createTempSync('playthrough');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await t.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final p = Play(t, services);
    await p.open();

    // ---- The names, waking up, the clock.
    await p.still('names');
    await p.act([Read(), Pick('My own'), Spell('Nico'), Read(), Rest(0.6)]);
    await p.act([Pick('Dex'), Read()]);
    expect((p.w.story.you, p.w.story.rival), ('Nico', 'Dex'));
    await p.rest(1);
    await p.still('awake');
    // (The way out before the clock is set: kept in.)
    await p.act([Go(-0.4, -2.3), Go(0.7, -2.5), LookAt('clock'), Read()]);
    await p.act([SetTo(8, 5), Pick('Yes'), Read()]);
    expect(p.w.story.clockSet, true);
    await p.act([Go(-0.6, -1.5), Go(-0.9, 1), Go(-1.5, 1)]);
    await p.act([Go(-1.6, 2.4), Go(-0.7, 2.5), Rest(1.2)]);
    expect(p.w.place.id, 'home_downstairs');

    // ---- The phone.
    await p.act([Go(0.2, -3), Go(0.6, -2.8), LookAt('phone')]);
    while (p.w.box == null) {
      await p.rest(0.2);
    }
    await p.rest(1.5);
    await p.still('phone');
    await p.act([Read()]);
    await p.rest(3);
    expect((p.w.story.momCalled, p.w.phoning), (true, null));

    // ---- Out and through the town to the professor.
    await p.act([Go(0.2, -1.6), Go(-0.5, 2), Go(-0.5, 3.6), Rest(1.2)]);
    expect(p.w.place.id, 'town');
    await p.still('town');
    await p.act([Go(-23, 18.9), Go(-23, 14.5), Go(-12, 13), Go(0, 14.6)]);
    // (The rival's house on the way: the sister, and the room upstairs.)
    await p.act([Go(-3.25, 18), Go(-3.25, 21.7), Rest(1.2)]);
    expect(p.w.place.id, 'rival_house');
    await p.still('rival house');
    await p.act([Go(0.3, 1.8), Go(-1.75, 1.3), TalkTo('rival_sister')]);
    await p.rest(0.6);
    await p.still('sister');
    await p.act([Read(), Go(0.3, 1.8), Go(0.8, -1.6), Go(-0.2, -3)]);
    await p.act([Go(5, -3), Rest(1.2)]);
    expect(p.w.place.id, 'rival_bedroom');
    await p.act([Go(1.5, 1), Rest(0.6)]);
    await p.still('rival bedroom');
    await p.act([Go(1.6, 2.4), Go(0.7, 2.5), Rest(1.2)]);
    await p.act([Go(-0.2, -3), Go(0.8, -1.6), Go(0.5, 2), Go(0.5, 3.6)]);
    await p.act([Rest(1.2), Go(-3.25, 18), Go(0, 14.6)]);
    expect(p.w.place.id, 'town');
    await p.still('town again');
    await p.act([Go(13, 13.4), Go(18.3, 13.2), Go(22.3, 8.2), Go(27, 2.2)]);
    await p.act([Go(28, -5), Go(28, -8), Rest(1)]);
    expect(p.w.place.id, 'lab_inside');
    final at = partners.indexOf(partner);
    await p.act([Go(1, 1.6), Go(1, -1.9), TalkTo('professor'), Read()]);
    await p.still('professor');
    await p.act([Go(1, 1.4), Go((at - 1) * 2.0, 1.2)]);
    await p.act([LookAt('partner_${at + 1}'), Read(), Rest(0.6)]);
    await p.still('starter');
    await p.act([Pick('Yes'), Read(), Pick('No'), Read(), Rest(0.6)]);
    expect(p.w.story.partner, partner);

    // ---- The rival, and out.
    await p.act([Go(0, 1.4), Go(0, 3), Read()]);
    while (p.fights == 0) {
      await p.act([Read()]);
      await p.rest(0.2);
    }
    while (p.w.acting || p.w.box != null) {
      await p.act([Read()]);
      await p.rest(0.2);
    }
    p.log('the rival: ${p.w.story.won! ? 'won' : 'lost'}');
    expect(p.w.acting, false);
    await p.act([Go(0, 1.4), Go(0, 4), Rest(1.2)]);
    expect(p.w.place.id, 'town');
    await p.still('outside');

    // ---- Saved from the menu, closed, opened.
    Future<void> save(String name) async {
      final was = p.w.toKeep();
      await p.act([OpenMenu(), Rest(0.5)]);
      await p.still('menu');
      await p.act([Pick('Save'), Rest(0.4), Pick('Yes'), Read(), Rest(0.4)]);
      await p.close();
      await p.open();
      await p.still('continue');
      await p.act([Pick('Continue'), Rest(1)]);
      final now = p.w.toKeep();
      for (final k in ['game', 'story', 'team', 'journal', 'people']) {
        expect('${now[k]}', '${was[k]}', reason: '$k after $name');
      }
      final (a, b) = (was['at']! as Map, now['at']! as Map);
      expect(b['place'], a['place']);
      expect((b['x'] as num) - (a['x'] as num), closeTo(0, 0.05));
      expect((b['z'] as num) - (a['z'] as num), closeTo(0, 0.05));
      await p.still('back');
    }

    await save('the rival');

    Future<void> toGrass() => p.act([
      if (p.w.place.id == 'home_downstairs') ...[
        Go(-0.5, 2), Go(-0.5, 3.6), Rest(1.2), Go(-23, 18.9), //
        Go(-23, 14.5), Go(-12, 13), //
      ] else ...[
        Go(28, 0), Go(27, 2.2), Go(22.3, 8.2), Go(18.3, 13.2), //
        Go(13, 13.4), //
      ],
      Go(-1, 13), Go(-1.5, 6), Go(-1, -5), Go(-1, -16), //
    ]);
    Future<void> toBed() async {
      await p.act([
        Go(-1, -16), Go(-1, -5), Go(-1.5, 6), Go(-1, 13), Go(-12, 13), //
        Go(-23, 14.5), Go(-23, 18.9), Go(-23, 20.5), Rest(1.2), //
      ]);
      expect(p.w.place.id, 'home_downstairs');
      await p.act([
        Go(-0.5, 2), Go(-0.8, -1.6), Go(0.2, -3), Go(-5, -3), Rest(1.2), //
      ]);
      expect(p.w.place.id, 'home_bedroom');
      await p.act([
        Go(-1.5, 1.2), Go(-1.1, -1.4), LookAt('bed'), Read(), //
        Pick('Yes'), Rest(0.3), Read(), Rest(2), Read(), //
      ]);
      final m = p.w.team.mine.first;
      expect((m.hp, m.status), (m.maxHp, null));
      expect(m.left, [for (final id in m.moveIds) moves[id]!.uses]);
      await p.act([
        Go(-1.5, 1), Go(-1.6, 2.4), Go(-0.7, 2.5), Rest(1.2), //
        Go(0.2, -3), Go(-0.8, -1.6), Go(-0.5, 2), //
      ]);
    }

    var grass = 0;
    Future<void> walkGrass() =>
        p.act([if (grass++ % 2 == 0) Go(-6, -24) else Go(-10, -30)]);

    /// Fights in the grass by the town until the first is at [level], to bed
    /// in between when it has had enough.
    Future<void> toField() async {
      if (p.w.place.id != 'town') await p.into('exit_1', 'town');
      await p.walk(-1, -14, near: 1);
    }

    Future<void> train(int level) async {
      while (p.w.team.mine.first.level < level) {
        if (p.w.place.id != 'town' || p.w.you.z > 0) await toField();
        final m = p.w.team.mine.first;
        if (m.hp < m.maxHp * 0.4 || Play.hits(m) < 8) {
          await toBed();
          continue;
        }
        await walkGrass();
        if (p.w.box != null) await p.act([Read()]);
      }
      if (p.w.team.mine.first.hp < p.w.team.mine.first.maxHp) await toBed();
      await toField();
      p.log('ready: L$level after ${p.fights} fights, ${p.lost} lost');
    }

    if (errand) {
      // ---- Everybody in town, and every house.
      if (from.isEmpty) {
        await p.greet();
        await p.into('lab_door', 'lab_inside');
        await p.greet();
        await p.into('exit_0', 'town');
        for (final house in const ['gamer', 'neighbour', 'couple']) {
          await p.into('${house}_door', '${house}_house');
          await p.rest(1);
          if (house == 'couple') {
            await p.into('exit_1', 'couple_bedroom');
            await p.rest(1);
            await p.into('exit_0', 'couple_house');
          }
          await p.into('exit_0', 'town');
        }
        // ---- Up the road.
        await train(7);
        await p.into('exit_0', 'road_1');
        await p.greet();
        await p.into('exit_1', 'town_2');
      } else {
        await p.t.runAsync(() => p.s.view.fetch(from));
        p.w.goTo(from, 'start_0');
        await p.rest(1);
      }
      // ---- The second town: healed first, then everybody and every door.
      await p.into('heal_door', 'heal_inside');
      await p.greet();
      await p.into('exit_0', 'town_2');
      await p.into('store_door', 'store_inside');
      await p.act([Rest(1), Read()]);
      await p.greet();
      expect(p.w.story.parcel, true);
      await p.into('exit_0', 'town_2');
      await p.greet();
      for (final house in const ['ochre', 'plum']) {
        await p.into('${house}_door', '${house}_house');
        await p.greet();
        if (house == 'plum') {
          await p.into('exit_1', 'plum_bedroom');
          await p.rest(1);
          await p.into('exit_0', 'plum_house');
        }
        await p.into('exit_0', 'town_2');
      }
      final hall = p.w.place.spot('hall_door')!;
      await p.walk(hall.x, hall.z, near: 1.3);
      await p.act([Go(hall.x, hall.z), Rest(0.5), Read()]);
      // ---- Home again, and the parcel where it belongs.
      await p.into('exit_0', 'road_1');
      await p.into('exit_0', 'town');
      await p.into('lab_door', 'lab_inside');
      await p.act([Go(1, 1.4), Go(1, -1.9), TalkTo('professor'), Read()]);
      await p.act([Rest(3)]);
      expect(p.w.story.journal, true);
      await p.into('exit_0', 'town');
      await p.into('rival_door', 'rival_house');
      await p.greet();
      expect(p.w.story.map, true);
      p.log('done: ${p.fights} fights, ${p.lost} lost');
      await p.close();
      return;
    }

    // ---- The grass, until all are down and until it changes.
    await toGrass();
    expect(p.w.place.id, 'town');
    await p.still('grass');
    while (p.lost < 1) {
      await walkGrass();
      if (p.w.box != null) {
        await p.still('home again');
        await p.act([Read()]);
      }
    }
    expect(p.w.place.id, 'home_downstairs');
    final mine = p.w.team.mine.first;
    expect(mine.hp, mine.maxHp);
    p.log(
      'lost after ${p.fights} fights, L${mine.level}, '
      '\$${p.w.team.money}',
    );
    var trips = 0;
    while (!p.changes && p.w.team.mine.first.level < upTo) {
      if (p.w.place.id != 'town') {
        await toGrass();
        trips++;
      }
      final m = p.w.team.mine.first;
      if (m.hp < m.maxHp * 0.4 || Play.hits(m) < 8) {
        await toBed();
        continue;
      }
      await walkGrass();
      if (p.w.box != null) await p.act([Read()]);
    }
    p.log(
      'done: ${p.fights} fights, ${p.lost} lost, $trips trips, '
      '${(p.seconds / 60).toStringAsFixed(0)} minutes of play',
    );
    await p.still('after');
    await p.act([OpenMenu(), Rest(0.4), Pick('Team'), Rest(0.4)]);
    await p.act([
      Pick('${p.w.team.mine.first.name} L${p.w.team.mine.first.level}'),
      Pick('Look'),
    ]);
    await p.rest(1);
    await p.still('look');
    await p.close();
  }, timeout: const Timeout(Duration(minutes: 55)));
}

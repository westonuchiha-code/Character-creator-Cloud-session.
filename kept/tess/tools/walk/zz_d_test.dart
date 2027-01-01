import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/world/people.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
import 'support/player.dart';

const out = '/tmp/scratch/t3';
const walked = bool.fromEnvironment('WALK'), tallOne = bool.fromEnvironment('TALL'), doors = bool.fromEnvironment('DOORS');
const only = String.fromEnvironment('ROOMS', defaultValue: 'heal_inside,store_inside,ochre_house,plum_house,town_2');
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('n', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    Directory(out).createSync(recursive: true);
    final t = Stopwatch()..start();
    final view = await WorldView.load(exported);
    print('NN load ${t.elapsedMilliseconds} ms, rss ${ProcessInfo.currentRss >> 20} MB');
    final hud = await Hud.load(exported);
    const size = ui.Size(720, 450);
    const ratio = 2.0;
    final s = Session(view, await BattleView.load(exported, partners))..shape(size, () => const []);
    final w = s.world;
    w.story
      ..clockSet = true
      ..momCalled = true
      ..you = 'Nico'
      ..rival = 'Dex';
    w.picked('fireCat');
    w.story.won = true;
    w.clock.set(11, 0);
    Future<void> shot(String n) async {
      final bare = await r.renderImage(s.scene, s.camera, worldOptions, width: 1440, height: 900);
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawImage(bare, ui.Offset.zero, ui.Paint()..colorFilter = tinted(s.tint));
      c.scale(ratio);
      HudPainter(hud, () => w.box, () => s.battle, () => s.black, () => s.time, ratio, null, ValueNotifier(0)).paint(c, size);
      final img = await rec.endRecording().toImage(1440, 900);
      File('$out/$n.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      print('NN $n ${w.place.id} ${w.you.x.toStringAsFixed(1)} ${w.you.y.toStringAsFixed(1)} ${w.you.z.toStringAsFixed(1)} tris ${view.drawn}');
    }

    void run(double t) { for (var i = 0; i < t * 60; i++) { s.advance(1 / 60, const Asked()); } }
    // Goes on reading until a page that begins with [page] is whole, or a question.
    Future<void> till(bool Function() here, String n) async {
      final p = Player(w, [for (var i = 0; i < 40; i++) Read()]);
      for (var i = 0; i < 9000; i++) {
        final b = w.box;
        if (here() && (b is! Saying || b.whole)) { run(.5); await shot(n); return; }
        s.advance(1 / 60, p.done ? const Asked() : asPushed(p.play(1 / 60), s));
      }
      print('NN never $n');
    }
    bool says(String t) => w.box is Saying && (w.box! as Saying).page.contains(t);
    void act(List<Do> d) { final p = Player(w, d); for (var i = 0; i < 6000 && !p.done; i++) { s.advance(1 / 60, asPushed(p.play(1 / 60), s)); } }
    w..box = null..goTo('store_inside', 'start_0');
    await till(() => says('Hey, you there'), '01_called');
    await till(() => says('delivery boy'), '02_ask');
    await till(() => w.people.any((p) => p.id == 'shop_clerk' && p.doing == 'giveItem') && w.box == null, '03_hands');
    await till(() => says('Parcel!'), '04_parcel');
    act([Read()]);
    w.goTo('lab_inside', 'start_0');
    act([Go(1, 1.4), Go(1, -1.9), TalkTo('professor')]);
    await till(() => says('Is that for me'), '05_prof');
    await till(() => says('What did you want'), '06_rival');
    await till(() => says('One for each'), '07_journal');
    await till(() => says('tell her not'), '08_boast');
    act([Read(), Rest(3)]);
    w.goTo('rival_house', 'start_1');
    act([TalkTo('rival_sister')]);
    await till(() => says("you'll need this"), '09_sister');
    act([Read()]);
    w.goTo('store_inside', 'start_0');
    act([TalkTo('shop_clerk'), Read()]); run(1); await shot('10_trade');
    act([Pick('Buy')]); run(.5); await shot('11_buy');
    w.box = null;
    w.goTo('heal_inside', 'start_0');
    act([TalkTo('heal_keeper'), Read()]); run(1); await shot('12_heal');
    act([Pick('Yes')]);
    await till(() => says('good as new'), '13_healed');
    act([Read()]);
    w.box = null;
    act([OpenMenu(), Pick('Bag')]); run(.5); await shot('14_bag');
    w.box = null;
    // The road: into the grass until something comes.
    w..goTo('road_1', 'start_0')..box = null;
    final g = w.place.tall.where((g) => w.wildAt(g.$1, g.$2)).toList()[40];
    w.you..x = g.$1..z = g.$2..y = w.place.solids.floorBelow(g.$1, g.$2, 50)!.y;
    w.follower!..through(w.you)..settle(w.you, w.place);
    run(1); await shot('15_grass');
    final p = Player(w, [for (var i = 0; i < 60; i++) ...[Go(g.$1 + 1.5, g.$2), Go(g.$1 - 1.5, g.$2)]]);
    for (var i = 0; i < 12000 && s.battle == null && !p.done; i++) { s.advance(1 / 60, asPushed(p.play(1 / 60), s)); }
    print('NN fight ${s.battle != null}');
    run(1.5); await shot('16_wild');
    run(6); await shot('17_wild');
  }, timeout: const Timeout.factor(20));
}

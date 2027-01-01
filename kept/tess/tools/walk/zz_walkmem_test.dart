import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:app_shell/app_shell.dart';
import 'package:creature_collector/main.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
int mem() => ProcessInfo.currentRss >> 20;
final _log = File('/tmp/scratch/walk.log');
void say(String l) => _log.writeAsStringSync('$l\n', mode: FileMode.append, flush: true);
// (The picture finished before the next: this machine draws slower.)
Future<void> drawn(WidgetTester t) => t.runAsync(() async {
  final on = ui.PictureRecorder(); ui.Canvas(on).drawPaint(ui.Paint());
  final pic = on.endRecording(); final image = await pic.toImage(1, 1);
  await image.toByteData(); image.dispose(); pic.dispose();
}).then((_) {});
void main() {
  testWidgets('r', (tester) async {
    await tester.runAsync(GpuRenderer.prepare);
    tester.view..physicalSize = const Size(640, 400)..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('zz_r2');
    final services = (await tester.runAsync(() => ShellServices.create(appConfig, root: dir)))!;
    final from0 = Stopwatch()..start();
    await tester.pumpWidget(ShellApp(services: services, home: (_) => const PlayPage(file: exported, android: false)));
    final page = tester.state<PlayPageState>(find.byType(PlayPage));
    Future<void> real(int ms) => tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms))).then((_) {});
    for (var i = 0; i < 20000 && page.session == null; i++) { await real(5); await tester.pump(); }
    say('started in ${from0.elapsedMilliseconds} ms, ${mem()} MB');
    final v = page.session!.view, w = v.world;
    for (var i = 0; i < 400 && w.box != null; i++) { page.session!..advance(1 / 30, const Asked(use: true))..advance(1 / 30, const Asked()); for (var k = 0; k < 12; k++) { page.session!.advance(1 / 30, const Asked()); } }
    say('asked ${w.story.you} box ${w.box}');
    var most = 0; final clock = Stopwatch()..start(); var at = 0;
    Future<void> frame() async {
      await real(5); final n = clock.elapsedMicroseconds; final dt = math.min(50000, n - at); at = n;
      w.box = null; w.fight = null; w.team.spray = 1e9;
      await tester.pump(Duration(microseconds: dt)); await drawn(tester); if (mem() > 6000) { say('too much: ${mem()}'); fail('memory'); } most = math.max(most, mem());
    }
    Future<void> settle() async { do { await frame(); } while (v.busy || w.black > 0); }
    w.box = null; w.goTo('lab_inside', 'start_0'); await settle(); w.picked('fireCat'); w.box = null; w.story..won = true..clockSet = true; w.goTo('town', 'lab_door_out'); await settle(); await frame(); say('begins in ${w.place.id} ${mem()} MB');
    for (var round = 0; round < 1; round++) {
      for (final (place, from, to, next) in const [('town', (-3.0, 10.0), 'exit_0', 'road_1'), ('road_1', (0.0, 92.0), 'exit_1', 'town_2'), ('town_2', (12.0, 61.5), 'start_2', 'road_1'), ('town_2', (11.8, -40.0), 'exit_0', 'road_1'), ('road_1', (0.3, -90.0), 'exit_0', 'town'), ('town', (-3.0, -60.0), 'start_0', 'road_1')]) {
        if (w.place.id != place) {
          final had = v.ready(place), t = clock.elapsedMilliseconds; most = 0; w.goTo(place, 'start_0'); var dark = 0;
          do { await frame(); if (w.black == 1) dark = clock.elapsedMilliseconds - t; } while (w.black > 0);
          say('into $place: all there already $had, wholly black for $dark ms, light after ${clock.elapsedMilliseconds - t} ms, most $most');
          while (v.busy) { await frame(); }
        }
        final s = w.place.spot(to)!; final (x, z) = from; final m0 = mem(); most = 0; var when = 0.0, gone = 0.0, frames = 0; final len = math.sqrt(math.pow(s.x - x, 2) + math.pow(s.z - z, 2)); var last = clock.elapsedMicroseconds;
        while (gone < len - 2) { final n = clock.elapsedMicroseconds; gone += math.min(.2, (n - last) / 1e6) * 5.2; last = n; frames++; final k = math.min(1.0, gone / len); w.you..x = x + (s.x - x) * k..z = z + (s.z - z) * k..facing = math.atan2(s.x - x, s.z - z); w.you.y = w.place.solids.floorBelow(w.you.x, w.you.z, 30)?.y ?? 0; await frame(); if (when == 0 && v.ready(next)) when = len - gone; }
        say('$place to $to: start $m0, most $most, end ${mem()}, $frames frames, $next there ${when.toStringAsFixed(0)} m before, read ${v.read}');
      }
    }
    say('at the end ${mem()}');
    say('most of all ${ProcessInfo.maxRss >> 20}');
  }, timeout: const Timeout(Duration(minutes: 25)));
}

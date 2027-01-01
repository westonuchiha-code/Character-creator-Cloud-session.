import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:app_shell/app_shell.dart';
import 'package:creature_collector/main.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:engine3d/engine3d.dart' show ImageReleaser;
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
    tester.view..physicalSize = const Size(1280, 800)..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('zz_r2');
    final services = (await tester.runAsync(() => ShellServices.create(appConfig, root: dir)))!;
    await tester.pumpWidget(ShellApp(services: services, home: (_) => const PlayPage(file: exported, android: false)));
    final page = tester.state<PlayPageState>(find.byType(PlayPage));
    Future<void> real(int ms) => tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms))).then((_) {});
    for (var i = 0; i < 20000 && page.session == null; i++) { await real(5); await tester.pump(); }
    final v = page.session!.view, w = v.world;
    w.box = null;
    var most = 0; final clock = Stopwatch()..start(); var at = 0;
    Future<void> frame() async {
      await real(5); final n = clock.elapsedMicroseconds; final dt = math.min(50000, n - at); at = n;
      w.box = null; w.fight = null; w.team.spray = 1e9;
      await tester.pump(Duration(microseconds: dt)); await drawn(tester); say('f ${clock.elapsedMilliseconds} ${mem()} busy ${v.busy} black ${w.black} read ${v.read} waits ${ImageReleaser.instance.pending}'); if (mem() > 6000) { say('too much: ${mem()}'); fail('memory'); } most = math.max(most, mem());
    }
    Future<void> settle() async { do { await frame(); } while (v.busy || w.black > 0); }
    await settle();
    const phase = bool.fromEnvironment('LAYOUT') ? EnginePhase.layout : EnginePhase.sendSemanticsUpdate;
    for (var k = 0; k < 8; k++) {
      final t = clock.elapsedMilliseconds;
      for (var i = 0; i < 100; i++) { await real(2); w.box = null; await tester.pump(const Duration(milliseconds: 16), phase); await drawn(tester); if (mem() > 5000) { say('stop at frame $i ${mem()}'); return; } }
      say('${w.place.id} ${(k + 1) * 100} frames ${mem()} MB ${clock.elapsedMilliseconds - t} ms pending ${ImageReleaser.instance.pending}');
      if (mem() > 6000) break;
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}

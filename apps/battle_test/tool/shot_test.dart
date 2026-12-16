// Review pictures of the battle: the whole screen (3D and panels) as the
// fight plays, one picture a moment into each new camera shot, the
// command menu and the target marker, on a desktop window and on a phone
// held sideways. A scripted party: every command gets used.
//
//   flutter test tool/shot_test.dart --dart-define=OUT=<folder>
//     [--enable-impeller --enable-flutter-gpu] [--dart-define=SEED=3]
//     [--dart-define=SIZE=960x540] [--dart-define=MAX=24]
import 'dart:io';
import 'dart:ui' as ui;

import 'package:battle_test/src/battle.dart';
import 'package:battle_test/src/battle_page.dart';
import 'package:battle_test/src/look.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _seed = int.fromEnvironment('SEED', defaultValue: 3);
const _sizeArg = String.fromEnvironment('SIZE', defaultValue: '960x540');
const _max = int.fromEnvironment('MAX', defaultValue: 24);

/// What the party does, in order (then round again).
const _script = [
  (Command.skill, 'spider'),
  (Command.attack, 'spider'),
  (Command.skill, 'juno'),
  (Command.skill, 'grunt'),
  (Command.attack, 'bat'),
  (Command.item, 'kei'),
  (Command.defend, ''),
  (Command.attack, 'spider'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final parts = _sizeArg.split('x');
  final size = ui.Size(double.parse(parts[0]), double.parse(parts[1]));

  testWidgets('battle shots', (tester) async {
    final gpu = (await tester.runAsync(GpuRenderer.prepare))!;
    final kit = (await tester.runAsync(() => BattleKit.build(inline: true)))!;
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: key,
          child: BattlePage(kit: kit, seed: _seed, view: false),
        ),
      ),
    );
    final state = tester.state<BattlePageState>(find.byType(BattlePage));
    final shots = <(String, ui.Image)>[];

    // The 3D drawn here (the GPU renderer, or the Classic one), the
    // panels over it.
    final Renderer r = gpu ? GpuRenderer() : Renderer();
    Future<void> grab(String label) async {
      await tester.pump();
      final size = tester.view.physicalSize;
      final w = size.width.round(), h = size.height.round();
      final rec3d = ui.PictureRecorder();
      r.paint(
        ui.Canvas(rec3d),
        ui.Size(w * 1.0, h * 1.0),
        kit.field.scene,
        state.show!.director.camera,
        RenderOptions.clean,
      );
      final pic = rec3d.endRecording();
      final img = (await tester.runAsync(() async {
        final b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui0 = await b.toImage();
        final world = await pic.toImage(w, h);
        final rec = ui.PictureRecorder();
        ui.Canvas(rec)
          ..drawImage(world, ui.Offset.zero, ui.Paint())
          ..drawImage(ui0, ui.Offset.zero, ui.Paint());
        return rec.endRecording().toImage(w, h);
      }))!;
      shots.add((label, img));
      // ignore: avoid_print
      print('shot ${shots.length}: $label');
    }

    Future<void> pumpOne() async {
      state.frame(1 / 30);
      // ignore: avoid_print
      await tester.pump();
    }

    var step = 0, seen = 0, wantAt = -1;
    String? pending;
    var tookMenu = false, tookTarget = false, tookPhone = false;
    var commandWait = 0;
    for (var i = 0; i < 30 * 60 * 12; i++) {
      await pumpOne();
      final d = state.show!.director;
      // A new shot: a picture a little way into it.
      if (d.history.length > seen) {
        seen = d.history.length;
        pending = '${d.shot!.kind.name}  (${state.phase.name})';
        wantAt = i + 14;
      }
      if (i == wantAt && pending != null && state.phase != Phase.command) {
        if (state.phase != Phase.target && shots.length < _max) {
          await grab(pending);
        }
        pending = null;
      }
      if (state.phase == Phase.command) {
        commandWait++;
        if (commandWait == 20 && !tookMenu) {
          tookMenu = true;
          await grab('command menu');
        }
        if (commandWait < 24) continue;
        commandWait = 0;
        final (cmd, target) = _script[step++ % _script.length];
        state.cursor = cmd.index;
        if (!state.battle.allowed(cmd)) state.cursor = 0;
        state.confirm();
        if (state.phase == Phase.target) {
          // Walk to the wanted target with the arrows, as a player would.
          for (var k = 0; k < 4; k++) {
            if (state.targetId == target) break;
            state.nudgeTarget();
          }
          for (var k = 0; k < 26; k++) {
            await pumpOne();
          }
          if (!tookTarget) {
            tookTarget = true;
            await grab('target marker');
          }
          state.confirm();
        }
      }
      if (state.phase == Phase.end) {
        // The ending: the camera's move, and the result on screen.
        final end = state.battle.end!.name;
        var done = 0;
        for (final at in [15, 75, 150]) {
          for (; done < at; done++) {
            await pumpOne();
          }
          await grab('end: $end, ${(at / 30).toStringAsFixed(1)} s');
        }
        break;
      }
    }

    // The command menu on a phone held sideways.
    if (!tookPhone) {
      tester.view.physicalSize = const ui.Size(844, 390);
      state.restartForTest();
      for (var k = 0; k < 200 && state.phase != Phase.command; k++) {
        await pumpOne();
      }
      for (var k = 0; k < 24; k++) {
        await pumpOne();
      }
      await grab('phone 844x390: command menu');
      // The Retroid Pocket's screen (about 450 x 390 dp).
      tester.view.physicalSize = const ui.Size(450, 390);
      for (var k = 0; k < 4; k++) {
        await pumpOne();
      }
      await grab('retroid 450x390: command menu');
      tookPhone = true;
    }

    await tester.runAsync(() async {
      Directory(_out).createSync(recursive: true);
      // The phone picture on its own; the rest as sheets of 3 x 3.
      final name = 'battle_${gpu ? 'gpu' : 'classic'}';
      final retroid = shots.removeLast();
      final phone = shots.removeLast();
      await _save(phone.$2, '$_out/${name}_phone.png');
      await _save(retroid.$2, '$_out/${name}_retroid.png');
      const per = 9;
      for (var s = 0; s * per < shots.length; s++) {
        final part = shots.skip(s * per).take(per).toList();
        await _sheet(part, '$_out/${name}_${s + 1}.png');
      }
      // ignore: avoid_print
      print('$_out/$name* (${gpu ? 'GPU' : 'Classic'} renderer)');
    });
    // Let the fight's timers go.
    await tester.pumpWidget(const SizedBox());
    // (Pictures are let go a few seconds late.)
    await tester.pump(const Duration(seconds: 10));
    expect(shots, isNotEmpty);
  }, timeout: const Timeout(Duration(minutes: 30)));
}

Future<void> _save(ui.Image img, String path) async {
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

Future<void> _sheet(List<(String, ui.Image)> shots, String path) async {
  final w = shots.first.$2.width, h = shots.first.$2.height;
  const cols = 3, gap = 6, head = 22;
  final rows = (shots.length + cols - 1) ~/ cols;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(
        0,
        0,
        cols * (w + gap) + 0.0,
        rows * (h + gap + head) + 0.0,
      ),
      ui.Paint()..color = const ui.Color(0xFF15181E),
    );
  for (final (i, (label, img)) in shots.indexed) {
    final x = (i % cols) * (w + gap) + 0.0;
    final y = (i ~/ cols) * (h + gap + head) + 0.0;
    c.drawImage(img, ui.Offset(x, y + head), ui.Paint());
    final p =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(fontSize: 13, fontFamily: dialogFamily),
          )
          ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFE0E4EA)))
          ..addText(label);
    final para = p.build()..layout(ui.ParagraphConstraints(width: w * 1.0));
    c.drawParagraph(para, ui.Offset(x + 4, y + 3));
  }
  final img = await rec.endRecording().toImage(
    cols * (w + gap),
    rows * (h + gap + head),
  );
  await _save(img, path);
}

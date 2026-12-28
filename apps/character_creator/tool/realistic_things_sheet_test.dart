// Things of the Room Creator side by side in both of its looks (normal
// left, realistic right), to see what still looks painted.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_things_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=FROM=0 --dart-define=COUNT=48 (or --dart-define=IDS=a,b;
//     SIZE=220 YAW=20: bigger, more from the front)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/room_style');
const _from = int.fromEnvironment('FROM');
const _count = int.fromEnvironment('COUNT', defaultValue: 48);
const _ids = String.fromEnvironment('IDS');
const _size = int.fromEnvironment('SIZE', defaultValue: 150);

/// How far round the camera stands (hundredths of a radian).
const _yaw = int.fromEnvironment('YAW', defaultValue: 60);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('things in both looks', () async {
    final f = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (f.existsSync()) {
      await (FontLoader('S')
            ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
          .load();
    }
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final all = _ids.isEmpty
        ? roomObjects.skip(_from).take(_count).toList()
        : [for (final i in _ids.split(',')) ?roomObjectType(i)];
    const across = 6, s = _size;
    final down = (all.length / across).ceil();
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec)
      ..drawColor(const ui.Color(0xFF1E1E22), ui.BlendMode.src);
    for (final (i, t) in all.indexed) {
      final x = i % across * (s * 2 + 6.0), y = i ~/ across * (s + 18.0);
      for (final real in [false, true]) {
        final node = objectNode(t, realistic: real);
        final b = visibleBounds(node) ?? [0, 0, 0, 1, t.height, 1];
        final span =
            math.max(math.max(b[3] - b[0], b[5] - b[2]), b[4] - b[1]) * 1.2;
        final cam = Camera(yaw: _yaw / 100, pitch: -0.35, fov: 30, near: 0.02);
        cam.position =
            Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2) -
            cam.forward * (span / 2 / math.tan(15 * math.pi / 180));
        final scene = Scene(
          sky: 0xFF55565C,
          ambient: 0xFF6A6C74,
          sunDirection: Vector3(-0.3, -1, -0.5),
          sunColor: 0xFFE8E2D6,
          fogNear: 60,
          fogFar: 90,
        )..root.add(node);
        final p = await r.renderImage(
          scene,
          cam,
          RenderOptions.clean,
          width: s,
          height: s,
        );
        c.drawImage(p, ui.Offset(x + (real ? s : 0), y + 16), ui.Paint());
        r.clearCache();
      }
      final text = ui.ParagraphBuilder(
        ui.ParagraphStyle(fontFamily: 'S', fontSize: 11),
      )..addText(t.id);
      c.drawParagraph(
        text.build()..layout(const ui.ParagraphConstraints(width: 300)),
        ui.Offset(x + 2, y + 1),
      );
    }
    final img = await rec.endRecording().toImage(
      across * (s * 2 + 6),
      down * (s + 18),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/things_$_from.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 5)));
}

// The realistic style's objects large, one row each: the cartoon one, the
// realistic one from two sides, open (or in its other states), and in each
// colourway; all in the realistic look.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_objects_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=IDS=reStove,reBed (default: all of them)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/room_style');
const _ids = String.fromEnvironment('IDS');
const _s = int.fromEnvironment('SIZE', defaultValue: 320);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('realistic objects', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final all = [
      for (final t in roomObjects)
        if (t.isRealistic && (_ids.isEmpty || _ids.split(',').contains(t.id)))
          t,
    ];
    const across = 8;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec)
      ..drawColor(const ui.Color(0xFF1E1E22), ui.BlendMode.src);
    for (final (row, t) in all.indexed) {
      final old = t.versionOf == null ? null : roomObjectType(t.versionOf!);
      final states = [
        for (final v in t.tags.states)
          if (v != t.tags.startValue && v != 'locked' && v != 'empty') v,
      ];
      final shots = <(RoomObjectType, double, String?, String?)>[
        if (old != null) (old, 0.5, null, null),
        (t, 0.5, null, null),
        (t, -0.75, null, null),
        for (final v in states.take(2)) (t, 0.5, v, null),
        for (final w in colourwaysOf(t).skip(1)) (t, 0.5, null, w.id),
      ];
      for (final (i, (type, yaw, value, way)) in shots.take(across).indexed) {
        final node = objectNode(
          type,
          realistic: true,
          colourway: way,
          value: value,
          state: {'on': value != 'off', 'open': value == 'open'},
        );
        final b = visibleBounds(node)!;
        final span =
            math.max(math.max(b[3] - b[0], b[5] - b[2]), b[4] - b[1]) * 1.25;
        final cam = Camera(yaw: yaw, pitch: -0.3, fov: 30, near: 0.02);
        cam.position =
            Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2) -
            cam.forward * (span / 2 / math.tan(15 * math.pi / 180) + 0.3);
        final scene = Scene(
          sky: 0xFF4A4A50,
          ambient: 0xFF6A6C74,
          sunDirection: Vector3(-0.4, -1, -0.6),
          sunColor: 0xFFE8E2D6,
          fogNear: 60,
          fogFar: 90,
        )..root.add(node);
        final p = await r.renderImage(
          scene,
          cam,
          RenderOptions.clean,
          width: _s,
          height: _s,
        );
        c.drawImage(p, ui.Offset(i * (_s + 4.0), row * (_s + 4.0)), ui.Paint());
        r.clearCache();
      }
      var tris = 0;
      for (final p in t.shape().parts) {
        tris += p.mesh.triangleCount;
      }
      // ignore: avoid_print
      print('${t.id}: $tris triangles');
    }
    final img = await rec.endRecording().toImage(
      across * (_s + 4),
      all.length * (_s + 4),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/realistic_objects.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 8)));
}

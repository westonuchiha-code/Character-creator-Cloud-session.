// Pictures of the yard and the hall with all of it together
// (test/school_rooms.dart): the exported file, PS1 and realistic.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/school_rooms_sheet_test.dart --dart-define=OUT=some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/school_rooms.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

const _views = <(List<double>, List<double>)>[
  ([5.6, 3.4, 6.2], [-2.5, 2.4, -6]),
  ([-6.3, 5.7, -5.4], [7.4, 2.0, 0.5]),
  ([-1.0, 2.0, -3.6], [-7.4, 2.4, -4.6]),
  ([4.5, 7.5, -6.6], [-4, 0.5, 6.5]),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  test('sheet', () async {
    const w = 640, h = 400;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    var row = 0;
    for (final yard in [true, false]) {
      final d = schoolRoom(yard: yard);
      final view = await instantiateRoom(buildRoomModel(d));
      final real = await instantiateRoom(
        buildRoomModel(d.copyWith(style: RoomStyle.realistic)),
      );
      for (final (v, options) in [
        (view, RenderOptions()),
        (real, RenderOptions.clean),
      ]) {
        final (ambient, sun) = outdoorLight(d);
        final s = Scene(
          sky: 0xFF101014,
          ambient: ambient,
          sunDirection: roomSunDirection,
          sunColor: sun,
          fogNear: 60,
          fogFar: 90,
        );
        if (d.hasSky) roomSkyOn(s, d);
        s.root.add(v.root);
        s.lights.addAll(v.lights);
        for (final (i, (from, to)) in _views.indexed) {
          final a = Vector3(from[0], from[1], from[2]);
          final to3 = Vector3(to[0], to[1], to[2]) - a;
          v.skyAt(a, options.drawDistance);
          final img = await GpuRenderer().renderImage(
            s,
            Camera(
              yaw: math.atan2(-to3.x, -to3.z),
              pitch: math.asin(to3.y / to3.length),
              fov: 62,
              near: 0.05,
            )..position = a,
            options,
            width: w,
            height: h,
          );
          canvas.drawImage(
            img,
            ui.Offset((i * w).toDouble(), (row * h).toDouble()),
            ui.Paint(),
          );
        }
        row++;
      }
    }
    final img = await rec.endRecording().toImage(w * _views.length, h * row);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/school_rooms.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}

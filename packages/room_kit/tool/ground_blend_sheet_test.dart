// Where painted grounds meet, read back from the exported .glb and drawn
// as a game draws it: a mountain track from a driver's height, close to
// the ground and from over it, at each time of day, in the PS1 look and
// the clean one. Each view is a picture of its own (to lay beside
// another version's).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/ground_blend_sheet_test.dart --dart-define=OUT=dir
//   (--dart-define=TIMES=day,night)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/track_areas.dart';

const _out = String.fromEnvironment('OUT');
const _times = String.fromEnvironment('TIMES', defaultValue: 'day,dusk,night');

/// Where the camera is ([x], [z], metres over the ground), its turn and
/// pitch (degrees).
const _views = {
  'drive': (0.0, 86.0, 1.3, 86.0, -4.0),
  'verge': (8.0, 12.0, 1.6, 10.0, -14.0),
  'close': (12.0, 1.0, 1.5, 0.0, -45.0),
  'over': (-60.0, 60.0, 32.0, 40.0, -30.0),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  for (final time in _times.split(',')) {
    test('where grounds meet, $time', () async {
      if (_out.isEmpty) return;
      Directory(_out).createSync(recursive: true);
      final d = withTimeOfDay(switchbackTrack(), DayTime.values.byName(time));
      final root = (await loadGltfModel(exportRoomGlb(d), name: 'track')).node;
      Node? sky;
      void find(Node n) {
        if (n.name == skyNode) sky = n;
        n.children.forEach(find);
      }

      find(root);
      final (near, far) = roomFogRange(d);
      final scene = Scene(sky: d.sky, fogNear: near, fogFar: far);
      roomSkyOn(scene, d);
      scene.root.add(root);
      for (final MapEntry(key: name, value: (x, z, up, turn, pitch))
          in _views.entries) {
        final eye = Vector3(x, groundHeight(d, x, z) + up, z);
        final cam = Camera(
          yaw: turn * math.pi / 180,
          pitch: pitch * math.pi / 180,
          fov: 60,
          near: 0.1,
        )..position = eye;
        sky
          ?..position = eye.clone()
          ..scale = Vector3.all(far * skyDomeFar / skyRadius(d));
        for (final (look, o) in [
          ('ps1', const RenderOptions()),
          ('clean', RenderOptions.clean),
        ]) {
          final r = GpuRenderer();
          final im = await r.renderImage(
            scene,
            cam,
            o.copyWith(drawDistance: far),
            width: 960,
            height: 540,
          );
          final png = await im.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/${name}_${time}_$look.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
      }
    }, timeout: Timeout.none);
  }
}

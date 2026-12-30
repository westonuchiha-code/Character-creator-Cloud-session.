// The open sea past an area's edge (sea_build.dart), read back from the
// exported .glb and drawn as a game draws it: a small beach and a large
// coast, at each time of day, from eye height on the shore, from over it
// and from high up.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/sea_sheet_test.dart --dart-define=OUT=dir
//   (--dart-define=ONLY=small,large --dart-define=TIMES=day,night
//   --dart-define=PS1=true: the PS1 look; else clean;
//   --dart-define=WEATHER=snow, wet or ice; ONLY=world: 500 m across)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/sea_areas.dart';

const _out = String.fromEnvironment('OUT');
const _only = String.fromEnvironment('ONLY');
const _times = String.fromEnvironment('TIMES', defaultValue: 'day,dusk,night');
const _weather = String.fromEnvironment('WEATHER');
const _ps1 = bool.fromEnvironment('PS1');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  const w = 800, h = 450;
  for (final MapEntry(key: name, value: base) in {
    ...seaAreas,
    if (_only.contains('world')) 'world': seaWorld,
  }.entries) {
    if (_only.isNotEmpty && !_only.split(',').contains(name)) continue;
    test('sea sheet: $name', () async {
      if (_out.isEmpty) return;
      Directory(_out).createSync(recursive: true);
      final times = _times.split(',');
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      final views = seaViews[name]!;
      for (final (row, t) in times.indexed) {
        final fair = withTimeOfDay(base(), DayTime.values.byName(t));
        final d = switch (_weather) {
          'snow' => fair.copyWith(snow: 0.6),
          'wet' => fair.copyWith(wet: 0.8),
          'ice' => fair.copyWith(
            snow: 0.6,
            waters: [for (final w in fair.waters) w.copyWith(frozen: true)],
          ),
          _ => fair,
        };
        final root = (await loadGltfModel(exportRoomGlb(d), name: name)).node;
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
        for (final (col, (eye, turn, pitch)) in views.indexed) {
          final cam = Camera(
            yaw: turn * math.pi / 180,
            pitch: pitch * math.pi / 180,
            fov: 60,
            near: 0.1,
          )..position = eye.clone();
          final r = skyRadius(d);
          sky!
            ..position = eye.clone()
            ..scale = Vector3.all(far * skyDomeFar / r);
          final look = _ps1 ? const RenderOptions() : RenderOptions.clean;
          final im = await GpuRenderer().renderImage(
            scene,
            cam,
            look.copyWith(drawDistance: far),
            width: w,
            height: h,
          );
          canvas.drawImage(
            im,
            ui.Offset(col * (w + 6.0), row * (h + 6.0)),
            ui.Paint(),
          );
        }
      }
      final img = await rec.endRecording().toImage(
        views.length * (w + 6) - 6,
        times.length * (h + 6) - 6,
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/sea_$name$_weather${_ps1 ? '_ps1' : ''}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }, timeout: Timeout.none);
  }
}

// The far backdrops round outdoor areas (area_backdrop_build.dart), as
// a game sees them: from eye height inside the area looking out, and
// from a high camera looking down across it. One sheet per backdrop
// kind (and the mountains under snow).
//
//   flutter test tool/backdrop_sheet_test.dart --dart-define=OUT=/some/dir
//   (--dart-define=TAG=before names the files <kind>_before.png;
//   --dart-define=ONLY=mountains,skyline draws only those)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/backdrop');
  const tag = String.fromEnvironment('TAG');
  const only = String.fromEnvironment('ONLY');
  final subjects = <(String, RoomDesign)>[
    ('mountains', forestSample),
    (
      'mountains_snow',
      const RoomDesign(
        name: 'Snowfield',
        width: 80,
        depth: 80,
        floor: 'grass',
        outdoor: true,
        snow: 0.6,
        backdrop: AreaBackdrop.mountains,
      ),
    ),
    ('mountains_night', withTimeOfDay(forestSample, DayTime.night)),
    (
      'skyline',
      roomSamples.firstWhere((d) => d.backdrop == AreaBackdrop.skyline),
    ),
    ('harbour', industrialSample),
    ('hills', roadSample),
    ('wooded', trackSample),
  ];
  for (final (name, d) in subjects) {
    if (only.isNotEmpty && !only.split(',').contains(name)) continue;
    test('backdrop sheet: $name', () async {
      Directory(out).createSync(recursive: true);
      const cw = 640.0, ch = 400.0, ratio = 1.5;
      final renderer = Renderer();
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      canvas.scale(ratio);
      final hi = d.terrain?.span.$2 ?? 0;
      final views = <(Camera, RenderOptions)>[
        for (final yaw in [0.0, 1.57, 3.14, 4.71])
          (
            Camera(yaw: yaw, pitch: 0.06, fov: 55, near: 0.1)
              ..position = Vector3(0, hi + 6, 0),
            RenderOptions.clean,
          ),
        for (final (yaw, pitch, up) in [(0.5, -0.35, 40.0), (2.6, -0.6, 70.0)])
          (
            Camera(yaw: yaw, pitch: pitch, fov: 55, near: 0.1)
              ..position = Vector3(0, hi + up, 0),
            RenderOptions.clean,
          ),
      ];
      // (Built once; seeing as far as the Room Creator does: its fog's
      // end.)
      final view = await instantiateRoom(buildRoomModel(d));
      final (near, far) = roomFogRange(d);
      for (final (v, (cam, clean)) in views.indexed) {
        final look = clean.drawDistance >= far
            ? clean
            : clean.copyWith(drawDistance: far);
        view.cutaway(cam.forward);
        view.skyAt(cam.position, look.drawDistance);
        final scene = Scene(
          sky: d.sky,
          ambient: 0xFF6A6C74,
          sunDirection: Vector3(-0.3, -1, -0.5),
          sunColor: 0xFFE8E2D6,
          fogNear: near,
          fogFar: far,
        )..root.add(view.root);
        view.light(scene);
        canvas.save();
        canvas.translate((v % 2) * cw, (v ~/ 2) * ch);
        canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cw, ch));
        renderer.paint(
          canvas,
          const ui.Size(cw, ch),
          scene,
          cam,
          look,
          pixelRatio: ratio,
        );
        canvas.restore();
        renderer.clearCache();
      }
      view.dispose();
      final img = await rec.endRecording().toImage(
        (cw * 2 * ratio).round(),
        (ch * 3 * ratio).round(),
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name${tag.isEmpty ? '' : '_$tag'}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }, timeout: Timeout.none);
  }
}

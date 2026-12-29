// Pictures of the moving platforms (room_kit's platforms.dart).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/platform_sheet_test.dart --dart-define=OUT=/some/dir
//
// platforms_made.png: what each is made of, in the four finishes, from
// above and from below. platforms_kinds.png: each kind at five moments.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/platforms');
const cell = 480;

typedef Shot = (String, ui.Image);

Future<ui.Image> _shoot(
  Node root,
  Vector3 eye,
  Vector3 at, {
  List<PointLight> lights = const [],
}) {
  final s = Scene(
    sky: 0xFF2A2E3E,
    ambient: roomAmbient,
    sunColor: roomSunColour,
    sunDirection: roomSunDirection.clone(),
  )..root.add(root);
  s.lights.addAll(lights);
  final way = (at - eye)..normalize();
  final cam = Camera(
    position: eye,
    yaw: math.atan2(-way.x, -way.z),
    pitch: math.asin(way.y),
    fov: 45,
  );
  return GpuRenderer().renderImage(
    s,
    cam,
    const RenderOptions(fog: false),
    width: cell,
    height: cell,
  );
}

Future<void> _sheet(String name, List<Shot> shots, int across) async {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  const label = 30;
  for (final (i, (text, img)) in shots.indexed) {
    final x = (i % across) * cell.toDouble();
    final y = (i ~/ across) * (cell + label).toDouble();
    c.drawImage(img, ui.Offset(x, y + label), ui.Paint());
    final p =
        (ui.ParagraphBuilder(
                ui.ParagraphStyle(fontSize: 18, fontFamily: 'Barlow'),
              )
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF)))
              ..addText(text))
            .build()
          ..layout(ui.ParagraphConstraints(width: cell - 10.0));
    c.drawParagraph(p, ui.Offset(x + 8, y + 3));
  }
  final rows = (shots.length / across).ceil();
  final img = await rec.endRecording().toImage(
    cell * across,
    rows * (cell + label),
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  setUpAll(() async {
    await GpuRenderer.prepare();
    await ui.loadFontFromList(
      File('assets/fonts/Barlow-600.ttf').readAsBytesSync(),
      fontFamily: 'Barlow',
    );
  });

  test('made', () async {
    final shots = <Shot>[];
    for (final made in PlatformMade.values) {
      for (var l = 0; l < 4; l++) {
        final p = RoomPlatform.of(made, l == 3 ? PlatformKind.swing : null)
            .copyWith(
              width: l == 1 ? 6 : 4,
              motion: l == 3 ? PlatformMotion.of(PlatformKind.swing) : null,
            )
            .tidied();
        Node n() => objectNode(
          platformObjectType(p.typeId)!,
          state: {'on': true, ...lookFlags(l)},
          value: 'on',
        );
        shots.add((
          '${made.label}, ${workingLooks[l]}',
          await _shoot(n(), Vector3(2.4, 3.2, 3.6), Vector3(0, 0.9, 0)),
        ));
      }
      final p = RoomPlatform.of(
        made,
        PlatformKind.crush,
      ).copyWith(top: 1.6, width: 3, depth: 3);
      shots.add((
        '${made.label}, a crusher from below',
        await _shoot(
          objectNode(
            platformObjectType(p.typeId)!,
            state: {'on': true},
            value: 'on',
          ),
          Vector3(2.4, 0.3, 3.2),
          Vector3(0, 1.1, 0),
        ),
      ));
    }
    await _sheet('platforms_made', shots, 5);
  }, timeout: Timeout.none);
}

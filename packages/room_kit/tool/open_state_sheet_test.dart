// Review sheet of what opens and shuts (gates, doors, hatches): each set
// to `open` as the room draws it, and its .glb, saved open, read back.
//
//   flutter test tool/open_state_sheet_test.dart --dart-define=OUT=/some/dir
//   (writes open_states.png)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _bg = 0xFF8C8C90, _cell = 400.0;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'sheets');
  test('open states sheet', () async {
    final f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (f.existsSync()) {
      await (FontLoader('Inter')
            ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
          .load();
    }
    final types = [
      for (final t in roomObjects)
        if (t.tags.container == null &&
            t.shape().moving.values.any(
              (m) => (m.info['at'] as Map?)?.containsKey('open') ?? false,
            ))
          t,
    ];
    final rec = ui.PictureRecorder();
    final w = _cell * types.length, h = _cell * 3;
    final c = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(_bg),
      );
    final renderer = Renderer();
    for (final (i, t) in types.indexed) {
      RoomDesign room(String s) {
        final (d, why) = placeObject(
          const RoomDesign(name: 'Open', width: 8, depth: 8, height: 4.4),
          t.id,
          3,
          3,
          0,
          id: 'it',
        );
        if (d == null) fail('${t.id}: $why');
        return d.withObject(d.object('it')!.withValue(s));
      }

      for (final (row, (label, s, file)) in const [
        ('set to closed', 'closed', false),
        ('set to open', 'open', false),
        ('set to open, its .glb', 'open', true),
      ].indexed) {
        final d = room(s);
        final Node root;
        if (file) {
          root = (await loadGltfModel(exportRoomGlb(d))).node;
        } else {
          root = (await instantiateRoom(buildRoomModel(d))).root;
        }
        void hide(Node n) {
          if (RegExp('^(wall_|stub_|ceiling)').hasMatch(n.name)) {
            n.visible = false;
          }
          n.children.forEach(hide);
        }

        hide(root);
        final scene = Scene(
          sky: _bg,
          ambient: roomAmbient,
          sunDirection: roomSunDirection,
          sunColor: roomSunColour,
          fogNear: 60,
          fogFar: 90,
        )..root.add(root);
        final cam = Camera(yaw: 0.5, pitch: -0.3, fov: 40, near: 0.05);
        cam.position =
            Vector3(0, t.id == 'dwHatch' ? 0.3 : 1.7, 0) -
            cam.forward * (t.id == 'dwHatch' ? 3.2 : 7.6);
        c
          ..save()
          ..translate(i * _cell, row * _cell)
          ..clipRect(const ui.Rect.fromLTWH(0, 0, _cell - 4, _cell - 4));
        renderer.paint(
          c,
          const ui.Size(_cell - 4, _cell - 4),
          scene,
          cam,
          RenderOptions.clean,
        );
        final p =
            (ui.ParagraphBuilder(
                    ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 17),
                  )
                  ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF)))
                  ..addText('${t.label}: $label'))
                .build()
              ..layout(const ui.ParagraphConstraints(width: _cell));
        c
          ..drawParagraph(p, const ui.Offset(10, 8))
          ..restore();
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/open_states.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 5)));
}

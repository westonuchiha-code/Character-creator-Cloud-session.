// Review sheet of the shadow in the .glb of what moves (EXPORTS.md,
// Shadows under what moves): each thing read back from its file with its
// shadow shown, from the corner, and its shadow alone from above.
//
//   flutter test tool/ground_shadow_sheet_test.dart --dart-define=OUT=/some/dir
//   (writes ground_shadow_<kind>.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show glbMeshBox;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/ground_shadow_things.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  for (final MapEntry(key: kind, value: things)
      in groundShadowThings().entries) {
    test(kind, () async {
      const cw = 260.0, ch = 230.0, cols = 9;
      final lines = (things.length / cols).ceil();
      final w = cw * math.min(cols, things.length), h = lines * 2 * ch;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      final renderer = Renderer();
      for (final (i, t) in things.indexed) {
        final glb = t.glb();
        final box = glbMeshBox(glb);
        final big = [
          box.max[0] - box.min[0],
          box.max[1] - box.min[1],
          box.max[2] - box.min[2],
        ].reduce(math.max);
        final file = (await loadGltfModel(glb, name: 'file')).node;
        Node? shadow, beside;
        void find(Node n) {
          for (final c in n.children) {
            if (c.name.endsWith('_shadow')) {
              (shadow, beside) = (c, n);
              return;
            }
            find(c);
          }
        }

        find(file);
        shadow!.visible = true;
        for (final alone in const [false, true]) {
          if (alone) {
            for (final n in beside!.children) {
              n.visible = n == shadow;
            }
          }
          final scene =
              Scene(
                  sky: 0xFF8C8C90,
                  fogNear: 900,
                  fogFar: 1000,
                  ambient: 0xFFB0B0B0,
                  sunDirection: Vector3(-0.5, -1, -0.45),
                )
                ..root.add(
                  Node(
                    name: 'floor',
                    mesh: planeMesh(300, 300, split: 30),
                    material: Surface(
                      color: 0xFF9A9A9E,
                      lit: false,
                      fogged: false,
                    ),
                    layer: -1,
                  ),
                )
                ..root.add(file);
          const fov = 20.0;
          final cam = Camera(
            yaw: alone ? 0 : -2.4,
            pitch: alone ? -1.55 : -0.45,
            fov: fov,
            near: 0.1,
          );
          final see = alone ? big + 1.4 : big * 1.15 + 0.5;
          cam.position =
              Vector3(0, alone ? 0 : (box.max[1]) * 0.4, 0) -
              cam.forward * (see / 2 / math.tan(fov / 2 * math.pi / 180));
          canvas
            ..save()
            ..translate(i % cols * cw, (i ~/ cols * 2 + (alone ? 1 : 0)) * ch)
            ..clipRect(const ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
          renderer.paint(
            canvas,
            const ui.Size(cw - 2, ch - 2),
            scene,
            cam,
            const RenderOptions(fog: false, drawDistance: 900),
          );
          canvas.restore();
          renderer.clearCache();
          scene.root.children.clear();
        }
      }
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/ground_shadow_${kind.replaceAll(' ', '_')}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}

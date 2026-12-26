// A texture first drawn by a frame of a widget test (inside the test's
// fake clock) and then wanted by a picture taken in real time
// (`tester.runAsync`), on the graphics card (`flutter test
// --enable-impeller --enable-flutter-gpu`): the picture comes. (The
// card's copy of a texture was a job on the clock of whoever drew it
// first; under a widget test that clock never runs, and a picture
// waiting for the copy waited for ever.)
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a picture after a frame drew its textures', (tester) async {
    late ui.Image texture;
    await tester.runAsync(() async {
      await GpuRenderer.prepare();
      final px = Uint32List(16 * 16);
      for (var i = 0; i < px.length; i++) {
        px[i] = (i ~/ 16 + i) & 1 == 0 ? 0xFFFF2020 : 0xFF20FF20;
      }
      texture = await imageFromArgb(px, 16, 16);
    });
    final scene = Scene(sky: 0xFF000000)
      ..root.add(
        Node(
          mesh: boxMesh(2, 2, 2),
          material: Surface(texture: texture, lit: false, fogged: false),
        ),
      );
    final cam = Camera(position: Vector3(0, 0, 5));
    // (The renderer made as a widget's state makes its own: while the
    // widget is built.)
    late GpuRenderer r;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          r = GpuRenderer();
          return const SizedBox();
        },
      ),
    );
    // A frame, as a widget's painter draws one: on the test's clock.
    for (final o in [const RenderOptions(), RenderOptions.clean]) {
      final rec = ui.PictureRecorder();
      r.paint(ui.Canvas(rec), const ui.Size(64, 64), scene, cam, o);
      rec.endRecording().dispose();
      await tester.pump(const Duration(milliseconds: 16));
    }
    // A picture, in real time.
    for (final o in [const RenderOptions(), RenderOptions.clean]) {
      final lit = await tester.runAsync(() async {
        final img = await r
            .renderImage(scene, cam, o, width: 64, height: 64)
            .timeout(const Duration(seconds: 20));
        final d = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        var n = 0;
        for (var i = 0; i < d.lengthInBytes; i += 4) {
          if (d.getUint8(i) + d.getUint8(i + 1) > 100) n++;
        }
        return n;
      });
      expect(lit, greaterThan(200), reason: 'the box is in the picture');
      expect(r.onGpu, GpuRenderer.available, reason: 'made on the card');
    }
  });

  // The same without a widget test: a renderer made on a clock that is
  // not running (a widget test's, between its pumps), its first picture
  // asked for in real time.
  test('a renderer made on a stopped clock still makes pictures', () async {
    await GpuRenderer.prepare();
    final held = <void Function()>[];
    final stopped = Zone.current.fork(
      specification: ZoneSpecification(
        scheduleMicrotask: (self, parent, zone, f) => held.add(f),
      ),
    );
    final r = stopped.run(GpuRenderer.new);
    final scene = Scene(sky: 0xFF000000)
      ..root.add(
        Node(
          mesh: boxMesh(2, 2, 2),
          material: Surface(color: 0xFFFF2020, lit: false, fogged: false),
        ),
      );
    final cam = Camera(position: Vector3(0, 0, 5));
    for (var i = 0; i < 2; i++) {
      final img = await r
          .renderImage(scene, cam, const RenderOptions(), width: 64, height: 64)
          .timeout(const Duration(seconds: 20));
      expect(img.width, 64);
      expect(r.onGpu, GpuRenderer.available);
    }
  });
}

// The road signs for review: one sheet a set, every sign with its name
// (`<object>.png`), and every set standing on its posts in 3D, from the
// front and behind and in the PS1 look (`standing.png`).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/road_sign_sheet_test.dart --dart-define=OUT=../../review/signs
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/signs');

void _label(ui.Canvas c, String s, double x, double y, double size, double w) {
  final p =
      (ui.ParagraphBuilder(
              ui.ParagraphStyle(
                fontFamily: 'Sheet',
                fontSize: size,
                textAlign: ui.TextAlign.center,
                maxLines: 2,
              ),
            )
            ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF202024)))
            ..addText(s))
          .build()
        ..layout(ui.ParagraphConstraints(width: w));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _save(ui.Image img, String name) async {
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(out).createSync(recursive: true);
  File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  setUpAll(() async {
    const paths = [
      '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
      '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf',
    ];
    final f = paths.map(File.new).where((f) => f.existsSync()).firstOrNull;
    if (f != null) {
      await ui.loadFontFromList(f.readAsBytesSync(), fontFamily: 'Sheet');
    }
  });

  test('flat', () async {
    for (final set in roadSignSets) {
      final wide = set.signs.every((s) => s.plate.w > 1.05);
      final cols = wide ? 4 : 9;
      final cw = wide ? 330.0 : 150.0, ch = wide ? 220.0 : 190.0;
      final rows = (set.signs.length / cols).ceil();
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawColor(const ui.Color(0xFFC4CCD0), ui.BlendMode.src);
      _label(c, set.label, 0, 10, 24, cols * cw);
      for (final (i, s) in set.signs.indexed) {
        final x = (i % cols + 0.5) * cw, y = 50 + (i ~/ cols) * ch;
        final t = roomTexture(set.texture(s))!;
        final img = await _image(t.pixels, t.w, t.h);
        final k = math.min((cw - 24) / t.w, (ch - 60) / t.h);
        final u = math.min(t.w, t.h) / 2 * k;
        final mid = y + (ch - 50) / 2;
        final path = ui.Path()
          ..addPolygon([
            for (final (px, py) in s.plate.outline())
              ui.Offset(x + px * u, mid - py * u),
          ], true);
        c
          ..save()
          ..clipPath(path)
          ..drawImageRect(
            img,
            ui.Rect.fromLTWH(0, 0, t.w * 1.0, t.h * 1.0),
            ui.Rect.fromCenter(
              center: ui.Offset(x, mid),
              width: t.w * k,
              height: t.h * k,
            ),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          )
          ..restore();
        _label(c, s.label, x - cw / 2 + 4, y + ch - 48, 12, cw - 8);
      }
      await _save(
        await rec.endRecording().toImage(
          (cols * cw).round(),
          (50 + rows * ch).round(),
        ),
        set.object,
      );
    }
  });

  test('standing', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    const w = 440, h = 420;
    final r = GpuRenderer();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (row, set) in roadSignSets.indexed) {
      final t = roomObjectType(set.object)!;
      final n = set.signs.length;
      for (final (i, (l, yaw, way, look)) in [
        (0, 0.4, 0, RenderOptions.clean),
        (n ~/ 3, 0.0, 0, RenderOptions.clean),
        (n ~/ 2, 3.6, 0, RenderOptions.clean),
        (n - 1, 0.5, 2, const RenderOptions()),
        (n * 2 ~/ 3, 0.5, 4, RenderOptions.clean),
      ].indexed) {
        final node = objectNode(
          t,
          state: lookFlags(l),
          colourway: colourwaysOf(t)[way].id,
        );
        final b = visibleBounds(node)!;
        final scene =
            Scene(
                sky: 0xFF8FB4CC,
                ambient: 0xFFA0A2AC,
                sunDirection: Vector3(-0.3, -1, -0.5),
                sunColor: 0xFFF0E8DA,
                fogNear: 60,
                fogFar: 90,
              )
              ..root.add(
                Node(
                  mesh: planeMesh(30, 30),
                  material: Surface(color: 0xFF6A7070, lit: false),
                  layer: -2,
                ),
              )
              ..root.add(node);
        final img = await r.renderImage(
          scene,
          flushCamera(b, yaw, -0.02),
          look,
          width: w,
          height: h,
        );
        canvas.drawImage(
          img,
          ui.Offset(i * w.toDouble(), row * h.toDouble()),
          ui.Paint(),
        );
      }
    }
    await _save(
      await rec.endRecording().toImage(w * 5, h * roadSignSets.length),
      'standing',
    );
  }, timeout: const Timeout(Duration(minutes: 5)));
}

Future<ui.Image> _image(Uint32List px, int w, int h) async {
  final b = Uint8List(w * h * 4);
  for (var i = 0; i < px.length; i++) {
    b[i * 4] = px[i] >> 16 & 255;
    b[i * 4 + 1] = px[i] >> 8 & 255;
    b[i * 4 + 2] = px[i] & 255;
    b[i * 4 + 3] = 255;
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(b);
  final d = ui.ImageDescriptor.raw(
    buffer,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  return (await (await d.instantiateCodec()).getNextFrame()).image;
}

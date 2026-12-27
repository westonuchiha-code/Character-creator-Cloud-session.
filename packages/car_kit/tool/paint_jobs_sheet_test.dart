// Review sheets for the show paint jobs (paint_jobs.dart), drawn with
// engine3d's renderer in the PS1 look.
//
//   flutter test tool/paint_jobs_sheet_test.dart --dart-define=OUT=/dir
//     MODE=jobs    every paint job, numbered, on a body it suits
//     MODE=bodies  every paint job on all nine bodies
//     MODE=kits    the same, with body kits fitted
//     JOBS=1-5     only those numbers
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bg = 0xFF2A2D36, _floor = 0xFF4A4D56;

/// The body each paint job is shown on (in the jobs' order).
const _on = [
  'keiVan', 'tallWagon', 'microVan', 'gullwingCoupe', 'kei4x4', //
  'hotHatch', 'microVan', 'keiTruck', 'tallWagon', 'gullwingCoupe',
  'tallWagon', 'kei4x4', 'roadster', 'retroCoupe', 'hotHatch',
  'retroCoupe', 'microVan', 'keiTruck', 'roadster',
];

/// Kits to try them over: bumpers, arches, skirts and wings that are
/// painted with the body.
const kits = [
  {'bumperF': 'aero', 'bumperR': 'diffuser', 'overfenders': 'box'},
  {'bumperF': 'lip', 'skirts': 'aero', 'wing': 'ducktail'},
];

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y,
  double size, [
  int color = 0xFFF2F2F4,
]) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
        ..addText(s);
  c.drawParagraph(
    pb.build()..layout(const ui.ParagraphConstraints(width: 1400)),
    ui.Offset(x, y),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const on = String.fromEnvironment('BODY');
  const mode = String.fromEnvironment('MODE', defaultValue: 'jobs');
  const pick = String.fromEnvironment('JOBS', defaultValue: '1-19');

  test('paint job sheets', () async {
    final font = FontLoader('Inter');
    for (final path in [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      'C:/Windows/Fonts/arial.ttf',
    ]) {
      if (File(path).existsSync()) {
        font.addFont(
          Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
        );
      }
    }
    await font.load();
    Directory(out).createSync(recursive: true);
    final from = int.parse(pick.split('-').first);
    final to = int.parse(pick.split('-').last);
    final renderer = Renderer();
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(200, 200, split: 20),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -2,
    );

    Future<void> car(
      ui.Canvas canvas,
      CarColorway look,
      String body,
      List<String> views,
      double x,
      double y,
      double w,
      double h,
      Map<String, String> more,
    ) async {
      final c = await instantiateCar(
        buildCarModel(
          CarKit.repair(
            look
                .applyTo(CarDesign(parts: {'body': body}))
                .copyWith(parts: {'body': body, ...look.parts, ...more}),
          ),
        ),
      );
      final m = c.model;
      final mid = Vector3(0, m.body.height * 0.44 + m.lift, 0);
      const q = math.pi / 4;
      for (final (i, view) in views.indexed) {
        final (yaw, pitch, span) = switch (view) {
          'rear' => (-q, -0.3, 2.75),
          'top' => (q * 0.6, -0.95, 3.0),
          'side' => (0.0, -0.07, 2.65),
          'front' => (math.pi / 2 - 0.35, -0.2, 2.75),
          _ => (q, -0.3, 2.65),
        };
        final scene =
            Scene(
                sky: _bg,
                fogNear: 150,
                fogFar: 200,
                ambient: 0xFF9098A0,
                sunDirection: Vector3(-0.5, -1, -0.45),
              )
              ..root.add(floor)
              ..root.add(c.root);
        const fov = 14.0;
        final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.1);
        cam.position =
            mid - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
        canvas.save();
        canvas.translate(x + i * w, y);
        canvas.clipRect(ui.Rect.fromLTWH(0, 0, w - 2, h - 2));
        renderer.paint(
          canvas,
          ui.Size(w - 2, h - 2),
          scene,
          cam,
          const RenderOptions(fog: false),
        );
        canvas.restore();
      }
      renderer.clearCache();
      c.dispose();
    }

    final jobs = [
      for (final (i, l) in paintJobLooks.indexed)
        if (i + 1 >= from && i + 1 <= to) (i + 1, l),
    ];
    String title(CarColorway l) =>
        Livery.values.byName(l.parts['livery']!).label;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final double w, h;
    if (mode == 'jobs') {
      const big = String.fromEnvironment('BIG') == '' ? 1.0 : 1.9;
      const cw = 420.0 * big, ch = 300.0 * big, top = 30.0;
      w = cw * 4;
      h = jobs.length * (ch + top);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(_bg),
      );
      for (final (r, (n, l)) in jobs.indexed) {
        final y = r * (ch + top);
        final body = carBody(on.isEmpty ? _on[n - 1] : on)!;
        _text(
          canvas,
          '$n. ${title(l)}  (${l.label}, on ${body.label})',
          10,
          y + 4,
          18,
        );
        await car(
          canvas,
          l,
          body.id,
          ['', 'side', 'front', 'rear'],
          0,
          y + top,
          cw,
          ch,
          const {},
        );
      }
    } else {
      const cw = 300.0, ch = 210.0, top = 24.0;
      const views = [
        '',
        'side',
        'rear',
        'top',
        '',
        'side',
        'front',
        'rear',
        '',
      ];
      w = cw * carBodies.length;
      h = jobs.length * (ch + top);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(_bg),
      );
      for (final (r, (n, l)) in jobs.indexed) {
        final y = r * (ch + top);
        _text(canvas, '$n. ${title(l)}', 10, y + 3, 15);
        for (final (i, b) in carBodies.indexed) {
          await car(
            canvas,
            l,
            b.id,
            [views[(i + n) % views.length]],
            i * cw,
            y + top,
            cw,
            ch,
            mode == 'kits' ? kits[(i + n) % kits.length] : const {},
          );
          _text(canvas, b.label, i * cw + 6, y + top + 2, 11, 0xFFB8BAC4);
        }
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/paint_jobs_${mode}_$pick.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 40)));
}

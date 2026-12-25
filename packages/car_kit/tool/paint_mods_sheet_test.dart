// Review sheets for the paint and livery work of the car-culture list
// (new finishes, paint patterns, race numbers and boards, script and
// signwriting, patina, wraps), each on all nine bodies, drawn with
// engine3d's renderer in the PS1 look. A sheet is rows of nine cars: one
// row per option, one column per body.
//
//   flutter test tool/paint_mods_sheet_test.dart --dart-define=OUT=/some/dir
//   (SHEET=<name> draws only that sheet; VIEW=side|rear|top|front turns
//   every car that way.)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'paint_mods_rows.dart';

const _bg = 0xFF2A2D36, _floor = 0xFF4A4D56;

double _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  int color = 0xFFF2F2F4,
  double width = 1900,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
        ..addText(s);
  final p = pb.build()..layout(ui.ParagraphConstraints(width: width));
  c.drawParagraph(p, ui.Offset(x, y));
  return p.height;
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

final _portraits = <String, CarPicture>{};

/// A head-and-shoulders portrait of the cast's character [name], happy,
/// as a wrap's picture (the creator's portrait camera).
Future<CarPicture> _portrait(Renderer r, String name) async {
  if (_portraits[name] case final p?) return p;
  final d = castDesigns.firstWhere((c) => c.name == name);
  final m = FacetModel.build(d.toSpec(), FacetLook.ps1);
  final c = await instantiateFacet(m);
  await c.setFaceState(FaceState.mood(Mood.joy));
  final s = m.spec;
  final h = s.height, head = s.head.height, chin = h - head;
  final scene = Scene(
    sky: 0x00000000,
    ambient: 0xFFB4B4B8,
    sunDirection: Vector3(0.45, -0.6, -0.66),
    sunColor: 0xFF5C5A54,
    fogNear: 50,
    fogFar: 90,
  )..root.add(c.root);
  final b = boundsOf(c.root);
  final top = b == null
      ? h + head * 0.12
      : (b[4] + head * 0.06).clamp(h + head * 0.12, h + head * 0.7);
  final bottom = chin - head * 0.62;
  const fov = 20.0;
  final cam = Camera(yaw: 0.22, pitch: -0.03, fov: fov);
  cam.position =
      Vector3(0, (top + bottom) / 2, 0) -
      cam.forward * ((top - bottom) / 2 / math.tan(fov / 2 * math.pi / 180));
  const size = 192;
  final img = await r.renderImage(
    scene,
    cam,
    FacetLook.ps1.render.copyWith(fog: false),
    width: size,
    height: size,
  );
  final bytes = (await img.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  ))!.buffer.asUint8List();
  img.dispose();
  r.clearCache();
  final pic = CarPicture.fromRgba(bytes, size, size);
  const dump = String.fromEnvironment('PORTRAITS');
  if (dump.isNotEmpty) {
    final rgba = Uint8List(pic.w * pic.h * 4);
    for (var i = 0; i < pic.px.length; i++) {
      final c = pic.px[i];
      rgba[i * 4] = c >> 16 & 255;
      rgba[i * 4 + 1] = c >> 8 & 255;
      rgba[i * 4 + 2] = c & 255;
      rgba[i * 4 + 3] = c >>> 24;
    }
    final buf = await ui.ImmutableBuffer.fromUint8List(rgba);
    final codec = await ui.ImageDescriptor.raw(
      buf,
      width: pic.w,
      height: pic.h,
      pixelFormat: ui.PixelFormat.rgba8888,
    ).instantiateCodec();
    final png = await (await codec.getNextFrame()).image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    File('$dump/portrait_$name.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }
  return _portraits[name] = pic;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const pick = String.fromEnvironment('SHEET');
  const turn = String.fromEnvironment('VIEW');

  test('paint and livery sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cw = 330.0, ch = 236.0, label = 20.0, title = 44.0;
    const ps1 = RenderOptions(fog: false);
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(200, 200, split: 20),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -2,
    );
    final renderer = Renderer();
    for (final sheet in paintModSheets) {
      if (pick.isNotEmpty && sheet.id != pick) continue;
      final bodies = carBodies;
      final w = cw * bodies.length;
      final h = 70.0 + sheet.rows.length * (title + label + ch) + 12;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(_bg),
      );
      _text(canvas, sheet.heading, 12, 10, size: 21);
      _text(canvas, sheet.intro, 12, 40, size: 13, width: w - 24);
      var y = 70.0;
      for (final row in sheet.rows) {
        _text(canvas, row.name, 12, y + 4, size: 17);
        _text(
          canvas,
          row.note,
          12,
          y + 26,
          size: 11.5,
          color: 0xFFB8BAC4,
          width: w - 24,
        );
        y += title;
        for (final (i, b) in bodies.indexed) {
          final x = i * cw;
          final view = turn.isNotEmpty ? turn : row.viewFor(i);
          final design = CarKit.repair(
            CarDesign(
              parts: {'body': b.id, 'twoTone': 'mono', ...row.parts},
              colors: row.colorsFor(i),
              texts: row.texts,
              pictures: {
                if (row.people.isNotEmpty)
                  'wrap': await _portrait(
                    renderer,
                    row.people[i % row.people.length],
                  ),
              },
            ),
          );
          final c = await instantiateCar(buildCarModel(design));
          final m = c.model;
          _text(canvas, b.label, x + 8, y + 2, size: 11, color: 0xFFD0D2DA);
          final lift = m.lift;
          const q = math.pi / 4;
          final mid = Vector3(0, m.body.height * 0.42 + lift, 0);
          final (yaw, pitch, span) = switch (view) {
            'rear' => (-q, -0.3, 3.9),
            'rearLeft' => (-3 * q, -0.3, 3.9),
            'left' => (3 * q, -0.3, 3.9),
            'top' => (q * 0.6, -0.95, 4.0),
            'side' => (0.0, -0.07, 3.9),
            'sideLeft' => (math.pi, -0.07, 3.9),
            'front' => (math.pi / 2 - 0.3, -0.2, 3.3),
            _ => (q, -0.3, 3.9),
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
              mid -
              cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
          canvas.save();
          canvas.translate(x, y + label);
          canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
          renderer.paint(canvas, ui.Size(cw - 2, ch - 2), scene, cam, ps1);
          canvas.restore();
          renderer.clearCache();
          c.dispose();
        }
        y += label + ch;
      }
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/${sheet.id}.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}

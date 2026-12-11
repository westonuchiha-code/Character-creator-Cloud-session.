// Review sheets for the eyelids: every eye shape (and each pupil on the
// tall eye) from open to shut, close up, on Juno and Kei, front and
// three-quarter, PS1 and clean; and a sheet of the closed looks.
//
//   flutter test tool/eyelid_sheet_test.dart --dart-define=OUT=/some/dir
//       --dart-define=LOOKS=1   (also the closed-looks sheet)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' hide Channel;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const cell = 340.0, labelH = 30.0, headerH = 48.0, sideW = 120.0;
const grey = 0xFF8C8C90;

typedef Cell = (CharacterDesign, FacetLook, FaceState, double turn, String);

const clean = FacetLook.clean, ps1 = FacetLook.ps1;
const front = 0.0, quarter = 38.0;
const levels = [1.0, 0.75, 0.5, 0.25, 0.1, 0.0];

CharacterDesign face(CharacterDesign d, Map<String, Object?> over) =>
    d.copyWith(face: FaceDesign.fromJson({...d.face.toJson(), ...over}));

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 13,
  bool bold = false,
  double width = 330,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            fontFamily: 'Inter',
            fontSize: size,
            fontWeight: bold ? ui.FontWeight.w700 : ui.FontWeight.w400,
          ),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(ui.ParagraphConstraints(width: width));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> sheet(
  String path,
  String title,
  List<String> rowNames,
  List<List<Cell>> rows,
) async {
  final cols = rows.map((r) => r.length).reduce(math.max);
  final w = sideW + cell * cols, h = headerH + (cell + labelH) * rows.length;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(grey),
  );
  final r = Renderer();
  for (final (j, row) in rows.indexed) {
    final y = headerH + j * (cell + labelH);
    _text(canvas, rowNames[j], 8, y + cell / 2, bold: true, width: sideW - 12);
    for (final (i, (d, look, state, turn, label)) in row.indexed) {
      final spec = d.toSpec();
      final c = await buildFacet(spec, look: look);
      await c.setFaceState(state);
      c.root.rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        turn * math.pi / 180,
      );
      final scene = Scene(
        sky: grey,
        ambient: 0xFFB4B4B8,
        sunDirection: Vector3(0.45, -0.6, -0.66),
        sunColor: 0xFF5C5A54,
        fogNear: 50,
        fogFar: 90,
      )..root.add(c.root);
      final x = sideW + i * cell;
      canvas.save();
      canvas.translate(x, y);
      canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cell, cell));
      // (Close on the eyes.)
      final hy = spec.height - spec.head.height * 0.6;
      r.paint(
        canvas,
        const ui.Size(cell, cell),
        scene,
        Camera(position: Vector3(0, hy, 2.0), fov: 5.2),
        look.render.copyWith(fog: false),
      );
      canvas.restore();
      r.clearCache();
      _text(canvas, label, x + 4, y + cell + 4, size: 12);
      c.dispose();
    }
  }
  _text(canvas, title, 12, 10, size: 22, bold: true, width: 1400);
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
  // ignore: avoid_print
  print('-> $path');
}

/// Juno front clean, Juno 3/4 PS1, Kei front PS1, Kei 3/4 clean.
List<Cell> four(Map<String, Object?> over, FaceState state) => [
  (face(junoDesign, over), clean, state, front, 'Juno · front · clean'),
  (face(junoDesign, over), ps1, state, quarter, 'Juno · 3/4 · PS1'),
  (face(keiDesign, over), ps1, state, front, 'Kei · front · PS1'),
  (face(keiDesign, over), clean, state, quarter, 'Kei · 3/4 · clean'),
];

FaceState at(double open) => eyes(EyeState(open: open));

FaceState eyes(EyeState e) => FaceState.neutral.copyWith(eyeL: e, eyeR: e);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const looks = bool.fromEnvironment('LOOKS');
  setUpAll(() async {
    final l = FontLoader('Inter');
    for (final path in const [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      'C:/Windows/Fonts/segoeui.ttf',
      'C:/Windows/Fonts/arial.ttf',
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();
    Directory(out).createSync(recursive: true);
  });

  final shapes = [
    for (final s in ['tall', 'sharp', 'round'])
      (s, <String, Object?>{'eyes': s}),
    for (final e in faceEyeParts) (e.id, <String, Object?>{'eyes': e.id}),
    for (final p in pupilStyles)
      ('pupil-${p.id}', <String, Object?>{'eyes': 'tall', 'pupil': p.id}),
  ];

  test('open to shut', () async {
    for (final (i, (name, over)) in shapes.indexed) {
      await sheet(
        '$out/${(i + 1).toString().padLeft(2, '0')}_$name.png',
        'Eyelids: $name, open 1 to 0',
        [for (final o in levels) 'open\n$o'],
        [for (final o in levels) four(over, at(o))],
      );
    }
  }, timeout: const Timeout(Duration(minutes: 60)));

  test('closed looks', () async {
    if (!looks) return;
    final named = <(String, FaceState)>[
      ('sleep', eyes(EyeState.sleep)),
      ('hurt', eyes(EyeState.hurt)),
      (
        'wince',
        FaceState.neutral.copyWith(
          eyeL: EyeState.winceShut,
          eyeR: EyeState.winceSquint,
        ),
      ),
      ('drowsy', eyes(EyeState.drowsy)),
    ];
    final picks = ['tall', 'glossy80s', 'cel80s', 'wingLash'];
    await sheet(
      '$out/closed_looks.png',
      'Closed looks for animation (Juno front clean / Kei 3/4 PS1)',
      [for (final (n, _) in named) n],
      [
        for (final (_, st) in named)
          [
            for (final (k, e) in picks.indexed)
              (
                face(k.isEven ? junoDesign : keiDesign, {'eyes': e}),
                k.isEven ? clean : ps1,
                st,
                k.isEven ? front : quarter,
                '${k.isEven ? 'Juno' : 'Kei'} · $e',
              ),
          ],
      ],
    );
  }, timeout: const Timeout(Duration(minutes: 20)));
}

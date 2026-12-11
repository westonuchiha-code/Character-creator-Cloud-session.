import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' hide Channel;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const cell = 300.0, labelH = 40.0, headerH = 48.0, sideW = 210.0;
const grey = 0xFF8C8C90;

/// One head: whose, how drawn, what it feels, turned by [turn] degrees,
/// and its label.
typedef Cell = (CharacterDesign, FacetLook, FaceState?, double turn, String);

const clean = FacetLook.clean, ps1 = FacetLook.ps1;
const front = 0.0, quarter = 38.0;

CharacterDesign face(CharacterDesign d, Map<String, Object?> over) =>
    d.copyWith(face: FaceDesign.fromJson({...d.face.toJson(), ...over}));

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 13,
  bool bold = false,
  double width = 290,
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
    _text(canvas, rowNames[j], 8, y + 110, bold: true, width: sideW - 12);
    for (final (i, (d, look, state, turn, label)) in row.indexed) {
      expect(d.validate(), isEmpty, reason: label);
      final spec = d.toSpec();
      final c = await buildFacet(spec, look: look);
      if (state != null) await c.setFaceState(state);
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
      final hy = spec.height - spec.head.height * 0.5;
      r.paint(
        canvas,
        const ui.Size(cell, cell),
        scene,
        Camera(position: Vector3(0, hy, 2.0), fov: 10.5),
        look.render.copyWith(fog: false),
      );
      canvas.restore();
      r.clearCache();
      _text(canvas, label, x + 4, y + cell + 2, size: 12);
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

/// Juno and Kei, front and 3/4, in [over], feeling [state].
List<Cell> jk(Map<String, Object?> over, [FaceState? state, String? m]) => [
  (
    face(junoDesign, over),
    clean,
    state,
    front,
    'Juno · front · clean ${m ?? ''}',
  ),
  (face(junoDesign, over), ps1, state, quarter, 'Juno · 3/4 · PS1 ${m ?? ''}'),
  (face(keiDesign, over), ps1, state, front, 'Kei · front · PS1 ${m ?? ''}'),
  (
    face(keiDesign, over),
    clean,
    state,
    quarter,
    'Kei · 3/4 · clean ${m ?? ''}',
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const pass = int.fromEnvironment('PASS', defaultValue: 1);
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
  final moods = [
    (null, 'rest'),
    (FaceState.mood(Mood.joy), 'joy'),
    (FaceState.mood(Mood.anger), 'anger'),
    (faceStateOf(FacetFace.blink), 'blink'),
  ];

  test(
    'pass 1: one eye',
    () async {
      await sheet(
        '$out/progress_1.png',
        'Eye layout: One centred (brow centred / meeting)',
        [
          for (final b in ['centred', 'meeting'])
            for (final (_, m) in moods.take(3)) 'One · $b brow\n$m',
        ],
        [
          for (final b in ['centred', 'meeting'])
            for (final (st, m) in moods.take(3))
              jk({'eyeLayout': 'one', 'monoBrow': b}, st, m),
        ],
      );
    },
    skip: pass != 1,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'pass 2: three eyes',
    () async {
      final opts = <(Map<String, Object?>, String)>[
        ({'eyeLayout': 'three'}, 'same as pair'),
        (
          {
            'eyeLayout': 'three',
            'thirdEye': 'catEye',
            'thirdEyeColor': 0xFFD83A3A,
            'thirdPupil': 'slit',
          },
          'cat, red',
        ),
      ];
      await sheet(
        '$out/progress_2.png',
        'Eye layout: Three (third eye: own shape, colour, pupil)',
        [
          for (final (_, o) in opts)
            for (final (_, m) in moods) 'Three · $o\n$m',
        ],
        [
          for (final (over, _) in opts)
            for (final (st, m) in moods) jk(over, st, m),
        ],
      );
    },
    skip: pass != 2,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'pass 3: final',
    () async {
      const shapes = [
        'tall',
        'sharp',
        'round',
        'glossy80s',
        'catEye',
        'cel80s',
      ];
      final rows = <List<Cell>>[], names = <String>[];
      for (final layout in ['two', 'one', 'three']) {
        for (final e in shapes) {
          final over = {'eyeLayout': layout, 'eyes': e};
          names.add('$layout · $e');
          rows.add([
            (face(junoDesign, over), clean, null, front, 'Juno · clean'),
            (
              face(keiDesign, over),
              ps1,
              FaceState.mood(Mood.joy),
              quarter,
              'Kei · 3/4 · PS1 · joy',
            ),
            (
              face(boDesign, over),
              clean,
              FaceState.mood(Mood.anger),
              front,
              'Bo · clean · anger',
            ),
            (
              face(junoDesign, over),
              ps1,
              FaceState.mood(Mood.surprise),
              quarter,
              'Juno · 3/4 · PS1 · surprise',
            ),
          ]);
        }
      }
      await sheet(
        '$out/eyes.png',
        'Eye layouts x eye shapes x moods',
        names,
        rows,
      );
    },
    skip: pass != 3,
    timeout: const Timeout(Duration(minutes: 20)),
  );

  test(
    'pass 5: symmetric middle eyes',
    () async {
      final st = [
        (null, 'rest'),
        (FaceState.mood(Mood.joy), 'joy'),
        (faceStateOf(FacetFace.blink), 'blink'),
        (faceStateOf(FacetFace.thinking), 'look aside'),
      ];
      final opts = <(Map<String, Object?>, String)>[
        ({'eyeLayout': 'one'}, 'One · centred brow'),
        ({'eyeLayout': 'one', 'monoBrow': 'meeting'}, 'One · meeting brows'),
        ({'eyeLayout': 'one', 'monoBrow': 'normal'}, 'One · normal brows'),
        ({'eyeLayout': 'one', 'eyes': 'catEye'}, 'One · catEye'),
        ({'eyeLayout': 'three'}, 'Three · same as pair'),
        (
          {
            'eyeLayout': 'three',
            'thirdEye': 'catEye',
            'thirdEyeColor': 0xFFD83A3A,
            'thirdPupil': 'slit',
          },
          'Three · catEye, red',
        ),
      ];
      await sheet(
        '$out/progress_3.png',
        'Symmetric middle eyes (One and the third eye)',
        [for (final (_, o) in opts) o],
        [
          for (final (over, _) in opts)
            [
              for (final (s, m) in st)
                (
                  face(keiDesign, over),
                  ps1,
                  s,
                  front,
                  'Kei · front · PS1 · $m',
                ),
              (face(junoDesign, over), clean, null, front, 'Juno · clean'),
              (face(junoDesign, over), ps1, null, quarter, 'Juno · 3/4 · PS1'),
            ],
        ],
      );
    },
    skip: pass != 5,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'all shapes alone',
    () async {
      final eyes = FacetParts.inSlot(PartSlot.eyes)
          .where((e) => e.id != 'none')
          .toList();
      final rows = <List<Cell>>[], names = <String>[];
      for (var i = 0; i < eyes.length; i += 6) {
        final chunk = eyes.skip(i).take(6).toList();
        names.add(chunk.map((e) => e.id).join(', '));
        rows.add([
          for (final e in chunk)
            (
              face(junoDesign, {'eyeLayout': 'one', 'eyes': e.id}),
              clean,
              null,
              front,
              e.id,
            ),
        ]);
      }
      await sheet(
        '$out/one_all_shapes.png',
        'Every eye shape alone (One)',
        names,
        rows,
      );
    },
    skip: pass != 4,
    timeout: const Timeout(Duration(minutes: 20)),
  );

  test(
    'pass 6: shapes as the one eye and as the third eye',
    () async {
      // SHAPES=a,b,c picks the shapes (default: every one); OUTNAME the
      // file's name.
      const picked = String.fromEnvironment('SHAPES');
      const name = String.fromEnvironment(
        'OUTNAME',
        defaultValue: 'one_all_shapes_tidy.png',
      );
      final eyes = FacetParts.inSlot(PartSlot.eyes)
          .map((e) => e.id)
          .where((id) => id != 'none')
          .where((id) => picked.isEmpty || picked.split(',').contains(id))
          .toList();
      final rows = <List<Cell>>[], names = <String>[];
      for (final e in eyes) {
        names.add(e);
        final one = {'eyeLayout': 'one', 'eyes': e};
        final three = {'eyeLayout': 'three', 'thirdEye': e};
        rows.add([
          (face(junoDesign, one), clean, null, front, 'One · clean'),
          (face(junoDesign, one), ps1, null, front, 'One · PS1'),
          (face(keiDesign, one), ps1, null, quarter, 'Kei · One · 3/4 · PS1'),
          (face(junoDesign, three), clean, null, front, 'Third eye · clean'),
          (face(junoDesign, three), ps1, null, front, 'Third eye · PS1'),
        ]);
      }
      await sheet(
        '$out/$name',
        'Every eye shape as the one eye and as the third eye',
        names,
        rows,
      );
    },
    skip: pass != 6,
    timeout: const Timeout(Duration(minutes: 30)),
  );
}

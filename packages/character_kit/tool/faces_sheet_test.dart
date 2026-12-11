// Review sheets for the face parts added from the owner's reference batch
// (FACES_SHORTLIST.md): big heads, at most four to a row, each new part on
// two or three of the base set, front and three-quarter, PS1 and clean.
//
//   flutter test tool/faces_sheet_test.dart --dart-define=OUT=/some/dir
//       --dart-define=PASS=1   (1: eyes, 2: mouths, 3: details and moods)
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

/// The usual four: Juno front clean, Juno 3/4 PS1, Kei front PS1, Bo 3/4
/// clean, all wearing [over] on the face, feeling [state].
List<Cell> four(Map<String, Object?> over, [FaceState? state]) => [
  (face(junoDesign, over), clean, state, front, 'Juno · front · clean'),
  (face(junoDesign, over), ps1, state, quarter, 'Juno · 3/4 · PS1'),
  (face(keiDesign, over), ps1, state, front, 'Kei · front · PS1'),
  (face(boDesign, over), clean, state, quarter, 'Bo · 3/4 · clean'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const pass = int.fromEnvironment('PASS', defaultValue: 1);
  setUpAll(() async {
    // (Without a real font the labels are blocks: Inter on Linux, else a
    // Windows one.)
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

  test(
    'pass 1: eyes',
    () async {
      final eyes = faceEyeParts.skip(6).toList();
      await sheet(
        '$out/pass1_eyes.png',
        'Pass 1: six new eye shapes',
        [for (final e in eyes) '${e.id}\n${e.label}'],
        [
          for (final e in eyes) four({'eyes': e.id}),
        ],
      );
      const moods = [Mood.joy, Mood.anger, Mood.surprise, Mood.sleepiness];
      await sheet(
        '$out/pass1_eyes_moods.png',
        'Pass 1: the new eyes through moods (Juno, front, clean)',
        [for (final e in eyes) e.id],
        [
          for (final e in eyes)
            [
              for (final m in moods)
                (
                  face(junoDesign, {'eyes': e.id}),
                  clean,
                  FaceState.mood(m),
                  front,
                  m.name,
                ),
            ],
        ],
      );
      await sheet(
        '$out/pass1_pupils.png',
        'Pass 1: pupil options on four eye shapes',
        [for (final s in pupilStyles) '${s.id}\n${s.label}'],
        [
          for (final s in pupilStyles)
            [
              (
                face(junoDesign, {'pupil': s.id}),
                clean,
                null,
                front,
                'Juno tall · front · clean',
              ),
              (
                face(junoDesign, {'pupil': s.id, 'eyes': 'glossy80s'}),
                ps1,
                null,
                quarter,
                'Juno glossy80s · 3/4 · PS1',
              ),
              (
                face(keiDesign, {'pupil': s.id, 'eyes': 'cel80s'}),
                ps1,
                null,
                front,
                'Kei cel80s · front · PS1',
              ),
              (
                face(boDesign, {'pupil': s.id, 'eyes': 'round00s'}),
                clean,
                null,
                quarter,
                'Bo round00s · 3/4 · clean',
              ),
            ],
        ],
      );
      final swaps = <(String, FaceState)>[
        ('closed happy ^ ^', const FaceState.both(eyes: EyeState(happy: 1))),
        (
          'squeezed > <',
          const FaceState.both(eyes: EyeState(swap: EyeSwap.cross)),
        ),
        ('flat - -', const FaceState.both(eyes: EyeState(swap: EyeSwap.line))),
        ('spiral', const FaceState.both(eyes: EyeState(spiral: 1))),
        (
          'blank pale shock',
          const FaceState.both(eyes: EyeState(swap: EyeSwap.pale)),
        ),
        (
          'big white shock',
          const FaceState.both(eyes: EyeState(swap: EyeSwap.shockDot)),
        ),
        (
          'hollow black',
          const FaceState.both(eyes: EyeState(swap: EyeSwap.hollow)),
        ),
      ];
      await sheet(
        '$out/pass1_swaps.png',
        'Pass 1: expression eye swaps (the last three are new)',
        [for (final (n, _) in swaps) n],
        [
          for (final (_, st) in swaps)
            [
              (junoDesign, clean, st, front, 'Juno · front · clean'),
              (keiDesign, ps1, st, quarter, 'Kei · 3/4 · PS1'),
              (boDesign, ps1, st, front, 'Bo · front · PS1'),
              (
                face(junoDesign, {'eyes': 'fierce'}),
                clean,
                st,
                quarter,
                'Juno fierce · 3/4 · clean',
              ),
            ],
        ],
      );
    },
    skip: pass != 1,
    timeout: const Timeout(Duration(minutes: 30)),
  );

  test(
    'pass 2: mouths',
    () async {
      FaceState say(Viseme v, {bool big = false}) =>
          FaceState.neutral.say(v, big: big);
      final names = [for (final v in Viseme.values) '${v.name}\n${v.label}'];
      await sheet(
        '$out/pass2_talk_juno.png',
        'Pass 2: talking mouths on Juno, normal then shouted',
        names,
        [
          for (final v in Viseme.values)
            [
              (junoDesign, clean, say(v), front, '${v.label} · front · clean'),
              (junoDesign, ps1, say(v), quarter, '${v.label} · 3/4 · PS1'),
              (
                junoDesign,
                clean,
                say(v, big: true),
                front,
                '${v.label} shouted · front · clean',
              ),
              (
                junoDesign,
                ps1,
                say(v, big: true),
                quarter,
                '${v.label} shouted · 3/4 · PS1',
              ),
            ],
        ],
      );
      await sheet(
        '$out/pass2_talk_kei_bo.png',
        'Pass 2: talking mouths on Kei (normal) and Bo (shouted)',
        names,
        [
          for (final v in Viseme.values)
            [
              (keiDesign, ps1, say(v), front, '${v.label} · Kei · front · PS1'),
              (
                keiDesign,
                clean,
                say(v),
                quarter,
                '${v.label} · Kei · 3/4 · clean',
              ),
              (
                boDesign,
                clean,
                say(v, big: true),
                front,
                '${v.label} shouted · Bo · front · clean',
              ),
              (
                boDesign,
                ps1,
                say(v, big: true),
                quarter,
                '${v.label} shouted · Bo · 3/4 · PS1',
              ),
            ],
        ],
      );
      const expr = [
        MouthShape.catSmile,
        MouthShape.triangle,
        MouthShape.scream,
        MouthShape.grimace,
      ];
      await sheet(
        '$out/pass2_expression.png',
        'Pass 2: new expression mouths',
        [for (final m in expr) m.name],
        [for (final m in expr) four(const {}, FaceState(mouth: m))],
      );
    },
    skip: pass != 2,
    timeout: const Timeout(Duration(minutes: 30)),
  );

  test(
    'pass 3: details, brows, moods',
    () async {
      final details = <(String, Map<String, Object?>)>[
        (
          'sweatDrop\nmark',
          {
            'marks': ['sweatDrop'],
          },
        ),
        ('spots\nblush', {'blushStyle': 'spots'}),
        ('cloud\nblush', {'blushStyle': 'cloud'}),
        (
          'stitches\nmark',
          {
            'marks': ['stitches'],
          },
        ),
        (
          'dripTears\nmark',
          {
            'marks': ['dripTears'],
          },
        ),
        (
          'ticks\nmark',
          {
            'marks': ['ticks'],
          },
        ),
      ];
      await sheet(
        '$out/pass3_details.png',
        'Pass 3: details (marks and blush styles)',
        [for (final (n, _) in details) n],
        [for (final (_, over) in details) four(over)],
      );
      const browMoods = [Mood.anger, Mood.sadness, Mood.surprise, Mood.worry];
      await sheet(
        '$out/pass3_brows.png',
        'Pass 3: brow styles, at rest and through moods (Juno, front, clean)',
        [
          'flatGlare',
          'worried',
          'flatGlare\nthrough moods',
          'worried\nthrough moods',
        ],
        [
          four({'browStyle': 'flatGlare'}),
          four({'browStyle': 'worried'}),
          for (final b in ['flatGlare', 'worried'])
            [
              for (final m in browMoods)
                (
                  face(junoDesign, {'browStyle': b}),
                  clean,
                  FaceState.mood(m),
                  front,
                  m.name,
                ),
            ],
        ],
      );
      final moods = Mood.values.skip(Mood.panic.index).toList();
      await sheet(
        '$out/pass3_moods.png',
        'Pass 3: new moods',
        [for (final m in moods) m.name],
        [for (final m in moods) four(const {}, m.face)],
      );
    },
    skip: pass != 3,
    timeout: const Timeout(Duration(minutes: 30)),
  );
}

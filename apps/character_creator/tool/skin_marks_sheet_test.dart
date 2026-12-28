// Review sheets of the non-anime figures' skin marks, drawn from their
// exported .glb files read back. MODE: `areas` (a mark in every area, on
// both bodies), `kinds` (all 16 on light to dark skins), `heaviness`
// (faint, as painted and heavy), `people` (six
// people, without and with marks: face, arm, back).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/skin_marks_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=people
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/marks');
const _mode = String.fromEnvironment('MODE', defaultValue: 'people');
const _bg = 0xFF9A9CA2;

void _text(ui.Canvas c, String t, double x, double y, double w, double size) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF1C1F24),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

/// One picture of a sheet: a design, where it is seen from, its label.
typedef _Shot = (RealisticDesign, MarkView, String);

// (Nothing over the skin there.)
RealisticDesign _bare(RealisticDesign d, {bool top = true, bool legs = true}) =>
    d.copyWith(
      clothes: {
        ...d.clothes,
        if (top) 'top': LowWear.bare,
        if (legs) 'bottom': LowWear.bare,
      },
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('skin marks', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);

    Future<ui.Image> shot(RealisticDesign d, MarkView v, int w, int h) async {
      final e = exportRealisticBody(d, picture: 512, faces: false);
      final model = await loadGltfModel(e.glb, name: d.name);
      hangArms(model.node, 24);
      const fov = 22.0;
      final cam = Camera(yaw: v.yaw, pitch: -0.03, fov: fov, near: 0.02);
      final k = d.spec.height / 1.7;
      cam.position =
          Vector3(v.x * k, v.y * d.spec.height, 0) -
          cam.forward * (v.span * k / 2 / math.tan(fov / 2 * math.pi / 180));
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
        ..root.add(model.node);
      final img = await r.renderImage(
        scene,
        cam,
        FacetLook.clean.render.copyWith(fog: false),
        width: w,
        height: h,
      );
      r.clearCache();
      return img;
    }

    Future<void> sheet(String file, List<_Shot> all, int cols, int cell) async {
      const pad = 8.0, line = 20.0;
      final rows = (all.length / cols).ceil();
      final w = cols * (cell + pad) + pad;
      final h = rows * (cell + line + pad) + pad;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w, h),
          ui.Paint()..color = const ui.Color(_bg),
        );
      for (final (i, (d, v, label)) in all.indexed) {
        final x = pad + i % cols * (cell + pad);
        final y = pad + i ~/ cols * (cell + line + pad);
        final img = await shot(d, v, cell * 2, cell * 2);
        c.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, cell * 2.0, cell * 2.0),
          ui.Rect.fromLTWH(x, y, cell + 0.0, cell + 0.0),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        _text(c, label, x, y + cell + 2, cell + 0.0, 13);
      }
      final out = await rec.endRecording().toImage(w.round(), h.round());
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$file').writeAsBytesSync(png!.buffer.asUint8List());
    }

    if (_mode == 'areas') {
      for (final sex in RealisticSex.values) {
        await sheet(
          'areas_${sex.name}.png',
          [
            for (final a in SkinMarkArea.all)
              (
                _bare(
                  RealisticDesign.dressed(sex: sex),
                  top: a.under == 'top',
                  legs: a.under == 'bottom',
                ).copyWith(
                  skinMarks: [
                    SkinMark(
                      SkinMarkKind.values[a.id.length % 2 == 0 ? 14 : 7],
                      a,
                    ),
                  ],
                ),
                a.view,
                a.label,
              ),
          ],
          8,
          230,
        );
      }
    }
    if (_mode == 'kinds') {
      final cheek = SkinMarkArea.of('cheekL')!;
      for (final head in const [int.fromEnvironment('HEAD')]) {
        await sheet(
          'kinds_$head.png',
          [
            for (final tone in const [0, 27, 25])
              for (final k in SkinMarkKind.values)
                (
                  RealisticDesign.dressed(
                    sex: head < 20 ? RealisticSex.female : RealisticSex.male,
                  ).copyWith(
                    face: RFaceLook(head: head, tone: tone),
                    skinMarks: [SkinMark(k, cheek)],
                  ),
                  cheek.view,
                  k.label,
                ),
          ],
          8,
          230,
        );
      }
    }
    if (_mode == 'heaviness') {
      final cheek = SkinMarkArea.of('cheekL')!;
      await sheet(
        'heaviness.png',
        [
          for (final tone in const [0, 25])
            for (final h in const [0.0, 0.5, 1.0])
              for (final k in const [
                SkinMarkKind.lightFreckles,
                SkinMarkKind.ageSpots,
                SkinMarkKind.wineStain,
                SkinMarkKind.pigmentLoss,
                SkinMarkKind.acne,
                SkinMarkKind.fineScar,
                SkinMarkKind.healedCut,
              ])
                (
                  RealisticDesign.dressed(sex: RealisticSex.female).copyWith(
                    face: RFaceLook(head: 0, tone: tone),
                    skinMarks: [SkinMark(k, cheek, heaviness: h)],
                  ),
                  cheek.view,
                  '${k.label}, ${(h * 100).round()}%',
                ),
        ],
        7,
        230,
      );
    }
    if (_mode == 'people') {
      SkinMark m(
        SkinMarkKind k,
        String area, {
        double x = 0,
        double y = 0,
        double size = 1,
        double turn = 0,
        bool mirror = false,
      }) => SkinMark(
        k,
        SkinMarkArea.of(area)!,
        x: x,
        y: y,
        size: size,
        turn: turn,
        mirror: mirror,
      );
      const K = SkinMarkKind.values;
      final people = <(String, RealisticSex, int, List<SkinMark>)>[
        (
          'Freckles',
          RealisticSex.female,
          0,
          [
            m(K[0], 'cheekL'), m(K[1], 'cheekR'), m(K[0], 'nose'), //
            m(K[1], 'upperArmL', size: 1.6), m(K[1], 'forearmL', size: 1.5),
            m(K[2], 'upperBackR', size: 1.4), m(K[6], 'upperBackL', size: 1.5),
          ],
        ),
        (
          'Old cuts',
          RealisticSex.male,
          22,
          [
            m(K[13], 'cheekL', turn: -30), m(K[12], 'forehead', x: -0.5), //
            m(K[14], 'upperArmL', size: 1.4, turn: 70), m(K[11], 'forearmL'),
            m(K[15], 'upperBackR', size: 1.5, turn: 40),
          ],
        ),
        (
          'Pigment loss',
          RealisticSex.female,
          8,
          [
            m(K[5], 'cheekL'), m(K[5], 'jawR'), m(K[5], 'forehead'), //
            m(K[5], 'upperArmL', size: 1.5), m(K[5], 'handL'),
            m(K[5], 'upperBackL', size: 1.8),
          ],
        ),
        (
          'Wine stain',
          RealisticSex.male,
          28,
          [
            m(K[7], 'cheekL', size: 1.2), m(K[7], 'neck'), //
            m(K[4], 'upperArmL', size: 1.4), m(K[7], 'upperBackL', size: 1.6),
          ],
        ),
        (
          'Acne and rash',
          RealisticSex.male,
          34,
          [
            m(K[8], 'cheekL'), m(K[8], 'cheekR', mirror: true), //
            m(K[8], 'forehead'), m(K[9], 'forearmL', size: 1.4),
            m(K[9], 'upperArmL'), m(K[8], 'upperBackL', size: 1.5),
            m(K[8], 'upperBackR', size: 1.5),
          ],
        ),
        (
          'Age spots',
          RealisticSex.female,
          17,
          [
            m(K[3], 'cheekL'), m(K[3], 'templeL'), m(K[2], 'chin'), //
            m(K[3], 'forearmL', size: 1.4), m(K[3], 'handL'),
            m(K[10], 'upperArmL'), m(K[6], 'upperBackR', size: 1.6),
            m(K[3], 'upperBackL', size: 1.5),
          ],
        ),
      ];
      const arm = (y: 0.63, x: 0.16, span: 0.66, yaw: 1.3);
      const back = (y: 0.75, x: 0.0, span: 0.66, yaw: math.pi);
      const face = (y: 0.93, x: 0.0, span: 0.34, yaw: 0.35);
      await sheet(
        'people.png',
        [
          for (final (name, sex, head, marks) in people)
            for (final (where, v) in const [
              ('face', face),
              ('arm', arm),
              ('back', back),
            ])
              for (final on in const [false, true])
                (
                  _bare(
                    RealisticDesign.dressed(sex: sex),
                    legs: false,
                  ).copyWith(
                    face: RFaceLook(head: head),
                    skinMarks: on ? marks : const [],
                  ),
                  v,
                  '$name: $where, ${on ? 'with' : 'without'}',
                ),
        ],
        6,
        260,
      );
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}

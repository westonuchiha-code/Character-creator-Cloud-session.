// Review sheets of the moving parts of what is worn (EXPORTS.md, Moving
// parts): a propeller cap spinning, a halo bobbing, antennae, dangling
// earrings and loose locs at rest, on the Creator's stage beside the
// character's own .glb read back and played as a game plays it (the
// clip's keys turn the propeller and lift the halo). Per base one sheet:
// a row a worn thing; four moments, each as stage | export.
//
//   flutter test tool/movers_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

const _bg = 0xFF3A3F47;
const _tile = 130, _labelH = 4, _gap = 4, _pairGap = 14, _top = 70;
const _left = 110;

void _text(
  ui.Canvas c,
  String t,
  double x,
  double y,
  double w,
  double size, {
  int color = 0xFFFFFFFF,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: Color(color),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

final _wearing = <(String, CharacterDesign Function(CharacterDesign))>[
  (
    'propeller',
    (d) => d.copyWith(accessories: {PartSlot.head: 'hat_propeller_beanie'}),
  ),
  ('halo', (d) => d.copyWith(accessories: {PartSlot.head: 'hat_halo'})),
  ('antennae', (d) => d.copyWith(accessories: {PartSlot.head: 'hat_antennae'})),
  (
    'earrings',
    (d) => d.copyWith(
      accessories: {
        PartSlot.ears: earringParts.firstWhere((p) => p.movers != null).id,
      },
    ),
  ),
  ('locs', (d) => d.copyWith(hair: 'locsLong')),
];

const _moments = [0.0, 0.12, 0.24, 0.36];

/// A clip that holds the bind pose for [seconds] (not looping): the
/// moving parts' keys are what plays.
FacetClip _still(FacetModel model, double seconds) {
  final hips = model.bindJoints['hips']!;
  return FacetClip(
    name: 'still',
    times: Float32List.fromList([0, seconds]),
    rotations: {
      for (final j in facetJoints)
        j: Float32List.fromList([0, 0, 0, 1, 0, 0, 0, 1]),
    },
    hips: Float32List.fromList([
      hips.x,
      hips.y,
      hips.z,
      hips.x,
      hips.y,
      hips.z,
    ]),
    extras: const {'loop': false},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('moving parts: stage | export', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();
    final bases = [
      for (final d in facetBaseDesigns) (d.body, d),
      (
        'bo_extreme_short',
        boDesign.copyWith(
          proportions: const Proportions(
            height: Proportions.min,
            head: Proportions.max,
            legs: Proportions.min,
            build: Proportions.max,
          ),
        ),
      ),
    ];
    Directory(_out).createSync(recursive: true);
    final r = GpuRenderer();
    for (final (id, base) in bases) {
      final pairW = 2 * _tile + _gap;
      final w = _left + _moments.length * (pairW + _pairGap) + _gap;
      final ht = _top + _wearing.length * (_tile + _labelH + _gap) + _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _text(
        canvas,
        '${base.name} ($id): moving parts on the Creator\'s stage (left) and '
        'from its .glb (right)',
        0,
        8,
        w.toDouble(),
        20,
      );
      for (final (k, t) in _moments.indexed) {
        final x = (_left + k * (pairW + _pairGap)).toDouble();
        _text(canvas, '${t.toStringAsFixed(2)} s', x, 36, pairW.toDouble(), 16);
        _text(canvas, 'stage', x, 54, _tile.toDouble(), 11, color: 0xFF9FB4C8);
        _text(
          canvas,
          'export',
          x + _tile + _gap,
          54,
          _tile.toDouble(),
          11,
          color: 0xFFE0B070,
        );
      }
      for (final (row, (what, wear)) in _wearing.indexed) {
        final d = wear(base);
        final model = FacetModel.build(d.toSpec());
        final glb = exportFacetGlb(model, clips: [_still(model, 1)]);
        final loaded = await loadGltfModel(glb, name: id);
        final clip = loaded.animations['still']!..loop = false;
        final exportScene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(loaded.node);
        final c = await instantiateFacet(model);
        final stageScene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(c.root);
        final spec = d.toSpec();
        final h = spec.height, hh = spec.head.height;
        const fov = 24.0;
        final low = what == 'locs' || what == 'earrings';
        final cam = Camera(yaw: 0.6, pitch: low ? -0.03 : -0.25, fov: fov);
        final span = hh * (what == 'locs' ? 2.6 : 1.9);
        cam.position =
            Vector3(0, h - hh * (what == 'locs' ? 1.0 : 0.45), 0) -
            cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
        final y = (_top + row * (_tile + _labelH + _gap)).toDouble();
        _text(canvas, what, 0, y + _tile / 2 - 8, _left - 4.0, 14);
        for (final (k, t) in _moments.indexed) {
          final x = (_left + k * (pairW + _pairGap)).toDouble();
          c.restPose();
          c.animate(t);
          final a = await r.renderImage(
            stageScene,
            cam,
            GraphicsSafety.stage(FacetLook.ps1),
            width: _tile,
            height: _tile,
          );
          clip.apply(t);
          final b = await r.renderImage(
            exportScene,
            cam,
            GraphicsSafety.stage(FacetLook.ps1),
            width: _tile,
            height: _tile,
          );
          canvas
            ..drawImage(a, ui.Offset(x, y), ui.Paint())
            ..drawImage(b, ui.Offset(x + _tile + _gap, y), ui.Paint());
        }
        c.dispose();
      }
      final pic = rec.endRecording();
      final out = await pic.toImage(w, ht);
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$_out/movers_$id.png')
        ..writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print(file.path);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}

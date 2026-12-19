// Review sheet of the jackets' cloth finishes (MANUAL.md, Jacket): each
// jacket whose finish shows, worn zipped over a tee in each finish (the
// Jacket page's Finish row) and worn as the top itself in each finish
// (the Top page's), as the character's own .glb carries it (read back as
// a game reads it).
//
//   flutter test tool/jacket_finish_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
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
const _tile = 150, _gap = 4, _top = 60, _left = 170;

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

const _finishes = [
  FabricFinish.painted,
  FabricFinish.photo,
  FabricFinish.redraw,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('jacket finishes: over a tee | as the top', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();
    final rows = <(String, CharacterDesign)>[];
    for (final j in FacetParts.inSlot(PartSlot.top).whereType<TopPart>()) {
      if (!j.isOuter || j.isClear || j.overTop) continue;
      final base = facetBaseDesigns.where((b) => j.fitsBody(b.body)).first;
      final over = base.copyWith(top: 'tee_long_pocket', outer: j.id);
      final looks = {
        for (final f in _finishes)
          FacetModel.build(over.copyWith(finishes: {'outer': f}).toSpec())
              .bodyPage
              .join(','),
      };
      if (looks.length > 1) rows.add((j.label, over));
    }
    Directory(_out).createSync(recursive: true);
    final r = GpuRenderer();
    final cols = [
      for (final f in _finishes) 'over a tee, ${f.name}',
      for (final f in _finishes) 'as the top, ${f.name}',
    ];
    final w = _left + cols.length * (_tile + _gap) + _gap;
    final ht = _top + rows.length * (_tile + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      canvas,
      'Jacket finishes (the exported .glb, read back)',
      0,
      8,
      w.toDouble(),
      18,
    );
    for (final (k, t) in cols.indexed) {
      _text(
        canvas,
        t,
        (_left + k * (_tile + _gap)).toDouble(),
        38,
        _tile.toDouble(),
        12,
        color: k < 3 ? 0xFF9FB4C8 : 0xFFE0B070,
      );
    }
    for (final (row, (label, over)) in rows.indexed) {
      final y = (_top + row * (_tile + _gap)).toDouble();
      _text(canvas, label, 0, y + _tile / 2 - 8, _left - 4.0, 13);
      final designs = [
        for (final f in _finishes) over.copyWith(finishes: {'outer': f}),
        for (final f in _finishes)
          over.withoutOuter.copyWith(top: over.outer, finishes: {'top': f}),
      ];
      for (final (k, d) in designs.indexed) {
        final model = FacetModel.build(d.toSpec());
        final glb = exportFacetGlb(model, faces: false);
        final loaded = await loadGltfModel(glb, name: 'a');
        Vector3? chest;
        loaded.node.visit(Matrix4.identity(), (n, m) {
          if (n.name == 'chest') chest = m.getTranslation();
        });
        final hh = d.toSpec().head.height;
        const fov = 24.0;
        final cam = Camera(yaw: 0.35, pitch: -0.05, fov: fov);
        final span = hh * 2.6;
        cam.position =
            chest! -
            cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(loaded.node);
        final img = await r.renderImage(
          scene,
          cam,
          GraphicsSafety.stage(FacetLook.ps1),
          width: _tile,
          height: _tile,
        );
        canvas.drawImage(
          img,
          ui.Offset((_left + k * (_tile + _gap)).toDouble(), y),
          ui.Paint(),
        );
      }
    }
    final pic = rec.endRecording();
    final out = await pic.toImage(w, ht);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/jacket_finishes.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print(file.path);
  }, timeout: const Timeout(Duration(minutes: 20)));
}

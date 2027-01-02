// Review sheet: ready-made monsters beside their rare colours (monster_kit's
// rareLooks), same shot, same pose, a name under each; each read back from
// its exported .glb. A rare look that is not the same shape is marked.
//
//   flutter test tool/rare_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir \
//     --dart-define=TYPE=cat            (every cat with a rare look)
//     --dart-define="NAMES=Fire Cat,Burning Panther"   (or these)
//     --dart-define=SHOT=full  (or top, side, face, back)
//     --dart-define=FILE=name  (the picture's name; default rare_<TYPE>)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _type = String.fromEnvironment('TYPE');
const _names = String.fromEnvironment('NAMES');
const _shot = String.fromEnvironment('SHOT', defaultValue: 'full');
const _file = String.fromEnvironment('FILE');
const _bg = 0xFF3A3F47;
const _tile = 300, _gap = 6, _labelH = 26;

void _text(ui.Canvas c, String t, double x, double y, double w, int color) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 17,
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rare colours', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    const look = FacetLook.clean;
    final names = _names.isEmpty ? const <String>[] : _names.split(',');
    final all = [
      for (final t in MonsterKit.types.values)
        for (final p in t.presets)
          if (rareLooksOf(p).isNotEmpty &&
              (names.isEmpty ? (_type.isEmpty || t.id == _type) : names.contains(p.name)))
            p,
    ];
    expect(all, isNotEmpty, reason: 'no monster with a rare look asked for');
    final across = 1 +
        all.map((d) => rareLooksOf(d).length).reduce(math.max);
    final w = across * (_tile + _gap) + _gap;
    final ht = all.length * (_tile + _labelH + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    for (final (row, base) in all.indexed) {
      final y = (_gap + row * (_tile + _labelH + _gap)).toDouble();
      final d0 = MonsterKit.repair(base);
      final m0 = buildMonsterModel(d0, look);
      final shot = monsterShots(m0)[_shot] ?? monsterShots(m0)['full']!;
      final cells = [
        (base.name, m0, true),
        for (final rare in rareLooksOf(base))
          () {
            final m = buildMonsterModel(rare.applyTo(base), look);
            return ('rare: ${rare.label}', m, monsterRareFits(m0, m));
          }(),
      ];
      for (final (k, (name, m, fits)) in cells.indexed) {
        final loaded = await loadGltfModel(exportMonsterGlb(m), name: 'm');
        final pose = MonsterKit.of(base.type)!.picturePose;
        if (pose != null && loaded.animations.containsKey(pose)) {
          Animator(loaded.animations)
            ..play(pose)
            ..update(0);
        }
        final scene = Scene(sky: _bg, fogNear: 500, fogFar: 900)
          ..root.add(loaded.node);
        final img = await r.renderImage(
          scene,
          shot.camera(room: 1.08),
          GraphicsSafety.stage(look),
          width: _tile,
          height: _tile,
        );
        final x = (_gap + k * (_tile + _gap)).toDouble();
        canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
        _text(
          canvas,
          fits ? name : '$name (SHAPE CHANGED)',
          x,
          y + _tile + 2,
          _tile.toDouble(),
          !fits
              ? 0xFFFF5050
              : k == 0
              ? 0xFFFFFFFF
              : 0xFFE0B070,
        );
      }
    }
    final img = await rec.endRecording().toImage(w, ht);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    final name = _file.isNotEmpty
        ? _file
        : 'rare_${_type.isEmpty ? 'some' : _type}';
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: Timeout.none);
}

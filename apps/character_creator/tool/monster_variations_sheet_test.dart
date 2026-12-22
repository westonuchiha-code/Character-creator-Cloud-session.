// Review sheet: every monster kind as it starts, then four designs of it
// mixed at random (MonsterKit.shuffle: shapes, sizes and colours), each
// read back from its exported .glb.
//
//   flutter test tool/monster_variations_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir
//   (--dart-define=SEEDS=3,17,40,77: which mixes)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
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
const _seeds = String.fromEnvironment('SEEDS', defaultValue: '3,17,40,77');
const _bg = 0xFF3A3F47;
const _tile = 260, _gap = 6, _left = 110, _top = 56, _labelH = 20;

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

/// The box round every mesh's positions as written (bind pose).
(Vector3, Vector3) _box(Uint8List glb) {
  final json = glbJson(glb)!;
  final acc = json['accessors']! as List;
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  for (final mesh in json['meshes']! as List) {
    for (final p in (mesh as Map)['primitives']! as List) {
      final a =
          acc[((p as Map)['attributes']! as Map)['POSITION']! as int] as Map;
      final mn = (a['min']! as List).cast<num>();
      final mx = (a['max']! as List).cast<num>();
      for (var i = 0; i < 3; i++) {
        lo[i] = math.min(lo[i], mn[i].toDouble());
        hi[i] = math.max(hi[i], mx[i].toDouble());
      }
    }
  }
  return (lo, hi);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('monster variations', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    final look = FacetLook.ps1;
    final seeds = [for (final s in _seeds.split(',')) int.parse(s)];
    final kinds = MonsterKit.types.values.toList();
    final across = seeds.length + 1;

    final w = _left + across * (_tile + _gap) + _gap;
    final ht = _top + kinds.length * (_tile + _labelH + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      canvas,
      'Monster kinds: as they start, then four random mixes '
      '(read back from each exported .glb)',
      0,
      14,
      w.toDouble(),
      20,
    );
    for (final (row, kind) in kinds.indexed) {
      final y = (_top + row * (_tile + _labelH + _gap)).toDouble();
      _text(canvas, kind.id, 0, y + _tile / 2 - 8, _left - 4.0, 16);
      final start = MonsterKit.repair(kind.start);
      final designs = [
        ('As it starts', start),
        for (final s in seeds) ('Mix $s', MonsterKit.shuffle(start, null, s)),
      ];
      for (final (k, (name, d)) in designs.indexed) {
        final glb = monsterGlbVariantsJob((d.toJson(), look.index, false));
        final loaded = await loadGltfModel(glb, name: kind.id);
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(loaded.node);
        final (lo, hi) = _box(glb);
        final e = hi - lo;
        final size = math.max(e.y, math.max(e.x, e.z) * 0.75);
        final mid = (lo + hi) * 0.5;
        const fov = 24.0;
        final flat = e.y < 0.5 * math.max(e.x, e.z);
        final cam = Camera(yaw: 0.45, pitch: flat ? -0.6 : -0.12, fov: fov);
        cam.position =
            mid -
            cam.forward * (size * 0.6 / math.tan(fov / 2 * math.pi / 180));
        final img = await r.renderImage(
          scene,
          cam,
          GraphicsSafety.stage(look),
          width: _tile,
          height: _tile,
        );
        final x = (_left + k * (_tile + _gap)).toDouble();
        canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
        _text(
          canvas,
          name,
          x,
          y + _tile + 2,
          _tile.toDouble(),
          13,
          color: k == 0 ? 0xFFE0B070 : 0xFF9FB4C8,
        );
      }
    }
    final out = await rec.endRecording().toImage(w, ht);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    final file = File('$_out/monster_variations.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print(file.path);
  }, timeout: const Timeout(Duration(minutes: 20)));
}

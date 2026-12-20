// Review sheet of the colour variants (EXPORTS.md, Colour variants), read
// back from the exported .glb files only: each set is picked as a game
// picks it (every primitive takes the material KHR_materials_variants
// maps it to for that variant) and the file is drawn. One row a
// character (its own colours, then its variant sets: skin and eyes as
// its own), one row a monster kind (its colours, then every colourway).
//
//   flutter test tool/colour_variants_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _bg = 0xFF3A3F47;
const _tile = 170, _gap = 6, _left = 150, _top = 56, _labelH = 20;
const _across = 11;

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

/// [glb] as a game shows its variant [k] (0: the file's own colours): every
/// primitive's material swapped for the one its
/// KHR_materials_variants mapping names for [k]; the file written again.
Uint8List _pickVariant(Uint8List glb, int k) {
  final bd = ByteData.sublistView(glb);
  final jsonLen = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(glb.sublist(20, 20 + jsonLen)),
  ) as Map<String, Object?>;
  final rest = glb.sublist(20 + jsonLen);
  {
    for (final mesh in json['meshes']! as List) {
      for (final p in (mesh as Map)['primitives']! as List) {
        final ext =
            ((p as Map)['extensions'] as Map?)?['KHR_materials_variants'];
        if (ext == null) continue;
        for (final m in (ext as Map)['mappings']! as List) {
          if (((m as Map)['variants']! as List).contains(k)) {
            p['material'] = m['material'];
          }
        }
      }
    }
  }
  var j = utf8.encode(jsonEncode(json));
  final pad = (4 - j.length % 4) % 4;
  j = Uint8List.fromList([...j, ...List.filled(pad, 0x20)]);
  final out = BytesBuilder()
    ..add(_u32(0x46546C67))
    ..add(_u32(2))
    ..add(_u32(12 + 8 + j.length + rest.length))
    ..add(_u32(j.length))
    ..add(_u32(0x4E4F534A))
    ..add(j)
    ..add(rest);
  return out.toBytes();
}

Uint8List _u32(int v) =>
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List();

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

List<String> _names(Uint8List glb) => [
  for (final v in (glbJson(glb)!['extras']! as Map)['colourVariants']! as List)
    (v as Map)['name']! as String,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('colour variants from the .glb', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    final look = FacetLook.ps1;

    // (Its name, its file; the third is unused: framed by the file's box.)
    final rows = <(String, Uint8List, double)>[];
    final juno = facetBaseDesigns.first;
    {
      final GlbExportJob job = (
        juno.toJson(),
        look.index,
        false,
        const <String, Object?>{},
        false,
        8,
      );
      rows.add(('${juno.name} (8 sets)', await facetGlbExportJob(job), 0));
    }
    for (final kind in MonsterKit.types.values.take(2)) {
      final d = MonsterKit.repair(kind.start);
      final glb = monsterGlbVariantsJob((d.toJson(), look.index, true));
      rows.add((kind.id, glb, 0));
    }

    // (At most [_across] a line: a kind with more colourways goes on.)
    var most = 0, lines = 0;
    for (final (_, glb, _) in rows) {
      final n = _names(glb).length;
      most = math.max(most, math.min(n, _across));
      lines += (n + _across - 1) ~/ _across;
    }
    final w = _left + most * (_tile + _gap) + _gap;
    final ht = _top + lines * (_tile + _labelH + _gap) + _gap;
    var line = 0;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      canvas,
      'Colour variants, read back from each exported .glb '
      '(KHR_materials_variants): own colours first',
      0,
      14,
      w.toDouble(),
      20,
    );
    for (final (what, glb, _) in rows) {
      final first = (_top + line * (_tile + _labelH + _gap)).toDouble();
      _text(canvas, what, 0, first + _tile / 2 - 8, _left - 4.0, 14);
      final names = _names(glb);
      for (var k = 0; k < names.length; k++) {
        final y = (_top + (line + k ~/ _across) * (_tile + _labelH + _gap))
            .toDouble();
        final loaded = await loadGltfModel(_pickVariant(glb, k), name: what);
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
        final x = (_left + k % _across * (_tile + _gap)).toDouble();
        canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
        _text(
          canvas,
          names[k],
          x,
          y + _tile + 2,
          _tile.toDouble(),
          12,
          color: k == 0 ? 0xFFE0B070 : 0xFF9FB4C8,
        );
      }
      line += (names.length + _across - 1) ~/ _across;
    }
    final out = await rec.endRecording().toImage(w, ht);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    final file = File('$_out/colour_variants.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print(file.path);
  }, timeout: const Timeout(Duration(minutes: 20)));
}

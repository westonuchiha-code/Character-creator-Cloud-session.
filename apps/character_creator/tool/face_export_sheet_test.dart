// Review sheets of every face in a character's export: the Creator's own
// .glb (Export, the game clips) is read back with engine3d's glTF loader,
// and every face picture in it (extras.faces: neutral, blink, the lip-sync
// mouths, the named faces, every mood) is put on the face material in
// turn and drawn on the exported head. One sheet a character: the three
// bodies and their sizes' ends, and cast characters with different faces
// (glasses, a beard, a mask, a fang).
//
//   flutter test tool/face_export_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

/// TALK=true: only the moods, each beside its talking picture
/// (`faces_talk_<id>.png`).
const _talk = bool.fromEnvironment('TALK');

const _bg = 0xFF3A3F47;
const _tile = 150, _labelH = 20, _gap = 6, _cols = 12, _top = 50;

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

Uint8List _image(Map<String, Object?> json, Uint8List glb, int i) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final bin = 20 + len + 8;
  final im = (json['images'] as List)[i] as Map;
  final v = (json['bufferViews'] as List)[im['bufferView'] as int] as Map;
  final off = bin + ((v['byteOffset'] as int?) ?? 0);
  return glb.sublist(off, off + (v['byteLength'] as int));
}

/// The node called [name] that holds a mesh.
Node? _find(Node n, String name) {
  if (n.name == name && n.mesh != null) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

void _text(ui.Canvas c, String t, double x, double y, double w, double size) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: const Color(0xFFFFFFFF),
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

  test('every face in the export, drawn from the file', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();

    CharacterDesign cast(String n) =>
        castDesigns.firstWhere((d) => d.name == n);
    const small = Proportions(
      height: Proportions.min,
      head: Proportions.max,
      build: Proportions.min,
    );
    const big = Proportions(
      height: Proportions.max,
      head: Proportions.min,
      build: Proportions.max,
    );
    final characters = [
      for (final d in facetBaseDesigns) ...[
        (d.body, d),
        ('${d.body}_small', d.copyWith(proportions: small)),
        ('${d.body}_big', d.copyWith(proportions: big)),
      ],
      ('cast_root_glasses', cast('Root')),
      ('cast_hush_beard', cast('Hush')),
      ('cast_volt_fang', cast('Volt')),
      ('cast_redline_scar', cast('Redline')),
      (
        'mask',
        keiDesign.copyWith(
          accessories: {
            ...keiDesign.accessories,
            PartSlot.face: 'mask_face_pleated',
          },
        ),
      ),
    ];
    Directory(_out).createSync(recursive: true);
    final r = Renderer();
    for (final (id, d) in characters) {
      // The Creator's own export (PS1 look), read back.
      final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
      final json = _json(glb);
      final faces = (json['extras'] as Map)['faces'] as Map;
      final textures = (faces['textures'] as Map).cast<String, int>();
      final texList = (json['textures'] as List).cast<Map>();
      final model = await loadGltfModel(glb, name: id);
      final head = _find(model.node, 'mesh_face')!;
      final surface = head.material!;
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
        ..root.add(model.node);
      final spec = d.toSpec();
      final h = spec.height, hh = spec.head.height;
      const fov = 26.0;
      final cam = Camera(yaw: 0.3, pitch: -0.03, fov: fov);
      cam.position =
          Vector3(0, h - hh * 0.55, 0) -
          cam.forward * (hh * 1.5 / 2 / math.tan(fov / 2 * math.pi / 180));

      final talk = (faces['moodTalk'] as Map).cast<String, String>();
      final names = _talk
          ? [
              for (final e in talk.entries) ...[e.key, e.value],
            ]
          : textures.keys.toList();
      final rows = (names.length / _cols).ceil();
      final w = _cols * (_tile + _gap) + _gap;
      final ht = _top + rows * (_tile + _labelH + _gap) + _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _text(
        canvas,
        '${d.name} ($id): ${_talk ? 'each mood and its talking picture' : '${names.length} faces'} from the .glb '
        '(${(glb.length / 1024).round()} KB)',
        0,
        12,
        w.toDouble(),
        22,
      );
      final was = surface.texture;
      for (final (k, n) in names.indexed) {
        final source = texList[textures[n]!]['source'] as int;
        final tex = await imageFromBytes(_image(json, glb, source));
        surface.texture = tex;
        final shot = await r.renderImage(
          scene,
          cam,
          GraphicsSafety.stage(FacetLook.ps1),
          width: _tile,
          height: _tile,
        );
        r.clearCache();
        final x = (_gap + (k % _cols) * (_tile + _gap)).toDouble();
        final y = (_top + (k ~/ _cols) * (_tile + _labelH + _gap)).toDouble();
        canvas.drawImage(shot, ui.Offset(x, y), ui.Paint());
        _text(
          canvas,
          // (The full name: face_thinking and mood_thinking are two
          // different faces.)
          n,
          x,
          y + _tile + 1,
          _tile.toDouble(),
          12,
        );
        shot.dispose();
      }
      surface.texture = was;
      final pic = rec.endRecording();
      final out = await pic.toImage(w, ht);
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$_out/faces_${_talk ? 'talk_' : ''}$id.png')
        ..writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('${file.path}: ${names.length} faces, glb ${glb.length} bytes');
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}

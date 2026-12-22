// Review sheets of moods blinking and talking: the Creator's stage (the
// Mood page's Blink and Talk, moodFaceAt) beside the character's own
// .glb read back, its face swapped as a game swaps it from the file
// (extras.faces: moodBlink, moodLipSync, timing). Per base one sheet: a
// row a mood; open, half-shut, shut, two talking mouths, each as stage |
// export.
//
//   flutter test tool/mood_blink_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

const _bg = 0xFF3A3F47;
const _tile = 120, _labelH = 18, _gap = 4, _pairGap = 14, _top = 70;
const _left = 110;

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

Node? _find(Node n, String name) {
  if (n.name == name && n.mesh != null) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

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

/// The columns: what is shown, and when (a blink frame: its place in
/// [blinkLevels]; talking: the step of [moodTalkCycle]).
const _columns = [
  ('open', null, null),
  ('half-shut', 0, null),
  ('shut', 2, null),
  ('talk: A', null, 0),
  ('talk: O', null, 3),
];

/// The moment for a column, for a character whose blinks start at
/// [blinkAt] (seconds): a blink frame's middle, or a talking step's middle
/// a second or more after the blink.
(double, bool) _when(double blinkAt, int? frame, int? step) {
  if (frame != null) {
    return (blinkAt + (frame + 0.5) * blinkTime / blinkLevels.length, false);
  }
  if (step == null) return (blinkAt + 1, false);
  var n = ((blinkAt + 1) * faceTalkRate).ceil();
  while (n % moodTalkCycle.length != step) {
    n++;
  }
  return ((n + 0.5) / faceTalkRate, true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('moods blinking and talking: stage | export', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();

    const moods = [
      Mood.joy,
      Mood.sadness,
      Mood.anger,
      Mood.fear,
      Mood.love,
      Mood.embarrassment,
    ];
    final bases = [
      for (final d in facetBaseDesigns) (d.body, d),
      (
        'kei_extreme_tall',
        keiDesign.copyWith(
          proportions: const Proportions(
            height: Proportions.max,
            head: Proportions.min,
            legs: Proportions.max,
            build: Proportions.min,
          ),
        ),
      ),
    ];
    Directory(_out).createSync(recursive: true);
    final r = GpuRenderer();
    for (final (id, d) in bases) {
      final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
      final json = _json(glb);
      final faces = (json['extras'] as Map)['faces'] as Map;
      final timing = faces['timing'] as Map;
      final textures = (faces['textures'] as Map).cast<String, int>();
      final texList = (json['textures'] as List).cast<Map>();
      final phase = (timing['blinkPhase'] as num).toDouble();
      final every = (timing['blinkEvery'] as num).toDouble();
      final rate = (timing['talkRate'] as num).toDouble();
      final len = (timing['moodBlinkLength'] as num).toDouble();
      final cycle = (timing['moodTalkCycle'] as List).cast<String>();

      // The export, as a game shows it (the file alone).
      final model = await loadGltfModel(glb, name: id);
      final head = _find(model.node, 'mesh_face')!.material!;
      final exportScene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
        ..root.add(model.node);
      String gameFace(String still, double t, bool talking) {
        final into = (t + phase) % every;
        final frames = (faces['moodBlink'] as Map)[still] as List;
        if (into < len) {
          return frames[(into / len * frames.length).floor()] as String;
        }
        if (!talking) return still;
        final lip = (faces['moodLipSync'] as Map)[still] as Map;
        return lip[cycle[(t * rate).floor() % cycle.length]] as String;
      }

      // The stage: the Creator's character with the Mood page's face.
      final fm = buildModelJob((d.toJson(), FacetLook.ps1.index));
      final c = await instantiateFacet(fm);
      final stageScene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
        ..root.add(c.root);

      final spec = d.toSpec();
      final h = spec.height, hh = spec.head.height;
      const fov = 24.0;
      final cam = Camera(yaw: 0.25, pitch: -0.03, fov: fov);
      cam.position =
          Vector3(0, h - hh * 0.55, 0) -
          cam.forward * (hh * 1.45 / 2 / math.tan(fov / 2 * math.pi / 180));

      final pairW = 2 * _tile + _gap;
      final w = _left + _columns.length * (pairW + _pairGap) + _gap;
      final ht = _top + moods.length * (_tile + _labelH + _gap) + _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _text(
        canvas,
        '${d.name} ($id): each mood on the Creator\'s stage (left) and from '
        'its .glb (right, ${(glb.length / 1024).round()} KB)',
        0,
        8,
        w.toDouble(),
        20,
      );
      for (final (k, col) in _columns.indexed) {
        final x = (_left + k * (pairW + _pairGap)).toDouble();
        _text(canvas, col.$1, x, 36, pairW.toDouble(), 16);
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
      final blinkAt = 2 * every - phase;
      for (final (row, m) in moods.indexed) {
        final y = (_top + row * (_tile + _labelH + _gap)).toDouble();
        _text(canvas, m.name, 0, y + _tile / 2 - 8, _left - 4.0, 14);
        for (final (k, (_, frame, step)) in _columns.indexed) {
          final (t, talking) = _when(blinkAt, frame, step);
          final x = (_left + k * (pairW + _pairGap)).toDouble();
          // Stage.
          final state = moodFaceAt(
            m,
            1,
            t,
            talking: talking,
            blinking: true,
            phase: phase,
          );
          await c.prepareFaces([state]);
          c.showFace(state);
          final a = await r.renderImage(
            stageScene,
            cam,
            GraphicsSafety.stage(FacetLook.ps1),
            width: _tile,
            height: _tile,
          );
          // Export.
          final name = gameFace('mood_${m.name}', t, talking);
          final source = texList[textures[name]!]['source'] as int;
          head.texture = await imageFromBytes(_image(json, glb, source));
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
          _text(
            canvas,
            name.replaceFirst('mood_${m.name}', '…'),
            x + _tile + _gap,
            y + _tile + 1,
            _tile.toDouble(),
            10,
            color: 0xFFE0B070,
          );
        }
      }
      final pic = rec.endRecording();
      final out = await pic.toImage(w, ht);
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$_out/mood_blink_$id.png')
        ..writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('${file.path}: glb ${glb.length} bytes');
      c.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}

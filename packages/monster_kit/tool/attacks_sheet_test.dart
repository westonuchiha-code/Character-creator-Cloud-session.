// Strips of a monster's attacks from the battle camera: each move a row
// per build, its frames left to right with the moment it lands marked.
//
//   flutter test tool/attacks_sheet_test.dart --dart-define=TYPE=spider \
//     --dart-define=MOVES=legSpear,legJab --dart-define=BUILDS=0,3,7 \
//     --dart-define=FILE=/some/dir/spider_attacks.png
//
// BUILDS are ready-made ones by number. FRAMES (8) a strip, YAW and PITCH
// turn the camera, ROOM (1.12) is how much space it leaves round it.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _type = String.fromEnvironment('TYPE', defaultValue: 'spider');
const _moves = String.fromEnvironment('MOVES');
const _builds = String.fromEnvironment('BUILDS', defaultValue: '0,3,7');
const _file = String.fromEnvironment('FILE', defaultValue: 'attacks.png');
const _frames = int.fromEnvironment('FRAMES', defaultValue: 8);
const _yaw = String.fromEnvironment('YAW', defaultValue: '0.85');
const _pitch = String.fromEnvironment('PITCH', defaultValue: '-0.22');
const _room = String.fromEnvironment('ROOM', defaultValue: '1.12');
const _cw = 210.0, _ch = 170.0, _top = 40.0, _grey = 0xFF8C8C90;

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  c.drawParagraph(
    pb.build()..layout(const ui.ParagraphConstraints(width: 1600)),
    ui.Offset(x, y),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('attack strips', () async {
    final font = FontLoader('Inter');
    for (final path in [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      'C:/Windows/Fonts/arial.ttf',
    ]) {
      final f = File(path);
      if (f.existsSync()) {
        font.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
    }
    await font.load();
    final type = MonsterKit.of(_type)!;
    final ids = [
      for (final m in type.moves)
        if (_moves.isEmpty || _moves.split(',').contains(m.id)) m,
    ];
    final builds = [
      for (final b in _builds.split(',')) type.presets[int.parse(b)],
    ];
    final w = _cw * _frames, h = _top + _ch * ids.length * builds.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_grey),
    );
    _text(
      canvas,
      '${type.label}: ${[for (final m in ids) m.label].join('; ')}',
      10,
      10,
      size: 15,
    );
    final renderer = Renderer();
    for (final (bi, b) in builds.indexed) {
      final m = await instantiateMonster(
        buildMonsterModel(MonsterKit.repair(b), FacetLook.clean),
      );
      final (lo, hi) = m.model.bounds;
      final span =
          math.max(hi.x - lo.x, math.max(hi.z - lo.z, hi.y * 1.3)) *
          double.parse(_room);
      final cam = Camera(
        yaw: double.parse(_yaw),
        pitch: double.parse(_pitch),
        fov: 28,
        near: 0.02,
      );
      cam.position =
          Vector3(0, hi.y * 0.5, hi.z * 0.12) -
          cam.forward * (span / 2 / math.tan(14 * math.pi / 180));
      for (final (mi, info) in ids.indexed) {
        final clip = m.model.clip(info.id)!;
        final cues = [for (final e in clip.events) e.$1];
        final times = [
          for (var f = 0; f < _frames; f++) clip.duration * f / (_frames - 1),
        ];
        // (Each cue's moment is on the strip.)
        for (final c in cues) {
          var at = 1;
          for (var f = 1; f < _frames - 1; f++) {
            if ((times[f] - c).abs() < (times[at] - c).abs()) at = f;
          }
          times[at] = c;
        }
        final row = mi * builds.length + bi;
        for (var f = 0; f < _frames; f++) {
          m.pose(info.id, times[f]);
          final x = f * _cw, y = _top + row * _ch;
          canvas
            ..save()
            ..translate(x, y)
            ..clipRect(const ui.Rect.fromLTWH(0, 0, _cw, _ch));
          renderer.paint(
            canvas,
            const ui.Size(_cw, _ch),
            Scene(sky: _grey, fogNear: 200, fogFar: 400)
              ..root.add(
                Node(
                  name: 'ground',
                  mesh: planeMesh(60, 60),
                  material: Surface(color: 0xFF6E6E72, lit: false),
                  layer: -1,
                ),
              )
              ..root.add(m.root),
            cam,
            RenderOptions.clean,
          );
          canvas.restore();
          renderer.clearCache();
          final cue = [
            for (final e in clip.events)
              if (e.$1 == times[f]) e.$2,
          ].join(', ');
          _text(
            canvas,
            '${f == 0 ? '${info.id} · ${b.name} ' : ''}'
            '${times[f].toStringAsFixed(2)}s ${cue.toUpperCase()}',
            x + 6,
            y + _ch - 18,
            size: 11,
          );
        }
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(_file)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 20)));
}

// Pictures of where the neck meets the head on the dog and the cat
// (package:monster_kit), close to:
//   throat_<type>.png  every build (rows) at each AT (columns:
//                      clip@share of it, e.g. castMagic@0.6), from YAW
//   CLIP=castMagic WHO=standard: every frame of it instead, 15 a second
//
//   flutter test tool/pet_throat_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const cw = 360.0, ch = 320.0, headerH = 30.0;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // (Read from the environment, so one build of this file draws them all.)
  final env = Platform.environment;
  final out = env['OUT'] ?? '.';
  final type = MonsterKit.of(env['TYPE'] ?? 'dog')!;
  final at = (env['AT'] ?? 'idle@0,castMagic@0.6').split(',');
  final yaws = [
    for (final y in (env['YAW'] ?? '1.57,0.8').split(',')) double.parse(y),
  ];
  final who = env['WHO'] ?? '';
  final clip = env['CLIP'] ?? '';
  final title = env['TITLE'] ?? '';
  final wide = double.parse(env['SPAN'] ?? '5');

  void text(ui.Canvas c, String s, double x, double y) {
    final pb =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 14),
          )
          ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
          ..addText(s);
    c.drawParagraph(
      pb.build()..layout(const ui.ParagraphConstraints(width: 2000)),
      ui.Offset(x, y),
    );
  }

  test('throat sheet', () async {
    final font = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (font.existsSync()) {
      await (FontLoader('Inter')..addFont(
            Future.value(ByteData.sublistView(font.readAsBytesSync())),
          ))
          .load();
    }
    final builds = [
      for (final o in type.slot('build')!.options)
        if (who.isEmpty || who.split(',').contains(o.id)) o.id,
    ];
    final monsters = [
      for (final b in builds)
        await instantiateMonster(
          buildMonsterModel(
            MonsterKit.repair(
              (type.id == 'cat'
                      ? type.colorways
                            .firstWhere((w) => w.label == 'Marmalade')
                            .applyTo(type.start)
                      : type.start)
                  .copyWith(parts: {...type.start.parts, 'build': b}),
            ),
            FacetLook.clean,
          ),
        ),
    ];
    // Each cell: which, the clip, how far in, seen from.
    final cells = <(int, String, double, double)>[];
    var cols = at.length * yaws.length;
    if (clip.isEmpty) {
      for (var r = 0; r < monsters.length; r++) {
        for (final a in at) {
          final [id, k] = a.split('@');
          for (final y in yaws) {
            cells.add((r, id, double.parse(k), y));
          }
        }
      }
    } else {
      cols = 8;
      final c = monsters.first.model.clip(clip)!;
      final n = (c.duration * 15).floor();
      for (var i = 0; i <= n; i++) {
        cells.add((0, clip, i / 15 / c.duration, yaws.first));
      }
    }
    final rows = (cells.length / cols).ceil();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, cw * cols, headerH + ch * rows),
      ui.Paint()..color = const ui.Color(0xFF26262C),
    );
    text(canvas, title, 8, 7);
    final renderer = Renderer();
    for (final (n, (r, id, k, yaw)) in cells.indexed) {
      final m = monsters[r];
      final c = m.model.clip(id)!;
      m.pose(id, k * c.duration);
      final s = DogSpec(m.model.design);
      var w = Matrix4.identity();
      for (String? j = 'head'; j != null; j = m.model.joint(j).parent) {
        final o = m.joints[j]!;
        w = Matrix4.compose(o.position, o.rotation, o.scale) * w;
      }
      const fov = 24.0;
      final cam = Camera(yaw: yaw, pitch: 0.06, fov: fov, near: 0.01);
      cam.position =
          w.getTranslation() -
          cam.forward * (s.hu * wide / 2 / math.tan(fov / 2 * math.pi / 180));
      canvas.save();
      canvas.translate(cw * (n % cols), headerH + ch * (n ~/ cols));
      canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cw, ch));
      renderer.paint(
        canvas,
        const ui.Size(cw, ch),
        Scene(sky: 0xFF8C8C90, fogNear: 200, fogFar: 400)..root.add(m.root),
        cam,
        RenderOptions.clean,
      );
      renderer.clearCache();
      text(
        canvas,
        clip.isEmpty ? '${builds[r]} $id ${(k * 100).round()}%' : '$id $n',
        6,
        4,
      );
      canvas.restore();
    }
    final img = await rec.endRecording().toImage(
      (cw * cols).round(),
      (headerH + ch * rows).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/${env['NAME'] ?? 'throat_${type.id}'}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
    for (final m in monsters) {
      m.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}

// New non-anime clothes on the two shown bodies, front and back, standing
// easy, drawn from the exported .glb:
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/new_clothes_sheet_test.dart --dart-define=OUT=<dir>
// OF: other pieces, `slot-id+slot-id` a row, a row after a comma.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../packages/character_kit/test/shown_bodies.dart';
import 'hands_shown.dart';

const _out = String.fromEnvironment('OUT');
const _of = String.fromEnvironment(
  'OF',
  defaultValue:
      'top-low_jacket_suit+bottom-low_jeans_worn,'
      'top-low_jersey_sports+bottom-low_shorts_long,'
      'bottom-low_dungarees+top-low_long_lines',
);
// Which of the first piece's own colourways she and he wear (0: as made).
const _ways = String.fromEnvironment('WAYS', defaultValue: '0,1');
// MOVES: a picture for each, `move@seconds`; YAWS: from which ways (degrees,
// 180: from behind). BODY: json laid over both bodies' (proportions, tweaks).
const _moves = String.fromEnvironment('MOVES', defaultValue: 'standEasy@0.5');
const _yaws = String.fromEnvironment('YAWS', defaultValue: '0,180');
const _body = String.fromEnvironment('BODY', defaultValue: '{}');
// (WIDE: a cell's width, for figures that lie down.)
const _w = int.fromEnvironment('WIDE', defaultValue: 420), _h = 860;
// (LOW: how far down the figure the view looks, for the same.)
const _low = int.fromEnvironment('LOW', defaultValue: 50);

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_find(c, name) case final found?) return found;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('new clothes', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final rows = _of.split(',');
    final ways = [for (final w in _ways.split(',')) int.parse(w)];
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    const sexes = [RealisticSex.female, RealisticSex.male];
    final moves = [for (final m in _moves.split(',')) m.split('@')];
    final yaws = [for (final y in _yaws.split(',')) double.parse(y)];
    final views = moves.length * yaws.length;
    for (final (row, o) in rows.indexed) {
      final clothes = {
        for (final a in o.split('+')) a.split('-').first: a.split('-').last,
      };
      final first = clothes.entries.first;
      final part = FacetParts.lowPart(
        PartSlot.values.byName(first.key),
        first.value,
      )!;
      for (final (k, sex) in sexes.indexed) {
        final d = onShown(
          RealisticDesign(
            sex: sex,
            outfit: ROutfit.of(sex),
            clothes: {'wrists': LowWear.bare, ...clothes},
            colors: ways[k] == 0
                ? const {}
                : part.colorways[ways[k] - 1].colors,
          ),
        );
        final glb = realisticGlbJob((
          {...d.toJson(), ...jsonDecode(_body) as Map<String, Object?>},
          [for (final m in moves) m.first],
          false,
          1024,
        ));
        final tall = realisticGlbDesign(glb)!.spec.height;
        for (var i = 0; i < views; i++) {
          final [move, time] = moves[i ~/ yaws.length];
          final at = double.parse(time);
          final yaw = yaws[i % yaws.length] * math.pi / 180;
          final model = await loadGltfModel(
            withHands(glb, handsAt(glb, move, at)),
          );
          model.animations[move]!.apply(at);
          final cam = Camera(yaw: yaw, pitch: -0.03, fov: 9, near: 0.05);
          final hips = _find(model.node, 'hips')!.position;
          cam.position =
              Vector3(hips.x, tall * _low / 100, hips.z) -
              cam.forward * (1.0 / math.tan(4.5 * math.pi / 180));
          final scene = Scene(sky: 0xFF9A9CA2, fogNear: 50, fogFar: 90)
            ..root.add(model.node);
          final img = await r.renderImage(
            scene,
            cam,
            RenderOptions.clean.copyWith(fog: false),
            width: _w * 2,
            height: _h * 2,
          );
          scene.root.children.remove(model.node);
          canvas.drawImage(
            img,
            ui.Offset((k * views + i) * _w * 2.0, row * _h * 2.0),
            ui.Paint(),
          );
        }
        r.clearCache();
      }
    }
    final out = await rec.endRecording().toImage(
      _w * 4 * views,
      _h * 2 * rows.length,
    );
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/new_clothes.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 8)));
}

// Something held in the mouth, on every kind of head: an item's .glb on a
// character's .glb as a game puts it there (EXPORTS.md, "In the mouth"),
// from in front, at an angle and from the side.
//
//   cd apps/character_creator && flutter test tool/mouth_sheet_test.dart
//     --enable-impeller --enable-flutter-gpu --dart-define=OUT=/some/dir
//
// Options: ITEM=toast.butter (a plain item's kind and colourway),
// FACE=face_mouthE, MOVE=run@0.3 (none: standing), CHAR=file.json (that
// character only), HEADS=cast or whole (many heads, one picture each: the
// ready-made characters, every fifth non-anime whole head),
// SIZE=300, SPAN=52 (centimetres seen), NAME=mouth.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/mouth_common.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/mouth');
const _item = String.fromEnvironment('ITEM', defaultValue: 'toast.butter');
const _face = String.fromEnvironment('FACE', defaultValue: mouthHoldFace);
const _move = String.fromEnvironment('MOVE');
const _char = String.fromEnvironment('CHAR');
const _heads = String.fromEnvironment('HEADS');
const _size = int.fromEnvironment('SIZE', defaultValue: 300);
const _span = int.fromEnvironment('SPAN', defaultValue: 52);
const _name = String.fromEnvironment('NAME', defaultValue: 'mouth');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('mouth sheet', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final gpu = GpuRenderer();
    final moves = [if (_move.isNotEmpty) _move.split('@').first];
    final glbs = [
      if (_char.isNotEmpty)
        facetGlbJob((
          jsonDecode(File(_char).readAsStringSync()) as Map<String, Object?>,
          FacetLook.ps1.index,
        ))
      else if (_heads == 'cast')
        for (final d in castDesigns)
          exportFacetGlb(FacetModel.build(d.toSpec()), faceSets: FaceSets.small)
      else if (_heads == 'whole')
        for (var i = 0; i < RFaceArt.heads; i += 5)
          realisticGlbJob((
            RealisticDesign.dressed(
              sex: i < RFaceArt.women ? RealisticSex.female : RealisticSex.male,
            ).copyWith(face: RFaceLook(head: i)).toJson(),
            moves,
            true,
            512,
          ))
      else ...[
        for (final d in [junoDesign, keiDesign, boDesign])
          if (moves.isEmpty)
            exportFacetGlb(
              FacetModel.build(d.toSpec()),
              faceSets: FaceSets.small,
            )
          else
            facetGlbJob((d.toJson(), FacetLook.ps1.index)),
        for (final sex in RealisticSex.values)
          realisticGlbJob((
            RealisticDesign.dressed(sex: sex).toJson(),
            moves,
            true,
            1024,
          )),
      ],
    ];
    final [kind, way] = _item.split('.');
    final thing = plainGlb(kind, way);
    final yaws = _heads.isEmpty ? const [0.0, 0.7, math.pi / 2] : const [0.7];
    final wide = _heads.isEmpty ? yaws.length : 8;
    var at0 = 0;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final raw in glbs) {
      final glb = withFace(raw, _face);
      final model = await loadGltfModel(glb);
      final item = await loadGltf(thing);
      putInMouth(model.node, glb, item, thing);
      if (_move.isNotEmpty) {
        model.animations[moves.first]!.apply(
          double.parse(_move.split('@').last),
        );
      }
      late Matrix4 at;
      model.node.visit(Matrix4.identity(), (n, m) {
        if (n.name == 'mouth') at = m.clone();
      });
      final target = at.getTranslation();
      final scene = Scene(sky: 0xFF6E8CA8)..root.add(model.node);
      for (final yaw in yaws) {
        final cam = Camera(yaw: yaw, pitch: -0.05, fov: 26, near: 0.02);
        cam.position =
            target - cam.forward * (_span / 200 / math.tan(13 * math.pi / 180));
        canvas.drawImage(
          await gpu.renderImage(
            scene,
            cam,
            FacetLook.ps1.render.copyWith(fog: false, lowRes: null),
            width: _size,
            height: _size,
          ),
          ui.Offset(at0 % wide * _size + 0.0, at0++ ~/ wide * _size + 0.0),
          ui.Paint(),
        );
      }
      gpu.clearCache();
    }
    final img = await rec.endRecording().toImage(
      wide * _size,
      (at0 / wide).ceil() * _size,
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('-> $_out/$_name.png');
  }, timeout: const Timeout(Duration(minutes: 20)));
}

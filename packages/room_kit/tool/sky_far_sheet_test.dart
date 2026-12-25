// An outdoor area's sky from its exported .glb, kept round the camera
// at a share of how far the view draws: towards the sun by day and the
// moon at night, at a near and a far draw distance.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/sky_far_sheet_test.dart --dart-define=OUT=dir [--dart-define=K=0.9]
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT');
const _k = String.fromEnvironment('K');

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  test('sky sheet', () async {
    if (_out.isEmpty) return;
    Directory(_out).createSync(recursive: true);
    final k = _k.isEmpty ? skyDomeFar : double.parse(_k);
    for (final (time, part) in [
      (DayTime.day, 'sky_sun'),
      (DayTime.night, 'sky_moon'),
    ]) {
      final d = withTimeOfDay(townEdgeSample, time);
      final glb = exportRoomGlb(d);
      final j = _json(glb);
      final nodes = (j['nodes']! as List).cast<Map>();
      final orb = nodes.firstWhere((n) => n['name'] == part)['extras'] as Map;
      final r =
          ((nodes.firstWhere((n) => n['name'] == skyNode)['extras']
                      as Map)['radius']
                  as num)
              .toDouble();
      final to = skyDirection(
        (orb['turn'] as num).toDouble(),
        (orb['height'] as num).toDouble() * 0.55,
      );
      final root = (await loadGltfModel(glb, name: 'area')).node;
      Node? sky;
      void find(Node n) {
        if (n.name == skyNode) sky = n;
        n.children.forEach(find);
      }

      find(root);
      for (final far in [260.0, 1000.0]) {
        final scene = Scene(sky: d.sky, fogNear: far * 0.3, fogFar: far * 0.8);
        roomSkyOn(scene, d);
        scene.root.add(root);
        final eye = Vector3(6, 1.7, 9);
        final cam = Camera(
          yaw: math.atan2(-to.x, -to.z),
          pitch: math.asin(to.y),
          fov: 70,
          near: 0.1,
        )..position = eye;
        sky!
          ..position = eye.clone()
          ..scale = Vector3.all(far * k / r);
        final im = await GpuRenderer().renderImage(
          scene,
          cam,
          RenderOptions(drawDistance: far),
          width: 560,
          height: 340,
        );
        final png = await im.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/sky_${time.name}_${far.round()}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
        scene.root.children.clear();
      }
    }
  });
}

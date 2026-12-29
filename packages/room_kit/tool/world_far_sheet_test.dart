// A world's far tiles beside its full ones, drawn from the exported
// files read back (GPU renderer): from a hill and from about 300 m, by
// day and at night, once with every tile in full and once with the
// tiles past NEAR metres as their far versions. For looking at the swap:
// a seam or a step in colour shows between the two pictures.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/world_far_sheet_test.dart --dart-define=OUT=dir \
//     [--dart-define=WORLD=416] [--dart-define=NEAR=150]
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/world_area.dart';

const _out = String.fromEnvironment('OUT');
const _world = int.fromEnvironment('WORLD', defaultValue: 416);
const _near = int.fromEnvironment('NEAR', defaultValue: 150);

/// [glb] with its pictures inside it (engine3d's loader reads no
/// files): each image's `uri` as a data URI.
Uint8List _withPictures(Uint8List glb, Map<String, Uint8List> files) {
  final (json, bin) = worldGlbParts(glb);
  for (final i in (json['images'] as List? ?? const []).cast<Map>()) {
    final uri = i['uri'];
    if (uri is! String || uri.startsWith('data:')) continue;
    final png = files['pictures/${uri.split('/').last}']!;
    i['uri'] = 'data:image/png;base64,${base64Encode(png)}';
  }
  final j = utf8.encode(jsonEncode(json));
  final jl = (j.length + 3) & ~3, bl = (bin.length + 3) & ~3;
  final out = Uint8List(12 + 8 + jl + (bl > 0 ? 8 + bl : 0));
  final bd = ByteData.sublistView(out);
  bd
    ..setUint32(0, 0x46546C67, Endian.little)
    ..setUint32(4, 2, Endian.little)
    ..setUint32(8, out.length, Endian.little)
    ..setUint32(12, jl, Endian.little)
    ..setUint32(16, 0x4E4F534A, Endian.little);
  out.fillRange(20, 20 + jl, 0x20);
  out.setAll(20, j);
  if (bl > 0) {
    bd
      ..setUint32(20 + jl, bl, Endian.little)
      ..setUint32(24 + jl, 0x004E4942, Endian.little);
    out.setAll(28 + jl, bin);
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  test('far tiles beside full ones', () async {
    if (_out.isEmpty) return;
    Directory(_out).createSync(recursive: true);
    final cells = (_world / RoomDesign.cell).round();
    final d = withTimeOfDay(worldArea(cells, cells, block: 128), DayTime.day);
    final files = <String, Uint8List>{};
    final map = exportRoomWorld(
      d,
      tileSize: 96,
      times: const ['night'],
      write: (path, bytes) => files[path] = bytes,
      read: (path) => files[path]!,
    );
    final tiles = (map['tiles']! as List).cast<Map<String, Object?>>();
    final half = d.widthM / 2;
    // (From a hill at a corner, across the world; and low, 300 m from
    // the tile looked at.)
    final views = [
      ('hill', Vector3(-half + 20, 60, half - 20), Vector3(0, 0, 0), 55.0),
      ('300m', Vector3(-150, 14, 150), Vector3(62, 4, -62), 40.0),
    ];
    for (final time in const [null, 'night']) {
      Uint8List at(String path) => time == null
          ? files['$path.glb']!
          : worldTileAt(files['$path.glb']!, files['$path.$time.glb']!);
      final at0 = time == null ? d : withTimeOfDay(d, DayTime.night);
      for (final (name, eye, to, fov) in views) {
        for (final mix in const [false, true]) {
          final scene = Scene(sky: at0.sky, fogNear: 500, fogFar: 1500);
          roomSkyOn(scene, at0);
          var far = 0;
          for (final t in tiles) {
            final p = (t['at']! as List).cast<num>();
            final dx = p[0] - eye.x, dz = p[2] - eye.z;
            final away = math.sqrt(dx * dx + dz * dz) > _near;
            final id = t['id']! as String;
            final glb = mix && away
                ? at('tiles/$id.far')
                : _withPictures(at('tiles/$id'), files);
            if (mix && away) far++;
            final node = (await loadGltfModel(glb, name: id)).node
              ..position = Vector3(p[0].toDouble(), 0, p[2].toDouble());
            scene.root.add(node);
          }
          final dd = to - eye;
          final cam = Camera(
            yaw: math.atan2(-dd.x, -dd.z),
            pitch: math.asin(dd.y / dd.length),
            fov: fov,
            near: 0.3,
          )..position = eye;
          final im = await GpuRenderer().renderImage(
            scene,
            cam,
            const RenderOptions(drawDistance: 2000),
            width: 960,
            height: 540,
          );
          final png = await im.toByteData(format: ui.ImageByteFormat.png);
          final file =
              '$_out/${name}_${time ?? 'day'}_${mix ? 'far' : 'full'}.png';
          File(file).writeAsBytesSync(png!.buffer.asUint8List());
          // ignore: avoid_print
          print('$file: $far of ${tiles.length} tiles far');
          scene.root.children.clear();
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 40)));
}

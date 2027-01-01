import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/scene/monster_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
const dir = String.fromEnvironment('DIR'), out = String.fromEnvironment('OUT');
Future<Uint8List> from(String p) async => File('$dir/$p').readAsBytesSync();
Camera at(Vector3 p, Vector3 t) { final d = t - p; return Camera(position: p, yaw: math.atan2(-d.x, -d.z), pitch: math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z))); }
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('v', () async {
    await GpuRenderer.prepare(); final gpu = GpuRenderer(); Directory(out).createSync(recursive: true);
    Future<void> save(Scene s, Camera c, String n, {int w = 900, int h = 560}) async { await gpu.renderImage(s, c, worldOptions, width: w, height: h); final i = await gpu.renderImage(s, c, worldOptions, width: w, height: h); File('$out/$n.png').writeAsBytesSync((await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()); }
    final v = await WorldView.open(from), w = v.world; w.story.clockSet = true;
    for (final (id, x, z, f) in const [('town', -3.0, 10.0, 3.14), ('town', -20.0, 12.0, 1.57), ('town', 10.0, 18.0, .8), ('town', -3.0, -40.0, 3.14), ('town', -3.0, -40.0, 0.0), ('road_1', 0.0, 80.0, 3.14), ('road_1', 0.0, 0.0, 3.14), ('road_1', 10.0, -30.0, 1.57), ('road_1', 0.0, -80.0, 0.0)]) {
      await v.fetch(id); w.goTo(id, 'start_0'); w.box = null;
      for (var i = 0; i < 40; i++) { w.advance(1 / 60, const Wish()); w.box = null; v.advance(1 / 60); await Future<void>.delayed(const Duration(milliseconds: 5)); }
      w.you..x = x..z = z..facing = f; w.you.y = w.place.solids.floorBelow(x, z, 30)?.y ?? 0;
      final y = w.you.y; for (var i = 0; i < 40; i++) { v.advance(1 / 30); }
      final dx = f == 3.14 ? 0.0 : f == 1.57 ? 1.0 : f == .8 ? .7 : 0.0, dz = f == 3.14 ? -1.0 : f == 1.57 ? 0.0 : f == .8 ? .7 : 1.0;
      await save(v.scene, at(Vector3(x - dx * 6, y + 3.2, z - dz * 6), Vector3(x + dx * 6, y + 1.2, z + dz * 6)), '${id}_${x.round()}_${z.round()}_${(f * 10).round()}');
    }
    final row = Scene(); var k = 0;
    for (final m in const ['fireCat', 'waterCrab', 'poisonMushroom', 'burningPanther', 'giantCrab', 'thornyGiant']) { final a = (await MonsterView.load(await from('$m.glb'))).root; a.position.x = (k % 3) * 4.0 - 4; a.position.z = -(k ~/ 3) * 5.0; k++; row.root.add(a); }
    row.root.add(Node(mesh: Mesh(positions: Float32List.fromList(const [-9,0,4,9,0,4,9,0,-9,-9,0,-9]), normals: Float32List.fromList(const [0,1,0,0,1,0,0,1,0,0,1,0]), uvs: Float32List(8), indices: Uint32List.fromList(const [0,1,2,0,2,3])), material: Surface(color: 0xffb0a890)));
    await save(row, at(Vector3(0, 5, 9), Vector3(0, .8, -2)), 'monsters');
  }, timeout: const Timeout(Duration(minutes: 9)));
}

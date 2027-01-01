import 'dart:io';
import 'dart:typed_data';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
int mem() => ProcessInfo.currentRss >> 20;
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('m', () async {
    print('NN gpu ${await GpuRenderer.prepare()}');
    final gpu = GpuRenderer(); ImageReleaser.instance.budgetBytes = 0;
    final speck = Mesh(positions: Float32List.fromList(const [0,0,0,1e-3,0,0,0,1e-3,0]), normals: Float32List(9), uvs: Float32List(6), indices: Uint32List.fromList(const [0,1,2]));
    final v = await WorldView.open(exported);
    print('NN opened ${mem()}');
    final arena = await BattleView.load(exported, const ['fireCat','waterCrab','poisonMushroom']); print('NN with arena ${mem()} ${arena.hashCode > 0}');
    await v.fetch('home_bedroom');
    v.settles = (l, {required bool afresh}) async {
      if (afresh) gpu.clearCache();
      final t = Stopwatch()..start(), m = mem();
      final scene = Scene();
      for (final s in l) if (s.texture != null) scene.root.add(Node(mesh: speck, material: s));
      await gpu.renderImage(scene, Camera(position: Vector3(0,0,5)), worldOptions, width: 8, height: 8);
      print('NN settle ${v.world.place.id} ${l.length} ${t.elapsedMilliseconds} ms +${mem()-m} MB now ${mem()} afresh $afresh');
    };
    final weak = <(String, WeakReference<Object>)>[]; final seen = <String>{};
    Future<void> run(int n) async { for (var i = 0; i < n || v.busy; i++) { v.world.advance(1/60, const Wish()); v.advance(1/60); for (final p in v.world.places.values) { if (p.whole && !weak.any((w) => identical(w.$2.target, p))) weak.add((p.id, WeakReference(p))); } await Future<void>.delayed(const Duration(milliseconds: 2)); } }
    await run(10);
    for (var k = 0; k < 2; k++)
    for (final (to, at) in const [('home_downstairs','start_1'),('town','home_door_out'),('lab_inside','start_0'),('town','lab_door_out'),('road_1','start_0'),('town_2','start_0'),('heal_inside','start_0'),('town_2','start_0')]) {
      v.world.goTo(to, at); await run(10);
      await run(200);
      print('NN in ${v.world.place.id} ${mem()} MB solids ${v.world.place.solids.count} most ${ProcessInfo.maxRss >> 20} read ${v.read}'); for (var f = 0; f < 130; f++) ImageReleaser.instance.frame(); { var junk = <Object>[]; for (var g = 0; g < 100; g++) { junk = [for (var q = 0; q < 300000; q++) [q]]; await Future<void>.delayed(Duration.zero); } if (junk.isEmpty) return; } print('NN   alive ${[for (final w in weak) if (w.$2.target != null) w.$1]} pending ${ImageReleaser.instance.pending} ${mem()}');
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}

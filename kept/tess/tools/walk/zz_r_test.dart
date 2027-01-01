import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
int mem() => ProcessInfo.currentRss >> 20;
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('r', () async {
    await GpuRenderer.prepare(); final gpu = GpuRenderer(); ImageReleaser.instance.budgetBytes = 0;
    final speck = Mesh(positions: Float32List.fromList(const [0,0,0,1e-3,0,0,0,1e-3,0]), normals: Float32List(9), uvs: Float32List(6), indices: Uint32List.fromList(const [0,1,2]));
    final v = await WorldView.open(exported), w = v.world;
    final arena = await BattleView.load(exported, const ['fireCat','waterCrab','poisonMushroom']);
    await v.fetch('town');
    v.settles = (l, {required bool afresh}) async { if (afresh) gpu.clearCache(); final s = Scene(); for (final x in l) { if (x.texture != null) s.root.add(Node(mesh: speck, material: x)); } releaseImage(await gpu.renderImage(s, Camera(position: Vector3(0,0,5)), worldOptions, width: 8, height: 8)); };
    w.story..won = true..clockSet = true; w.goTo('town', 'start_0');
    var most = 0;
    final clock = Stopwatch()..start(); var at = 0;
    Future<void> frame() async {
      final now = clock.elapsedMicroseconds; final dt = math.min(.05, (now - at) / 1e6); at = now;
      w..box = null..fight = null..advance(0, const Wish()); v.advance(dt);
      releaseImage(await gpu.renderImage(v.scene, v.camera, worldOptions, width: 480, height: 300)); ImageReleaser.instance.frame();
      most = math.max(most, mem());
      await Future<void>.delayed(const Duration(milliseconds: 4));
    }
    Future<void> settle() async { while (v.busy || w.black > 0) { w.advance(1/60, const Wish()); await frame(); } }
    await settle();
    for (var round = 0; round < 2; round++) {
      for (final (place, from, to, next) in const [('town', (-3.0, 10.0), 'exit_0', 'road_1'), ('road_1', (0.0, 92.0), 'exit_1', 'town_2'), ('town_2', (12.0, 61.5), 'start_2', 'road_1'), ('town_2', (11.8, -40.0), 'exit_0', 'road_1'), ('road_1', (0.3, -90.0), 'exit_0', 'town'), ('town', (-3.0, -60.0), 'start_0', 'road_1')]) {
        if (w.place.id != place) { w.goTo(place, 'start_0'); final t = clock.elapsedMilliseconds; await settle(); print('NN black for ${clock.elapsedMilliseconds - t} ms into $place'); }
        final s = w.place.spot(to)!; var x = from.$1, z = from.$2; final m0 = mem(); most = 0; var when = 0.0; final len = math.sqrt(math.pow(s.x - x, 2) + math.pow(s.z - z, 2)); var gone = 0.0; var last = clock.elapsedMicroseconds;
        while (gone < len - 1) { final n = clock.elapsedMicroseconds; gone += (n - last) / 1e6 * 5.2; last = n; final k = math.min(1.0, gone / len); w.you..x = x + (s.x - x) * k..z = z + (s.z - z) * k..facing = math.atan2(s.x - x, s.z - z); w.you.y = w.place.solids.floorBelow(w.you.x, w.you.z, 30)?.y ?? 0; await frame(); if (when == 0 && v.read.contains(next)) when = len - gone; }
        print('NN $place to $to: start $m0, most $most, end ${mem()}, $next there ${when.toStringAsFixed(0)} m before, read ${v.read}');
      }
    }
    print('NN most of all ${ProcessInfo.maxRss >> 20} ${arena.hashCode > 0}');
  }, timeout: const Timeout(Duration(minutes: 20)));
}

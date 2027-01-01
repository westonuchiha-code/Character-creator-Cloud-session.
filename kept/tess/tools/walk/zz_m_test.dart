import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/scene/model.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
int mem() => ProcessInfo.currentRss >> 20;
Future<void> rest() async { for (var g = 0; g < 60; g++) { var junk = [for (var q = 0; q < 300000; q++) [q]]; if (junk.isEmpty) return; await Future<void>.delayed(const Duration(milliseconds: 3)); } }
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('m', () async {
    final v = await WorldView.open(exported);
    await rest();
    print('NN open ${mem()} most ${ProcessInfo.maxRss >> 20}');
    final sums = <String, Object>{};
    var most = 0; final t = Timer.periodic(const Duration(milliseconds: 10), (_) => most = max(most, mem()));
    for (final id in ['road_1', 'town_2', 'town']) {
      final was = mem(); most = 0; final w = Stopwatch()..start();
      await v.fetch(id);
      final peak = most, ms = w.elapsedMilliseconds, now = mem();
      await rest();
      print('NN $id: before $was, while reading most $peak, done $now, after rest ${mem()}; $ms ms');
      final m = await exported('$id.glb');
      final mm = await readModel(m, (g, n) => 0);
      final by = <String, int>{}; final seen = <Object>{};
      void add(String k, Object? l) { if (l == null || !seen.add(l)) return; by[k] = (by[k] ?? 0) + ((l as dynamic).lengthInBytes as int); }
      void walk(Node n) { final me = n.mesh; if (me != null && seen.add(me)) { add('pos ${me.positions.runtimeType}', me.positions); add('nor ${me.normals.runtimeType}', me.normals); add('uv ${me.uvs.runtimeType}', me.uvs); add('col ${me.colors.runtimeType}', me.colors); add('idx ${me.indices.runtimeType}', me.indices); } n.children.forEach(walk); }
      walk(mm.node);
      print('NN    ${by.map((k, v) => MapEntry(k, v >> 20))} pictures ${mm.pictures.values.fold(0, (a, i) => a + i.width * i.height * 4) >> 20}');
      mm.letGo(); ImageReleaser.instance.budgetBytes = 0; for (var i = 0; i < 130; i++) ImageReleaser.instance.frame();
      await rest();
    }
    t.cancel(); sums.clear();
  }, timeout: const Timeout(Duration(minutes: 5)));
}

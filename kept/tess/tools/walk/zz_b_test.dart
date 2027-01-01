import 'dart:math' as math;
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/people.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
void main() { TestWidgetsFlutterBinding.ensureInitialized(); test('n', () async {
  final view = await WorldView.load(exported); final w = view.world; w.story.momCalled = true; w.story.clockSet = true; w.goTo('lab_inside','start_0'); w.picked('waterCrab'); w.story.won = true;
  w.goTo('road_1', 'start_0'); final you = w.you; w.follower = Follower('giantCrab', you.x, you.y, you.z, you.facing)..through(you); view.advance(0);
  final f = w.follower!; final s = w.place.solids; final r = f.wide / 2 * .85; print('NN apart ${f.apart} back ${f.back} r $r long ${f.long} you ${you.x} ${you.y} ${you.z}');
  for (final side in [-1, 1]) for (var o = 0.0; o < 2.9; o += .4) { final x = you.x + math.cos(you.facing) * side * (f.apart + o); final b = StringBuffer();
    for (var z = 94.0; z > 84; z -= .4) { final fl = s.floorBelow(x, z, you.y + .6)?.y; final low = you.y + .45; var hit = false; for (final e in [0.0, f.long/2 - r, r - f.long/2]) { final (ox, oz) = s.pushOut(x, z + e, r, low, low + .6); if ((ox-x).abs() + (oz-z-e).abs() > 1e-4) hit = true; }
      final (hx, _) = s.within(x, z, 2); b.write(fl == null ? 'n' : (fl - you.y).abs() > .5 ? 'f' : hit ? 'X' : (hx-x).abs() > .05 ? 'e' : s.clear(you.x, low, z, x, low, z) < 1 ? 'c' : '.'); }
    print('NN x ${x.toStringAsFixed(2)} z94..84 $b'); }
}); }

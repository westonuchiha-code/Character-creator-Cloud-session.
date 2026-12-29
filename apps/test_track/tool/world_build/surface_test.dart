// Holds the exported road against the shaped one: its height across and
// along, metre by metre.
//
//   flutter test tool/world_build/surface_test.dart --dart-define=EXPORTS=<..>
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' show gradeNetOf;
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/world.dart';

import 'race_tracks.dart';
import 'to_design.dart';

const _exports = String.fromEnvironment('EXPORTS');
const _only = String.fromEnvironment('TRACKS');

void main() {
  for (final make in [switchback, ridgeRun]) {
    final t = make();
    if (_only.isNotEmpty && !_only.split(',').contains(t.id)) continue;
    test('${t.id}: the exported road is the shaped one', () {
      final b = buildTrack(t, things: false);
      final road = b.points(1);
      final grade = gradeNetOf(b.design).lines.single;
      // ignore: avoid_print
      print(
        'stations off the first height: '
        '${[for (final (s, h, _) in grade.stations)
          if ((h - grade.stations.first.$2).abs() > 0.02) '${s.round()}: ${h.toStringAsFixed(2)}']}',
      );
      final world = World.single(
        Area.read(t.id, File('$_exports/${t.id}.glb').readAsBytesSync()),
      );
      final hit = GroundHit();
      final bad = <String>[];
      var worst = 0.0;
      for (var i = 1; i < road.length - 1; i++) {
        final a = road[i - 1], p = road[i], c = road[i + 1];
        final ux = (c.x - a.x) / 2, uz = (c.z - a.z) / 2;
        for (final o in [-0.45, -0.3, 0.0, 0.3, 0.45]) {
          final x = p.x - uz * o * t.width, z = p.z + ux * o * t.width;
          final ok = world.surfaceBelow(x, z, p.y + 3, hit);
          final off = ok ? hit.y - p.y : -99.0;
          if (off.abs() > worst) worst = off.abs();
          if (off.abs() > 0.12) {
            bad.add(
              '${p.s.round()} m ${(o * t.width).toStringAsFixed(1)}: ${off.toStringAsFixed(2)}',
            );
          }
        }
      }
      // ignore: avoid_print
      print(
        'worst ${worst.toStringAsFixed(3)} m, ${bad.length} places: ${bad.take(40).toList()}',
      );
      expect(bad, isEmpty);
    });
  }
}

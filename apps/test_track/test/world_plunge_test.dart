// A plunge off a mountain road onto the road far below, on a real
// track's tiled folder through the game's own session: the car is left
// to fall, lands and drives on; only a car with no ground under it is
// put back. Needs the tracks' exported folders
// (tool/export_assets_test.dart); without them it is left out.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/roads.dart';

import 'support/exports.dart';

const _frame = 1 / 60;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The track with the most height between its roads.
  ({TiledWorldEntry world, List<Vec3> points, double drop})? best;
  for (final w in tiledWorlds) {
    final f = File('$exportsFolder/${w.folder}/${w.mapFile}');
    if (!f.existsSync()) continue;
    final map = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
    final points = [
      for (final r in readRoads({'roads': map['roads']}))
        for (final l in r.lanes) ...l.points,
    ];
    if (points.isEmpty) continue;
    final ys = points.map((p) => p.y);
    final drop = ys.reduce(math.max) - ys.reduce(math.min);
    if (best == null || drop > best.drop) {
      best = (world: w, points: points, drop: drop);
    }
  }
  final b = best;

  test(
    'a plunge of 40 m and one of 100 m land on the road below and drive on',
    () async {
      final w = b!.world;
      final place = await WorldPlace.open(
        FolderSource('$exportsFolder/${w.folder}'),
        w.mapFile,
        gpu: false,
        startX: w.startX,
        startZ: w.startZ,
        heading: w.heading,
      );
      final view = await CarView.build(
        await prepareCar(('car_hotHatch', exportBytes('car_hotHatch'))),
      );
      final s = DriveSession.inPlace(place, view);
      addTearDown(() {
        place.leave();
        view.dispose();
      });
      final st = place.streamer;
      final top = b.points.reduce((a, c) => a.y > c.y ? a : c);
      final lines = <String>[];
      for (final want in [40.0, 100.0]) {
        // The road point nearest that far below the highest.
        final low = b.points.reduce(
          (a, c) =>
              (top.y - a.y - want).abs() < (top.y - c.y - want).abs() ? a : c,
        );
        final drop = top.y - low.y;
        expect(
          drop,
          greaterThan(want - 2),
          reason:
              '${w.name} has only ${b.drop.toStringAsFixed(0)} m between '
              'its highest and lowest road',
        );
        // On the high road first (where it last had ground)...
        await st.settle(top.x, top.z);
        s.car.placeOn(place.ground, top.x, top.z, 0, below: top.y + 0.5);
        for (var i = 0; i < 40; i++) {
          s.advance(_frame, CarControls.none);
        }
        expect(s.car.wheelsOnGround, greaterThan(0));
        final falls = s.falls;
        // ...then out in the air at that height over the low road,
        // going forward: it plunges onto it.
        await st.settle(low.x, low.z);
        final i = b.points.indexOf(low);
        final next = b.points[math.min(i + 1, b.points.length - 1)];
        final yaw = math.atan2(next.x - low.x, next.z - low.z);
        s.car.place(Vec3(low.x, top.y, low.z), yaw);
        s.car.velocity = s.car.forward * 8;
        var fastest = 0.0, landed = -1, frames = 0;
        for (; frames < 60 * 30 && landed < 0; frames++) {
          s.advance(_frame, CarControls.none);
          fastest = math.max(fastest, -s.car.velocity.y);
          if (s.car.wheelsOnGround > 0) landed = frames;
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }
        expect(landed, greaterThan(0), reason: 'it never landed');
        expect(s.falls, falls, reason: 'put back in the middle of its fall');
        // It landed near where it fell, not on the road it left.
        expect(s.car.origin.y, lessThan(low.y + 6));
        // And drives on.
        for (var k = 0; k < 120; k++) {
          s.advance(_frame, CarControls.none);
        }
        final from = s.car.origin;
        for (var k = 0; k < 60 * 4; k++) {
          s.advance(_frame, const CarControls(throttle: 1));
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }
        expect(s.car.origin.distanceTo(from), greaterThan(10));
        expect(s.falls, falls);
        expect(s.held, 0);
        lines.add(
          '${drop.toStringAsFixed(0)} m down onto (${low.x.round()}, '
          '${low.y.toStringAsFixed(1)}, ${low.z.round()}): fell for '
          '${(landed * _frame).toStringAsFixed(1)} s, at '
          '${fastest.toStringAsFixed(0)} m/s at most, landed and drove '
          '${s.car.origin.distanceTo(from).toStringAsFixed(0)} m on',
        );
      }
      // Off the world's edge there is no ground to land on: caught.
      final m = st.map;
      final edge = b.points.reduce(
        (a, c) =>
            math.min(m.width / 2 - a.x.abs(), m.depth / 2 - a.z.abs()) <
                math.min(m.width / 2 - c.x.abs(), m.depth / 2 - c.z.abs())
            ? a
            : c,
      );
      await st.settle(edge.x, edge.z);
      final out = m.width / 2 - edge.x.abs() < m.depth / 2 - edge.z.abs()
          ? Vec3(edge.x.sign * (m.width / 2 + 6), edge.y + 3, edge.z)
          : Vec3(edge.x, edge.y + 3, edge.z.sign * (m.depth / 2 + 6));
      s.car.placeOn(place.ground, edge.x, edge.z, 0, below: edge.y + 0.5);
      for (var i = 0; i < 40; i++) {
        s.advance(_frame, CarControls.none);
      }
      final falls = s.falls;
      s.car.place(out, 0);
      for (var i = 0; i < 60 * 20 && s.falls == falls; i++) {
        s.advance(_frame, CarControls.none);
      }
      expect(s.falls, falls + 1, reason: 'off the edge and not put back');
      expect(st.world.onMap(s.car.origin.x, s.car.origin.z), isTrue);
      // ignore: avoid_print
      print('${w.name}: ${lines.join('; ')}; off the edge: put back');
    },
    skip: b == null ? 'no tiled track is exported here' : false,
    timeout: const Timeout(Duration(minutes: 10)),
  );
}

// The rock and concrete the mountain roads are cut into: solid where the
// export says they stand, all along every track, and a car driven at them
// stays on the road's side. Needs the exported folders.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/roads.dart';

import 'support/exports.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // (The dirt rally has none.)
  for (final id in ['switchback', 'ridge_run', 'west_pass', 'east_pass']) {
    final w = tiledWorlds.firstWhere((w) => w.id == id);
    final folder = '$exportsFolder/${w.folder}';
    test(
      '${w.name}: its rock is solid where it stands',
      () async {
        final place = await WorldPlace.open(
          FolderSource(folder),
          w.mapFile,
          gpu: false,
          startX: w.startX,
          startZ: w.startZ,
        );
        final roads = readRoads(place.streamer.map.raw);
        final faces = [
          for (final r in roads)
            for (final f in r.faces)
              if (f.solid && !f.drop) (r, f),
        ];
        expect(faces, isNotEmpty);
        final wall = WallHit();
        final soft = <String>[], through = <String>[];
        var looked = 0, driven = 0;
        final cars = allCars();
        for (final (r, f) in faces) {
          for (var i = 2; i + 3 < f.line.length; i += 6) {
            // (Its ends taper down to the ground.)
            if (f.heights[i] < 2) continue;
            final a = f.line[i], b = f.line[i + 1];
            await place.streamer.settle(a.x, a.z);
            final m = (a + b) * 0.5;
            // From the rock to the road.
            final way = Vec3(b.x - a.x, 0, b.z - a.z).normalized();
            var out = Vec3(way.z, 0, -way.x);
            var near = r.centreLine.first;
            for (final p in r.centreLine) {
              if ((p - m).length < (near - m).length) near = p;
            }
            if (out.dot(near - m) < 0) out = out * -1;
            // A hand's width off its foot is against it.
            for (final up in [0.5, 1.2]) {
              looked++;
              bool at(double d) {
                final p = m + out * d;
                return place.ground.deepestWall(
                  p.x,
                  p.z,
                  p.x,
                  p.z,
                  0.1,
                  m.y + up - 0.05,
                  m.y + up + 0.05,
                  0,
                  0,
                  wall..depth = 0,
                );
              }

              if (!at(0.05)) {
                soft.add('${m.x.round()}, ${m.z.round()} at $up');
              }
            }
            // And a car slid into it, turned any way, stays out of it.
            if (i % 18 != 2) continue;
            final spec = cars[driven++ % cars.length];
            final c = CarBody(spec);
            final from = m + out * 3.0;
            c.placeOn(
              place.ground,
              from.x,
              from.z,
              driven * 0.7,
              below: m.y + 1.5,
            );
            c.velocity = out * -7 + way * 7;
            for (var k = 0; k < 60; k++) {
              c.step(1 / 120, place.ground);
              // (Against this stretch of it, while beside it.)
              final d = c.origin - m;
              if (d.dot(way).abs() > 1.5 || c.up.y < 0.9) continue;
              final deep = -d.dot(out);
              if (deep > 0) {
                through.add('${spec.id} at ${m.x.round()}, ${m.z.round()}');
              }
            }
          }
        }
        // ignore: avoid_print
        print('${w.name}: ${faces.length} faces, $looked looks, $driven cars');
        expect(soft, isEmpty);
        expect(through, isEmpty);
        place.leave();
      },
      skip: File('$folder/${w.mapFile}').existsSync()
          ? false
          : 'its folder is not exported',
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}

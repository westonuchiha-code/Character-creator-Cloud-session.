// The race tracks as the app opens them: each one's tiled folder through
// the game's own loader, from its start place, driven round (or down) at
// race pace. Needs the exported folders (tool/export_assets_test.dart,
// some minutes); without them it is left out.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';

import '../tool/world_build/race_driver.dart';
import '../tool/world_build/race_tracks.dart';
import '../tool/world_build/to_design.dart';
import 'support/exports.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final make in [switchback, ridgeRun]) {
    final t = make();
    final w = tiledWorlds.firstWhere((w) => w.id == t.id);
    final folder = '$exportsFolder/${w.folder}';
    final there = File('$folder/${w.mapFile}').existsSync();
    test(
      '${w.name}: starts on its road and drives to its end',
      () async {
        final place = await WorldPlace.open(
          FolderSource(folder),
          w.mapFile,
          gpu: false,
          startX: w.startX,
          startZ: w.startZ,
          heading: w.heading,
        );
        final s = DriveSession.inPlace(
          place,
          await CarView.build(
            await prepareCar(('car_hotHatch', exportBytes('car_hotHatch'))),
          ),
        );
        final road = buildTrack(t, things: false).points(1);
        final line = RaceLine(road, t.width / 2 - 2.2, loop: t.line.closed);

        // The start: on the road, facing the way it runs.
        final o = s.car.origin, a = road[0], b = road[3];
        expect(
          road
              .take(20)
              .map(
                (p) =>
                    math.sqrt(math.pow(p.x - o.x, 2) + math.pow(p.z - o.z, 2)),
              )
              .reduce(math.min),
          lessThan(t.width / 2),
        );
        expect((o.y - a.y).abs(), lessThan(0.6));
        final way = math.atan2(b.x - a.x, b.z - a.z);
        expect(math.cos(s.car.yaw - way), greaterThan(0.99));

        final d = RaceDriver(line, s.car);
        final n = line.points.length;
        var time = 0.0, off = 0.0;
        while (time < 300 && d.passed < n - 8) {
          s.advance(1 / 60, d.drive(s.car, 1 / 60));
          time += 1 / 60;
          final m = line.middle[d.index], at = s.car.origin;
          off = math.max(
            off,
            math.sqrt(math.pow(at.x - m.x, 2) + math.pow(at.z - m.z, 2)),
          );
          // (The loader's own workers get a frame's time.)
          await Future<void>.delayed(const Duration(milliseconds: 8));
        }
        // ignore: avoid_print
        print(
          '${w.name}: ${time.toStringAsFixed(1)} s, at most '
          '${off.toStringAsFixed(1)} m off its middle, held ${s.held}, put '
          'back ${s.falls}',
        );
        expect(d.passed, greaterThanOrEqualTo(n - 8), reason: 'it got there');
        expect(off, lessThan(t.width / 2 + 0.5));
        expect(s.falls, 0);
        expect(s.held, 0);
        expect(place.problem, isNull);
        place.leave();
      },
      skip: there ? false : 'its folder is not exported',
      timeout: const Timeout(Duration(minutes: 10)),
    );
  }
}

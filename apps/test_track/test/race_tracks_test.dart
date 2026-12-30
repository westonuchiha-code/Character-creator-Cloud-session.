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
import 'package:test_track/src/game/lap_timer.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/vec.dart';

import '../tool/world_build/race_driver.dart';
import '../tool/world_build/mountain_tracks.dart';
import '../tool/world_build/to_design.dart';
import 'support/exports.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final make in trackMakers) {
    final t = make();
    // (One still being made is not in the app yet.)
    if (!tiledWorlds.any((w) => w.id == t.id)) continue;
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

        // Its race, from the file beside its map: a drive starts on its
        // grid, and its middle line is the road's.
        final race = place.track!;
        expect(race.closed, t.line.closed);
        expect(race.width, t.width);
        expect((race.grid.first.position - o).length, lessThan(1));
        expect(race.checkpoints.length, greaterThan(race.length ~/ 130));
        for (final p in race.centreLine) {
          expect(
            road.map((q) => (Vec3(q.x, q.y, q.z) - p).length).reduce(math.min),
            lessThan(0.8),
          );
        }
        expect(s.laps!.running, isFalse);

        final d = RaceDriver(line, s.car, pace: t.pace);
        // (From where its grid is.)
        d.index = [for (final p in line.middle) (p - o).length].indexed
            .reduce((a, b) => b.$2 < a.$2 ? b : a)
            .$1;
        final n = line.points.length - (race.closed ? 0 : d.index);
        var time = 0.0, off = 0.0, where = 0.0;
        while (time < 300 && d.passed < n - 8) {
          s.advance(1 / 60, d.drive(s.car, 1 / 60));
          time += 1 / 60;
          final m = line.middle[d.index], at = s.car.origin;
          final now = math.sqrt(
            math.pow(at.x - m.x, 2) + math.pow(at.z - m.z, 2),
          );
          if (now > off) {
            off = now;
            where = line.s[d.index];
          }
          // (The loader's own workers get a frame's time.)
          await Future<void>.delayed(const Duration(milliseconds: 8));
        }
        // ignore: avoid_print
        print(
          '${w.name}: ${time.toStringAsFixed(1)} s, at most '
          '${off.toStringAsFixed(1)} m off its middle (at ${where.round()} m), held ${s.held}, put '
          'back ${s.falls}, stuck ${s.rescues}',
        );
        expect(d.passed, greaterThanOrEqualTo(n - 8), reason: 'it got there');
        expect(off, lessThan(t.width / 2 + 0.5));
        expect(s.falls, 0);
        expect(s.rescues, 0);
        expect(s.held, 0);
        if (race.closed) {
          expect(s.laps!.running, isTrue);
          expect(s.laps!.current, closeTo(time, 3));
        } else {
          expect(s.laps!.running, isFalse);
          expect(s.laps!.last, closeTo(time, 6));
          // ignore: avoid_print
          print('its run: ${lapText(s.laps!.last)}');
        }
        expect(place.problem, isNull);
        place.leave();
      },
      skip: there ? false : 'its folder is not exported',
      timeout: const Timeout(Duration(minutes: 10)),
    );
  }
}

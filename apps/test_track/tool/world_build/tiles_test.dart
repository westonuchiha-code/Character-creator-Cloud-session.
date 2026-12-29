// Drives a track's tiled folder (the kit's world export of its design)
// through the game's own tile loader: the start place, a whole lap or run,
// what was held back, what was missing.
//
//   flutter test tool/world_build/tiles_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=TRACKS=<id> \
//     --dart-define=FOLDER=<the folder with <name>.world.json>
import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';

import '../../test/support/exports.dart';
import 'race_driver.dart';
import 'race_tracks.dart';
import 'to_design.dart';

const _folder = String.fromEnvironment('FOLDER');
const _only = String.fromEnvironment('TRACKS');

// ignore: avoid_print
void _say(String s) => print(s);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final make in [switchback, ridgeRun]) {
    final t = make();
    if (t.id != _only) continue;
    test(t.id, () async {
      final gpu = await GpuRenderer.prepare();
      final b = buildTrack(t, things: false);
      final road = b.points(1);
      final a = road[0], c = road[3];
      final heading = math.atan2(c.x - a.x, c.z - a.z);
      _say(
        'start ${a.x.toStringAsFixed(1)}, ${a.z.toStringAsFixed(1)}, '
        'heading ${heading.toStringAsFixed(4)}',
      );
      final map = Directory(_folder)
          .listSync()
          .firstWhere((f) => f.path.endsWith('.world.json'))
          .uri
          .pathSegments
          .last;
      final clock = Stopwatch()..start();
      final place = await WorldPlace.open(
        FolderSource(_folder),
        map,
        gpu: gpu,
        startX: a.x,
        startZ: a.z,
        heading: heading,
      );
      _say('$map open in ${clock.elapsedMilliseconds} ms');
      final s = DriveSession.inPlace(
        place,
        await CarView.build(
          await prepareCar(('car_hotHatch', exportBytes('car_hotHatch'))),
        ),
      );
      final o = s.car.origin;
      _say(
        'starts at ${o.x.toStringAsFixed(1)}, ${o.y.toStringAsFixed(1)}, '
        '${o.z.toStringAsFixed(1)} facing ${s.car.yaw.toStringAsFixed(2)}',
      );
      final line = RaceLine(road, t.width / 2 - 2.2, loop: t.line.closed);
      final d = RaceDriver(line, s.car);
      final n = line.points.length;
      var time = 0.0, off = 0.0;
      while (time < 300 && d.passed < n - 8) {
        s.advance(1 / 60, d.drive(s.car, 1 / 60));
        time += 1 / 60;
        final m = line.middle[d.index];
        final o = s.car.origin;
        if (math.sqrt(math.pow(o.x - m.x, 2) + math.pow(o.z - m.z, 2)) >
            t.width / 2) {
          off += 1 / 60;
        }
        // (Time for the loader's own workers, about as much as a phone
        // leaves them.)
        await Future<void>.delayed(const Duration(milliseconds: 6));
      }
      _say(
        'round in ${time.toStringAsFixed(1)} s, off the road '
        '${off.toStringAsFixed(1)} s, held ${s.held} frames, put back '
        '${s.falls} times, problem: ${place.problem}',
      );
      place.leave();
      expect(s.falls, 0);
      expect(place.problem, isNull);
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}

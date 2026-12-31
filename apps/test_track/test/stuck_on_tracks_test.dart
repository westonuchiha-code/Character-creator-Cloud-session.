// Stuck on the real tracks: every car, put down off the road all along
// each of the five with its gas held and nobody steering, is never left
// hardly moving. It drives on, or the game puts it back on the road.
//
// Needs the exported folders (tool/export_assets_test.dart); without them
// it is left out. --dart-define=TRACKS=rally: only that one.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/roads.dart';

import '../tool/world_build/mountain_tracks.dart';
import 'support/exports.dart';

const _only = String.fromEnvironment('TRACKS');

/// Staying within [_far] metres of a place for [_long] seconds with its gas
/// on, off the road. (The game asks 3 m in 3.5 s, counted from its own
/// place: that may lie outside this round and be left once more from in it,
/// so it is twice that at most.)
const _long = 7.2, _far = 1.5;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final make in trackMakers) {
    final t = make();
    if (_only.isNotEmpty && !_only.split(',').contains(t.id)) continue;
    if (!tiledWorlds.any((w) => w.id == t.id)) continue;
    final w = tiledWorlds.firstWhere((w) => w.id == t.id);
    final folder = '$exportsFolder/${w.folder}';
    test(
      '${w.name}: no car is left with its gas on getting nowhere',
      () async {
        final place = await WorldPlace.open(
          FolderSource(folder),
          w.mapFile,
          gpu: false,
          startX: w.startX,
          startZ: w.startZ,
          heading: w.heading,
        );
        final sessions = [
          for (final spec in allCars())
            DriveSession.inPlace(
              place,
              await CarView.build(
                await prepareCar((spec.id, exportBytes(spec.id))),
              ),
            ),
        ];
        final line = place.track!.centreLine;
        // (Its start and finish roads too: a car may be put on those.)
        final middles = [
          ...line,
          for (final r in readRoads(place.streamer.map.raw)) ...r.centreLine,
        ];
        final under = GroundHit();
        final left = <String>[], put = <String>[];
        var tries = 0, caught = 0;
        // (Eight places along it; the rally's cliff edge at about 333 m,
        // where a car was seen to be left, is one of them.)
        final spots = [for (var k = 0; k < 8; k++) (k + 0.5) / 8 * line.length]
            .map((i) => i.floor())
            .toList();
        for (final i in spots) {
          final a = line[i], b = line[math.min(i + 1, line.length - 1)];
          final way = Vec3(b.x - a.x, 0, b.z - a.z).normalized();
          for (final (n, s) in sessions.indexed) {
            // (The last one may have driven a long way off.)
            await place.streamer.settle(a.x, a.z);
            // Each car on the one side or the other, turned away from the
            // road by more or less.
            final side = (n + i).isEven ? 1.0 : -1.0;
            final out = Vec3(way.z, 0, -way.x) * side;
            final at = a + out * (t.width / 2 + 3.5);
            if (!place.ground.surfaceBelow(at.x, at.z, a.y + 3, under)) {
              continue;
            }
            final dir = way + out * [0.0, 0.5, 1.5][n % 3];
            tries++;
            s.car.placeOn(
              place.ground,
              at.x,
              at.z,
              math.atan2(dir.x, dir.z),
              below: a.y + 3,
            );
            s.stuck.clear();
            final before = s.rescues;
            Vec3 from = s.car.origin;
            var still = 0.0;
            for (var time = 0.0; time < 18; time += 1 / 60) {
              final held = s.held;
              s.advance(1 / 60, const CarControls(throttle: 1));
              if (s.held > held) {
                await Future<void>.delayed(const Duration(milliseconds: 4));
                continue;
              }
              final off = s.car.wheels.every(
                (w) => !w.contact || !w.surface!.road,
              );
              if (!off || s.car.origin.distanceTo(from) > _far) {
                from = s.car.origin;
                still = 0;
              } else if ((still += 1 / 60) > _long) {
                left.add(
                  '${s.car.spec.id} at $i of ${line.length}, '
                  '${s.car.speedKmh.toStringAsFixed(1)} km/h',
                );
                break;
              }
              if (s.rescues > before) {
                // Put back: on the road, on its wheels.
                caught++;
                final near = middles
                    .map((p) => (p - s.car.origin).length)
                    .reduce(math.min);
                if (s.car.up.y < 0.8 || near > t.width / 2 + 1) {
                  put.add(
                    '${s.car.spec.id} at $i: up ${s.car.up.y.toStringAsFixed(2)}, '
                    '${near.toStringAsFixed(1)} m off the middle, '
                    '${s.car.wheelsOnGround} wheels, '
                    '${[for (final w in s.car.wheels) w.surface?.finish]}',
                  );
                }
                break;
              }
            }
          }
        }
        // ignore: avoid_print
        print(
          '${w.name}: $tries tries, $caught put back, left: $left, badly put: $put',
        );
        // (Of 72: some sides have no ground there, only rock or a drop.)
        expect(tries, greaterThan(35));
        expect(left, isEmpty);
        expect(put, isEmpty);
        expect(place.problem, isNull);
        place.leave();
      },
      skip: File('$folder/${w.mapFile}').existsSync()
          ? false
          : 'its folder is not exported',
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}

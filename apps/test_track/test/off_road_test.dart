// Off the road: every car on the soft grounds the tracks have. It pulls
// away and goes along on each, up what slope it can, and from beside the
// road, anywhere along the five tracks, it gets back onto it.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/stuck_watch.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/car_spec.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';

import 'support/exports.dart';

const _step = 1 / 120;

/// The normal's height on ground a quarter steep (25%), whichever way.
final _quarter = 1 / math.sqrt(1 + 0.25 * 0.25);

/// [under] with every ground gripping as asphalt: what a car could do if
/// the ground were no matter.
class _AsAsphalt implements DriveGround {
  _AsAsphalt(this.under);
  final DriveGround under;
  final _hard = <SurfaceInfo, SurfaceInfo>{};

  @override
  bool surfaceBelow(double x, double z, double yMax, GroundHit out) {
    if (!under.surfaceBelow(x, z, yMax, out)) return false;
    final s = out.surface;
    out.surface = _hard[s] ??= SurfaceInfo(
      material: s.material,
      finish: s.finish,
      skidSet: s.skidSet,
      kind: SurfaceKind.hard,
      road: s.road,
      steep: s.steep,
    );
    return true;
  }

  @override
  bool ceilingAbove(double x, double z, double yMin, GroundHit out) =>
      under.ceilingAbove(x, z, yMin, out);

  @override
  bool deepestWall(
    double fromX,
    double fromZ,
    double x,
    double z,
    double radius,
    double yLow,
    double yHigh,
    double leanX,
    double leanZ,
    WallHit out,
  ) {
    final hit = under.deepestWall(
      fromX,
      fromZ,
      x,
      z,
      radius,
      yLow,
      yHigh,
      leanX,
      leanZ,
      out, //
    );
    // (Nothing is broken by trying.)
    out
      ..breakable = null
      ..end = null;
    return hit;
  }
}

/// The same without breaking anything, on the real grounds.
class _AsItIs extends _AsAsphalt {
  _AsItIs(super.under);
  @override
  bool surfaceBelow(double x, double z, double yMax, GroundHit out) =>
      under.surfaceBelow(x, z, yMax, out);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every car pulls away on every ground, and up a slope', () {
    // The least each climbs from a standstill, percent (sim/tuning.dart's
    // `offRoadPull`: along the car as on asphalt), and the longest it takes
    // over the first 50 m.
    for (final (kind, climbs, most) in [
      (SurfaceKind.turf, 25, 6.0),
      (SurfaceKind.mud, 25, 6.0),
      (SurfaceKind.sand, 25, 6.0),
      (SurfaceKind.snow, 25, 6.0),
    ]) {
      for (final spec in allCars()) {
        double after(double slope, double seconds) {
          final g = FlatGround(
            slopeZ: slope,
            surface: SurfaceInfo(
              material: 'floor',
              finish: kind.name,
              skidSet: null,
              kind: kind,
            ),
          );
          final c = CarBody(spec)..placeOn(g, 0, 0, 0);
          for (var i = 0; i < 120; i++) {
            c.step(_step, g);
          }
          final z = c.origin.z;
          c.controls = const CarControls(throttle: 1);
          for (var t = 0.0; t < seconds; t += _step) {
            c.step(_step, g);
          }
          return c.origin.z - z;
        }

        expect(after(0, most), greaterThan(50), reason: '${spec.id} $kind');
        expect(
          after(climbs / 100, 4),
          greaterThan(3),
          reason: '${spec.id} $kind $climbs%',
        );
      }
    }
  });

  for (final w in tiledWorlds.where((w) => !w.testArea)) {
    final folder = '$exportsFolder/${w.folder}';
    test(
      '${w.name}: across its open land, from a standstill, in every car',
      () async {
        final place = await WorldPlace.open(
          FolderSource(folder),
          w.mapFile,
          gpu: false,
        );
        addTearDown(place.leave);
        final map = place.streamer.map;
        final under = GroundHit(), wall = WallHit();
        final hard = _AsAsphalt(place.ground), now = _AsItIs(place.ground);
        const run = 30.0;

        /// Seconds [spec] takes over the run from standing (null: not in
        /// 20).
        double? over(DriveGround g, CarSpec spec, Vec3 at, double yaw) {
          final c = CarBody(spec)
            ..placeOn(g, at.x, at.z, yaw, below: at.y + 0.5);
          for (var k = 0; k < 60; k++) {
            c.step(_step, g);
          }
          final way = Vec3(math.sin(yaw), 0, math.cos(yaw));
          final from = c.origin;
          for (var t = 0.0; t < 20; t += _step) {
            final gone = c.origin - from;
            if (gone.dot(way) > run) return t;
            final off = gone.x * way.z - gone.z * way.x;
            final turn = wrapAngle(yaw - off * 0.05 - c.yaw);
            c.controls = CarControls(
              throttle: 1,
              steer: (-turn * 2).clamp(-1.0, 1.0),
            );
            c.step(_step, g);
          }
          return null;
        }

        final failed = <String>[];
        var slow = 0.0, bogged = 0;
        final runs = <(Vec3, double, double, SurfaceKind)>[];
        final by = <int, int>{};
        for (final tile in map.tiles) {
          await place.streamer.settle(tile.atX, tile.atZ);
          final mine = <(Vec3, double, double, SurfaceKind)>[];
          for (var k = 0; k < 36; k++) {
            final x = tile.atX + (k % 3 - 1) * 28,
                z = tile.atZ + (k ~/ 3 % 3 - 1) * 28;
            final yaw = k ~/ 9 * math.pi / 2;
            final way = Vec3(math.sin(yaw), 0, math.cos(yaw));
            double? first, last;
            SurfaceKind? kind;
            var worst = 0.0, y = 1e6, open = true;
            for (var d = -3.0; open && d <= run + 4; d += 1.5) {
              final p = Vec3(x, 0, z) + way * d;
              open =
                  place.ground.surfaceBelow(p.x, p.z, y, under) &&
                  !under.surface.road &&
                  !under.surface.steep &&
                  under.surface.kind != SurfaceKind.hard &&
                  under.ny > _quarter &&
                  !place.ground.deepestWall(
                    p.x,
                    p.z,
                    p.x,
                    p.z,
                    1.6,
                    under.y + 0.4,
                    under.y + 1.4, //
                    0,
                    0,
                    wall..depth = 0,
                  );
              if (last != null) {
                worst = math.max(worst, (under.y - last) / 1.5 * 100);
              }
              if (d == 0) first = under.y;
              last = under.y;
              kind ??= under.surface.kind;
              y = under.y + 2;
            }
            if (!open || worst < -5 || worst > 30) continue;
            mine.add((Vec3(x, first!, z), yaw, worst, kind!));
          }
          // (The two steepest up of each tile, so there are slopes.)
          mine.sort((a, b) => b.$3.compareTo(a.$3));
          for (final m in mine.take(2)) {
            runs.add(m);
            for (final spec in allCars()) {
              final before = over(hard, spec, m.$1, m.$2);
              if (before == null) continue;
              final five = (m.$3 / 5).ceil().clamp(0, 6) * 5;
              by[five] = (by[five] ?? 0) + 1;
              final t = over(now, spec, m.$1, m.$2);
              if (t == null) {
                // (Snow holds a two-wheel drive from about 15% up.)
                if (m.$4 != SurfaceKind.snow || m.$3 < 12) bogged++;
                failed.add(
                  '${spec.id} ${m.$4.name} up to ${m.$3.round()}% '
                  '(asphalt ${before.toStringAsFixed(1)} s)',
                );
              }
              if (t != null) slow = math.max(slow, t);
            }
          }
        }
        // ignore: avoid_print
        print(
          '${w.name}: ${runs.length} runs over open '
          '${runs.map((r) => r.$4.name).toSet()}, tries by steepest rise $by, '
          'slowest ${slow.toStringAsFixed(1)} s, ${failed.length} did not get '
          'across\n${failed.join('\n')}',
        );
        expect(runs.length, greaterThan(5));
        expect(bogged, 0, reason: failed.join('\n'));
      },
      skip: File('$folder/${w.mapFile}').existsSync()
          ? false
          : 'its folder is not exported',
      timeout: const Timeout(Duration(minutes: 10)),
    );
    test(
      '${w.name}: from beside the road back onto it, in every car',
      () async {
        final place = await WorldPlace.open(
          FolderSource(folder),
          w.mapFile,
          gpu: false,
        );
        addTearDown(place.leave);
        final track = place.track!;
        final line = track.centreLine;
        final under = GroundHit();
        final now = _AsItIs(place.ground), hard = _AsAsphalt(place.ground);

        /// The last car not back was one the game puts back by itself.
        var noticed = false;

        /// Seconds until all of [spec]'s wheels are on the road (null: not
        /// in 25), from [at] beside point [i] facing [yaw].
        double? back(
          DriveGround g,
          CarSpec spec,
          Vec3 at,
          double yaw,
          int i, {
          int ahead = 6,
        }) {
          final c = CarBody(spec)
            ..placeOn(g, at.x, at.z, yaw, below: at.y + 0.5);
          for (var k = 0; k < 60; k++) {
            c.step(_step, g);
          }
          final watch = StuckWatch();
          noticed = false;
          for (var t = 0.0; t < 25; t += _step) {
            // To the road's middle, always a little ahead of the car.
            var near = i, far = double.infinity;
            for (
              var k = math.max(0, i - 30);
              k < math.min(line.length, i + 60);
              k++
            ) {
              final d = (line[k] - c.origin).length;
              if (d < far) (near, far) = (k, d);
            }
            if (far < track.width / 2 &&
                c.wheels.every((w) => w.contact && w.surface!.road)) {
              return t;
            }
            final to = line[math.min(line.length - 1, near + ahead)] - c.origin;
            final turn = wrapAngle(math.atan2(to.x, to.z) - c.yaw);
            c.controls = CarControls(
              throttle: c.velocity.length < 9 ? 1 : 0.2,
              steer: (-turn * 2).clamp(-1.0, 1.0),
            );
            c.step(_step, g);
            noticed |= watch.step(
              c,
              _step,
              () => c.wheels.every((w) => !w.contact || !w.surface!.road),
            );
          }
          return null;
        }

        var spots = 0, tries = 0, gone = 0, shut = 0, squarely = 0;
        final wall = WallHit();
        var slowest = 0.0, slowestHard = 0.0;
        final kinds = <String, int>{};
        final stuck = <String>[], left = <String>[];
        var flat = 0, flatStuck = 0;
        for (var i = 20; i < line.length - 40; i += 5) {
          final a = line[i], b = line[i + 1];
          final way = Vec3(b.x - a.x, 0, b.z - a.z).normalized();
          await place.streamer.settle(a.x, a.z);
          for (final side in [-1.0, 1.0]) {
            final at =
                a + Vec3(way.z, 0, -way.x) * (side * (track.width / 2 + 3.5));
            if (!place.ground.surfaceBelow(at.x, at.z, a.y + 3, under)) {
              continue;
            }
            final s = under.surface;
            // (Land a car stands on beside the road, not a cliff's foot.)
            if (s.road || s.steep || (under.y - a.y).abs() > 2.5) continue;

            // The way back at a slant, as wide as a car: no steeper than a
            // quarter, nothing in it.
            var clear = true;
            var worst = 0.0;
            for (var d = 0.0; clear && d <= 1; d += 1 / 12) {
              for (final wide in [-1.2, 0.0, 1.2]) {
                final p =
                    at +
                    way * (d * 12 + wide) +
                    Vec3(-way.z, 0, way.x) * (side * d * 4);
                clear &=
                    place.ground.surfaceBelow(p.x, p.z, a.y + 3, under) &&
                    under.ny > 0.85 &&
                    !place.ground.deepestWall(
                      p.x,
                      p.z,
                      p.x,
                      p.z,
                      1,
                      under.y + 0.4,
                      under.y + 1.4,
                      0,
                      0,
                      wall..depth = 0,
                    );
              }
            }
            if (clear) {
              for (var d = 0.0; d <= 1; d += 1 / 12) {
                final p =
                    at +
                    way * (d * 12) +
                    Vec3(-way.z, 0, way.x) * (side * d * 4);
                place.ground.surfaceBelow(p.x, p.z, a.y + 3, under);
                worst = math.max(
                  worst,
                  math.sqrt(1 - under.ny * under.ny) / under.ny * 100,
                );
              }
            }
            if (!clear) {
              shut++;
              continue;
            }
            place.ground.surfaceBelow(at.x, at.z, a.y + 3, under);

            final spot = Vec3(at.x, under.y, at.z);
            final yaw = math.atan2(way.x, way.z);
            spots++;
            kinds[s.kind.name] = (kinds[s.kind.name] ?? 0) + 1;
            for (final spec in allCars()) {
              final before = back(hard, spec, spot, yaw, i);
              if (before == null) {
                gone++;
                continue;
              }
              tries++;
              // (Along a steep bank of sand the tyres do not hold it: it
              // slides down, and is driven up it square, as a person
              // would.)
              var t = back(now, spec, spot, yaw, i);
              if (t == null) {
                squarely++;
                t = back(now, spec, spot, yaw, i, ahead: 1);
              }
              final gentle = worst <= 25;
              if (gentle) flat++;
              if (t == null) {
                if (!noticed) left.add('${spec.id} at ${i * 2} m');
                if (gentle) flatStuck++;
                stuck.add(
                  '${spec.id} at ${i * 2} m ${side > 0 ? 'left' : 'right'}, '
                  '${s.kind.name}, steepest ${worst.round()}% '
                  '(asphalt ${before.toStringAsFixed(1)} s)',
                );
                continue;
              }
              slowest = math.max(slowest, t);
              slowestHard = math.max(slowestHard, before);
            }
          }
        }
        // ignore: avoid_print
        print(
          '${w.name}: $spots places beside it ($kinds), $tries tries, '
          '${stuck.length} not back in 25 s, the slowest '
          '${slowest.toStringAsFixed(1)} s (as asphalt '
          '${slowestHard.toStringAsFixed(1)} s), $gone not as asphalt either, '
          '$squarely only straight up the bank, $shut places steep or shut\n'
          'on up to 25%: $flat tries, $flatStuck not back',
        );
        // (A steeper bank of sand holds a car that asphalt would not: that
        // is what putting a stuck car back is for.)
        // ignore: avoid_print
        print('neither back nor put back by the game: $left');
        expect(flatStuck, 0, reason: stuck.join('\n'));
      },
      skip: File('$folder/${w.mapFile}').existsSync()
          ? false
          : 'its folder is not exported',
      timeout: const Timeout(Duration(minutes: 10)),
    );
  }
}

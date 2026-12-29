// The big world kept round the car, on the real stand-in files: what is
// loaded where, long drives across it faster than any car goes, what
// that leaves in memory, the time of day, and a 2 km map costing a
// frame no more than a small one.
//
// The numbers it prints are from `flutter test` (the Dart VM's JIT with
// asserts on: several times slower than a release build) on whatever
// machine runs it; tool/world_bench_main.dart measures the real app.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/world_files.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/scene/world/tile_prepare.dart';
import 'package:test_track/src/scene/world/tile_view.dart';
import 'package:test_track/src/scene/world/world_streamer.dart';
import 'package:test_track/src/sim/car_setup.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/tuning.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/roads.dart';

import '../tool/standin_world.dart';
import 'support/driver.dart';
import 'support/exports.dart';
import 'support/standin.dart';

const _mapFile = '$standinName.world.json';
const _frame = 1 / 60;

Future<WorldStreamer> _open({
  WorldSource source = standinSource,
  String file = _mapFile,
  double hour = 12,
  WorldBudgets budgets = const WorldBudgets(),
}) async {
  final s = await WorldStreamer.open(
    source,
    file,
    gpu: false,
    hour: hour,
    budgets: budgets,
  );
  // (The clock stands still unless a test runs it.)
  s.clock.hoursPerSecond = 0;
  return s;
}

/// What a frame's own work took, milliseconds.
class _Work {
  final all = <double>[];
  double get most => all.isEmpty ? 0 : all.reduce(math.max);
  double get median {
    if (all.isEmpty) return 0;
    final s = [...all]..sort();
    return s[s.length ~/ 2];
  }

  double get mean => all.isEmpty ? 0 : all.reduce((a, b) => a + b) / all.length;
  @override
  String toString() =>
      'median ${median.toStringAsFixed(2)} ms, mean '
      '${mean.toStringAsFixed(2)} ms, most ${most.toStringAsFixed(1)} ms '
      'over ${all.length} frames';
}

final _scene = Scene();
final _camera = Camera();
final _hit = GroundHit();

/// One frame of a drive without a car: at ([x], [z]) going ([vx], [vz]).
/// True when the ground there is ready (else the car would be held).
bool _frameAt(
  WorldStreamer s,
  double x,
  double z,
  double vx,
  double vz, {
  _Work? work,
  double dt = _frame,
}) {
  final w = Stopwatch()..start();
  s.update(dt, x, z, vx, vz);
  final ready = s.groundReady(x, z, vx, vz);
  _camera
    ..position = Vector3(x, 3, z)
    // (A camera looks down -Z at yaw 0.)
    ..yaw = math.atan2(-vx, -vz);
  s.show(_scene, _camera, 16 / 9);
  work?.all.add(w.elapsedMicroseconds / 1000);
  return ready;
}

/// Drives from ([x0], [z0]) to ([x1], [z1]) at [speed] m/s in real
/// time (a frame every sixtieth of a second, so the background work has
/// just the time it has in the game), holding where the ground is not
/// ready. Checks every frame that there is ground under the car and a
/// tile shown wherever one is wanted near it. Answers the frames it
/// was held.
Future<int> _drive(
  WorldStreamer s,
  double x0,
  double z0,
  double x1,
  double z1,
  double speed, {
  _Work? work,
}) async {
  final length = math.sqrt((x1 - x0) * (x1 - x0) + (z1 - z0) * (z1 - z0));
  final vx = (x1 - x0) / length * speed, vz = (z1 - z0) / length * speed;
  var gone = 0.0, held = 0;
  final clock = Stopwatch();
  while (gone < length) {
    clock
      ..reset()
      ..start();
    final x = x0 + vx / speed * gone, z = z0 + vz / speed * gone;
    final ready = _frameAt(s, x, z, vx, vz, work: work);
    expect(s.error, isNull);
    if (ready) {
      // Ground under the car, this frame and every frame.
      if (s.world.onMap(x, z)) {
        expect(
          s.world.surfaceBelow(x, z, 1e9, _hit),
          isTrue,
          reason: 'no ground under the car at ${x.round()}, ${z.round()}',
        );
      }
      gone += speed * _frame;
    } else {
      held++;
    }
    // Never a hole: something is drawn where every tile near the car
    // stands (the tile, its light version or its far block), and a tile
    // in full never together with its light version.
    final m = s.map;
    final seen = m.blocks.isNotEmpty
        ? 800.0
        : (m.hasFarTiles ? 300.0 : s.budgets.noFarRadius - 60);
    for (var r = m.rowOf(z - seen); r <= m.rowOf(z + seen); r++) {
      for (var c = m.columnOf(x - seen); c <= m.columnOf(x + seen); c++) {
        final e = m.tileAt(c, r);
        if (e == null) continue;
        final dx = math.max(0.0, (x - e.atX).abs() - m.tileSize / 2);
        final dz = math.max(0.0, (z - e.atZ).abs() - m.tileSize / 2);
        if (dx * dx + dz * dz > seen * seen) continue;
        expect(s.covered(c, r), isTrue, reason: 'tile ${e.id} is a hole');
      }
    }
    for (final c in s.held) {
      if (c.full != null && c.far != null && c.full!.shown) {
        expect(c.far!.root.visible, isFalse, reason: c.entry.id);
      }
    }
    final left = 16666 - clock.elapsedMicroseconds;
    await Future<void>.delayed(Duration(microseconds: math.max(0, left)));
  }
  return held;
}

/// Every picture is held exactly as often as the views that draw with
/// it (plus [extra] holders of each file in [extraFiles]).
void _checkPictures(WorldStreamer s, {Iterable<String> extraFiles = const []}) {
  final want = <String, int>{};
  void count(TileView? v) {
    if (v == null) return;
    for (final f in v.pictureFiles) {
      want[f] = (want[f] ?? 0) + 1;
    }
  }

  for (final c in s.held) {
    count(c.full);
    count(c.far);
  }
  count(s.skyView);
  count(s.backdropView);
  s.blockViews.forEach(count);
  for (final f in extraFiles) {
    want[f] = (want[f] ?? 0) + 1;
  }
  expect(s.pictures.files.toSet(), want.keys.toSet());
  for (final e in want.entries) {
    expect(s.pictures.holdersOf(e.key), e.value, reason: e.key);
  }
  // Each one in memory was read once more than it was let go: none
  // twice at once, none lost.
  final loads = s.pictures.loads.values.fold(0, (a, b) => a + b);
  expect(loads - s.pictures.released, s.pictures.live);
}

/// The colour at every corner of every triangle of [meshes] with its
/// place, added up: the same whatever way the triangles are joined.
int _cornerSum(Iterable<(Mesh, List<double> offset)> meshes) {
  var sum = 0;
  for (final (m, o) in meshes) {
    final p = m.positions, c = m.colors!;
    for (final i in m.indices) {
      final x = ((p[i * 3] + o[0]) * 1000).round();
      final y = ((p[i * 3 + 1] + o[1]) * 1000).round();
      final z = ((p[i * 3 + 2] + o[2]) * 1000).round();
      var h = (x * 73856093) ^ (y * 19349663) ^ (z * 83492791);
      h = (h * 31 + (c[i] & 0xFFFFFF)) & 0x3FFFFFFFFFFF;
      sum = (sum + h) & 0x3FFFFFFFFFFFFFF;
    }
  }
  return sum;
}

void main() {
  late WorldMap map;
  late double fastest;

  setUpAll(() async {
    map = await standinMap();
    fastest = allCars()
        .map((c) => CarSetup(c, const DrivingTuning()).topSpeed)
        .reduce(math.max);
  });

  test('the first load: full tiles round the start, light ones beyond, '
      'the sky and the backdrop, every picture once', () async {
    final clock = Stopwatch()..start();
    final s = await _open();
    addTearDown(s.dispose);
    await s.settle(0, 0);
    final m = s.measure();
    // ignore: avoid_print
    print(
      'first load at the middle: ${clock.elapsedMilliseconds} ms; $m; '
      '${s.stats.jobs} jobs, ${(s.stats.jobMsTotal / s.stats.jobs).round()} '
      'ms each, the longest ${s.stats.jobMsMost.round()} ms; '
      '${ProcessInfo.currentRss >> 20} MB in use',
    );
    expect(s.error, isNull);
    // The tiles within the near radius of the middle, in full.
    final near = [
      for (final t in map.tiles)
        if (math.sqrt(
              math.pow(math.max(0, t.atX.abs() - 50), 2) +
                  math.pow(math.max(0, t.atZ.abs() - 50), 2),
            ) <=
            s.budgets.nearRadius)
          t.id,
    ]..sort();
    expect(s.fullIds, near);
    expect(s.world.loaded, near.length);
    // Every tile of this small world is within the far ring.
    expect(s.farIds, hasLength(map.tiles.length));
    expect(s.skyView, isNotNull);
    expect(s.backdropView, isNotNull);
    _frameAt(s, 0, 0, 0, 0);
    for (final c in s.held) {
      final full = c.full?.root.visible ?? false;
      final far = c.far?.root.visible ?? false;
      // (Shown, unless behind the camera; never both.)
      expect(full && far, isFalse, reason: c.entry.id);
      expect((c.full ?? c.far)!.shown, isTrue, reason: c.entry.id);
    }
    // No joined mesh is bigger than the budget says (plus the one
    // triangle that filled it).
    for (final c in s.held) {
      for (final mesh in c.full?.meshes ?? const <TileMesh>[]) {
        expect(
          mesh.prepared.mesh.vertexCount,
          lessThanOrEqualTo(s.budgets.meshVertices + 3),
        );
      }
    }
    _checkPictures(s);
    expect(s.pictures.loads.values.every((n) => n == 1), isTrue);
    // The fog is the hour's, the sky is round the camera.
    expect(_scene.sky, map.look('day')!.sky);
    expect(s.skyView!.root.position.x, _camera.position.x);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('long drives across the whole world and back at 1.5 times the '
      'fastest car\'s top speed: ground under the car every frame, never a '
      'hole, and memory back where it was', () async {
    final speed = fastest * 1.5;
    final s = await _open();
    addTearDown(s.dispose);
    // Start at the left edge of the town row, on its road.
    const z = -51.5, x = 201.5;
    // (Arriving as the drive will arrive at its end, so the tiles kept a
    // little longer behind the car are the same both times.)
    await s.settle(-x, 60);
    await _drive(s, -x, 60, -x, z, speed);
    await _drive(s, -x, z, -245, z, speed);
    await s.settle(-245, z);
    final before = s.measure().toString();
    final fullBefore = s.fullIds, farBefore = s.farIds;
    final picturesBefore = s.pictures.files.toSet();
    _checkPictures(s);
    final rss = ProcessInfo.currentRss >> 20;
    final work = _Work();
    var held = 0;
    s.stats.clearWork();
    // West to east and back along the town's street (over the
    // Interchange), then north to south and back down a column of
    // works and town tiles.
    held += await _drive(s, -245, z, 245, z, speed, work: work);
    _checkPictures(s);
    held += await _drive(s, 245, z, -245, z, speed, work: work);
    held += await _drive(s, -245, z, -x, z, speed, work: work);
    held += await _drive(s, -x, z, -x, -195, speed, work: work);
    held += await _drive(s, -x, -195, -x, 195, speed, work: work);
    _checkPictures(s);
    held += await _drive(s, -x, 195, -x, z, speed, work: work);
    held += await _drive(s, -x, z, -245, z, speed, work: work);
    await s.settle(-245, z);
    final m = s.measure();
    // ignore: avoid_print
    print(
      'drove ${((490 * 2 + 390 * 2 + 2 * 43.5) / 1000).toStringAsFixed(2)} '
      'km at ${speed.toStringAsFixed(1)} m/s (${(speed * 3.6).round()} '
      'km/h; the fastest car does ${(fastest * 3.6).round()}): '
      '${work.all.length} frames, held for $held of them; ${s.stats.loads} '
      'tile loads, ${s.stats.drops} drops, a job '
      '${(s.stats.jobMsTotal / s.stats.jobs).round()} ms on average and '
      '${s.stats.jobMsMost.round()} ms at most; a frame\'s own work $work '
      '(wanted tiles ${s.stats.evaluateMsMost.toStringAsFixed(1)}, nodes '
      '${s.stats.buildMsMost.toStringAsFixed(1)}, colours '
      '${s.stats.blendMsMost.toStringAsFixed(1)} ms at most); at most '
      '${s.warmer.mostSent} vertices to the card in a frame; memory '
      '$rss MB before, ${ProcessInfo.currentRss >> 20} MB after',
    );
    // Everything is as it was: the same tiles, vertices, colour
    // tables and pictures, each held as often.
    expect(m.toString(), before);
    expect(s.fullIds, fullBefore);
    expect(s.farIds, farBefore);
    expect(s.pictures.files.toSet(), picturesBefore);
    _checkPictures(s);
    expect(s.stats.loads, greaterThan(30));
    expect(s.stats.drops, greaterThan(20));
    // The card got its meshes a budget's worth a frame.
    expect(
      s.warmer.mostSent,
      lessThanOrEqualTo(s.budgets.uploadVertices + s.budgets.meshVertices),
    );
    // (Held only when the disk and the workers are slower than the
    // car: on a quiet machine never; under other tests now and then.)
    expect(held, lessThan(work.all.length ~/ 4));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the real car and the whole session: over tile edges with marks '
      'on the road, lit by the hour', () async {
    final place = await WorldPlace.open(
      standinSource,
      _mapFile,
      gpu: false,
      hour: 22,
    );
    place.streamer.clock.hoursPerSecond = 0;
    final view = await CarView.build(
      await prepareCar(('car_hotHatch', exportBytes('car_hotHatch'))),
    );
    final s = DriveSession.inPlace(place, view);
    addTearDown(() {
      place.leave();
      view.dispose();
    });
    // It starts on a road near the world's middle.
    for (var i = 0; i < 30; i++) {
      s.advance(_frame, CarControls.none);
    }
    expect(s.car.wheelsOnGround, 4);
    expect(s.car.origin.distanceTo(Vec3.zero), lessThan(60));
    // Down the highway from the back of the world to its front: four
    // Interchange tiles, three tile edges.
    final roads = readRoads({'roads': map.roads});
    final lane = <Vec3>[];
    for (final id in ['2_0.hw', '2_1.hw', '2_2.hw', '2_3.hw']) {
      lane.addAll(
        roads
            .firstWhere((r) => r.id == id)
            .lanes
            .firstWhere((l) => l.points.first.z < l.points.last.z)
            .points,
      );
    }
    final start = lane[8];
    await place.streamer.settle(start.x, start.z);
    s.car.placeOn(place.ground, start.x, start.z, 0, below: start.y + 0.5);
    s.camera.snap();
    final d = LineDriver(lane, speed: 30)..index = 8;
    final tilesSeen = <int>{};
    var frames = 0;
    while (!d.done && frames < 3000) {
      var c = d.drive(s.car);
      // The rear wheels locked over each tile edge: marks on both sides
      // of it.
      final edge = (s.car.origin.z + 200) % 100;
      if (edge < 5 || edge > 95) c = c.copyWith(handbrake: 1);
      s
        ..advance(_frame, c)
        ..cull(16 / 9);
      tilesSeen.add(map.rowOf(s.car.origin.z));
      frames++;
      expect(place.problem, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 4));
    }
    // ignore: avoid_print
    print(
      'the session drove ${tilesSeen.length} tiles in $frames frames, held '
      '${s.held}, put back ${s.falls}; ${s.skids.pieces} pieces of marks '
      '(${s.skids.laidKinds})',
    );
    expect(tilesSeen.length, 4);
    expect(s.falls, 0);
    expect(s.skids.pieces, greaterThan(10));
    expect(s.skids.laidKinds, contains(startsWith('rubber')));
    // The car is in the night's light: its paint multiplied, its lit
    // lamps not.
    expect(place.streamer.blend.onThings, map.look('night')!.onThings);
    // Back on the road with the one button.
    final from = s.car.origin;
    s.car.placeOn(place.ground, from.x + 30, from.z - 20, 1);
    s.backOnRoad();
    for (var i = 0; i < 40; i++) {
      s.advance(_frame, CarControls.none);
    }
    expect(s.car.wheelsOnGround, 4);
    expect(
      place.ground.surfaceBelow(s.car.origin.x, s.car.origin.z, 1e9, _hit),
      isTrue,
    );
    expect(_hit.surface.road, isTrue);
    // Off the world's edge: caught and put back.
    await place.streamer.settle(-240, -51.5);
    s.car.placeOn(place.ground, -240, -51.5, -math.pi / 2, below: 0.6);
    for (var i = 0; i < 1500 && s.falls == 0; i++) {
      s.advance(_frame, const CarControls(throttle: 1));
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    expect(s.falls, 1);
    expect(place.streamer.world.onMap(s.car.origin.x, s.car.origin.z), isTrue);
    for (var i = 0; i < 40; i++) {
      s.advance(_frame, CarControls.none);
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    expect(s.car.wheelsOnGround, 4);
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the clock: which two times it is between, and the lamps switch '
      'at the hour the data gives', () async {
    final s = await _open(hour: 12);
    addTearDown(s.dispose);
    (String, String, bool) at(double hour) {
      s.clock.hour = hour;
      final b = s.clock.blend;
      return (b.fromKey, b.toKey, b.lightsOn);
    }

    final dusk = map.look('dusk')!.hour, dawn = map.look('dawn')!.hour;
    expect(at(12), ('day', 'dusk', false));
    expect(at(dusk - 0.01), ('day', 'dusk', false));
    expect(at(dusk + 0.01), ('dusk', 'night', true));
    expect(at(23.5), ('night', 'dawn', true));
    expect(at(2), ('night', 'dawn', true));
    expect(at(dawn - 0.01), ('night', 'dawn', true));
    // (At dawn the lamps go off: from there on its lights-off file.)
    expect(at(dawn + 0.01), ('dawn.lightsoff', 'day', false));
    s.clock.hour = (12 + dusk) / 2;
    expect(s.clock.blend.t, closeTo(0.5, 1e-9));
    s.clock.hour = 2;
    expect(s.clock.blend.t, closeTo(4 / 8, 1e-9));
    // Its light on added things, halfway from day to dusk.
    s.clock.hour = (12 + dusk) / 2;
    final mid = s.clock.blend.onThings;
    final a = map.look('day')!.onThings, b = map.look('dusk')!.onThings;
    for (final shift in [16, 8, 0]) {
      expect(
        (mid >> shift) & 255,
        closeTo((((a >> shift) & 255) + ((b >> shift) & 255)) / 2, 1),
      );
    }
    // It runs: a day in 24 minutes by default.
    s.clock
      ..hoursPerSecond = 1 / 60
      ..hour = 23.9
      ..advance(12);
    expect(s.clock.hour, closeTo(0.1, 1e-9));
  });

  test('at each time the tiles drawn are that time\'s whole export: every '
      'colour, the lamps and windows on or off', () async {
    const fullSource = FolderSource(standinFullFolder);
    final seen = <String>{};
    for (final (hour, key) in [
      (22.0, 'night'),
      (18.5, 'dusk'),
      (6.0, 'dawn.lightsoff'),
      (5.999999, 'dawn'),
      (12.0, 'day'),
    ]) {
      final s = await _open(hour: hour);
      await s.settle(0, 0);
      expect(s.error, isNull);
      final blend = s.blend;
      // (Just before dawn the clock is at the end of night-to-dawn.)
      final atEnd = key == 'dawn';
      expect(atEnd ? blend.toKey : blend.fromKey, key);
      final on = lightsOnAt(map, key);
      expect(blend.lightsOn, on);
      _frameAt(s, 0, 0, 0, 1);
      for (final c in s.held) {
        final view = c.full;
        if (view == null || !seen.add('${c.entry.file} $key')) continue;
        // What is drawn of it now: the meshes always there and the
        // lights' own, as the hour has them.
        final drawn = [
          for (final m in view.meshes)
            if (m.group == 0 || (m.group == 1) == on)
              (m.node.mesh!, const [0.0, 0.0, 0.0]),
        ];
        // That time's whole file, read as a file of its own.
        final sample = c.entry.file.split('/').last.split('.').first;
        final whole = key == 'day'
            ? await prepareTile(
                tileJobFor(
                  map,
                  standinSource,
                  TileRequest(
                    column: c.entry.column,
                    row: c.entry.row,
                    fromKey: 'day',
                    toKey: 'day',
                    blend: 0,
                  ),
                ),
              )
            : await prepareTile(
                TileJob(
                  source: fullSource,
                  id: sample,
                  file: '$sample.$key.glb',
                  baseKey: key,
                  baseLightsOn: on,
                  files: const {},
                  tableKeys: const [],
                  fromKey: key,
                  toKey: key,
                  blend: 0,
                  cell: 50,
                ),
              );
        final wanted = [
          for (final m in whole.model.meshes)
            // (The day's own file read with its lights' twins: the
            // ones shown by day.)
            if (key != 'day' || m.group != groupLightsOn)
              (m.mesh, const [0.0, 0.0, 0.0]),
        ];
        final reason = '${c.entry.id} ($sample) at $key';
        expect(
          drawn.fold(0, (n, m) => n + m.$1.triangleCount),
          wanted.fold(0, (n, m) => n + m.$1.triangleCount),
          reason: reason,
        );
        expect(_cornerSum(drawn), _cornerSum(wanted), reason: reason);
        // And the lights are what switches: some meshes only with
        // them on, some only with them off.
        expect(view.meshes.any((m) => m.group == 1), isTrue, reason: reason);
        // After a frame, none of the wrong ones shows.
        for (final m in view.root.visible ? view.meshes : const <TileMesh>[]) {
          if (m.group != 0 && (m.group == 1) != on) {
            expect(m.node.visible, isFalse, reason: reason);
          }
        }
      }
      // The sky and the fog are that time's.
      final look = map.look(key.split('.').first)!;
      expect(_scene.sky, look.sky);
      expect(_scene.fogColor, look.fog);
      s.dispose();
    }
    // Town streets, Interchange and The works, at every time.
    expect(seen, hasLength(15));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('day into night costs a frame a budget\'s worth of vertices, and '
      'ends exactly on the night\'s colours', () async {
    final s = await _open(hour: 17.5);
    addTearDown(s.dispose);
    await s.settle(0, 0);
    final vertices = s.measure().vertices;
    final sunAt = s.skyView!.moverNodes['sky_sun']!.rotation.clone();
    // An hour of the clock a second: dusk in one second, night in
    // four and a half.
    s.clock.hoursPerSecond = 1;
    s.stats.clearWork();
    final work = _Work();
    var frames = 0, mixing = 0, sent = 0;
    final skies = <int>{};
    while (s.clock.hour < 22 && s.clock.hour > 12) {
      _frameAt(s, 0, 0, 0, 0, work: work);
      if (s.warmer.lastSent > 0) mixing++;
      sent += s.warmer.lastSent;
      skies.add(_scene.sky);
      frames++;
      expect(s.error, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 8));
    }
    // Stop at night exactly and let the last colours through.
    s.clock
      ..hoursPerSecond = 0
      ..hour = 22;
    var after = 0;
    while (!s.settled && after < 2000) {
      _frameAt(s, 0, 0, 0, 0, work: work);
      sent += s.warmer.lastSent;
      after++;
      await Future<void>.delayed(const Duration(milliseconds: 4));
    }
    // ignore: avoid_print
    print(
      'dusk and night over $vertices vertices in $frames frames (4.5 '
      'game hours in 4.5 s): colours were mixed again and sent in $mixing '
      'of them, ${(sent / frames).round()} vertices a frame on average, '
      '${s.warmer.mostSent} at most (the budget is '
      '${s.budgets.uploadVertices}); at most ${s.stats.blendVerticesMost} '
      'vertices mixed in a frame, taking '
      '${s.stats.blendMsMost.toStringAsFixed(2)} ms at most; a frame\'s own '
      'work $work; $after more frames until every colour is the night\'s; '
      '${s.stats.tableLoads} tables read on the way',
    );
    expect(s.settled, isTrue);
    // Never more in a frame than the budgets (a mesh is never split).
    expect(
      s.stats.blendVerticesMost,
      lessThanOrEqualTo(s.budgets.blendVertices + s.budgets.meshVertices),
    );
    expect(
      s.warmer.mostSent,
      lessThanOrEqualTo(s.budgets.uploadVertices + s.budgets.meshVertices),
    );
    // The sky went through many colours on the way, and the sun moved.
    expect(skies.length, greaterThan(50));
    expect(_scene.sky, map.look('night')!.sky);
    final sunNow = s.skyView!.moverNodes['sky_sun']!.rotation;
    expect(
      (sunNow.x - sunAt.x).abs() + (sunNow.w - sunAt.w).abs(),
      greaterThan(0.05),
    );
    // Every mesh is exactly the night's colours now.
    for (final c in s.held) {
      for (final v in [c.full, c.far]) {
        if (v == null) continue;
        final night = v.tables['night']!;
        for (final m in v.meshes) {
          final ids = m.ids;
          if (ids == null) continue;
          final colours = m.node.mesh!.colors!;
          for (var i = 0; i < ids.length; i += 7) {
            expect(colours[i], night[ids[i]], reason: '${c.entry.id} ${v.far}');
          }
        }
        // (And only the tables in use are kept.)
        expect(v.tables.keys.toSet(), {'day', 'night', 'dawn'});
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a 2 km map costs a frame no more than a small one', () async {
    // The stand-in's tiles repeated to 1.2 km, 2 km and 4 km a side:
    // the same drive through the same tiles in the middle of each.
    final results = <int, (_Work, int, int, double)>{};
    for (final size in [12, 20, 40]) {
      final dir = await bigWorld(size, size);
      final parse = Stopwatch()..start();
      final s = await _open(
        source: FolderSource(dir.path),
        file: 'big.world.json',
      );
      final opened = parse.elapsedMilliseconds;
      // (The same tiles round the car in each: the pattern repeats
      // every 5 columns and 4 rows.)
      final c = (size ~/ 2) ~/ 5 * 5, r = (size ~/ 2) ~/ 4 * 4;
      final x0 = (c + 0.5) * 100 - size * 50, z0 = (r + 1.5) * 100 - size * 50;
      await s.settle(x0, z0 - 1.5);
      expect(s.error, isNull);
      final work = _Work();
      // Warm the code, then measure standing and driving 300 m.
      for (var i = 0; i < 120; i++) {
        _frameAt(s, x0, z0 - 1.5, 0, 0);
      }
      for (var i = 0; i < 400; i++) {
        _frameAt(s, x0, z0 - 1.5, 0, 0, work: work);
      }
      final cells = s.cells;
      final vertices = s.measure().vertices;
      final moving = _Work();
      await _drive(s, x0, z0 - 1.5, x0 + 300, z0 - 1.5, 30, work: moving);
      results[size] = (work, cells, vertices, moving.median);
      // ignore: avoid_print
      print(
        '${size * 100} m a side (${size * size} tiles, map opened in '
        '$opened ms): $cells squares looked after, standing: $work; '
        'driving at 30 m/s: $moving',
      );
      // Far out, where a 2 km world ends: still exact, still loading.
      if (size == 20) {
        await s.settle(940, 940);
        expect(s.error, isNull);
        expect(s.world.surfaceBelow(940, 940, 1e9, _hit), isTrue);
        expect(s.fullIds, contains('19_19'));
        final view = s.viewOf('19_19')!;
        expect(view.root.position.x, 950);
        // (Its meshes are in the tile's own space: no big numbers in
        // what the graphics card gets.)
        for (final m in view.meshes) {
          for (final p in m.prepared.mesh.positions) {
            expect(p.abs(), lessThan(120));
          }
        }
      }
      s.dispose();
      dir.deleteSync(recursive: true);
    }
    final small = results[12]!, big = results[20]!, huge = results[40]!;
    // No more squares looked after (how the far blocks lie round the
    // car differs a little from one to the next), as many vertices held
    // to within a few light tiles.
    for (final r in [small, big, huge]) {
      expect(r.$2, lessThanOrEqualTo(16 * 9 + 9));
      expect(r.$3, closeTo(small.$3, small.$3 * 0.03));
    }
    // A frame costs the same (measured medians, with room for noise).
    expect(big.$1.median, lessThan(small.$1.median * 1.5 + 0.15));
    expect(huge.$1.median, lessThan(small.$1.median * 1.5 + 0.15));
    expect(big.$4, lessThan(small.$4 * 1.5 + 0.3));
    expect(huge.$4, lessThan(small.$4 * 1.5 + 0.3));
  }, timeout: const Timeout(Duration(minutes: 15)));

  test(
    'a world without far tiles and without a time of day drives too',
    () async {
      final dir = await bigWorld(12, 12, bare: true);
      addTearDown(() => dir.deleteSync(recursive: true));
      final s = await _open(
        source: FolderSource(dir.path),
        file: 'big.world.json',
      );
      addTearDown(s.dispose);
      expect(s.map.looks, isEmpty);
      expect(s.map.hasFarTiles, isFalse);
      expect(s.map.time, 'day');
      await s.settle(-50, -50);
      expect(s.error, isNull);
      // In full as far as the budget says, nothing light, the fog nearer.
      expect(s.farIds, isEmpty);
      for (final t in s.map.tiles) {
        final dx = math.max(0.0, (-50 - t.atX).abs() - 50);
        final dz = math.max(0.0, (-50 - t.atZ).abs() - 50);
        final d = math.sqrt(dx * dx + dz * dz);
        if (d <= s.budgets.noFarRadius) expect(s.fullIds, contains(t.id));
        if (d > s.budgets.noFarRadius + s.budgets.keepMargin) {
          expect(s.fullIds, isNot(contains(t.id)));
        }
      }
      _frameAt(s, -50, -50, 0, 1);
      expect(_scene.fogFar, s.budgets.noFarRadius * s.budgets.fogFar);
      expect(s.blend.fromKey, 'day');
      expect(s.blend.lightsOn, isFalse);
      // The clock may run: nothing changes, nothing is read.
      s.clock.hoursPerSecond = 2;
      final held = await _drive(s, -50, -50, 150, -50, 40);
      expect(s.error, isNull);
      expect(s.stats.tableLoads, 0);
      expect(held, lessThan(60));
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test('far blocks: one light file for 4 x 4 tiles stands in for them '
      'beyond the far ring, and never leaves a hole', () async {
    final dir = await bigWorld(21, 21);
    addTearDown(() => dir.deleteSync(recursive: true));
    final s = await _open(
      source: FolderSource(dir.path),
      file: 'big.world.json',
    );
    addTearDown(s.dispose);
    final m = s.map;
    expect(m.blocks, hasLength(36));
    expect(m.blockStride, 1);
    expect(m.blockSpan, 400);
    // Standing in the middle of the block that holds the world's middle.
    final block = m.blockAt(10, 10)!;
    final x = (block.minX + block.maxX) / 2 + 3,
        z = (block.minZ + block.maxZ) / 2 + 3;
    await s.settle(x, z);
    expect(s.error, isNull);
    _frameAt(s, x, z, 0, 1);
    final b = s.budgets;
    for (final e in m.blocks) {
      final dx = math.max(0.0, math.max(e.minX - x, x - e.maxX));
      final dz = math.max(0.0, math.max(e.minZ - z, z - e.maxZ));
      final d = math.sqrt(dx * dx + dz * dz);
      // Loaded as far as the block distance.
      expect(s.blockIds.containsKey(e.id), d <= b.blockRadius, reason: e.id);
      for (final t in e.entries) {
        final far = s.viewOf(t.id, far: true);
        if (d <= b.farRadius) {
          // Near: every one of its tiles shows instead (in full or
          // light), the block itself hidden.
          expect(s.viewOf(t.id) ?? far, isNotNull, reason: t.id);
        } else {
          // Far: none of its tiles is held, the block shows.
          expect(far, isNull, reason: t.id);
        }
        if (d <= b.blockRadius) {
          expect(s.covered(t.column, t.row), isTrue, reason: t.id);
        }
      }
    }
    expect(s.blockIds[block.id], isFalse);
    // (Straight ahead of the camera, far off: on screen.)
    final ahead = m.blockAt(10, 20)!;
    expect(s.blockIds[ahead.id], isTrue);
    final held = s.measure();
    // ignore: avoid_print
    print('a 2.1 km world (441 tiles) from its middle: $held');
    // A block's worth of tiles more than the far ring alone, at most.
    expect(held.farTiles, lessThanOrEqualTo(16 * 9));
    expect(_scene.fogFar, b.blockRadius * b.fogFar);
    // Across four blocks and back at 1.5 times top speed.
    final work = _Work();
    final speed = fastest * 1.5;
    var stopped = await _drive(s, x, z, x + 800, z, speed, work: work);
    _checkPictures(s);
    stopped += await _drive(s, x + 800, z, x, z, speed, work: work);
    await s.settle(x, z);
    _frameAt(s, x, z, 0, 1);
    // ignore: avoid_print
    print(
      '1.6 km through it at ${speed.round()} m/s: held $stopped of '
      '${work.all.length} frames; a frame\'s own work $work; ${s.measure()}',
    );
    expect(s.measure().farBlocks, held.farBlocks);
    expect(s.blockIds[block.id], isFalse);
    _checkPictures(s);
  }, timeout: const Timeout(Duration(minutes: 10)));

  test(
    'the colour numbers: every byte comes back through the loader',
    () async {
      // (tile_prepare.dart hides each vertex's place in the colour tables
      // in its colour while engine3d's loader reads the file.)
      final t = map.tiles.first;
      final p = await prepareTile(
        tileJobFor(
          map,
          standinSource,
          const TileRequest(fromKey: 'day', toKey: 'day', blend: 0),
        ),
      );
      expect(p.id, t.id);
      var coloured = 0;
      final used = Uint8List(p.layout.length);
      for (final (i, m) in p.model.meshes.indexed) {
        final ids = p.ids[i];
        if (ids == null) continue;
        coloured++;
        for (final id in ids) {
          expect(id, lessThan(p.layout.length));
          used[id] = 1;
        }
        expect(m.mesh.colors, hasLength(ids.length));
      }
      expect(coloured, greaterThan(50));
      // Nearly every colour of the file is on some vertex that is drawn.
      final hit = used.fold(0, (a, b) => a + b);
      expect(hit, greaterThan(p.layout.length * 0.5));
    },
  );
}

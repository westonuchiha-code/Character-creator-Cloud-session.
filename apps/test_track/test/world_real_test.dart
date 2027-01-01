// The loader on a real folder from the Room Creator's own exporter
// (room_kit's `exportRoomWorld`: Town streets cut into 32 m tiles, at
// day with every other time beside it): read, driven with the real car
// over its tile edges, and taken through the day and the night, with
// its far tiles, its far block, its wet films left alone and its meshes
// joined over things.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' hide RailSection;
import 'package:test_track/src/exports/glb.dart';
import 'package:test_track/src/exports/world_files.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/scene/world/tile_prepare.dart';
import 'package:test_track/src/scene/world/world_streamer.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart' show Vec3;
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/rails.dart';
import 'package:test_track/src/world/roads.dart';

import 'support/driver.dart';
import 'support/exports.dart';

const _frame = 1 / 60;

void main() {
  late Directory dir;
  late WorldMap map;
  const file = 'Town streets.world.json';

  setUpAll(() {
    dir = Directory.systemTemp.createTempSync('test_track_real_world');
    final design = withTimeOfDay(
      roomSamples.firstWhere((s) => s.name == 'Town streets'),
      DayTime.day,
    );
    exportRoomWorld(
      design,
      tileSize: 32,
      write: (path, data) => File('${dir.path}/$path')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(data),
      read: (path) => File('${dir.path}/$path').readAsBytesSync(),
    );
    map = WorldMap.parse(
      File('${dir.path}/$file').readAsStringSync(),
      file: file,
    );
  });

  tearDownAll(() => dir.deleteSync(recursive: true));

  test('the map file reads: tiles of 32 m, every time, each with its '
      'light version, one far block over all', () {
    expect(map.tileSize, 32);
    expect(map.columns * map.rows, map.tiles.length);
    expect(map.hasFarTiles, isTrue);
    expect(map.blocks.single.entries.toSet(), map.tiles.toSet());
    expect(map.time, 'day');
    expect(
      map.looks.map((l) => l.name),
      containsAll(['dawn', 'dusk', 'night']),
    );
    expect(map.sky, isNotNull);
    expect(map.backdrop, isNotNull);
    expect(map.roads, isNotEmpty);
    expect(map.skidMarks, isNotNull);
    for (final t in map.tiles) {
      expect(t.times.keys.toSet(), {
        'dawn',
        'dawn.lightsoff',
        'dusk',
        'night',
      }, reason: t.id);
      expect(File('${dir.path}/${t.file}').existsSync(), isTrue);
      expect(t.far, isNotNull, reason: t.id);
      expect(t.far!.times.keys.toSet(), t.times.keys.toSet());
    }
    // ignore: avoid_print
    print(
      '${map.columns} x ${map.rows} tiles of ${map.tileSize} m, '
      '${map.tiles.map((t) => t.triangles).reduce(math.max)} triangles in '
      'the heaviest, ${(jsonDecode(File('${dir.path}/$file').readAsStringSync()) as Map)['pictures'].length} pictures',
    );
  });

  test('it loads, the real car drives its streets over the tile edges, '
      'and the clock takes it through the night and back', () async {
    final load = Stopwatch()..start();
    final place = await WorldPlace.open(
      FolderSource(dir.path),
      file,
      gpu: false,
      hour: 12,
    );
    final loaded = load.elapsedMilliseconds;
    final st = place.streamer;
    st.clock.hoursPerSecond = 0;
    final view = await CarView.build(
      await prepareCar(('car_hotHatch', exportBytes('car_hotHatch'))),
    );
    final s = DriveSession.inPlace(place, view);
    addTearDown(() {
      place.leave();
      view.dispose();
    });
    expect(place.problem, isNull);
    // The ground far out has pictures of its own, found beside the map.
    final far = st.backdropView!;
    expect(far.pictureFiles, isNotEmpty);
    for (final f in far.pictureFiles) {
      expect(File('${dir.path}/$f').existsSync(), isTrue, reason: f);
    }
    expect(
      far.meshes.where((m) => m.node.material!.texture != null),
      isNotEmpty,
    );
    // The wet films and puddles are in files of their own that nothing
    // here asks for: none of them is drawn.
    var wet = 0;
    for (final t in (map.raw['tiles']! as List).cast<Json>()) {
      if (t['weather'] != null) wet++;
    }
    expect(wet, greaterThan(4));
    for (final c in st.held) {
      for (final v in [?c.full, ?c.far]) {
        for (final m in v.meshes) {
          final name = m.node.material!.name;
          expect(name, isNot(anyOf(contains('wetshine'), contains('puddle'))));
        }
      }
    }
    final first = st.measure().toString();
    for (var i = 0; i < 30; i++) {
      s.advance(_frame, CarControls.none);
    }
    expect(s.car.wheelsOnGround, 4);

    // Along every road's lanes, end to end.
    final hit = GroundHit();
    final tiles = <(int, int)>{};
    var frames = 0, edges = 0, lanes = 0, air = 0;
    for (final (road, lane) in [
      for (final r in readRoads({'roads': map.roads}))
        for (final l in r.lanes) (r, l.points),
    ]) {
      if (lane.length < 12) continue;
      lanes++;
      final start = lane[2], next = lane[3];
      await st.settle(start.x, start.z);
      s.car.placeOn(
        place.ground,
        start.x,
        start.z,
        math.atan2(next.x - start.x, next.z - start.z),
        below: start.y + 0.5,
      );
      s.camera.snap();
      // (The ring slower: its tight bend at 50 km/h ends against
      // the street lamp beside its kerb.)
      final d = LineDriver(lane, speed: road.loop ? 10 : 14)..index = 2;
      var tile = (map.columnOf(start.x), map.rowOf(start.z));
      for (var i = 0; i < 2400 && !d.done; i++) {
        s
          ..advance(_frame, d.drive(s.car))
          ..cull(16 / 9);
        frames++;
        final o = s.car.origin;
        final now = (map.columnOf(o.x), map.rowOf(o.z));
        if (now != tile) {
          edges++;
          tile = now;
        }
        tiles.add(now);
        if (s.car.wheelsOnGround == 0) air++;
        expect(place.problem, isNull);
        expect(
          place.ground.surfaceBelow(o.x, o.z, o.y + 1.5, hit),
          isTrue,
          reason: 'no ground under the car at (${o.x}, ${o.z}) on ${road.id}',
        );
        expect(o.y, greaterThan(hit.y - 0.3), reason: road.id);
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      expect(
        d.done,
        isTrue,
        reason: 'the car did not reach the end of ${road.id}',
      );
    }
    expect(s.held, 0);
    expect(s.falls, 0);
    expect(edges, greaterThan(6));
    expect(air, lessThan(frames ~/ 50));

    // The time of day: every colour of everything loaded, added up, at
    // noon, at dusk, at midnight, and at noon again.
    int colours() {
      var sum = 0;
      void add(Node n) {
        final c = n.mesh?.colors;
        if (c != null) {
          for (final v in c) {
            sum = (sum * 31 + (v & 0xFFFFFF)) & 0x3FFFFFFFFFFFF;
          }
        }
        n.children.forEach(add);
      }

      add(st.root);
      return sum;
    }

    Future<int> at(double hour) async {
      st.clock.hour = hour;
      final o = s.car.origin;
      for (var i = 0; i < 4000; i++) {
        st.update(_frame, o.x, o.z, 0, 0);
        s.cull(16 / 9);
        if (st.settled) break;
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      expect(st.settled, isTrue, reason: 'hour $hour');
      expect(place.problem, isNull);
      return colours();
    }

    final noon = await at(12);
    expect(st.blend.lightsOn, isFalse);
    final dusk = await at(map.look('dusk')!.hour);
    final night = await at(map.look('night')!.hour);
    expect(st.blend.lightsOn, isTrue);
    expect(st.blend.onThings, map.look('night')!.onThings);
    final half = await at(
      (map.look('dusk')!.hour + map.look('night')!.hour) / 2,
    );
    final again = await at(12);
    expect({noon, dusk, night, half}.length, 4);
    expect(again, noon);
    // ignore: avoid_print
    print(
      'the real folder: opened and loaded in $loaded ms ($first); $lanes '
      'roads driven in $frames frames over $edges tile edges and '
      '${tiles.length} tiles, held ${s.held}, put back ${s.falls}; noon, '
      'dusk, night and noon again: now ${st.measure()}, '
      '${st.stats.tableLoads} time files read',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('guardrails: each section in one tile, whole over the edges; broken '
      'ones stay broken when their tile comes back, and a new start is '
      'whole', () async {
    Future<WorldPlace> open() async => WorldPlace.open(
      FolderSource(dir.path),
      file,
      gpu: false,
      hour: 12,
      // (So small that a tile unloads when the car is across the town.)
      budgets: const WorldBudgets(nearRadius: 12, farRadius: 30),
    );
    final place = await open();
    final st = place.streamer..clock.hoursPerSecond = 0;
    final view = await CarView.build(
      await prepareCar(('car_hotHatch', exportBytes('car_hotHatch'))),
    );
    final s = DriveSession.inPlace(place, view);
    addTearDown(view.dispose);
    expect(place.railPieces!.names, contains('railpiece_torn'));

    // Every section of the area, once.
    final whole = area('town_streets').rails;
    final found = <String, (TileEntry, Vec3)>{};
    for (final t in map.tiles) {
      await st.settle(t.atX, t.atZ);
      for (final p in st.world.tiles) {
        for (final r in p.area.rails) {
          final was = found[r.id];
          expect(was == null || identical(was.$1, p.entry), isTrue);
          found[r.id] = (p.entry, (r.from + r.to) / 2 + p.offset);
        }
      }
    }
    expect(found.keys.toSet(), {for (final r in whole) r.id});
    for (final r in whole) {
      expect(
        (found[r.id]!.$2 - (r.from + r.to) / 2).length,
        lessThan(0.01),
        reason: r.id,
      );
      // Its wall is met all along it, over a tile's edge too.
      final at = (r.from + r.to) / 2;
      await st.settle(at.x, at.z);
      final wall = WallHit();
      for (var k = 0; k <= 10; k++) {
        final p = r.from + (r.to - r.from) * (k / 10);
        final q = p + r.front * 0.5;
        expect(
          st.world.deepestWall(
            q.x,
            q.z,
            q.x,
            q.z,
            0.7,
            p.y + 0.3,
            p.y + 1,
            0,
            0,
            wall,
          ),
          isTrue,
          reason: '${r.id} at ${k * 10}%',
        );
        expect(wall.breakable, isNotNull);
      }
    }

    // One broken, left behind, and come back to.
    final id = whole.firstWhere((r) => r.previous != null && r.open).id;
    final (entry, at) = found[id]!;
    await st.settle(at.x, at.z);
    RailSection? here() => [
      for (final p in st.world.tiles)
        for (final r in p.area.rails)
          if (r.id == id) r,
    ].firstOrNull;
    List<int> drawn(RailSection r) => [
      for (final n in st.viewOf(entry.id)!.rails!.nodes[r.node]!)
        ...n.mesh!.indices.sublist(r.first * 3, (r.first + r.count) * 3),
    ];
    final before = here()!;
    expect(drawn(before).toSet().length, greaterThan(3));
    before.hit(100);
    s.advance(1e-4, CarControls.none);
    expect(drawn(before).toSet(), hasLength(1));
    expect(st.viewOf(entry.id)!.rails!.broken, 1);
    // (The colours of the hour mixed again: still gone.)
    st.clock.hour = 18.6;
    await st.settle(at.x, at.z);
    expect(drawn(before).toSet(), hasLength(1));

    await st.settle(-at.x, -at.z);
    expect(here(), isNull, reason: 'its tile is away');
    await st.settle(at.x, at.z);
    final back = here()!;
    expect(identical(back, before), isFalse);
    expect(back.stops, isFalse);
    expect(drawn(back).toSet(), hasLength(1));
    expect(st.viewOf(entry.id)!.rails!.broken, 1);
    place.leave();

    // Started again: whole.
    final again = await open();
    await again.streamer.settle(at.x, at.z);
    expect(again.rails.states, isEmpty);
    expect(
      again.streamer.world.tiles
          .expand((p) => p.area.rails)
          .every((r) => r.stops),
      isTrue,
    );
    again.leave();
  });

  test('meshes joined over things (`merged_<n>`): all of a tile is drawn, '
      'and what they were is hit where it stands', () async {
    // Drawn: every shown triangle of every tile with any area.
    var joined = 0;
    final found = <WallKind, List<(String, List<double>)>>{};
    for (final t in map.tiles) {
      final bytes = File('${dir.path}/${t.file}').readAsBytesSync();
      final glb = GlbFile.parse(bytes);
      final merged = (glb.extras['merged'] as List?) ?? const [];
      joined += merged.length;
      var shown = 0;
      void walk(int i) {
        if (glb.hidden(i)) return;
        glb.forEachTriangle(i, (_, ax, ay, az, bx, by, bz, cx, cy, cz) {
          final a = Vec3(ax, ay, az);
          final k = (Vec3(bx, by, bz) - a).cross(Vec3(cx, cy, cz) - a);
          if (k.length > 1e-8) shown++;
        });
        glb.childrenOf(i).forEach(walk);
      }

      glb.roots.forEach(walk);
      final p = await prepareTile(
        tileJobFor(
          map,
          FolderSource(dir.path),
          TileRequest(
            column: t.column,
            row: t.row,
            fromKey: 'day',
            toKey: 'day',
            blend: 0,
          ),
        ),
      );
      final drawn = p.model.meshes
          .where((m) => m.group != groupLightsOn)
          .fold(0, (n, m) => n + m.mesh.triangleCount);
      expect(drawn, closeTo(shown, 60), reason: t.id);
      p.area!.forEachWall((ax, az, bx, bz, yMin, yMax, half, kind, source) {
        (found[kind] ??= []).add((
          source,
          [ax + t.atX, az + t.atZ, bx + t.atX, bz + t.atZ, yMin, yMax],
        ));
      });
    }
    expect(joined, greaterThan(5));
    // Hit: the very walls the same area has as one file.
    final design = roomSamples.firstWhere((s) => s.name == 'Town streets');
    final whole = Area.read('town', exportRoomGlb(design));
    final want = <WallKind, List<(String, List<double>)>>{};
    whole.forEachWall((ax, az, bx, bz, yMin, yMax, half, kind, source) {
      (want[kind] ??= []).add((source, [ax, az, bx, bz, yMin, yMax]));
    });
    for (final kind in [WallKind.building, WallKind.object]) {
      expect(want[kind], isNotEmpty);
      expect(found[kind]!.length, want[kind]!.length, reason: kind.name);
      for (final (source, at) in found[kind]!) {
        expect(
          want[kind]!.any(
            (w) =>
                w.$1 == source &&
                [for (var i = 0; i < 6; i++) (w.$2[i] - at[i]).abs()]
                    .every((d) => d < 0.005),
          ),
          isTrue,
          reason: '$source at $at',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('what stands on a seam: a tile near the car always has the tiles '
      'round it that reach over it, for the ground and on screen', () async {
    // Which tiles reach over which (a building whose middle is in one
    // tile is whole in it, with the ground under it).
    final half = map.tileSize / 2;
    bool over(TileEntry n, TileEntry t, double by) {
      final (x0, z0, x1, z1) = map.reachOf(n);
      return x0 < t.atX + half - by &&
          x1 > t.atX - half + by &&
          z0 < t.atZ + half - by &&
          z1 > t.atZ - half + by;
    }

    List<TileEntry> round(TileEntry t) => [
      for (var dr = -1; dr <= 1; dr++)
        for (var dc = -1; dc <= 1; dc++)
          if ((dc != 0 || dr != 0) &&
              map.tileAt(t.column + dc, t.row + dr) != null)
            map.tileAt(t.column + dc, t.row + dr)!,
    ];
    final leaning = [
      for (final t in map.tiles)
        for (final n in round(t))
          if (over(n, t, 0.1)) (n, t),
    ];
    expect(leaning, isNotEmpty, reason: 'nothing stands on a seam here');

    // Small rings, so that the 32 m tiles come and go as it drives.
    const budgets = WorldBudgets(nearRadius: 24, noFarRadius: 24);
    final st = await WorldStreamer.open(
      FolderSource(dir.path),
      file,
      gpu: false,
      hour: 12,
      budgets: budgets,
    );
    addTearDown(st.dispose);
    st.clock.hoursPerSecond = 0;
    final scene = Scene();
    final camera = Camera();
    final hit = GroundHit();
    const speed = 69.0;
    var frames = 0, held = 0, checkedGround = 0, checkedShown = 0;
    final w = map.width / 2 - 2, d = map.depth / 2 - 2;
    // Along and across, and corner to corner, there and back.
    for (final (x0, z0, x1, z1) in [
      (-w, 1.5, w, 1.5),
      (w, 30.0, -w, 30.0),
      (1.5, -d, 1.5, d),
      (-w, -d, w, d),
      (w, -d, -w, d),
      (-w, 1.5, w, 1.5),
    ]) {
      await st.settle(x0, z0);
      final length = math.sqrt((x1 - x0) * (x1 - x0) + (z1 - z0) * (z1 - z0));
      final vx = (x1 - x0) / length * speed, vz = (z1 - z0) / length * speed;
      var gone = 0.0;
      while (gone < length) {
        final x = x0 + vx / speed * gone, z = z0 + vz / speed * gone;
        st.update(_frame, x, z, vx, vz);
        final ready = st.groundReady(x, z, vx, vz);
        camera
          ..position = Vector3(x, 3, z)
          ..yaw = math.atan2(-vx, -vz);
        st.show(scene, camera, 16 / 9);
        frames++;
        expect(st.error, isNull);
        if (ready) {
          gone += speed * _frame;
          // The ground: the car's tile, and every tile round it that
          // reaches to within a car's length of the car.
          final t = map.tileAt(map.columnOf(x), map.rowOf(z));
          if (t != null) {
            expect(st.world.tileAt(t.column, t.row), isNotNull);
            expect(st.world.surfaceBelow(x, z, 1e9, hit), isTrue);
            for (final n in round(t)) {
              final (a, b, c, e) = map.reachOf(n);
              if (x > a - 4 && x < c + 4 && z > b - 4 && z < e + 4) {
                checkedGround++;
                expect(
                  st.world.tileAt(n.column, n.row),
                  isNotNull,
                  reason:
                      'at (${x.round()}, ${z.round()}) tile ${n.id} '
                      'reaches the car and is not here',
                );
              }
            }
          }
        } else {
          held++;
        }
        // On screen: a tile near the car shows in full only with the
        // tiles that reach over it.
        final cells = {for (final c in st.held) c.entry.id: c};
        for (final c in cells.values) {
          if (!c.up) continue;
          final dx = math.max(0.0, (x - c.entry.atX).abs() - half);
          final dz = math.max(0.0, (z - c.entry.atZ).abs() - half);
          if (dx * dx + dz * dz > budgets.nearRadius * budgets.nearRadius) {
            continue;
          }
          for (final n in round(c.entry)) {
            if (!over(n, c.entry, 0.1)) continue;
            checkedShown++;
            expect(
              cells[n.id]?.full?.shown ?? false,
              isTrue,
              reason:
                  'tile ${c.entry.id} is shown without ${n.id}, which '
                  'reaches over it',
            );
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 4));
      }
    }
    // ignore: avoid_print
    print(
      '${leaning.length} pairs of tiles where one reaches over the other '
      '(${leaning.take(4).map((p) => '${p.$1.id} over ${p.$2.id}').join(', ')}...); '
      '$frames frames at ${speed.round()} m/s, held $held; $checkedGround '
      'times a tile that reaches the car was looked for and was there, '
      '$checkedShown times a tile on screen had the one that reaches over '
      'it; ${st.stats.loads} loads, ${st.stats.drops} drops',
    );
    expect(checkedGround, greaterThan(0));
    expect(checkedShown, greaterThan(0));
    expect(st.stats.drops, greaterThan(10));
  }, timeout: const Timeout(Duration(minutes: 10)));
}

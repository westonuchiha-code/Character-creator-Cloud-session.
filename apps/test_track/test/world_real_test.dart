// The loader on a real folder from the Room Creator's own exporter
// (room_kit's `exportRoomWorld`: Town streets cut into 32 m tiles, at
// day with every other time beside it): read, driven with the real car
// over its tile edges, and taken through the day and the night. Real
// folders have no light versions of their tiles and no far blocks.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:test_track/src/exports/world_files.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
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

  test('the map file reads: tiles of 32 m, every time, no light versions', () {
    expect(map.tileSize, 32);
    expect(map.columns * map.rows, map.tiles.length);
    expect(map.hasFarTiles, isFalse);
    expect(map.blocks, isEmpty);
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
    final first = st.measure().toString();
    for (var i = 0; i < 30; i++) {
      s.advance(_frame, CarControls.none);
    }
    expect(s.car.wheelsOnGround, 4);

    // Along every road's first lane, end to end.
    final hit = GroundHit();
    final tiles = <(int, int)>{};
    var frames = 0, edges = 0, lanes = 0, air = 0;
    for (final road in readRoads({'roads': map.roads})) {
      final lane = road.lanes.first.points;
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
      final d = LineDriver(lane, speed: 14)..index = 2;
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
}

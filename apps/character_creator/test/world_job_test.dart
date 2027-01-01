// "Export in tiles": the job writes in the background, with several
// helpers, the very files one plain run of the exporter writes; the next
// one writes only what changed; a stopped one is gone on with.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart' show IoLockerFs;
import 'package:character_creator/src/rooms/world_job.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:room_kit/room_kit.dart';

/// 160 m a side: five tiles of 32 m each way, in four far blocks.
RoomDesign _area() {
  var d = const RoomDesign(
    name: 'Job town',
    width: 320,
    depth: 320,
    floor: 'phGrass',
    outdoor: true,
  );
  d = d.copyWith(
    streets: const [
      RoomStreet(id: 'a', points: [(6, 100), (314, 100)]),
      RoomStreet(id: 'b', points: [(160, 6), (160, 314)]),
    ],
    buildings: [BuildingType.values.first.make('house', 190, 130)],
    objects: const [
      PlacedObject(id: 'tree', type: 'ntTreePine', x: 288, z: 288),
      PlacedObject(id: 'lamp', type: 'sfLampPost', x: 32, z: 90),
    ],
  );
  return withTimeOfDay(repairRoom(d), DayTime.day);
}

/// The files of the world in [dir] a game loads, by their paths.
Map<String, Uint8List> _files(Directory dir) => {
  for (final f in dir.listSync(recursive: true).whereType<File>())
    if (p.relative(f.path, from: dir.path).replaceAll(r'\', '/') case final n
        when !n.startsWith('work/'))
      n: f.readAsBytesSync(),
};

void _same(Map<String, Uint8List> got, Map<String, Uint8List> want) {
  expect(got.keys.toSet(), want.keys.toSet());
  for (final e in want.entries) {
    expect(
      base64Encode(got[e.key]!) == base64Encode(e.value),
      isTrue,
      reason: e.key,
    );
  }
}

void main() {
  final d = _area();
  late Directory root;
  late Map<String, Uint8List> want;

  Map<String, Uint8List> plain(
    RoomDesign d, [
    List<String> times = const ['night'],
  ]) {
    final files = <String, Uint8List>{};
    exportRoomWorld(
      d,
      tileSize: 32,
      times: times,
      write: (path, bytes) => files[path] = bytes,
      read: (path) => files[path]!,
    );
    return files..removeWhere((k, _) => k.startsWith('work/'));
  }

  WorldOrder order(
    RoomDesign d, {
    List<String> times = const ['night'],
    bool everything = false,
  }) => WorldOrder(
    d,
    folder: p.join(root.path, 'Job town world'),
    name: d.name,
    tileSize: 32,
    times: times,
    everything: everything,
  );

  setUpAll(() {
    root = Directory.systemTemp.createTempSync('world_job_test');
    want = plain(d);
  });
  tearDownAll(() => root.deleteSync(recursive: true));

  final moved = d.withObject(
    d.objects.firstWhere((o) => o.id == 'tree').copyWith(x: 292),
  );

  test(
    'stopped half way, gone on with, it is the exporter\'s own world',
    () async {
      final first = WorldJob(order(d), helpers: 1);
      var stopAt = 0;
      first.addListener(() {
        if (first.done == 2 && !first.stopping) {
          stopAt = first.done;
          first.stop();
        }
      });
      // (The thread the page is on stays free all the while.)
      var beats = 0, longest = 0;
      final sw = Stopwatch()..start();
      final beat = Timer.periodic(const Duration(milliseconds: 20), (_) {
        beats++;
        if (sw.elapsedMilliseconds > longest) longest = sw.elapsedMilliseconds;
        sw.reset();
      });
      await first.run();
      beat.cancel();
      expect(first.error, isNull);
      expect(first.stopped, isTrue);
      expect(first.total, 25);
      expect(stopAt, 2);
      expect(first.done, lessThan(25));
      expect(beats, greaterThan(20));
      expect(longest, lessThan(1000), reason: 'the page would have frozen');
      expect(WorldJob.running, isNull);

      final plan = worldPlanJob(order(d));
      expect(plan.there, isTrue);
      expect(plan.tiles.length, 25 - first.done);

      final again = WorldJob(order(d), helpers: 2);
      await again.run();
      expect(again.error, isNull);
      expect(again.done, again.total);
      expect(again.total, 25 - first.done);
      _same(_files(Directory(order(d).folder)), want);
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test('nothing changed: no tile; a tree moved: its tiles, and the world is '
      'the changed area\'s', () async {
    expect(worldPlanJob(order(d)).tiles, isEmpty);
    expect(worldPlanJob(order(d, everything: true)).tiles, hasLength(25));
    final job = WorldJob(order(moved), helpers: 2);
    await job.run();
    expect(job.error, isNull);
    expect(job.total, inInclusiveRange(1, 10));
    _same(_files(Directory(order(d).folder)), plain(moved));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('without its night any more: those files go; copied to a shared '
      'folder, only what it lacks is sent', () async {
    final shared = Directory(p.join(root.path, 'shared'))..createSync();
    final to = (IoLockerFs(shared), 'Worlds/Job town world');
    final job = WorldJob(order(moved, times: const []), copyTo: to, helpers: 2);
    await job.run();
    expect(job.error, isNull);
    final day = plain(moved, const []);
    _same(_files(Directory(order(d).folder)), day);
    final there = Directory(p.join(shared.path, 'Worlds', 'Job town world'));
    _same(_files(there), day);
    // (And back again: a few files, not all.)
    final was = {
      for (final f in there.listSync(recursive: true).whereType<File>())
        f.path: f.statSync().modified,
    };
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    final back = WorldJob(order(d, times: const []), copyTo: to, helpers: 2);
    await back.run();
    expect(back.error, isNull);
    _same(_files(there), plain(d, const []));
    final sent = [
      for (final f in there.listSync(recursive: true).whereType<File>())
        if (was[f.path] != f.statSync().modified) f.path,
    ];
    expect(sent.length, lessThan(was.length ~/ 2));
  }, timeout: const Timeout(Duration(minutes: 10)));
}

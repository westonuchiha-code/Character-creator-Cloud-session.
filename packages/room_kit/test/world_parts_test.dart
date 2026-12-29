// A world exported in parts (WORLD_FORMAT.md, "Exporting part of a
// world"): several runs that share the tiles and a last one that joins
// the map leave the very files one run leaves; some tiles exported again
// into a whole folder leave it as it was, and after a change to the area
// there, as the changed area exported whole.
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_area.dart';

class _Folder {
  _Folder([Map<String, Uint8List>? from]) : files = {...?from};
  final Map<String, Uint8List> files;

  Map<String, Object?> export(
    RoomDesign d, {
    Set<String>? only,
    (int, int)? part,
    bool join = false,
    FacetLook look = FacetLook.ps1,
    List<String> times = const [],
  }) => exportRoomWorld(
    d,
    tileSize: 48,
    look: look,
    times: times,
    only: only,
    part: part,
    join: join,
    write: (path, bytes) => files[path] = bytes,
    read: (path) => files[path]!,
  );
}

void _same(_Folder got, _Folder want, {bool more = false}) {
  if (!more) expect(got.files.keys.toSet(), want.files.keys.toSet());
  for (final e in want.files.entries) {
    expect(got.files.containsKey(e.key), isTrue, reason: '${e.key} is missing');
    expect(
      got.files[e.key]!.length,
      e.value.length,
      reason: '${e.key}: its size',
    );
    var same = true;
    final a = got.files[e.key]!, b = e.value;
    for (var i = 0; i < b.length && same; i++) {
      same = a[i] == b[i];
    }
    expect(same, isTrue, reason: '${e.key}: its bytes');
  }
}

void main() {
  // (208 m a side in 48 m tiles: five each way, two far blocks each way.)
  final d = withTimeOfDay(worldArea(416, 416, block: 128), DayTime.day);
  final whole = _Folder();

  setUpAll(() => whole.export(d));

  test('runs that share the tiles, joined, leave what one run leaves', () {
    final parts = _Folder();
    expect(parts.export(d, part: (1, 2)), isEmpty);
    final first = parts.files.keys.where((k) => k.startsWith('tiles/')).length;
    expect(first, greaterThan(0));
    expect(parts.files.keys.where((k) => k.endsWith('.world.json')), isEmpty);
    // (Not whole yet: the map cannot be made.)
    expect(() => parts.export(d, join: true), throwsStateError);
    parts.export(d, part: (2, 2));
    expect(
      parts.files.keys.where((k) => k.startsWith('tiles/')).length,
      greaterThan(first),
    );
    parts.export(d, join: true);
    _same(parts, whole);
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('tiles exported again leave the folder as it was', () {
    final again = _Folder(whole.files);
    var written = 0;
    final before = {...again.files};
    again.export(d, only: {'2_2', '0_0'});
    for (final e in again.files.entries) {
      if (!identical(before[e.key], e.value)) written++;
    }
    // (Two tiles, their far files, bits and entries, their blocks, the
    // files there are once, the map: not the other 23 tiles.)
    expect(written, lessThan(40));
    _same(again, whole);
    expect(() => again.export(d, only: {'9_9'}), throwsArgumentError);
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('after a change, its tiles exported again are the area\'s whole', () {
    // A tree well inside a tile, moved a metre.
    final grid = WorldGrid(d.widthM, d.depthM, 48);
    final tree = d.objects.firstWhere((o) {
      if (!o.type.startsWith('ntTree')) return false;
      final (x, _, z, _) = objectPlacement(d, o);
      final at = grid.at(grid.tileAt(x, z));
      return (x - at.x).abs() < 14 &&
          (z - at.z).abs() < 14 &&
          x < d.widthM / 2 - 40 &&
          z < d.depthM / 2 - 40;
    });
    final changed = d.copyWith(
      objects: [
        for (final o in d.objects)
          if (o.id == tree.id) o.copyWith(x: o.x + 2) else o,
      ],
    );
    final (x, _, z, _) = objectPlacement(d, tree);
    final tiles = worldTilesIn(
      changed,
      48,
      RoomRegion(x - 6, z - 6, x + 7, z + 6),
    );
    expect(tiles, hasLength(1));
    final again = _Folder(whole.files)..export(changed, only: tiles);
    final want = _Folder()..export(changed);
    // (Pictures no tile uses any more may stay in the folder: the map
    // does not name them.)
    _same(again, want, more: true);
    expect(
      again.files.keys.where((k) => !want.files.containsKey(k)),
      everyElement(startsWith('pictures/')),
    );
  }, timeout: const Timeout(Duration(minutes: 20)));

  // The clean look's streets hold only the corners they need
  // (street_merge.dart), weighed a tile at a time: what a tile keeps
  // must not depend on which tiles a run writes, and its night file,
  // its wet file, its far file and its merged meshes are made from the
  // lighter streets.
  test('the clean look: runs that share the tiles leave what one run '
      'leaves, night files and all', () {
    const look = FacetLook.clean, times = ['night'];
    final one = _Folder()..export(d, look: look, times: times);
    final parts = _Folder()
      ..export(d, part: (1, 2), look: look, times: times)
      ..export(d, part: (2, 2), look: look, times: times)
      ..export(d, join: true, look: look, times: times);
    _same(parts, one);
    // (And one tile again into the whole folder leaves it as it was.)
    final again = _Folder(one.files)
      ..export(d, only: {'2_2'}, look: look, times: times);
    _same(again, one);
    // (Lighter than the streets of the other look's files.)
    int streets(_Folder f) => [
      for (final e in f.files.entries)
        if (RegExp(r'^tiles/\d+_\d+\.glb$').hasMatch(e.key)) e.value.length,
    ].fold(0, (a, b) => a + b);
    expect(streets(one), lessThan(streets(whole)));
    expect(
      one.files.keys.where((k) => k.endsWith('.wet.night.glb')),
      isNotEmpty,
    );
    expect(
      one.files.keys.where((k) => k.endsWith('.far.night.glb')),
      isNotEmpty,
    );
  }, timeout: const Timeout(Duration(minutes: 40)));
}

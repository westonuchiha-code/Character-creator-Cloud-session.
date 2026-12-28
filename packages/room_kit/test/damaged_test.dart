// Damaged files: any value of a room's file may be of the wrong kind or
// past counting; the room still reads (that value its usual one), is made
// whole, and making it whole once is enough.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _bad = <Object?>[
  'x',
  true,
  [1],
  {'a': 1},
  double.infinity,
  double.nan,
  -1e300,
  -7,
  null,
];

/// Every place in [j] once a kind of place (list items as one).
void _places(
  Object? j,
  String path,
  Set<String> seen,
  void Function(String path, void Function(Object? v) put, Object? was) visit,
) {
  void at(Object? was, String p, void Function(Object? v) put) {
    if (seen.add(p)) visit(p, put, was);
    _places(was, p, seen, visit);
  }

  if (j is Map) {
    for (final k in j.keys.toList()) {
      at(j[k], '$path.$k', (v) => j[k] = v);
    }
  } else if (j is List) {
    for (var i = 0; i < j.length; i++) {
      at(j[i], '$path.*${j.length == 2 ? i : ''}', (v) => j[i] = v);
    }
  }
}

void main() {
  final whole = <RoomDesign>[
    mezzanineSample,
    garageSample,
    yardSample,
    boatPondSample,
    meadowHollowSample.copyWith(
      marks: const [RoomMark(MarkKind.exit, 1, 2, to: 'Town')],
    ),
    townEdgeSample,
    trackSample,
    interchangeSample,
    forestSample,
    townStreetBattle,
    dungeonBuildings.first.rooms[1].design,
  ];

  for (final d in whole) {
    test('any wrong value in the file: ${d.name}', () {
      final j = jsonDecode(jsonEncode(d.toJson()));
      _places(j, '', {}, (path, put, was) {
        for (final v in _bad) {
          put(v);
          try {
            final r = RoomDesign.fromJson(j);
            if (path != '.kind') expect(r, isNotNull);
          } catch (e) {
            fail('$path as $v: $e');
          } finally {
            put(was);
          }
        }
      });
      expect(RoomDesign.fromJson(j), RoomDesign.fromJson(d.toJson()));
    });
  }

  test('a small room with any wrong value is made whole, once and for '
      'all', () {
    for (final d in [mezzanineSample, garageSample, yardSample]) {
      final j = jsonDecode(jsonEncode(d.toJson()));
      _places(j, '', {}, (path, put, was) {
        for (final v in _bad) {
          put(v);
          final r = RoomDesign.fromJson(j);
          put(was);
          if (r == null) continue;
          final once = repairRoom(r);
          expect(repairRoom(once), once, reason: '${d.name} $path as $v');
        }
      });
    }
  });

  test('a room reads back as it was: a street with no pieces left, an '
      'indoor room with a sky', () {
    const area = RoomDesign(name: 'A', width: 40, depth: 40, outdoor: true);
    final d = repairRoom(
      area.copyWith(
        streets: const [
          RoomStreet(id: 's', heading: 90, points: [(4, 4), (30, 4)]),
        ],
      ),
    );
    expect(RoomDesign.fromJson(d.toJson()), d);
    final j = area.copyWith(sky: 0xFF102030).toJson()..['outdoor'] = 'x';
    final read = repairRoom(RoomDesign.fromJson(j)!);
    expect(RoomDesign.fromJson(read.toJson()), read);
  });

  test('a ground painted only where a smaller area is cut off goes with '
      'it at once', () {
    const area = RoomDesign(name: 'A', width: 40, depth: 40, outdoor: true);
    final flat = RoomTerrain.flat(area);
    final n = flat.nx * flat.nz;
    final paint = Uint8List(n * 2);
    paint[0] = 200; // (Its far corner.)
    paint[n + n ~/ 2] = 200; // (Its middle.)
    final d = area.copyWith(
      terrain: () => RoomTerrain(
        nx: flat.nx,
        nz: flat.nz,
        heights: flat.heights,
        grounds: const ['phDirt', 'phPebbles'],
        paint: paint,
      ),
    );
    expect(repairRoom(d).terrain!.grounds, ['phDirt', 'phPebbles']);
    final small = repairRoom(d.copyWith(width: 20, depth: 20));
    expect(small.terrain!.grounds, ['phPebbles']);
    expect(repairRoom(small), small);
  });
}

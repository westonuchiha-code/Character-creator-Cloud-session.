// Fresh dungeons from a number (dungeon_fresh.dart): a kind's own number
// is still its ready dungeon, room for room (the sample files); any
// other number makes another dungeon of the kind, the same every time,
// and fifty numbers of each kind can all be walked: every link has its
// way at both ends, the hoard is reached from the way in, a locked
// door's lever is walked to before the door, nothing stands in a
// doorway, every chest mark is walked to within 0.3 m. The check itself
// is checked: it finds a blocked doorway, a lever that opens nothing, a
// chest mark on rubble and a room cut off. A fresh dungeon's rooms
// export like the ready ones', and a room saved from one finds its
// dungeon again by the number in its name.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Every chest mark of [b] no one coming in can walk to within 0.3 m
/// (walked here on its own, not by [dungeonProblems]).
List<String> _chestMarksOff(RoomBuilding b) {
  final ends = [
    ...b.outside,
    for (final l in b.links) ...[l.a, l.b],
  ];
  final out = <String>[];
  for (final r in b.rooms) {
    final d = r.design;
    final left = [
      for (final k in d.marks)
        if (k.kind == MarkKind.chest) k,
    ];
    if (left.isEmpty) continue;
    final m = WalkMap(d);
    final way = ends.firstWhere((e) => e.room == r.key).thing;
    final (sx, sz, sy, _) = arrivalSpot(m, way);
    // (Steps of a quarter of a metre from where one arrives.)
    final seen = {(0, 0, (sy * 20).round())};
    final todo = [(0, 0, sy)];
    while (todo.isNotEmpty && left.isNotEmpty) {
      final (i, j, y) = todo.removeLast();
      final x = sx + i * 0.25, z = sz + j * 0.25;
      left.removeWhere((k) {
        final dx = k.x - x, dz = k.z - z;
        return dx * dx + dz * dz <= 0.3 * 0.3;
      });
      for (final (a, c) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final nx = x + a * 0.25, nz = z + c * 0.25;
        final h = m.standAt(nx, nz, y);
        if (h == null || !m.fits(nx, nz, h)) continue;
        final at = (i + a, j + c, h);
        if (seen.add((at.$1, at.$2, (h * 20).round()))) todo.add(at);
      }
    }
    for (final k in left) {
      out.add('${r.key}: chest mark ${k.x}, ${k.z}');
    }
  }
  return out;
}

void main() {
  const enc = JsonEncoder.withIndent('  ');

  test("a kind's own number is its ready dungeon, room for room", () {
    for (final kind in dungeonKinds) {
      final own = dungeonSeeds[kind]!;
      final b = generateDungeon(kind, seed: own);
      expect(b.seed, own);
      expect(jsonEncode(b.toJson()), jsonEncode(dungeonOf(kind).toJson()));
      expect(
        jsonEncode(generateDungeon(kind).toJson()),
        jsonEncode(b.toJson()),
      );
      // (And the files kept of it: nothing about it has moved.)
      final dir = 'samples/dungeons/$kind';
      String kept(String name) =>
          File('$dir/$name').readAsStringSync().replaceAll('\r\n', '\n');
      final file = '${b.name.toLowerCase().replaceAll(' ', '_')}.building.json';
      expect(kept(file), '${enc.convert(b.toJson())}\n', reason: kind);
      for (final r in b.rooms) {
        expect(
          kept(r.file),
          '${enc.convert(r.design.toJson())}\n',
          reason: '$kind ${r.key}',
        );
      }
      expect(freshDungeon(kind, own), same(dungeonOf(kind)));
    }
    expect(freshDungeons, isEmpty);
  });

  test('the ready dungeons walk', () {
    for (final b in dungeonBuildings) {
      expect(dungeonProblems(b), isEmpty, reason: b.name);
      expect(_chestMarksOff(b), isEmpty, reason: b.name);
    }
  });

  test('the check finds what is wrong', () {
    final b = dungeonOf('ruin');
    RoomBuilding swap(String key, RoomDesign d) => RoomBuilding(
      name: b.name,
      seed: b.seed,
      dungeon: b.dungeon,
      down: b.down,
      outside: b.outside,
      links: b.links,
      rooms: [
        for (final r in b.rooms)
          r.key == key
              ? BuildingRoom(
                  key: r.key,
                  floor: r.floor,
                  role: r.role,
                  design: d,
                  x: r.x,
                  z: r.z,
                )
              : r,
      ],
    );
    // A crate in the vault's doorway.
    final vault = b.room('vault')!.design;
    final door = vault.openings.single;
    final (cx, cz) = openingCells(vault, door).first;
    final (ix, iz) = door.wall.inward;
    final (blocked, _) = placeObject(
      vault.copyWith(objects: const []),
      'crate',
      cx + ix.round(),
      cz + iz.round(),
      0,
    );
    expect(
      dungeonProblems(swap('vault', blocked!)).join('\n'),
      contains('doorway'),
    );
    // The crypt's lever no longer opens the vault's door.
    final crypt = b.room('crypt')!.design;
    final lever = crypt.objects.firstWhere((o) => o.type == 'lgLever');
    final cut = dungeonProblems(swap('crypt', unlink(crypt, lever.id, 'vault')))
        .join('\n');
    expect(cut, contains('locked door vault has no lever'));
    expect(cut, contains('vault cannot be reached'));
    // The shrine's chest mark on its rubble: near it is not enough.
    final shrine = b.room('shrine')!.design;
    final heap = shrine.objects.firstWhere((o) => o.type == 'dgRubble');
    final (hx, hz) = objectCells(heap).last;
    final (mx, mz) = shrine.cellCentre(hx, hz);
    final onHeap = swap(
      'shrine',
      shrine.copyWith(
        marks: [
          for (final k in shrine.marks)
            k.kind == MarkKind.chest ? k.copyWith(x: mx, z: mz) : k,
        ],
      ),
    );
    expect(dungeonProblems(onHeap), [
      'shrine: a chest spot cannot be walked to',
    ]);
    expect(_chestMarksOff(onHeap), hasLength(1));
    // A wall of crates across the gatehouse: the court cannot be
    // walked to.
    var gate = b.room('gate')!.design.copyWith(objects: const []);
    final way = gate.openings.firstWhere((o) => o.id != 'outside');
    final (wx, wz) = way.wall.inward;
    for (var i = 0; i < (way.wall.alongX ? gate.width : gate.depth); i++) {
      final (x, z) = way.wall.alongX
          ? (i, openingCells(gate, way).first.$2 + wz.round() * 3)
          : (openingCells(gate, way).first.$1 + wx.round() * 3, i);
      final (next, _) = placeObject(gate, 'crate', x, z, 0);
      if (next != null) gate = next;
    }
    final walled = dungeonProblems(swap('gate', gate)).join('\n');
    expect(walled, contains('cannot be walked to'));
  });

  for (final kind in dungeonKinds) {
    test('$kind: fifty numbers, fifty dungeons that walk', () {
      final own = dungeonKindFinishes[kind]!.toSet();
      final seen = <String>{};
      final counts = <int>{};
      final sizes = <String>{};
      var locked = 0, open = 0;
      for (final seed in [for (var i = 1; i <= 48; i++) i, 90210, 123456789]) {
        final b = generateDungeon(kind, seed: seed);
        final why = '$kind $seed';
        expect(b.seed, seed);
        expect(b.dungeon, kind);
        expect(b.name, endsWith(' $seed'), reason: why);
        expect(dungeonProblems(b), isEmpty, reason: why);
        expect(_chestMarksOff(b), isEmpty, reason: why);
        seen.add(jsonEncode(b.toJson()));
        counts.add(b.rooms.length);

        // Several rooms on two levels, in the kind's own finishes.
        expect(b.rooms.length, greaterThanOrEqualTo(4), reason: why);
        expect(b.floors, 2, reason: why);
        expect(b.links.where((l) => l.kind == 'stairs').length, 1);
        expect(b.rooms.where((r) => r.role == 'hoard').length, 1);
        expect({for (final r in b.rooms) r.design.name}.length, b.rooms.length);
        for (final r in b.rooms) {
          final d = r.design;
          sizes.add('${r.role} ${d.width}x${d.depth}');
          expect(repairRoom(d), d, reason: '$why ${r.key}');
          expect(d.objects.length, lessThanOrEqualTo(d.objectCap));
          expect(d.openings.length, lessThanOrEqualTo(d.openingCap));
          expect(own, contains(d.walls), reason: why);
          expect(own, contains(d.floor), reason: why);
          expect(d.name, startsWith('${b.name}: '));
          expect(fitMarks(d, d.marks), d.marks, reason: '$why ${r.key}');
        }
        // Every link: a door or a ledge at both ends, each used once,
        // and every door leads somewhere.
        final ends = <BuildingEnd>{};
        for (final l in [
          ...b.links,
          for (final e in b.outside) BuildingLink(e, e),
        ]) {
          for (final e in {l.a, l.b}) {
            final d = b.room(e.room)!.design;
            expect(
              d.opening(e.thing)?.kind == OpeningKind.door ||
                  d.deck(e.thing) != null,
              isTrue,
              reason: '$why ${e.room} ${e.thing}',
            );
            expect(ends.add(e), isTrue, reason: why);
          }
        }
        for (final r in b.rooms) {
          for (final o in r.design.openings) {
            if (o.kind != OpeningKind.door) continue;
            expect(ends, contains(BuildingEnd(r.key, o.id)), reason: why);
          }
        }
        // Walk mode's trips: there and back, arriving where one fits;
        // an exit mark for each, a start at the way in.
        for (final l in b.links) {
          for (final (from, to) in [(l.a, l.b), (l.b, l.a)]) {
            final d = b.room(from.room)!.design;
            final t = buildingTrip(d, from.thing)!;
            expect(t.to.key, to.room, reason: why);
            expect(t.arrive, to.thing, reason: why);
            final m = WalkMap(t.to.design);
            final (x, z, y, _) = arrivalSpot(m, t.arrive);
            expect(m.fits(x, z, y), isTrue, reason: '$why ${to.room}');
            expect(
              d.marks.where(
                (k) => k.kind == MarkKind.exit && k.to == t.to.design.name,
              ),
              isNotEmpty,
              reason: why,
            );
          }
        }
        final first = b.room(b.outside.single.room)!.design;
        expect(
          first.marks.where((k) => k.kind == MarkKind.start),
          hasLength(1),
        );
        final marks = [for (final r in b.rooms) ...r.design.marks];
        expect(marks.where((k) => k.kind == MarkKind.npc), isNotEmpty);
        expect(marks.where((k) => k.kind == MarkKind.chest), isNotEmpty);
        // A locked door: one lever in its room, set to unlock it.
        final locks = [
          for (final r in b.rooms)
            for (final o in r.design.openings)
              if (o.locked) (r.design, o.id),
        ];
        expect(locks.length, lessThanOrEqualTo(1), reason: why);
        for (final (d, id) in locks) {
          final levers = [
            for (final o in d.objects)
              if (o.links.any((l) => l.target == id && l.action == 'unlock')) o,
          ];
          expect(levers, hasLength(1), reason: why);
          expect(b.roomNamed(d.name)!.role, isNot('hoard'));
        }
        locks.isEmpty ? open++ : locked++;
        // The same number: the same dungeon.
        if (seed <= 3) {
          expect(
            jsonEncode(generateDungeon(kind, seed: seed).toJson()),
            jsonEncode(b.toJson()),
            reason: why,
          );
        }
      }
      // They really differ: every one its own, in room count and sizes.
      expect(seen.length, 50);
      expect(counts.length, greaterThanOrEqualTo(3));
      expect(sizes.length, greaterThan(30));
      if (kind != 'cave') {
        expect(locked, greaterThan(10));
        expect(open, greaterThan(3));
      }
    });
  }

  test('a fresh dungeon exports like a ready one, and is found again', () {
    freshDungeons.clear();
    for (final kind in dungeonKinds) {
      final b = freshDungeon(kind, 7);
      expect(freshDungeons, contains(b));
      expect(freshDungeon(kind, 7), same(b));
      expect(roomBuildings, contains(b));
      // (Its join file and rooms read back as made.)
      final back = jsonDecode(jsonEncode(b.toJson(glb: true))) as Map;
      expect(back['dungeon'], kind);
      expect(back['seed'], 7);
      expect((back['rooms'] as List).length, b.rooms.length);
      for (final r in b.rooms) {
        final d = RoomDesign.fromJson(
          jsonDecode(jsonEncode(r.design.toJson())),
        )!;
        expect(d, r.design, reason: r.key);
        expect(buildingRoomOf(d)!.$1, same(b));
      }
      // (One room's model: its marks, ways through and chests.)
      final hoard = b.rooms.firstWhere((r) => r.role == 'hoard').design;
      final text = latin1.decode(exportRoomGlb(hoard), allowInvalid: true);
      for (final n in markNames(hoard.marks)) {
        expect(text, contains('mark_$n'), reason: '$kind $n');
      }
      for (final o in hoard.objects.where((o) => isItemType(o.type))) {
        expect(text, contains(o.id));
        expect(text, contains('"lid"'));
      }
    }
    // A room saved from one, opened another day: its dungeon is made
    // again from the number in its name.
    final saved = generateDungeon('sewer', seed: 31).rooms.last.design;
    freshDungeons.clear();
    final found = buildingRoomOf(saved);
    expect(found, isNotNull);
    expect(found!.$1.seed, 31);
    expect(found.$1.dungeon, 'sewer');
    expect(found.$2.design, saved);
    expect(freshDungeonNamed('My Room 12: Hall'), isNull);
    expect(freshDungeonNamed('Echo Cave: Mouth'), isNull);
    expect(
      buildingRoomOf(const RoomDesign(name: 'Hollow Cave 5: Nowhere')),
      isNull,
    );
    // (Only so many are kept at once.)
    for (var i = 100; i < 100 + freshDungeonCap + 3; i++) {
      freshDungeon('factory', i);
    }
    expect(freshDungeons.length, freshDungeonCap);
    freshDungeons.clear();
  });
}

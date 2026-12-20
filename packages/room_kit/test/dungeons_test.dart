// Dungeons (caves, ruins, sewers, factories): the sample files are the
// generated dungeons (written out here when they differ), every room
// loads back as made, whole and within its budgets, in its kind's photo
// finishes; two levels or more joined by a flight of stairs; the links
// join doors and decks that are there, both ways, and walk mode's trips
// arrive where a person fits; every way through has an exit mark naming
// the room it leads to, the way in a start mark; and the exported .glb
// carries the marks, the open passages and the Item Creator chests.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  const enc = JsonEncoder.withIndent('  ');

  test('the dungeon finishes are photo tiles, 64 texels over 2 m', () {
    for (final f in dungeonFinishes) {
      expect(f.size, 64, reason: f.id);
      expect(f.metres, 2, reason: f.id);
      expect(f.pixels().length, 64 * 64, reason: f.id);
      expect(roomFinishes.contains(f), isTrue, reason: f.id);
    }
    for (final ids in dungeonKindFinishes.values) {
      for (final id in ids) {
        expect(dungeonFinishes.any((f) => f.id == id), isTrue, reason: id);
      }
    }
  });

  test('open passages: a hole with nothing to open', () {
    for (final id in ['passage', 'archway']) {
      final s = openingStyle(id)!;
      expect(s.kind, OpeningKind.door);
      expect(s.leaf, isFalse);
      expect(s.hinged, isFalse);
      final o = RoomOpening.of('p', s, RoomWall.back, 2);
      expect(o.passage, isTrue);
      expect(o.hinged, isFalse);
      expect(o.states, isEmpty);
      expect(o.value, isNull);
      final d = RoomDesign(name: 'p', width: 10, depth: 8, openings: [o]);
      expect(walkActions(d, 'p'), isEmpty);
      expect(repairRoom(d), d);
      final m = buildRoomModel(d);
      final names = <String>[];
      void walk(RoomPart p) {
        names.add(p.name);
        p.children.forEach(walk);
      }

      walk(m.root);
      expect(names, contains('doorway_p'));
      expect(names.where((n) => n.startsWith('door_p')), isEmpty);
    }
  });

  for (final kind in dungeonKinds) {
    group(kind, () {
      final b = dungeonOf(kind);
      final dir = 'samples/dungeons/$kind';
      final file = '${b.name.toLowerCase().replaceAll(' ', '_')}.building.json';

      test('the sample files are the generated dungeon', () {
        Directory(dir).createSync(recursive: true);
        void write(String name, Object json) {
          final f = File('$dir/$name');
          final text = '${enc.convert(json)}\n';
          if (!f.existsSync() ||
              f.readAsStringSync().replaceAll('\r\n', '\n') != text) {
            f.writeAsStringSync(text);
          }
        }

        write(file, b.toJson());
        for (final r in b.rooms) {
          write(r.file, r.design.toJson());
          final back = RoomDesign.fromJson(
            jsonDecode(File('$dir/${r.file}').readAsStringSync()),
          );
          expect(back, r.design, reason: r.key);
        }
        final j = jsonDecode(File('$dir/$file').readAsStringSync()) as Map;
        expect(j['kind'], RoomBuilding.kind);
        expect(j['dungeon'], kind);
        expect((j['rooms'] as List).length, b.rooms.length);
        expect((j['outside'] as List), isNotEmpty);
        expect(
          jsonEncode(generateDungeon(kind, seed: b.seed).toJson()),
          jsonEncode(b.toJson()),
        );
      });

      test('several rooms on two levels or more, in its own finishes', () {
        expect(b.rooms.length, greaterThanOrEqualTo(4));
        expect(b.floors, greaterThanOrEqualTo(2));
        expect(b.links.where((l) => l.kind == 'stairs'), isNotEmpty);
        final own = dungeonKindFinishes[kind]!.toSet();
        final names = {for (final r in b.rooms) r.design.name};
        expect(names.length, b.rooms.length, reason: 'names are unique');
        for (final r in b.rooms) {
          final d = r.design;
          expect(repairRoom(d), d, reason: r.key);
          expect(d.objects.length, lessThanOrEqualTo(d.objectCap));
          expect(d.openings.length, lessThanOrEqualTo(d.openingCap));
          for (final o in d.objects) {
            expect(roomObjectType(o.type), isNotNull, reason: o.type);
          }
          // (Its walls and floor are the kind's own photo finishes.)
          expect(own, contains(d.walls), reason: r.key);
          expect(own, contains(d.floor), reason: r.key);
          expect(roomFinish(d.walls, FinishUse.walls), isNotNull);
          expect(roomFinish(d.floor, FinishUse.floor), isNotNull);
        }
      });

      test('the links join things that are there, both ways', () {
        final seen = <BuildingEnd>{};
        for (final l in [
          ...b.links,
          for (final e in b.outside) BuildingLink(e, e),
        ]) {
          for (final e in {l.a, l.b}) {
            final d = b.room(e.room)!.design;
            final door = d.opening(e.thing);
            final deck = d.deck(e.thing);
            expect(
              door?.kind == OpeningKind.door || deck != null,
              isTrue,
              reason: '${e.room} ${e.thing}',
            );
            expect(seen.add(e), isTrue, reason: 'one link a thing');
          }
        }
        for (final l in b.links) {
          expect(b.across(l.a.room, l.a.thing)!.$2, l.b);
          expect(b.across(l.b.room, l.b.thing)!.$2, l.a);
        }
        // Every door is linked or a way out.
        for (final r in b.rooms) {
          for (final o in r.design.openings) {
            if (o.kind != OpeningKind.door) continue;
            expect(seen, contains(BuildingEnd(r.key, o.id)), reason: o.id);
          }
        }
      });

      test('walking: every way through leads on and back', () {
        for (final l in b.links) {
          for (final (from, to) in [(l.a, l.b), (l.b, l.a)]) {
            final d = b.room(from.room)!.design;
            final t = buildingTrip(d, from.thing)!;
            expect(t.to.key, to.room);
            expect(t.arrive, to.thing);
            if (l.kind == 'stairs') {
              expect(t.label, matches(RegExp(r'^Go (up|down) to level \d$')));
            }
            final m = WalkMap(t.to.design);
            final (x, z, y, _) = arrivalSpot(m, t.arrive);
            expect(m.fits(x, z, y), isTrue, reason: '${to.room} ${to.thing}');
          }
        }
      });

      test('marks: a start at the way in, an exit at every way through', () {
        for (final e in b.outside) {
          final d = b.room(e.room)!.design;
          expect(d.marks.where((m) => m.kind == MarkKind.start), isNotEmpty);
        }
        for (final l in b.links) {
          for (final (from, to) in [(l.a, l.b), (l.b, l.a)]) {
            final d = b.room(from.room)!.design;
            final name = b.room(to.room)!.design.name;
            expect(
              d.marks.where((m) => m.kind == MarkKind.exit && m.to == name),
              isNotEmpty,
              reason: '${from.room} -> ${to.room}',
            );
          }
        }
        // Exits name rooms of this dungeon (or none: out to the world).
        final names = {for (final r in b.rooms) r.design.name};
        for (final r in b.rooms) {
          expect(fitMarks(r.design, r.design.marks), r.design.marks);
          for (final m in r.design.marks.where(
            (m) => m.kind == MarkKind.exit,
          )) {
            expect(m.to.isEmpty || names.contains(m.to), isTrue, reason: m.to);
          }
        }
        final all = [for (final r in b.rooms) ...r.design.marks];
        expect(all.where((m) => m.kind == MarkKind.npc), isNotEmpty);
        expect(all.where((m) => m.kind == MarkKind.chest), isNotEmpty);
      });

      test('the export carries the marks, the passages and the chests', () {
        for (final r in b.rooms) {
          final d = r.design;
          final glb = exportRoomGlb(d);
          final text = latin1.decode(glb, allowInvalid: true);
          final names = markNames(d.marks);
          for (final n in names) {
            expect(text, contains('mark_$n'), reason: '${r.key} $n');
          }
          for (final o in d.openings.where((o) => o.passage)) {
            expect(text, contains('doorway_${o.id}'), reason: r.key);
            expect(text, contains('"passage"'), reason: r.key);
          }
          for (final o in d.objects.where((o) => isItemType(o.type))) {
            expect(text, contains(o.id), reason: r.key);
            expect(text, contains('"lid"'), reason: '${r.key} ${o.id}');
          }
        }
      });
    });
  }
}

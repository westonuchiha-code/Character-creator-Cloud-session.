// Sunny Court (the building generator's apartments): the files are the
// generated building (written out here when they differ), every room
// loads back as made and within its budgets, the units are numbered
// 101-108, 201-208, 301-308 (22 studios, the office, the laundry), the
// links join doors that are there, both ways, and walk mode's trips
// arrive where a person fits.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  final b = apartmentBuilding;
  const dir = 'samples/apartments';
  const enc = JsonEncoder.withIndent('  ');

  test('the sample files are the generated building', () {
    Directory(dir).createSync(recursive: true);
    void write(String name, Object json) {
      final f = File('$dir/$name');
      final text = '${enc.convert(json)}\n';
      // (Compared without line endings: a checkout's CRLF is the same.)
      if (!f.existsSync() ||
          f.readAsStringSync().replaceAll('\r\n', '\n') != text) {
        f.writeAsStringSync(text);
      }
    }

    write('sunny_court.building.json', b.toJson());
    for (final r in b.rooms) {
      write(r.file, r.design.toJson());
      final back = RoomDesign.fromJson(
        jsonDecode(File('$dir/${r.file}').readAsStringSync()),
      );
      expect(back, r.design, reason: r.key);
    }
    final j = jsonDecode(
      File('$dir/sunny_court.building.json').readAsStringSync(),
    ) as Map;
    expect(j['kind'], RoomBuilding.kind);
    expect((j['rooms'] as List).length, b.rooms.length);
    // (The same seed makes the same building.)
    expect(
      jsonEncode(generateApartments(seed: b.seed).toJson()),
      jsonEncode(b.toJson()),
    );
  });

  test('24 units on 3 floors, a hall and a stairwell each', () {
    final units = [
      for (final r in b.rooms)
        if (r.unit != null) r.unit,
    ];
    expect(units, [
      for (var f = 1; f <= 3; f++)
        for (var i = 1; i <= 8; i++) '${f}0$i',
    ]);
    final roles = [for (final r in b.rooms) r.role];
    expect(roles.where((r) => r == 'studio').length, 22);
    expect(b.room('101')!.role, 'office');
    expect(b.room('108')!.role, 'laundry');
    for (var f = 1; f <= 3; f++) {
      expect(b.room('hall$f')!.role, 'hall');
      expect(b.room('stairs$f')!.role, 'stairs');
    }
    final names = {for (final r in b.rooms) r.design.name};
    expect(names.length, b.rooms.length, reason: 'names are unique');
    final residents = {
      for (final r in b.rooms)
        if (r.resident != null) r.resident,
    };
    expect(residents.length, 22);
  });

  test('every room is whole and within its budgets', () {
    for (final r in b.rooms) {
      final d = r.design;
      expect(repairRoom(d), d, reason: r.key);
      expect(d.objects.length, lessThanOrEqualTo(d.objectCap), reason: r.key);
      expect(d.openings.length, lessThanOrEqualTo(d.openingCap), reason: r.key);
      for (final o in d.objects) {
        expect(roomObjectType(o.type), isNotNull, reason: '${r.key} ${o.type}');
      }
    }
  });

  test('the links join things that are there, both ways', () {
    final seen = <BuildingEnd>{};
    for (final l in b.links) {
      for (final e in [l.a, l.b]) {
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
      expect(b.across(l.a.room, l.a.thing)!.$2, l.b);
      expect(b.across(l.b.room, l.b.thing)!.$2, l.a);
    }
    // Every unit's door is linked to its hall, every hall to its stairs.
    for (final r in b.rooms.where((r) => r.unit != null)) {
      expect(b.across(r.key, 'entry')!.$2.room, 'hall${r.floor}');
    }
    for (var f = 1; f <= 3; f++) {
      expect(b.across('hall$f', 'stairs')!.$2, BuildingEnd('stairs$f', 'hall'));
    }
    expect(
      b.across('stairs1', 'landing')!.$2,
      const BuildingEnd('stairs2', 'down'),
    );
    expect(
      b.across('stairs2', 'landing')!.$2,
      const BuildingEnd('stairs3', 'down'),
    );
    expect(b.across('stairs3', 'landing'), isNull, reason: 'the roof is shut');
  });

  test('walking: a unit door leads in and back, the stairs up and down', () {
    final hall = b.room('hall2')!.design;
    final t = buildingTrip(hall, 'd204')!;
    expect(t.to.key, '204');
    expect(t.label, 'Go in to ${t.to.design.name}');
    final back = buildingTrip(t.to.design, t.arrive)!;
    expect(back.to.key, 'hall2');
    expect(back.label, 'Go out to the hall');
    final up = buildingTrip(b.room('stairs1')!.design, 'landing')!;
    expect(up.label, 'Go up to floor 2');
    expect(up.arrive, 'down');
    final down = buildingTrip(up.to.design, 'down')!;
    expect(down.label, 'Go down to floor 1');
    // Every arrival is somewhere a person fits, at its height.
    for (final l in b.links) {
      for (final e in [l.a, l.b]) {
        final d = b.room(e.room)!.design;
        final m = WalkMap(d);
        final (x, z, y, _) = arrivalSpot(m, e.thing);
        expect(m.fits(x, z, y), isTrue, reason: '${e.room} ${e.thing}');
        final deck = d.deck(e.thing);
        if (deck != null) {
          expect(y, closeTo(deck.height, 0.01));
          expect(deckUnder(d, x, z, y), deck.id);
        } else {
          expect(y, 0);
        }
      }
    }
    // A room not in a building goes nowhere.
    expect(buildingTrip(bedroomSample, 'door1'), isNull);
  });
}

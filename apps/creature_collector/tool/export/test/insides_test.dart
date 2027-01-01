// The insides, as a game gets them: every thing it looks at or uses under
// its own name, the marked spots on floor that can be stood on, and room
// to walk from each way in to each way out.
//   flutter test test/insides_test.dart --dart-define=GLB=<folder>
// writes the files too.
import 'dart:io';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:export_assets/insides.dart';
import 'package:export_assets/town.dart';
import 'package:export_assets/town_2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _glb = String.fromEnvironment('GLB');

/// What each room must have by name.
const _named = <String, List<String>>{
  'home_bedroom': [
    'bed', 'clock', 'tv', 'console', 'gamepad', 'computer', 'poster', //
    'bookshelf', 'wardrobe', 'dresser_radio',
  ],
  'home_downstairs': [
    'phone', 'tv', 'kitchen', 'stove', 'fridge', 'kettle', 'table', //
    'radio', 'cabinet', 'notice_board', 'sofa', 'bookshelf',
  ],
  'lab_inside': [
    'partner_1', 'partner_2', 'partner_3', 'computer', 'whiteboard', //
    'tube_1', 'tube_2', 'tube_3', 'tube_4', 'tube_5', 'tube_6', //
    'cage_1', 'cage_2', 'cage_3', 'control_panel', 'bench', 'generator',
  ],
  'rival_house': [
    'sewing_machine', 'sewing_chair', 'table', 'table_chair_1', 'tv', //
    'kitchen', 'stove', 'fridge', 'cabinet', 'bookshelf', 'clock', 'sofa',
  ],
  'rival_bedroom': [
    'bed', 'clock', 'tv', 'console', 'gamepad', 'computer', 'poster', //
    'bookshelf', 'wardrobe', 'empty_cage',
  ],
  'gamer_house': [
    'tv', 'console', 'gamepad', 'beanbag', 'rat_cage', 'fridge', //
    'bed', 'computer', 'monitor', 'rubbish', 'tapes', 'lamp',
  ],
  'neighbour_house': [
    'table', 'table_chair_1', 'table_chair_2', 'table_chair_3', //
    'table_chair_4', 'bowl_1', 'sofa', 'stove', 'sink', 'fridge', //
    'cabinet', 'bookshelf_1', 'clock_1',
  ],
  'couple_house': [
    'armchair_1', 'armchair_2', 'tv', 'table', 'clock_1', 'clock_2', //
    'stove', 'sink', 'fridge', 'cabinet',
  ],
  'couple_bedroom': ['bed', 'radio', 'wardrobe', 'dresser', 'clock'],
  'store_inside': [
    'counter', 'shelves_1', 'shelves_2', 'cooler_1', 'cooler_2', //
    'magazines', 'notice_board',
  ],
  'plum_house': [
    'table', 'table_chair_2', 'stove', 'sink', 'fridge', 'armchair', //
    'sewing_machine', 'sewing_chair', 'bookshelf', 'clock',
  ],
  'plum_bedroom': ['bed', 'radio', 'wardrobe', 'dresser', 'clock'],
  'ochre_house': [
    'bed_1', 'bed_2', 'table', 'table_chair_1', 'sofa', 'stove', //
    'sink', 'fridge', 'radio', 'clock', 'bookshelf_1',
  ],
  'heal_inside': [
    'counter_1', 'counter_2', 'counter_3', 'healing_machine', //
    'healing_tank_1', 'healing_tank_2', 'terminal', 'bench', //
    'friends_counter', 'friends_machine', 'clock', 'notice_board',
  ],
};

/// How many places for people each room has.
const _people = {
  'lab_inside': 4,
  'rival_house': 1,
  'gamer_house': 1,
  'couple_house': 2,
  'neighbour_house': 1,
  'heal_inside': 4,
  'store_inside': 2,
  'ochre_house': 2,
  'plum_house': 2,
};

void main() {
  test('every way out leads to a room or area there is', () {
    final town = firstTown();
    final town2 = secondTown();
    final all = {
      town.name,
      town2.name,
      for (final make in insides.values) make().name,
    };
    expect(all, hasLength(insides.length + 2));
    final inward = {for (final b in town.buildings) ...b.rooms.values};
    expect(inward, {
      homeDownstairs().name,
      labInside().name,
      rivalHouse().name,
      gamerHouse().name,
      coupleHouse().name,
      neighbourHouse().name,
    });
    // (The second town's, as they are made.)
    expect({
      for (final b in town2.buildings) ...b.rooms.values,
    }, containsAll([healInside().name, cornerStore().name, ochreHouse().name]));
    for (final make in insides.values) {
      final outs = make().marks.where((m) => m.kind == MarkKind.exit);
      expect(outs, isNotEmpty);
      for (final m in outs) {
        expect(all, contains(m.to));
      }
    }
  });

  test('the first town has no shop: its houses are only homes', () {
    const shop = ['reCheckout', 'reShelves', 'reMagRack', 'twCheckout'];
    // (Its rooms, and those upstairs from them.)
    final inward = {for (final b in firstTown().buildings) ...b.rooms.values};
    final rooms = [for (final make in insides.values) make()];
    final first = [
      for (final d in rooms)
        if (d.marks.any((m) => m.to == 'First town' || inward.contains(m.to)))
          d,
    ];
    expect(first, hasLength(9));
    for (final d in first) {
      expect(d.objects.where((o) => shop.contains(o.type)), isEmpty);
      expect(
        d.marks.map((m) => m.kind).toSet().difference({
          MarkKind.start, MarkKind.exit, MarkKind.npc, MarkKind.bed, //
        }),
        isEmpty,
      );
    }
  });

  for (final MapEntry(key: name, value: make) in insides.entries) {
    group(name, () {
      final d = make();
      final bytes = exportRoomGlb(d, look: FacetLook.clean);
      final nodes = {
        for (final n in glbJson(bytes)['nodes']! as List)
          if ((n as Map)['name'] != null) n['name'] as String: n,
      };
      if (_glb.isNotEmpty) {
        Directory(_glb).createSync(recursive: true);
        File('$_glb/$name.glb').writeAsBytesSync(bytes);
      }

      test('nothing is lost when it is loaded', () {
        final r = repairRoom(d);
        expect(r.objects.length, d.objects.length);
        expect(r.openings.length, d.openings.length);
        expect(r.marks.length, d.marks.length);
        final floors = [
          'home',
          'couple',
          'rival',
          'ochre',
          'plum',
        ].any(name.startsWith);
        expect(r.decks.length + r.pits.length, floors ? 1 : 0);
        for (final k in r.decks) {
          expect(k.stairs, hasLength(1));
        }
        for (final p in r.pits) {
          expect(p.stairs, hasLength(1));
        }
      });

      test(
        'a monster as big as a person can walk beside you from the door',
        () {
          final (_, open) = _open(d);
          final m = d.marks.firstWhere((m) => m.kind == MarkKind.exit);
          final (x, z) = _cell(d, m.x, m.z);
          // (Two metres square clear within a few steps of the way in.)
          var room = false;
          for (var i = x - 6; i <= x + 3; i++) {
            for (var j = z - 7; j <= z; j++) {
              room |= [
                for (var a = 0; a < 4; a++)
                  for (var b = 0; b < 4; b++) (i + a, j + b),
              ].every(open.contains);
            }
          }
          if (!name.endsWith('bedroom')) expect(room, isTrue);
        },
      );

      test('its things are in the file by name', () {
        for (final id in _named[name]!) {
          expect(nodes, contains('obj_$id'));
        }
        for (final o in d.objects.where((o) => o.type == 'hmWallClock')) {
          for (final hand in ['hour', 'minute', 'second']) {
            expect(nodes, contains('${o.id}_${hand}Hand'));
          }
        }
      });

      test('its marks are in the file, and can be stood on', () {
        expect(nodes.keys, containsAll(['mark_start_0', 'mark_exit_0']));
        final people = d.marks.where((m) => m.kind == MarkKind.npc).length;
        expect(people, _people[name] ?? 0);
        expect(
          nodes.keys,
          containsAll([for (var i = 0; i < people; i++) 'mark_npc_$i']),
        );
        final (from, open) = _open(d);
        for (final m in d.marks) {
          if (m.kind == MarkKind.bed) continue;
          final c = _cell(d, m.x, m.z);
          // (Someone sitting: on a seat, with a way to it.)
          final seat = m.kind == MarkKind.npc ? _seat(d, c) : null;
          if (seat != null) {
            expect(
              [
                for (final (x, z) in objectCells(seat)) ...[
                  (x + 1, z),
                  (x - 1, z),
                  (x, z + 1),
                  (x, z - 1),
                ],
              ].any(from),
              isTrue,
              reason: 'the seat at ${m.x} ${m.z} is cut off',
            );
            continue;
          }
          expect(open, contains(c), reason: '${m.kind.name} at ${m.x} ${m.z}');
          expect(from(c), isTrue, reason: '${m.kind.name} is cut off');
        }
      });
    });
  }
}

/// What there is to sit on in cell [c] (null: nothing).
PlacedObject? _seat(RoomDesign d, (int, int) c) => d.objects
    .where(
      (o) =>
          roomObjectType(o.type)!.tags.seats.isNotEmpty &&
          objectCells(o).contains(c),
    )
    .firstOrNull;

(int, int) _cell(RoomDesign d, double x, double z) => (
  ((x + d.widthM / 2) * 2).floor().clamp(0, d.width - 1),
  ((z + d.depthM / 2) * 2).floor().clamp(0, d.depth - 1),
);

/// The cells nothing stands in (rugs, lit panels and what hangs over head
/// height do not count), and whether one is reached from the first start.
(bool Function((int, int)), Set<(int, int)>) _open(RoomDesign d) {
  final open = {
    for (var x = 0; x < d.width; x++)
      for (var z = 0; z < d.depth; z++) (x, z),
  };
  for (final o in d.objects) {
    final t = roomObjectType(o.type)!;
    if (t.mount != RoomMount.floor || t.height < 0.15 || o.on != null) continue;
    open.removeAll(objectCells(o));
  }
  for (final p in d.pits) {
    open.removeAll(p.cells);
  }
  final m = d.marks.firstWhere((m) => m.kind == MarkKind.start);
  final seen = {_cell(d, m.x, m.z)}, queue = [...seen];
  while (queue.isNotEmpty) {
    final (x, z) = queue.removeLast();
    for (final n in [(x + 1, z), (x - 1, z), (x, z + 1), (x, z - 1)]) {
      // (A landing is reached by its stairs only.)
      final a = d.deckAt(x, z), b = d.deckAt(n.$1, n.$2);
      final flight = a ?? b;
      if (a?.id != b?.id &&
          !flight!.stairs.any(
            (s) => {...s.cells(flight)}.contains(a == null ? (x, z) : n),
          )) {
        continue;
      }
      if (open.contains(n) && seen.add(n)) queue.add(n);
    }
  }
  return (seen.contains, open);
}

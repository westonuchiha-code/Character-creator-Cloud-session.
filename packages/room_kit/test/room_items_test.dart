// Items made in the Item Creator, placed in a room: every ready family
// goes in (on the floor and on a table), turns, saves with the room,
// loads back the same, builds, and exports with the room (its design in
// the node's extras, its page in the file, its light not baked twice).
import 'dart:convert';

import 'package:character_kit/facet.dart' show glbMeshBox, readExportBounds;
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:room_kit/room_kit.dart';

/// [d] with [item] put at ([x], [z]) turned [turn], or a failure.
RoomDesign put(
  RoomDesign d,
  GameItemDesign item,
  int x,
  int z, [
  int turn = 0,
]) {
  final json = item.toJson();
  final type = itemTypeFor(json)!;
  final (out, why) = placeObject(
    d,
    type,
    x,
    z,
    turn,
    from: PlacedObject(id: '', type: type, x: x, z: z, item: json),
  );
  expect(why, isNull, reason: '${item.family}: $why');
  return out!;
}

void main() {
  final families = [
    for (final f in itemFamilies)
      if (f.ready && ItemKit.presetsOf(f.id).isNotEmpty) f.id,
  ];

  test('an item type says its footprint and height', () {
    final t = roomObjectType('item-2x1-35')!;
    expect((t.w, t.d, t.height, t.small), (2, 1, 0.35, true));
    expect(t.footprint(1), (1, 2));
    expect(roomObjectType('item-0x1-3'), isNull);
    expect(roomObjectType('item-x'), isNull);
    for (final f in families) {
      final type = itemTypeFor(ItemKit.startOf(f).toJson());
      expect(type, isNotNull, reason: f);
      expect(roomObjectType(type!), isNotNull, reason: '$f: $type');
    }
  });

  test('every family goes in a room, saves, loads and exports', () {
    // (Four to a row, three cells apart from z = 4: deep enough for
    // every ready family, however many there are.)
    final count = families.fold(
      0,
      (n, f) => n + ItemKit.presetsOf(f).take(2).length,
    );
    var d = RoomDesign(
      name: 'Items',
      width: 14,
      depth: 4 + 3 * ((count + 3) ~/ 4),
    );
    // (A table: one item stands on it.)
    final (withTable, _) = placeObject(d, 'table', 0, 0, 0);
    d = withTable!;
    d = put(d, ItemKit.startOf('potion'), 1, 0);
    var x = 0, z = 4;
    for (final f in families) {
      for (final p in ItemKit.presetsOf(f).take(2)) {
        d = put(d, ItemKit.repair(p), x, z, (x ~/ 3) % 4);
        x += 3;
        if (x > 11) {
          x = 0;
          z += 3;
        }
      }
    }
    final items = [
      for (final o in d.objects)
        if (o.item != null) o,
    ];
    expect(
      items.length,
      1 +
          families.fold(0, (n, f) {
            return n + ItemKit.presetsOf(f).take(2).length;
          }),
    );
    expect(items.first.on, d.objects.first.id, reason: 'on the table');
    expect({for (final o in items) o.item!['family']}, families.toSet());
    expect(items.map((o) => o.id), everyElement(startsWith('item')));

    // Saved and loaded back: the same room, made whole as it is.
    final again = RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())))!;
    expect(again, d);
    expect(repairRoom(again), d);

    // Built: every item's pieces under its object node.
    final m = buildRoomModel(d);
    expect(m.items.keys.toSet(), {for (final o in items) o.id});
    for (final o in items) {
      final node = m.root.all.firstWhere((p) => p.name == 'obj_${o.id}');
      expect(node.children, isNotEmpty, reason: o.id);
      expect(node.extras['item'], o.item);
    }

    // Exported with the room.
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    final nodes = (j['nodes'] as List).cast<Map>();
    for (final o in items) {
      final n = nodes.firstWhere((n) => n['name'] == 'obj_${o.id}');
      final x = n['extras'] as Map;
      expect(x['object'], 'item');
      expect(x['family'], o.item!['family']);
      expect(jsonEncode(x['item']), jsonEncode(o.item));
    }
    final images = [for (final i in j['images'] as List) (i as Map)['name']];
    for (final o in items) {
      expect(images, contains('item:${o.id}'));
    }
    final mats = (j['materials'] as List).cast<Map>();
    final solid = mats.firstWhere(
      (m) => m['name'] == 'item.solid:${items.first.id}',
    );
    final tex =
        ((solid['pbrMetallicRoughness'] as Map)['baseColorTexture']
            as Map)['index'];
    expect(
      ((j['images'] as List)[(j['textures'] as List)[tex as int]['source']
              as int]
          as Map)['name'],
      'item:${items.first.id}',
    );
    // (The room's design in the file loads back with its items.)
    final extras = j['extras'] as Map;
    expect(RoomDesign.fromJson(extras['design']), d);
    // (Its size covers everything, items too.)
    final (lo, hi) = readExportBounds(extras['bounds'])!;
    final real = glbMeshBox(glb);
    for (var a = 0; a < 3; a++) {
      expect(lo[a], closeTo(real.min[a], 1e-3));
      expect(hi[a], closeTo(real.max[a], 1e-3));
    }
    // ignore: avoid_print
    print(
      '${items.length} items, ${extras['triangles']} triangles in the room',
    );
  });

  test('see-through in a room as in its own .glb: every surface', () {
    // (Every ready-made item, and every option that changes how one is
    // seen through.)
    final all = <String, GameItemDesign>{
      for (final f in itemFamilies)
        if (f.ready) ...{
          for (final p in ItemKit.presetsOf(f.id)) p.name: ItemKit.repair(p),
          for (final s in ItemKit.slotsOf(f.id))
            for (final o in s.options)
              for (final p in ItemKit.presetsOf(f.id).take(1))
                '${p.name} ${s.id} ${o.id}': ItemKit.repair(s.setIn(p, o.id)),
        },
    };
    final seen = <Surf>{}, alphas = <num>{};
    for (final MapEntry(key: name, value: item) in all.entries) {
      final own = glbJson(exportItemGlb(buildItemModel(item)));
      final room = glbJson(
        exportRoomGlb(
          put(const RoomDesign(name: 'One', width: 10, depth: 10), item, 2, 2),
        ),
      );
      Set<int> used(Map j) => {
        for (final m in j['meshes'] as List)
          for (final p in (m as Map)['primitives'] as List)
            (p as Map)['material'] as int,
      };
      final mine = {
        for (final (i, m) in (own['materials'] as List).indexed)
          if (used(own).contains(i)) (m as Map)['name'] as String: m,
      };
      final there = {
        for (final m in room['materials'] as List)
          if (((m as Map)['name'] as String).startsWith('item.'))
            'item ${(m['name'] as String).substring(5).split(':').first}': m,
      };
      expect(there.keys.toSet(), mine.keys.toSet(), reason: name);
      for (final MapEntry(key: k, value: m) in mine.entries) {
        final r = there[k]!;
        num alpha(Map m) =>
            ((m['pbrMetallicRoughness'] as Map)['baseColorFactor'] as List)[3]
                as num;
        expect(alpha(r), alpha(m), reason: '$name: $k');
        for (final f in ['alphaMode', 'alphaCutoff', 'extras']) {
          expect(r[f], m[f], reason: '$name: $k: $f');
        }
        expect(r['doubleSided'] ?? false, m['doubleSided'], reason: '$name $k');
        if (m['alphaMode'] == 'BLEND') {
          seen.add(Surf.values.firstWhere((s) => 'item ${s.name}' == k));
          alphas.add(alpha(m));
        }
      }
    }
    expect(seen, {Surf.body, Surf.liquid, Surf.smoke, Surf.gem});
    expect(alphas, containsAll([0.35, 0.7]), reason: 'clear and frosted');
  });

  test('a picked-up item keeps its design; a bad one is dropped', () {
    var d = const RoomDesign(name: 'Items', width: 8, depth: 8);
    d = put(d, ItemKit.startOf('key'), 2, 2);
    final o = d.objects.single;
    final (moved, _) = placeObject(d, o.type, 5, 5, 1, id: o.id, from: o);
    expect(moved!.objects.single.item, o.item);
    expect(moved.objects.single.turn, 1);
    final broken = d.copyWith(
      objects: [
        o.copyWith(item: () => {'kind': 'room'}),
      ],
    );
    expect(repairRoom(broken).objects, isEmpty);
    final bare = d.copyWith(objects: [o.copyWith(item: () => null)]);
    expect(repairRoom(bare).objects, isEmpty);
  });
}

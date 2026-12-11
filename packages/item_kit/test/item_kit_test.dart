import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

Map<String, Object?> _glbJson(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  expect(bd.getUint32(0, Endian.little), 0x46546C67);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map<String, Object?>;
}

void main() {
  test('every ready-made item is valid and builds', () {
    expect(gameItemPresets.length, greaterThanOrEqualTo(16));
    for (final d in gameItemPresets) {
      expect(ItemKit.validate(d), isEmpty, reason: d.name);
      final m = buildItemModel(d);
      // (A thin soft-cover book is a plain slab: a dozen triangles.)
      expect(m.triangleCount, greaterThan(d.family == 'book' ? 10 : 50), reason: d.name);
      if (d.family == 'potion') {
        expect(m.info.volumeMl, greaterThan(5), reason: d.name);
      }
    }
  });

  test('repair fills every slot and drops what a container cannot take', () {
    final d = ItemKit.repair(
      const GameItemDesign(parts: {'container': 'can12', 'cap': 'cork'}),
    );
    expect(d.part('cap'), 'tab');
    for (final s in ItemKit.slotsOf('potion')) {
      expect(d.parts.containsKey(s.id), isTrue);
    }
    expect(ItemKit.validate(
      const GameItemDesign(parts: {'container': 'can12', 'cap': 'cork'}),
    ), isNotEmpty);
    expect(ItemKit.validate(const GameItemDesign(family: 'chest')), isNotEmpty);
  });

  test('designs survive JSON', () {
    for (final d in gameItemPresets) {
      final r = ItemKit.repair(d);
      final back = GameItemDesign.fromJson(jsonDecode(jsonEncode(r.toJson())));
      expect(jsonEncode(ItemKit.repair(back).toJson()), jsonEncode(r.toJson()));
    }
  });

  test('shuffle is repeatable and valid', () {
    for (var seed = 0; seed < 30; seed++) {
      final a = ItemKit.shuffle(ItemKit.start, null, seed);
      expect(ItemKit.validate(a), isEmpty);
      expect(jsonEncode(a.toJson()),
          jsonEncode(ItemKit.shuffle(ItemKit.start, null, seed).toJson()));
      buildItemModel(a);
    }
  });

  test('Orbitz and boba are different: drift vs sink', () {
    final orb = buildItemModel(gameItemPresets.firstWhere((d) => d.name == 'Orbit Drift'));
    final boba = buildItemModel(gameItemPresets.firstWhere((d) => d.name == 'Boba Milk Tea'));
    expect(orb.info.floaties.single.kind, 'orbitz');
    expect(orb.info.floaties.single.behaviour, 'suspended-drift');
    expect(boba.info.floaties.single.kind, 'boba');
    expect(boba.info.floaties.single.behaviour, 'sink-bounce');
    double avgY(ItemModel m) {
      final f = m.pieces.where((p) => p.name.startsWith('floatie_')).toList();
      return f.fold(0.0, (a, p) => a + p.position.y) / f.length;
    }

    // Boba sit in the bottom quarter of the liquid; Orbitz spread up it.
    final bRoom = boba.room!, oRoom = orb.room!;
    expect(avgY(boba) - bRoom.lo, lessThan((bRoom.hi - bRoom.lo) * 0.3));
    expect(avgY(orb) - oRoom.lo, greaterThan((oRoom.hi - oRoom.lo) * 0.3));
    // Orbitz move by themselves; boba only when shaken.
    final op = orb.pieces.firstWhere((p) => p.motion == Motion.orbitz);
    expect((floatieAt(op, oRoom, 5, null) - floatieAt(op, oRoom, 0, null)).length,
        greaterThan(0.001));
    final bp = boba.pieces.firstWhere((p) => p.motion == Motion.boba);
    final rest = floatieAt(bp, bRoom, 5, null);
    final shaken = floatieAt(bp, bRoom, 5.1, 0.1);
    expect(shaken.y, greaterThan(rest.y));
  });

  test('a ramune holds a marble; floaties never leave the liquid', () {
    final r = buildItemModel(gameItemPresets.firstWhere((d) => d.name == 'Marble Soda'));
    expect(r.pieces.any((p) => p.name == 'marble'), isTrue);
    expect(r.info.floaties.any((f) => f.kind == 'marble'), isTrue);
    for (final d in gameItemPresets) {
      final m = buildItemModel(d);
      final room = m.room;
      if (room == null) continue;
      for (final p in m.pieces.where((p) => p.motion == Motion.orbitz)) {
        for (var t = 0.0; t < 30; t += 1.7) {
          final q = floatieAt(p, room, t, null);
          expect(q.y, inInclusiveRange(room.lo - 1e-9, room.hi + 1e-9));
          expect(Vector3(q.x, 0, q.z).length, lessThanOrEqualTo(room.at(q.y) + 1e-6));
        }
      }
    }
  });

  test('the export: .glb with game data, and the sidecar', () {
    for (final d in [gameItemPresets.first, gameItemPresets[2], ItemKit.presetsOf('potion').last]) {
      final m = buildItemModel(d);
      final j = _glbJson(exportItemGlb(m));
      final extras = j['extras'] as Map;
      expect(extras['container'], m.info.container);
      expect(extras['liquid'], isA<Map>());
      expect(extras['hold'], isA<Map>());
      expect(extras['spout'], hasLength(3));
      final names = [for (final n in j['nodes'] as List) (n as Map)['name']];
      expect(names, containsAll(['hold', 'spout', 'body']));
      final side = jsonDecode(itemSidecar(m)) as Map;
      expect(side['kind'], 'item.game');
      expect(side['volumeHint'], isNotNull);
      expect(side['design'], isA<Map>());
    }
    final boba = buildItemModel(gameItemPresets.firstWhere((d) => d.name == 'Boba Milk Tea'));
    final side = jsonDecode(itemSidecar(boba)) as Map;
    final fl = (side['floaties'] as List).single as Map;
    expect(fl['kind'], 'boba');
    expect(fl['count'], greaterThan(3));
  });

  test('the spout is above the hold point, and hung bags drink from below', () {
    for (final d in ItemKit.presetsOf('potion')) {
      final m = buildItemModel(d);
      final c = containerOf(m.info.container);
      if (c.lying) continue;
      if (c.hangs) {
        expect(m.info.spout.y, lessThan(m.info.hold.y), reason: d.name);
      } else {
        expect(m.info.spout.y, greaterThan(m.info.hold.y), reason: d.name);
      }
    }
  });

  test('sliders change the shape', () {
    final base = ItemKit.repair(const GameItemDesign(parts: {'container': 'longneck'}));
    double height(GameItemDesign d) => buildItemModel(d).info.bounds.$2.y;
    expect(height(base.withSlider('height', 1)), greaterThan(height(base) * 1.2));
    expect(height(base.withSlider('size', -1)), lessThan(height(base) * 0.8));
  });

  test('keys, coins and gems: ready-made sets, repair, shuffle', () {
    for (final fam in ['key', 'coin', 'gem', 'book']) {
      expect(ItemKit.presetsOf(fam).length, greaterThanOrEqualTo(8), reason: fam);
      expect(familyOf(fam).ready, isTrue);
      final start = ItemKit.startOf(fam);
      expect(start.family, fam);
      for (final s in ItemKit.slotsOf(fam)) {
        expect(start.parts.containsKey(s.id), isTrue, reason: s.id);
      }
      expect(start.parts.containsKey('container'), isFalse);
      for (var seed = 0; seed < 20; seed++) {
        final a = ItemKit.shuffle(start, null, seed);
        expect(a.family, fam);
        expect(ItemKit.validate(a), isEmpty, reason: '$fam $seed');
        expect(jsonEncode(a.toJson()),
            jsonEncode(ItemKit.shuffle(start, null, seed).toJson()));
        expect(buildItemModel(a).triangleCount, greaterThan(fam == 'book' ? 10 : 20));
      }
    }
    // A potion's slot on a key is refused; a key's bit must fit its shaft.
    expect(ItemKit.validate(const GameItemDesign(
        family: 'key', parts: {'container': 'flask'})), isNotEmpty);
    expect(ItemKit.validate(const GameItemDesign(
        family: 'key', parts: {'shaft': 'blade', 'bit': 'tubular'})), isNotEmpty);
    expect(ItemKit.repair(const GameItemDesign(
        family: 'key', parts: {'shaft': 'blade', 'bit': 'tubular'})).part('bit'),
        isNot('tubular'));
    // POG milk caps are card or plastic.
    expect(ItemKit.repair(const GameItemDesign(
        family: 'coin', parts: {'coinShape': 'pog'})).part('coinFinish'), 'card');
  });

  test('books: every type builds, with sizes of its own', () {
    expect(familyOf('book').ready, isTrue);
    expect(familyOf('scroll').ready, isFalse);
    final types = [for (final o in ItemKit.slot('bookType')!.options) o.id];
    expect(types, hasLength(8));
    final presets = ItemKit.presetsOf('book');
    for (final t in types) {
      expect(presets.any((d) => d.part('bookType') == t), isTrue, reason: t);
    }
    final dims = <String, List<double>>{};
    for (final t in types) {
      final d = ItemKit.repair(GameItemDesign(family: 'book', parts: {'bookType': t}));
      expect(ItemKit.validate(d), isEmpty, reason: t);
      // Each type's own material, spine and page edges are among its options.
      for (final s in ['bookMaterial', 'bookSpine', 'bookEdges']) {
        expect(ItemKit.slot(s)!.optionsFor(d).any((o) => o.id == d.part(s)), isTrue,
            reason: '$t $s');
      }
      final m = buildItemModel(d);
      final (lo, hi) = m.info.bounds;
      expect(lo.y, closeTo(0, 1e-9), reason: t);
      expect(m.triangleCount, greaterThan(10), reason: t);
      dims[t] = [hi.y - lo.y, hi.x - lo.x, hi.z - lo.z];
      expect(m.info.family, 'book');
    }
    // Real sizes: a tome is big and fat, a comic thin, a picture book wide.
    expect(dims['tome']![2], greaterThan(dims['novel']![2] * 2));
    expect(dims['comic']![2], lessThan(0.008));
    expect(dims['picture']![1], greaterThan(dims['picture']![0]));
    expect(dims['magazine']![0], greaterThan(dims['paperback']![0] * 1.4));
    // A type fixes what does not fit it: no bands on a comic, no spiral
    // except on a notebook, no gilding on a paperback.
    GameItemDesign book(String type, Map<String, String> parts) =>
        ItemKit.repair(GameItemDesign(family: 'book', parts: {'bookType': type, ...parts}));
    expect(book('comic', {'bookSpine': 'bands'}).part('bookSpine'), isNot('bands'));
    expect(book('novel', {'bookSpine': 'spiral'}).part('bookSpine'), isNot('spiral'));
    expect(book('notebook', {'bookSpine': 'spiral'}).part('bookSpine'), 'spiral');
    expect(book('paperback', {'bookEdges': 'gilded'}).part('bookEdges'), isNot('gilded'));
    expect(book('tome', {'bookEdges': 'gilded'}).part('bookEdges'), 'gilded');
    expect(ItemKit.validate(GameItemDesign(
        family: 'book', parts: {'bookType': 'comic', 'bookSpine': 'bands'})), isNotEmpty);
    // Changing the type brings the new type's own choices.
    expect(book('tome', {}).part('bookMaterial'), 'leather');
    expect(book('magazine', {}).part('bookSpine'), 'stapled');
  });

  test('book sliders change the size, wear changes the picture', () {
    final b = ItemKit.startOf('book');
    (double, double, double) size(GameItemDesign d) {
      final (lo, hi) = buildItemModel(d).info.bounds;
      return (hi.y - lo.y, hi.x - lo.x, hi.z - lo.z);
    }

    final base = size(b);
    expect(size(b.withSlider('bookHeight', 1)).$1, greaterThan(base.$1 * 1.2));
    expect(size(b.withSlider('bookWidth', -1)).$2, lessThan(base.$2 * 0.8));
    expect(size(b.withSlider('bookThick', 1)).$3, greaterThan(base.$3 * 1.4));
    final worn = buildItemModel(b.withSlider('bookWear', 1)).page;
    final fresh = buildItemModel(b.withSlider('bookWear', 0)).page;
    expect(worn, isNot(equals(fresh)));
    // Every thickness stays a real book (pages between the boards).
    for (final t in ItemKit.slot('bookType')!.options) {
      for (final v in [-1.0, 1.0]) {
        final d = ItemKit.repair(GameItemDesign(
            family: 'book', parts: {'bookType': t.id}, sliders: {'bookThick': v}));
        expect(size(d).$3, greaterThan(0.002), reason: t.id);
      }
    }
  });

  test('a book exports its own game data', () {
    final m = buildItemModel(ItemKit.repair(
        ItemKit.presetsOf('book').firstWhere((d) => d.part('bookType') == 'manga')));
    final side = jsonDecode(itemSidecar(m)) as Map;
    expect(side['family'], 'book');
    expect(side['type'], 'manga');
    expect(side['readsRightToLeft'], isTrue);
    expect(side['heightMm'], greaterThan(150));
    expect(side['spine'], hasLength(3));
    expect(side['coverMaterial'], isA<String>());
    expect(side['spineStyle'], isA<String>());
    final j = _glbJson(exportItemGlb(m));
    final names = [for (final n in j['nodes'] as List) (n as Map)['name']];
    expect(names, containsAll(['hold', 'spine']));
    expect(names, isNot(contains('spout')));
  });

  test('keys, coins and gems export their own game data', () {
    Map side(String name) => jsonDecode(itemSidecar(buildItemModel(
        gameItemPresets.firstWhere((d) => d.name == name)))) as Map;
    final key = side('House Key');
    expect(key['family'], 'key');
    expect(key['opens'], 'lock_house_key');
    expect(key['cutCode'], isA<String>());
    expect(key['tip'], hasLength(3));
    expect(key['ring'], hasLength(3));
    expect(key['extra'], 'ring');
    expect(key.containsKey('liquid'), isFalse);
    final coin = side('Silver Moon');
    expect(coin['value'], 5);
    expect(coin['currency'], 'silver');
    expect(coin['diameterMm'], greaterThan(15));
    expect(side('Skull POG')['currency'], 'pog');
    final gem = side('Ruby');
    expect(gem['cut'], 'round');
    expect(gem['carats'], greaterThan(0.5));
    expect(gem['mount'], hasLength(3));
    expect(side('Diamond Stone')['setting'], 'prong');
    // The .glb has the key's points as empty nodes, and no spout.
    final m = buildItemModel(gameItemPresets.firstWhere((d) => d.name == 'Castle Key'));
    final j = _glbJson(exportItemGlb(m));
    final names = [for (final n in j['nodes'] as List) (n as Map)['name']];
    expect(names, containsAll(['hold', 'tip', 'ring', 'stem', 'bow', 'bit']));
    expect(names, isNot(contains('spout')));
    // A key stands on its tip; a gem's setting holds it above the ground.
    expect(m.info.bounds.$1.y, closeTo(0, 1e-6));
    final set = buildItemModel(gameItemPresets.firstWhere((d) => d.name == 'Diamond Stone'));
    expect(set.pieces.any((p) => p.name == 'setting'), isTrue);
  });

  test('key sliders and coin stacks change the model', () {
    final k = ItemKit.startOf('key');
    double len(GameItemDesign d) => buildItemModel(d).info.bounds.$2.y;
    expect(len(k.withSlider('shaftLen', 1)), greaterThan(len(k) * 1.1));
    final c = ItemKit.startOf('coin').withPart('coinExtra', 'stack');
    final m = buildItemModel(c.withSlider('stackCount', 10));
    expect(m.pieces.any((p) => p.name == 'stack' && p.carrier), isTrue);
    expect((jsonDecode(itemSidecar(m)) as Map)['stack'], 10);
  });
}

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:item_kit/src/spikeball_build.dart' show SpikeBody;

Map<String, Object?> _glbJson(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  expect(bd.getUint32(0, Endian.little), 0x46546C67);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void main() {
  test('every ready-made item is valid and builds', () {
    expect(gameItemPresets.length, greaterThanOrEqualTo(16));
    for (final d in gameItemPresets) {
      expect(ItemKit.validate(d), isEmpty, reason: d.name);
      final m = buildItemModel(d);
      // (A thin soft-cover book is a plain slab: a dozen triangles; a shut
      // box is its walls and a top; a card, a photograph or a bent plate
      // is as flat; a shut card box of rounds is six printed sides.)
      expect(
        m.triangleCount,
        greaterThan(
          const {'roundBox': 10, 'shellBox': 10}[d.parts['ammoKind']] ??
              const {
                'book': 10,
                'box': 6,
                'keyitem': 10,
                'scrap': 10,
              }[d.family] ??
              50,
        ),
        reason: d.name,
      );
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
    expect(
      ItemKit.validate(
        const GameItemDesign(parts: {'container': 'can12', 'cap': 'cork'}),
      ),
      isNotEmpty,
    );
    // (A family still coming cannot be built.)
    expect(ItemKit.validate(const GameItemDesign(family: 'food')), isNotEmpty);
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
      expect(
        jsonEncode(a.toJson()),
        jsonEncode(ItemKit.shuffle(ItemKit.start, null, seed).toJson()),
      );
      buildItemModel(a);
    }
  });

  test('Orbitz and boba are different: drift vs sink', () {
    final orb = buildItemModel(
      gameItemPresets.firstWhere((d) => d.name == 'Orbit Drift'),
    );
    final boba = buildItemModel(
      gameItemPresets.firstWhere((d) => d.name == 'Boba Milk Tea'),
    );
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
    expect(
      (floatieAt(op, oRoom, 5, null) - floatieAt(op, oRoom, 0, null)).length,
      greaterThan(0.001),
    );
    final bp = boba.pieces.firstWhere((p) => p.motion == Motion.boba);
    final rest = floatieAt(bp, bRoom, 5, null);
    final shaken = floatieAt(bp, bRoom, 5.1, 0.1);
    expect(shaken.y, greaterThan(rest.y));
  });

  test('a ramune holds a marble; floaties never leave the liquid', () {
    final r = buildItemModel(
      gameItemPresets.firstWhere((d) => d.name == 'Marble Soda'),
    );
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
          expect(
            Vector3(q.x, 0, q.z).length,
            lessThanOrEqualTo(room.at(q.y) + 1e-6),
          );
        }
      }
    }
  });

  test('the export: .glb with game data, and the sidecar', () {
    for (final d in [
      gameItemPresets.first,
      gameItemPresets[2],
      ItemKit.presetsOf('potion').last,
    ]) {
      final m = buildItemModel(d);
      final j = _glbJson(exportItemGlb(m));
      final extras = j['extras'] as Map;
      expect(extras['container'], m.info.container);
      expect(extras['liquid'], isA<Map>());
      expect(extras['hold'], isA<Map>());
      expect(extras['spout'], hasLength(3));
      final names = [for (final n in j['nodes'] as List) (n as Map)['name']];
      expect(names, containsAll(['grip', 'spout', 'body']));
      final side = jsonDecode(itemSidecar(m)) as Map;
      expect(side['kind'], 'item.game');
      expect(side['volumeHint'], isNotNull);
      expect(side['design'], isA<Map>());
    }
    final boba = buildItemModel(
      gameItemPresets.firstWhere((d) => d.name == 'Boba Milk Tea'),
    );
    final side = jsonDecode(itemSidecar(boba)) as Map;
    final fl = (side['floaties'] as List).single as Map;
    expect(fl['kind'], 'boba');
    expect(fl['count'], greaterThan(3));
  });

  test('no item\'s game data takes a key of the file around it', () {
    for (final d in gameItemPresets) {
      final m = buildItemModel(d);
      final extras = _glbJson(exportItemGlb(m))['extras'] as Map;
      expect(extras['kind'], 'item', reason: d.name);
      expect(extras['item'], d.name);
      expect(extras['look'], m.look.name, reason: d.name);
      final side = jsonDecode(itemSidecar(m)) as Map;
      expect(side['kind'], 'item.game', reason: d.name);
      expect(side['version'], 1, reason: d.name);
      expect(side['name'], d.name);
      // (Nor a named point a key of the game data, or the other way.)
      if (m.info.family == 'potion') continue;
      final own = [
        'units', 'up', 'forward', 'id', 'family', 'material', 'hold', //
        'size', 'bounds', 'extra',
        ...m.info.game.keys, ...m.info.points.keys,
      ];
      expect(own.toSet(), hasLength(own.length), reason: '${d.name}: $own');
    }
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
    final base = ItemKit.repair(
      const GameItemDesign(parts: {'container': 'longneck'}),
    );
    double height(GameItemDesign d) => buildItemModel(d).info.bounds.$2.y;
    expect(
      height(base.withSlider('height', 1)),
      greaterThan(height(base) * 1.2),
    );
    expect(height(base.withSlider('size', -1)), lessThan(height(base) * 0.8));
  });

  test('keys, coins and gems: ready-made sets, repair, shuffle', () {
    for (final fam in ['key', 'coin', 'gem', 'book']) {
      expect(
        ItemKit.presetsOf(fam).length,
        greaterThanOrEqualTo(8),
        reason: fam,
      );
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
        expect(
          jsonEncode(a.toJson()),
          jsonEncode(ItemKit.shuffle(start, null, seed).toJson()),
        );
        expect(
          buildItemModel(a).triangleCount,
          greaterThan(fam == 'book' ? 10 : 20),
        );
      }
    }
    // A potion's slot on a key is refused; a key's bit must fit its shaft.
    expect(
      ItemKit.validate(
        const GameItemDesign(family: 'key', parts: {'container': 'flask'}),
      ),
      isNotEmpty,
    );
    expect(
      ItemKit.validate(
        const GameItemDesign(
          family: 'key',
          parts: {'shaft': 'blade', 'bit': 'tubular'},
        ),
      ),
      isNotEmpty,
    );
    expect(
      ItemKit.repair(
        const GameItemDesign(
          family: 'key',
          parts: {'shaft': 'blade', 'bit': 'tubular'},
        ),
      ).part('bit'),
      isNot('tubular'),
    );
    // POG milk caps are card or plastic.
    expect(
      ItemKit.repair(
        const GameItemDesign(family: 'coin', parts: {'coinShape': 'pog'}),
      ).part('coinFinish'),
      'card',
    );
  });

  test('books: every type builds, with sizes of its own', () {
    expect(familyOf('book').ready, isTrue);
    final types = [for (final o in ItemKit.slot('bookType')!.options) o.id];
    expect(types, hasLength(8));
    final presets = ItemKit.presetsOf('book');
    for (final t in types) {
      expect(presets.any((d) => d.part('bookType') == t), isTrue, reason: t);
    }
    final dims = <String, List<double>>{};
    for (final t in types) {
      final d = ItemKit.repair(
        GameItemDesign(family: 'book', parts: {'bookType': t}),
      );
      expect(ItemKit.validate(d), isEmpty, reason: t);
      // Each type's own material, spine and page edges are among its options.
      for (final s in ['bookMaterial', 'bookSpine', 'bookEdges']) {
        expect(
          ItemKit.slot(s)!.optionsFor(d).any((o) => o.id == d.part(s)),
          isTrue,
          reason: '$t $s',
        );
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
        ItemKit.repair(
          GameItemDesign(family: 'book', parts: {'bookType': type, ...parts}),
        );
    expect(
      book('comic', {'bookSpine': 'bands'}).part('bookSpine'),
      isNot('bands'),
    );
    expect(
      book('novel', {'bookSpine': 'spiral'}).part('bookSpine'),
      isNot('spiral'),
    );
    expect(
      book('notebook', {'bookSpine': 'spiral'}).part('bookSpine'),
      'spiral',
    );
    expect(
      book('paperback', {'bookEdges': 'gilded'}).part('bookEdges'),
      isNot('gilded'),
    );
    expect(book('tome', {'bookEdges': 'gilded'}).part('bookEdges'), 'gilded');
    expect(
      ItemKit.validate(
        GameItemDesign(
          family: 'book',
          parts: {'bookType': 'comic', 'bookSpine': 'bands'},
        ),
      ),
      isNotEmpty,
    );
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
        final d = ItemKit.repair(
          GameItemDesign(
            family: 'book',
            parts: {'bookType': t.id},
            sliders: {'bookThick': v},
          ),
        );
        expect(size(d).$3, greaterThan(0.002), reason: t.id);
      }
    }
  });

  test(
    'book corners, closures and ribbons fit only the types that take them',
    () {
      GameItemDesign book(String type, Map<String, String> parts) =>
          ItemKit.repair(
            GameItemDesign(family: 'book', parts: {'bookType': type, ...parts}),
          );
      List<String> opts(String slot, String type) => [
        for (final o in ItemKit.slot(slot)!.optionsFor(book(type, {}))) o.id,
      ];
      expect(opts('bookCorners', 'novel'), ['plain', 'caps']);
      expect(opts('bookCorners', 'comic'), ['plain']);
      expect(opts('bookClosure', 'tome'), [
        'none',
        'strap',
        'clasp',
        'lock',
        'padlock',
      ]);
      expect(opts('bookClosure', 'notebook'), hasLength(5));
      expect(opts('bookClosure', 'paperback'), ['none']);
      expect(opts('bookRibbon', 'picture'), ['none', 'ribbon']);
      expect(opts('bookRibbon', 'magazine'), ['none']);
      expect(opts('bookLayout', 'comic'), contains('panels'));
      expect(opts('bookLayout', 'novel'), isNot(contains('panels')));
      expect(
        book('comic', {'bookCorners': 'caps'}).part('bookCorners'),
        'plain',
      );
      expect(
        book('manga', {'bookClosure': 'lock'}).part('bookClosure'),
        'none',
      );
      expect(
        book('novel', {'bookLayout': 'panels'}).part('bookLayout'),
        'band',
      );
      expect(
        ItemKit.validate(
          GameItemDesign(
            family: 'book',
            parts: {'bookType': 'comic', 'bookRibbon': 'ribbon'},
          ),
        ),
        isNotEmpty,
      );
      // Their pieces are built only when chosen (and fit).
      List<String> names(GameItemDesign d) => [
        for (final p in buildItemModel(d).pieces) p.name,
      ];
      final plain = names(book('tome', {}));
      expect(plain, isNot(contains('caps')));
      expect(plain, isNot(contains('ribbon')));
      expect(names(book('tome', {'bookCorners': 'caps'})), contains('caps'));
      expect(names(book('tome', {'bookRibbon': 'ribbon'})), contains('ribbon'));
      expect(
        names(book('tome', {'bookClosure': 'strap'})),
        containsAll(['strap', 'buckle']),
      );
      expect(
        names(book('tome', {'bookClosure': 'clasp'})),
        containsAll(['hasp', 'plate']),
      );
      expect(
        names(book('tome', {'bookClosure': 'lock'})),
        containsAll(['hasp', 'plate']),
      );
      // The ribbon rests on the floor, nothing goes under it.
      final (lo, _) = buildItemModel(book('novel', {'bookRibbon': 'ribbon'}))
          .info
          .bounds;
      expect(lo.y, closeTo(0, 1e-9));
      // Metal's colour matters when there is metal.
      expect(
        ItemKit.channel('bookMetal')!
            .when!(book('tome', {'bookClosure': 'lock'})),
        isTrue,
      );
      expect(ItemKit.channel('bookMetal')!.when!(book('novel', {})), isFalse);
    },
  );

  test('a book soft cover has a page block that shows', () {
    for (final t in ['comic', 'magazine', 'paperback', 'manga']) {
      final d = ItemKit.repair(
        GameItemDesign(
          family: 'book',
          parts: {'bookType': t},
          sliders: {'bookThick': -1},
        ),
      );
      final names = [for (final p in buildItemModel(d).pieces) p.name];
      expect(names, containsAll(['cover', 'pages', 'spine']), reason: t);
      expect(
        buildItemModel(d).info.bounds.$2.z - buildItemModel(d).info.bounds.$1.z,
        greaterThan(0.0045),
        reason: t,
      );
    }
  });

  test('a book keeps the owner\'s title, saved with the design', () {
    const d = GameItemDesign(
      family: 'book',
      name: 'B',
      parts: {'bookType': 'tome'},
      text: '\u307e\u307b\u3046\u306e\u304f\u306b',
    );
    final j = jsonDecode(jsonEncode(d.toJson())) as Map;
    expect(j['text'], d.text);
    expect(GameItemDesign.fromJson(j).text, d.text);
    expect(ItemKit.repair(d).text, d.text);
    // Old files have no text and still load; designs without any omit it.
    final old = Map<String, Object?>.from(j)..remove('text');
    expect(GameItemDesign.fromJson(old).text, '');
    expect(
      const GameItemDesign(family: 'book').toJson().containsKey('text'),
      isFalse,
    );
    expect(GameItemDesign.fromJson({...old, 'text': 5}).text, '');
    // No words typed: a made-up title from our word list, always the same.
    const blank = GameItemDesign(family: 'book', name: 'Diary');
    expect(bookTitleOf(blank), bookTitleOf(blank));
    expect(bookTitleOf(blank).trim(), isNotEmpty);
    expect(bookTitleOf(blank.copyWith(text: '  Sea \n  Song  ')), 'Sea Song');
    expect(cleanTitle('x' * 99).length, bookTitleMax);
    // A title shows on the page; other families keep no text.
    final a = buildItemModel(ItemKit.repair(d)).page;
    final b = buildItemModel(ItemKit.repair(d.copyWith(text: 'Salt & Bones')))
        .page;
    expect(a, isNot(equals(b)));
    expect(ItemKit.repair(const GameItemDesign(text: 'hi')).text, '');
    // The ready-made books each have a title, one in kana.
    final presets = ItemKit.presetsOf('book');
    expect(presets.length, inInclusiveRange(10, 15));
    expect(presets.every((p) => p.text.isNotEmpty), isTrue);
    expect(
      presets.any((p) => p.text.runes.any((c) => c >= 0x3040 && c <= 0x30FF)),
      isTrue,
    );
    final font = bookFontOf('dialog');
    for (final p in presets) {
      for (final c in p.text.runes) {
        expect(
          font.has(c) || c == 0x20,
          isTrue,
          reason: '${p.name}: ${String.fromCharCode(c)}',
        );
      }
    }
    expect(bookFontOf('nope'), same(font));
    expect(ItemKit.slot('bookFont')!.options.first.id, 'dialog');
  });

  test('book colourways and shuffling', () {
    expect(bookColorways.length, inInclusiveRange(6, 10));
    final d = ItemKit.startOf('book');
    for (final w in bookColorways) {
      expect(w.isOn(w.applyTo(d)), isTrue);
      expect(ItemKit.validate(w.applyTo(d)), isEmpty);
    }
    final s = ItemKit.shuffle(d, null, 5);
    expect(ItemKit.validate(s), isEmpty);
    expect(s.text, isNotEmpty);
    expect(ItemKit.shuffle(d, 'cover', 5).text, d.text);
    expect(ItemKit.shuffle(d, 'title', 5).text, isNot(d.text));
  });

  test('a book exports its own game data', () {
    final m = buildItemModel(
      ItemKit.repair(
        ItemKit.presetsOf('book')
            .firstWhere((d) => d.part('bookType') == 'manga'),
      ),
    );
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
    expect(names, containsAll(['grip', 'spine']));
    expect(names, isNot(contains('spout')));
  });

  test('keys, coins and gems export their own game data', () {
    Map side(String name) => jsonDecode(
      itemSidecar(
        buildItemModel(gameItemPresets.firstWhere((d) => d.name == name)),
      ),
    ) as Map;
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
    final m = buildItemModel(
      gameItemPresets.firstWhere((d) => d.name == 'Castle Key'),
    );
    final j = _glbJson(exportItemGlb(m));
    final names = [for (final n in j['nodes'] as List) (n as Map)['name']];
    expect(names, containsAll(['grip', 'tip', 'ring', 'stem', 'bow', 'bit']));
    expect(names, isNot(contains('spout')));
    // A key stands on its tip; a gem's setting holds it above the ground.
    expect(m.info.bounds.$1.y, closeTo(0, 1e-6));
    final set = buildItemModel(
      gameItemPresets.firstWhere((d) => d.name == 'Diamond Stone'),
    );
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

  test('boxes: every type builds in every state it takes', () {
    expect(familyOf('box').ready, isTrue);
    expect(ItemKit.presetsOf('box').length, greaterThanOrEqualTo(10));
    for (final d in ItemKit.presetsOf('box')) {
      expect(ItemKit.validate(d), isEmpty, reason: d.name);
    }
    for (final b in boxSpecs) {
      final sizes = <String, int>{};
      for (final st in b.states) {
        final d = ItemKit.repair(
          GameItemDesign(
            family: 'box',
            parts: {'boxType': b.id, 'boxState': st},
          ),
        );
        expect(d.part('boxState'), st);
        final m = buildItemModel(d);
        sizes[st] = m.triangleCount;
        final (lo, hi) = m.info.bounds;
        expect(
          lo.y,
          closeTo(0, 1e-6),
          reason: '${b.id} $st stands on the floor',
        );
        expect(hi.y, greaterThan(b.h * 0.9), reason: '${b.id} $st');
        expect(m.info.game['state'], st);
        expect(m.info.game['open'], st == 'open' || st == 'half');
      }
      // An open box has an inside and flaps (or a lid): more to draw.
      if (b.states.contains('open')) {
        expect(sizes['open'], greaterThan(sizes['closed']!), reason: b.id);
      }
    }
    // A state or contents a type does not take is put right.
    final carry = ItemKit.repair(
      const GameItemDesign(
        family: 'box',
        parts: {'boxType': 'carry', 'boxState': 'open', 'boxFill': 'peanuts'},
      ),
    );
    expect(carry.part('boxState'), 'closed');
    expect(carry.part('boxFill'), 'empty');
    expect(
      ItemKit.validate(
        const GameItemDesign(
          family: 'box',
          parts: {'boxType': 'stack', 'boxState': 'open'},
        ),
      ),
      isNotEmpty,
    );
  });

  test('box sliders size it, contents fill it, shuffles build', () {
    final base = ItemKit.repair(
      const GameItemDesign(
        family: 'box',
        parts: {'boxType': 'shipping', 'boxState': 'open'},
      ),
    );
    Vector3 size(GameItemDesign d) {
      final (lo, hi) = buildItemModel(d.withPart('boxState', 'closed'))
          .info
          .bounds;
      return hi - lo;
    }

    final s0 = size(base);
    expect(s0.x, closeTo(0.40, 1e-6));
    expect(s0.y, closeTo(0.32, 1e-6));
    expect(s0.z, closeTo(0.34, 1e-6));
    expect(size(base.withSlider('boxWidth', 1)).x, closeTo(0.64, 1e-6));
    expect(size(base.withSlider('boxHeight', -1)).y, closeTo(0.192, 1e-6));
    expect(size(base.withSlider('boxDepth', 1)).z, greaterThan(s0.z * 1.5));
    final empty = buildItemModel(base).triangleCount;
    for (final fill in ['peanuts', 'items']) {
      final m = buildItemModel(base.withPart('boxFill', fill));
      expect(m.triangleCount, greaterThan(empty), reason: fill);
      expect(m.pieces.any((p) => p.name == 'contents'), isTrue);
      expect(m.info.game['contents'], fill);
    }
    // Shut, the contents are told to the game but not built.
    final shut = buildItemModel(
      base.withPart('boxState', 'taped').withPart('boxFill', 'items'),
    );
    expect(shut.pieces.any((p) => p.name == 'contents'), isFalse);
    expect(shut.info.game['contents'], 'items');
    expect(shut.info.game['surfaceTop'], closeTo(0.32, 1e-6));
    for (var seed = 0; seed < 30; seed++) {
      final a = ItemKit.shuffle(base, null, seed);
      expect(a.family, 'box');
      expect(ItemKit.validate(a), isEmpty, reason: '$seed');
      expect(buildItemModel(a).triangleCount, greaterThanOrEqualTo(7));
    }
  });

  test('a box page: every box on it, materials, markings and wear', () {
    for (final d in [
      ...ItemKit.presetsOf('box'),
      for (final b in boxSpecs)
        for (final v in [-1.0, 1.0])
          GameItemDesign(
            family: 'box',
            parts: {'boxType': b.id},
            sliders: {
              'boxWidth': v, 'boxHeight': v, 'boxDepth': v, //
            },
          ),
    ]) {
      final plan = BoxPlan(ItemKit.repair(d));
      expect(plan.texels, inInclusiveRange(20, 128), reason: d.name);
      for (final u in plan.units) {
        expect(u.bx + u.blockW, lessThanOrEqualTo(256));
        expect(u.by + u.blockH, lessThanOrEqualTo(boxArtRows));
      }
    }
    final base = ItemKit.repair(
      const GameItemDesign(family: 'box', parts: {'boxType': 'shipping'}),
    );
    List<int> page(GameItemDesign d) => buildItemModel(d).page;
    final plain = page(base);
    expect(plain.every((c) => (c >> 24) & 255 == 255), isTrue);
    for (final (slot, option) in const [
      ('boxState', 'taped'),
      ('boxMaterial', 'white'),
      ('boxMaterial', 'board'),
      ('boxMaterial', 'printed'),
      ('boxLabel', 'label'),
      ('boxIcons', 'icons'),
      ('boxScribble', 'arrow'),
      ('boxScribble', 'word'),
    ]) {
      expect(page(base.withPart(slot, option)), isNot(plain), reason: option);
    }
    expect(page(base.withSlider('boxWear', 1)), isNot(plain));
    // A colourway makes a printed box in its colours.
    final way = ItemKit.repair(withBoxColorway(base, boxColorways.first));
    expect(way.part('boxMaterial'), 'printed');
    expect(boxColorways.first.isOn(way), isTrue);
    expect(boxColorways.where((w) => w.label.contains('Putty')), hasLength(1));
    expect(boxWords, contains(boxWordOf(base)));
  });

  test('a box exports its own game data', () {
    final d = ItemKit.presetsOf('box')
        .firstWhere((p) => p.name == 'Moving Box');
    final m = buildItemModel(d);
    final j = itemGameJson(m);
    expect(j['family'], 'box');
    expect(j['type'], 'shipping');
    expect(j['state'], 'taped');
    expect(j['container'], isTrue);
    expect(j['label'], isTrue);
    expect(j['widthMm'], 400);
    expect(exportItemGlb(m).length, greaterThan(1000));
    final stack = buildItemModel(
      ItemKit.presetsOf('box').firstWhere((p) => p.name == 'Stack of Boxes'),
    );
    expect(stack.info.game['boxes'], 4);
    expect(stack.info.game['surfaceTop'], isNull);
  });

  test('spiky balls: spikes stand on their seats and never meet', () {
    expect(familyOf('spikeball').ready, isTrue);
    expect(ItemKit.presetsOf('spikeball').length, greaterThanOrEqualTo(10));
    for (final d in ItemKit.presetsOf('spikeball')) {
      expect(ItemKit.validate(d), isEmpty, reason: d.name);
    }
    var built = 0;
    for (final k in spikeKinds) {
      for (final t in ItemKit.slot('spikeType')!.options) {
        for (final l in spikeLayouts) {
          for (final v in const [-1.0, 1.0]) {
            final d = ItemKit.repair(
              GameItemDesign(
                name: '${k.id} ${t.id} $l $v',
                family: 'spikeball',
                parts: {'spikeKind': k.id, 'spikeType': t.id, 'spikeLayout': l},
                sliders: {'spikeSize': v, 'spikeLength': v, 'spikeThick': v},
              ),
            );
            final plan = SpikePlan(d);
            final why = d.name;
            expect(
              plan.spikes.length + plan.dropped,
              spikeDirections(l).length,
              reason: why,
            );
            final body = SpikeBody(plan);
            // Every foot fits on its flat seat.
            for (final room in body.footRoom) {
              expect(room, greaterThanOrEqualTo(0), reason: why);
            }
            if (plan.fitting != 'none') {
              expect(body.fitRoom, greaterThanOrEqualTo(0), reason: why);
            }
            // Each spike keeps to its own cone from the middle: no two
            // meet, and none meets the fitting.
            final env = [for (final c in body.footC) plan.envelope(c)];
            for (var i = 0; i < plan.spikes.length; i++) {
              for (var j = i + 1; j < plan.spikes.length; j++) {
                expect(
                  env[i] + env[j],
                  lessThan(angleOf(plan.spikes[i].dir, plan.spikes[j].dir)),
                  reason: why,
                );
              }
              for (final (dir, half) in plan.fitCones) {
                expect(
                  env[i] + half,
                  lessThan(angleOf(plan.spikes[i].dir, dir)),
                  reason: why,
                );
              }
            }
            if ((built++).isEven && v > 0) {
              final m = buildItemModel(d);
              expect(m.info.bounds.$1.y, closeTo(0, 1e-6), reason: why);
              expect(m.info.game['spikes'], plan.spikes.length, reason: why);
              expect(m.info.game['use'], k.use, reason: why);
            }
          }
        }
      }
    }
  });

  test('a spiky ball kind brings its parts; sliders size it', () {
    final mine = ItemKit.repair(
      const GameItemDesign(family: 'spikeball', parts: {'spikeKind': 'mine'}),
    );
    expect(mine.part('spikeFinish'), 'rusty');
    expect(mine.part('spikeFitting'), 'chain');
    expect(mine.part('spikeType'), 'prong');
    expect(followMain['spikeball'], contains('spikeFitting'));
    final toy = ItemKit.repair(
      const GameItemDesign(family: 'spikeball', parts: {'spikeKind': 'toy'}),
    );
    double dia(GameItemDesign d) =>
        buildItemModel(d).info.game['diameterMm']! as double;
    expect(dia(toy), 100);
    expect(dia(toy.withSlider('spikeSize', 1)), 230);
    expect(dia(toy.withSlider('spikeSize', -1)), 45);
    expect(dia(mine), 900);
    double len(GameItemDesign d) => SpikePlan(d).spikeLength;
    expect(len(toy.withSlider('spikeLength', 1)), greaterThan(len(toy)));
    expect(len(toy.withSlider('spikeLength', -1)), lessThan(len(toy)));
    double foot(GameItemDesign d) => SpikePlan(d).foot;
    expect(foot(toy.withSlider('spikeThick', -1)), lessThan(foot(toy)));
    // (Crowded spikes are narrowed to fit.)
    final crowd = toy.withPart('spikeLayout', '20').withSlider('spikeThick', 1);
    expect(foot(crowd), lessThan(foot(toy.withSlider('spikeThick', 1))));
    // Mixed colours go round the spikes in turn.
    expect({for (final s in SpikePlan(toy).spikes) s.colour}, {0, 1, 2, 3});
    expect(
      {
        for (final s in SpikePlan(toy.withPart('spikeMix', 'two')).spikes)
          s.colour,
      },
      {0, 1},
    );
    for (var seed = 0; seed < 30; seed++) {
      final a = ItemKit.shuffle(toy, null, seed);
      expect(a.family, 'spikeball');
      expect(ItemKit.validate(a), isEmpty, reason: '$seed');
      expect(buildItemModel(a).triangleCount, greaterThan(100));
    }
  });

  test('a spiky ball page: bodies, finishes and colourways', () {
    final base = ItemKit.repair(
      const GameItemDesign(
        family: 'spikeball',
        parts: {'spikeKind': 'toy', 'spikeBody': 'smooth'},
      ),
    );
    List<int> page(GameItemDesign d) => buildItemModel(d).page;
    final plain = page(base);
    expect(plain.every((c) => (c >> 24) & 255 == 255), isTrue);
    for (final (slot, option) in const [
      ('spikeBody', 'emboss'),
      ('spikeBody', 'ridges'),
      ('spikeBody', 'halves'),
      ('spikeFinish', 'soft'),
      ('spikeFinish', 'rusty'),
      ('spikeFinish', 'military'),
      ('spikeFinish', 'cast'),
    ]) {
      expect(page(base.withPart(slot, option)), isNot(plain), reason: option);
    }
    expect(page(base.withSlider('spikeWear', 1)), isNot(plain));
    expect(spikeColorways.length, greaterThanOrEqualTo(8));
    expect(spikeColorways.where((w) => w.label == 'Olive Drab'), hasLength(1));
    final way = ItemKit.repair(withSpikeColorway(base, spikeColorways[4]));
    expect(spikeColorways[4].isOn(way), isTrue);
    expect(page(way), isNot(plain));
  });

  test('a spiky ball exports its own game data', () {
    ItemModel of(String name) => buildItemModel(
      ItemKit.presetsOf('spikeball').firstWhere((p) => p.name == name),
    );
    final mine = itemGameJson(of('Sea Mine'));
    expect(mine['family'], 'spikeball');
    expect(mine['use'], 'mine');
    expect(mine['explosive'], isTrue);
    expect(mine['contactFuse'], isTrue);
    expect(mine['throwable'], isFalse);
    expect(mine['material'], 'rusty iron');
    expect(mine['chainEnd'], hasLength(3));
    final bomb = itemGameJson(of('Cartoon Bomb'));
    expect(bomb['lit'], isTrue);
    expect(bomb['throwable'], isTrue);
    expect(bomb['fuseTip'], hasLength(3));
    expect(bomb['spikes'], 0);
    final mace = of('Spiked Mace Head');
    expect(itemGameJson(mace)['sharp'], isTrue);
    expect(mace.info.points['grip'], isNotNull);
    expect(mace.info.hold, mace.info.points['grip']);
    final toy = itemGameJson(of('Wobble Buzz Ball'));
    expect(toy['use'], 'toy');
    expect(toy['bounces'], isTrue);
    expect(toy['diameterMm'], 100);
    expect(itemGameJson(of('Pineapple Grenade'))['pinRing'], hasLength(3));
    expect(exportItemGlb(of('Morning Star')).length, greaterThan(1000));
  });

  test('orbs: a kind brings its parts; sliders size and squash it', () {
    expect(familyOf('orb').ready, isTrue);
    expect(ItemKit.presetsOf('orb').length, greaterThanOrEqualTo(12));
    for (final d in ItemKit.presetsOf('orb')) {
      expect(ItemKit.validate(d), isEmpty, reason: d.name);
      final m = buildItemModel(d);
      expect(m.info.bounds.$1.y, closeTo(0, 1e-6), reason: d.name);
      expect(m.triangleCount, lessThan(2600), reason: d.name);
    }
    GameItemDesign of(String kind, [Map<String, String> parts = const {}]) =>
        ItemKit.repair(
          GameItemDesign(family: 'orb', parts: {'orbKind': kind, ...parts}),
        );
    final marble = of('marble');
    expect(marble.part('orbPattern'), 'catseye');
    expect(marble.part('orbMaterial'), 'core');
    expect(of('xp').part('orbMaterial'), 'glow');
    expect(of('crystal').part('orbStand'), 'ring');
    expect(of('gem').part('orbShape'), 'facet');
    expect(followMain['orb'], contains('orbMaterial'));
    double dia(GameItemDesign d) =>
        buildItemModel(d).info.game['diameterMm']! as double;
    expect(dia(marble), 16);
    expect(dia(marble.withSlider('orbSize', 1)), 48);
    expect(dia(marble.withSlider('orbSize', -1)), 8);
    expect(dia(of('bead').withSlider('orbSize', -0.5)), 6);
    expect(dia(of('crystal')), 150);
    expect(dia(of('crystal').withSlider('orbSize', 1)), 450);
    // Squash keeps the orb on the ground, lower and wider.
    final ball = of('bouncy');
    double tall(GameItemDesign d) => buildItemModel(d).info.bounds.$2.y;
    double across(GameItemDesign d) {
      final (lo, hi) = buildItemModel(d).info.bounds;
      return hi.x - lo.x;
    }

    expect(tall(ball.withSlider('orbSquash', -1)), lessThan(tall(ball) * 0.6));
    expect(
      tall(ball.withSlider('orbSquash', 1)),
      greaterThan(tall(ball) * 1.4),
    );
    expect(across(ball.withSlider('orbSquash', -1)), greaterThan(across(ball)));
    for (final s in ItemKit.slot('orbShape')!.options) {
      final m = buildItemModel(ball.withPart('orbShape', s.id));
      expect(m.info.bounds.$1.y, closeTo(0, 1e-6), reason: s.id);
      expect(m.info.game['shape'], s.id);
    }
    for (var seed = 0; seed < 40; seed++) {
      final a = ItemKit.shuffle(marble, null, seed);
      expect(a.family, 'orb');
      expect(ItemKit.validate(a), isEmpty, reason: '$seed');
      final m = buildItemModel(a);
      expect(m.triangleCount, greaterThan(60), reason: '$seed');
      expect(m.info.bounds.$1.y, closeTo(0, 1e-6), reason: '$seed');
    }
  });

  test('orbs: layers inside glass, coats, halos, and what holds them', () {
    GameItemDesign of(String kind, [Map<String, String> parts = const {}]) =>
        ItemKit.repair(
          GameItemDesign(
            family: 'orb',
            parts: {'orbKind': kind, 'orbStand': 'none', ...parts},
          ),
        );
    Set<String> names(GameItemDesign d) => {
      for (final p in buildItemModel(d).pieces) p.name,
    };
    // A cat's eye is a real vane inside a clear shell; ribbons are a
    // layer with its far side; a plain glass marble has a core.
    expect(names(of('marble')), {'glass', 'vane'});
    expect(names(of('marble', {'orbPattern': 'twist'})), {
      'glass',
      'ribbons',
      'ribbonsBack',
    });
    expect(names(of('marble', {'orbPattern': 'solid'})), {'glass', 'core'});
    expect(
      names(of('marble', {'orbMaterial': 'tinted', 'orbPattern': 'solid'})),
      {'glass', 'wall'},
    );
    expect(names(of('shooter')), {'coat', 'body'});
    expect(names(of('bouncy')), {'body'});
    expect(names(of('xp')), {'halo', 'haloMid', 'core'});
    // Every layer keeps its distance from the next.
    for (final s in ItemKit.slot('orbShape')!.options) {
      for (final v in const [-1.0, 0.0, 1.0]) {
        for (final k in const ['bead', 'marble', 'crystal']) {
          final plan = OrbPlan(
            of(k, {
              'orbShape': s.id,
              'orbPattern': 'twist',
              'orbMaterial': 'core',
            }).withSlider('orbSize', v).withSlider('orbSquash', -v),
          );
          final why = '$k ${s.id} $v';
          if (plan.inner == 'none') {
            expect(plan.onSkin, isTrue, reason: why);
            continue;
          }
          final room = (1 - plan.ribbons) * plan.thin * plan.r;
          expect(room, greaterThanOrEqualTo(0.00054), reason: why);
          expect(plan.ribbonsBack, lessThan(plan.ribbons), reason: why);
        }
      }
    }
    // A glass page is see-through between its ribbons; a solid one is not.
    bool clearTexels(GameItemDesign d) =>
        buildItemModel(d).page.any((c) => (c >> 24) & 255 != 255);
    expect(clearTexels(of('marble', {'orbPattern': 'twist'})), isTrue);
    expect(clearTexels(of('shooter')), isFalse);
    // On a stand the orb is held off the ground, above the stand's seat.
    for (final st in const ['ring', 'cup', 'claw']) {
      for (final s in ItemKit.slot('orbShape')!.options) {
        final m = buildItemModel(
          of('crystal', {'orbStand': st, 'orbShape': s.id}),
        );
        final glass = m.pieces.firstWhere((p) => p.name == 'glass');
        final why = '$st ${s.id}';
        expect(glass.mesh.bounds[1], greaterThan(0.001), reason: why);
        expect(m.info.points['seat'], isNotNull, reason: why);
        expect(m.info.bounds.$1.y, closeTo(0, 1e-6), reason: why);
        expect(m.info.game['rolls'], isFalse, reason: why);
      }
    }
    // A pile: a few dozen at most, none touching another.
    for (final (heap, room) in const [(false, 1.54), (true, 1.75)]) {
      final at = orbPile(room * 2.1, 4, 2.1, heap: heap, seed: 3);
      expect(at.length, inInclusiveRange(12, 40));
      for (var i = 0; i < at.length; i++) {
        for (var j = i + 1; j < at.length; j++) {
          expect((at[i] - at[j]).length, greaterThan(2.05));
        }
      }
    }
  });

  test('an orb page: patterns, materials, sparkle and colourways', () {
    final base = ItemKit.repair(
      const GameItemDesign(
        family: 'orb',
        parts: {
          'orbKind': 'shooter',
          'orbPattern': 'solid',
          'orbMaterial': 'gloss',
        },
      ),
    );
    List<int> page(GameItemDesign d) => buildItemModel(d).page;
    final plain = page(base);
    final seen = <String, List<int>>{};
    for (final o in ItemKit.slot('orbPattern')!.options) {
      if (o.id == 'solid') continue;
      final p = page(
        base.withPart('orbPattern', o.id).withPart('orbMix', 'three'),
      );
      expect(p, isNot(plain), reason: o.id);
      for (final e in seen.entries) {
        expect(p, isNot(e.value), reason: '${o.id} = ${e.key}');
      }
      seen[o.id] = p;
    }
    for (final o in ItemKit.slot('orbMaterial')!.options) {
      if (o.id == 'gloss') continue;
      expect(
        page(base.withPart('orbMaterial', o.id)),
        isNot(plain),
        reason: o.id,
      );
    }
    expect(page(base.withPart('orbSparkle', 'glitter')), isNot(plain));
    expect(page(base.withPart('orbSparkle', 'aventurine')), isNot(plain));
    final swirl = base.withPart('orbPattern', 'swirl');
    expect(page(swirl.withSlider('orbTwist', 1)), isNot(page(swirl)));
    expect(page(swirl.withSlider('orbDetail', 1)), isNot(page(swirl)));
    expect(orbColorways.length, greaterThanOrEqualTo(8));
    expect(orbColorways.where((w) => w.label == 'River Stone'), hasLength(1));
    final way = ItemKit.repair(withOrbColorway(base, orbColorways[3]));
    expect(orbColorways[3].isOn(way), isTrue);
    expect(page(way), isNot(plain));
  });

  test('an orb exports its own game data', () {
    ItemModel of(String name) => buildItemModel(
      ItemKit.presetsOf('orb').firstWhere((p) => p.name == name),
    );
    final cat = itemGameJson(of("Classic Cat's Eye"));
    expect(cat['family'], 'orb');
    expect(cat['use'], 'marble');
    expect(cat['material'], 'clear glass');
    expect(cat['transparent'], isTrue);
    expect(cat['glow'], isFalse);
    expect(cat['sizeMm'], closeTo(16, 0.5));
    expect(cat['throwable'], isTrue);
    expect(cat['rolls'], isTrue);
    expect(cat['count'], 1);
    final xp = itemGameJson(of('XP Orb'));
    expect(xp['use'], 'xp');
    expect(xp['glow'], isTrue);
    expect(xp['glowColor'], '#a8e61d');
    expect(xp['weightG'], 0);
    final bouncy = itemGameJson(of('Bouncy Ball'));
    expect(bouncy['bounces'], isTrue);
    expect(bouncy['material'], 'rubber');
    final ball = of('Crystal Ball on a Stand');
    expect(itemGameJson(ball)['stand'], 'ring');
    expect(itemGameJson(ball)['use'], 'decor');
    expect(itemGameJson(ball)['rolls'], isFalse);
    expect(itemGameJson(ball)['seat'], hasLength(3));
    expect(itemGameJson(of('Statue Eye'))['use'], 'eye');
    expect(itemGameJson(of('Ruby Gem'))['use'], 'gem');
    expect(itemGameJson(of('Ruby Gem'))['rolls'], isFalse);
    expect(itemGameJson(of('Cannonball'))['use'], 'projectile');
    expect(itemGameJson(of('Pearl'))['use'], 'treasure');
    final jar = itemGameJson(of('Jar of Marbles'));
    expect(jar['holder'], 'jar');
    expect(jar['count'], inInclusiveRange(24, 40));
    expect(jar['throwable'], isFalse);
    expect(jar['opening'], hasLength(3));
    expect(itemGameJson(of('Bowl of Bouncy Balls'))['holder'], 'bowl');
    expect(exportItemGlb(of('Jar of Marbles')).length, greaterThan(1000));
    expect(exportItemGlb(of('XP Orb')).length, greaterThan(1000));
  });

  test(
    'the export carries the floaties\' motion: room, seed, speed, smoke spin',
    () {
      final boba = buildItemModel(
        gameItemPresets.firstWhere((d) => d.name == 'Boba Milk Tea'),
      );
      final j = _glbJson(exportItemGlb(boba));
      final room = (j['extras'] as Map)['floatRoom'] as Map;
      final r = boba.room!;
      expect(room['lo'], closeTo(r.lo, 1e-4));
      expect(room['hi'], closeTo(r.hi, 1e-4));
      expect(((j['extras'] as Map)['render'] as Map)['wobble'], isA<bool>());
      expect(room['profile'], hasLength(r.ys.length));
      expect(room['ball'], closeTo(r.ball, 1e-4));
      final moving = [
        for (final n in j['nodes'] as List)
          if (((n as Map)['extras'] as Map?)?['motionData'] != null) n,
      ];
      expect(moving, isNotEmpty);
      final p = boba.pieces.firstWhere((p) => p.motion == Motion.boba);
      final d = floatieMotionJson(p);
      expect(d['seed'], p.seed);
      final rnd = math.Random(p.seed);
      expect(d['speed'], closeTo(0.6 + rnd.nextDouble() * 0.8, 1e-4));
      rnd.nextDouble();
      expect(d['hopScale'], closeTo(0.5 + rnd.nextDouble(), 1e-4));
      expect((moving.first['extras'] as Map)['motion'], 'boba');
      // Smoke: its spin rate.
      final smoky = [
        for (final d in gameItemPresets)
          if (buildItemModel(d).pieces.any((p) => p.motion == Motion.smoke)) d,
      ];
      if (smoky.isNotEmpty) {
        final sj = _glbJson(exportItemGlb(buildItemModel(smoky.first)));
        expect((sj['extras'] as Map)['smokeSpinRadPerSec'], 0.7);
      }
    },
  );

  test(
    'a piece with a motion and a carrier flag keeps both in one extras map',
    () {
      final p = ItemPiece(
        'x',
        MeshBuilder().build(),
        Surf.solid,
        motion: Motion.smoke,
        seed: 3,
        carrier: true,
      );
      final x = itemNodeExtras(p)!;
      expect(x['motion'], 'smoke');
      expect(x['carrier'], true);
      expect((x['motionData'] as Map)['spinRadPerSec'], 0.7);
      expect(
        itemNodeExtras(ItemPiece('y', MeshBuilder().build(), Surf.solid)),
        isNull,
      );
    },
  );
}

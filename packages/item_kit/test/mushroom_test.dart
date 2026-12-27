// The mushroom family: every kind with every part it takes builds on the
// ground within the triangle budget, exports a .glb with its game data,
// and draws in order (the flush check, as test/flush_test.dart).
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

/// A mushroom's triangles at most (the builder drops detail to stay in).
const _budget = 1000;

/// Wrong pixels per 10000 an item may have (as test/flush_test.dart).
const _limit = 15;

const _partSlots = [
  'mushSurface',
  'mushUnder',
  'mushStem',
  'mushRing',
  'mushDrips',
  'mushVeil',
  'mushEyes',
  'mushGlow',
  'mushGroup',
];

GameItemDesign _of(String form, [Map<String, String> parts = const {}]) =>
    ItemKit.repair(
      GameItemDesign(
        name: 'mush:$form ${parts.values.join(' ')}',
        family: 'mushroom',
        parts: {'mushForm': form, ...parts},
      ),
    );

/// Every kind with every option of every part it takes, one at a time.
Iterable<GameItemDesign> mushroomCombos() sync* {
  for (final f in ItemKit.slot('mushForm')!.options) {
    final probe = _of(f.id);
    yield probe;
    for (final s in _partSlots) {
      final slot = ItemKit.slot(s)!;
      for (final o in slot.optionsFor(probe)) {
        if (o.id == probe.part(s)) continue;
        yield _of(f.id, {s: o.id});
      }
    }
  }
}

/// Everything at once, and the slider ends, on every capped kind.
Iterable<GameItemDesign> mushroomMixes() sync* {
  var i = 0;
  for (final f in mushCapped) {
    for (final g in const ['one', 'three', 'five']) {
      i++;
      final d = _of(f, {
        'mushGroup': g,
        'mushEyes': const ['one', 'two', 'none'][i % 3],
        'mushDrips': const ['ink', 'bleeding', 'none'][i % 3],
        'mushVeil': i % 4 == 0 ? 'net' : 'none',
        'mushRing': const ['ring', 'skirt', 'none'][i % 3],
      });
      final v = i.isEven ? 1.0 : -1.0;
      yield d
          .withSlider('mushSize', v)
          .withSlider('mushWidth', -v)
          .withSlider('mushHeight', v)
          .withSlider('mushLean', i % 3 == 0 ? -v : v);
    }
  }
}

Map<String, Object?> _glbJson(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  expect(bd.getUint32(0, Endian.little), 0x46546C67);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void _onGround(GameItemDesign d) {
  expect(ItemKit.validate(d), isEmpty, reason: d.name);
  final m = buildItemModel(d);
  expect(m.info.bounds.$1.y, closeTo(0, 1e-6), reason: d.name);
  expect(m.triangleCount, lessThanOrEqualTo(_budget), reason: d.name);
  expect(m.triangleCount, greaterThan(40), reason: d.name);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'mushrooms: the ready-made ones are valid, on the ground, in budget',
    () {
      expect(familyOf('mushroom').ready, isTrue);
      expect(ItemKit.presetsOf('mushroom').length, greaterThanOrEqualTo(20));
      for (final d in ItemKit.presetsOf('mushroom')) {
        _onGround(d);
      }
    },
  );

  test('mushrooms: every kind with every part it takes builds', () {
    for (final d in [...mushroomCombos(), ...mushroomMixes()]) {
      _onGround(d);
    }
    for (final w in mushColorways) {
      for (final f in const ['convex', 'coral', 'shelf']) {
        _onGround(withMushColorway(_of(f), w));
      }
    }
    for (var seed = 0; seed < 60; seed++) {
      final d = ItemKit.shuffle(_of('convex'), null, seed);
      expect(d.family, 'mushroom');
      _onGround(d);
    }
  });

  test(
    'mushrooms: a kind brings its parts; groups and parts it cannot take',
    () {
      expect(_of('shelf').part('mushGroup'), 'one');
      expect(_of('coral').part('mushGroup'), 'one');
      expect(_of('morel').part('mushUnder'), 'smooth');
      final ink = _of('convex', {'mushDrips': 'ink'});
      final both = ink.withPart('mushVeil', 'net');
      expect(ItemKit.validate(both), isNotEmpty);
      expect(ItemKit.repair(both).part('mushVeil'), isNot('net'));
      expect(followMain['mushroom'], isNotEmpty);
      int count(GameItemDesign d) =>
          buildItemModel(d).info.game['count']! as int;
      for (final (g, n) in const [
        ('one', 1),
        ('two', 2),
        ('three', 3),
        ('five', 5),
      ]) {
        expect(count(_of('convex', {'mushGroup': g})), n);
      }
    },
  );

  test('mushrooms: the export, a .glb with its game data', () {
    for (final d in [
      ItemKit.presetsOf('mushroom').first,
      _of('coral'),
      _of('convex', {'mushVeil': 'net', 'mushGlow': 'on'}),
    ]) {
      final m = buildItemModel(d);
      final j = _glbJson(exportItemGlb(m));
      expect(j['nodes'], isNotEmpty);
      final game = itemGameJson(m);
      expect(game['form'], d.part('mushForm'));
      expect(game['heightMm'], greaterThan(0));
      final side = jsonDecode(itemSidecar(m)) as Map;
      expect(side['kind'], 'item.game');
    }
  });

  test('mushrooms draw in order', () async {
    final bad = <String>[];
    for (final d in [
      ...mushroomCombos(),
      ...mushroomMixes(),
      ...ItemKit.presetsOf('mushroom'),
    ]) {
      final v = await buildItemNode(d);
      final scene = Scene(sky: 0xFF000000)..root.add(v.root);
      final r = flushCheck(d.name, scene, subject: v.root);
      r.coplanar = coplanarLayers(v.root).values.fold(0.0, (a, b) => a + b);
      if (r.per10k > _limit || r.coplanar * 1e4 > 0) {
        bad.add('$r ${coplanarLayers(v.root)}');
      }
      v.dispose();
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 30)));
}

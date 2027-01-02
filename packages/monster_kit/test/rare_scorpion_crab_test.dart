// The scorpions' and crabs' rare colours: every one builds, is the same
// shape as its ordinary monster, paints another page, and each finish
// works on every ready-made design of the kind.
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/rare/scorpion_crab.dart';
import 'package:monster_kit/src/scorpion_crab/finish.dart';

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

void main() {
  const monsters = [
    'Water Crab',
    'Giant Armoured Crab',
    'Fiddler Crab',
    'King Crab',
    'Hermit Crab',
    'Ghost Crab',
    'Geode Crab',
    'Desert Scorpion',
    'Emperor Scorpion',
    'Stone Scorpion',
    'Storm Scorpion',
    'Blue Crystal Stinger',
  ];

  test('each of the demo monsters has a rare colour', () {
    for (final n in monsters) {
      expect(scorpionCrabRares[n], isNotEmpty, reason: n);
      expect(rareLooks[n], same(scorpionCrabRares[n]), reason: n);
      final ids = [for (final l in scorpionCrabRares[n]!) l.id];
      expect(ids.toSet().length, ids.length, reason: '$n: two looks, one id');
    }
  });

  test('every look builds, keeps the shape and paints another page', () {
    for (final e in scorpionCrabRares.entries) {
      final d = monsterPreset(e.key);
      expect(d, isNotNull, reason: e.key);
      expect(d!.type, 'scorpionCrab');
      final plain = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      for (final l in e.value) {
        final why = '${e.key} / ${l.id}';
        final r = l.applyTo(d);
        expect(MonsterKit.validate(r), isEmpty, reason: why);
        expect(r.name, d.name, reason: why);
        final m = buildMonsterModel(r, FacetLook.ps1);
        expect(monsterRareFits(plain, m), isTrue, reason: why);
        expect(_same(plain.page, m.page), isFalse, reason: why);
        // It is in the file a game reads.
        expect(exportMonsterGlb(m), isNotEmpty, reason: why);
      }
    }
  }, timeout: Timeout.none);

  test('an ordinary design does not carry the finish', () {
    final t = MonsterKit.of('scorpionCrab')!;
    expect(t.slot('finish')!.extra, isTrue);
    for (final p in t.presets) {
      expect(MonsterKit.repair(p).parts.containsKey('finish'), isFalse);
    }
  });

  test('every finish paints any design of the kind, shape kept', () {
    final t = MonsterKit.of('scorpionCrab')!;
    final ids = [for (final o in t.slot('finish')!.options) o.id];
    expect(ids, scorpionCrabFinishes);
    final presets = t.presets;
    for (final (i, f) in ids.skip(1).indexed) {
      // (Each finish on a few of them, all of them between the finishes.)
      for (var k = i % 4; k < presets.length; k += 4) {
        final d = MonsterKit.repair(presets[k]);
        final why = '${d.name} / $f';
        final plain = buildMonsterModel(d, FacetLook.ps1);
        final r = MonsterKit.repair(
          d.copyWith(parts: {...d.parts, 'finish': f}),
        );
        expect(r.parts['finish'], f, reason: why);
        final m = buildMonsterModel(r, FacetLook.ps1);
        expect(monsterRareFits(plain, m), isTrue, reason: why);
        expect(_same(plain.page, m.page), isFalse, reason: why);
      }
    }
  }, timeout: Timeout.none);
}

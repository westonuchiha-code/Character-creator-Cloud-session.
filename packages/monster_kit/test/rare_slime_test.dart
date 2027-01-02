// The slimes' rare colours: every look of every ready-made one builds, is
// the same shape as the ordinary one (only its pictures differ) and looks
// different; the paint-only 'material' slot stays out of designs that do not
// use it and works on any slime.
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/rare/slime.dart';

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

void main() {
  const mine = ['Meat Cube', 'Mouth Cube', 'Brain Cube', 'Toxic Puddle', 'Ice Cube'];

  test('every slime of the demo has a rare colour', () {
    for (final name in mine) {
      expect(slimeRares[name], isNotEmpty, reason: name);
      expect(rareLooks[name], slimeRares[name], reason: name);
      final ids = {for (final l in slimeRares[name]!) l.id};
      expect(ids.length, slimeRares[name]!.length, reason: name);
    }
    for (final name in slimeRares.keys) {
      expect(monsterPreset(name)?.type, 'slime', reason: name);
    }
  });

  for (final name in slimeRares.keys) {
    test('$name: each look builds, fits and differs', () {
      final d = monsterPreset(name)!;
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.clean);
      final pages = [m.page];
      for (final look in slimeRares[name]!) {
        final r = look.applyTo(d);
        expect(MonsterKit.validate(r), isEmpty, reason: look.id);
        expect(r.name, d.name);
        for (final e in look.parts.entries) {
          expect(r.parts[e.key], e.value, reason: look.id);
        }
        final rm = buildMonsterModel(r, FacetLook.clean);
        expect(monsterRareFits(m, rm), isTrue, reason: look.id);
        // (Unlike the ordinary one, and unlike each other.)
        for (final p in pages) {
          expect(_same(p, rm.page), isFalse, reason: look.id);
        }
        pages.add(rm.page);
        expect(exportMonsterGlb(rm), isNotEmpty, reason: look.id);
      }
    }, timeout: Timeout.none);
  }

  test('the material stays out of designs that do not use it', () {
    final t = MonsterKit.of('slime')!;
    expect(t.slot('material')!.extra, isTrue);
    for (final p in t.presets) {
      expect(MonsterKit.repair(p).parts.containsKey('material'), isFalse);
      for (var seed = 0; seed < 4; seed++) {
        expect(
          MonsterKit.shuffle(p, null, seed).parts.containsKey('material'),
          isFalse,
        );
      }
    }
  });

  test('every material paints any slime, the shape kept', () {
    final t = MonsterKit.of('slime')!;
    for (final name in const ['Green Blob', 'Bone Cube', 'Moss Mound', 'Tentacle Ooze', 'Stone Cube']) {
      final d = monsterPreset(name)!;
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      for (final o in t.slot('material')!.options.skip(1)) {
        final r = MonsterKit.repair(t.slot('material')!.setIn(d, o.id));
        expect(r.parts['material'], o.id);
        expect(MonsterKit.validate(r), isEmpty);
        final rm = buildMonsterModel(r, FacetLook.ps1);
        expect(monsterRareFits(m, rm), isTrue, reason: '$name ${o.id}');
        expect(_same(m.page, rm.page), isFalse, reason: '$name ${o.id}');
      }
    }
  }, timeout: Timeout.none);
}

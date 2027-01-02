// Every rare colour of the ready-made cats builds, keeps the monster's
// shape, and is painted differently from the ordinary one; every finish
// builds on every ready-made cat without changing its shape.
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/rare/cat.dart';

bool _differs(MonsterModel a, MonsterModel b) {
  for (var i = 0; i < a.page.length; i++) {
    if (a.page[i] != b.page[i]) return true;
  }
  return false;
}

void main() {
  test('the cats\' rare colours', () {
    expect(catRares, isNotEmpty);
    for (final e in catRares.entries) {
      final d = MonsterKit.repair(monsterPreset(e.key)!);
      expect(d.type, 'cat');
      expect(rareLooks[e.key], e.value);
      final plain = buildMonsterModel(d, FacetLook.ps1);
      expect(e.value.map((l) => l.id).toSet().length, e.value.length);
      for (final l in e.value) {
        final r = l.applyTo(d);
        expect(r.name, d.name);
        for (final p in l.parts.entries) {
          expect(r.parts[p.key], p.value, reason: '${e.key} ${l.id}');
        }
        final m = buildMonsterModel(r, FacetLook.ps1);
        expect(monsterRareFits(plain, m), isTrue, reason: '${e.key} ${l.id}');
        expect(_differs(plain, m), isTrue, reason: '${e.key} ${l.id}');
        expect(exportMonsterGlb(m), isNotEmpty);
      }
    }
  }, timeout: Timeout.none);

  test('every finish on a cat keeps its shape', () {
    final t = MonsterKit.of('cat')!;
    final slot = t.slot('finish')!;
    expect(slot.extra, isTrue);
    final ds = [
      t.presets.first,
      t.presets[t.presets.length ~/ 2],
      t.presets.last,
    ];
    for (final p in ds) {
      final d = MonsterKit.repair(p);
      expect(d.parts.containsKey('finish'), isFalse);
      final plain = buildMonsterModel(d, FacetLook.ps1);
      for (final o in slot.options.skip(1)) {
        final r = MonsterKit.repair(
          d.copyWith(parts: {...d.parts, 'finish': o.id}),
        );
        expect(r.parts['finish'], o.id);
        final m = buildMonsterModel(r, FacetLook.ps1);
        expect(monsterRareFits(plain, m), isTrue, reason: '${d.name} ${o.id}');
        expect(_differs(plain, m), isTrue, reason: '${d.name} ${o.id}');
      }
    }
  }, timeout: Timeout.none);
}

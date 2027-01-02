// The mushroom monsters' rare colours: each builds, keeps its monster's shape
// and paints a different page; the finishes work on every ready-made mushroom.
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/rare/mushroom.dart';

bool _samePage(MonsterModel a, MonsterModel b) {
  if (a.page.length != b.page.length) return false;
  for (var i = 0; i < a.page.length; i++) {
    if (a.page[i] != b.page[i]) return false;
  }
  return true;
}

void main() {
  final type = MonsterKit.of('mushroom')!;
  test('every rare look builds, fits and is painted differently', () {
    expect(mushroomRares, isNotEmpty);
    for (final e in mushroomRares.entries) {
      final base = monsterPreset(e.key);
      expect(base, isNotNull, reason: e.key);
      expect(base!.type, 'mushroom');
      expect(rareLooksOf(base), e.value);
      final ids = <String>{};
      for (final look in [FacetLook.clean, FacetLook.ps1]) {
        final m0 = buildMonsterModel(MonsterKit.repair(base), look);
        final pages = [m0];
        for (final r in e.value) {
          ids.add(r.id);
          final d = r.applyTo(base);
          for (final p in r.parts.entries) {
            expect(d.parts[p.key], p.value, reason: '${e.key} ${r.id}');
          }
          final m = buildMonsterModel(d, look);
          expect(monsterRareFits(m0, m), isTrue, reason: '${e.key} ${r.id}');
          for (final o in pages) {
            expect(_samePage(o, m), isFalse, reason: '${e.key} ${r.id}');
          }
          pages.add(m);
          expect(exportMonsterGlb(m), isNotEmpty);
        }
      }
      expect(ids.length, e.value.length, reason: '${e.key}: ids differ');
    }
  });

  test('a finish is only paint on every ready-made mushroom', () {
    final slot = type.slot('finish')!;
    expect(slot.extra, isTrue);
    for (final base in type.presets) {
      final d0 = MonsterKit.repair(base);
      expect(d0.parts.containsKey('finish'), isFalse, reason: base.name);
      final m0 = buildMonsterModel(d0, FacetLook.ps1);
      for (final o in slot.options.skip(1)) {
        final d = MonsterKit.repair(
          d0.copyWith(parts: {...d0.parts, 'finish': o.id}),
        );
        expect(d.parts['finish'], o.id);
        final m = buildMonsterModel(d, FacetLook.ps1);
        expect(monsterRareFits(m0, m), isTrue, reason: '${base.name} ${o.id}');
        expect(_samePage(m0, m), isFalse, reason: '${base.name} ${o.id}');
      }
    }
  });
}

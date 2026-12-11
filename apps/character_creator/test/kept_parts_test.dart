// What one choice takes away from another comes back: parts a body
// cannot wear, and a jacket zipped only because of the top.
import 'package:character_creator/src/catalog.dart';
import 'package:character_creator/src/catalog_wear.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a part another body cannot wear comes back on a body that can', () {
    final bodies = [for (final b in FacetParts.inSlot(PartSlot.body)) b.id];
    var tried = 0;
    for (final slot in [
      PartSlot.hair,
      PartSlot.top,
      PartSlot.bottom,
      PartSlot.shoes,
      PartSlot.socks,
    ]) {
      for (final p in FacetParts.inSlot(slot)) {
        final home = bodies.where(p.fitsBody).firstOrNull;
        final away = bodies.where((b) => !p.fitsBody(b)).firstOrNull;
        if (home == null || away == null) continue;
        final d = repair(
          CharacterDesign.fromJson({
            ...junoDesign.toJson(),
            'body': home,
            slot.name: p.id,
          }),
        );
        if (d.toJson()[slot.name] != p.id) continue;
        tried++;
        final there = withBody(d, away);
        expect(there.toJson()[slot.name], isNot(p.id), reason: p.id);
        final back = withBody(there, home);
        expect(back.toJson()[slot.name], p.id, reason: '${p.id} $away');
        expect(
          back.kept.keys.where((k) => k.startsWith('body.')),
          isEmpty,
          reason: p.id,
        );
        // (Something else picked meanwhile stays.)
        final other = FacetParts.inSlot(slot)
            .where((x) => x.id != p.id && x.fitsBody(away))
            .skip(1)
            .firstOrNull;
        if (other != null && slot != PartSlot.top) {
          final picked = CharacterDesign.fromJson({
            ...there.toJson(),
            slot.name: other.id,
          });
          expect(
            withBody(picked, home).toJson()[slot.name],
            other.id,
            reason: p.id,
          );
        }
      }
    }
    // ignore: avoid_print
    print('$tried parts tried on bodies that cannot wear them');
  });

  test('a jacket zipped for the top opens again where it can', () {
    final tops = [
      for (final p in FacetParts.inSlot(PartSlot.top))
        if (p is TopPart && !p.isOuter && p.fit == null && !p.isClear) p.id,
    ];
    final jackets = [
      for (final p in FacetParts.inSlot(PartSlot.top))
        if (p is TopPart && p.isOuter) p,
    ];
    final clear = jackets.where((j) => j.isClear).firstOrNull;
    final plain = jackets.where((j) => !j.isClear).firstOrNull;
    if (tops.isEmpty || clear == null || plain == null) {
      markTestSkipped('no top that cannot show under an open jacket');
      return;
    }
    final d = junoDesign.copyWith(top: tops.first, outerOpen: true);
    final open = withJacket(d, clear.id);
    expect(open.outerOpen, isTrue);
    final zipped = withJacket(open, plain.id);
    expect(zipped.outerOpen, isFalse);
    expect(withJacket(zipped, clear.id).outerOpen, isTrue);
    // (Zipped by hand: it stays zipped.)
    final shut = zipped.copyWith(
      outerOpen: false,
      kept: {...zipped.kept}..remove('outerOpen'),
    );
    expect(withJacket(shut, clear.id).outerOpen, isFalse);
  });
}

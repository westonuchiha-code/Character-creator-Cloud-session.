// The attack looks: plain data a game can play, every look different from
// every other, every effect one the library (or a game pack) has.
import 'dart:convert';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  // Every look there is: the looks themselves and their alternates.
  final all = [
    for (final l in attackLooks) ...[l, ...l.alternates],
  ];

  test('every look has a name of its own and looks like no other', () {
    final names = <String>{}, shown = <String, String>{};
    for (final l in all) {
      expect(names.add(l.name), isTrue, reason: l.name);
      expect(l.about, isNotEmpty, reason: l.name);
      final s = jsonEncode(l.shown);
      expect(shown[s], isNull, reason: '${l.name} is like ${shown[s]}');
      shown[s] = l.name;
      // (Not the same things in another colour or at other times, either.)
      final made = [
        for (final s in l.steps) '${s.effect} ${s.from.id} ${s.to?.id}',
      ].join(',');
      expect(shown[made], isNull, reason: '${l.name} is like ${shown[made]}');
      shown[made] = l.name;
    }
  });

  test('every effect is there to be exported, and used as it is made', () {
    for (final l in all) {
      for (final s in l.steps) {
        final fx = attackEffect(s.effect);
        expect(fx.name, s.effect);
        final r = '${l.name}: ${s.effect}';
        // What is laid on the ground was drawn from above, and only that.
        expect(s.flat, fx.flat, reason: r);
        // What is aimed points right as drawn.
        if (fx.aimDegrees != null) expect(fx.aimDegrees, 0, reason: r);
        expect(s.at, inInclusiveRange(0, l.seconds), reason: r);
        expect(s.at + s.seconds, lessThan(l.seconds + 2.5), reason: r);
        expect(s.size, greaterThan(0), reason: r);
        if (s.travel > 0) expect(s.to, isNotNull, reason: r);
        if (fx.loop) {
          expect(s.lasts ?? s.travel, greaterThan(0), reason: r);
        }
        expect(s.shake, inInclusiveRange(0, 1), reason: r);
      }
    }
  });

  test('weak ones are quick, the strongest take about two and a half '
      'seconds; the hit is inside the look', () {
    for (final l in all) {
      expect(l.seconds, inInclusiveRange(0.8, 2.6), reason: l.name);
      expect(l.clips, isNotEmpty, reason: l.name);
      expect(l.hitAt, inInclusiveRange(l.actAt, l.seconds), reason: l.name);
      if (l.move case final m?) {
        expect(m.go <= m.arrive && m.arrive <= m.leave, isTrue, reason: l.name);
        expect(m.leave <= m.back && m.back <= l.seconds, isTrue);
      }
      if (l.hitGap > 0) {
        expect(l.steps.any((s) => s.eachHit), isTrue, reason: l.name);
      }
      if (l.gone case (final from, final to)?) {
        expect(from < to && to <= l.seconds, isTrue, reason: l.name);
      }
    }
  });

  test('the file says it all, and lists the effects it needs', () {
    final j = jsonDecode(
      jsonEncode(attackLooksJson(attackLooks)),
    ) as Map<String, Object?>;
    expect(j['format'], 'attack-looks/1');
    final looks = j['looks']! as Map<String, Object?>;
    expect(looks.keys, attackLooks.map((l) => l.name));
    final used = <String>{};
    for (final l in [
      for (final l in looks.values.cast<Map<String, Object?>>()) ...[
        l,
        ...((l['alternates'] as List?) ?? const [])
            .cast<Map<String, Object?>>(),
      ],
    ]) {
      expect(l.keys, containsAll(['seconds', 'clips', 'actAt', 'strikeAt']));
      for (final s in (l['steps']! as List).cast<Map<String, Object?>>()) {
        used.add(s['effect']! as String);
        expect(s.keys, containsAll(['at', 'from', 'size', 'sizeOf', 'tint']));
        expect(s['tint'], matches(r'^#[0-9A-F]{8}$'));
      }
    }
    expect(j['effects'], used.toList()..sort());
    expect(attackLookEffects(attackLooks), j['effects']);
  });

  test('the twenty strongest and most used have two other ways of being '
      'shown, each a whole look of its own', () {
    final with2 = attackLooks.where((l) => l.alternates.isNotEmpty).toList();
    expect(with2, hasLength(20));
    for (final l in with2) {
      expect(l.alternates, hasLength(2), reason: l.name);
      for (final a in l.alternates) {
        expect(a.alternates, isEmpty);
        expect(a.hitGap, l.hitGap, reason: a.name);
        expect(a.staysGone, l.staysGone, reason: a.name);
      }
    }
  });

  test('the new effects are in the library, in a group of their own', () {
    for (final fx in attackEffects) {
      expect(moreGroupOf(fx.name), 'Attacks');
      expect(vfxLibrary, contains(fx));
    }
    // (All of them are used.)
    expect(
      attackEffects
          .map((e) => e.name)
          .toSet()
          .difference(attackLookEffects(attackLooks).toSet()),
      isEmpty,
    );
  });
}

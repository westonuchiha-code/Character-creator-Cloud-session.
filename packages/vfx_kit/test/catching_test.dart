import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('every element has a look, every look a way in and a way out that '
      'fit their seconds, with effects of the family', () {
    final names = {for (final l in catchLooks) l.name};
    expect(names.length, catchLooks.length);
    expect(catchElements.values.toSet().difference(names), isEmpty);
    for (final l in catchLooks) {
      for (final e in l.elements) {
        expect(catchElements[e], l.name);
      }
      for (final p in [l.into, l.outPass]) {
        expect(p.seconds, inInclusiveRange(0.8, 2.0), reason: l.name);
        for (final t in p.tracks.values) {
          for (final (at, _) in t) {
            expect(at, inInclusiveRange(0, p.seconds), reason: l.name);
          }
        }
        for (final e in p.effects) {
          expect(catchEffects.map((f) => f.name), contains(e.effect));
          expect(
            e.at,
            greaterThanOrEqualTo(0),
            reason: '${l.name} ${e.effect}',
          );
          expect(
            e.end,
            lessThanOrEqualTo(p.seconds + 1e-6),
            reason: '${l.name} ${e.effect}',
          );
          // (One that plays on past its length goes round.)
          if (!e.fx.loop) {
            expect(e.end - e.at, lessThanOrEqualTo(e.fx.duration + 1e-3));
          }
        }
      }
      // In: all of it there at the start, none at the end; out: the
      // other way, and as it was (no colour, its own size, in its place).
      double at(CatchPass p, String k, double t) {
        final keys = p.tracks[k]!;
        return t <= 0 ? keys.first.$2 : keys.last.$2;
      }

      expect(at(l.into, 'shown', 0), 1, reason: l.name);
      expect(at(l.into, 'shown', 9), 0, reason: l.name);
      final out = l.outPass;
      expect(at(out, 'shown', 0), 0, reason: l.name);
      for (final (k, v) in [
        ('shown', 1.0),
        ('lit', 0.0),
        ('size', 1.0),
        ('wide', 1.0),
        ('tall', 1.0),
        ('shake', 0.0),
        ('rise', 0.0),
        ('drop', 0.0),
        ('travel', 0.0),
      ]) {
        expect(at(out, k, 9), v, reason: '${l.name} $k');
      }
      expect(at(out, 'spin', 9) % 1, 0, reason: l.name);
    }
  });

  test('the file says it all: both ways of every look, written out', () {
    final j = jsonDecode(jsonEncode(catchLooksJson())) as Map<String, Object?>;
    expect(j['bodyMetres'], catchBodyMetres);
    final looks = (j['looks']! as List).cast<Map<String, Object?>>();
    expect(looks, hasLength(catchLooks.length));
    for (final l in looks) {
      Reveal.fromJson((l['reveal']! as Map).cast());
      for (final way in ['in', 'out']) {
        final p = l[way]! as Map;
        expect((p['tracks'] as Map).keys, contains('shown'));
        for (final e in (p['effects'] as List).cast<Map>()) {
          expect(j['effects'], contains(e['effect']));
          expect(e['until'], greaterThan(e['at'] as num));
        }
      }
    }
    // Played backwards: the same moments, the other way round.
    final light = catchLooks.firstWhere((l) => l.name == 'light');
    final back = light.into.mirrored;
    expect(back.shown.first.$2, 0.0);
    expect(
      back.shown.first.$1,
      closeTo(light.into.seconds - light.into.shown.last.$1, 1e-9),
    );
    expect(back.effects.last.backward, isTrue);
    expect(
      back.effects.last.at,
      closeTo(light.into.seconds - light.into.effects.first.end, 1e-3),
    );
    // The way out has all of that and its own entrance besides.
    // Every way out is an entrance of its own: nothing in it played
    // backwards, and not the way in mirrored.
    for (final l in catchLooks) {
      expect(l.out, isNotNull, reason: l.name);
      expect(l.whatOut, isNotEmpty, reason: l.name);
      expect(l.out!.effects.where((e) => e.backward), isEmpty, reason: l.name);
      expect(
        jsonEncode(l.out!.toJson()),
        isNot(jsonEncode(l.into.mirrored.toJson())),
        reason: l.name,
      );
      expect(l.out!.seconds, inInclusiveRange(0.8, 2.0), reason: l.name);
    }
  });

  test('the effects: on their sheets', () {
    final out = Platform.environment['OUT'];
    if (out == null) return;
    for (final fx in catchEffects) {
      File('$out/${fx.name}.png').writeAsBytesSync(encodePng(exportSheet(fx)));
    }
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

double _first(FormTrack k) => k.first.$2;
double _last(FormTrack k) => k.last.$2;

void main() {
  test('every element has a scene; every scene has a build-up, a change '
      'and a proud ending that fit its seconds, with effects of the '
      'family', () {
    final names = {for (final s in formChanges) s.name};
    expect(names.length, formChanges.length);
    expect(formChanges.length, greaterThanOrEqualTo(6));
    expect(formChangeElements.values.toSet().difference(names), isEmpty);
    for (final s in formChanges) {
      final r = s.name;
      expect(s.seconds, inInclusiveRange(5, 8), reason: r);
      expect(s.holdUntil, greaterThan(2), reason: r);
      expect(s.changedAt, greaterThan(s.holdUntil), reason: r);
      expect(s.proudAt, greaterThan(s.changedAt), reason: r);
      // (It stands proud for a good second.)
      expect(s.seconds - s.proudAt, greaterThanOrEqualTo(1.4), reason: r);
      expect(s.elements, isNotEmpty, reason: r);
      expect(s.kinds, isNotEmpty, reason: r);
      for (final e in s.elements) {
        expect(formChangeElements, contains(e));
      }
      for (final t in [
        ...s.old.tracks.values,
        ...s.next.tracks.values,
        ...s.camera.tracks.values,
      ]) {
        var was = 0.0;
        for (final (at, _) in t) {
          expect(at, inInclusiveRange(was, s.seconds), reason: r);
          was = at;
        }
      }
      for (final c in [
        ...s.backdrop.colours.values,
        s.add,
        s.multiply,
        s.old.colour,
        s.next.colour,
      ]) {
        var was = 0.0;
        for (final (at, _) in c) {
          expect(at, inInclusiveRange(was, s.seconds), reason: r);
          was = at;
        }
      }
      // The old one: whole and as it is at the start, gone by the change
      // (or lying cast off, and gone by the end).
      for (final MapEntry(:key, :value) in s.old.tracks.entries) {
        final rest =
            key == 'shown' ||
            const ['size', 'wide', 'tall', 'deep'].contains(key);
        expect(_first(value), rest ? 1 : 0, reason: '$r old $key');
      }
      expect(_last(s.old.shown), 0, reason: r);
      // The new one: not there at the start, and at the end exactly as
      // it is made.
      expect(_first(s.next.shown), 0, reason: r);
      for (final MapEntry(:key, :value) in s.next.tracks.entries) {
        final rest =
            key == 'shown' ||
            const ['size', 'wide', 'tall', 'deep'].contains(key);
        if (key == 'spin') {
          expect(_last(value) % 1, 0, reason: r);
        } else {
          expect(_last(value), rest ? 1 : 0, reason: '$r new $key');
        }
        // (And it is by the time it stands proud, but for its colour.)
        if (key != 'lit' && key != 'shown') {
          expect(value.last.$1, lessThanOrEqualTo(s.proudAt + 0.61));
        }
      }
      expect(s.add.last.$2, 0xFF000000, reason: r);
      expect(s.multiply.last.$2, 0xFFFFFFFF, reason: r);
      for (final e in s.effects) {
        final why = '$r ${e.effect}';
        expect(formChangeEffects.map((f) => f.name), contains(e.effect));
        expect(e.at, greaterThanOrEqualTo(0), reason: why);
        expect(e.end, greaterThan(e.at), reason: why);
        expect(e.end, lessThanOrEqualTo(s.seconds + 1e-6), reason: why);
        if (!e.fx.loop) {
          expect(e.end - e.at, lessThanOrEqualTo(e.fx.duration + 1e-3));
        }
      }
    }
  });

  test('no two scenes are alike: each has tracks and effects of its own', () {
    String shape(FormChange s) => jsonEncode([
      s.old.toJson(),
      s.next.toJson(),
      [for (final e in s.effects) e.effect],
    ]);
    expect({for (final s in formChanges) shape(s)}.length, formChanges.length);
    // Each has an effect no other has, or a body track no other uses.
    for (final s in formChanges) {
      final own = {for (final e in s.effects) e.effect};
      final others = {
        for (final o in formChanges)
          if (o != s)
            for (final e in o.effects) e.effect,
      };
      final moves = {
        for (final e in s.old.tracks.entries)
          if (e.value.length > 1) e.key,
      };
      expect(
        own.difference(others).isNotEmpty || moves.length >= 3,
        isTrue,
        reason: s.name,
      );
    }
  });

  test('the file says it all: every scene written out, with its effects', () {
    final j = jsonDecode(jsonEncode(formChangesJson())) as Map<String, Object?>;
    expect(j['format'], 'form-changes/1');
    expect(j['bodyMetres'], formBodyMetres);
    expect(j['elements'], formChangeElements);
    final scenes = (j['scenes']! as List).cast<Map<String, Object?>>();
    expect(scenes, hasLength(formChanges.length));
    for (final s in scenes) {
      for (final k in const [
        'name', 'what', 'suits', 'seconds', 'holdUntil', 'changedAt', //
        'proudAt', 'backdrop', 'camera', 'old', 'new', 'effects', 'screen',
      ]) {
        expect(s, contains(k));
      }
      for (final b in ['old', 'new']) {
        final body = s[b]! as Map;
        expect(
          (body['tracks'] as Map).keys,
          containsAll(const [
            'shown', 'lit', 'size', 'wide', 'tall', 'deep', 'spin', //
            'shake', 'rise', 'slide',
          ]),
        );
        expect((body['reveal'] as Map).keys, containsAll(['from', 'noise']));
        expect(body['colour'], isNotEmpty);
      }
      expect(
        ((s['camera']! as Map)['tracks'] as Map).keys,
        containsAll(const ['turn', 'tilt', 'far', 'look', 'fit', 'shake']),
      );
      expect(
        ((s['backdrop']! as Map)['colours'] as Map).keys,
        containsAll(const ['sky', 'horizon', 'floor', 'ambient', 'light']),
      );
      expect((s['screen']! as Map).keys, containsAll(['add', 'multiply']));
      for (final e in (s['effects']! as List).cast<Map>()) {
        expect(j['effects'], contains(e['effect']));
        expect(e['until'], greaterThan(e['at'] as num));
        expect(e.keys, containsAll(['of', 'tint', 'scale', 'up', 'near']));
      }
    }
    // Every effect named is one of the family, with a sheet of its own.
    for (final name in (j['effects']! as List).cast<String>()) {
      final fx = formChangeEffects.firstWhere((f) => f.name == name);
      expect(sidecar(fx)['image'], '$name.png');
    }
  });

  test('the effects: on their sheets, and the file', () {
    final out = Platform.environment['OUT'];
    if (out == null) return;
    final only = Platform.environment['FX'];
    File('$out/$formChangesFile')
        .writeAsStringSync(jsonEncode(formChangesJson()));
    for (final fx in formChangeEffects) {
      if (only != null && !only.split(',').contains(fx.name)) continue;
      File('$out/${fx.name}.png').writeAsBytesSync(encodePng(exportSheet(fx)));
      File('$out/${fx.name}.vfx.json')
          .writeAsStringSync(jsonEncode(sidecar(fx)));
    }
  });
}

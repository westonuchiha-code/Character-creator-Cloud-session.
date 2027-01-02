import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('every kind has moments to choose from, each within its seconds, '
      'with effects of the family', () {
    final names = {for (final m in moments) m.name};
    expect(names.length, moments.length);
    final fx = {for (final e in momentEffects) e.name};
    expect(fx.length, momentEffects.length);
    for (final k in MomentKind.values) {
      final of = moments.where((m) => m.kind == k);
      expect(of.length, greaterThanOrEqualTo(3), reason: k.name);
    }
    for (final k in [
      MomentKind.lastHit,
      MomentKind.levelUp,
      MomentKind.falling,
    ]) {
      expect(moments.where((m) => m.kind == k).length, greaterThan(4));
    }
    for (final m in moments) {
      expect(m.seconds, inInclusiveRange(0.6, 2.5), reason: m.name);
      expect(m.what, isNotEmpty);
      expect(m.suits, isNotEmpty, reason: m.name);
      for (final t in [...m.body.values, ...m.camera.values]) {
        var last = -1.0;
        for (final (at, _) in t) {
          expect(at, inInclusiveRange(0, m.seconds), reason: m.name);
          expect(at, greaterThanOrEqualTo(last), reason: m.name);
          last = at;
        }
      }
      for (final e in m.effects) {
        expect(fx, contains(e.effect), reason: m.name);
        expect(e.effect, isNot(startsWith('moment_screen_')));
        expect(e.at, greaterThanOrEqualTo(0));
        expect(e.at, lessThan(m.seconds), reason: m.name);
        expect(e.end, lessThanOrEqualTo(m.length + 1e-6));
        expect(m.length - m.seconds, lessThan(1), reason: m.name);
        if (!e.fx.loop) {
          expect(e.end - e.at, lessThanOrEqualTo(e.fx.duration + 1e-3));
        }
      }
      for (final s in m.screen) {
        expect(s.at, lessThan(s.until), reason: m.name);
        expect(s.until, lessThanOrEqualTo(m.seconds + 1e-6), reason: m.name);
        if (s.fx case final f?) {
          expect(f.name, startsWith('moment_screen_'));
          if (!f.loop) {
            expect(
              s.until - s.at,
              lessThanOrEqualTo(f.duration + 1e-3),
              reason: '${m.name} ${f.name}',
            );
          }
        }
      }
      // What does not stay ends as it began: whole, its own size, upright,
      // in its place; and the camera is let go.
      double end(String k) => (m.body[k] ?? m.camera[k])!.last.$2;
      if (!m.stays) {
        for (final (k, v) in [
          ('shown', 1.0),
          ('lit', 0.0),
          ('size', 1.0),
          ('wide', 1.0),
          ('tall', 1.0),
          ('shake', 0.0),
          ('rise', 0.0),
          ('tip', 0.0),
          ('nod', 0.0),
        ]) {
          expect(end(k), v, reason: '${m.name} $k');
        }
        expect(end('spin') % 1, 0, reason: m.name);
      } else {
        expect(m.kind, MomentKind.falling);
      }
      expect(end('pace'), 1, reason: m.name);
      expect(end('quake'), 0, reason: m.name);
      expect(end('zoom'), 1, reason: m.name);
      // A thing or a badge shows the game's picture of it; those two need
      // no body.
      final things =
          m.kind == MomentKind.thingReceived || m.kind == MomentKind.badge;
      expect(m.showsThing, things, reason: m.name);
      if (things) expect(m.effects, isEmpty);
      if (m.kind == MomentKind.allHealed) {
        expect(m.screen, isNotEmpty, reason: m.name);
      }
    }
    // A falling for a body that has a falling move, and one for a body
    // that has none.
    final falls = moments.where((m) => m.kind == MomentKind.falling);
    expect(falls.where((m) => m.ownFall).length, greaterThanOrEqualTo(2));
    expect(falls.where((m) => !m.ownFall).length, greaterThanOrEqualTo(3));
  });

  test('the file says it all: every moment written out, every effect it '
      'names in the family', () {
    final j = jsonDecode(jsonEncode(momentsJson())) as Map<String, Object?>;
    expect(j['format'], 'moments/1');
    expect(j['bodyMetres'], momentBodyMetres);
    expect(j['kinds'], [for (final k in MomentKind.values) k.name]);
    final fx = {for (final e in momentEffects) e.name};
    expect(fx, containsAll((j['effects']! as List).cast<String>()));
    final all = (j['moments']! as List).cast<Map<String, Object?>>();
    expect(all, hasLength(moments.length));
    for (final m in all) {
      expect(j['kinds'], contains(m['kind']));
      for (final k in [
        'name',
        'what',
        'seconds',
        'suits',
        'stays',
        'ownFall',
      ]) {
        expect(m[k], isNotNull, reason: '${m['name']} $k');
      }
      Reveal.fromJson((m['reveal']! as Map).cast());
      expect((m['body']! as Map).keys, [
        'shown',
        'lit',
        'size',
        'wide',
        'tall',
        'spin',
        'shake',
        'rise',
        'tip',
        'nod',
      ]);
      expect((m['camera']! as Map).keys, ['pace', 'quake', 'zoom']);
      for (final e in (m['effects']! as List).cast<Map>()) {
        expect(j['effects'], contains(e['effect']));
        expect(e['until'], greaterThan(e['at'] as num));
        for (final k in ['tint', 'scale', 'up', 'ground', 'follow', 'loop']) {
          expect(e[k], isNotNull);
        }
      }
      for (final s in (m['screen']! as List).cast<Map>()) {
        expect(['wash', 'book', 'bars', 'edges', 'thing'], contains(s['kind']));
        expect(s['alpha'], isNotEmpty);
        if (s['kind'] == 'book') expect(j['effects'], contains(s['effect']));
        if (s['kind'] == 'thing') {
          expect(s.keys, containsAll(['size', 'turn', 'flip', 'lift', 'dark']));
        }
      }
    }
    // Every effect of the family has its sidecar's own words.
    for (final f in momentEffects) {
      final s = sidecar(f);
      expect(s['frameCount'], f.frames, reason: f.name);
      expect(s['billboardMetres'], f.billboardMetres);
    }
  });

  test('the effects: on their sheets, none wider than a sheet may be', () {
    for (final fx in momentEffects) {
      final size = exportFrameSize(fx);
      expect(
        sheetColumns(fx.frames, size) * size,
        lessThanOrEqualTo(maxSheetWidth),
      );
    }
    final out = Platform.environment['OUT'];
    if (out == null) return;
    for (final fx in momentEffects) {
      File('$out/${fx.name}.png').writeAsBytesSync(encodePng(exportSheet(fx)));
      File('$out/${fx.name}.vfx.json')
          .writeAsStringSync(jsonEncode(sidecar(fx)));
    }
    File('$out/$momentsFile').writeAsStringSync(jsonEncode(momentsJson()));
  });
}

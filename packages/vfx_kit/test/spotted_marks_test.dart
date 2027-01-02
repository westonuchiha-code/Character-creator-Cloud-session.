import 'dart:convert';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('at least six marks for being spotted, each its own picture, and '
      'one for every kind of person', () {
    final names = {for (final m in spottedMarks) m.name};
    expect(names.length, spottedMarks.length);
    final spotted = spottedMarks.where((m) => m.kind == 'spotted').toList();
    expect(spotted.length, greaterThanOrEqualTo(6));
    // (No two of them show the same flipbook over the head.)
    final heads = [
      for (final m in spottedMarks)
        m.parts.firstWhere((p) => !p.book.ground).effect,
    ];
    expect(heads.toSet().length, heads.length);
    for (final who in const [
      'warden', 'rival', 'gymLeader', 'sneaky', 'creepy', 'rare', //
    ]) {
      expect(spottedMarks.any((m) => m.who.contains(who)), true, reason: who);
    }
    for (final time in const ['day', 'night']) {
      expect(spotted.every((m) => m.time.contains(time)), true);
    }
    expect(spottedMarks.any((m) => m.kind == 'lost'), true);
    expect(spottedMarks.any((m) => m.kind == 'appears'), true);
  });

  test('a mark is short, its tracks and parts inside its seconds', () {
    for (final m in spottedMarks) {
      // (No longer than the wait there is for the plain one.)
      expect(
        m.seconds,
        inInclusiveRange(0.5, m.kind == 'spotted' ? 0.9 : 1.0),
        reason: m.name,
      );
      final tracks = [
        ...m.tracks.values,
        for (final p in m.parts) ...[p.size, p.tilt, p.rise, p.slide],
      ];
      for (final t in tracks) {
        expect(t, isNotEmpty);
        for (var i = 0; i < t.length; i++) {
          expect(t[i].$1, inInclusiveRange(0, m.seconds), reason: m.name);
          if (i > 0) expect(t[i].$1, greaterThanOrEqualTo(t[i - 1].$1));
        }
      }
      // Everything is as it was when it is over.
      expect(m.hop.last.$2, 0, reason: m.name);
      expect(m.zoom.last.$2, 1, reason: m.name);
      expect(m.jolt.last.$2, 0, reason: m.name);
      for (final (at, long) in m.freeze) {
        expect(at + long, lessThanOrEqualTo(m.seconds));
        expect(long, lessThanOrEqualTo(0.1));
      }
      for (final p in m.parts) {
        expect(spottedBooks.map((b) => b.name), contains(p.effect));
        expect(p.at, inInclusiveRange(0, m.seconds));
        expect(p.until ?? m.seconds, inInclusiveRange(p.at, m.seconds));
      }
      // The mark over the head is there from the start and reads at once.
      final head = m.parts.firstWhere((p) => !p.book.ground);
      expect(head.at, 0, reason: m.name);
    }
  });

  test(
    'every flipbook has something in every frame, is there at once, '
    'no two frames in a row the same at its start, none played backwards',
    () {
      for (final b in spottedBooks) {
        final frames = [for (var k = 0; k < b.frames; k++) b.frame(k)];
        int lit(List<int> px) => px.where((c) => c != 0).length;
        // (The last frames of one that wears away may be all but empty.)
        final wears = b.ground || b.name.contains('lost');
        for (final (k, f) in frames.indexed) {
          if (wears && k > b.frames - 4) continue;
          expect(lit(f), greaterThan(40), reason: '${b.name} $k');
        }
        if (!b.ground) {
          // By its second frame it is big enough to be seen from afar.
          expect(lit(frames[1]), greaterThan(250), reason: b.name);
        }
        for (var k = 1; k < 4; k++) {
          expect(frames[k], isNot(frames[k - 1]), reason: '${b.name} $k');
        }
        // Not a picture that runs forward and then back.
        expect(frames.last, isNot(frames.first), reason: b.name);
        for (final other in spottedBooks) {
          if (identical(other, b) || other.frames != b.frames) continue;
          expect([
            for (var k = 0; k < b.frames; k++) other.frame(b.frames - 1 - k),
          ], isNot(frames));
        }
      }
    },
  );

  test('the exported files hold everything', () {
    final files = spottedMarkFiles();
    final j = jsonDecode(
      utf8.decode(files[spottedMarksFile]!),
    ) as Map<String, Object?>;
    expect(j['format'], 'spotted-marks/1');
    expect((j['how']! as List).join(' '), contains('freeze'));
    final marks = (j['marks']! as List).cast<Map<String, Object?>>();
    expect(
      [for (final m in marks) m['name']],
      [for (final m in spottedMarks) m.name],
    );
    List<(double, double)> keys(Object? v) => [
      for (final k in (v! as List).cast<List>())
        ((k[0] as num).toDouble(), (k[1] as num).toDouble()),
    ];
    for (final (i, m) in marks.indexed) {
      final row = spottedMarks[i];
      expect(m['what'], row.what);
      expect(m['kind'], row.kind);
      expect(m['seconds'], row.seconds);
      expect(m['colour'], matches(RegExp(r'^#[0-9A-F]{8}$')));
      final suits = m['suits']! as Map;
      expect(suits['who'], row.who);
      expect(suits['time'], row.time);
      expect(suits['mood'], row.mood);
      final person = (m['person']! as Map)['tracks'] as Map;
      expect(keys(person['hop']), row.hop);
      expect(keys(person['lean']), row.lean);
      final picture = m['picture']! as Map;
      expect(keys(picture['freeze']), row.freeze);
      expect(keys((picture['tracks'] as Map)['zoom']), row.zoom);
      expect(keys((picture['tracks'] as Map)['jolt']), row.jolt);
      final parts = (m['parts']! as List).cast<Map<String, Object?>>();
      expect(parts.length, row.parts.length);
      for (final (k, p) in parts.indexed) {
        final part = row.parts[k];
        expect(p['effect'], part.effect);
        expect(p['where'], part.book.ground ? 'ground' : 'head');
        expect(p['at'], part.at);
        expect(p['until'], part.until ?? row.seconds);
        expect(p['above'], part.above);
        expect(p['tint'], matches(RegExp(r'^#[0-9A-F]{8}$')));
        final t = p['tracks']! as Map;
        expect(keys(t['size']), part.size);
        expect(keys(t['tilt']), part.tilt);
        expect(keys(t['rise']), part.rise);
        expect(keys(t['slide']), part.slide);
        // Its flipbook is in the folder, picture and sidecar.
        expect(files, contains('${part.effect}.png'));
        expect(files, contains('${part.effect}.vfx.json'));
      }
    }
    expect(j['effects'], spottedMarkEffects());
    for (final b in spottedBooks) {
      final side = jsonDecode(
        utf8.decode(files['${b.name}.vfx.json']!),
      ) as Map<String, Object?>;
      expect(side['format'], 'vfx-flipbook/1');
      expect(side['image'], '${b.name}.png');
      expect(side['frameCount'], b.frames);
      expect(
        (side['columns']! as int) * (side['rows']! as int),
        greaterThanOrEqualTo(b.frames),
      );
      expect(side['frameWidth'], spottedMarkSize);
      expect(side['billboardMetres'], b.metres);
      expect(side['light'], 'glow');
      expect(side['lies'], b.ground ? 'ground' : null);
      final sheet = b.sheet();
      expect(sheet.width, (side['columns']! as int) * spottedMarkSize);
      expect(sheet.height, (side['rows']! as int) * spottedMarkSize);
      // (A PNG.)
      expect(files['${b.name}.png']!.sublist(1, 4), 'PNG'.codeUnits);
      expect(files['${b.name}.png']!.length, lessThan(200 * 1024));
    }
    // Nothing is exported that no mark uses.
    expect({
      for (final b in spottedBooks) b.name,
    }, spottedMarkEffects().toSet());
  });

  test('the existing mark is as it was', () {
    final s = emoteSprite('exclaim');
    expect(s.frames.length, 4);
    expect(emoteSidecar('exclaim', s)['billboardMetres'], 0.45);
  });
}

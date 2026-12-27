// The read-back test: renders every sound and checks what numbers can
// check. (Whether a sound is good is for ears, not for this test.)
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:sfx_kit/sfx_kit.dart';
import 'package:test/test.dart';

/// The repo's root, found from wherever the test runs.
Directory repoRoot() {
  var d = Directory.current;
  while (!File('${d.path}/MASTER_LIST.md').existsSync()) {
    final up = d.parent;
    if (up.path == d.path) throw StateError('repo root not found');
    d = up;
  }
  return d;
}

final _sourceText = <String, String>{};

/// All the Dart source under a fit kind's folders, joined.
String sourceOf(String kind) => _sourceText.putIfAbsent(kind, () {
  final root = repoRoot().path;
  final b = StringBuffer();
  for (final p in fitSources[kind]!) {
    final f = File('$root/$p');
    if (f.existsSync()) {
      b.write(f.readAsStringSync());
      continue;
    }
    final d = Directory('$root/$p');
    if (!d.existsSync()) throw StateError('fit source missing: $p');
    for (final e in d.listSync(recursive: true)) {
      if (e is File && e.path.endsWith('.dart')) b.write(e.readAsStringSync());
    }
  }
  return b.toString();
});

void main() {
  final takes = <String, List<Rendered>>{
    for (final s in allSfx)
      s.name: [for (var v = 0; v < s.variations; v++) render(s, variation: v)],
  };

  test('names, groups and descriptions', () {
    final seen = <String>{};
    for (final s in allSfx) {
      expect(
        RegExp(r'^[a-z]+(_[a-z0-9]+)+$').hasMatch(s.name),
        isTrue,
        reason: s.name,
      );
      expect(seen.add(s.name), isTrue, reason: '${s.name} twice');
      expect(groupLoudness.containsKey(s.group), isTrue, reason: s.name);
      expect(groupAbout.containsKey(s.group), isTrue, reason: s.name);
      expect(s.about.length, greaterThan(15), reason: s.name);
      expect(s.variations, greaterThan(0));
      expect(s.fits, isNotEmpty, reason: '${s.name} fits nothing we export');
    }
  });

  test('every name a sound says it fits exists in that export', () {
    for (final s in allSfx) {
      for (final f in s.fits) {
        expect(
          fitSources.containsKey(f.kind),
          isTrue,
          reason: '${s.name}: ${f.kind}',
        );
        // The creators' real lists first; some names (a dungeon's
        // part, a car's part) stand only in the source.
        final part =
            f.kind == 'car' &&
            creatorLists['carPart']!.any(
              (e) => (e['id']! as String).endsWith(':${f.name}'),
            );
        final listed =
            creatorLists[f.kind]?.any((e) => e['id'] == f.name) ?? false;
        if (part || listed) {
          continue;
        }
        final text = sourceOf(f.kind);
        expect(
          text.contains("'${f.name}'") || text.contains('"${f.name}"'),
          isTrue,
          reason: '${s.name}: no ${f.kind} named ${f.name}',
        );
      }
    }
  });

  test('levels: no clipping, loudness near its group', () {
    for (final s in allSfx) {
      final target = groupLoudness[s.group]! + s.level;
      for (final t in takes[s.name]!) {
        final id = '${s.name} take ${t.variation + 1}';
        for (final c in t.channels) {
          expect(c.every((v) => v.isFinite), isTrue, reason: id);
          expect(peakOf(c), lessThanOrEqualTo(peakCeiling + 1e-9), reason: id);
        }
        expect(t.channels.length, s.stereo ? 2 : 1, reason: id);
        expect(t.peak, greaterThan(dbToGain(-20)), reason: '$id is too quiet');
        final capped = t.limited || t.peak > peakCeiling * 0.98;
        expect(t.loudness, lessThanOrEqualTo(target + 0.2), reason: id);
        if (!capped) {
          expect(t.loudness, closeTo(target, 0.2), reason: id);
        } else {
          // A very short click cannot reach its group's loudness without
          // clipping: it stays at the ceiling, at most 12 dB under.
          expect(t.loudness, greaterThan(target - 12), reason: id);
        }
      }
    }
  });

  test('one-shots: trimmed, no click at either end, a fitting length', () {
    for (final s in allSfx.where((s) => !s.loop)) {
      for (final t in takes[s.name]!) {
        final id = '${s.name} take ${t.variation + 1}';
        final x = t.channels[0];
        final pk = peakOf(x);
        expect(x.first.abs(), lessThan(0.003), reason: '$id starts off zero');
        expect(x.last.abs(), lessThan(0.003), reason: '$id ends off zero');
        expect(
          t.seconds,
          lessThanOrEqualTo(s.maxSeconds ?? 2.5),
          reason: '$id too long',
        );
        expect(t.seconds, greaterThan(0.015), reason: '$id too short');
        if (!s.keepStart) {
          // Sound from the start (a swell may begin soft, never silent).
          var first = 0;
          while (first < x.length && x[first].abs() < pk * dbToGain(-50)) {
            first++;
          }
          expect(
            first,
            lessThan(samples(0.010)),
            reason: '$id has silence in front',
          );
        }
        // No dead tail: the last 30 ms still hold something.
        final w = samples(0.03);
        if (x.length > w * 2) {
          expect(
            gainToDb(rmsOf(x, x.length - w, x.length) / pk),
            greaterThan(-85),
            reason: '$id has a dead tail',
          );
        }
      }
    }
  });

  test('loops join without a bump', () {
    for (final s in allSfx.where((s) => s.loop)) {
      for (final t in takes[s.name]!) {
        for (final c in t.channels) {
          final id = '${s.name} take ${t.variation + 1}';
          expect(loopBump(c), lessThan(1.5), reason: '$id jumps at the join');
          // A beat with a rest in it changes level at every beat: only
          // steady loops are held to an even level across the join.
          if (!s.tags.containsKey('rhythm')) {
            expect(
              loopLevelStep(c),
              lessThan(1.0),
              reason: '$id changes level at the join',
            );
          }
        }
      }
    }
  });

  test('variations really differ', () {
    for (final s in allSfx.where((s) => s.variations > 1)) {
      final ts = takes[s.name]!;
      for (var i = 0; i < ts.length; i++) {
        for (var j = i + 1; j < ts.length; j++) {
          expect(
            difference(ts[i].channels[0], ts[j].channels[0]),
            greaterThan(1.0),
            reason: '${s.name}: takes ${i + 1} and ${j + 1} are too alike',
          );
        }
      }
    }
  });

  test('same recipe and seed, same sound; another seed, another take', () {
    for (final s in allSfx) {
      final a = takes[s.name]![0].channels[0];
      final b = render(s).channels[0];
      expect(b.length, a.length, reason: s.name);
      var same = true;
      for (var i = 0; i < a.length && same; i++) {
        same = a[i] == b[i];
      }
      expect(same, isTrue, reason: '${s.name} is not repeatable');
    }
  });

  test('the knobs do what they say', () {
    for (final s in allSfx.where(
      (s) => !s.loop && !s.tags.containsKey('fixedPitch'),
    )) {
      // Compared far apart, so the takes' own randomness cannot hide it.
      final down = render(s, pitch: 0.6).channels[0];
      final up = render(s, pitch: 1.7).channels[0];
      final small = render(s, size: 0.4).channels[0];
      final big = render(s, size: 2.5).channels[0];
      // A voice keeps its throat when it sings higher: its brightness
      // need not move with pitch. A broadband crack (thunder) fills the
      // whole range whatever its pitch.
      // A chip has its own top note and patches whose brightness does not
      // follow the pitch: there the sound must change, however it does.
      if (s.tags.containsKey('chip')) {
        expect(
          difference(up, down),
          greaterThan(1.0),
          reason: '${s.name}: pitch',
        );
      } else if (!s.tags.containsKey('voice') &&
          !s.tags.containsKey('broadband')) {
        expect(
          centroidOf(up),
          greaterThan(centroidOf(down) * 1.08),
          reason: '${s.name}: pitch',
        );
      }
      if (s.tags.containsKey('chip')) {
        expect(
          difference(big, small),
          greaterThan(1.0),
          reason: '${s.name}: size',
        );
      } else {
        expect(
          centroidOf(big),
          lessThan(centroidOf(small) * 0.94),
          reason: '${s.name}: size',
        );
      }
    }
  });

  test('export: every file reads back as the manifest says', () {
    final dir = Directory.systemTemp.createTempSync('sfx_kit_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    exportLibrary(dir);
    final m =
        jsonDecode(File('${dir.path}/sfx.json').readAsStringSync()) as Map;
    expect(m['format'], 'sfx-library/1');
    final sounds = (m['sounds'] as List).cast<Map>();
    expect(
      sounds.map((s) => s['name']).toSet(),
      allSfx.map((s) => s.name).toSet(),
    );
    for (final s in sounds) {
      final sfx = sfxByName(s['name'] as String)!;
      final vs = (s['variations'] as List).cast<Map>();
      expect(vs.length, sfx.variations);
      for (final v in vs) {
        final f = File('${dir.path}/${v['file']}');
        expect(f.existsSync(), isTrue, reason: '${v['file']}');
        expect(f.lengthSync(), lessThan(5 * 1024 * 1024));
        final w = decodeWav(Uint8List.fromList(f.readAsBytesSync()));
        expect(w.rate, 44100);
        expect(w.bits, 16);
        expect(w.channels.length, s['channels']);
        expect(w.channels[0].length, v['samples']);
        expect(w.loop, sfx.loop);
        if (sfx.loop) expect(v['loopEnd'], v['samples']);
        expect(peakOf(w.channels[0]), lessThan(0.9));
      }
    }
  });

  test('a sound with its knobs turned goes out beside the plain one', () {
    for (final s in allSfx.where((s) => !s.loop)) {
      for (final (pitch, size, length) in [(2.0, 0.5, 0.5), (0.5, 2.0, 2.0)]) {
        final made = exportSound(s, pitch: pitch, size: size, length: length);
        final name = made.entry['name']! as String;
        expect(
          name,
          '${s.name}_p${(pitch * 100).round()}_s${(size * 100).round()}'
          '_l${(length * 100).round()}',
        );
        expect(made.entry['of'], s.name);
        expect(made.entry['knobs'], {
          'pitch': pitch,
          'size': size,
          'length': length,
        });
        expect(made.files.length, s.variations, reason: name);
        final takes = (made.entry['variations']! as List).cast<Map>();
        expect(made.files.keys, [for (final t in takes) t['file']]);
        for (final (i, f) in made.files.entries.indexed) {
          expect(f.key, '${s.group}/${name}_0${i + 1}.wav');
          final w = decodeWav(f.value);
          expect(w.channels[0].length, takes[i]['samples'], reason: f.key);
          expect(peakOf(w.channels[0]), inExclusiveRange(0.02, 0.9));
        }
      }
    }
    // As made: the plain name, and no word of knobs.
    final plain = exportSound(sfxByName('ui_confirm')!);
    expect(plain.files.keys, ['ui/ui_confirm_01.wav']);
    expect(plain.entry.containsKey('of'), isFalse);
    expect(plain.entry.containsKey('knobs'), isFalse);
  });

  test('a set name means one thing', () {
    final names = [...setAbout.keys, ...designAbout.keys, ...versionAbout.keys];
    expect(names.toSet().length, names.length);
    for (final s in allSfx) {
      final set = s.tags['set'];
      if (set != null) expect(names, contains(set), reason: s.name);
    }
  });

  test('every event comes in five designs beside its plain sound', () {
    for (final e in designEvents.entries) {
      expect(sfxByName(e.value.$2), isNotNull, reason: e.key);
      final sets = {
        for (final s in allSfx)
          if (s.tags['event'] == e.key &&
              designAbout.containsKey(s.tags['set']))
            s.tags['set'],
      };
      expect(sets, designAbout.keys.toSet(), reason: e.key);
    }
  });
}

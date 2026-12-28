import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

void main() {
  Patch read(String id) =>
      Patch.fromText(File('sounds/$id.synth.json').readAsStringSync());

  test('versions: the first as it is, the others apart and no two alike', () {
    final p = read('four_piece_kit');
    for (final many in [1, 2, 3, 4, 5, 8]) {
      final all = versionsOf(p, many, apart: 1);
      expect(all.length, many);
      expect(all.first.patch.toText(), p.toText());
      final tunes = [for (final t in all) t.patch['voice.tune']]..sort();
      for (var i = 1; i < many; i++) {
        expect(tunes[i] - tunes[i - 1], greaterThan(0.15), reason: '$many');
      }
      for (final t in all) {
        final by = t.patch['voice.tune'] - p['voice.tune'];
        expect(by.abs(), lessThanOrEqualTo(1.5));
        // Its layers go with it.
        for (final (i, l) in t.patch.layers.indexed) {
          final to = (p.layers[i]['voice.tune'] + by).clamp(-24.0, 24.0);
          expect(l['voice.tune'], closeTo(to, 1e-9));
        }
        expect(t.touch, inInclusiveRange(0.7, 1));
      }
      expect({for (final t in all) t.seed}.length, many);
    }
    for (final t in versionsOf(p, 5, apart: 0)) {
      expect(t.patch.toText(), p.toText());
    }
  });

  test('versions sound different, and about as loud', () {
    final p = read('body_blow');
    final made = [
      for (final t in versionsOf(p, 4))
        render(
          t.patch,
          seed: t.seed,
          notes: [PlayedNote(36, 0, 0.15, t.touch)],
        ),
    ];
    final loud = [
      for (final a in made) Report.of(a).toJson()['loudness_db']! as num,
    ];
    expect(loud.reduce(math.max) - loud.reduce(math.min), lessThan(4));
    expect(
      {for (final a in made) base64.encode(writeWav(a))}.length,
      made.length,
    );
  });

  test('the command writes a file for each key and version', () async {
    final dir = Directory.systemTemp.createTempSync('versions');
    addTearDown(() => dir.deleteSync(recursive: true));
    final r = await Process.run(Platform.resolvedExecutable, [
      'run', 'synth_engine:synth', 'sounds/menu_tick.synth.json', //
      '--across', 'C5-F#5/3', '--versions', '2', '--out', dir.path,
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    final names = [for (final f in dir.listSync()) f.uri.pathSegments.last]
      ..sort();
    expect(names, [
      for (final k in ['C5', 'Ds5', 'Fs5'])
        for (final t in [1, 2]) 'menu_tick_${k}_$t.wav',
    ]);
  });
}

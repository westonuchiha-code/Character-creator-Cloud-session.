import 'dart:io';
import 'dart:isolate';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import '../tool/sounds.dart';

List<String> _files() => [
  for (final f in Directory('sounds').listSync())
    if (f.path.endsWith('.synth.json')) f.path,
]..sort();

Patch _read(String file) => Patch.fromText(File(file).readAsStringSync());

/// What is wrong with each sound when it plays its own notes.
List<String> _play(List<String> files) {
  final bad = <String>[];
  for (final f in files) {
    final r = Report.of(render(_read(f))).toJson();
    num of(String k) => r[k]! as num;
    if (of('clipped_samples') > 0) bad.add('$f clips');
    if (of('edge_jump') > 0.01) bad.add('$f begins or ends with a click');
    if (of('loudness_db') < -31) bad.add('$f is hardly heard');
    if (of('peak_db') >= 0) bad.add('$f reaches the top');
    if (of('peak_db') < -13) bad.add('$f never gets loud');
    if (of('seconds') > 25) bad.add('$f rings for ever');
  }
  return bad;
}

Future<List<String>> _aside(List<String> files) =>
    Isolate.run(() => _play(files));

void main() {
  test('the list is up to date (dart run tool/sounds.dart)', () {
    expect(File('sounds/sounds.json').readAsStringSync(), soundList());
  });

  test('each has a name of its own, a kind, a description and notes', () {
    final names = <String>{};
    for (final f in _files()) {
      final p = _read(f);
      expect(names.add(p.name), isTrue, reason: '${p.name} is there twice');
      expect(soundKinds, contains(p.kind), reason: f);
      expect(p.about, isNotEmpty, reason: f);
      expect(p.play, isNotEmpty, reason: f);
      expect(p.recording, isNull, reason: f);
      for (final way in const ['padx', 'pady']) {
        expect(
          p.links.where((l) => l.from == way),
          isNotEmpty,
          reason: '$f $way',
        );
      }
      expect((p['pad.x'], p['pad.y']), (0, 0), reason: f);
      expect(Patch.fromText(p.toText()).toText(), p.toText(), reason: f);
    }
    expect(names.length, greaterThan(310));
    for (final k in soundKinds) {
      expect(_files().where((f) => _read(f).kind == k).length, greaterThan(3));
    }
  });

  test('heard, never clipped, no clicks at the ends', () async {
    final all = _files();
    final bad = await Future.wait([
      for (var part = 0; part < 4; part++)
        _aside([for (var i = part; i < all.length; i += 4) all[i]]),
    ]);
    expect(bad.expand((b) => b), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('a wrong kind is told', () {
    expect(
      () => Patch.fromText(
        '{"format": "synth-sound/1", "name": "x", "kind": "Bas"}',
      ),
      throwsFormatException,
    );
  });
}

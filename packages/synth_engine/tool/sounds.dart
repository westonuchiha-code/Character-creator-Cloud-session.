// Writes sounds/sounds.json, the list of every ready sound, from the sound
// files themselves: dart run tool/sounds.dart
import 'dart:convert';
import 'dart:io';

import 'package:synth_engine/synth_engine.dart';

String soundList() {
  final all = [
    for (final f in Directory('sounds').listSync().whereType<File>())
      if (f.path.endsWith('.synth.json'))
        (
          f.uri.pathSegments.last.replaceFirst('.synth.json', ''),
          Patch.fromText(f.readAsStringSync()),
        ),
  ];
  int kind(Patch p) => soundKinds.indexOf(p.kind);
  all.sort(
    (a, b) => kind(a.$2) != kind(b.$2)
        ? kind(a.$2) - kind(b.$2)
        : a.$2.name.compareTo(b.$2.name),
  );
  return '[\n${[
    for (final (id, p) in all) jsonEncode({'id': id, 'name': p.name, 'kind': p.kind, 'about': p.about}),
  ].join(',\n')}\n]\n';
}

void main() => File('sounds/sounds.json').writeAsStringSync(soundList());

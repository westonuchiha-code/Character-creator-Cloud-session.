// Renders the library to WAV files, sfx.json and creator_sounds.json.
//   dart run sfx_kit:export <folder> [group or name ...] [--seed=N]
import 'dart:io';

import 'package:sfx_kit/sfx_kit.dart';

void main(List<String> args) {
  final picks = args.where((a) => !a.startsWith('--')).toList();
  if (picks.isEmpty) {
    stderr.writeln(
      'usage: dart run sfx_kit:export <folder> [group or name ...] [--seed=N]',
    );
    exit(64);
  }
  var seed = 0;
  for (final a in args) {
    if (a.startsWith('--seed=')) seed = int.parse(a.substring(7));
  }
  final dir = Directory(picks.first)..createSync(recursive: true);
  final want = picks.skip(1).toSet();
  final only = want.isEmpty
      ? allSfx
      : allSfx
            .where((s) => want.contains(s.group) || want.contains(s.name))
            .toList();
  final m = exportLibrary(dir, only: only, seed: seed);
  final sounds = m['sounds'] as List;
  var files = 0;
  for (final s in sounds) {
    files += ((s as Map)['variations'] as List).length;
  }
  stdout.writeln('${sounds.length} sounds, $files files -> ${dir.path}');
}

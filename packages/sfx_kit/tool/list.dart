// Prints a group's sounds as the README's table rows.
//   dart run tool/list.dart <group>
import 'dart:io';

import 'package:sfx_kit/sfx_kit.dart';

void main(List<String> args) {
  for (final s in allSfx.where((s) => args.contains(s.group))) {
    stdout.writeln('| `${s.name}` | ${s.variations} | ${s.about} |');
  }
}

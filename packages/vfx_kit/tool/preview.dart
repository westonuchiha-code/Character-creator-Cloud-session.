// Preview strip of built-in effects over a dark background.
//   dart run tool/preview.dart <out.png> [effect_name,...]
//   dart run tool/preview.dart <out.png> emotes
//   dart run tool/preview.dart <out.png> smoke [effect_name,...]
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

void main(List<String> args) {
  if (args.length > 1 && args[1] == 'emotes') {
    File(args[0]).writeAsBytesSync(encodePng(emoteContactSheet()));
    return;
  }
  if (args.length > 1 && args[1] == 'smoke') {
    final only = args.length > 2 ? args[2].split(',') : null;
    File(args[0])
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(encodePng(contactSheet(smokeVariants(only: only))));
    return;
  }
  if (args.length > 1 && args[1] == 'spells') {
    final only = args.length > 2 ? args[2].split(',') : null;
    File(args[0])
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(encodePng(contactSheet([
        for (final fx in spellEffects)
          if (only == null || only.contains(fx.name)) fx,
      ])));
    return;
  }
  if (args.length > 1 && args[1] == 'status') {
    File(args[0])
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(encodePng(contactSheet(statusEffects)));
    return;
  }
  final out = args.isNotEmpty ? args[0] : 'fx.png';
  final names = args.length > 1 ? args[1].split(',') : null;
  final list = [
    for (final fx in vfxLibrary)
      if (names == null || names.contains(fx.name)) fx,
  ];
  File(out)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(encodePng(contactSheet(list)));
  stdout.writeln('wrote $out (${list.map((e) => e.name).join(', ')})');
}

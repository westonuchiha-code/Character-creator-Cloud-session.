// Lists the sounds whose pitch or size knob does not move their
// brightness the way the test wants.
//   dart run tool/knobs.dart [group ...]
import 'dart:io';

import 'package:sfx_kit/sfx_kit.dart';

void main(List<String> args) {
  for (final s in allSfx.where(
    (s) => !s.loop && (args.isEmpty || args.contains(s.group)),
  )) {
    final p =
        centroidOf(render(s, pitch: 1.7).channels[0]) /
        centroidOf(render(s, pitch: 0.6).channels[0]);
    final z =
        centroidOf(render(s, size: 2.5).channels[0]) /
        centroidOf(render(s, size: 0.4).channels[0]);
    final skipPitch =
        s.tags.containsKey('voice') ||
        s.tags.containsKey('broadband') ||
        s.tags.containsKey('chip');
    if ((p <= 1.08 && !skipPitch) ||
        (z >= 0.94 && !s.tags.containsKey('chip'))) {
      stdout.writeln(
        '${s.name}: pitch x${p.toStringAsFixed(2)} size x${z.toStringAsFixed(2)}',
      );
    }
  }
}

// Frame strips of the bloody battle effects (blood_fx.dart), one row an
// effect, on a mid grey.
//   dart run tool/blood_fx_sheet.dart <out dir> [colour]
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

void main(List<String> args) {
  final dir = args.isEmpty ? '.' : args[0];
  final colour = bloodColour(args.length > 1 ? args[1] : 'red');
  Directory(dir).createSync(recursive: true);
  final fx = [for (final n in bloodEffectNames) bloodEffect(n, colour)];
  final sheet = contactSheet(fx, background: 0xFF8A8A84, scale: 2);
  File('$dir/blood_fx_${colour.name}.png').writeAsBytesSync(encodePng(sheet));
  stdout.writeln('$dir/blood_fx_${colour.name}.png');
}

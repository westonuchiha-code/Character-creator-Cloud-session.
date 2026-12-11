// Readability sheet for the vape ring shots, french inhale and quest
// chevron over a dark and a light backdrop.
//   dart run tool/faint_sheet.dart <out.png>
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

void main(List<String> args) {
  final fx = [vapeRingShotCast, vapeRingBarrageCast, vapeFrenchInhale, questMarkerBounce];
  final dark = contactSheet(fx, scale: 3, background: 0xFF2A2A36);
  final light = contactSheet(fx, scale: 3, background: 0xFFE8E4D8);
  final out = FxImage(dark.width, dark.height * 2);
  out.rgba.setRange(0, dark.rgba.length, dark.rgba);
  out.rgba.setRange(dark.rgba.length, out.rgba.length, light.rgba);
  File(args[0])
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(encodePng(out));
}

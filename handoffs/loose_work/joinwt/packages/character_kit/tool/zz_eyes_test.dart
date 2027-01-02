import 'package:flutter_test/flutter_test.dart';
import 'dart:io';
import 'package:character_kit/realistic.dart';
import 'package:image/image.dart' as img;
void main() => test('x', () {
  final o = img.Image(width: 10 * 384, height: 4 * 192);
  for (var h = 0; h < 40; h++) {
    final t = RFacePainter.of(RFaceLook(head: h, teeth: RTeeth.values[h % 5])).picture([const RFaceParts(), const RFaceParts(eyeR: 1, eyeL: 1, mouthSet: RMouthSet.mouths, mouth: 3), const RFaceParts(eyeR: 4, eyeL: 4, mouthSet: RMouthSet.mouths, mouth: 7), const RFaceParts(mouthSet: RMouthSet.en, mouth: 11)][int.parse(Platform.environment['E'] ?? '0')]);
    for (var y = 0; y < 192; y++) for (var x = 0; x < 384; x++) {
      final i = ((y ~/ 4 + 98) * 160 + x ~/ 4 + 32) * 4;
      o.setPixelRgb(h % 10 * 384 + x, h ~/ 10 * 192 + y, t[i], t[i + 1], t[i + 2]);
    }
  }
  File(Platform.environment['OUT']!).writeAsBytesSync(img.encodePng(o));
});

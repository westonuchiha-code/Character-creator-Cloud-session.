// Contact sheet of batch 6 (magic), as made, then the tintable ones in
// every tint.   dart run tool/b6.dart <out.png> [tints]
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

void main(List<String> a) {
  final list = a.length > 1 && a[1] == 'tints' ? magicVariants() : magicEffects;
  File(a[0])
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(encodePng(contactSheet(list, scale: 2)));
}

// Contact sheet of batch 3.   dart run tool/b3.dart <out.png>
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

void main(List<String> a) {
  File(a[0])
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(encodePng(contactSheet(
        [...batch3Effects, ...batch3Spells, ...batch3Field],
        scale: 1)));
}

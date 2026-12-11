// Contact sheet of batch 4.   dart run tool/b4.dart <out.png>
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

void main(List<String> a) {
  File(a[0])
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(encodePng(contactSheet(batch4Effects, scale: 1)));
}

// Contact sheet of batch 5.   dart run tool/b5.dart <out.png>
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

void main(List<String> a) {
  File(a[0])
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(encodePng(contactSheet(batch5Effects, scale: 1)));
}

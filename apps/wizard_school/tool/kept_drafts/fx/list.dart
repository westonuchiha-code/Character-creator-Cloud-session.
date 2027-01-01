import 'dart:io';
import 'package:vfx_kit/vfx_kit.dart';
void main(List<String> a) {
  for (final f in vfxLibrary) {
    if (f.pixelScale == 1) stdout.write('${f.name}(${f.billboardMetres}) ');
  }
  print('');
  for (final n in a.skip(1)) {
    for (final f in vfxLibrary.where((f) => f.name == n)) {
      final i = exportSheet(f);
      print('$n ${i.width}x${i.height} frames ${f.frames} scale ${f.pixelScale} m ${f.billboardMetres} ${f.blend}');
      File('${a[0]}/$n.png').writeAsBytesSync(encodePng(i));
    }
  }
}

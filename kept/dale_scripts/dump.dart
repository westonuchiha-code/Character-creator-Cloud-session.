import 'dart:io';
import 'package:game_ui_kit/game_ui_kit.dart';
void main(List<String> a){
 for (final s in ['neon','arcade','dash','retro','sim','glass','minimal','tv','sport','lcd']) {
  final f = uiKitFiles(themes:[if(s=='neon')'neon'], styles:[s]);
  final d = Directory('${a[0]}/$s')..createSync(recursive:true);
  var n=0, m=0;
  for (final e in f.entries){ if(e.key.endsWith('pixelforge.json')){m+=e.value.length;continue;} n+=e.value.length; File('${d.path}/${e.key}').writeAsBytesSync(e.value);}
  print('$s ${f.length} files $n bytes, pixelforge $m');
 }
}

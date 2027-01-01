import 'dart:io';
import 'package:game_ui_kit/game_ui_kit.dart';
void main(){ for (final r in [true,false]) { final sw=Stopwatch()..start(); final d=Directory('/tmp/scratch/ui_$r'); final n=exportUiKit(d.path,pieces:[for(final p in allUiPieces()) if((p.group==racingGroup)==r) p]); final fs=d.listSync(); print('$r $n ${fs.length} ${fs.whereType<File>().fold(0,(a,f)=>a+f.lengthSync())} ${sw.elapsed}');}}

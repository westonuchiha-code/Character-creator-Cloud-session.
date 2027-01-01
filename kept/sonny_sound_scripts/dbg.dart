import 'package:sfx_kit/sfx_kit.dart';
void main(){ final r=render(sfxByName('battle_hit_stone')!,variation:1); final x=r.channels[0]; final pk=peakOf(x);
 for (var i=x.length-2000;i<x.length;i+=100){ print('${i-x.length} ${gainToDb(rmsOf(x,i,i+100)/pk).toStringAsFixed(1)}'); } print(x.length);}

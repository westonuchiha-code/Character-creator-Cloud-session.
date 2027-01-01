import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){ test('t',(){
 T t<T>(String n,T Function() f){final w=Stopwatch()..start(); final r=f(); print('$n ${w.elapsedMicroseconds/1000}ms'); return r;}
 final d=t('forest',()=>forestSample); print('objects ${d.objects.length} linings ${d.linings.length}');
 for (var i=0;i<3;i++) { t('place',()=>placeObject(d,'ntfLog',40+i,60,0)); }
 t('repair',()=>repairRoom(d)); t('repair',()=>repairRoom(d)); t('works',()=>industrialSample);
 },timeout: Timeout.none);}

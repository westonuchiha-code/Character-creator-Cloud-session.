import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){test('x',(){final h=<int,int>{};final bad=<(double,String)>[];var slow=<(int,String)>[];
double rv(RoomObjectType t){var v=0.0;for(final p in t.shape().parts){final m=p.mesh.positions,e=p.transform.storage;double l(int r,bool hi){var b=hi?-1e9:1e9;for(var i=0;i<m.length;i+=3){final q=e[r]*m[i]+e[4+r]*m[i+1]+e[8+r]*m[i+2]+e[12+r];b=hi?(q>b?q:b):(q<b?q:b);}return b;}
v+=(l(0,true)-l(0,false))*(l(1,true)-l(1,false))*(l(2,true)-l(2,false));}return v;}
for(final t in roomObjects){final w=Stopwatch()..start();final s=objectSolids(t);slow.add((w.elapsedMilliseconds,t.id));h[s.length]=(h[s.length]??0)+1;
if(s.isEmpty)print('Z none ${t.id} h${t.height} ${t.mount.name}');}
slow.sort((a,b)=>b.$1.compareTo(a.$1));print('Z counts $h slow ${slow.take(8)}');
for(final i in ['sfLampTall','tkBarrel','table','sfBench','spHeapBig','spHeap','chair',...roomObjects.where((t)=>t.id.startsWith('na')||t.group.contains('ree')).take(14).map((t)=>t.id),'rdBiplanes','twGondola'])if(roomObjectType(i) case final t?)print('Z $i ${[for(final s in objectSolids(t))'${s.outline.length}c a${s.area.toStringAsFixed(2)} ${s.bottom.toStringAsFixed(2)}..${s.top.toStringAsFixed(2)}']}');
},timeout:const Timeout(Duration(minutes:5)));}

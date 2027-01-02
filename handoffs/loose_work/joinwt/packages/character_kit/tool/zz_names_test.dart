import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
void main()=>test('n',(){final b=RealisticBody.build(RealisticDesign.fromJson({'kind':'character','version':2,'model':'realistic','name':'x','body':'male','outfit':'hoodie','top':'none','bottom':'none','shoes':'none','socks':'none'}));final m=b.ps2!;
for(final s in m.sheets){final c=[for(var i=0;i<s.rows;i++)for(var j=0;j<s.cols;j++)m.corners[s.at(i,j)]];print('${s.name} ${s.rows}x${s.cols} y ${c.map((e)=>e.at.$2).reduce((a,b)=>a<b?a:b).toStringAsFixed(2)}..${c.map((e)=>e.at.$2).reduce((a,b)=>a>b?a:b).toStringAsFixed(2)} arm ${c.first.arm} ${c.last.arm} leg ${c.first.leg} ${c.last.leg} side ${c.first.side} tris ${m.triangles(s,[for(final c in m.corners)c.at]).length}');}
print('${m.f.kneeY} ${m.f.ankleY} ${m.f.crotchY}');});

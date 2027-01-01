import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
void main()=>test('n',(){for(final (sex,o) in [('male','hoodie'),('female','cropTank')])for(final bt in ['none','low_jeans']){final b=RealisticBody.build(RealisticDesign.fromJson({'kind':'character','version':2,'model':'realistic','name':'x','body':sex,'outfit':o,'top':'none','bottom':bt,'shoes':'none','socks':'none'}));final m=b.ps2!;
print('$sex $bt crotch ${m.crotchTop.toStringAsFixed(3)} hipsY ${m.f.hipsY}');
for(final s in m.sheets.where((s)=>(s.name=='trunk'||s.name=='leg')&&!s.twin)){for(var i=0;i<s.rows;i++){final c=[for(var j=0;j<s.cols;j++)m.corners[s.at(i,j)].at];if(c.first.$2>m.f.hipsY+.08||c.first.$2<m.crotchTop-.12)continue;print('${s.name} y ${c.first.$2.toStringAsFixed(3)} '+[for(final p in c)if(p.$1>-0.001)'(${(p.$1*100).toStringAsFixed(1)},${(p.$3*100).toStringAsFixed(1)})'].join(' '));}}}});

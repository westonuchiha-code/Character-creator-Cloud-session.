import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){test('x',(){
for(final id in ['vgNotice','dgConveyor','rwVan','avScaffold']){print(id);for(final s in objectSolids(roomObjectType(id)!)){print('  ${s.bottom.toStringAsFixed(2)}-${s.top.toStringAsFixed(2)} ${[for(final p in s.outline)'${p.$1.toStringAsFixed(1)},${p.$2.toStringAsFixed(1)}'].join(' ')}');}}
double out(List<(double,double)> o,double x,double z){var ins=true;var l=1e9;double? w;for(var i=0;i<o.length;i++){final (ax,az)=o[i];final (bx,bz)=o[(i+1)%o.length];final ux=bx-ax,uz=bz-az,k=ux*ux+uz*uz;final f=k<1e-12?0.0:(((x-ax)*ux+(z-az)*uz)/k).clamp(0.0,1.0);l=math.min(l,math.sqrt(math.pow(ax+ux*f-x,2)+math.pow(az+uz*f-z,2)));final t=ux*(z-az)-uz*(x-ax);if(t.abs()<1e-9)continue;if(w!=null&&w*t<0)ins=false;w??=t;}return ins?0:l;}
for(final t in roomObjects){final so=objectSolids(t);if(so.isEmpty)continue;var worst=0.0;var at='';for(final p in t.shape().parts){if(p.inStates!=null&&!p.inStates!.contains(t.tags.startValue))continue;if(p.inLooks!=null&&!p.inLooks!.contains(0))continue;final m=p.mesh.positions,e=p.transform.storage;for(var i=0;i<m.length;i+=3){double v(int r)=>e[r]*m[i]+e[4+r]*m[i+1]+e[8+r]*m[i+2]+e[12+r];final x=v(0),y=v(1),z=v(2);if(y<.1||y>4)continue;var b=1e9;for(final s in so){if(s.bottom>y+.1||s.top<y-.1)continue;b=math.min(b,out(s.outline,x,z));}if(b>worst){worst=b;at='$x $y $z';}}}
if(worst>.05)print('LOST ${t.id} ${worst.toStringAsFixed(2)}');}
},timeout:const Timeout(Duration(minutes:9)));}

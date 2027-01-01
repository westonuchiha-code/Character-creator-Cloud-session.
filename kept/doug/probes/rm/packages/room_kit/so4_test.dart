import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){test('x',(){for(final id in ['rdTunnelMouth','inPipeBridge','vgArch','rdTunnelBore']){final t=roomObjectType(id);if(t==null)continue;print('== $id');for(final p in t.shape().parts){final m=p.mesh.positions,e=p.transform.storage;final lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];for(var i=0;i<m.length;i+=3){for(var r=0;r<3;r++){final v=e[r]*m[i]+e[4+r]*m[i+1]+e[8+r]*m[i+2]+e[12+r];lo[r]=math.min(lo[r],v);hi[r]=math.max(hi[r],v);}}
print(' half ${p.half!=null} tri ${p.mesh.indices.length~/3} ${[for(var r=0;r<3;r++)'${lo[r].toStringAsFixed(2)}..${hi[r].toStringAsFixed(2)}']}');}
for(final s in objectSolids(t))print('   S ${s.bottom.toStringAsFixed(2)}-${s.top.toStringAsFixed(2)} ${[for(final p in s.outline)'${p.$1.toStringAsFixed(2)},${p.$2.toStringAsFixed(2)}'].join(' ')}');}});}

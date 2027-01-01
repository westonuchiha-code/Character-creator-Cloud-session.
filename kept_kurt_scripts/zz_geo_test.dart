import 'dart:math' as math;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
import 'zz_meas_test.dart' as z;
void main(){test('geo',(){
 for(final (base,d) in equipBases){final s=d.toSpec();final m=FacetModel.holding(s,FacetLook.ps1,right:true,left:false);
  final b=m.wristBalls.firstWhere((w)=>w.side=='R');final p=b.mesh.positions;var r=0.0;for(var i=1;i<p.length;i+=3)r=math.max(r,p[i]);
  final at=m.bindJoints['handR']!;final arm=facetJoints.indexOf('lowerArmR');final o=StringBuffer();
  for(final e in m.parts.entries){if(!const{'body','outer','under'}.contains(e.key))continue;final fm=e.value;final ys=<int,double>{};for(var i=0;i<fm.mesh.vertexCount;i++){var ok=false;for(var k=0;k<4;k++)if(fm.joints[i*4+k]==arm&&fm.weights[i*4+k]>=.6)ok=true;if(!ok)continue;final q=fm.mesh.positions;final y=((q[i*3+1]-at.y)*1000).round();if(y>60)continue;final rr=math.sqrt(math.pow(q[i*3]-at.x,2)+math.pow(q[i*3+2]-at.z,2))*1000;ys[y]=math.max(ys[y]??0,rr);}
   o.write(' ${e.key}:${(ys.entries.toList()..sort((a,b)=>a.key-b.key)).map((e)=>'${e.key}/${e.value.toStringAsFixed(0)}').join(',')}');}
  print('G|$base|ball ${(r*1000).toStringAsFixed(1)} ${b.part}|handW ${(s.handW*1000).toStringAsFixed(1)} thick ${(s.handW*216).toStringAsFixed(1)} half ${(s.handW*310).toStringAsFixed(1)}|$o');
  for(final e in z.wands.entries){final made=buildWeaponModel(e.value)!;final mm=Matrix4.compose(swordGripOffset(s),Quaternion.axisAngle(Vector3(1,0,0),swordSeat),Vector3.all(weaponScale(s)));
   final q=made.mesh.positions,ix=made.mesh.indices;Vector3 v(int i)=>mm.transformed3(Vector3(q[i*3],q[i*3+1],q[i*3+2]));
   var best=9.0;Vector3? bp;for(var i=0;i<ix.length;i+=3){final a=v(ix[i]),b2=v(ix[i+1]),c=v(ix[i+2]);for(var u=0;u<=12;u++)for(var w=0;u+w<=12;w++){final x=a+(b2-a)*(u/12)+(c-a)*(w/12);if(x.length<best){best=x.length;bp=x;}}}
   print('W|$base|${e.key}|${(best*1000).toStringAsFixed(1)}|${bp!.storage.map((x)=>(x*1000).toStringAsFixed(0)).join(',')}');}
 }},timeout:const Timeout(Duration(minutes:20)));}

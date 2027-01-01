import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../tool/scrap_pile.dart';
bool pierces(List<Vector3> a, List<Vector3> b){ final n=(b[1]-b[0]).cross(b[2]-b[0]); final l=n.length; if(l<1e-10)return false;
 for(var k=0;k<3;k++){final p=a[k],q=a[(k+1)%3];final dp=n.dot(p-b[0]),dq=n.dot(q-b[0]); if(dp*dq>=0||dp.abs()<l*2e-3||dq.abs()<l*2e-3)continue; final x=p+(q-p)*(dp/(dp-dq)); if([for(var i=0;i<3;i++)(b[(i+1)%3]-b[i]).cross(x-b[i]).dot(n)>0].every((v)=>v))return true;} return false;}
Map<String,int> count(List<(String,List<Vector3>)> t){final out=<String,int>{};for(var i=0;i<t.length;i++)for(var j=0;j<i;j++){final a=t[i].$2,b=t[j].$2;var far=false;for(var x=0;x<3&&!far;x++){double lo(List<Vector3> v)=>[for(final q in v)q[x]].reduce((a,b)=>a<b?a:b);double hi(List<Vector3> v)=>[for(final q in v)q[x]].reduce((a,b)=>a>b?a:b);far=lo(a)>hi(b)||lo(b)>hi(a);}if(far)continue;if(pierces(a,b)||pierces(b,a)){final k=([t[i].$1,t[j].$1]..sort()).join(' x ');out[k]=(out[k]??0)+1;}}return out;}
void main(){test('x',(){
 for(final (b,st) in [('hotHatch',DamageStage.damaged),('kei4x4',DamageStage.wrecked)]){
 final c=ScrapCar(0,b,0xFFE0508C,st,'A');
 // names, unbent
 final raw=<(String,List<Vector3>)>[]; for(final p in c.model.undamaged){ if(p.cabin||p.engine||p.bay||p.wheel||p.unsprung||p.ground||p.picture||p.tint!=null||RegExp('^(cabin|dash|dials|pedals|headliner)').hasMatch(p.name))continue; final m=p.mesh; for(var t=0;t<m.indices.length;t+=3) raw.add((p.name,[for(var k=0;k<3;k++)Vector3(m.positions[m.indices[t+k]*3],m.positions[m.indices[t+k]*3+1],m.positions[m.indices[t+k]*3+2])+p.position]));}
 final n=count(raw); print('X $b raw ${raw.length} tris: ${(n.entries.toList()..sort((a,b)=>b.value-a.value)).take(9).map((e)=>'${e.key}:${e.value}')}');
 for(final (w,q) in [('shell',c.shell(0.55)),('shell .01',c.shell(0.55).lighter(0.01)),('shell .03',c.shell(0.55).lighter(0.03)),for(final o in [0.0,0.02])('door $o',o==0?c.group(b=='kei4x4'?'door.right':'door.right'):c.group('door.right')?.lighter(o)),('seat',c.part('seat',(p)=>p.name.startsWith('seat')&&p.name.contains('.front.left')))]){
  if(q==null)continue; final t=<(String,List<Vector3>)>[]; for(final MapEntry(key:s,value:(p,_)) in q.tris.entries)for(var i=0;i<p.length;i+=9)t.add((s.name.split(' ').last,[for(var k=i;k<i+9;k+=3)Vector3(p[k],p[k+1],p[k+2])])); print('X   $w ${t.length}: ${count(t)}');}
 }},timeout:const Timeout(Duration(minutes:3)));}

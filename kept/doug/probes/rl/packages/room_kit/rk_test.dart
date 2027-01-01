import 'dart:convert';import 'dart:typed_data';import 'dart:io';import 'dart:math' as math;import 'dart:ui' as ui;
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();test('x',() async {await TestWidgetsFlutterBinding.instance.runAsync(() async {try{
 await GpuRenderer.prepare();
 final d=roomSamples.firstWhere((d)=>d.name==(Platform.environment['N']??'Town streets'));
 final glb=exportRoomGlb(d,look:FacetLook.clean);
 final x=glbJson(glb)['extras'] as Map;final rr=x['railRuns'] as Map;
 print('bytes ${jsonEncode(rr).length} of ${glb.length}');
 for(final r in rr['runs'] as List){final ss=r['sections'] as List;print('${r['id']} ${ss.length} open ${ss.where((s)=>s['open']).length} drops ${ss.map((s)=>s['drop']).toSet().take(6)}');}
 print(jsonEncode((rr['runs'] as List).first['sections'][1]));
 final last=(rr['runs'] as List).last;print(jsonEncode(last['sections'][0]));
 // break: sections 2 bent, 4 torn, 6 gone, of the first run; and an open bridge parapet.
 final g=await loadGltfModel(glb);
 final s=Scene(sky:0xFF9CC4E8,ambient:0xFFFFFFFF,sunColor:0xFFFFFFFF)..root.add(g.node);
 Node? find(Node n,String name){if(n.name==name)return n;for(final c in n.children){final f=find(c,name);if(f!=null)return f;}return null;}
 final hide=<String,Set<int>>{};
 void gone(String node,List r){(hide[node]??={}).addAll([for(var t=r[0] as int;t<(r[0] as int)+(r[1] as int);t++)t]);}
 void put(String piece,List at,double yaw,{double sx=1,double sy=1,double rise=0}){final n0=find(g.node,'railpiece_$piece')!;final n=n0.mesh!=null?n0:n0.children.firstWhere((c)=>c.mesh!=null);final e=n.mesh!;
  final pos=Float32List.fromList(e.positions);final a=yaw*math.pi/180;for(var i=0;i<pos.length;i+=3){final x=pos[i]*sx,y=pos[i+1]*sy+rise*pos[i]/4,z=pos[i+2];pos[i]=at[0]+x*math.cos(a)+z*math.sin(a);pos[i+1]=at[1]+y;pos[i+2]=at[2]-x*math.sin(a)+z*math.cos(a);}
  s.root.add(Node(mesh:Mesh(positions:pos,normals:e.normals,uvs:e.uvs,indices:e.indices,colors:e.colors),material:n.material));}
 void brk(Map run,Map q,String st){final node=run['node'] as String?;final yaw=(q['yaw'] as num).toDouble();final sx=(q['length'] as num)/4;final f=(q['from'] as List).cast<num>().map((v)=>v.toDouble()).toList();final rise=((q['to'] as List)[1] as num)-f[1];
  if(run['kind']=='parapet'){final a=yaw*math.pi/180;final fr=(q['front'] as List).cast<num>();for(final (k,(p,al,o)) in [('loose_concrete_0',1.0,0.9),('loose_concrete_1',2.3,1.5),('loose_concrete_2',1.7,0.5),('loose_concrete_2',2.8,0.7),('loose_concrete_1',0.2,1.7)].indexed){final n0=find(g.node,'railpiece_$p')!;final n=n0.mesh!=null?n0:n0.children.firstWhere((c)=>c.mesh!=null);s.root.add(Node(mesh:n.mesh,material:n.material,position:Vector3(f[0]+math.cos(a)*al+fr[0]*o,f[1]+(p.endsWith('0')?0.22:p.endsWith('1')?0.2:0.12)-(o>1?0.0:0.0),f[2]-math.sin(a)*al+fr[2]*o),rotation:Quaternion.axisAngle(Vector3(0,1,0),k*1.3)));}gone(q['node'],q['triangles']);put('parapet_broken',f,yaw,sx:sx,rise:rise.toDouble());return;}
  if(run['kind']=='concrete'){gone(node!,q['triangles']);put(st=='torn'?'concrete_ends':'concrete_shifted',f,yaw,sx:sx,rise:rise.toDouble());
   if(st=='torn'){final n0=find(g.node,'railpiece_loose_wall')!;final n=n0.mesh!=null?n0:n0.children.firstWhere((c)=>c.mesh!=null);final a=yaw*math.pi/180;final fr=(q['front'] as List).cast<num>();s.root.add(Node(mesh:n.mesh,material:n.material,position:Vector3(f[0]+math.cos(a)*2.4-fr[0]*2.1,f[1]+0.32,f[2]-math.sin(a)*2.4-fr[2]*2.1),rotation:Quaternion.axisAngle(Vector3(0,1,0),a+0.5)));}return;}
  if(run['kind']=='fence'){gone(node!,q['triangles']);for(final p in q['posts']){if(p['middle']!=true)continue;gone(node,p['triangles']);put('fence_post_stub',(p['at'] as List).cast<num>().map((v)=>v.toDouble()).toList(),yaw);}put('fence_broken',f,yaw,sx:sx,rise:rise.toDouble());
   for(final (pc,al,bk,h) in [('loose_fence_rail',1.6,0.9,0.06),('loose_fence_rail',2.4,1.6,0.06),('loose_fence_post',3.0,1.0,0.06)]){final n0=find(g.node,'railpiece_$pc')!;final n=n0.mesh!=null?n0:n0.children.firstWhere((c)=>c.mesh!=null);final a=yaw*math.pi/180;final fr=(q['front'] as List).cast<num>();s.root.add(Node(mesh:n.mesh,material:n.material,position:Vector3(f[0]+math.cos(a)*al-fr[0]*bk,f[1]+h-0.0,f[2]-math.sin(a)*al-fr[2]*bk),rotation:Quaternion.axisAngle(Vector3(0,1,0),a+al*2)*(pc.endsWith('post')?Quaternion.axisAngle(Vector3(1,0,0),1.55):Quaternion.axisAngle(Vector3(1,0,0),1.5))));}return;}
  gone(node!,q['triangles']);
  for(final p in q['posts']){if(st!='gone'&&p['middle']!=true)continue;gone(node,p['triangles']);final at=(p['at'] as List).cast<num>().map((v)=>v.toDouble()).toList();st=='bent'?put('post_bent',at,yaw,sy:(p['height'] as num).toDouble()):put('post_stub',at,yaw);}
  if(st!='gone')put(st,f,yaw,sx:sx,rise:rise.toDouble());
  void lie(String piece,double along,double back,double turn,double h){final n0=find(g.node,'railpiece_$piece')!;final n=n0.mesh!=null?n0:n0.children.firstWhere((c)=>c.mesh!=null);final a=yaw*math.pi/180;final fr=(q['front'] as List).cast<num>();
   final flat=piece=='loose_concrete_0'||piece=='loose_concrete_1'||piece=='loose_concrete_2';
   s.root.add(Node(mesh:n.mesh,material:n.material,position:Vector3(f[0]+math.cos(a)*along-fr[0]*back,h,f[2]-math.sin(a)*along-fr[2]*back),rotation:Quaternion.axisAngle(Vector3(0,1,0),a+turn)*(flat?Quaternion.identity():Quaternion.axisAngle(Vector3(1,0,0),1.45))));}
  if(st=='torn'){lie('loose_rail',2.2,1.9,0.5,f[1]+0.08);lie('loose_post',1.3,2.4,1.1,f[1]+0.06);}
  if(st!='bent')for(final w in (q['parapet'] as List?)??[]){gone(w['node'],w['triangles']);put('parapet_broken',[f[0]-(q['front'][0] as num)*0.3,f[1],f[2]-(q['front'][2] as num)*0.3],yaw,sx:sx,rise:rise.toDouble());}
 }
 final runs=rr['runs'] as List;
 final targets=<(Map,Map)>[];
 void three(Map run,int at){final q=(run['sections'] as List);final par=run['kind']=='parapet';for(final (k,st) in (par?['torn']:['bent','torn','gone']).indexed){final j=par?at+2:at+k*2;if(j<q.length)brk(run,q[j],st);}targets.add((run,q[math.min(at+2,q.length-1)]));}
 for(final kd in ['concrete','fence','guardrail']){final r=runs.firstWhere((r)=>r['kind']==kd&&(r['sections'] as List).length>6);final q=r['sections'] as List;if(kd=='concrete'){brk(r,q[3],'torn');brk(r,q[5],'bent');targets.add((r,q[4]));}else if(kd=='fence'){brk(r,q[3],'torn');targets.add((r,q[3]));}else{three(r,1);}}
 hide.forEach((name,ts){final n0=find(g.node,name)!;final n=n0.mesh!=null?n0:n0.children.firstWhere((c)=>c.mesh!=null);final e=n.mesh!;final ix=<int>[];for(var t=0;t<e.indices.length~/3;t++){if(!ts.contains(t))ix.addAll(e.indices.sublist(t*3,t*3+3));}
  n.mesh=Mesh(positions:e.positions,normals:e.normals,uvs:e.uvs,indices:Uint32List.fromList(ix),colors:e.colors);});
 for(final (k,(run,q)) in targets.indexed){final f=(q['from'] as List).cast<num>(),t=(q['to'] as List).cast<num>();final fr=(q['front'] as List).cast<num>();
  for(final (w,side) in [('road',1.0),('out',-1.0)]){
  final m=Vector3((f[0]+t[0])/2,(f[1]+t[1])/2+0.4,(f[2]+t[2])/2);final n=Vector3(fr[0]*1.0,0,fr[2]*1.0)*side;final along=Vector3(n.z,0,-n.x);
  final c=m+n*(targets.length>1?4.6:5.6)+along*2.6+Vector3(0,1.7,0);final v=c-m;
  final cam=Camera(position:c,yaw:math.atan2(v.x,v.z),pitch:-math.atan2(v.y,math.sqrt(v.x*v.x+v.z*v.z)));
  final img=await GpuRenderer().renderImage(s,cam,RenderOptions.clean,width:1000,height:600);
  File('${Platform.environment['OUT']}_${k}_$w.png').writeAsBytesSync((await img.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
 }}catch(e,t){print('FAIL $e $t');}});},timeout:const Timeout(Duration(minutes:6)));}

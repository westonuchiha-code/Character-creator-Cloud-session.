import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../tool/scrap_pile.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized(); setUpAll(GpuRenderer.prepare);
 test('c',()async{
  final rec=ui.PictureRecorder(); final cv=ui.Canvas(rec); final r=GpuRenderer(); const w=200.0; 
  for(final (row,(b,st)) in [('hotHatch',DamageStage.damaged),('keiVan',DamageStage.wrecked),('roadster',DamageStage.beatUp),('kei4x4',DamageStage.wrecked)].indexed){
   final c=ScrapCar(0,b,0xFFE0508C,st,'A1');
   final ids={for(final p in c.model.pieces) if(p.damagePart!=null&&RegExp(r'^(door|bonnet|boot|bumper|wing.front)').hasMatch(p.damagePart!)) p.damagePart!}.take(8).toList();
   for(final light in [false,true]){
   for(final (i,id) in ids.indexed){ var p=c.group(id); if(p==null) continue; if(light)p=p.lighter(0.04); print('L $b $id ${p.count}');
    final sc=Scene(sky:0xFF9FC4DE,ambient:0xFFA0A0A8,sunDirection:Vector3(-0.5,-1,-0.45));
    for(final MapEntry(key:s,value:(q,u)) in p.tris.entries){ final n=<double>[]; for(var t=0;t<q.length;t+=9){final a=Vector3(q[t],q[t+1],q[t+2]);final f=(Vector3(q[t+3],q[t+4],q[t+5])-a).cross(Vector3(q[t+6],q[t+7],q[t+8])-a);if(f.length>1e-12)f.normalize();for(var k=0;k<3;k++)n.addAll([f.x,f.y,f.z]);}
     sc.root.add(Node(mesh:Mesh(positions:Float32List.fromList(q),normals:Float32List.fromList(n),uvs:Float32List.fromList(u),indices:Uint32List.fromList([for(var k=0;k<q.length~/3;k++)k])),material:Surface(texture:await imageFromArgb(s.page,s.size,s.size),fogged:false,doubleSided:true)));}
    final cam=Camera(yaw:id.contains('left')?math.pi+0.6:id.contains('rear')||id=='boot'?-2.2:0.6,pitch:-0.5,fov:24,near:0.05); cam.position=Vector3.zero()-cam.forward*(2.0/2/math.tan(12*math.pi/180));
    cv.drawImage(await r.renderImage(sc,cam,RenderOptions.clean,width:200,height:200),ui.Offset(i*w,(row*2+(light?1:0))*w),ui.Paint());
   }}}
  final im=await rec.endRecording().toImage(1600,1600);
  File('/tmp/claude-0/s/106461917821/scratchpad/cat.png').writeAsBytesSync((await im.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
 });}

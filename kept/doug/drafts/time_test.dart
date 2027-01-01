import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();setUpAll(GpuRenderer.prepare);
test('t',()async{
 final d=junkyardSample; final sw=Stopwatch()..start(); final m=buildRoomModel(d); final b=sw.elapsedMilliseconds;
 sw.reset(); final v=await instantiateRoom(m); print('T build $b ms, open ${sw.elapsedMilliseconds} ms');
 final g=exportRoomGlb(d); print('T file ${(g.length/1e6).toStringAsFixed(2)} MB');
 var tris=0; void w(Node n){tris+=n.mesh?.triangleCount??0;n.children.forEach(w);} w(v.root); print('T yard $tris triangles');
 for(final (name,r) in [('classic',Renderer()),('gpu',GpuRenderer())]){
  final t=<double>[];
  for(var i=0;i<48;i++){final cam=Camera(yaw:i*math.pi/8,pitch:-0.15,fov:60,near:0.1); cam.position=Vector3(0,3,0)-cam.forward*22; final sc=Scene(sky:0xFF9FC4DE,fogNear:150,fogFar:200)..root.add(v.root); v.cutaway(cam.forward);
   final s=Stopwatch()..start(); final im=await r.renderImage(sc,cam,RenderOptions.clean,width:640,height:480); await im.toByteData(); if(i>=16)t.add(s.elapsedMicroseconds/1000); im.dispose(); sc.root.children.clear();}
  t.sort(); print('T $name median ${t[t.length~/2].toStringAsFixed(1)} ms, worst ${t.last.toStringAsFixed(1)}');}
},timeout:const Timeout(Duration(minutes:4)));}

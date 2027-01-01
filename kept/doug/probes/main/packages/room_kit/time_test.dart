import 'dart:io';
import 'dart:math' as math;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void _say(Object o)=>File(Platform.environment['OUT']!).writeAsStringSync('$o\n',mode:FileMode.append,flush:true);
void main(){TestWidgetsFlutterBinding.ensureInitialized();setUpAll(GpuRenderer.prepare);
test('t',()async{
 Future<void> time(String what,RoomDesign d,List<(String,dynamic)> rs,double far)async{
 final sw=Stopwatch()..start(); final m=buildRoomModel(d); final b=sw.elapsedMilliseconds; sw.reset(); final v=await instantiateRoom(m); final o=sw.elapsedMilliseconds;
 var tris=0; void w(Node n){tris+=n.mesh?.triangleCount??0;n.children.forEach(w);} w(v.root);
 final g=exportRoomGlb(d); _say('$what: build $b ms, open $o ms, file ${(g.length/1e6).toStringAsFixed(2)} MB, $tris triangles');
 for(final (name,r) in rs){
  final t=<double>[];
  for(var i=0;i<20;i++){final cam=Camera(yaw:i*math.pi/4,pitch:-0.15,fov:60,near:0.1); cam.position=Vector3(0,3,0)-cam.forward*far; final sc=Scene(sky:0xFF9FC4DE,fogNear:150,fogFar:200)..root.add(v.root); v.cutaway(cam.forward);
   final s=Stopwatch()..start(); final im=await r.renderImage(sc,cam,RenderOptions.clean,width:640,height:480); await im.toByteData(); if(i>=4)t.add(s.elapsedMicroseconds/1000); im.dispose(); sc.root.children.clear();}
  t.sort(); _say('  $name frame: median ${t[t.length~/2].toStringAsFixed(1)} ms, worst ${t.last.toStringAsFixed(1)}');}}
 var d=const RoomDesign(name:'h',width:112,depth:64,floor:'phDirt',outdoor:true);
 for(var i=0;i<6;i++){for(final (id,z) in [('spHeapBig',8),('spHeap',36)]){final way=[null,'grape','rusted','cobalt'][i%4]; final (n,why)=placeObject(d,id,1+i*18,z,0,from:PlacedObject(id:'',type:id,x:0,z:0,colourway:way)); if(n==null)_say('no $why');else d=n;}}
 await time('12 heaps',d,[('classic',Renderer()),('gpu',GpuRenderer())],24);
 await time('scrapyard',junkyardSample,[('gpu',GpuRenderer())],22);
},timeout:const Timeout(Duration(minutes:6)));}

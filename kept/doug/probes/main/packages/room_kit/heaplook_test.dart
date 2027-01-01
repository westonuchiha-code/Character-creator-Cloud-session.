import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){ TestWidgetsFlutterBinding.ensureInitialized(); setUpAll(GpuRenderer.prepare);
 test('h',()async{
  const w=1100.0,h=800.0; final rec=ui.PictureRecorder(); final cv=ui.Canvas(rec); final r=GpuRenderer();
  final way=Platform.environment['WAY'];
  for(final (row,(id,span,ht)) in [('spHeap',5.2,1.0),('spHeapBig',10.6,2.0)].indexed){
   var d=const RoomDesign(name:'x',width:48,depth:48,floor:'phDirt',outdoor:true,sky:0xFF9FC4DE);
   final t=roomObjectType(id)!;
   final (n,why)=placeObject(d,id,24-t.w~/2,24-t.d~/2,0,from:PlacedObject(id:'',type:id,x:0,z:0,colourway:way)); if(why!=null)print('L $why'); d=n!;
   final v=await instantiateRoom(buildRoomModel(d));
   for(final (i,yaw) in [0.7,3.7].indexed){
    final sc=Scene(sky:0xFF9FC4DE,fogNear:150,fogFar:200,ambient:0xFF8890A0,sunDirection:Vector3(-0.5,-1,-0.45))..root.add(v.root);
    final cam=Camera(yaw:yaw,pitch:-0.28,fov:24,near:0.3); cam.position=Vector3(0,ht,0)-cam.forward*(span/2/math.tan(12*math.pi/180));
    v.cutaway(cam.forward);
    cv.drawImage(await r.renderImage(sc,cam,RenderOptions.clean,width:w.round(),height:h.round()),ui.Offset(i*w,row*h),ui.Paint());
    sc.root.children.clear();
   }}
  final im=await rec.endRecording().toImage((w*2).round(),(h*2).round());
  File(Platform.environment['PIC']!).writeAsBytesSync((await im.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
 });}

import 'dart:io'; import 'dart:math' as math; import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:export_assets/people.dart';
import 'package:engine3d/engine3d.dart'; import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){test('h',() async{ expect(await GpuRenderer.prepare(), isTrue);
 final rec=ui.PictureRecorder(); final c=ui.Canvas(rec);
 final heads=[1,3,4,6,8,9,11,12,14,17];
 for(final (i,h) in heads.indexed){
  final n=(await loadGltfModel(realisticGlbJob((rivalSister(head:h).toJson(),const [],false,512)),name:'w')).node; hangArms(n,9);
  final s=Scene(sky:0xFF3A3E42,ambient:0xFF7A7A7C,sunDirection:Vector3(-0.4,-0.7,-0.6),sunColor:0xFF77736A,fogNear:200,fogFar:400)..root.add(n);
  for(final (row,(y,dist)) in [(1.5,1.0),(0.85,3.2)].indexed){
   final cam=Camera(yaw:0.3,pitch:-0.03,fov:35,near:0.05); cam.position=Vector3(0,y,0)-cam.forward*dist;
   late ui.Image im; for(var k=0;k<2;k++){ im=await GpuRenderer().renderImage(s,cam,RenderOptions.clean,width:300,height:row==0?300:460);}
   c.drawImage(im,ui.Offset(i*304.0,row*304.0),ui.Paint());}
 }
 final im=await rec.endRecording().toImage(304*heads.length,764);
 File('$_o/heads.png').writeAsBytesSync((await im.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
},timeout:const Timeout(Duration(minutes:4)));}
const _o='/tmp/claude-0/s/592422551017/scratchpad';

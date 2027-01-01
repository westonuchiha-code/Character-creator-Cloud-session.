import 'dart:io';import 'dart:math' as math;import 'dart:ui' as ui;
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();test('x',() async {await TestWidgetsFlutterBinding.instance.runAsync(() async {
 await GpuRenderer.prepare();
 final d=withTimeOfDay(roomSamples.firstWhere((d)=>d.name=='Town streets'),DayTime.night).copyWith(wet:1);
 final m=buildRoomModel(d,look:FacetLook.clean,allLooks:true);
 final g=await loadGltfModel(exportRoomGlb(d,look:FacetLook.clean));
 final s=Scene(sky:d.sky,ambient:0xFFFFFFFF,sunColor:0xFF000000,fogNear:200,fogFar:300)..root.add(g.node);
 final ls=[for(final l in m.lights)if(l.position.y>3)l];
 for(final (k,(i,a,dist,h)) in [(0,0.6,4.5,2.0),(2,-2.4,4.5,2.0),(3,2.2,9.0,3.0)].indexed){
  final l=ls[i%ls.length];final o=d.objects.firstWhere((o)=>o.id==l.objectId);final (x,y,z,_)=objectPlacement(d,o);
  final c=Vector3(x+math.sin(a)*dist,y+h,z+math.cos(a)*dist);
  final cam=Camera(position:c,yaw:a,pitch:-math.atan(h/dist));
  final img=await GpuRenderer().renderImage(s,cam,RenderOptions.clean,width:900,height:600);
  File('${Platform.environment['OUT']}_$k.png').writeAsBytesSync((await img.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
 }});},timeout:const Timeout(Duration(minutes:6)));}

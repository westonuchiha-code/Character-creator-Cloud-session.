import 'dart:io';import 'dart:ui' as ui;
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/street_merge.dart';
// drawn from the exported files, before and after.
void main(){TestWidgetsFlutterBinding.ensureInitialized();test('x',() async {await TestWidgetsFlutterBinding.instance.runAsync(() async {
 await GpuRenderer.prepare();print('Z gpu ${GpuRenderer.available}');
 final out=Platform.environment['OUT']!;
 for(final (n,t,wet,x,y,z,yaw,p) in [('Town streets',DayTime.night,1.0,0.0,1.7,-8.0,0.0,-0.1),('Town streets',DayTime.day,0.0,0.0,2.2,-8.0,0.0,-0.2),('Town streets',DayTime.dusk,1.0,3.0,6.0,-35.0,0.6,-0.5),('Interchange',DayTime.night,1.0,10.0,8.0,20.0,0.5,-0.4)]){
  final d=withTimeOfDay(roomSamples.firstWhere((d)=>d.name==n),t).copyWith(wet:wet);
  final m=buildRoomModel(d,look:FacetLook.clean,allLooks:true);
  for(final (tag,q) in [('was',m),('now',mergeStreets(m))]){
   final g=await loadGltfModel(exportRoomModelGlb(q,look:FacetLook.clean));
   final (a,su)=outdoorLight(d);
   final s=Scene(sky:d.sky,ambient:0xFFFFFFFF,sunColor:0xFF000000,fogNear:200,fogFar:300)..root.add(g.node);
   final cam=Camera(position:Vector3(x,y,z),yaw:yaw,pitch:p);
   final img=await GpuRenderer().renderImage(s,cam,RenderOptions.clean,width:800,height:600);
   File('$out/${n.replaceAll(' ','')}_${t.name}_$tag.png').writeAsBytesSync((await img.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
  }}
 });},timeout:const Timeout(Duration(minutes:6)));}

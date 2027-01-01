import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/street_merge.dart';
void main(){test('x',(){
 for(final (n,on) in [('Town streets',true),('Interchange',true),('Road network',true),('The town street',true),('The desert road',true),('Cedar pass',true)]){
  final d=roomSamples.firstWhere((d)=>d.name==n).copyWith(wet:1);
  final net=streetNetOf(d);var len=0.0;for(var i=0;i<net.streets.length;i++){len+=net.length(i);}
  final m=buildRoomModel(d,look:FacetLook.clean,allLooks:true);final q=mergeStreets(m);
  int c(RoomModel m)=>m.root.children.where((p)=>p.mesh!=null&&p.extras['street']!=null).fold(0,(s,p)=>s+p.mesh!.triangleCount);
  final a=exportRoomModelGlb(m,look:FacetLook.clean).length,b=exportRoomModelGlb(q,look:FacetLook.clean).length;
  print('Z $n ${len.round()} m: ${c(m)} -> ${c(q)}, a metre ${(c(m)/len).round()} -> ${(c(q)/len).round()}; file ${a~/1024} -> ${b~/1024} KB');}
},timeout:const Timeout(Duration(minutes:6)));}

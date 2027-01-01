import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/street_merge.dart';
void main(){test('x',(){
 for(final n in ['Cedar pass','Road network','Interchange']){
  final d=roomSamples.firstWhere((d)=>d.name==n);
  final m=buildRoomModel(d,look:FacetLook.clean,allLooks:true);
  for(final v in [0,1,2]){ probe=v; final q=mergeStreets(m);
  print('Z $n $v ${[for(final p in q.root.children)if(p.mesh!=null&&p.extras['street']!=null&&p.layer<0)p.mesh!.triangleCount].fold(0,(a,b)=>a+b)}');}}
},timeout:const Timeout(Duration(minutes:6)));}

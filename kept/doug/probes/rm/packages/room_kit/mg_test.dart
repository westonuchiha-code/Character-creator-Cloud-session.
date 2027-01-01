import 'dart:typed_data';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){test('x',(){
const g=RoomDesign(name:'W',width:360,depth:360,floor:'phGrass',outdoor:true);
for(final look in FacetLook.values){
final d=g.copyWith(terrain:()=>RoomTerrain.flat(g),objects:[for(final (k,o) in townStreetsSample.objects.where((o)=>!o.type.startsWith('sfLamp')).indexed) o.copyWith(x:20+k*12,z:200)]);
final f=<String,Uint8List>{};
final m=exportRoomWorld(d,tileSize:96,look:look,merge:false,only:null,write:(p,b)=>f[p]=b,read:(p)=>f[p]!);
print('$look ${d.widthM} ${d.objects.length}');
for(final t in (m['tiles'] as List).cast<Map>()){final j=glbJson(f[t['file']]!);final ns=(j['nodes'] as List).cast<Map>();if(!ns.any((n)=>(n['name'] as String).startsWith('obj_')))continue;
print('${t['id']} merged ${(glbJson(worldTileMerged(f[t['file']]!))['nodes'] as List).where((n)=>(n['name'] as String).startsWith('merged_')).length}');
for(final n in ns.take(14)){final ms=n['mesh']==null?null:(j['materials'] as List)[(((j['meshes'] as List)[n['mesh']] as Map)['primitives'] as List).first['material']];print(' ${n['name']} mat ${ms?['name']} alpha ${ms?['alphaMode']} x ${(n['extras'] as Map?)?.keys.take(8).toList()} mx ${ms?['extras']}');}
break;}
}});}

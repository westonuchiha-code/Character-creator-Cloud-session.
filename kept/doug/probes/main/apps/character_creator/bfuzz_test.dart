import 'dart:convert'; import 'dart:math'; import 'dart:typed_data';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){ test('b',(){
 final r=Random(const int.fromEnvironment('SEED')); T p<T>(List<T> l)=>l[r.nextInt(l.length)]; bool b()=>r.nextBool();
 final sw=Stopwatch()..start(); var n=0; final bad=<String>[]; final sizes=<int>[];
 final bases=[townStreetsSample,roadSample,interchangeSample,trackSample,yardSample,townEdgeSample];
 while(sw.elapsed.inSeconds<const int.fromEnvironment('SECS',defaultValue:80)){ n++;
  final t0=sw.elapsedMilliseconds; try {
  final base=p(bases);
  var d=base.copyWith(objects: base.objects.take(r.nextInt(8)).toList(), buildings:[for(var i=0;i<1+r.nextInt(3);i++) AreaBuilding(id:'b$i',x:r.nextInt(base.width),z:r.nextInt(base.depth),width:4+r.nextInt(40),depth:4+r.nextInt(40),facing:p(BuildingFacing.values),form:p(BuildingForm.values),floors:1+r.nextInt(8),storey:2.4+r.nextDouble()*2,ground:p(GroundFloor.values),upper:p(UpperFloors.values),roof:p(BuildingRoof.values),wall:p(WallFinish.values),roofFinish:p(RoofFinish.values),shutter:p(ShutterState.values),sign:b(),stairs:b(),clutter:b(),arches:b(),deck:b(),beams:b(),lit:b(),awning:b(),acUnits:b(),fireEscape:b(),breakWalls:p(BreakWalls.values),screen:b(),timbered:b(),roofStairs:b(),corners:b(),crown:b(),paving:r.nextInt(3).toDouble(),pavingFront:b(),units:1+r.nextInt(4))]);
  d=repairRoom(d); final id='$n ${d.name}';
  if (jsonEncode(repairRoom(d).toJson())!=jsonEncode(d.toJson())) bad.add('$id: repair not steady');
  final back=RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
  if (jsonEncode(back!.toJson())!=jsonEncode(d.toJson())) bad.add('$id: json differs');
  final g=roomGlbJob((d.toJson(),r.nextInt(2))); sizes.add(g.length);
  final v=ByteData.sublistView(g); final jl=v.getUint32(12,Endian.little); final j=jsonDecode(utf8.decode(g.sublist(20,20+jl))) as Map; final bin=20+jl+8;
  final bv=j['bufferViews'] as List, acc=j['accessors'] as List;
  for (final (i,a) in acc.indexed){ if(a['bufferView']==null) continue; final w=bv[a['bufferView']]; final off=bin+((w['byteOffset']??0) as int)+((a['byteOffset']??0) as int);
   final c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]!; if(a['componentType']==5126 && w['byteStride']==null) for(var k=0;k<a['count']*c;k++){ if(!v.getFloat32(off+k*4,Endian.little).isFinite){bad.add('$id: NaN accessor $i');break;} } }
  for (final m in j['meshes'] as List) for (final q in m['primitives'] as List){ if(q['indices']==null) continue; final a=acc[q['indices']], pos=acc[q['attributes']['POSITION']]; final w=bv[a['bufferView']]; final off=bin+((w['byteOffset']??0) as int)+((a['byteOffset']??0) as int); final two=a['componentType']==5123; for(var k=0;k<a['count'];k++){ final x=two?v.getUint16(off+k*2,Endian.little):v.getUint32(off+k*4,Endian.little); if(x>=pos['count']){bad.add('$id: index');break;} } }
  for (final im in (j['images'] as List? ?? [])) if(im['bufferView']==null) bad.add('$id: picture missing');
  if(sw.elapsedMilliseconds-t0>15000) print('SLOW $id ${sw.elapsedMilliseconds-t0} ${d.buildings.length}');  } catch(e,st){ bad.add('$n threw $e ${st.toString().split('\n').take(4).join(' | ')}'); }
 }
 print('N $n bad ${bad.length} size ${sizes.reduce(max)}'); for(final x in bad.take(15)) print('BAD $x');
},timeout:Timeout.none);}

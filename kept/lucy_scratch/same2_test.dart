import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
int h(List<int> b){var x=0xcbf29ce4;for(final v in b){x=((x^v)*0x01000193)&0xffffffffffff;}return x;}
void main(){test('same',(){
  final out=StringBuffer();final seen=<String>{};
  for(final d in [...roomSamples,...battlePlaces,...jrpgRooms,...showcaseRooms]){
    if(!d.outdoor||!seen.add(d.name))continue;
    final b=exportRoomGlb(d); final j=glbJson(b);
    final n=[for(final m in j['materials']! as List) if('${(m as Map)['name']}'.startsWith('terrain:')) 1].length;
    var g=0; for(var x=0.5;x<d.width;x+=1.5)for(var z=0.5;z<d.depth;z+=1.5){ g=(g*31+(landAtGrid(d,x,z)*1e6).round())&0xffffffffffff; }
    out.writeln('${d.name}|land $g|borders ${n>0}|$n|${b.length}|${h(b)}');
  }
  File(const String.fromEnvironment('TO')).writeAsStringSync('$out');
},timeout:Timeout.none);}

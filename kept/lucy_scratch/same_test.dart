import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
int h(List<int> b){var x=0xcbf29ce4;for(final v in b){x=((x^v)*0x01000193)&0xffffffffffff;}return x;}
void main(){test('same',(){
  final out=StringBuffer();final seen=<String>{};
  for(final d in [...roomSamples,...battlePlaces,...jrpgRooms,...showcaseRooms]){
    if(!d.outdoor||!seen.add(d.name))continue;
    final b=exportRoomGlb(d);
    out.writeln('${d.name}|${d.terrain!=null}|${d.waters.length}|${d.streets.length}|${d.buildings.length}|${b.length}|${h(b)}');
  }
  File(const String.fromEnvironment('TO')).writeAsStringSync('$out');
},timeout:Timeout.none);}

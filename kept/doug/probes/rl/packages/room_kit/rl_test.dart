import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){test('x',(){for(final d in roomSamples){if(!d.outdoor||d.streets.every((s)=>s.rails==StreetRails.none))continue;final net=streetNetOf(d);
 for(var i=0;i<net.streets.length;i++){final r=streetRails(d,net,i);if(r.isNotEmpty)print('${d.name} ${net.streets[i].id} bridges ${net.bridges(i)} ${[for(final x in r)'${x.right?'R':'L'}${x.points.first.$1.toStringAsFixed(1)}-${x.points.last.$1.toStringAsFixed(1)}']}');}}});}

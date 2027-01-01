import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/street_merge.dart';
void main(){test('x',(){for(final d in roomSamples){if(d.streets.isEmpty)continue;final m=buildRoomModel(d,allLooks:true);
final w=Stopwatch()..start();final q=mergeStreets(m);final ms=w.elapsedMilliseconds;
String c(RoomModel m){final o=<String>[];var s=0;for(final p in m.root.children){if(p.mesh==null||p.extras['street']==null)continue;s+=p.mesh!.triangleCount;o.add('${p.name.replaceAll('street_','')} ${p.mesh!.triangleCount}');}return '$s: ${o.join(', ')}';}
print('Z ${d.name} ${ms}ms\nZ   ${c(m)}\nZ   ${c(q)}');}},timeout:const Timeout(Duration(minutes:5)));}

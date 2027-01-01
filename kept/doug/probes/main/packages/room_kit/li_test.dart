import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){test('x',(){for(final d in roomSamples){if(d.streets.isEmpty)continue;final m=buildRoomModel(d,allLooks:true);
var tot=0,far=0;void walk(RoomPart p){final e=p.mesh;if(e!=null&&p.name.startsWith('street_')&&!p.name.endsWith('_shine')){for(var i=0;i<e.indices.length;i+=3){tot++;final v=e.indices[i]*3;final x=e.positions[v],z=e.positions[v+2];
var near=false;for(final l in m.lights){final r=math.max(l.tag.range,math.min(l.tag.range,15.0)*0.36*4*2.45);if(math.sqrt(math.pow(x-l.position.x,2)+math.pow(z-l.position.z,2))<r+1){near=true;break;}}if(!near)far++;}}for(final c in p.children)walk(c);}
walk(m.root);print('Z ${d.name}: ${m.lights.length} lights, street tris $tot, clear of lights $far, time ${d.time}');}},timeout:const Timeout(Duration(minutes:3)));}

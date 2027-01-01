import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/street_merge.dart';
void main(){test('x',(){for(final n in ['Road network','Cedar pass','Town streets']){final d=withTimeOfDay(roomSamples.firstWhere((d)=>d.name==n),DayTime.night);
final w=Stopwatch()..start();int l(){final x=w.elapsedMilliseconds;w.reset();return x;}
final m=buildRoomModel(d,look:FacetLook.clean,allLooks:true);final a=l();exportRoomModelGlb(m,look:FacetLook.clean);final b=l();
final ms=[for(final t in DayTime.values)buildRoomModel(withTimeOfDay(d,t),allLooks:true)];final c=l();planStreets([...ms,ms[0]]);final e=l();
print('Z $n build $a export $b five builds $c plan $e');}},timeout:const Timeout(Duration(minutes:5)));}

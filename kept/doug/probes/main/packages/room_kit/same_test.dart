import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();test('x',(){
 final o=Platform.environment['OUT']!; Directory(o).createSync(recursive:true);
 final e=junkyardSample.copyWith(objects:const []); final f=e.fenceRuns.first;
 final w=Stopwatch()..start();
 File('$o/yard.glb').writeAsBytesSync(exportRoomGlb(e)); File('$o/time').writeAsStringSync('yard ${w.elapsedMilliseconds}');
 for(final k in FenceKind.values){ for(final flat in [false,true]){ final way=roomColourwaysProbe(k.object);
  var d=RoomDesign(name:'f',width:128,depth:128,floor:'phDirt',outdoor:true);
  if(!flat)d=d.copyWith(terrain:()=>e.terrain);
  d=d.copyWith(fenceRuns:[RoomFence(id:'fence1',kind:k,points:const [(4,4),(30,4),(30,30),(9,33)],gate:true),RoomFence(id:'fence10',kind:k,points:const [(8,12),(24,12)],colourway:way)]);
  File('$o/${k.name}_$flat.glb').writeAsBytesSync(exportRoomGlb(d)); }}
},timeout:const Timeout(Duration(minutes:9)));}
String? roomColourwaysProbe(String id){final c=colourwaysOf(roomObjectType(id)!); return c.isEmpty?null:c.first.id;}

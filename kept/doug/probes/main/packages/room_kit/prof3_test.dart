import 'package:character_kit/facet.dart' show argbToPng;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/colourways.dart';
import 'package:engine3d/engine3d.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();test('x',(){
 final w=Stopwatch()..start(); void lap(String s){print('Q $s ${w.elapsedMilliseconds}');w.reset();}
 final ids=roomTextures.keys.where((k)=>k.startsWith('sp_')).toList(); lap('list');
 var n=0; for(final i in ids)n+=roomTextures[i]!.pixels.length; lap('decode $n');
 final p=[for(final i in ids)paintedTexture(i,0xFF6A48C0)]; for(final i in p)roomTextures[i]!.pixels; lap('paint');
 for(final i in ids){final t=roomTextures[i]!; argbToPng(t.pixels,t.w,t.h);} lap('png');
 final (d,_)=placeObject(const RoomDesign(name:'y',width:32,depth:32,floor:'phDirt',outdoor:true),'spHeapBig',6,6,0);
 final m=buildRoomModel(d!); lap('build'); buildRoomModel(d); lap('build2'); 
});}

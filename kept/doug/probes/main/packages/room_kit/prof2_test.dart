import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();test('x',(){
 final w=Stopwatch()..start(); void lap(String s){File(Platform.environment['OUT']!).writeAsStringSync('$s ${w.elapsedMilliseconds}\n',mode:FileMode.append,flush:true);w.reset();}
 final d=junkyardSample; lap('design'); final j=d.toJson(); lap('keys ${j.keys.toList()}');
 const p=RoomDesign(name:'y',width:128,depth:128,floor:'phDirt',outdoor:true); buildRoomModel(p); lap('plain'); buildRoomModel(p); lap('plain again');
 for(final k in ['walls']){ if(['name','width','depth','floor','outdoor','terrain','wet','version','kind'].contains(k))continue; final m={...j}..remove(k); final RoomDesign r; try{r=RoomDesign.fromJson(m)!;}catch(_){continue;} w.reset(); if(k=='objects'){continue;} buildRoomModel(r.copyWith(objects:const [])); lap('without $k');}
},timeout:const Timeout(Duration(minutes:9)));}

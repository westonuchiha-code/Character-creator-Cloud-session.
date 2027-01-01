import 'dart:io';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();test('x',()async{
 final w=Stopwatch()..start(); void lap(String s){File(Platform.environment['OUT']!).writeAsStringSync('$s ${w.elapsedMilliseconds}\n',mode:FileMode.append,flush:true);w.reset();}
 final d=junkyardSample; lap('design'); final m=buildRoomModel(d); lap('build'); final m2=buildRoomModel(d); lap('build again');
 final g=exportRoomGlb(d); lap('export'); exportRoomGlb(d); lap('export again'); await loadGltf(g); lap('load');
},timeout:const Timeout(Duration(minutes:3)));}

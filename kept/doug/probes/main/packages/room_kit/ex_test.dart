import 'dart:io';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();
final o=Platform.environment['OUT']!;
for(final e in {'town_streets':townStreetsSample,'interchange':interchangeSample,'road_network':roadSample,'track_circuit':trackSample}.entries){
test(e.key,(){final w=Stopwatch()..start();final b=exportRoomGlb(e.value,look:FacetLook.clean);File('$o/${e.key}.glb').writeAsBytesSync(b);print('T ${e.key} ${w.elapsedMilliseconds} ms ${b.length}');},timeout:const Timeout(Duration(minutes:9)));}}

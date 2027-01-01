import 'dart:io';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:car_kit/car_kit.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();
final o=Platform.environment['OUT']!;
for(final d in CarKit.presets){test(d.body,(){File('$o/car_${d.body}.glb').writeAsBytesSync(exportCarGlb(buildCarModel(d),look:FacetLook.clean));},timeout:const Timeout(Duration(minutes:9)));}}

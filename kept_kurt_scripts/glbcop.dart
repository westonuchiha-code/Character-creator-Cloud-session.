import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){ TestWidgetsFlutterBinding.ensureInitialized(); test('x',() async {
 for (final t in weaponTypesOf(WeaponKind.brush)) for (final fe in weaponPartsOf(WeaponSlot.ferrule)) {
  final o=StringBuffer('G ${t.id}/${fe.id}');
  for (final f in weaponPartsOf(WeaponSlot.brushFace)) {
   final m = await loadGltfModel(exportGearGlb(WeaponDesign(t.id).withPart(f).withPart(fe))!, name:'x');
   final c = coplanarLayers(m.node); o.write('  ${f.id} ${(c.values.fold(0.0,(a,b)=>a+b)*1e4).toStringAsFixed(2)}');
   if (f.id=='none'||f.id=='sleepy') o.write(' ${c.keys.toList()}');
  }
  print(o);
 }}, timeout: Timeout.none);}

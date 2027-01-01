import 'package:character_creator/src/glb_moves.dart' show facetRig;import 'package:character_creator/src/moves/gear_moves.dart';import 'package:character_creator/src/moves/moves.dart';import 'package:character_creator/src/moves/rig.dart' show Character;import 'package:character_kit/facet.dart';import 'package:flutter_test/flutter_test.dart';import 'equip_fit_common.dart' show equipBases;
int _making(Character rig, double? big) {
  final sw = Stopwatch()..start();
  for (final id in weaponClassOf.keys) {
    if (weaponClass(id) == WeaponClass.unarmed) continue;
    if (big == null ? id.startsWith('vape') : !gearPlays(id, Loadout.vape)) continue;
    buildClip(big == null ? gearMove(moveById(id)!, sword: true) : gearMove(moveById(id)!, sword: true, loadout: Loadout.vape, bigRight: big), rig);
  }
  return sw.elapsedMicroseconds;
}
void main(){test('t',(){for(final (base,design) in equipBases){final model=FacetModel.holding(design.toSpec(),FacetLook.ps1,right:true,left:false);
Character holding(WeaponDesign d)=>facetRig(model,skinned:true,rightHand:buildWeaponModel(d));final sword=holding(const WeaponDesign('shortSword','steel'));_making(sword,null);final o=<String>[];
for(final d in [const WeaponDesign('skullBox'),const WeaponDesign('twinSlot','','',{},{'body.size':1.6}),const WeaponDesign('axeWand','','',{},{'body.size':2.2,'body.length':1.4})]){final wand=holding(d);final big=gearBigness(buildWeaponModel(d)!);_making(wand,big);final a=<int>[],b=<int>[];for(var i=0;i<3;i++){a.add(_making(sword,null));b.add(_making(wand,big));}a.sort();b.sort();o.add('${(b[1]/a[1]).toStringAsFixed(1)}/${b[1]~/1000}');}
print('G|$base|${o.join(' ')}');}},timeout:const Timeout(Duration(hours:1)));}

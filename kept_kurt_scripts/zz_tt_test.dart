import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
void main(){test('p',(){for(final bi in [1,7,10]){final (bn,d)=equipBases[bi];final model=FacetModel.holding(d.toSpec(),FacetLook.ps1,right:true,left:false);
for(final (wn,w) in [('steelPen',const WeaponDesign('steelPen')),('axe2.2',const WeaponDesign('axeWand','','',{}, {'body.size':2.2,'body.length':1.4}))]){final wm=buildWeaponModel(w)!;final rig=facetRig(model,skinned:true,rightHand:wm);final per=<String,int>{};var all=0;
for(final id in weaponClassOf.keys){if(weaponClass(id)==WeaponClass.unarmed||!gearPlays(id,Loadout.vape))continue;final m=gearMove(moveById(id)!,sword:true,loadout:Loadout.vape,bigRight:gearBigness(wm));final sw=Stopwatch()..start();buildClip(m,rig);per[id]=sw.elapsedMilliseconds;all+=sw.elapsedMilliseconds;}
final e=per.entries.toList()..sort((a,b)=>b.value-a.value);print('T|$bn|$wn|all $all ms|${e.take(6).map((x)=>'${x.key} ${x.value}').join(', ')}');}}},timeout:const Timeout(Duration(minutes:20)));}

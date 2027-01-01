
import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
void main(){test('s',(){for(final bi in [1,4,7]){final (bn,d)=equipBases[bi];final model=FacetModel.holding(d.toSpec(),FacetLook.ps1,right:true,left:false);
for(final wn in ['shortSword','greatSword']){final wm=buildWeaponModel(WeaponDesign(wn,'steel'));if(wm==null){print('none $wn');continue;}final rig=facetRig(model,skinned:true,rightHand:wm);
for(final id in weaponClassOf.keys){if(weaponClass(id)==WeaponClass.unarmed)continue;final m=gearMove(moveById(id)!,sword:true,bigRight:gearBigness(wm));final clip=buildClip(m,rig);final n=(m.duration*20).round();final b=StringBuffer('Q|$bn|$wn|$id');
for(var i=0;i<n;i++){restPose(rig);clip.apply(i/20);for(final j in ['upperArmR','handR']){final q=rig.joints[j]!.rotation;b.write('|${q.x.toStringAsFixed(4)},${q.y.toStringAsFixed(4)},${q.z.toStringAsFixed(4)},${q.w.toStringAsFixed(4)}');}}
print(b);}}}},timeout:const Timeout(Duration(hours:1)));}

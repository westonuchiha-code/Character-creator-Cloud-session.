import 'package:character_creator/src/glb_moves.dart' show facetRig, glbStand;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
import 'zz_meas_test.dart' as z;
void main(){test('p',(){for(final bi in const String.fromEnvironment('B').split(',').map(int.parse)){final (bn,d)=equipBases[bi];final model=FacetModel.holding(d.toSpec(),FacetLook.ps1,right:true,left:false);
for(final e in z.wands.entries){final wm=buildWeaponModel(e.value)!;final rig=facetRig(model,skinned:true,rightHand:wm);print('H|$bi|${e.key}|stand|${glbStand(model,wm)}');
for(final id in weaponClassOf.keys){if(weaponClass(id)==WeaponClass.unarmed||!gearPlays(id,Loadout.vape))continue;final m=gearMove(moveById(id)!,sword:true,loadout:Loadout.vape,bigRight:gearBigness(wm));final c=buildClip(m,rig);var h=7;for(final ch in c.channels){for(final b in ch.values.buffer.asUint32List()){h=(h*31+b)&0x3fffffffffff;}for(final b in ch.times.buffer.asUint32List()){h=(h*31+b)&0x3fffffffffff;}}print('H|$bi|${e.key}|$id|$h');}}}},timeout:const Timeout(Duration(hours:1)));}

import 'dart:math' as math;
import 'package:character_creator/src/glb_moves.dart' show facetRig;import 'package:character_creator/src/moves/gear_moves.dart';import 'package:character_creator/src/moves/moves.dart';import 'package:character_kit/facet.dart';import 'package:engine3d/engine3d.dart';import 'package:flutter_test/flutter_test.dart';import 'equip_fit_common.dart' show equipBases;import 'zz_meas_test.dart' as z;
void main(){test('t',(){
for(final (bn,d) in equipBases){final spec=d.toSpec();final model=FacetModel.holding(spec,FacetLook.ps1,right:true,left:false);
for(final wn in ['steelPen','skullBox','twin1.6','axe2.2']){final wm=buildWeaponModel(z.wands[wn]!)!;final rig=facetRig(model,skinned:true,rightHand:wm);
final m=gearMove(moveById('gearStance')!,sword:true,loadout:Loadout.vape,bigRight:gearBigness(wm));final c=buildClip(m,rig);final o=<int>[];
for(var t=0.5;t<m.duration;t+=0.5){restPose(rig);c.apply(t);final ws=<Node,Matrix4>{};rig.root.visit(Matrix4.identity(),(n,w)=>ws[n]=w.clone());final j=rig.joints;Vector3 at(String n)=>ws[j[n]!]!.getTranslation();
for(final v in [at('lowerArmR')-at('upperArmR'),at('handR')-at('lowerArmR')]){final u=v.normalized();o.addAll([for(final x in [u.x,u.y,u.z])(x*100).round()]);}}
print('G|$bn|$wn|${o.join(',')}');}}},timeout:const Timeout(Duration(hours:1)));}

import 'dart:math' as math;
import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
import 'zz_meas_test.dart' as z;
void main(){test('p',(){for(final bi in const String.fromEnvironment('B',defaultValue:'1,4,7,8,10').split(',').map(int.parse)){final (bn,d)=equipBases[bi];final spec=d.toSpec();final model=FacetModel.holding(spec,FacetLook.ps1,right:true,left:false);
for(final wn in const bool.hasEnvironment('W')?const String.fromEnvironment('W').split(','):['skullBox','skull1.6','axe1.6','axe2.2']){final wm=buildWeaponModel(z.wands[wn]!)!;final rig=facetRig(model,skinned:true);
rig.joints['handR']!.add(Node(name:'weapon ${wm.type.id}',mesh:wm.mesh)..position=swordGripOffset(spec)..rotation=Quaternion.axisAngle(Vector3(1,0,0),swordSeat)..scale=Vector3.all(weaponScale(spec)));
for(final id in weaponClassOf.keys){if(!const String.fromEnvironment('M',defaultValue:'').split(',').contains(id)&&const bool.hasEnvironment('M'))continue;if(weaponClass(id)==WeaponClass.unarmed||!gearPlays(id,Loadout.vape))continue;
final m=gearMove(moveById(id)!,sword:true,loadout:Loadout.vape,bigRight:gearBigness(wm));final clip=buildClip(m,rig);
final u=rig.joints['upperArmR']!,h=rig.joints['handR']!;Quaternion? pu,ph;var wu=0.0,wh=0.0,tu=0.0,th=0.0;final n=(m.duration*60).round();
double ang(Quaternion a,Quaternion b)=>2*math.acos((a.x*b.x+a.y*b.y+a.z*b.z+a.w*b.w).abs().clamp(0,1))*180/math.pi;
for(var i=0;i<n;i++){restPose(rig);clip.apply(i/60);final a=u.rotation.clone(),b=h.rotation.clone();if(pu!=null){final x=ang(a,pu),y=ang(b,ph!);if(x>wu){wu=x;tu=i/60;}if(y>wh){wh=y;th=i/60;}}pu=a;ph=b;}
if(const bool.hasEnvironment('TR')){Quaternion? q;for(var i=0;i<n;i++){restPose(rig);clip.apply(i/60);final a=u.rotation.clone();final t=i/60;if(q!=null&&t>=const int.fromEnvironment('T0')/100&&t<const int.fromEnvironment('T1')/100)print('TR $bn $wn $id ${t.toStringAsFixed(2)} ${ang(a,q).toStringAsFixed(1)} ${a.x.toStringAsFixed(2)} ${a.y.toStringAsFixed(2)} ${a.z.toStringAsFixed(2)} ${a.w.toStringAsFixed(2)}');q=a;}}print('P|$bn|$wn|$id|${wu.toStringAsFixed(1)}|${tu.toStringAsFixed(2)}|${wh.toStringAsFixed(1)}|${th.toStringAsFixed(2)}');}}}},timeout:const Timeout(Duration(hours:1)));}

import 'dart:math' as math;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;

const _id = String.fromEnvironment('ID', defaultValue: 'brushStaffSlam');
const _who = String.fromEnvironment('WHO', defaultValue: 'Small frame, small');
const _from = int.fromEnvironment('A', defaultValue: 17), _to = int.fromEnvironment('B', defaultValue: 27);
void main() => test('x', () {
  final d = equipBases.firstWhere((e) => e.$1 == _who).$2.withWeapon(WeaponCarry.rightHand, const WeaponDesign('mopStaff'));
  final m = buildModelJob((d.toJson(), FacetLook.ps1.index));
  final rig = facetRig(m, skinned: true, rightHand: buildWeaponModel(const WeaponDesign('mopStaff'))!);
  final clip = buildClip(gearMove(moveById(_id)!, loadout: Loadout.sword), rig);
  Quaternion? pl, pu, ph;
  double deg(Quaternion? a, Quaternion b) => a == null ? 0 : 2 * math.acos((a.x*b.x+a.y*b.y+a.z*b.z+a.w*b.w).abs().clamp(0.0,1.0))*180/math.pi;
  for (var i = _from; i <= _to; i++) {
    restPose(rig); clip.apply(i / 30);
    final w = <String, Matrix4>{};
    for (final c in rig.root.children) { c.visit(Matrix4.identity(), (n, x) { if (n.name.isNotEmpty) w[n.name] = x.clone(); }); }
    final s = w['upperArmL']!.getTranslation(), e = w['lowerArmL']!.getTranslation(), h = w['handL']!.getTranslation();
    final l = rig.joints['lowerArmL']!.rotation.clone(), u = rig.joints['upperArmL']!.rotation.clone(), hh = rig.joints['handL']!.rotation.clone();
    // roll (about y) of the fore arm and the hand
    double roll(Quaternion q) { var r = 2 * math.atan2(q.y, q.w) * 180 / math.pi; if (r > 180) r -= 360; if (r < -180) r += 360; return r; }
    String v(Vector3 p) => '${(p.x*1000).round()},${(p.y*1000).round()},${(p.z*1000).round()}';
    final bend = 180 - (s - e).normalized().angleTo((h - e).normalized()) * 180 / math.pi;
    final sh = (e - s).normalized(), fo = (h - e).normalized();
    final way = Quaternion.fromTwoVectors(Vector3(0,-1,0), Vector3(0,-1,0));
    way.normalize();
    print('${(i/30).toStringAsFixed(2)} dU ${deg(pu,u).round()} dL ${deg(pl,l).round()} dH ${deg(ph,hh).round()} bend ${bend.round()} rollL ${roll(l).round()} rollH ${roll(hh).round()} reach ${((h-s).length/((e-s).length+(h-e).length)).toStringAsFixed(2)} elbow ${v(e)} hand ${v(h)} shoulder ${v(s)} | ${sh.x.toStringAsFixed(1)} ${fo.x.toStringAsFixed(1)}');
    pl = l; pu = u; ph = hh;
  }
});

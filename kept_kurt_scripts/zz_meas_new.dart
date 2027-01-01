// before/after measure
import 'dart:math' as math;
import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/hand_place.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;

const which = String.fromEnvironment('WAND'), basesArg = String.fromEnvironment('BASES', defaultValue: '1,4,7');
const only = String.fromEnvironment('ONLY');
final wands = <String, WeaponDesign>{
  'pen0.7': const WeaponDesign('steelPen','','',{},{'body.size':0.7,'body.length':0.7}),
  for (final t in weaponTypesOf(WeaponKind.vape)) t.id: WeaponDesign(t.id),
  'skull1.6': const WeaponDesign('skullBox','','',{},{'body.size':1.6}),
  'twin1.6': const WeaponDesign('twinSlot','','',{},{'body.size':1.6}),
  'axe1.6': const WeaponDesign('axeWand','','',{},{'body.size':1.6,'body.length':1.2}),
  'axe2.2': const WeaponDesign('axeWand','','',{},{'body.size':2.2,'body.length':1.4}),
};
typedef T3 = (Vector3, Vector3, Vector3);
double dist(Vector3 p, T3 t) { final (a,b,c)=t;
  double edge(Vector3 a, Vector3 b){final ab=b-a;final k=((p-a).dot(ab)/math.max(ab.length2,1e-18)).clamp(0.0,1.0);return p.distanceTo(a+ab*k);}
  final n=(b-a).cross(c-a); if(n.length2>1e-18){n.normalize();final q=p-n*(p-a).dot(n);
   if((b-a).cross(q-a).dot(n)>=0&&(c-b).cross(q-b).dot(n)>=0&&(a-c).cross(q-c).dot(n)>=0)return (p-q).length;}
  return math.min(edge(a,b),math.min(edge(b,c),edge(c,a)));}
bool hitRay(Vector3 p, Vector3 d, List<T3> ts){for(final (a,b,c) in ts){final e1=b-a,e2=c-a,h=d.cross(e2);final det=e1.dot(h);if(det.abs()<1e-14)continue;final o=p-a,u=o.dot(h)/det;if(u<0||u>1)continue;final q=o.cross(e1),v=d.dot(q)/det;if(v<0||u+v>1)continue;if(e2.dot(q)/det>0)return true;}return false;}
/// depth in a tube of surface [ts] round y (its frame)
double depth(Vector3 p, List<T3> ts, List<Vector3> ways){for(final w in ways){if(!hitRay(p,w,ts))return 0;}
  var m=9.0;for(final t in ts){m=math.min(m,dist(p,t));}return m;}
final ways=[for(var k=0;k<8;k++)Vector3(math.cos(k*math.pi/4+.01),0.0007,math.sin(k*math.pi/4+.01))];
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('m',(){
  for(final bi in basesArg.split(',').map(int.parse)){
   final (bn,d0)=equipBases[bi]; final spec=d0.toSpec();
   final model=FacetModel.holding(spec,FacetLook.ps1,right:true,left:false);
   for(final MapEntry(key:wn,value:wd) in wands.entries){
    if(which.isNotEmpty&&!which.split(',').contains(wn))continue;
    final wm=buildWeaponModel(wd)!;
    final rig=facetRig(model,skinned:true);
    final j=rig.joints; final k=weaponScale(spec);
    final hand=j['handR']!;
    final wn3=Node(name:'weapon ${wm.type.id}',mesh:wm.mesh)..position=swordGripOffset(spec)..rotation=Quaternion.axisAngle(Vector3(1,0,0),swordSeat)..scale=Vector3.all(k);
    hand.add(wn3);
    // wand points, each once
    final ps=wm.mesh.positions; final seen=<String>{}; final pts=<Vector3>[];
    for(var i=0;i+2<ps.length;i+=3){final s='${(ps[i]*2000).round()},${(ps[i+1]*2000).round()},${(ps[i+2]*2000).round()}';if(seen.add(s))pts.add(Vector3(ps[i],ps[i+1],ps[i+2]));}
    // skinned triangles by region
    List<(Node,List<int>)> region(Set<String> js){final out=<(Node,List<int>)>[];for(final n in rig.root.children){final sk=n.skin;if(sk==null||!n.name.startsWith('skin:'))continue;final c=n.mesh!.vertexCount;final main=List.filled(c,'');for(var v=0;v<c;v++){var b=0;for(var q=1;q<4;q++){if(sk.weights[v*4+q]>sk.weights[v*4+b])b=q;}main[v]=sk.joints[sk.jointIndices[v*4+b]].name.replaceFirst('bend_','');}
      final ix=n.mesh!.indices,t=<int>[];for(var i=0;i+2<ix.length;i+=3){if(js.contains(main[ix[i]])&&js.contains(main[ix[i+1]])&&js.contains(main[ix[i+2]]))t.addAll([ix[i],ix[i+1],ix[i+2]]);}if(t.isNotEmpty)out.add((n,t));}return out;}
    final arm=region({'lowerArmR'}), trunk=region({'hips','spine','chest'});
    List<T3> tris(List<(Node,List<int>)> r, Matrix4 inv){final o=<T3>[];for(final (n,t) in r){final p=n.mesh!.positions;Vector3 v(int i)=>inv.transformed3(Vector3(p[i*3],p[i*3+1],p[i*3+2]));for(var i=0;i<t.length;i+=3){o.add((v(t[i]),v(t[i+1]),v(t[i+2])));}}return o;}
    (double,double) at(){updateSkins(rig.root);final ws=<Node,Matrix4>{};rig.root.visit(Matrix4.identity(),(n,w)=>ws[n]=w.clone());
      double inn(List<(Node,List<int>)> r,Node jn,double lo,double hi,double rad){final inv=Matrix4.inverted(ws[jn]!);final m=inv*ws[wn3]!;final near=[for(final p in pts) if((){final q=m.transformed3(p.clone());return q.y>lo&&q.y<hi&&q.x*q.x+q.z*q.z<rad*rad;}()) m.transformed3(p.clone())];if(near.isEmpty)return 0;final ts=tris(r,inv);var b=0.0;for(final p in near)b=math.max(b,depth(p,ts,ways));return b;}
      return (inn(arm,j['lowerArmR']!,-spec.foreArm-0.002,0.02,0.1),inn(trunk,j['chest']!,-0.5,0.3,0.25));}
    final legR=[for(final b in ['upperLegR','lowerLegR']) (b,region({b}))];
    double legs(){updateSkins(rig.root);final ws=<Node,Matrix4>{};rig.root.visit(Matrix4.identity(),(n,w)=>ws[n]=w.clone());var b=0.0;for(final (jn,r) in legR){final inv=Matrix4.inverted(ws[j[jn]!]!);final m=inv*ws[wn3]!;final ts=tris(r,inv);for(final p in pts){final q=m.transformed3(p.clone());if(q.x*q.x+q.z*q.z>.03)continue;b=math.max(b,depth(q,ts,ways));}}return b;}
    restPose(rig); for(final e in standingArms(rig).entries)j[e.key]!.rotation=e.value;
    if(const bool.fromEnvironment('ANG')){final v=j['lowerArmR']!;final wsq=<Node,Matrix4>{};rig.root.visit(Matrix4.identity(),(n,w)=>wsq[n]=w.clone());final s0=wsq[j['upperArmR']!]!.getTranslation(),h0=wsq[hand]!.getTranslation()-s0;print('ANG $bn $wn arm out ${(math.atan2(-h0.x,-h0.y)*180/math.pi).round()} fwd ${(math.atan2(h0.z,-h0.y)*180/math.pi).round()} wrist ${(2*math.acos(hand.rotation.w.abs().clamp(0,1))*180/math.pi).round()}');}
    final (ra,rt)=at();
    print('M|$bn|$wn|REST|arm ${(ra*1000).toStringAsFixed(1)}|torso ${(rt*1000).toStringAsFixed(1)}');
    print('M|$bn|$wn|RESTLEG|arm 0.0|torso ${(legs()*1000).toStringAsFixed(1)}');
    if(const bool.fromEnvironment('RESTONLY'))continue;
    for(final id in weaponClassOf.keys){ if(weaponClass(id)==WeaponClass.unarmed||!gearPlays(id,Loadout.vape))continue; if(only.isNotEmpty&&!only.split(',').contains(id))continue;
      final m=gearMove(moveById(id)!,sword:true,loadout:Loadout.vape,bigRight:gearBigness(wm));
      final clip=buildClip(m,rig);var wa=0.0,wt=0.0,ta=0.0,tt=0.0;final n=math.max(16,(m.duration*12).round());
      for(var i=0;i<=n;i++){final t=m.duration*i/n;restPose(rig);clip.apply(t);final (a,o)=at();if(a>wa){wa=a;ta=t;}if(o>wt){wt=o;tt=t;}}
      print('M|$bn|$wn|$id|arm ${(wa*1000).toStringAsFixed(1)} @${ta.toStringAsFixed(2)}|torso ${(wt*1000).toStringAsFixed(1)} @${tt.toStringAsFixed(2)}');}
   }}},timeout:const Timeout(Duration(hours:2)));}

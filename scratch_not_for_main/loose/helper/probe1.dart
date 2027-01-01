import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_everyday.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('p', () async {
  final l=<(String,Character)>[];
  for(final (n,d) in equipBases){final c=await instantiateFacet(FacetModel.build(d.toSpec(),FacetLook.ps1)); l.add((n,Character('human',c.root,c.joints,c.rest,c.hipsY,liftRef:FacetCharacter.liftRef)));}
  for(final s in RealisticSex.values){l.add((s.name,realisticRig(RealisticBody.build(RealisticDesign(name:'r',sex:s)))));}
  for(final (n,c) in l){
   restPose(c); final k=everydayScale(c); final w=<String,Matrix4>{}; c.root.visit(Matrix4.identity(),(x,m){if(x.name.isNotEmpty)w[x.name]=m.clone();});
   Vector3 p(String j)=>w[j]!.getTranslation()/k;
   String f(Vector3 v)=>v.storage.map((e)=>e.toStringAsFixed(2)).join(',');
   double hx=0,hz=0,ht=0; updateSkins(c.root);
   for(final q in c.root.children){final s=q.skin;if(s==null||q.name!='skin:body'&&!q.name.contains('head'))continue;final per=s.jointIndices.length~/q.mesh!.vertexCount;for(var v=0;v<q.mesh!.vertexCount;v++){var b=0;for(var i=1;i<per;i++){if(s.weights[v*per+i]>s.weights[v*per+b])b=i;}if(s.joints[s.jointIndices[v*per+b]].name=='head'){final a=q.mesh!.positions;if(a[v*3].abs()/k>hx)hx=a[v*3].abs()/k;if(a[v*3+2]/k>hz)hz=a[v*3+2]/k;if(a[v*3+1]/k>ht)ht=a[v*3+1]/k;}}}
   print('$n k=${k.toStringAsFixed(2)} sh=${f(p('upperArmL'))} arm=${((p('lowerArmL')-p('upperArmL')).length+(p('handL')-p('lowerArmL')).length).toStringAsFixed(2)} head=${f(p('head'))} chest=${f(p('chest'))} knee=${f(p('lowerLegL'))} headHalfW=${hx.toStringAsFixed(2)} headFront=${hz.toStringAsFixed(2)} top=${ht.toStringAsFixed(2)}');
  }
 });
}

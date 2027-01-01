import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){test('l',(){
 for (final b in carBodies){
  final m=buildCarModel(CarKit.repair(damageAll(CarKit.repair(CarDesign(name:'x',parts:{'body':b.id},colors:{'paint':0xFFE0508C})),DamageStage.wrecked)));
  final g=<String,(int,int)>{};
  for(final p in m.pieces){final k=p.damagePart??'~${p.name}${p.glass?'(g)':''}${p.engine?'(e)':''}${p.cabin?'(c)':''}';final o=g[k]??(0,0);g[k]=(o.$1+1,o.$2+p.mesh.triangleCount);}
  print('B ${b.id} page ${m.pageSize} total ${m.pieces.fold(0,(a,p)=>a+p.mesh.triangleCount)}');
  if(b.id=='hotHatch'||b.id=='keiVan') print('  ${g.entries.map((e)=>'${e.key}:${e.value.$2}').join(' ')}');
 }
});}

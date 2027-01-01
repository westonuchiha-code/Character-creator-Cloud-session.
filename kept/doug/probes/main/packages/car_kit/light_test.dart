import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../tool/scrap_pile.dart';
void main(){test('l',(){
 for(final (b,st) in [('hotHatch',DamageStage.damaged),('keiVan',DamageStage.wrecked)]){
 final c=ScrapCar(0,b,0xFFE0508C,st,'A');
 for(final p in [c.group(b=='keiVan'?'door.front.right':'door.right'),c.group('bonnet'),c.group('boot'),c.group('bumper.front'),c.group('wing.front.left'),c.named('wheel','wheel.front.right'),c.part('seat',(p)=>p.name.startsWith('seat')&&p.name.contains('.front.left')),c.shell(0.55)]){
  if(p==null)continue; print('L $b ${p.kind} ${p.count} -> ${[for(final o in [0.012,0.025,0.05,0.1,1.0]) p.lighter(o).count]}');}
 }});}

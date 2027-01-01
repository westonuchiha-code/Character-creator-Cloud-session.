import 'dart:convert'; import 'dart:io';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){ test('l',(){ final j=(jsonDecode(File(const String.fromEnvironment('J')).readAsStringSync()) as Map).cast<String,Object?>();
 for(final b in [-.4,0.0,.4,.75]){ final d=RealisticDesign.fromJson({...j,'tweaks':{...j['tweaks'] as Map,'bust':b}}); final body=RealisticBody.build(d); final m=body.ps2!; final at=m.place(body.spec,shape:d.shape,tweaks:d.tweaks).$1; final t=m.sheets.firstWhere((s)=>s.name=='trunk');
  for(var r=2;r<18;r++){ print('P $b $r ${[for(final deg in [0.0,22.5,45.0,67.5,90.0]) (){final p=at[t.at(r,t.colP.indexOf(deg))]; return '${(p.$1*1000).round()},${((p.$2-d.spec.chestY)*1000).round()},${(p.$3*1000).round()}';}()].join('  ')}'); } }});}

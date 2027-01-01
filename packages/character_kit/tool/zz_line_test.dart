import 'dart:convert'; import 'dart:io';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){ test('l',(){ final j=(jsonDecode(File(const String.fromEnvironment('J')).readAsStringSync()) as Map).cast<String,Object?>();
 for(final b in [-.4,.4,.75]){ final d=RealisticDesign.fromJson({...j,'tweaks':{...j['tweaks'] as Map,'bust':b}}); final p=RealisticBody.build(d).parts.first; var y=0.0,z=0.0; for(var i=0;i<p.count;i++){ final yy=p.pos[i*3+1]-d.spec.chestY; if(yy.abs()<.1&&p.pos[i*3].abs()<.12&&p.pos[i*3+2]>z){z=p.pos[i*3+2].toDouble();y=p.pos[i*3+1].toDouble();}} print('LINE $b $y $z ${d.spec.chestY}'); }});}

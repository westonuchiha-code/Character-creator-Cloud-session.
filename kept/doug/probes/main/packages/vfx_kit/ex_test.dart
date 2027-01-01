import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart';
void main(){test('x',(){final o=Platform.environment['OUT']!;
final r=[for(final s in racingStrengths)tyreSmokeRig(s),burnoutRig()];
final n={for(final x in r)...[for(final c in x.cards)c.effect,for(final t in x.trails)t.effect]};
for(final f in racingEffects.where((f)=>n.contains(f.name)))exportEffect(f,o);},timeout:const Timeout(Duration(minutes:9)));}

import 'dart:io';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/weapons.dart' show brushTune;
import 'package:character_kit/weapon_check.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){ TestWidgetsFlutterBinding.ensureInitialized(); test('x',(){
 final c = WeaponChecker();
 final only = Platform.environment['ONLY']; 
 for (final set in Platform.environment['SETS']!.split(' ')) {
 final [name, ps] = set.split(':'); brushTune.clear();
 for (final e in ps.split(',')) { if (e.isEmpty) continue; final [k,v]=e.split('='); brushTune[k]=double.parse(v); }
 final o = StringBuffer(), q = StringBuffer();
 for (final t in weaponTypesOf(WeaponKind.brush)) for (final f in weaponPartsOf(WeaponSlot.brushFace).skip(1)) for (final fe in weaponPartsOf(WeaponSlot.ferrule)) {
  final id = '${t.id}/${f.id}/${fe.id}';
  if (only != null && !RegExp(only).hasMatch(id)) continue;
  final r = c.check(FitCase('x', WeaponDesign(t.id).withPart(f).withPart(fe)));
  o.writeln('$id\t${r.wrongTotal}\t${r.vanish.values.fold(0,(a,b)=>a+b)}\t${r.flickerTotal}\t${r.holes}');
  for (final e in r.wrong.entries) q.writeln('$id\twrong\t${e.key}\t${e.value}');
  for (final e in r.flicker.entries) q.writeln('$id\tflick\t${e.key}\t${e.value}');
  for (final e in r.vanish.entries) q.writeln('$id\tvan\t${e.key}\t${e.value}');
  q.writeln('$id\tholes\t${r.holeFrame}\t${r.holes}');
 }
 File('/tmp/claude-0/s/954265419635/scratchpad/o_$name.txt').writeAsStringSync('$o');
 File('/tmp/claude-0/s/954265419635/scratchpad/o_$name.txt.pairs').writeAsStringSync('$q');
 }
}, timeout: Timeout.none);}

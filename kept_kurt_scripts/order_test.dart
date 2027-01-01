import 'dart:io';
import 'package:character_kit/facet.dart';
import 'package:character_kit/weapon_check.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){ TestWidgetsFlutterBinding.ensureInitialized(); test('x',(){
 final c = WeaponChecker(); final o = StringBuffer(), q = StringBuffer();
 final only = Platform.environment['ONLY'];
 final none = Platform.environment['NONE'] != null;
 for (final t in weaponTypesOf(WeaponKind.brush)) for (final f in none ? weaponPartsOf(WeaponSlot.brushFace).take(1) : weaponPartsOf(WeaponSlot.brushFace).skip(1)) for (final fe in weaponPartsOf(WeaponSlot.ferrule)) {
  final id = '${t.id}/${f.id}/${fe.id}';
  if (only != null && !id.contains(only)) continue;
  final r = c.check(FitCase('x', WeaponDesign(t.id).withPart(f).withPart(fe)));
  o.writeln('$id\t${r.wrongTotal}\t${r.vanish.values.fold(0,(a,b)=>a+b)}\t${r.flickerTotal}\t${r.holes}');
  final w = r.wrong.entries.toList()..sort((a,b)=>b.value-a.value);
  for (final e in w) q.writeln('$id\twrong\t${e.key}\t${e.value}');
  for (final e in r.flicker.entries) q.writeln('$id\tflick\t${e.key}\t${e.value}');
  for (final e in r.vanish.entries) q.writeln('$id\tvan\t${e.key}\t${e.value}');
  q.writeln('$id\tholes\t${r.holeFrame}\t${r.holes}');
 }
 File(Platform.environment['OUTF']!).writeAsStringSync('$o');
 File('${Platform.environment['OUTF']!}.pairs').writeAsStringSync('$q');
}, timeout: Timeout.none);}

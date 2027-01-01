import 'dart:io';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/weapons.dart' show brushTune;
import 'package:character_kit/weapon_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
// The camera from the same brush without a face: the same for any builder.
class Fixed extends WeaponChecker {
  late List<double> b;
  @override
  (Scene, Camera, Node) sceneFor(WeaponModel model, FitView v, {Node? node, int sky = 0xFF000000}) {
    final (scene, cam, n) = super.sceneFor(model, v, node: node, sky: sky);
    final mid = Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2);
    n.position = -n.rotation.rotated(mid);
    final span = [b[3] - b[0], b[4] - b[1], b[5] - b[2]].reduce((a, c) => a > c ? a : c);
    cam.position = -cam.forward * (span * 1.08 / 2 / 0.2679491924311227);
    return (scene, cam, n);
  }
}
WeaponDesign solid(WeaponDesign d) {
  if (buildWeaponModel(d)!.clear.isEmpty) return d;
  for (final s in weaponSlotsOf(WeaponKind.brush)) { final o = d.partAt(s)!.option('material'); if (o != null) d = d.withOption(s, o, 1); }
  return d;
}
void main(){ TestWidgetsFlutterBinding.ensureInitialized(); test('x',(){
 final raw = WeaponChecker(), fix = Fixed();
 final only = Platform.environment['ONLY']; 
 for (final set in Platform.environment['SETS']!.split(' ')) {
 final [name, ps] = set.split(':'); brushTune.clear();
 for (final e in ps.split(',')) { if (e.isEmpty) continue; final [k,v]=e.split('='); brushTune[k]=double.parse(v); }
 final o = StringBuffer(), o2 = StringBuffer(), q = StringBuffer();
 for (final t in weaponTypesOf(WeaponKind.brush)) for (final f in weaponPartsOf(WeaponSlot.brushFace).skip(1)) for (final fe in weaponPartsOf(WeaponSlot.ferrule)) {
  final id = '${t.id}/${f.id}/${fe.id}';
  if (only != null && !RegExp(only).hasMatch(id)) continue;
  final d = WeaponDesign(t.id).withPart(f).withPart(fe);
  fix.b = buildWeaponModel(d.withPart(weaponPart(WeaponSlot.brushFace, 'none')!))!.mesh.bounds.toList();
  String row(FitResult r, WeaponChecker c) { final sd = solid(d); final h = identical(sd, d) ? r.holes : c.check(FitCase('x', sd)).holes;
   return '$id\t${r.wrongTotal}\t${r.vanish.values.fold(0,(a,b)=>a+b)}\t${r.flickerTotal}\t$h'; }
  final r = raw.check(FitCase('x', d)), g = fix.check(FitCase('x', d));
  o.writeln(row(r, raw)); o2.writeln(row(g, fix));
  for (final e in r.wrong.entries) q.writeln('$id\twrong\t${e.key}\t${e.value}');
  for (final e in r.flicker.entries) q.writeln('$id\tflick\t${e.key}\t${e.value}');
  for (final e in r.vanish.entries) q.writeln('$id\tvan\t${e.key}\t${e.value}');
  q.writeln('$id\tholes\t${r.holeFrame}\t${r.holes}');
 }
 File('/tmp/claude-0/s/954265419635/scratchpad/f_$name.txt').writeAsStringSync('$o2');
 File('/tmp/claude-0/s/954265419635/scratchpad/o_$name.txt').writeAsStringSync('$o');
 File('/tmp/claude-0/s/954265419635/scratchpad/o_$name.txt.pairs').writeAsStringSync('$q');
 }
}, timeout: Timeout.none);}

import 'dart:io';
import 'package:character_kit/facet.dart';

import 'package:character_kit/weapon_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
final brushTune = <String, double>{};
// The camera from the same brush without a face: the same for any builder.
class Fixed extends WeaponChecker {
  late List<double> b;
  double jx = 0, jy = 0;
  @override
  (Scene, Camera, Node) sceneFor(WeaponModel model, FitView v, {Node? node, int sky = 0xFF000000}) {
    final (scene, cam, n) = super.sceneFor(model, v, node: node, sky: sky);
    final mid = Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2);
    n.position = -n.rotation.rotated(mid);
    final span = [b[3] - b[0], b[4] - b[1], b[5] - b[2]].reduce((a, c) => a > c ? a : c);
    cam.position = -cam.forward * (span * 1.08 / 2 / 0.2679491924311227);
    final px = span * 1.08 / 240, right = cam.forward.cross(Vector3(0, 1, 0))..normalize(), up = right.cross(cam.forward);
    n.position = n.position + right * (jx * px) + up * (jy * px);
    return (scene, cam, n);
  }
}
WeaponDesign solid(WeaponDesign d) {
  if (buildWeaponModel(d)!.clear.isEmpty) return d;
  for (final s in weaponSlotsOf(WeaponKind.brush)) { final o = d.partAt(s)!.option('material'); if (o != null) d = d.withOption(s, o, 1); }
  return d;
}
void main(){ TestWidgetsFlutterBinding.ensureInitialized(); test('x',(){
 final fix = Fixed();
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
  for (final (k, (x, y)) in const [(0.0, 0.0), (0.25, 0.1), (-0.3, 0.35), (0.4, -0.2), (-0.15, -0.4)].indexed) {
   fix.jx = x; fix.jy = y;
   final r = fix.check(FitCase('x', d));
   final sd = solid(d), m = buildWeaponModel(sd)!;
   var h = 0; var hf = ''; Map<String,int> where = {};
   for (final e in fitSequences(WeaponKind.brush).entries) for (final (i, v) in e.value.indexed) {
     final f = fix.frame(m, v); if (f.holes <= h) continue;
     h = f.holes; hf = '${e.key} $i'; where = {};
     for (final p in f.holeAt) { final n = <String>{}; for (final dd in const [1, -1, 240, -240]) { final t = f.truth[p + dd]; if (t >= 0) { final pc = m.pieces[t]; n.add('${pc.slot?.name}.${pc.role}#$t'); } } final l = (n.toList()..sort()).join('+'); where[l] = (where[l] ?? 0) + 1; }
   }
   o.writeln('$id#$k\t${r.wrongTotal}\t${r.vanish.values.fold(0,(a,b)=>a+b)}\t${r.flickerTotal}\t$h');
   for (final e in r.wrong.entries) q.writeln('$id\t$k\twrong\t${e.key}\t${e.value}');
   for (final e in r.flicker.entries) q.writeln('$id\t$k\tflicker\t${e.key}\t${e.value}');
   for (final e in r.vanish.entries) q.writeln('$id\t$k\tvanish\t${e.key}\t${e.value}');
   for (final e in where.entries) q.writeln('$id\t$k\tgaps\t$hf ${e.key}\t${e.value}');
  }
 }
 File('/tmp/claude-0/s/954265419635/scratchpad/n_$name.pairs').writeAsStringSync('$q');
 File('/tmp/claude-0/s/954265419635/scratchpad/n_$name.txt').writeAsStringSync('$o');
 }
}, timeout: Timeout.none);}

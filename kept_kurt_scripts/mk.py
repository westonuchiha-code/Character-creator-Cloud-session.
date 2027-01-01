s=open('/tmp/claude-0/s/954265419635/scratchpad/tune_test.dart').read()
s=s.replace("import 'package:flutter_test","import 'package:engine3d/engine3d.dart';\nimport 'package:flutter_test")
s=s.replace("void main(){","""// The camera from the same brush without a face: the same for any builder.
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
void main(){""")
s=s.replace(" final c = WeaponChecker();"," final raw = WeaponChecker(), fix = Fixed();")
i=s.index("  final r = c.check("); j=s.index("  for (final e in r.wrong")
s=s[:i]+"""  final d = WeaponDesign(t.id).withPart(f).withPart(fe);
  fix.b = buildWeaponModel(d.withPart(weaponPart(WeaponSlot.brushFace, 'none')!))!.mesh.bounds.toList();
  String row(FitResult r, WeaponChecker c) { final sd = solid(d); final h = identical(sd, d) ? r.holes : c.check(FitCase('x', sd)).holes;
   return '$id\\t${r.wrongTotal}\\t${r.vanish.values.fold(0,(a,b)=>a+b)}\\t${r.flickerTotal}\\t$h'; }
  final r = raw.check(FitCase('x', d)), g = fix.check(FitCase('x', d));
  o.writeln(row(r, raw)); o2.writeln(row(g, fix));
"""+s[j:]
s=s.replace("final o = StringBuffer()","final o = StringBuffer(), o2 = StringBuffer()")
s=s.replace(" File('/tmp/claude-0/s/954265419635/scratchpad/o_$name.txt').wr"," File('/tmp/claude-0/s/954265419635/scratchpad/f_$name.txt').writeAsStringSync('$o2');\n File('/tmp/claude-0/s/954265419635/scratchpad/o_$name.txt').wr")
open('/tmp/claude-0/s/954265419635/scratchpad/tune2_test.dart','w').write(s)
old=s.replace("import 'package:character_kit/src/facet/weapons.dart' show brushTune;\n","final brushTune = <String,double>{};\n").replace("final brushTune = <String,double>{};\nimport","import")
# move decl after imports
old=s.replace("import 'package:character_kit/src/facet/weapons.dart' show brushTune;\n","").replace("// The camera from","final brushTune = <String, double>{};\n// The camera from",1)
open('/tmp/claude-0/s/954265419635/scratchpad/wt_old/packages/character_kit/test/zz_tune_test.dart','w').write(old)

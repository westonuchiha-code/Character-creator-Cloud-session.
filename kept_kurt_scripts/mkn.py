import re
S='/tmp/claude-0/s/954265419635/scratchpad/'
for src,dst in ((  'test/zz_tune_test.dart','test/zz_noise_test.dart'),(S+'wt_old/packages/character_kit/test/zz_tune_test.dart',S+'wt_old/packages/character_kit/test/zz_noise_test.dart')):
    s=open(src).read()
    s=s.replace("  late List<double> b;","  late List<double> b;\n  double jx = 0, jy = 0;")
    s=s.replace("    return (scene, cam, n);\n","    final px = span * 1.08 / 240, right = cam.forward.cross(Vector3(0, 1, 0))..normalize(), up = right.cross(cam.forward);\n    n.position = n.position + right * (jx * px) + up * (jy * px);\n    return (scene, cam, n);\n",1)
    i=s.index("  final r = raw.check("); j=s.index("\n }\n File(",i)
    s=s[:i]+"""  for (final (k, (x, y)) in const [(0.0, 0.0), (0.25, 0.1), (-0.3, 0.35), (0.4, -0.2), (-0.15, -0.4)].indexed) {
   fix.jx = x; fix.jy = y;
   o.writeln(row(fix.check(FitCase('x', d)), fix).replaceFirst(id, '$id#$k'));
  }"""+s[j:]
    s=re.sub(r" File\('[^']*f_\$name.*\n","",s); s=re.sub(r" File\('[^']*pairs.*\n","",s)
    s=s.replace("/o_$name.txt","/n_$name.txt").replace("final raw = WeaponChecker(), fix","final fix")
    open(dst,'w').write(s)

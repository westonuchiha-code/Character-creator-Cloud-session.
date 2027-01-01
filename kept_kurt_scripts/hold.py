import sys
S='/tmp/claude-0/s/954265419635/scratchpad'
def edit(src,dst,mode):
    s=open(src).read()
    def r(a,b):
        nonlocal s
        assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
    r("          if (w == 0 || (tiny && !(_gapped(ti) && _gapped(tj)))) continue;\n          if (w == _tie) {","          if (w == 0) continue;\n          if (w == _tie || (tiny && !(_gapped(ti) && _gapped(tj)))) {")
    if mode:
        i=s.index("    if (area.abs() < (_mode == 'a'"); j=s.index("    final sure = area.abs()",i)
        s=s[:i]+"    if (area.abs() < 1e-7) return 0; // (Touching along an edge.)\n    if (_mode == 'a' && area.abs() < 0.04) return 0;\n    if (area.abs() < 0.002) return _tie;\n"+s[j:]
    else:
        r("    if (area.abs() < 0.002) return 0; // (Touching along an edge.)\n","    if (area.abs() < 1e-7) return 0; // (Touching along an edge.)\n    if (area.abs() < 0.002) return _tie;\n")
    r("(da + ba - db - bb) < 0) return 0;","(da + ba - db - bb) < 0) return _tie;")
    r("if (d * (da - db) < 0) return 0;","if (d * (da - db) < 0) return _tie;")
    r("return sure == 1 ? 0 : _tie;","return _tie;")
    open(dst,'w').write(s)
edit(S+'/renderer_l.dart','engine3d/lib/src/renderer.dart',True)
edit(S+'/renderer_clean2.dart',S+'/renderer_clean3.dart',False)

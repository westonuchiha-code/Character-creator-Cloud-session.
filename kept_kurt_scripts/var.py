import sys
on,hi,lo,dec,n,f,g=sys.argv[1:]
t=open('/tmp/claude-0/s/954265419635/scratchpad/keep/h_d.dart').read()
def s(a,c):
    global t
    assert t.count(a)==1,a; t=t.replace(a,c)
s("          0.95 *\n          hangs",f"          {on} *\n          hangs")
s("rSmooth(0.3, 0.08, h)",f"rSmooth({hi}, {lo}, h)")
s("if (h > 0.2 || p.$3 > f.headZ - 0.03) continue;\n      final held",f"if (h > {hi} || p.$3 > f.headZ - 0.03) continue;\n      final held")
s("for (var d = 0; d <= 4; d++)",f"for (var d = 0; d <= {n}; d++)")
s("(1 - 0.15 * d) * rSmooth(0.11, 0.05, z - p.$3)",f"(1 - {dec} * d) * rSmooth({f}, {g}, z - p.$3)")
open('lib/src/facet/realistic/ps2_hair.dart','w').write(t)

p='lib/src/facet/realistic/ps2_hair.dart';t=open(p).read()
a="        if (through(at[a], at[b]) <= 0.002) continue;\n"; assert a in t
t=t.replace(a,a+"        if (pass == 15) { String q(V3 p) => '${(math.atan2(p.$1, p.$3 - _skullMid) * 57.3).round()}deg h${_heightOf(p).toStringAsFixed(2)} r${(math.sqrt(p.$1*p.$1+(p.$3-_skullMid)*(p.$3-_skullMid))*1000).round()} room${(_hatRoom(math.atan2(p.$1, p.$3 - _skullMid) * 57.3, _heightOf(p))*1000).round()} line${hatLine(math.atan2(p.$1, p.$3 - _skullMid) * 57.3).toStringAsFixed(2)}'; print('ZZ ${(through(at[a], at[b])*1000).round()}: ${q(at[a])} | ${q(at[b])}'); }\n")
open(p,'w').write(t)

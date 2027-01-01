import re
p='lib/src/window_build.dart'; s=open(p).read()
a="    var (x, z) = run.insideCell(a);"
assert a in s
print(s[s.index(a)-200:s.index(a)+900])

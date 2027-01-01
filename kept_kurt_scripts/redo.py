import re
D='lib/src/facet/realistic/'
t=open(D+'low_hairs.dart').read()
a=t.index("  // B: the same, with a few large pieces"); b=t.index("  // C: flat strips with cut ends")
t=t[:a]+t[b:]; open(D+'low_hairs.dart','w').write(t)

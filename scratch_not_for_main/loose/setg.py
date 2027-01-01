import sys,re
p='lib/src/moves/moves_ground.dart'; s=open(p).read()
i=s.index("  '%s': GroundGait("%sys.argv[1]); j=s.index("),",i); b=s[i:j]
for a in sys.argv[2:]:
    k,v=a.split('='); b,n=re.subn(r"\b%s: [-\d.]+,"%k,"%s: %s,"%(k,v),b); assert n==1,k
open(p,'w').write(s[:i]+b+s[j:])

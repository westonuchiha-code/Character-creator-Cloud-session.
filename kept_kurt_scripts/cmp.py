import re,sys
B='/tmp/claude-0/s/954265419635/scratchpad/'
def rd(n): return [(m[1],float(m[2]),float(m[3]),m[4]) for m in re.finditer(r"(low_hair.*): ([\d.]+) \+ ([\d.]+) cm2 from (\d+)",open(B+f'e_{n}.txt').read())]
ns=sys.argv[1:]; R=[rd(n) for n in ns]
for n,r in zip(ns,R): print(n,len(r),'middle %.0f edge %.0f'%(sum(x[1] for x in r),sum(x[2] for x in r)),'max mid180 %.1f mid-angle %.1f edge %.1f'%(max(x[1] for x in r if x[3]=='180'),max(x[1] for x in r if x[3]!='180'),max(x[2] for x in r)))
if len(R)>1:
    for a,b in zip(*R):
        if b[2]>a[2]+2 or b[1]>a[1]+2: print(a[0],a[3],'old',a[1:3],'new',b[1:3])

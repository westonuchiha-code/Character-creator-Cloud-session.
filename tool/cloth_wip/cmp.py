import sys,re
def load(f):
    d={};cur=None
    for l in open(f):
        l=l.strip()
        m=re.match(r'(\w+): ([0-9.]+) cm out',l)
        if m and cur: d[(cur,m.group(1))]=float(m.group(2))
        elif l: cur=l
    return d
a=load(sys.argv[1]);b=load(sys.argv[2])
worse=[];better=[]
for k in a:
    if k not in b: continue
    if b[k]>a[k]+0.3: worse.append((b[k]-a[k],k,a[k],b[k]))
    if b[k]<a[k]-0.3: better.append((a[k]-b[k],k,a[k],b[k]))
print('WORSE',len(worse))
for x in sorted(worse,reverse=True)[:40]: print('  %s | %s: %.1f -> %.1f'%(x[1][0],x[1][1],x[2],x[3]))
print('BETTER',len(better))
for x in sorted(better,reverse=True)[:25]: print('  %s | %s: %.1f -> %.1f'%(x[1][0],x[1][1],x[2],x[3]))

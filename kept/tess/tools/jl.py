import re
for l in open('/tmp/scratch/jump2.txt'):
    if '@@' not in l: print(l[:200]); continue
    _,b=l.split('@@'); n,i,o=[x.strip() for x in b.split('|')]
    v=[re.match(r'([\d.]+):(-?[\d.]+)([^:]*):(-?[\d.]+)',x).groups() for x in o.split()]
    m=min(v,key=lambda t:float(t[1]))
    if i.startswith('jumpBig'):
        push=[float(x[3]) for x in v if .37<=float(x[0])<=.62]
        print(f"{n:24}{i:16} min {m[1]:>6} at {m[0]} | apex hips {max(float(x[3]) for x in v)} | push {push}")
    elif float(m[1])<-3: print('SINKS',i,m)

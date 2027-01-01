import re
B='/tmp/claude-0/s/954265419635/scratchpad/'
def rd(f):
    d={}
    for l in open(B+f):
        if 'sum' not in l: continue
        k=' '.join(l.split(':')[0].split()); print(l.split(';')[0])
        for n,a,b in re.findall(r'(\w+) ([\d.]+)\+([\d.]+)',l.split('; ')[2]): d[k,n]=(float(a),float(b))
    return d
n,o=rd('c_new.log'),rd('c_old.log'); n20={k:v for k,v in n.items() if k not in o}; n={k:v for k,v in n.items() if k in o}
for k in sorted(n,key=lambda k:sum(o[k])-sum(n[k]))[:14]: print('WORSE',k,o[k],n[k])
for s in('12.0','30.0'):
  for k in sorted([k for k in n if k[0].endswith(s)],key=lambda k:-sum(n[k]))[:7]: print('TOP',k,o[k],n[k])

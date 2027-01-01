S='/tmp/claude-0/s/954265419635/scratchpad/'
import sys
def l(f):
    return {tuple(x.strip().split('|')[1:4]):[float(v) for v in x.strip().split('|')[4:]] for x in open(S+f) if x.startswith('P|')}
B=l('pop_base.raw')
D={n:l('pop_%s.raw'%n) for n in sys.argv[1:]}
print('base',len(B),'>20/key',sum(max(v[0],v[2])>20 for v in B.values()))
for n,d in D.items():
    bad=[(max(v[0],v[2]),k,B.get(k),v) for k,v in d.items() if max(v[0],v[2])>max(12,1.5*max(B[k][0],B[k][2]))]
    print(n,len(d),'pops',len(bad),'>20',sum(max(v[0],v[2])>20 for v in d.values()))
    if n==sys.argv[-1]:
        for b in sorted(bad,reverse=True)[:40]: print(b)

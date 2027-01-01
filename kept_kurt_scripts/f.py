S='/tmp/claude-0/s/954265419635/scratchpad/'
def l(f): return {tuple(x.split('|')[1:3]):[float(v) for v in x.strip().split('|')[3:]] for x in open(S+f) if x.startswith('F|')}
B,F,N=l('f_base.raw'),l('f_f5t.raw'),l('f_now.raw')
for i,n in enumerate(['sleeve','ball','trunk','leg']):
    print(n,*['%s n>0.05 %d worst %.1f'%(q,sum(v[i]>.05 for v in d.values()),max(v[i] for v in d.values())) for q,d in(('e351',B),('f125',F),('now',N))])
    for k in N:
        if N[k][i]>B[k][i]+.05: print('  WORSE',k,B[k][i],F[k][i],N[k][i])

import sys,collections
S='/tmp/claude-0/s/954265419635/scratchpad/'
M=['wrong','vanish','flicker','gaps']
def T(n):
    d=collections.defaultdict(lambda:[0]*4)
    for l in open(S+f'n_{n}.txt'):
        a=l.split('\t');k=a[0].split('#')[0]
        for i in range(4): d[k][i]+=int(a[1+i])/5
    return d
def P(n):
    d=collections.defaultdict(float)
    for l in open(S+f'n_{n}.pairs'):
        a=l.rstrip('\n').split('\t'); d[a[0],a[2],a[3]]+=int(a[4])/5
    return d
a,b=sys.argv[1:3]; A,B=T(a),T(b); PA,PB=P(a),P(b)
for i,m in enumerate(M):
    w=sorted([(B[k][i]-A[k][i],k) for k in A if B[k][i]>A[k][i]+1e-6],reverse=True)
    print(f'## {m} {sum(v[i] for v in A.values()):.0f}->{sum(v[i] for v in B.values()):.0f} worse {len(w)}')
    if len(sys.argv)>3:
        for d,k in w:
            ks={p for (q,mm,p) in list(PA)+list(PB) if q==k and mm==m}
            ds=sorted([(PB.get((k,m,p),0)-PA.get((k,m,p),0),p) for p in ks],reverse=True)
            print(f' {k} {A[k][i]:.1f}->{B[k][i]:.1f}:','; '.join(f'{x:+.1f} {p}' for x,p in ds if abs(x)>=.4)[:700] if m!='gaps' else '; '.join(f'{x:+.1f} {p}' for x,p in ds if x>0)[:400])
    else: print('  ',[(round(d,1),k) for d,k in w][:30])

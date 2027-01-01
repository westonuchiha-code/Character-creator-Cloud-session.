import glob,sys,collections
S='/tmp/claude-0/s/954265419635/scratchpad/'
M=['wrong','vanish','flicker','gaps']
def L(f):
    d=collections.defaultdict(list)
    for l in open(f):
        a=l.split('\t'); d[a[0].split('#')[0]].append(list(map(int,a[1:])))
    return d
old=L(S+'n_old.txt')
print('OLD against itself, framing k vs framing 0: combos higher')
for k in range(1,5): print(k,{M[i]:(sum(old[c][k][i]>old[c][0][i] for c in old),max(old[c][k][i]-old[c][0][i] for c in old)) for i in range(4)})
for f in sorted(glob.glob(S+'n_*.txt')):
    n=f[len(S)+2:-4]
    if n=='old': continue
    d=L(f)
    if len(d)!=120: continue
    print('==',n)
    for i in range(4):
        so=sum(sum(x[i] for x in old[c]) for c in old)/5; sn=sum(sum(x[i] for x in d[c]) for c in d)/5
        w=[];above=[]
        for c in old:
            o=[x[i] for x in old[c]]; v=[x[i] for x in d[c]]
            if sum(v)>sum(o): w.append((round((sum(v)-sum(o))/5,1),c,round(sum(o)/5,1)))
            if max(v)>max(o): above.append(c)
        w.sort(reverse=True)
        print(M[i],round(so),'->',round(sn),'mean worse',len(w),'max above old max',len(above),w[:200 if len(sys.argv)>1 and sys.argv[1]==n else 3])

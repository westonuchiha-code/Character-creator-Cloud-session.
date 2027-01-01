import sys,glob,re
S='/tmp/claude-0/s/954265419635/scratchpad/'
def L(f): return {l.split('\t')[0]:list(map(int,l.split('\t')[1:])) for l in open(f)}
old=L(S+'o_old.txt'); sets=dict(x.split(':') for f in 'AB' for x in open(S+'sets'+f).read().split())
out=[]
for f in glob.glob(S+'o_*.txt'):
    n=f[len(S)+2:-4]
    d=L(f)
    if len(d)!=120 or not re.match(sys.argv[1],n): continue
    w=[sum(d[k][i]>old[k][i] for k in old) for i in range(4)]
    pre=[d[k] for k in ['mopStaff/sleepy/crimped','houseBrush/googly/crimped']]
    out.append((sum(w),w,[sum(d[k][i] for k in d) for i in range(4)],pre,n,sets.get(n)))
for o in sorted(out,key=lambda o:o[0])[:14]: print(*o)

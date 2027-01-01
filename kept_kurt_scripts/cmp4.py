import sys
exec(open('/tmp/claude-0/s/954265419635/scratchpad/cmp.py').read().split("S='")[0])
S='/tmp/claude-0/s/954265419635/scratchpad/'
B=load(S+'full_base.txt');H=load(S+'full_now.txt');F=load(S+'f5.txt')
N={}
for f in sys.argv[1:]: N.update(load(S+f))
N={k:v for k,v in N.items() if k[2]!='RESTLEG'}
z=(0,0)
for k,v in N.items():
    if v[0]>B[k][0] or v[1]>B[k][1]: print('WORSE',*k,B[k],'57d',H[k][:2],'f12',F[k][:2],'now',v)
def cnt(d,ks): 
    c=[k for k in ks if k in d]; return 'arm>0 %d arm>1 %d torso>0 %d torso>1 %d worst arm %.1f torso %.1f'%(sum(d[k][0]>0 for k in c),sum(d[k][0]>1 for k in c),sum(d[k][1]>0 for k in c),sum(d[k][1]>1 for k in c),max(d[k][0] for k in c),max(d[k][1] for k in c))
for n,d in(('e351b82',B),('57dde10',H),('f125082',F),('now',N)): print(n,len(N),cnt(d,N))

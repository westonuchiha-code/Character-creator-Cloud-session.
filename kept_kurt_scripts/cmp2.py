import sys
S='/tmp/claude-0/s/954265419635/scratchpad'
def rd(f):
    r={}
    for x in open(f):
        n,w,c=x.rstrip('\n').split('\t'); k=n; i=2
        while k in r: k=f'{n}#{i}'; i+=1
        r[k]=(int(w),int(c))
    return r
kind=sys.argv[1]; A=rd(f'{S}/m_{kind}_a.txt')
for m in sys.argv[2:]:
    B=rd(f'{S}/m_{kind}_{m}.txt'); ns=[n for n in A if n in B]
    w=[(B[n][0]-A[n][0],n,A[n],B[n]) for n in ns]
    print(kind,m,len(ns),'px',sum(A[n][0] for n in ns),'->',sum(B[n][0] for n in ns),'better',sum(x[0]<0 for x in w),'worse',[(x[1],x[2][0],x[3][0],x[2][1]) for x in sorted(w,reverse=True) if x[0]>0][:12])

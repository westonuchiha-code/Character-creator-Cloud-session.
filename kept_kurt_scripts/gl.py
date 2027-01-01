import sys
S='/tmp/claude-0/s/954265419635/scratchpad/'
def T(n): return {l.split('\t')[0]:[float(x) for x in l.split('\t')[1:]] for l in open(S+f'gl_{n}.txt')}
A=T(sys.argv[1])
for n in sys.argv[2:]:
    B=T(n)
    for i,m in enumerate(['skin over what is in front','skin under what is behind','both']):
        g=lambda v: v[i] if i<2 else v[0]+v[1]
        w=sorted([(round(g(B[k])-g(A[k]),1),k) for k in A if g(B[k])>g(A[k])+1e-6],reverse=True)
        print(n,m,round(sum(map(g,A.values()))),'->',round(sum(map(g,B.values()))),'worse',len(w),w[:12])

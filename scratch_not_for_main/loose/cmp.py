
import json
S='/tmp/claude-0/s/657987531631/scratchpad/ph/clips_'
g,m,x=[json.load(open(S+t+'.json')) for t in ('go','mm','sl')]
for n in x:
    A,B,C=g[n],m[n],x[n]
    print(n,'mine',len(A),'main',len(B),'merged',len(C),'lost',[k for k in {**A,**B} if k not in C])
    print('  same as mine',sum(A.get(k)==C[k] for k in C),'same as main',sum(B.get(k)==C[k] for k in C))
    print('  neither:',[k for k in C if A.get(k)!=C[k] and B.get(k)!=C[k]])
    print('  both had it the same but changed:',[k for k in C if k in A and A.get(k)==B.get(k)!=C[k]])
    print('  mine lost to main:',[k for k in C if k in A and A[k]!=C[k] and B.get(k)==C[k]])

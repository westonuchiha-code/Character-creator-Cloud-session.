S='/tmp/claude-0/s/954265419635/scratchpad/socks/'
a,b=[open(S+f).read().splitlines() for f in ('pieces_old','pieces_new')]
print(len(a),len(b)); r={};ex={}
for x,y in zip(a,b):
  k=x.split('|'); q=(k[4],k[2]); r.setdefault(q,[0,0])[x!=y]+=1
  if x!=y: ex.setdefault(q,(x,y))
print(r); [print(*e,sep='\n') for e in ex.values()]

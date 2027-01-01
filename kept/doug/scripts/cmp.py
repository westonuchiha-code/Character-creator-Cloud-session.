import collections,sys
S='/tmp/claude-0/s/106461917821/scratchpad/'
def rd(f): return {l.split()[1]:l.split()[2:] for l in open(S+f) if l.startswith('ROW')}
a,b=rd('so0.txt'),rd('so1.txt')
ch=[(k,a[k],b[k]) for k in a if a[k][:3]!=b[k][:3]]
print(len(a),len(ch))
print(sorted(collections.Counter(int(x[2][0]) for x in ch).items()))
print('corners>8',[(k,y[1]) for k,x,y in ch if int(y[1])>8])
print('slow',[(k,b[k][3]) for k in b if int(b[k][3])>400])
ch.sort(key=lambda t:-int(t[2][0]))
for k,x,y in ch: print(k,x[0],x[2],'>',y[0],y[2],end=' | ')

S='/tmp/claude-0/s/954265419635/scratchpad/'
def l(f): return {tuple(x.split('|')[1:4]):x.strip() for x in open(S+f) if x.startswith('H|')}
a,b=l('same_ex.raw'),l('same_copy.raw'); k=[x for x in a if x in b]
print(len(a),len(b),'both',len(k),'differ',[x for x in k if a[x]!=b[x]][:10],sum(a[x]!=b[x] for x in k))

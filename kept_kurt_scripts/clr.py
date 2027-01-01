S='/tmp/claude-0/s/954265419635/scratchpad/'
def L(n):
  d={}
  for l in open(S+f'n_{n}.txt'):
    p=l.rstrip().split('\t')
    if '#' in p[0]:
      r=d.setdefault(p[0].split('#')[0],[0]*4)
      for i in range(4): r[i]+=int(p[i+1])
  return d
o,a,b,c=L('p3old'),L('p3now'),L('f2'),L('f3')
b.update(c); print(len(b))
for m,nm in enumerate(['wrong','vanish','flicker','gaps']):
  for x,t in((o,'OLD'),(a,'pass2')):
    w=sorted(((round((b[k][m]-x[k][m])/5,1),k) for k in b if b[k][m]>x[k][m]),reverse=True); print(nm,'now vs',t,'sum %.0f->%.0f'%(sum(v[m] for v in x.values())/5,sum(v[m] for v in b.values())/5),len(w),w[:7])
print('single framing')
for m,nm in enumerate(['wrong','vanish','flicker','gaps']): pass
def F(n): return {l.split('\t')[0]:[int(v) for v in l.split('\t')[1:]] for l in open(S+f'n_{n}.txt') if '#' in l}
fo,fa,fb=F('p3old'),F('p3now'),F('f2'); fb.update(F('f3'))
for m,nm in enumerate(['wrong','vanish','flicker','gaps']):
  w=[(fb[k][m]-fo[k][m]) for k in fb if fb[k][m]>fo[k][m]]; print(nm,len(w),max(w or [0]))
for k in ('houseBrush/googly/crimped','mopStaff/sleepy/crimped'): print(k,'avg',[v/5 for v in o[k]],[v/5 for v in a[k]],[v/5 for v in b[k]],'one framing',fo[k+'#0'],fa[k+'#0'],fb[k+'#0'])

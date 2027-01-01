S='/tmp/claude-0/s/954265419635/scratchpad/'
def load(f):
    d={}
    for l in open(S+f):
        if l.startswith('M|'):
            _,b,w,m,a,t=l.strip().split('|')
            if m!='REST': d.setdefault((b,w),[]).append((float(a.split()[1]),float(t.split()[1]),m))
    return d
x=[load(f) for f in('full_base.txt','full_now.txt','f5.txt')]
for b in('Small frame','Large frame','Mini frame'):
    for w in('pen0.7','steelPen','carbonStick','whiteStick','skull1.6','twin1.6','axe1.6','axe2.2'):
        print(b,w,'| arm',' '.join('%.1f'%max(v[0] for v in y[b,w]) for y in x),'| trunk',' '.join('%.1f(%s)'%max((v[1],v[2]) for v in y[b,w]) for y in x))

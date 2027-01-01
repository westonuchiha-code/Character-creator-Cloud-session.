import sys,re,collections
S='/tmp/claude-0/s/954265419635/scratchpad/'
def load(v):
    d=collections.defaultdict(lambda:collections.Counter())
    for l in open(S+f'o_{v}.txt.pairs'):
        i,k,n,c=l.rstrip('\n').split('\t')
        if k=='holes':continue
        n=re.sub(r'(ferrule|brushFace|handleEnd|handle|bristles|paint|charm) \S+',r'\1',n).replace(' prism','').replace('brushFace','F')
        if 'F' not in n: n='other'
        d[k][n]+=int(c)
    return d
a=load(sys.argv[1]);bs=[load(v) for v in sys.argv[2:]]
for k in ['wrong','flick','van']:
    print('--',k,sys.argv[1:])
    keys=set(a[k])
    for b in bs: keys|=set(b[k])
    for n in sorted(keys,key=lambda n:-max([a[k][n]]+[b[k][n] for b in bs]))[:24]:
        print(f'{n:45s}',a[k][n],*[b[k][n] for b in bs])

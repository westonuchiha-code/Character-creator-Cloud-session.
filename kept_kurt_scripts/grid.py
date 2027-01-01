import glob,re,collections
S='/tmp/claude-0/s/954265419635/scratchpad/copy/'
def parse(f):
    d=collections.defaultdict(float); mv=None; seen=set()
    for l in open(f):
        m=re.match(r'(\w+)@vape \(.*?\).*:(.*)$',l)
        if m: mv=m[1]; seen.add(mv); continue
        if l.startswith('=='): mv=None
        m=re.match(r'    (Juno|Bo), .*: ([\d.]+) cm at',l)
        if m and mv: d[mv]=max(d[mv],float(m[2]))
    return {m:d[m] for m in seen}
g={tuple(map(int,re.match(r'.*grid_(\d+)_(-?\d+)',f).groups())):parse(f) for f in glob.glob(S+'grid_*_*.txt')}
g={k:v for k,v in g.items() if len(v)>20}
print(len(g))
for m in ['castMagic','defendMagic','castChant','limitStarfall','gearStance','summonShimmy','vapeCast','vapePuffLean','vapePuffStance','vapePuffSquat','vapePuffNod','vapePuffHip','vapePuffAside','vapePuffSky']:
    clean=sorted(k for k,v in g.items() if v.get(m,9)==0)
    print(m,'CLEAN',clean if clean else 'none; best %s'%sorted((v.get(m,9),k) for k,v in g.items())[:4])

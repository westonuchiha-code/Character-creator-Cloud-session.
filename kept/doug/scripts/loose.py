import subprocess as sp
from concurrent.futures import ThreadPoolExecutor
def g(*a):
    return sp.run(['git',*a],capture_output=True,text=True,errors='replace').stdout
ids='a500d00a 441054b9 4782b85f a29d4643 7ad3889b 39fdba7d 4527ad72 6258a98c 23a569c9 20a70f5d 9db49bb6 3ecf1ded caf1f15b 48fb57c9 88ffcb5c'.split()
refs=['origin/main','origin/scrap-heaps-wip','origin/barrier-lines','origin/night-lamps','origin/wet-shadows']
cache={}
def lines(f):
    if f not in cache:
        s=set()
        for r in refs: s|={l.strip() for l in g('show',f'{r}:{f}').split('\n')}
        cache[f]=s
    return cache[f]
def one(c):
    out=[g('log','-1','--format=%h %s',c).strip()[:90]]
    for f in g('diff','--name-only',c+'^1',c).split('\n'):
        if not f: continue
        add=[l[1:].strip() for l in g('diff','-U0',c+'^1',c,'--',f).split('\n') if l.startswith('+') and not l.startswith('+++')]
        add=[l for l in add if len(l)>3]
        miss=[l for l in add if l not in lines(f)]
        out.append(f'   {f}: added {len(add)}, not on GitHub {len(miss)}'+(''.join('\n        '+m[:130] for m in miss[:4]) if miss else ''))
    return '\n'.join(out)
with ThreadPoolExecutor(4) as e:
    for r in e.map(one,ids): print(r)

import subprocess as sp,glob,os,re
S='/tmp/claude-0/s/106461917821/scratchpad/'
def g(*a): return sp.run(['git',*a],capture_output=True,text=True,errors='replace').stdout
refs=['origin/main','origin/scrap-heaps-wip','origin/scrap-heaps-cutting','origin/barrier-lines','origin/night-lamps','origin/wet-shadows','origin/racing-gaps']
# every line of every dart file (and cpp/glsl) of main and the other branches' changed files
have=set()
arch=sp.run("git archive origin/main packages apps/character_creator tool | tar -xO --wildcards '*.dart' '*.frag' '*.vert'",shell=True,capture_output=True,text=True,errors='replace').stdout
have|={l.strip() for l in arch.split('\n')}
for r in refs[1:]:
    for f in g('diff','--name-only','origin/main...'+r).split('\n'):
        if f.endswith('.dart'): have|={l.strip() for l in g('show',f'{r}:{f}').split('\n')}
fs=sorted(glob.glob(S+'*.dart')+glob.glob(S+'room/*.dart')+glob.glob(S+'*.orig')+glob.glob(S+'*.new')+glob.glob(S+'room/*.patch')+glob.glob(S+'*.patch'))
for f in fs:
    L=open(f,errors='replace').read().split('\n')
    if f.endswith('.patch'): L=[l[1:] for l in L if l.startswith('+') and not l.startswith('+++')]
    L=[l.strip() for l in L if len(l.strip())>6]
    m=[l for l in L if l not in have]
    print(f"{f[len(S):]:34} {os.path.getsize(f):7} lines {len(L):5} not on GitHub {len(m):5}  {m[0][:70] if m else ''}")

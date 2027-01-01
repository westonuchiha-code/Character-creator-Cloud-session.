import re,sys,subprocess
p='lib/src/sim/tuning.dart'
def setv(**k):
    s=open(p).read()
    for a,b in k.items():
        s,n=re.subn(r'(double get %s => )-?[\d.]+;'%a, r'\g<1>%s;'%b, s); assert n==1,a
    open(p,'w').write(s)
kv=dict(x.split('=') for x in sys.argv[2:]); setv(**kv)
F='/tmp/claude-0/s/529021773904/scratchpad/ft.sh'
def run(*a): return subprocess.run([F,*a],capture_output=True,text=True).stdout
mode=sys.argv[1]
if 'f' in mode:
    o=run('tool/feel_test.dart')
    for l in o.splitlines():
        if ' lean ' in l or 'tail out in' in l: print(l)
        if ' at 36' in l or 'at 79' in l:
            print(l[:14],' '.join(f'{a}@{b}:{float(c):.0f}/{float(d):.0f}' for a,b,c,d in re.findall(r'(\d+) at (\d+): leaves\s+(\S+) nose\s+(\S+)',l)))
        if 'km/h: air' in l and ('hotH' in l or 'keiV' in l): print(l)
if 't' in mode:
    for t in ('test/sim_test.dart','test/world_drive_test.dart'):
        o=run(t); L=o.splitlines()
        for i,l in enumerate(L):
            if '[E]' in l: print('\n'.join(L[i:i+7]))
        print(L[-1] if 'All' in L[-1] else 'FAILED '+t)

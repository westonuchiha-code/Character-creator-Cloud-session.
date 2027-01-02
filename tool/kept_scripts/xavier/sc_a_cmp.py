import os,re,glob,sys
L='SCRATCH/sc/a/'; J=L+'../j/'
def fails(p):
    t=open(p,errors='replace').read().replace('\r','\n'); out={}
    for m in re.finditer(r'^\d+:\d+ \+\d+(?: ~\d+)?(?: -\d+)?: (.*) \[E\]\n((?:  .*\n|\s*\n)*)',t,re.M):
        n=re.sub(r'^\S*/(test/\S+_test\.dart): ','',m[1]); n=re.sub(r'^loading \S*/','loading ',n)
        b='\n'.join(l for l in m[2].split('\n') if not re.match(r'\s+(#\d|package:|dart:|test/)',l)).strip().replace('wt_light','T').replace('wt_join','T')
        out.setdefault(n,[]).append(b)
    return out
new=0
done=glob.glob(L+'out/*.done'); print(len(done),'of',sum(1 for _ in open(L+'list3.txt')))
for d in sorted(done):
    n=os.path.basename(d)[:-5]; c=open(d).read().split()[0]
    if c=='0' or os.path.exists(L+'seen/'+n): continue
    base=re.sub(r'\.\d$','',n); f=fails(L+'out/'+n+'.log'); m={}
    runs=[J+k+'/'+base+'.log' for k in ('out','again','again2','again3') if os.path.exists(J+k+'/'+base+'.log')]
    for r in runs:
        for k,v in fails(r).items(): m.setdefault(k,[]).extend(v)
    print('=== exit',c,n,'| main exits',[open(r[:-3]+'done').read().split()[0] for r in runs if os.path.exists(r[:-3]+'done')])
    if not f: print('   no [E] lines:',open(L+'out/'+n+'.log',errors='replace').read()[-400:])
    for k,v in f.items():
        s='SAME' if k in m and all(b in m[k] for b in v) else 'ON MAIN, WORDS DIFFER' if k in m else 'NEW'
        print('  ',s,'|',k[:150]); 
        if s!='SAME': print('      here:',v[0][:500].replace('\n','\n        ')); 
        if s.startswith('ON'): print('      main:',m[k][0][:500].replace('\n','\n        '))

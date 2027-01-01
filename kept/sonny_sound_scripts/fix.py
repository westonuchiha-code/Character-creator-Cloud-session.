import re,sys,glob
S='SCRATCH'
T={f:open(f).read() for f in glob.glob(S+'/batch?.txt')}
def fx(i,*c):
    for f,t in T.items():
        m=re.search(r'(?m)^@'+i+r'\|',t)
        if not m: continue
        e=t.find('\n@',m.start()+1); e=len(t) if e<0 else e
        b=t[m.start():e]
        for a,z in c:
            if a not in b: print('MISSING',i,a); continue
            b=b.replace(a,z,1)
        T[f]=t[:m.start()]+b+t[e:]; return
    print('NO',i)
exec(open(sys.argv[1]).read())
for f,t in T.items(): open(f,'w').write(t)

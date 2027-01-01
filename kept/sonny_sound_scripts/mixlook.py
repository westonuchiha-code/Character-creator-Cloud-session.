import sys,glob,os,wave,numpy as np
def rd(f):
    w=wave.open(f); a=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,w.getnchannels())/32768; return a,w.getframerate()
d=lambda p:10*np.log10(max(p,1e-12))
edges=[20,60,120,250,500,1000,2000,4000,8000,16000]
def bands(m,r):
    s=np.zeros(4097)
    for i in range(0,len(m)-8192,8192): s+=abs(np.fft.rfft(m[i:i+8192]*np.hanning(8192)))**2
    f=np.fft.rfftfreq(8192,1/r); t=s.sum(); return ' '.join(f'{d(s[(f>=a)&(f<b)].sum()/t):6.1f}' for a,b in zip(edges,edges[1:]))
for t in sys.argv[2:]:
    a,r=rd(f'{sys.argv[1]}/{t}.wav'); m=a.mean(1); print('==',t,'bands dB from',edges); print('  whole      ',bands(m,r))
    n=12; k=len(m)//n; ps=sorted(glob.glob(f'{sys.argv[1]}/{t}/*.wav')); tot=0
    print('  loudness by twelfth, whole then each part')
    print('  %-12s'%'whole',' '.join('%5.0f'%d((a[i*k:(i+1)*k]**2).mean()) for i in range(n)))
    for p in ps:
        b,_=rd(p); tot=tot+b[:len(a)]
        print('  %-12s'%os.path.basename(p)[:-4],' '.join('%5.0f'%max(-60,d((b[i*k:(i+1)*k]**2).mean())) for i in range(n)),' |',bands(b.mean(1),r))
    x=abs(tot).max(1); print('  sum of parts peak %.1f dB; over the ceiling %.2f%% of the time'%(2*d(x.max()**.5)*2/2, 100*(x>.94).mean()))

# arm directions that bring a hand to a spot on both Juno and Kei
import numpy as np
rng=np.random.default_rng(1)
S=[dict(o=.158,u=.21,f=.20),dict(o=.222,u=.255,f=.235)]
def n(v): return v/np.linalg.norm(v)
def solve(name,tg,ext,hint):
    # tg: (x from midline to own side, up from shoulder, ahead) ; ext: metres past the wrist
    best=(9,)
    def cost(a,b):
        e=0;pts=[]
        for s in S:
            p=a*s['u']+b*(s['f']+ext*s['u']/.21)
            t=np.array([tg[0]-s['o'],tg[1],tg[2]*(1 if s is S[0] else 1.08)])
            d=np.linalg.norm(p-t);pts.append((p-t).round(3));e+=d*d
        return e+0.0008*np.sum((a-h)**2),pts
    h=n(np.array(hint,float));A=h;B=n(np.array(tg)-0)
    c,p=cost(A,B);sig=.8
    for i in range(30000):
        a=n(A+rng.normal(0,sig,3));b=n(B+rng.normal(0,sig,3));q,pp=cost(a,b)
        if q<c:A,B,c,p=a,b,q,pp
        sig=max(.01,sig*.9998)
    print(name,'Arm((%.2f, %.2f, %.2f), (%.2f, %.2f, %.2f))'%(*A,*B),p)
solve('chin',(.0,.10,.2),.07,(.35,-.8,.6))

# arm directions that bring a hand to a spot on both Juno and Kei
import sys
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
import sys
T=dict(face=((.05,.17,.21),.05,(.45,-.5,.75)),hair=((.12,.2,-.02),.05,(.95,.0,.3)),low=((.1,-.42,.17),.05,(.75,-.65,.0)),low2=((.17,-.4,.2),.05,(.85,-.5,-.1)),
 flatarm=((-.02,-.17,.24),.05,(.6,-.65,.45)),wave=((.16,.1,.26),.05,(.55,-.75,.35)))
k=sys.argv[1]; solve(k,*T[k])

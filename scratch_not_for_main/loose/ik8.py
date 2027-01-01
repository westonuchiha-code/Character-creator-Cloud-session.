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
import sys
T=dict(collar=((.105,-.075,.15),.04,(.7,-.75,.1)),tug=((.125,-.06,.18),.04,(.85,-.5,.2)),temple=((.12,.19,.13),.06,(.8,.1,.5)),
 brow=((.05,.2,.22),.06,(.6,-.1,.7)),sweep=((-.22,-.12,.3),.05,(.1,-.5,.8)),belly=((.0,-.33,.2),.05,(.6,-.8,.1)),belly2=((.03,-.27,.24),.05,(.7,-.75,.2)),
 shoulder=((-.13,-.02,.2),.03,(.3,-.1,.9)),pocket=((.17,-.47,.05),.04,(.5,-.85,-.3)))
k=sys.argv[1]; solve(k,*T[k])

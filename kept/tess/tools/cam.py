import math,random
M=(-.5,.17,.62);F=(.5,.12,-.62);A=1.15;T=math.tan(math.radians(17))
def ndc(e,yaw,p,q):
    d=[q[i]-e[i] for i in range(3)]
    cy,sy=math.cos(-yaw),math.sin(-yaw)
    x=d[0]*cy+d[2]*sy; z=-d[0]*sy+d[2]*cy
    cp,sp=math.cos(-p),math.sin(-p)
    y=d[1]*cp-z*sp; z2=d[1]*sp+z*cp
    if z2>-.1: return (9,9,1)
    return (x/(-z2*T*A),y/(-z2*T),-z2)
def cost(v):
    e=v[:3];m=ndc(e,v[3],v[4],M);f=ndc(e,v[3],v[4],F)
    return (m[0]+.5)**2+(m[1]-.0)**2+(f[0]-.45)**2+(f[1]-.36)**2+.1*(m[2]-1.55)**2+(0 if e[1]<1 else 1)
best=None
for r in range(30):
    v=[random.uniform(-1.5,.5),random.uniform(.3,.9),random.uniform(1.4,2.8),random.uniform(-.8,.3),random.uniform(-.5,-.05)];c=cost(v);s=.3
    for i in range(6000):
        w=[x+random.gauss(0,s) for x in v];k=cost(w)
        if k<c:v,c=w,k
        else:s=max(1e-4,s*.999)
    if best is None or c<best[0]:best=(c,v)
c,v=best;print(c,[round(x,3) for x in v],ndc(v[:3],v[3],v[4],M),ndc(v[:3],v[3],v[4],F))
yaw,p=v[3],v[4];d=(-math.sin(yaw)*math.cos(p),math.sin(p),-math.cos(yaw)*math.cos(p));print('at',[round(v[i]+2*d[i],3) for i in range(3)])

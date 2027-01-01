import json,sys,numpy as np
D=json.load(open(sys.argv[1])); rng=np.random.default_rng(1)
dirs=rng.normal(size=(1500,3)); dirs/=np.linalg.norm(dirs,axis=1)[:,None]
def hit(o,d,A,E1,E2,skip):   # rays d (n,3) from o; returns blocked mask
    P=np.cross(d[:,None],E2[None]); det=(P*E1).sum(-1)
    T=o-A; inv=np.where(abs(det)>1e-14,1/np.where(abs(det)>1e-14,det,1),0)
    u=(P*T).sum(-1)*inv; Q=np.cross(T,E1); v=(d[:,None]*Q[None]).sum(-1)*inv; t=(Q*E2).sum(-1)[None]*inv
    h=(det!=0)&(u>=-1e-7)&(v>=-1e-7)&(u+v<=1+1e-7)&(t>1e-6); h[:,skip]=False
    return h.any(1)
for sex in D:
  for shape in ['middle']:
    H=D[sex][shape]; arm=D[sex]['arm']
    for nm,occ in (('hand only',H),('with arm',H+arm)):
      V=np.array([t[4:7] for t in occ]); A=V[:,0];E1=V[:,1]-A;E2=V[:,2]-A
      inside=[];low=[]
      for n,t in enumerate(H):
        a,b,c=np.array(t[4:7]); N=np.cross(b-a,c-a); N/=np.linalg.norm(N)
        dd=dirs[(dirs@N)>0.02]; best=0;pts=0
        g=[(.01+.97*i/9,.01+.97*j/9) for i in range(10) for j in range(10-i)]
        for u,v in g:
          o=a+(b-a)*u+(c-a)*v
          f=(~hit(o,dd,A,E1,E2,n)).mean()
          pts+=f>0; best=max(best,f)
        low.append((round(float(best),3),pts,t[1],t[2],t[3]))
      low.sort()
      print(sex,shape,nm,len(H)); print([x for x in low if x[0]<0.12])
